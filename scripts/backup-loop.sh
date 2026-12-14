#!/bin/sh
# Daily scheduler for the retro-backup container (no cron needed).
set -eu
HOUR="${BACKUP_HOUR:-3}"
echo "[backup] scheduler up, daily at ${HOUR}:00 ($(date))"
while :; do
  now_h="$(date +%H | sed 's/^0//')"; now_h="${now_h:-0}"
  if [ "$now_h" -eq "$HOUR" ] && [ ! -f /tmp/.ran-today-"$(date +%F)" ]; then
    rm -f /tmp/.ran-today-*
    touch /tmp/.ran-today-"$(date +%F)"
    /bin/sh /scripts/backup.sh || echo "[backup] FAILED" >&2
  fi
  sleep 300
done
