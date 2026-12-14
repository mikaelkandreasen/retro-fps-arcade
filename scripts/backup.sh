#!/bin/sh
# One backup run. Archives configuration, saves, launchers and per-player profile (without caches/libraries).
# Large original game installs and ISO files are intentionally NOT included (back them up separately).
set -eu
umask 077
OUT="${BACKUP_DIR:-/backups}"
KEEP="${BACKUP_KEEP:-14}"
SRC="${BACKUP_SRC:-/src}"
STAMP="$(date +%Y%m%d-%H%M%S)"
FILE="$OUT/retro-arcade-$STAMP.tar.gz"
mkdir -p "$OUT"
cd "$SRC"
tar -czf "$FILE.part" \
  --exclude='players/*/home/.local/share/Steam' \
  --exclude='players/*/home/.cache' \
  --exclude='players/*/journal' \
  --exclude='*/steamapps' \
  --exclude='*/compatdata' \
  opt-config saves launchers players
mv "$FILE.part" "$FILE"
echo "[backup] wrote $FILE ($(wc -c <"$FILE") bytes)"
# retention: keep newest $KEEP archives
ls -1t "$OUT"/retro-arcade-*.tar.gz 2>/dev/null | awk -v k="$KEEP" 'NR>k' | while read -r old; do
  rm -f -- "$old" && echo "[backup] pruned $old"
done
