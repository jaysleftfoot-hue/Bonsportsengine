#!/bin/sh
# Links the shared engine (res://bse), the franchise game's players and fields (res://watch, res://fonts) and the football play of the
# physics prototype (res://physics) into this program. Nothing is copied.
cd "$(dirname "$0")" || exit 1
mkdir -p physics
for one in "bse ../../engine/bse" "watch ../../games/franchise/watch" "fonts ../../games/franchise/fonts" "physics/balls ../ball_sports/balls" "physics/body ../ball_sports/body" "physics/football ../ball_sports/football"; do
	set -- $one
	[ -e "$1" ] || cmd //c mklink //J "$(cygpath -w "$PWD/$1")" "$(cygpath -w "$PWD/$2")" >/dev/null
	[ -e "$1" ] && echo "$1 linked"
done
