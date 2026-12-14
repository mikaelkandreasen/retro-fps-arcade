#!/bin/sh
# Godkendt launcher: Freedoom (gratis spildata til en Doom-motor). Kører i spiller-containeren.
# Forudsætning: freedoom2.wad i /srv/retro-arcade/games/freedoom (retro-hostprep henter den)
# OG en Doom-motor: GZDoom, Chocolate Doom eller PrBoom+ (findes i PATH, eller /mnt/engines/gzdoom/gzdoom).
set -eu
WAD=/mnt/games/freedoom/freedoom2.wad
[ -f "$WAD" ] || { echo "freedoom2.wad mangler (se docs/05-spilfiler.md)" >&2; exit 1; }
ENG=""
for e in gzdoom chocolate-doom prboom-plus /mnt/engines/gzdoom/gzdoom; do
  if command -v "$e" >/dev/null 2>&1; then ENG="$e"; break; fi
  [ -x "$e" ] && ENG="$e" && break
done
[ -n "$ENG" ] || { echo "Ingen Doom-motor fundet (installér GZDoom i spillerens session, se docs/05-spilfiler.md)" >&2; exit 1; }
mkdir -p /mnt/saves/freedoom; cd /mnt/saves/freedoom
exec "$ENG" -iwad "$WAD" "$@"
