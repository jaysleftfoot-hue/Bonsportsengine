#!/bin/sh
# tools/godot.sh <game> <script in the game> [arguments]: runs a script of a game without a window.
W="$(cd "$(dirname "$0")/.." && pwd -W 2>/dev/null || pwd)"
G="${GODOT:-$USERPROFILE/OneDrive/Desktop/New folder (2)/Godot_v4.8-stable_win64.exe}"
[ -n "$GATE" ] && sh "$GATE" </dev/null
g=$1; s=$2; shift 2
exec "$G" --headless --path "$W/games/$g" -s "$s" -- "$@" </dev/null
