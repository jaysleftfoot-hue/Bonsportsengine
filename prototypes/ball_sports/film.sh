#!/bin/sh
# film.sh name seconds args: films what the prototype shows into out/name.mp4, and a sheet of frames out/name.png.
export MSYS_NO_PATHCONV=1
G="${GODOT:-$USERPROFILE/OneDrive/Desktop/New folder (2)/Godot_v4.8-stable_win64.exe}"
P=$(cd "$(dirname "$0")" && pwd -W)
name=$1; long=$2; shift 2
mkdir -p "$P/out"
timeout 400 "$G" --path "$P" --write-movie "$P/out/$name.avi" --fixed-fps 60 --resolution 1280x720 -- "$@" seconds=$long 2>&1 | grep -E "ERROR|at:|SHOW|MS|drawing"
ffmpeg -loglevel error -y -i "$P/out/$name.avi" -an -c:v libx264 -crf 21 -pix_fmt yuv420p "$P/out/$name.mp4"
ffmpeg -loglevel error -y -i "$P/out/$name.mp4" -vf "fps=${SHEET:-3},scale=480:-1,tile=4x4" -frames:v 1 "$P/out/$name.png"
