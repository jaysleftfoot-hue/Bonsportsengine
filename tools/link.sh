#!/bin/sh
# Links the one shared engine into every game and the launcher as res://bse, and the assets each game needs as res://assets.
# Nothing is copied. Run it once after a checkout.
cd "$(dirname "$0")/.." || exit 1
for to in games/* launcher; do
	[ -d "$to" ] || continue
	if [ -e "$to/bse/bse.gd" ]; then echo "$to/bse is linked"; continue; fi
	cmd //c mklink //J "$(cygpath -w "$PWD/$to/bse")" "$(cygpath -w "$PWD/engine/bse")" >/dev/null && echo "$to/bse linked"
done
grep -v '^#' tools/assets.txt | tr -d '\r' | while read -r g part; do
	to="games/$g/assets/$part"
	[ -d "assets/$part" ] || continue
	[ -e "$to" ] && continue
	mkdir -p "$(dirname "$to")"
	cmd //c mklink //J "$(cygpath -w "$PWD/$to")" "$(cygpath -w "$PWD/assets/$part")" >/dev/null </dev/null && echo "$to linked"
done
