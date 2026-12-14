#!/bin/sh
# Godkendt launcher: Urban Terror 4.3.4 (gratis). Kører i spiller-containeren.
# Forudsætning: UrbanTerror434_full.zip er udpakket i /srv/retro-arcade/engines/urbanterror (retro-hostprep gør det).
set -eu
BASE=/mnt/engines/urbanterror
BIN=""
for b in "$BASE"/Quake3-UrT.x86_64 "$BASE"/Quake3-UrT.*64 "$BASE"/ioUrbanTerror.x86_64; do [ -f "$b" ] && BIN="$b" && break; done
{ [ -n "$BIN" ] && [ -d "$BASE/q3ut4" ]; } || { echo "Urban Terror mangler i $BASE (se docs/05-spilfiler.md)" >&2; exit 1; }
mkdir -p /mnt/saves/urbanterror
cp -f "$BIN" /mnt/saves/urbanterror/urt-bin
chmod 0755 /mnt/saves/urbanterror/urt-bin
exec /mnt/saves/urbanterror/urt-bin +set fs_basepath "$BASE" +set fs_homepath /mnt/saves/urbanterror \
  +set r_fullscreen 1 +set r_mode -1 +set r_customwidth 1280 +set r_customheight 720 +set r_swapInterval 1 "$@"
