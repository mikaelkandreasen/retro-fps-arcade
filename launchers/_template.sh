#!/bin/sh
# TEMPLATE for a new approved launcher. Copy to <game-id>.sh (id = [a-z0-9-]+, same as catalog.json "launcher"),
# then set GAME_ID, ENGINE_BIN and the engine's own arguments. chmod 755.
# Rules: no arguments from the portal, fixed paths only, one process tree (exec the game).
set -eu
GAME_ID="CHANGE-ME"
ENGINE_BIN="/mnt/engines/CHANGE-ME/CHANGE-ME"
mkdir -p "/mnt/saves/$GAME_ID"
exec "$ENGINE_BIN" +set fs_basepath "/mnt/games/$GAME_ID" +set fs_homepath "/mnt/saves/$GAME_ID"
