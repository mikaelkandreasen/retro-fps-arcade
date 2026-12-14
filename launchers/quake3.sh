#!/bin/sh
# EXAMPLE approved launcher for Quake III Arena (ioquake3). Adapt paths after Phase 7 installation.
# Runs inside the player container. The binary is installed by the admin into /mnt/engines (read-only).
# Original game files: /mnt/games/quake3/baseq3/pak0.pk3. Per-player saves/config: /mnt/saves/quake3
set -eu
mkdir -p /mnt/saves/quake3
exec /mnt/engines/ioquake3/ioquake3.x86_64 \
  +set fs_basepath /mnt/games/quake3 \
  +set fs_homepath /mnt/saves/quake3 \
  +set r_fullscreen 1 +set r_mode -1 +set r_customwidth 1280 +set r_customheight 720 +set r_swapInterval 1 \
  "$@"
