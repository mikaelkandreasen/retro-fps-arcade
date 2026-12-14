#!/bin/sh
# ioquake3 dedicated server entrypoint.
#   /data/baseq3/pak0.pk3  (mounted read-only, user supplied)
#   /config/server.cfg     (mounted read-only)
set -eu
HOMEPATH="${Q3_HOMEPATH:-/home/q3/.q3a}"
mkdir -p "$HOMEPATH/baseq3"
if [ ! -f /data/baseq3/pak0.pk3 ]; then
  echo "[q3] /data/baseq3/pak0.pk3 missing: mount your original game files (see docs/02-dockhand-runbook.md)" >&2
  exit 1
fi
cp /config/server.cfg "$HOMEPATH/baseq3/server.cfg"
exec /usr/lib/ioquake3/ioq3ded \
  +set dedicated 1 \
  +set fs_basepath /data \
  +set fs_homepath "$HOMEPATH" \
  +set net_port "${Q3_PORT:-27960}" \
  +set sv_hostname "${Q3_HOSTNAME:-SAEM Arcade}" \
  +exec server.cfg \
  +map "${Q3_MAP:-q3dm17}"
