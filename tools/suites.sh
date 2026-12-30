#!/bin/sh
# tools/suites.sh <folder with games/> <where the outputs go> <game.suite>...: runs test suites side by side, three at a time.
G="${GODOT:-$USERPROFILE/OneDrive/Desktop/New folder (2)/Godot_v4.8-stable_win64.exe}"
from=$1; to=$2; shift 2; mkdir -p "$to"
one() {
	g=${1%%.*}; t=${1#*.}
	[ -n "$GATE" ] && sh "$GATE" </dev/null
	timeout 2400 "$G" --headless --path "$from/games/$g" -s "res://tests/$t.gd" </dev/null >"$to/$1.txt" 2>&1
	code=$?
	echo "$1: exit $code | $(tail -1 "$to/$1.txt" | cut -c1-120) | fails $(grep -c '^FAIL' "$to/$1.txt") | script errors $(grep -c 'SCRIPT ERROR' "$to/$1.txt")"
}
for lane in 0 1 2; do
	( n=0; for s in "$@"; do [ $((n % 3)) = $lane ] && one "$s"; n=$((n + 1)); done ) &
	sleep 5
done
wait
