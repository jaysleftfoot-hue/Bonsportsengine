#!/bin/sh
# tools/suites.sh <folder with games/> <where the outputs go> <game.suite>...: runs test suites side by side, three at a time.
# A suite that knows parts can be given one: hockey.skill_tests:league
G="${GODOT:-$USERPROFILE/OneDrive/Desktop/New folder (2)/Godot_v4.8-stable_win64.exe}"
from=$1; to=$2; shift 2; mkdir -p "$to"
one() {
	g=${1%%.*}; t=${1#*.}; part=; case $t in *:*) part=${t#*:}; t=${t%%:*};; esac
	out=$to/$(echo "$1" | tr : .).txt
	[ -n "$GATE" ] && sh "$GATE" </dev/null
	# A test that dies on its first lines never ends by itself: whoever said SCRIPT ERROR and then nothing for a minute is stopped.
	timeout 2400 "$G" --headless --path "$from/games/$g" -s "res://tests/$t.gd" -- $part </dev/null >"$out" 2>&1 &
	runs=$!
	while kill -0 $runs 2>/dev/null; do
		sleep 5
		if grep -q "SCRIPT ERROR" "$out" && [ $(( $(date +%s) - $(stat -c %Y "$out") )) -gt 60 ]; then echo "STOPPED: nothing after a script error" >>"$out"; kill $runs; fi
	done
	wait $runs; code=$?
	echo "$1: exit $code | $(grep "PASSED\|FAILED" "$out" | tail -n 1 | cut -c1-120) | fails $(grep -c '^FAIL' "$out") | script errors $(grep -c 'SCRIPT ERROR' "$out")"
}
for lane in 0 1 2; do
	( n=0; for s in "$@"; do [ $((n % 3)) = $lane ] && one "$s"; n=$((n + 1)); done ) &
	sleep 5
done
wait
