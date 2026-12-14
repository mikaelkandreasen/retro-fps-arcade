#!/usr/bin/env python3
"""Retro FPS Arcade portal backend.

Standard library only, plus `markdown` for rendering the docs pages.

Security model (see docs/00-review.md, finding S-01):
  * No Docker socket, no shell, no subprocess.
  * The only side effect on the host is creating an empty marker file named
    ``launch__<game-id>`` or ``stop`` in a per-player inbox directory.
    A launcher inside the player container maps game ids to pre-approved
    scripts. The portal never sends a command line.
  * Authentication with signed, HttpOnly session cookies; two roles.
"""
import base64
import hashlib
import hmac
import json
import mimetypes
import os
import re
import socket
import sys
import threading
import time
import zipfile
from concurrent.futures import ThreadPoolExecutor
from http import HTTPStatus
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import parse_qs, unquote, urlparse

sys.path.insert(0, str(Path(__file__).resolve().parent))   # python -I does not add the script folder
import filemgr  # noqa: E402

try:
    import markdown  # type: ignore
except ImportError:  # pragma: no cover - docs pages degrade to plain text
    markdown = None

VERSION = Path(os.environ.get("VERSION_FILE", "/app/VERSION")).read_text().strip() if Path(
    os.environ.get("VERSION_FILE", "/app/VERSION")).exists() else "dev"

WEB_DIR = Path(os.environ.get("WEB_DIR", "/app/web")).resolve()
DOCS_DIR = Path(os.environ.get("DOCS_DIR", "/app/docs")).resolve()
CATALOG_PATH = Path(os.environ.get("CATALOG_PATH", "/config/catalog.json"))
RUN_DIR = Path(os.environ.get("RUN_DIR", "/run/arcade"))
PORT = int(os.environ.get("LISTEN_PORT", "8080"))
LAUNCH_ENABLED = os.environ.get("LAUNCH_ENABLED", "false").lower() == "true"
PROBE_ENABLED = os.environ.get("PROBE_ENABLED", "false").lower() == "true"
SESSION_TTL = int(os.environ.get("SESSION_TTL_HOURS", "12")) * 3600
COOKIE_SECURE = os.environ.get("COOKIE_SECURE", "false").lower() == "true"

ADMIN_PASSWORD = os.environ.get("PORTAL_ADMIN_PASSWORD", "")
PLAYER_PASSWORD = os.environ.get("PORTAL_PLAYER_PASSWORD", "")
SESSION_SECRET = os.environ.get("SESSION_SECRET", "")

ID_RE = re.compile(r"^[a-z0-9][a-z0-9-]{0,40}$")
DOC_RE = re.compile(r"^[a-z0-9][a-z0-9_.-]{0,60}\.md$")
TEST_STATUSES = {"planned", "installed", "tested", "failed"}
MP_STATUSES = {"none", "planned", "lan", "tested"}
REQUIRED_GAME_FIELDS = (
    "id", "title", "category", "genre", "engine", "install_method",
    "requires_original_files", "launcher", "multiplayer", "config_dir",
    "save_dir", "test_status", "phase",
)


def fail_fast() -> None:
    problems = []
    for name, value in (("PORTAL_ADMIN_PASSWORD", ADMIN_PASSWORD),
                        ("PORTAL_PLAYER_PASSWORD", PLAYER_PASSWORD)):
        if len(value) < 12 or value.lower().startswith("change"):
            problems.append(f"{name} must be set to a strong value (>= 12 chars, not a placeholder)")
    if len(SESSION_SECRET) < 32 or SESSION_SECRET.lower().startswith("change"):
        problems.append("SESSION_SECRET must be at least 32 random characters")
    if ADMIN_PASSWORD and ADMIN_PASSWORD == PLAYER_PASSWORD:
        problems.append("Admin and player passwords must differ")
    if problems:
        for p in problems:
            print(f"[portal] CONFIG ERROR: {p}", file=sys.stderr)
        sys.exit(2)


