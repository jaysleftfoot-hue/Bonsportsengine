#!/bin/sh
# look.sh words: pictures of chosen moments (see clip_look.gd) into out/; then one sheet out/NAME.png of all of them.
cd "$(dirname "$0")/.."; export MSYS_NO_PATHCONV=1
G="${GODOT:-$USERPROFILE/OneDrive/Desktop/New folder (2)/Godot_v4.8-stable_win64.exe}"
n=look; for w in "$@"; do case $w in name=*) n=${w#name=};; esac; done
rm -f out/${n}_[0-9][0-9].png
timeout 110 "$G" --resolution 320x180 --path "$(pwd -W)" -s res://tests/clip_look.gd -- "$@" </dev/null 2>&1 | grep -A3 "^LOOK\|SCRIPT\|Parse" | head -40
ffmpeg -loglevel error -y -framerate 1 -i out/${n}_%02d.png -vf "tile=1x$(ls out/${n}_[0-9][0-9].png | wc -l)" -frames:v 1 out/$n.png
