#!/usr/bin/env bash
# PHASE 0: read-only system survey. Makes NO changes. Safe on a shared, running host.
# Usage: bash phase0-check.sh | tee phase0-$(hostname)-$(date +%F).txt
set -u
sec() { printf '\n===== %s =====\n' "$1"; }
sec SYSTEM;   hostnamectl 2>&1
sec CPU;      lscpu | grep -E "Model name|^CPU\(s\)"
sec MEMORY;   free -h
sec DISK;     lsblk -o NAME,SIZE,FSTYPE,MOUNTPOINTS
sec GPU;      ls -l /dev/dri/ 2>&1; echo "render node gid: $(stat -c %g /dev/dri/renderD128 2>/dev/null || echo n/a)"
sec NETWORK;  ip -br addr; ip -4 route show default
echo "--- candidate parent NIC (must be wired, not wlan):"
dev="$(ip -4 route show default | awk '{print $5; exit}')"; echo "$dev"
case "$dev" in wl*) echo "WARNING: wireless NIC. macvlan does NOT work over Wi-Fi." ;; esac
sec OS;       cat /etc/os-release; echo "kernel: $(uname -r)"
sec CGROUP;   echo "$(stat -fc %T /sys/fs/cgroup)  (expected: cgroup2fs)"
sec DOCKER;   docker --version 2>&1; docker compose version 2>&1
echo "--- docker root mode / snap check:"
docker info --format 'rootless={{.SecurityOptions}}' 2>&1 | head -2
command -v snap >/dev/null && snap list 2>/dev/null | grep -i docker && echo "WARNING: Docker snap detected, use the official apt repo"
sec INPUT-DEVICES; ls -l /dev/uinput /dev/uhid /dev/fuse 2>&1
echo "--- kernel modules:"; lsmod | grep -E '^(uinput|uhid)\b' || echo "uinput/uhid not loaded (host/bootstrap.sh adds modules-load config)"
sec INOTIFY;  echo "max_user_instances=$(cat /proc/sys/fs/inotify/max_user_instances)  (need >=512, >=1024 for 2 sessions)"
sec VAAPI;    command -v vainfo >/dev/null && vainfo 2>&1 | head -20 || echo "vainfo not installed (install intel-media-va-driver-non-free + vainfo after checking GPU generation)"

sec "SHARED-HOST CHECK (this is NOT a dedicated box?)"
echo "running containers: $(docker ps -q 2>/dev/null | wc -l)"
docker ps --format 'table {{.Names}}\t{{.Ports}}' 2>/dev/null | head -40
echo "--- ports already listening (look for 8484 portal, 8483 SHUI, 27960 q3):"
ss -tulnH 2>/dev/null | awk '{print $1, $5}' | sort -u | head -60
echo "--- memory headroom for 2 sessions (MemAvailable):"
awk '/MemAvailable/ {printf "%.1f GiB available\n", $2/1048576}' /proc/meminfo
swapon --show 2>&1

sec "MACVLAN PRE-FLIGHT"
echo "Ping-test the addresses you plan to reserve; they must NOT answer:"
for ip in ${PLAN_IPS:-192.168.1.240 192.168.1.241 192.168.1.242}; do
  if ping -c1 -W1 "$ip" >/dev/null 2>&1; then echo "CONFLICT: $ip answers"; else echo "free:     $ip"; fi
done
echo; echo "Done. No system changes were made."