# --------------------------------------------------------------------------- sessions
def sign(payload: bytes) -> str:
    mac = hmac.new(SESSION_SECRET.encode(), payload, hashlib.sha256).digest()
    return base64.urlsafe_b64encode(mac).decode().rstrip("=")


def make_cookie(role: str) -> str:
    payload = json.dumps({"r": role, "e": int(time.time()) + SESSION_TTL}).encode()
    return base64.urlsafe_b64encode(payload).decode().rstrip("=") + "." + sign(payload)


def read_cookie(value: str):
    try:
        body, sig = value.split(".", 1)
        payload = base64.urlsafe_b64decode(body + "=" * (-len(body) % 4))
        if not hmac.compare_digest(sig, sign(payload)):
            return None
        data = json.loads(payload)
        if data["e"] < time.time() or data["r"] not in ("admin", "player"):
            return None
        return data["r"]
    except Exception:
        return None


_fail_lock = threading.Lock()
_fails: dict[str, list[float]] = {}


def too_many_failures(ip: str) -> bool:
    now = time.time()
    with _fail_lock:
        recent = [t for t in _fails.get(ip, []) if now - t < 300]
        _fails[ip] = recent
        return len(recent) >= 5


def record_failure(ip: str) -> None:
    with _fail_lock:
        _fails.setdefault(ip, []).append(time.time())


# --------------------------------------------------------------------------- catalog
_catalog_cache = {"mtime": None, "data": None, "errors": []}


def validate_catalog(data) -> list[str]:
    errors = []
    if not isinstance(data, dict) or not isinstance(data.get("games"), list):
        return ["catalog.json must be an object with a 'games' list"]
    seen = set()
    for i, g in enumerate(data["games"]):
        label = g.get("id", f"#{i}") if isinstance(g, dict) else f"#{i}"
        if not isinstance(g, dict):
            errors.append(f"game {label}: must be an object")
            continue
        for f in REQUIRED_GAME_FIELDS:
            if f not in g:
                errors.append(f"game {label}: missing field '{f}'")
        gid = g.get("id", "")
        if not isinstance(gid, str) or not ID_RE.match(gid):
            errors.append(f"game {label}: id must match {ID_RE.pattern}")
        elif gid in seen:
            errors.append(f"game {label}: duplicate id")
        seen.add(gid)
        if g.get("test_status") not in TEST_STATUSES:
            errors.append(f"game {label}: test_status must be one of {sorted(TEST_STATUSES)}")
        mp = g.get("multiplayer", {})
        if not isinstance(mp, dict) or mp.get("status") not in MP_STATUSES:
            errors.append(f"game {label}: multiplayer.status must be one of {sorted(MP_STATUSES)}")
    return errors


def load_catalog():
    try:
        mtime = CATALOG_PATH.stat().st_mtime
    except OSError as exc:
        return {"games": [], "players": [], "servers": []}, [f"cannot read catalog: {exc}"]
    if _catalog_cache["mtime"] != mtime:
        try:
            data = json.loads(CATALOG_PATH.read_text(encoding="utf-8"))
            errors = validate_catalog(data)
        except (OSError, ValueError) as exc:
            data, errors = {"games": [], "players": [], "servers": []}, [f"invalid JSON: {exc}"]
        data.setdefault("players", [])
        data.setdefault("servers", [])
        _catalog_cache.update(mtime=mtime, data=data, errors=errors)
    return _catalog_cache["data"], _catalog_cache["errors"]


# --------------------------------------------------------------------------- probes
_status_cache = {"at": 0.0, "data": None}
_status_lock = threading.Lock()
Q3_GETSTATUS = b"\xff\xff\xff\xffgetstatus\n"


def probe_tcp(host: str, port: int, timeout: float = 0.8) -> bool:
    try:
        with socket.create_connection((host, port), timeout=timeout):
            return True
    except OSError:
        return False


