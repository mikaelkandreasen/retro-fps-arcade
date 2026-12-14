#!/bin/sh
# Genererer smb.conf og brugeren "arcade" ved start. Hemmeligheder kommer kun fra miljøvariabler.
set -eu
PUID="${PUID:-1000}"; PGID="${PGID:-1000}"
[ "${#SMB_PASSWORD}" -ge 12 ] || { echo "[smb] SMB_PASSWORD mangler eller er kortere end 12 tegn" >&2; exit 1; }
ALLOW="${SMB_ALLOW:-}"
[ -n "$ALLOW" ] || { echo "[smb] SMB_ALLOW (LAN-subnet, fx 192.168.1.0/24) skal sættes" >&2; exit 1; }

getent group "$PGID" >/dev/null || addgroup -g "$PGID" arcade
GRP="$(getent group "$PGID" | cut -d: -f1)"
getent passwd "$PUID" >/dev/null || adduser -D -H -u "$PUID" -G "$GRP" -s /sbin/nologin arcade
USR="$(getent passwd "$PUID" | cut -d: -f1)"

mkdir -p /run/samba /var/lib/samba/private /var/cache/samba /var/log/samba
chmod 700 /var/lib/samba/private
CONF=/run/samba/smb.conf
cat > "$CONF" <<CFG
[global]
  server role = standalone server
  workgroup = ${SMB_WORKGROUP:-WORKGROUP}
  server string = SAEM Arcade
  server min protocol = SMB2_10
  smb encrypt = desired
  disable netbios = yes
  smb ports = 445
  map to guest = never
  restrict anonymous = 2
  hosts allow = 127.0.0.1 ${ALLOW}
  hosts deny = 0.0.0.0/0
  load printers = no
  printing = bsd
  printcap name = /dev/null
  disable spoolss = yes
  passdb backend = tdbsam:/var/lib/samba/private/passdb.tdb
  private dir = /var/lib/samba/private
  lock directory = /run/samba
  state directory = /var/lib/samba
  cache directory = /var/cache/samba
  pid directory = /run/samba
  log file = /var/log/samba/log.%m
  max log size = 1000

[arcade]
  path = /share
  valid users = ${USR}
  read only = no
  browseable = yes
  force user = ${USR}
  force group = ${GRP}
  create mask = 0644
  directory mask = 0755
  follow symlinks = no
  wide links = no
CFG
printf '%s\n%s\n' "$SMB_PASSWORD" "$SMB_PASSWORD" | smbpasswd -a -s "$USR" >/dev/null
echo "[smb] deling \\\\<server>\\arcade klar for bruger '$USR' (kun fra: $ALLOW)"
exec smbd --foreground --no-process-group --debug-stdout -s "$CONF"
