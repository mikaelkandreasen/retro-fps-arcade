#!/bin/sh
# Godkendt launcher: Xonotic (gratis, GPL). Kører i spiller-containeren.
# Forudsætning: xonotic-0.8.6.zip er udpakket i /srv/retro-arcade/engines/xonotic (retro-hostprep gør det).
set -eu
BASE=/mnt/engines/xonotic
BIN=""
for b in xonotic-linux64-sdl xonotic-linux64-glx; do [ -f "$BASE/$b" ] && BIN="$b" && break; done
{ [ -n "$BIN" ] && [ -d "$BASE/data" ]; } || { echo "Xonotic mangler i $BASE (se docs/05-spilfiler.md)" >&2; exit 1; }
mkdir -p /mnt/saves/xonotic
# engines er read-only og zip-filer mister kørselsbitten: kør en kopi af programfilen
cp -f "$BASE/$BIN" /mnt/saves/xonotic/xonotic-bin
chmod 0755 /mnt/saves/xonotic/xonotic-bin
exec /mnt/saves/xonotic/xonotic-bin -basedir "$BASE" -userdir /mnt/saves/xonotic \
  -fullscreen -width 1280 -height 720 "$@"
