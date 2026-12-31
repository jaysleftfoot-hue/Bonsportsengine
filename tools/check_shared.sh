#!/bin/sh
# tools/check_shared.sh: the shared engine may not know any sport. Looks for classes of the games and words of a sport in it,
# and whether every game has all the parts that SPORT_MODULE_GUIDE.md asks for. A game whose card says simmed=true has no
# viewer, so it needs no stage and no trials, and this says so.
cd "$(dirname "$0")/.." || exit 1
bad=0
grep -rhoE "^class_name [A-Za-z0-9_]+" games/*/ --include=*.gd --exclude-dir=bse | awk '{print $2}' | sort -u > "${TMPDIR:-/tmp}/names.$$"
if for f in $(git ls-files engine/bse | grep "gd$"); do sed -e "s/\"[^\"]*\"//g" -e "s/#.*//" "$f" | grep -nwFf "${TMPDIR:-/tmp}/names.$$" | sed "s|^|$f:|"; done | grep .; then echo "FAIL  the shared engine names a class of a game"; bad=1; else echo "PASS  the shared engine names no class of a game ($(wc -l < "${TMPDIR:-/tmp}/names.$$") looked for)"; fi
if grep -rniwE "hockey|basketball|baseball|football|soccer|tennis|boxing|puck|rink|court|goalie|quarter|inning" engine/bse --include=*.gd; then echo "FAIL  the shared engine speaks of a sport"; bad=1; else echo "PASS  and speaks of no sport"; fi
for game in games/*/; do
	miss=
	parts="bse_sport/sport.cfg bse_sport/tests/trace.gd bse_sport/tests/reach.gd"; note=
	if grep -q "^simmed=true" "${game}bse_sport/sport.cfg" 2>/dev/null; then note=", but only simmed: no stage and no trials yet"; else parts="$parts bse_sport/stage.tscn bse_sport/trials.gd bse_sport/lab_game.gd"; fi
	for part in $parts; do [ -f "$game$part" ] || miss="$miss $part"; done
	grep -rlq "extends BseReader" "$game/bse_sport" || miss="$miss reader"
	if [ -n "$miss" ]; then echo "FAIL  $game misses:$miss"; bad=1; else echo "PASS  $game has every part$note"; fi
done
exit $bad
