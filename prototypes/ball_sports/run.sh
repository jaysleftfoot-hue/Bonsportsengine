#!/bin/sh
# run.sh [seconds] script.gd [args]: runs a test without a window.
export MSYS_NO_PATHCONV=1
G="${GODOT:-$USERPROFILE/OneDrive/Desktop/New folder (2)/Godot_v4.8-stable_win64.exe}"
P=$(cd "$(dirname "$0")" && pwd -W)
s=$1; f=$2; shift 2
timeout $s "$G" --headless --path "$P" -s "$f" -- "$@" 2>&1 | grep -v "^Godot Engine\|^$"
