#!/usr/bin/env bash
# PHASE 2+3: host preparation. Idempotent. Run from the repository root:  sudo bash host/bootstrap.sh [--dry-run]
# Creates the directory layout, installs helper scripts for the stacks, kernel module + sysctl config.
# It does NOT chown anything recursively (review finding O-03): only directories it creates itself.
set -euo pipefail
DRY=0; [ "${1:-}" = "--dry-run" ] && DRY=1
run() { if [ "$DRY" = 1 ]; then echo "DRY: $*"; else eval "$@"; fi; }
[ "$(id -u)" = 0 ] || [ "$DRY" = 1 ] || { echo "run as root (sudo)"; exit 1; }

PUID="${PUID:-1000}"; PGID="${PGID:-1000}"
REPO="$(cd "$(dirname "$0")/.." && pwd)"
OPT=/opt/retro-arcade; SRV=/srv/retro-arcade

echo "[1/5] directories (owner ${PUID}:${PGID} for data, root for config/launchers)"
run "mkdir -p $OPT/{config/gameservers/quake3,portal,scripts,monitoring,backups}"
run "mkdir -p $SRV/{games,iso,installers,engines,saves,screenshots,logs,launchers,players,run}"
for g in unreal-tournament unreal-tournament-2004 quake2 quake3 counter-strike-15 rtcw contract-jack rune half-life medal-of-honor call-of-duty-2; do
  run "mkdir -p $SRV/games/$g"
done
for p in 1 2; do
  run "mkdir -p $SRV/players/player-$p/{home,state,journal} $SRV/saves/player-$p $SRV/run/player-$p/inbox"
  run "chown $PUID:$PGID $SRV/players/player-$p $SRV/players/player-$p/{home,state,journal} $SRV/saves/player-$p $SRV/run/player-$p"
  # inbox: owned by the game user (can delete markers), sticky + world-writable so the portal (uid 10001) can create them
  run "chown $PUID:$PGID $SRV/run/player-$p/inbox && chmod 1777 $SRV/run/player-$p/inbox"
done
run "chown $PUID:$PGID $SRV/games $SRV/engines $SRV/installers $SRV/iso"
run "chmod 755 $SRV/launchers"
run "chmod 700 $OPT/backups"   # backups can hold Steam login state from the player profiles

echo "[2/5] helper scripts and config"
run "install -m 0755 $REPO/scripts/arcade-launcher.sh $REPO/scripts/backup.sh $REPO/scripts/backup-loop.sh $OPT/scripts/"
run "install -m 0755 $REPO/host/macvlan-shim.sh $OPT/scripts/macvlan-shim.sh"   # installed, NOT enabled (optional, phase 6)
run "install -m 0755 $REPO/launchers/*.sh $SRV/launchers/"
[ -f "$OPT/config/catalog.json" ] || run "install -m 0644 $REPO/portal/config/catalog.json $OPT/config/catalog.json"
[ -f "$OPT/config/gameservers/quake3/server.cfg" ] || run "install -m 0644 $REPO/config/gameservers/quake3/server.cfg $OPT/config/gameservers/quake3/server.cfg"

echo "[3/5] kernel modules for virtual input (Steam Headless needs /dev/uinput and /dev/uhid)"
run "printf 'uinput\nuhid\n' > /etc/modules-load.d/retro-arcade.conf"
run "modprobe uinput || true; modprobe uhid || true"

echo "[4/5] inotify limits (>=1024 for two sessions)"
run "printf 'fs.inotify.max_user_instances=1024\nfs.inotify.max_user_watches=524288\n' > /etc/sysctl.d/99-retro-arcade.conf"
run "sysctl --system >/dev/null"

echo "[5/5] verify"
run "ls -l /dev/uinput /dev/uhid /dev/fuse"
echo "Done. Next: docs/02-dockhand-runbook.md, step 4 (create the stacks in Dockhand)."
