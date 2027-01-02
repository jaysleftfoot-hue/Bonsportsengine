#!/bin/sh
# Puts one game of this build, with the shared engine as real files, into an installed project.
# sh tools/install.sh <hockey|basketball|franchise> <project folder> <new backup folder>
# The project keeps its own project.godot and any file this build does not have. Every file is backed up before anything is written.
g="$1"; to="$2"; back="$3"
cd "$(dirname "$0")/.." || exit 1
[ -f "$to/project.godot" ] || { echo "no project in $to"; exit 1; }
[ -z "$(git status --porcelain games/$g engine/bse assets)" ] || { echo "commit first"; exit 1; }
[ -n "$back" ] && [ ! -e "$back" ] || { echo "the backup folder must be new"; exit 1; }
mkdir -p "$back" && tar -C "$to" --exclude=./.godot -cf - . | tar -C "$back" -xf - || { echo "backup failed"; exit 1; }
[ "$(cd "$to" && find . -path ./.godot -prune -o -type f -print | wc -l)" = "$(cd "$back" && find . -type f | wc -l)" ] || { echo "backup is not complete"; exit 1; }
list="$(mktemp)"
git ls-files "games/$g" | sed "s#^games/$g/##" | grep -v '^project\.godot$\|^override\.cfg$\|^node_3d\.tscn$\|^x$\|/zz_\|^voice/' > "$list"
tar -C "games/$g" -cf - -T "$list" | tar -C "$to" -xf - || { echo "copy failed"; exit 1; }
grep "^$g " tools/assets.txt | tr -d '\r' | while read -r x part; do git ls-files "assets/$part" | sed 's#^assets/##'; done > "$list.a"
mkdir -p "$to/assets" && tar -C assets -cf - -T "$list.a" | tar -C "$to/assets" -xf - || { echo "assets copy failed"; exit 1; }
mkdir -p "$to/bse" && tar -C engine/bse -cf - . | tar -C "$to/bse" -xf - || { echo "engine copy failed"; exit 1; }
bad=0; while read -r f; do cmp -s "games/$g/$f" "$to/$f" || { echo "differs: $f"; bad=1; }; done < "$list"
while read -r f; do cmp -s "assets/$f" "$to/assets/$f" || { echo "differs: assets/$f"; bad=1; }; done < "$list.a"
diff -rq engine/bse "$to/bse" || bad=1
echo "$g: $(wc -l < "$list") files and the engine, problems: $bad, backup in $back"; exit $bad
