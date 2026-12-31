#!/bin/sh
# Links the shared engine into every prototype as res://bse. Run it once after a checkout, then open the prototype in Godot.
cd "$(dirname "$0")" || exit 1
for to in */; do
	to="${to%/}"
	[ -f "$to/project.godot" ] || continue
	if [ -e "$to/bse/bse.gd" ]; then echo "$to/bse is linked"; continue; fi
	cmd //c mklink //J "$(cygpath -w "$PWD/$to/bse")" "$(cygpath -w "$PWD/../engine/bse")" >/dev/null && echo "$to/bse linked"
done
