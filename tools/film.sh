#!/bin/sh
# tools/film.sh <game> <lab|exhibition> <seconds> <name> [arguments]: films a stage to out/film/<name>.avi, 30 pictures a second.
W="$(cd "$(dirname "$0")/.." && pwd -W 2>/dev/null || pwd)"
G="${GODOT:-$USERPROFILE/OneDrive/Desktop/New folder (2)/Godot_v4.8-stable_win64.exe}"
[ -n "$GATE" ] && sh "$GATE" </dev/null
g=$1; what=$2; secs=$3; name=$4; shift 4
mkdir -p "$W/out/film"
"$G" --path "$W/games/$g" --resolution 1280x720 --fixed-fps 30 --write-movie "$W/out/film/$name.avi" res://bse_sport/stage.tscn -- $what seconds=$secs "$@" </dev/null 2>&1 | grep -E "ERROR|at:|BSE" | sort | uniq -c | head -12
