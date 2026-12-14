"""Admin file manager for game data (stdlib only).

Three roots only (games, engines, installers). Everything is validated against path traversal and
symlink escapes. The feature is ON only when a root is mounted read-write (compose: UPLOAD_MODE=rw).
Launch scripts (/srv/retro-arcade/launchers) are deliberately NOT reachable from here.
"""
import os
import re
import shutil
import zipfile
from pathlib import Path

ROOTS = {
    "games": Path(os.environ.get("UPLOAD_GAMES", "/data/games")),
    "engines": Path(os.environ.get("UPLOAD_ENGINES", "/data/engines")),
    "installers": Path(os.environ.get("UPLOAD_INSTALLERS", "/data/installers")),
}
MAX_BYTES = int(os.environ.get("UPLOAD_MAX_BYTES", str(8 * 1024 ** 3)))          # one file
MAX_EXTRACT = int(os.environ.get("UPLOAD_MAX_EXTRACT", str(20 * 1024 ** 3)))     # one zip, uncompressed
MAX_MEMBERS = 50000
MIN_FREE = 2 * 1024 ** 3
NAME_RE = re.compile(r"^[A-Za-z0-9][A-Za-z0-9._ +()\-]{0,120}$")


class FileError(Exception):
    def __init__(self, msg, status=400):
        super().__init__(msg)
        self.status = status


def writable_roots():
    return [k for k, p in ROOTS.items() if p.is_dir() and os.access(p, os.W_OK)]


def enabled():
    return bool(writable_roots())


def _root(target):
    if target not in ROOTS:
        raise FileError("unknown target")
    if target not in writable_roots() and not ROOTS[target].is_dir():
        raise FileError("target not mounted", 409)
    return ROOTS[target].resolve()


def resolve(target, rel, must_exist=False):
    """Return an absolute path inside the target root. rel uses '/', no '..', no leading dot parts."""
    root = _root(target)
    rel = (rel or "").strip("/")
    p = root
    if rel:
        for part in rel.split("/"):
            if not NAME_RE.match(part):
                raise FileError("bad path")
            p = p / part
    if len(rel.split("/")) > 8:
        raise FileError("path too deep")
    real = p.resolve()
    if real != root and root not in real.parents:      # symlink escape
        raise FileError("bad path")
    if must_exist and not real.exists():
        raise FileError("not found", 404)
    return real


def _need_writable(target):
    if target not in writable_roots():
        raise FileError("uploads are disabled (UPLOAD_MODE=rw needed)", 403)


def free_bytes(target):
    return shutil.disk_usage(_root(target)).free


def list_dir(target, rel):
    d = resolve(target, rel, must_exist=True)
    if not d.is_dir():
        raise FileError("not a directory")
    out = []
    for e in sorted(d.iterdir(), key=lambda x: (not x.is_dir(), x.name.lower())):
        try:
            st = e.stat()
        except OSError:
            continue
        out.append({"name": e.name, "dir": e.is_dir(), "size": 0 if e.is_dir() else st.st_size, "mtime": int(st.st_mtime)})
    return {"target": target, "path": "/".join(d.relative_to(_root(target)).parts), "entries": out,
            "free": free_bytes(target), "writable": target in writable_roots()}


def mkdir(target, rel, name):
    _need_writable(target)
    if not NAME_RE.match(name or ""):
        raise FileError("bad name")
    d = resolve(target, rel, must_exist=True) / name
    d.mkdir(exist_ok=True)
    return {"ok": True}


def delete(target, rel):
    _need_writable(target)
    p = resolve(target, rel, must_exist=True)
    if p == _root(target):
        raise FileError("cannot delete root")
    if p.is_dir():
        p.rmdir()          # empty directories only
    else:
        p.unlink()
    return {"ok": True}


def upload_target(target, rel, name, overwrite):
    """Validate an upload and return (final_path, part_path)."""
    _root(target)
    _need_writable(target)
    if not NAME_RE.match(name or ""):
        raise FileError("bad file name")
    d = resolve(target, rel, must_exist=True)
    if not d.is_dir():
        raise FileError("not a directory")
    final = d / name
    if final.exists() and not overwrite:
        raise FileError("file exists", 409)
    return final, d / f".{name}.part"


def check_space(target, size):
    if size <= 0 or size > MAX_BYTES:
        raise FileError("file too large or empty", 413)
    if free_bytes(target) < size + MIN_FREE:
        raise FileError("not enough free disk space", 507)


def extract_zip(target, rel_zip, rel_dest):
    """Safe extraction (no traversal, no symlinks, size and count limits). Strips one common top folder."""
    _need_writable(target)
    zp = resolve(target, rel_zip, must_exist=True)
    if not zp.is_file() or zp.suffix.lower() != ".zip":
        raise FileError("not a zip file")
    dest = resolve(target, rel_dest, must_exist=False) if rel_dest else zp.parent
    root = _root(target)
    with zipfile.ZipFile(zp) as zf:
        infos = [i for i in zf.infolist() if not i.is_dir()]
        if len(infos) > MAX_MEMBERS:
            raise FileError("too many files in zip", 413)
        total = sum(i.file_size for i in infos)
        if total > MAX_EXTRACT:
            raise FileError("zip too large when extracted", 413)
        if free_bytes(target) < total + MIN_FREE:
            raise FileError("not enough free disk space", 507)
        names = []
        for i in infos:
            n = i.filename.replace("\\", "/")
            parts = [p for p in n.split("/") if p not in ("", ".")]
            if not parts or any(p == ".." or "\x00" in p or len(p) > 200 for p in parts) or n.startswith("/"):
                raise FileError("unsafe path in zip")
            names.append(parts)
        dest.mkdir(parents=True, exist_ok=True)
        strip = 1 if names and all(len(p) > 1 for p in names) and len({p[0] for p in names}) == 1 else 0
        count = 0
        for info, parts in zip(infos, names):
            target_path = dest.joinpath(*parts[strip:])
            real = target_path.resolve()
            if real != root and root not in real.parents:
                raise FileError("unsafe path in zip")
            real.parent.mkdir(parents=True, exist_ok=True)
            with zf.open(info) as src, open(real, "wb") as out:
                shutil.copyfileobj(src, out, 1024 * 1024)
            mode = (info.external_attr >> 16) & 0o777
            os.chmod(real, 0o755 if mode & 0o111 else 0o644)
            count += 1
    return {"ok": True, "files": count}


def _ci(parent, name):
    """Case-insensitive child lookup (game files come from Windows with mixed case)."""
    try:
        for e in os.scandir(parent):
            if e.name.lower() == name.lower():
                return Path(e.path)
    except OSError:
        pass
    return None


def probe(target, rel_dir, file=None):
    """Is the file (or a non-empty folder) there? Read-only, works on ro mounts. -> {state, size}"""
    if target not in ROOTS or not ROOTS[target].is_dir():
        return {"state": "unknown"}
    root = ROOTS[target].resolve()
    cur = root
    for part in [p for p in (rel_dir or "").split("/") if p]:
        cur = _ci(cur, part)
        if cur is None:
            return {"state": "missing"}
    if file:
        cur = _ci(cur, file)
        if cur is None:
            return {"state": "missing"}
    real = cur.resolve()
    if real != root and root not in real.parents:
        return {"state": "missing"}
    if real.is_dir():
        try:
            return {"state": "present" if any(real.iterdir()) else "missing"}
        except OSError:
            return {"state": "unknown"}
    return {"state": "present", "size": real.stat().st_size}
