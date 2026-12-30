#!/bin/sh
# tools/import.sh: lets Godot read all files of both games and the launcher. New classes need it twice.
W="$(cd "$(dirname "$0")/.." && pwd -W 2>/dev/null || pwd)"
G="${GODOT:-$USERPROFILE/OneDrive/Desktop/New folder (2)/Godot_v4.8-stable_win64.exe}"
for to in games/hockey games/basketball launcher; do
	for i in 1 2; do "$G" --headless --path "$W/$to" --import </dev/null 2>&1 | grep -E "ERROR|at:"; done
done
