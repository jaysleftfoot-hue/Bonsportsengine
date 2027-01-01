#!/bin/sh
# go.sh name seconds words: one run of clip_check.gd without a window, its lines into out/name.txt
cd "$(dirname "$0")/.."; export MSYS_NO_PATHCONV=1
G="${GODOT:-$USERPROFILE/OneDrive/Desktop/New folder (2)/Godot_v4.8-stable_win64.exe}"
name=$1; long=$2; shift 2
timeout $long "$G" --headless --path "$(pwd -W)" -s res://tests/clip_check.gd -- "$@" </dev/null 2>&1 | grep -A4 "^CLIP\|^IN\|^OFF\|^JUMP\|SCRIPT ERROR\|Parse" | head -3000 > out/$name.txt
