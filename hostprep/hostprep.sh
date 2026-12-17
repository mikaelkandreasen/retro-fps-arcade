#!/usr/bin/env bash
# retro-hostprep: forbereder værten UDEN SSH. Kører som engangs-container i Dockhand (stack retro-hostprep).
#   (ingen argument)  mapper, scripts/katalog, kernemoduler, sysctl, rapport. Idempotent.
#   shim              holder host-macvlan-interfacet oppe (valgfri, profil "shim")
# Indholdet svarer til host/bootstrap.sh + host/phase0-check.sh (som stadig kan bruges manuelt).
set -uo pipefail

SRV="${SRV:-/srv/retro-arcade}"; OPT="${OPT:-/opt/retro-arcade}"; SEED="${SEED:-/seed}"
MODLOAD_DIR="${MODLOAD_DIR:-/host-etc/modules-load.d}"; SYSCTL_DIR="${SYSCTL_DIR:-/host-etc/sysctl.d}"
PROC_SYS="${PROC_SYS:-/proc/sys}"
PUID="${PUID:-1000}"; PGID="${PGID:-1000}"
WARN=0; REPORT=""
say()  { echo "$*"; REPORT="$REPORT$*"$'\n'; }
warn() { WARN=$((WARN+1)); say "ADVARSEL: $*"; }

if [ "${1:-}" = "shim" ]; then exec /usr/local/bin/macvlan-shim.sh run; fi

say "== retro-hostprep v$(cat "$SEED/VERSION" 2>/dev/null || echo '?') =="

# ---- 1. mapper (ingen rekursiv chown, kun mapper vi selv opretter) ---------------------------------
say "[1/5] mapper (ejer ${PUID}:${PGID} for data)"
mkdir -p "$OPT"/{config/gameservers/quake3,config/gameservers/openarena,portal,scripts,monitoring,backups} \
         "$SRV"/{games,iso,installers,engines,saves,screenshots,logs,launchers,players,run} || { say "FEJL: kan ikke oprette mapper (er /srv og /opt monteret?)"; exit 1; }
mkdir -p "$SRV/engines/ioquake3" "$SRV/engines/openarena" "$SRV/engines/xonotic" "$SRV/engines/urbanterror" "$SRV/games/freedoom" "$SRV/games/fotg/knossos" "$SRV/games/fotg/library"
for g in unreal-tournament unreal-tournament-2004 quake2 quake3 counter-strike-15 rtcw contract-jack rune half-life medal-of-honor call-of-duty-2 et-legacy serious-sam; do
  mkdir -p "$SRV/games/$g"
done
for p in 1 2; do
  mkdir -p "$SRV/players/player-$p"/{home,state,journal} "$SRV/saves/player-$p" "$SRV/run/player-$p/inbox"
  chown "$PUID:$PGID" "$SRV/players/player-$p" "$SRV/players/player-$p"/{home,state,journal} "$SRV/saves/player-$p" "$SRV/run/player-$p" "$SRV/run/player-$p/inbox"
  chmod 1777 "$SRV/run/player-$p/inbox"      # portalen (uid 10001) skal kunne lægge markørfiler