def probe_q3(host: str, port: int, timeout: float = 0.8):
    """Quake III style `getstatus` over UDP. Returns dict or None."""
    try:
        with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as s:
            s.settimeout(timeout)
            s.sendto(Q3_GETSTATUS, (host, port))
            raw, _ = s.recvfrom(4096)
    except OSError:
        return None
    lines = raw.split(b"\n")
    if len(lines) < 2 or b"statusResponse" not in lines[0]:
        return None
    parts = lines[1].decode("latin-1").lstrip("\\").split("\\")
    info = dict(zip(parts[0::2], parts[1::2]))
    return {"map": info.get("mapname", ""), "players": max(0, len([l for l in lines[2:] if l.strip()])),
            "max": int(info.get("sv_maxclients", "0") or 0), "name": info.get("sv_hostname", "")}


def collect_status():
    data, _ = load_catalog()
    out = {"probe": PROBE_ENABLED, "launch": LAUNCH_ENABLED, "players": {}, "servers": {}}
    if not PROBE_ENABLED:
        return out
    with ThreadPoolExecutor(max_workers=8) as pool:
        futs = {}
        for p in data["players"]:
            futs[("players", p["id"])] = pool.submit(probe_tcp, p["host"], int(p.get("port", 8483)))
        for s in data["servers"]:
            fn = probe_q3 if s.get("protocol") == "q3" else (lambda h, po: probe_tcp(h, po))
            futs[("servers", s["id"])] = pool.submit(fn, s["host"], int(s["port"]))
        for (kind, key), fut in futs.items():
            try:
                out[kind][key] = fut.result(timeout=3)
            except Exception:
                out[kind][key] = None
    return out


def cached_status():
    with _status_lock:
        if time.time() - _status_cache["at"] > 5:
            _status_cache["data"] = collect_status()
            _status_cache["at"] = time.time()
        return _status_cache["data"]


# --------------------------------------------------------------------------- launch queue
def enqueue(player_id: str, name: str) -> None:
    """Create an empty marker file. Name is validated by the caller."""
    inbox = RUN_DIR / f"player-{player_id}" / "inbox"
    inbox.mkdir(parents=True, exist_ok=True)
    tmp = inbox / f".{name}.{os.getpid()}.tmp"
    tmp.touch()
    os.replace(tmp, inbox / name)


# --------------------------------------------------------------------------- http
SECURITY_HEADERS = {
    "X-Content-Type-Options": "nosniff",
    "X-Frame-Options": "DENY",
    "Referrer-Policy": "no-referrer",
    "Content-Security-Policy": ("default-src 'none'; script-src 'self'; style-src 'self'; "
                                "font-src 'self'; img-src 'self' data:; connect-src 'self'; "
                                "base-uri 'none'; form-action 'self'; frame-ancestors 'none'"),
    "Cross-Origin-Opener-Policy": "same-origin",
}


