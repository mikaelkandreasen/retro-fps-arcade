#!/bin/sh
# OpenArena dedicated server entrypoint.
#   /data    = indholdet af openarena-0.8.8.zip (mountet read-only): oa_ded.x86_64 + baseoa/
#   /config  = server.cfg (read-only)
set -eu
DATA=/data
[ -f "$DATA/oa_ded.x86_64" ] || { [ -f "$DATA/openarena-0.8.8/oa_ded.x86_64" ] && DATA="$DATA/openarena-0.8.8"; } || true
if [ ! -f "$DATA/oa_ded.x86_64" ] || [ ! -d "$DATA/baseoa" ]; then
  echo "[oa] oa_ded.x86_64 og baseoa/ kan ikke findes i /data (= /srv/retro-arcade/engines/openarena på værten). Pak openarena-0.8.8.zip ud dér (docs/05-spilfiler.md)." >&2
  echo "[oa] kører som: $(id)" >&2
  echo "[oa] /data: $(ls -ld /data 2>&1)" >&2
  ls -la /data 2>&1 | head -25 >&2
  sleep 60      # undgå en hurtig genstartsløkke; læs ovenstående og ret filerne
  exit 1
fi
HOMEPATH="${OA_HOMEPATH:-/home/oa/.openarena}"
mkdir -p "$HOMEPATH/baseoa"
cp /config/server.cfg "$HOMEPATH/baseoa/server.cfg"
# zip-filer mister ofte kørselsbitten, og /data er read-only: kør en kopi fra den skrivbare tmpfs
cp "$DATA/oa_ded.x86_64" "$HOMEPATH/oa_ded" && chmod 0755 "$HOMEPATH/oa_ded"
exec "$HOMEPATH/oa_ded" \
  +set dedicated 1 \
  +set fs_basepath "$DATA" \
  +set fs_homepath "$HOMEPATH" \
  +set net_port "${OA_PORT:-27960}" \
  +set sv_hostname "${OA_HOSTNAME:-SAEM Arcade OpenArena}" \
  +exec server.cfg \
  +map "${OA_MAP:-oa_dm1}"
