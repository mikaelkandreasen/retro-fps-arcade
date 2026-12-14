#!/bin/sh
# arcade-launcher.sh: runs INSIDE each player container (autostart in the SHUI session).
#
# Contract (see docs/01-kravspec-v1.1.md, REQ-PORT-05):
#   * The portal only creates EMPTY marker files in $RUN/inbox:  launch__<game-id>  or  stop
#   * This script validates the id ([a-z0-9-]+) and only executes a pre-approved script from
#     $LAUNCHERS/<game-id>.sh (read-only mount, root/admin owned). File CONTENT is never read.
#   * One game at a time per player. A new launch stops the previous game first.
set -u
RUN="${ARCADE_RUN:-/arcade/run}"
LAUNCHERS="${ARCADE_LAUNCHERS:-/arcade/launchers}"
INBOX="$RUN/inbox"
PIDFILE="$RUN/current.pid"
LOG="$RUN/launcher.log"
POLL="${ARCADE_POLL_SECONDS:-1}"

log() { printf '%s %s\n' "$(date '+%F %T')" "$*" >>"$LOG"; }

trim_log() {
  [ -f "$LOG" ] && [ "$(wc -l <"$LOG")" -gt 500 ] && tail -n 200 "$LOG" >"$LOG.tmp" && mv "$LOG.tmp" "$LOG"
  return 0
}

stop_game() {
  [ -f "$PIDFILE" ] || return 0
  pid="$(cat "$PIDFILE" 2>/dev/null)"
  rm -f "$PIDFILE"
  case "$pid" in ''|*[!0-9]*) return 0 ;; esac
  if kill -0 "$pid" 2>/dev/null; then
    log "stop pid=$pid"
    kill -TERM -- "-$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    i=0
    while kill -0 "$pid" 2>/dev/null && [ "$i" -lt 10 ]; do sleep 1; i=$((i + 1)); done
    kill -KILL -- "-$pid" 2>/dev/null || true
  fi
}

start_game() {
  id="$1"
  script="$LAUNCHERS/$id.sh"
  if [ ! -f "$script" ] || [ ! -x "$script" ]; then
    log "reject id=$id (no approved launcher script)"
    return 0
  fi
  stop_game
  setsid "$script" >>"$LOG" 2>&1 &
  echo "$!" >"$PIDFILE"
  log "start id=$id pid=$!"
}

mkdir -p "$INBOX"
log "launcher up (inbox=$INBOX)"
while :; do
  for f in "$INBOX"/*; do
    [ -e "$f" ] || continue
    name="$(basename "$f")"
    rm -f -- "$f"
    case "$name" in
      stop) stop_game ;;
      launch__*)
        id="${name#launch__}"
        case "$id" in
          ''|*[!a-z0-9-]*) log "reject malformed name: $name" ;;
          *) start_game "$id" ;;
        esac ;;
      *) log "ignore unknown marker: $name" ;;
    esac
  done
  trim_log
  sleep "$POLL"
done
