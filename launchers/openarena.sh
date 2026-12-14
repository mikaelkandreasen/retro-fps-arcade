#!/bin/sh
# Godkendt launcher: OpenArena (gratis, GPL). Kører i spiller-containeren.
# Forudsætning: indholdet af openarena-0.8.8.zip ligger i /srv/retro-arcade/engines/openarena (docs/05-spilfiler.md).
set -eu
BASE=/mnt/engines/openarena
[ -f "$BASE/openarena.x86_64" ] || { [ -f "$BASE/openarena-0.8.8/openarena.x86_64" ] && BASE="$BASE/openarena-0.8.8"; } || true
[ -f "$BASE/openarena.x86_64" ] && [ -d "$BASE/baseoa" ] || { echo "OpenArena mangler i $BASE (se docs/05-spilfiler.md)" >&2; exit 1; }
mkdir -p /mnt/saves/openarena
# engines er read-only og zip-filer mister kørselsbitten: kør en kopi
cp -f "$BASE/openarena.x86_64" /mnt/saves/openarena/openarena.x86_64
chmod 0755 /mnt/saves/openarena/openarena.x86_64
exec /mnt/saves/openarena/openarena.x86_64 \
  +set fs_basepath "$BASE" \
  +set fs_homepath /mnt/saves/openarena \
  +set r_fullscreen 1 +set r_mode -1 +set r_customwidth 1280 +set r_customheight 720 +set r_swapInterval 1 \
  "$@"
