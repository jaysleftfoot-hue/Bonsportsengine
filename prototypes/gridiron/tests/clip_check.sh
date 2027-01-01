#!/bin/sh
# clip_check.sh [run seeds] [pass seeds] [every] : clipping of drawn surfaces in two runs at once, then PASS or FAIL per rule. Few ticks looked at are quick, all frames of the ball are always looked at.
cd "$(dirname "$0")/.."; export MSYS_NO_PATHCONV=1
G="${GODOT:-$USERPROFILE/OneDrive/Desktop/New folder (2)/Godot_v4.8-stable_win64.exe}"
# Real skin weights exist only with a window; take them again whenever clothes, bodies or JointSkin change (delete out/clip_skins.bin and out/clip_worn.bin).
[ -f out/clip_skins.bin ] || timeout 180 "$G" --path "$(pwd -W)" -s res://tests/clip_check.gd -- skins </dev/null 2>&1 | grep "^CLIP\|SCRIPT"
[ -f out/clip_worn.bin ] || sh tests/go.sh clip_first 300 run seeds=2 until=-0.9
sh tests/go.sh clip_run 1500 run seeds=${1:-2,10} every=${3:-20} after=2.5 &
sh tests/go.sh clip_pass 1500 pass seeds=${2:-14,3} every=${3:-20} after=2.5 &
wait
node tests/clip_verdict.mjs out/clip_run.txt out/clip_pass.txt
