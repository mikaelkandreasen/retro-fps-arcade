#!/usr/bin/env bash
# OPTIONAL (needed for PROBE_ENABLED=true and for any host-side monitoring of the players):
# macvlan containers cannot talk to their own Docker host. This creates a host-side macvlan
# interface so the host (and bridge containers via the host) can reach the .240/29 range.
# Install: sudo install -m755 host/macvlan-shim.sh /opt/retro-arcade/scripts/ && sudo cp host/arcade-macvlan-shim.service /etc/systemd/system/
#          sudo systemctl enable --now arcade-macvlan-shim
set -euo pipefail
PARENT="${LAN_PARENT_IFACE:-eno1}"; SHIM_IP="${SHIM_IP:-192.168.1.243}"; RANGE="${LAN_IP_RANGE:-192.168.1.240/29}"
case "${1:-up}" in
  up)
    ip link show arcade-shim >/dev/null 2>&1 || ip link add arcade-shim link "$PARENT" type macvlan mode bridge
    ip addr replace "$SHIM_IP/32" dev arcade-shim
    ip link set arcade-shim up
    ip route replace "$RANGE" dev arcade-shim ;;
  down)
    ip link del arcade-shim 2>/dev/null || true ;;
  run)   # container-tilstand (stack retro-hostprep, profil "shim"): hold interfacet oppe, fjern det ved stop
    "$0" up
    trap '"$0" down; exit 0' TERM INT
    echo "[shim] arcade-shim oppe: $SHIM_IP via $PARENT, rute $RANGE"
    while :; do sleep 3600 & wait $!; done ;;
esac
