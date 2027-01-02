#!/bin/sh
# Builds a release of everything that is finished: the version of main that is on GitHub, never an unfinished branch.
# sh tools/release/build.sh <version, such as 2027.01.01> <new folder for the files> [what is new, one line]
# <folder>/files then holds BonSportsSetup.exe, release.json and one zip for each part. All of them belong in one GitHub release.
set -e
version="$1"; out="$2"; notes="$3"
cd "$(dirname "$0")/../.."
[ -n "$version" ] && [ -n "$out" ] && [ ! -e "$out" ] || { echo "give a version and a new folder"; exit 1; }
godot="${GODOT:-$USERPROFILE/OneDrive/Desktop/New folder (2)/Godot_v4.8-stable_win64.exe}"
repo="${REPO:-jaysleftfoot-hue/Bonsportsengine}"
from="${FROM:-origin/main}"
mkdir -p "$out/stage" "$out/files"; out="$(cd "$out" && pwd)"; s="$out/stage"
win() { cygpath -w "$1"; }
mix() { cygpath -m "$1"; }
# What only the makers need stays out. So do the settings that give a working copy its own saves.
set -- launcher games assets engine/bse tools/assets.txt ':(exclude)engine/bse/tests' ':(exclude)launcher/tests'
for g in hockey basketball franchise; do
	for x in tests tools bse_sport/tests voice override.cfg x node_3d.tscn PORTING.md RIG_NOTES.md ROADMAP.md make_clubs.js Play.cmd .gitignore .gitattributes .editorconfig; do
		[ -z "$(git ls-tree "$from" "games/$g/$x")" ] || set -- "$@" ":(exclude)games/$g/$x"
	done
done
git archive "$from" -- "$@" | tar -x -C "$s"
for g in launcher games/hockey games/basketball games/franchise; do cp -r "$s/engine/bse" "$s/$g/bse"; done
grep -v '^#' "$s/tools/assets.txt" | tr -d '\r' | while read -r g part; do mkdir -p "$s/games/$g/assets/$part"; cp -r "$s/assets/$part/." "$s/games/$g/assets/$part/"; done
# Only the gallery shows the covers.
for c in "$s"/games/*/assets/*/*/cover; do rm -r "${c:?}"; done
mkdir "$s/show"; ( cd "$s" && for c in assets/*/*/cover; do mkdir -p "show/$c"; cp "$c"/*.webp "show/$c/"; done )
# The hockey test copies always kept their saves here, so everybody's saves are still there.
printf '[application]\n\nconfig/use_custom_user_dir=true\nconfig/custom_user_dir_name="Godot/app_userdata/BonHockey Test"\n' > "$s/games/hockey/override.cfg"
mkdir "$s/runtime" "$s/app"; cp "$godot" "$s/runtime/BonSports.exe"
cat > "$out/license.gd" <<'G'
extends SceneTree
func _initialize() -> void:
	var file := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	file.store_string("BON SPORTS uses Godot Engine.\n\n" + Engine.get_license_text())
	for one: Dictionary in Engine.get_copyright_info():
		file.store_string("\n\n%s\n" % one["name"])
		for bit: Dictionary in one["parts"]:
			file.store_string("  (c) %s\n  License: %s\n" % ["\n  (c) ".join(PackedStringArray(bit["copyright"])), bit["license"]])
	var all := Engine.get_license_info()
	for name: String in all:
		file.store_string("\n\n--- %s ---\n%s\n" % [name, all[name]])
	quit()
G
"$godot" --headless --script "$(mix "$out/license.gd")" -- "$(mix "$s/runtime")/GODOT LICENSE.txt" > "$out/license.txt" 2>&1 || true
[ -s "$s/runtime/GODOT LICENSE.txt" ] || { echo "no Godot license"; exit 1; }
# Each game gets its pictures and models converted here, so nobody has to wait for that.
for g in launcher games/hockey games/basketball games/franchise; do
	( for i in 1 2; do "$godot" --headless --path "$(mix "$s/$g")" --import > "$out/import_$(basename $g).txt" 2>&1 || true; done ) &
done
wait
if grep -aE 'SCRIPT ERROR|Parse Error' "$out"/import_*.txt; then echo "the games have errors"; exit 1; fi
# The program itself, which is the installer too.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$(win tools/release/icon.ps1)" "$(win "$out/icon.ico")"
sed "s#@REPO@#$repo#" tools/release/BonSports.cs > "$out/BonSports.cs"
MSYS_NO_PATHCONV=1 /c/Windows/Microsoft.NET/Framework64/v4.0.30319/csc.exe /nologo /target:winexe /optimize "/win32icon:$(win "$out/icon.ico")" "/win32manifest:$(win tools/release/app.manifest)" /r:System.Web.Extensions.dll /r:System.IO.Compression.dll /r:System.IO.Compression.FileSystem.dll /r:Microsoft.CSharp.dll "/out:$(win "$out/files")\\BonSportsSetup.exe" "$(win "$out/BonSports.cs")"
cp "$out/files/BonSportsSetup.exe" "$s/app/BON SPORTS.exe"
cat > "$s/app/READ ME.txt" <<'R'
BON SPORTS
Start "BON SPORTS.exe". It looks for a new version first and then opens the games.
Your own mods go into the mods folder of each game, in "games". An update never touches them.
Saves are kept somewhere else, so they stay even if you remove the games.
R
pack() { f="$(win "$out/files")\\$1"; d="$2"; shift 2; ( cd "$d" && /c/Windows/System32/tar.exe -a -cf "$f" --exclude '.godot/editor' --exclude '.godot/shader_cache' "$@" ) & }
pack app.zip "$s/app" "BON SPORTS.exe" "READ ME.txt"
pack runtime.zip "$s" runtime
pack launcher.zip "$s" launcher -C "$(mix "$s/show")" assets
for g in hockey basketball franchise; do pack $g.zip "$s" games/$g; done
wait
node - "$version" "$notes" "$(mix "$out/files")" <<'N'
const fs = require('fs'), c = require('crypto'), [, , version, notes, dir] = process.argv
const names = { app: 'the updater', runtime: 'the engine', launcher: 'the main menu', hockey: 'hockey', basketball: 'college basketball', franchise: 'baseball, football and pro basketball' }
const parts = Object.entries(names).map(([id, name]) => {
	const all = fs.readFileSync(`${dir}/${id}.zip`)
	return { name, file: id + '.zip', sha256: c.createHash('sha256').update(all).digest('hex'), size: all.length }
})
fs.writeFileSync(dir + '/release.json', JSON.stringify({ version, notes: notes || '', parts }, null, 1))
for (const p of parts) console.log(p.file, Math.round(p.size / 1e6) + ' MB')
N
echo "release $version of $(git log "$from" -1 --format=%h) is in $out/files"
