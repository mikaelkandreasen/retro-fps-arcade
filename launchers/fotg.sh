#!/bin/sh
# Godkendt launcher: Fate of the Galaxy via Knossos (FreeSpace Open-starter). Kører i spiller-containeren.
# Forudsætning: Knossos fra FOTG_Linux_2.zip udpakket i /mnt/games/fotg/knossos, og .NET 6-runtime (dotnet) i spillerens session.
# Spillet installeres og opdateres af Knossos selv (bibliotek: /mnt/games/fotg/library).
set -eu
DIR=/mnt/games/fotg/knossos
[ -d "$DIR" ] || { echo "Mappen $DIR mangler (se docs/05-spilfiler.md)" >&2; exit 1; }
BIN=""
for n in Knossos.NET Knossos knossos; do
  f=$(find "$DIR" -maxdepth 2 -type f -name "$n" 2>/dev/null | head -n 1)
  [ -n "$f" ] && BIN="$f" && break
done
[ -n "$BIN" ] || { echo "Knossos-programmet blev ikke fundet i $DIR (udpak FOTG_Linux_2.zip dér)" >&2; exit 1; }
[ -x "$BIN" ] || chmod +x "$BIN" 2>/dev/null || { echo "$BIN er ikke kørbar" >&2; exit 1; }
command -v dotnet >/dev/null 2>&1 || echo "Advarsel: dotnet ikke fundet; Knossos kræver .NET 6-runtime (eller tilsvarende)" >&2
mkdir -p /mnt/saves/fotg /mnt/games/fotg/library
cd "$(dirname "$BIN")"
exec "$BIN" "$@"