class Handler(BaseHTTPRequestHandler):
    server_version = "arcade-portal"
    sys_version = ""
    protocol_version = "HTTP/1.1"
    timeout = 300            # per socket read: drops stalled clients, also during long uploads

    # ---- helpers
    def log_message(self, fmt, *args):
        sys.stderr.write("[portal] %s %s\n" % (self.client_address[0], fmt % args))

    def client_ip(self) -> str:
        return self.client_address[0]

    def send_json(self, obj, status=200, extra=None):
        body = json.dumps(obj, ensure_ascii=False).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        for k, v in (extra or {}).items():
            self.send_header(k, v)
        self.end_headers_with_security()
        self.wfile.write(body)

    def end_headers_with_security(self):
        for k, v in SECURITY_HEADERS.items():
            self.send_header(k, v)
        self.end_headers()

    def role(self):
        for part in self.headers.get("Cookie", "").split(";"):
            k, _, v = part.strip().partition("=")
            if k == "arcade_session":
                return read_cookie(v)
        return None

    def require(self, *roles):
        r = self.role()
        if r is None:
            self.send_json({"error": "unauthenticated"}, 401)
            return None
        if roles and r not in roles:
            self.send_json({"error": "forbidden"}, 403)
            return None
        return r

    def read_json(self):
        if self.headers.get("Content-Type", "").split(";")[0].strip() != "application/json":
            self.send_json({"error": "content-type must be application/json"}, 415)
            return None
        origin = self.headers.get("Origin")
        if origin and urlparse(origin).netloc != self.headers.get("Host"):
            self.send_json({"error": "bad origin"}, 403)
            return None
        try:
            length = int(self.headers.get("Content-Length", "0"))
            if length > 4096:
                raise ValueError
            return json.loads(self.rfile.read(length) or b"{}")
        except ValueError:
            self.send_json({"error": "bad request"}, 400)
            return None

    # ---- routing
    def do_GET(self):
        path = unquote(urlparse(self.path).path)
        if path == "/healthz":
            return self.send_json({"ok": True, "version": VERSION})
        if path == "/api/version":
            return self.send_json({"version": VERSION, "sha": os.environ.get("GIT_SHA", "dev")})
        if path.startswith("/api/"):
            return self.api_get(path)
        return self.static(path)

    def do_HEAD(self):
        # Same routing as GET, body is discarded by the client contract for HEAD.
        self.do_GET()

    def do_POST(self):
        path = unquote(urlparse(self.path).path)
        if path == "/api/login":
            return self.api_login()
        if path == "/api/logout":
            cookie = f"arcade_session=; Path=/; Max-Age=0; HttpOnly; SameSite=Strict{'; Secure' if COOKIE_SECURE else ''}"
            return self.send_json({"ok": True}, extra={"Set-Cookie": cookie})
        if path == "/api/launch":
            return self.api_launch()
        if path == "/api/stop":
            return self.api_stop()
        if path in ("/api/admin/files/mkdir", "/api/admin/files/delete", "/api/admin/files/extract"):
            return self.api_files_post(path)
        self.send_json({"error": "not found"}, 404)

    def do_PUT(self):
        if urlparse(self.path).path == "/api/admin/files":
            return self.api_upload()
        self.close_connection = True
        self.send_json({"error": "not found"}, 404, extra={"Connection": "close"})

    def reject_early(self, msg, status):
        """Reject before the body is read: the connection must be closed, or the unread body breaks keep-alive."""
        self.close_connection = True
        self.send_json({"error": msg}, status, extra={"Connection": "close"})

    def api_files_post(self, path):
        if not self.require("admin"):
            return
        b = self.read_json()
        if b is None:
            return
        try:
            t, p = str(b.get("target", "")), str(b.get("path", ""))
            if path.endswith("/mkdir"):
                res = filemgr.mkdir(t, p, str(b.get("name", "")))
            elif path.endswith("/delete"):
                res = filemgr.delete(t, p)
            else:
                res = filemgr.extract_zip(t, p, str(b.get("dest", "")))
            sys.stderr.write(f"[portal] files {path.rsplit('/', 1)[1]} {t}/{p} by admin from {self.client_ip()}\n")
            self.send_json(res)
        except filemgr.FileError as e:
            self.send_json({"error": str(e)}, e.status)
        except (zipfile.BadZipFile, OSError) as e:
            self.send_json({"error": f"failed: {type(e).__name__}"}, 400)

    def api_upload(self):
        """PUT /api/admin/files?target=&path=&name=&overwrite=1 with the raw file as body (streamed to disk)."""
        if self.role() != "admin":
            return self.reject_early("forbidden" if self.role() else "unauthenticated", 403 if self.role() else 401)
        origin = self.headers.get("Origin")
        if (origin and urlparse(origin).netloc != self.headers.get("Host")) or self.headers.get("X-Requested-With") != "arcade":
            return self.reject_early("bad origin", 403)
        q = parse_qs(urlparse(self.path).query)
        g = lambda k: q.get(k, [""])[0]
        try:
            size = int(self.headers.get("Content-Length", "0"))
            final, part = filemgr.upload_target(g("target"), g("path"), g("name"), g("overwrite") == "1")
            filemgr.check_space(g("target"), size)
        except filemgr.FileError as e:
            return self.reject_early(str(e), e.status)
        except ValueError:
            return self.reject_early("bad length", 400)
        done = 0
        try:
            with open(part, "wb") as out:
                while done < size:
                    chunk = self.rfile.read(min(1024 * 1024, size - done))
                    if not chunk:
                        raise ConnectionError("client closed")
                    out.write(chunk)
                    done += len(chunk)
            os.replace(part, final)
            os.chmod(final, 0o644)
        except (OSError, ConnectionError, TimeoutError):
            try:
                part.unlink()
            except OSError:
                pass
            self.close_connection = True
            return self.send_json({"error": "upload failed"}, 500, extra={"Connection": "close"})
        sys.stderr.write(f"[portal] upload {g('target')}/{g('path')}/{g('name')} {size} bytes by admin from {self.client_ip()}\n")
        self.send_json({"ok": True, "bytes": size})

    # ---- API
    def api_login(self):
        ip = self.client_ip()
        if too_many_failures(ip):
            return self.send_json({"error": "too many attempts, wait a few minutes"}, 429)
        body = self.read_json()
        if body is None:
            return
        pw = str(body.get("password", ""))
        role = None
        if hmac.compare_digest(pw.encode(), ADMIN_PASSWORD.encode()):
            role = "admin"
        elif hmac.compare_digest(pw.encode(), PLAYER_PASSWORD.encode()):
            role = "player"
        if role is None:
            record_failure(ip)
            return self.send_json({"error": "wrong password"}, 401)
        cookie = (f"arcade_session={make_cookie(role)}; Path=/; Max-Age={SESSION_TTL}; HttpOnly; SameSite=Strict"
                  f"{'; Secure' if COOKIE_SECURE else ''}")
        self.send_json({"role": role}, extra={"Set-Cookie": cookie})

    def api_get(self, path):
        if path == "/api/me":
            # 200 with role null when logged out, so the login screen causes no console errors
            return self.send_json({"role": self.role(), "version": VERSION})
        if path == "/api/catalog":
            if not self.require():
                return
            data, errors = load_catalog()
            return self.send_json({"games": data["games"], "players": [
                {k: v for k, v in p.items() if k != "host"} for p in data["players"]],
                "servers": [{k: v for k, v in s.items() if k not in ("host",)} for s in data["servers"]],
                "version": VERSION, "catalog_ok": not errors})
        if path == "/api/status":
            if not self.require():
                return
            return self.send_json({**cached_status(), "upload": filemgr.enabled()})
        if path == "/api/admin/catalog-check":
            if not self.require("admin"):
                return
            data, errors = load_catalog()
            return self.send_json({"errors": errors, "games": len(data["games"]), "path": str(CATALOG_PATH)})
        if path == "/api/admin/requirements":
            if not self.require("admin"):
                return
            data, _ = load_catalog()
            out = []
            for g in data["games"]:
                rows, req_missing, req_total = [], 0, 0
                for f in g.get("files", []):
                    pr = filemgr.probe(f.get("target", ""), f.get("dir", ""), f.get("file"))
                    rows.append({**{k: f.get(k) for k in ("label", "target", "dir", "required", "source", "auto")},
                                 "state": pr["state"], "size": pr.get("size")})
                    if f.get("required", True):
                        req_total += 1
                        req_missing += pr["state"] != "present"
                if not rows:
                    status = "none"
                elif any(r["state"] == "unknown" for r in rows if r["required"]):
                    status = "unknown"
                elif not req_total:
                    status = "info"
                else:
                    status = "complete" if req_missing == 0 else "missing"
                out.append({"id": g["id"], "title": g["title"], "engine": g.get("engine", ""), "category": g.get("category"),
                            "status": status, "missing": req_missing, "files": rows})
            return self.send_json({"games": out})
        if path == "/api/admin/files":
            if not self.require("admin"):
                return
            q = parse_qs(urlparse(self.path).query)
            try:
                return self.send_json(filemgr.list_dir(q.get("target", [""])[0], q.get("path", [""])[0]))
            except filemgr.FileError as e:
                return self.send_json({"error": str(e)}, e.status)
        if path == "/api/docs":
            if not self.require("admin"):
                return
            names = sorted(p.name for p in DOCS_DIR.glob("*.md"))
            return self.send_json({"docs": [{"name": n, "title": doc_title(DOCS_DIR / n)} for n in names]})
        m = re.match(r"^/api/docs/([^/]+)$", path)
        if m:
            if not self.require("admin"):
                return
            if not DOC_RE.match(m.group(1)):
                return self.send_json({"error": "not found"}, 404)
            f = (DOCS_DIR / m.group(1))
            if not f.is_file():
                return self.send_json({"error": "not found"}, 404)
            text = f.read_text(encoding="utf-8")
            if markdown:
                html = markdown.markdown(text, extensions=["tables", "fenced_code", "toc"])
            else:
                html = "<pre>" + (text.replace("&", "&amp;").replace("<", "&lt;")) + "</pre>"
            return self.send_json({"name": m.group(1), "html": html})
        self.send_json({"error": "not found"}, 404)

    def player_target(self, body):
        pid = str(body.get("player", ""))
        data, _ = load_catalog()
        if pid not in {str(p["id"]) for p in data["players"]}:
            self.send_json({"error": "unknown player"}, 400)
            return None
        return pid

    def api_launch(self):
        if not self.require():
            return
        if not LAUNCH_ENABLED:
            return self.send_json({"error": "launch is disabled (LAUNCH_ENABLED=false)"}, 409)
        body = self.read_json()
        if body is None:
            return
        pid = self.player_target(body)
        if pid is None:
            return
        data, _ = load_catalog()
        game = next((g for g in data["games"] if g.get("id") == body.get("game")), None)
        if game is None or not game.get("launcher") or game.get("test_status") == "planned":
            return self.send_json({"error": "game is not launchable"}, 400)
        enqueue(pid, f"launch__{game['id']}")
        self.send_json({"ok": True, "queued": game["id"], "player": pid})

    def api_stop(self):
        if not self.require():
            return
        if not LAUNCH_ENABLED:
            return self.send_json({"error": "launch is disabled (LAUNCH_ENABLED=false)"}, 409)
        body = self.read_json()
        if body is None:
            return
        pid = self.player_target(body)
        if pid is None:
            return
        enqueue(pid, "stop")
        self.send_json({"ok": True, "player": pid})

    # ---- static files
    def static(self, path):
        if path in ("", "/"):
            path = "/index.html"
        target = (WEB_DIR / path.lstrip("/")).resolve()
        if WEB_DIR not in target.parents and target != WEB_DIR or not target.is_file():
            return self.send_json({"error": "not found"}, 404)
        data = target.read_bytes()
        ctype = mimetypes.guess_type(target.name)[0] or "application/octet-stream"
        if target.suffix == ".woff":
            ctype = "font/woff"
        self.send_response(200)
        self.send_header("Content-Type", ctype + ("; charset=utf-8" if ctype.startswith("text/") or ctype.endswith("javascript") else ""))
        self.send_header("Content-Length", str(len(data)))
        self.send_header("Cache-Control", "public, max-age=3600" if "/assets/" in path else "no-cache")
        self.end_headers_with_security()
        self.wfile.write(data)


def doc_title(path: Path) -> str:
    try:
        for line in path.read_text(encoding="utf-8").splitlines():
            if line.startswith("# "):
                return line[2:].strip()
    except OSError:
        pass
    return path.stem


def main():
    fail_fast()
    srv = ThreadingHTTPServer(("0.0.0.0", PORT), Handler)
    srv.daemon_threads = True
    print(f"[portal] v{VERSION} listening on :{PORT} launch={LAUNCH_ENABLED} probe={PROBE_ENABLED}", flush=True)
    srv.serve_forever()


if __name__ == "__main__":
    main()