done
chown "$PUID:$PGID" "$SRV/games" "$SRV/engines" "$SRV/installers" "$SRV/iso" "$SRV"/games/* "$SRV/engines/ioquake3" "$SRV/engines/openarena" "$SRV/engines/xonotic" "$SRV/engines/urbanterror"
chmod -R u=rwX,go=rX "$SRV/engines" 2>/dev/null || true   # spilservere (uid 10001) skal kunne læse engines; rettet i 1.8.1
chmod 755 "$SRV/launchers"; chmod 700 "$OPT/backups"   # backups kan indeholde Steam-login-tilstand

# ---- 2. scripts, launchere, katalog ------------------------------------------------------------------
say "[2/5] scripts og konfiguration (kode overskrives, dine egne rettelser bevares)"
install -m 0755 "$SEED"/scripts/*.sh "$OPT/scripts/"
install -m 0644 "$SEED/config/catalog.json" "$OPT/config/catalog.default.json"
for f in "$SEED"/launchers/*.sh; do
  b="$(basename "$f")"
  if [ -e "$SRV/launchers/$b" ]; then say "  beholdt eksisterende launchers/$b"; else install -m 0755 "$f" "$SRV/launchers/$b"; say "  oprettet launchers/$b"; fi
done
[ -f "$OPT/config/catalog.json" ] && say "  beholdt eksisterende config/catalog.json (ny standard: catalog.default.json)" \
  || { sed -e "s/192\.168\.1\.240/${PLAYER1_IP:-192.168.1.240}/g" -e "s/192\.168\.1\.241/${PLAYER2_IP:-192.168.1.241}/g" -e "s/192\.168\.1\.242/${GAMESERVER_IP:-192.168.1.242}/g" -e "s/192\.168\.1\.244/${OPENARENA_IP:-192.168.1.244}/g" \
         "$SEED/config/catalog.json" > "$OPT/config/catalog.json" && chmod 644 "$OPT/config/catalog.json"; say "  oprettet config/catalog.json med IP'erne fra stackens variabler"; }
[ -f "$OPT/config/gameservers/openarena/server.cfg" ] || install -m 0644 "$SEED/config/gameservers/openarena/server.cfg" "$OPT/config/gameservers/openarena/server.cfg"
[ -f "$OPT/config/gameservers/quake3/server.cfg" ] || install -m 0644 "$SEED/config/gameservers/quake3/server.cfg" "$OPT/config/gameservers/quake3/server.cfg"

# ---- 2b. OpenArena (gratis, GPL): hent og pak ud automatisk, så ingen filer skal ind via SSH -----------
OA_DIR="$SRV/engines/openarena"; OA_ZIP="$SRV/installers/openarena-0.8.8.zip"
OA_MD5="${OPENARENA_MD5:-9f353d96d7889c377349d692c3905e5b}"
OA_URLS="${OPENARENA_URLS:-https://downloads.sourceforge.net/project/oarena/openarena-0.8.8.zip http://download.tuxfamily.org/openarena/rel/088/openarena-0.8.8.zip}"
if [ "${OPENARENA_DOWNLOAD:-1}" != "1" ]; then
  say "  OpenArena: automatisk hentning slået fra (OPENARENA_DOWNLOAD=0)"
elif [ -d "$OA_DIR/baseoa" ]; then
  say "  OpenArena: findes allerede i engines/openarena"
else
  say "  OpenArena: henter openarena-0.8.8.zip (ca. 425 MB, gratis, GPL) - kan tage nogle minutter"
  got=0
  for u in $OA_URLS; do
    curl -fL --retry 2 --connect-timeout 20 -o "$OA_ZIP.part" "$u" 2>/dev/null && got=1 && break
  done
  if [ "$got" = 1 ] && [ "$(md5sum "$OA_ZIP.part" | cut -d' ' -f1)" = "$OA_MD5" ]; then
    mv "$OA_ZIP.part" "$OA_ZIP"
    tmp="$(mktemp -d "$SRV/installers/oa-XXXXXX")"
    if unzip -q "$OA_ZIP" -d "$tmp"; then
      top="$(find "$tmp" -maxdepth 1 -mindepth 1 -type d | head -1)"
      [ -d "$top/baseoa" ] || top="$tmp"
      cp -a "$top"/. "$OA_DIR"/ && chown -R "$PUID:$PGID" "$OA_DIR" && chmod -R u=rwX,go=rX "$OA_DIR" && { chmod +x "$OA_DIR"/*.x86_64 2>/dev/null || true; }
      [ -d "$OA_DIR/baseoa" ] && say "  OpenArena: installeret i engines/openarena" || warn "OpenArena: baseoa/ mangler efter udpakning"
    else warn "OpenArena: zip kunne ikke pakkes ud"; fi
    rm -rf "$tmp"
  else
    rm -f "$OA_ZIP.part"
    warn "OpenArena: hentning eller kontrolsum (MD5) fejlede. Hent zip'en selv og pak den ud i engines/openarena (docs/05-spilfiler.md)"
  fi
fi

# ---- 2c. flere gratis spil (Xonotic, Urban Terror, Freedoom): generisk hent + kontrol + udpak ---------
# fetch_free <navn> <flag> <målmappe> <markørfil> <zipnavn> <urls> <kontrol: md5=..;sha256=..;sha512=..;size=..> <ca.størrelse>
fetch_free() {
  name="$1"; flag="$2"; dest="$3"; marker="$4"; zipn="$5"; urls="$6"; checks="$7"; approx="$8"
  if [ "$flag" != "1" ]; then say "  $name: automatisk hentning slået fra"; return 0; fi
  if [ -e "$dest/$marker" ]; then say "  $name: findes allerede"; return 0; fi
  say "  $name: henter $zipn (ca. $approx, gratis) - kan tage nogle minutter"
  zip="$SRV/installers/$zipn"; got=0
  for u in $urls; do
    curl -fL --retry 2 --connect-timeout 20 -o "$zip.part" "$u" 2>/dev/null && got=1 && break
  done
  if [ "$got" != 1 ]; then rm -f "$zip.part"; warn "$name: hentning fejlede (se docs/05-spilfiler.md)"; return 0; fi
  ok=1; oldifs="$IFS"; IFS=';'
  for c in $checks; do
    k="${c%%=*}"; v="${c#*=}"
    case "$k" in
      md5) a="$(md5sum "$zip.part" | cut -d' ' -f1)";;
      sha256) a="$(sha256sum "$zip.part" | cut -d' ' -f1)";;
      sha512) a="$(sha512sum "$zip.part" | cut -d' ' -f1)";;
      size) a="$(wc -c < "$zip.part" | tr -d ' ')";;
      *) a="";;
    esac
    [ "$a" = "$v" ] || { ok=0; warn "$name: kontrol $k passer ikke (fik $a)"; }
  done
  IFS="$oldifs"
  if [ "$ok" != 1 ]; then rm -f "$zip.part"; warn "$name: filen er ikke den forventede og bruges ikke"; return 0; fi
  mv "$zip.part" "$zip"
  tmp="$(mktemp -d "$SRV/installers/dl-XXXXXX")"
  if unzip -q "$zip" -d "$tmp"; then
    top="$(find "$tmp" -maxdepth 1 -mindepth 1 -type d | head -1)"
    [ "$(find "$tmp" -maxdepth 1 -mindepth 1 | wc -l)" = 1 ] && [ -n "$top" ] || top="$tmp"
    cp -a "$top"/. "$dest"/ && chown -R "$PUID:$PGID" "$dest" && chmod -R u=rwX,go=rX "$dest" && chmod +x "$dest"/*.x86_64 "$dest"/xonotic-linux* 2>/dev/null || true
    [ -e "$dest/$marker" ] && say "  $name: installeret i $dest" || warn "$name: $marker mangler efter udpakning"
  else warn "$name: zip kunne ikke pakkes ud"; fi
  rm -rf "$tmp"
  [ "${KEEP_ZIPS:-0}" = "1" ] || rm -f "$zip"      # spar plads: zip'en er ikke længere nødvendig
}
# Urban Terror: MD5 stammer fra SlackBuilds og passede ved første rigtige hentning; SHA-256 er det, vi målte ved den hentning
# (Npackds SHA-256 passede ikke). Ingen af dem er fra udgiveren selv.
XON_VER="0.8.6"
fetch_free "Xonotic" "${XONOTIC_DOWNLOAD:-1}" "$SRV/engines/xonotic" "data" "xonotic-$XON_VER.zip" \
  "${XONOTIC_URLS:-https://dl.xonotic.org/xonotic-$XON_VER.zip https://download.evil-ant-colony.org/xonotic/xonotic-$XON_VER.zip https://dl.illwieckz.net/share/xonotic/release/xonotic-$XON_VER.zip}" \
  "sha512=${XONOTIC_SHA512:-cb39879e96f19abb2877588c2d50c5d3e64dd68153bec3dd1bebedf4d765e506afa419c28381d7005aed664cb1a042571c132b5b319e4308cab67745d996c2a6}" "1,2 GB"
fetch_free "Urban Terror" "${URBANTERROR_DOWNLOAD:-1}" "$SRV/engines/urbanterror" "q3ut4" "UrbanTerror434_full.zip" \
  "${URBANTERROR_URLS:-http://cdn.urbanterror.info/urt/43/releases/zips/UrbanTerror434_full.zip}" \
  "md5=${URBANTERROR_MD5:-9bf7f0092161391697d24f6b004a6c6b};sha256=${URBANTERROR_SHA256:-716669cc6c525663b791852e51ff9c94d96f382be39279dab6084dddacb5a4e7}" "1,5 GB"
fetch_free "Freedoom" "${FREEDOOM_DOWNLOAD:-1}" "$SRV/games/freedoom" "freedoom2.wad" "freedoom-0.13.0.zip" \
  "${FREEDOOM_URLS:-https://github.com/freedoom/freedoom/releases/download/v0.13.0/freedoom-0.13.0.zip}" \
  "size=${FREEDOOM_SIZE:-24143781}" "24 MB"

# ---- 3. kernemoduler til virtuelt input -------------------------------------------------------------
say "[3/5] kernemoduler uinput + uhid"
if [ -d "$MODLOAD_DIR" ]; then printf 'uinput\nuhid\n' > "$MODLOAD_DIR/retro-arcade.conf" && say "  skrev modules-load.d (overlever genstart)"; else warn "modules-load.d ikke monteret - moduler indlæses ikke automatisk ved genstart"; fi
for m in uinput uhid; do modprobe "$m" 2>/dev/null || true; done
for d in /dev/uinput /dev/uhid /dev/fuse; do [ -e "$d" ] && say "  $d findes" || warn "$d mangler (kør 'sudo modprobe uinput uhid' på værten eller tjek /lib/modules)"; done

# ---- 4. inotify ----------------------------------------------------------------------------------------------
say "[4/5] inotify-grænser (>=1024 for to sessioner)"
if [ -d "$SYSCTL_DIR" ]; then printf 'fs.inotify.max_user_instances=1024\nfs.inotify.max_user_watches=524288\n' > "$SYSCTL_DIR/99-retro-arcade.conf" && say "  skrev sysctl.d"; else warn "sysctl.d ikke monteret"; fi
echo 1024   > "$PROC_SYS/fs/inotify/max_user_instances" 2>/dev/null && echo 524288 > "$PROC_SYS/fs/inotify/max_user_watches" 2>/dev/null \
  && say "  anvendt nu" || warn "kunne ikke sætte inotify nu (genstart eller 'sudo sysctl --system')"

# ---- 5. rapport (erstatter phase0-check, kun læsning) ---------------------------------------------
say "[5/5] rapport - brug værdierne som variabler i Dockhand"
ram="$(awk '/MemTotal/{t=$2}/MemAvailable/{a=$2}END{printf "  RAM: %.1f GB i alt, %.1f GB ledig (Gate G2: mindst ca. 2 GB ledig med to sessioner)",t/1048576,a/1048576}' /proc/meminfo)"; say "$ram"
IFACE="$(ip -4 route show default 2>/dev/null | awk '{for(i=1;i<NF;i++) if($i=="dev"){print $(i+1); exit}}')"
GW="$(ip -4 route show default 2>/dev/null | awk '{for(i=1;i<NF;i++) if($i=="via"){print $(i+1); exit}}')"
SUBNET="$( [ -n "$IFACE" ] && ip -4 route show dev "$IFACE" proto kernel scope link 2>/dev/null | awk 'NR==1{print $1}')"
say "  LAN_PARENT_IFACE=${IFACE:-ukendt}"; say "  LAN_SUBNET=${SUBNET:-ukendt}"; say "  LAN_GATEWAY=${GW:-ukendt}"
if [ -e /dev/dri/renderD128 ]; then say "  RENDER_GID=$(stat -c %g /dev/dri/renderD128)  (GPU_RENDER_NODE=/dev/dri/renderD128)"; else warn "/dev/dri/renderD128 findes ikke (ingen Intel iGPU-render-node?)"; fi
[ -n "$IFACE" ] && [ -r "/sys/class/net/$IFACE/wireless" -o -d "/sys/class/net/$IFACE/wireless" ] && warn "$IFACE er trådløs: macvlan virker typisk ikke over wifi"
for v in PLAYER1_IP PLAYER2_IP GAMESERVER_IP OPENARENA_IP; do
  ip="${!v:-}"; [ -z "$ip" ] && continue
  if ping -c1 -W1 "$ip" >/dev/null 2>&1; then warn "$v=$ip svarer allerede på ping (i brug af andet udstyr? Hvis det er din egen kørende container, er det i orden)"; else say "  $v=$ip svarer ikke (ser ledig ud; ping kan ikke fange enheder, der ignorerer ping)"; fi
done
[ -d "$OPT" ] && printf '%s' "$REPORT" > "$OPT/hostprep-report.txt" 2>/dev/null
say "== færdig: $WARN advarsel(er). Rapport gemt i $OPT/hostprep-report.txt. Stacken kan nu slettes (valgfrit). =="
exit 0
