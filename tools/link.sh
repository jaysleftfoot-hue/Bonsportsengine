#!/bin/sh
# Links the one shared engine into both games and the launcher as res://bse. Nothing is copied. Run it once after a checkout.
cd "$(dirname "$0")/.." || exit 1
for to in games/hockey games/basketball launcher; do
	[ -d "$to" ] || continue
	if [ -e "$to/bse/bse.gd" ]; then echo "$to/bse is linked"; continue; fi
	cmd //c mklink //J "$(cygpath -w "$PWD/$to/bse")" "$(cygpath -w "$PWD/engine/bse")" >/dev/null && echo "$to/bse linked"
done
