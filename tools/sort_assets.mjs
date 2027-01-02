// Moves the assets of every game into the one folder `assets/<sport>/<level>`, and what several games use into
// `assets/shared`, once. Then it corrects every path in the code. Run it on a branch from before, right before merging:
// node tools/sort_assets.mjs      It can run again at any time and then only moves what is new.
import fs from 'fs'; import path from 'path'; import { execFileSync as run } from 'child_process'; import { fileURLToPath } from 'url'
process.chdir(path.join(path.dirname(fileURLToPath(import.meta.url)), '..'))
const git = (...a) => run('git', a, { maxBuffer: 1e9 }).toString()
// The first line that fits counts: [folder in the game, folder in assets]
const SAME = ['applause_1', 'applause_2', 'applause_3', 'buzzer', 'cheer_1', 'cheer_2', 'cheer_3', 'crowd', 'whistle_1']
const MAP = {
	hockey: [
		['assets/players/faces/', 'shared/players/faces/'], ['assets/players/materials/', 'shared/players/materials/'], ['assets/players/', 'hockey/pro/players/'],
		...SAME.map(s => [`sounds/${s}.`, `shared/sounds/${s}.`]), ['sounds/', 'hockey/pro/sounds/'],
		['ui/backdrops/', 'hockey/pro/backdrops/'], ['ui/fonts/', 'shared/fonts/'], ['ui/paper/fonts/', 'shared/fonts/'],
		...['cartoon', 'chicago', 'future', 'tampa', 'vintage'].map(t => [`ui/themes/${t}/`, `hockey/pro/themes/${t}/`]), ['match/templates/', 'hockey/pro/templates/'],
	],
	basketball: [
		['assets/players/faces/', 'shared/players/faces/'], ['assets/players/materials/', 'shared/players/materials/'], ['assets/players/', 'shared/body/'],
		['players/fonts/', 'shared/fonts/lettering/'], ['ui/fonts/', 'shared/fonts/'], ['ui/coaches/', 'shared/coaches/'], ['ui/backdrops/', 'basketball/college/backdrops/'], ['sounds/', 'shared/sounds/'],
	],
	franchise: [
		['watch/assets/players/faces/', 'shared/players/faces/'], ['watch/assets/players/materials/', 'shared/players/materials/'], ['watch/assets/players/', 'shared/body/'],
		['watch/assets/gear/', 'baseball/shared/gear/'], ['watch/assets/gloves/', 'baseball/shared/gloves/'], ['watch/assets/', 'shared/wear/'],
		['watch/players/fonts/', 'shared/fonts/lettering/'], ['fonts/', 'shared/fonts/'], ['art/coaches/', 'shared/coaches/'],
		['art/hockey/', 'hockey/pro/cover/'], ['art/basketball/', 'basketball/pro/faces/'], ['art/football/studio.', 'football/pro/studio.'], ['art/football/', 'football/shared/'], ['art/baseball/', 'baseball/shared/'],
		['stage/suit.res', 'shared/wear/suit.res'],
	],
}
const TEXT = /\.(gd|gdshader|gdshaderinc|tscn|tres|cfg|json|md|txt|js|mjs|py|sh|import|godot)$/
let moved = 0, gone = 0, changed = 0
const bad = []
// The cover of a game and its two pictures from the game: art/covers/<sport>_<level>[_<n>].webp
const cover = f => { const m = f.match(/^art\/covers\/([a-z]+)(?:_(pro|college))?(?:_(\d))?\.webp(\.import)?$/); return m && `${m[1]}/${m[2] || 'pro'}/cover/${m[3] ? 'picture_' + m[3] : 'cover'}.webp${m[4] || ''}` }
const where = (game, f) => { if (game === 'franchise' && cover(f)) return cover(f); const hit = MAP[game].find(([a]) => f.startsWith(a)); return hit && hit[1] + f.slice(hit[0].length) }
for (const game in MAP) for (const old of git('ls-files', `games/${game}`).trim().split('\n')) {
	const f = old.slice(`games/${game}/`.length), to = where(game, f)
	if (!to || (/\.(gd|gd\.uid)$/.test(f) && !f.startsWith('ui/themes/')) || !fs.existsSync(old)) continue
	const at = 'assets/' + to
	if (/\/cover\/.*\.import$/.test(at)) { fs.unlinkSync(old); continue }
	if (fs.existsSync(at)) {
		const tidy = p => at.endsWith('.import') ? fs.readFileSync(p, 'utf8').split('[params]')[1].replace(/res:\/\/\S+/g, '') : fs.readFileSync(p, 'latin1')
		if (tidy(old) !== tidy(at)) { bad.push(`${old} differs from ${at}`); continue }
		fs.unlinkSync(old); gone++
	} else { fs.mkdirSync(path.dirname(at), { recursive: true }); fs.renameSync(old, at); moved++ }
	const pic = at.replace(/\.import$/, '')
	if (at.endsWith('.import')) {
		const t = fs.readFileSync(at, 'utf8'); fs.writeFileSync(at, t.replace(/^source_file=.*$/m, `source_file="res://${pic}"`))
	}
}
git('add', '-A', 'games', 'assets')
// Paths in the code of each game. Folders are found with and without a file behind them.
const esc = s => s.replace(/[.*+?^${}()|[\]\\/]/g, '\\$&')
for (const game in MAP) for (const file of git('ls-files', `games/${game}`, game === 'hockey' ? 'assets/hockey' : 'assets/none').trim().split('\n')) {
	if (!TEXT.test(file) || /makehuman/.test(file) || !fs.existsSync(file)) continue
	const before = fs.readFileSync(file, 'utf8')
	let t = before
	for (const [a, b] of MAP[game]) t = t.replace(new RegExp('res://' + esc(a), 'g'), 'res://assets/' + b)
	// In remarks and in the tools for the models the same folders are named without res://.
	for (const [a, b] of MAP[game].filter(([a]) => /assets\/players/.test(a))) t = t.replace(new RegExp('(?<![\\w/])' + esc(a), 'g'), 'assets/' + b)
	if (t !== before) { fs.writeFileSync(file, t); changed++ }
}
console.log(`${moved} files moved, ${gone} double ones gone, ${changed} files of code corrected`)
if (bad.length) { console.log('NOT moved, decide by hand which one is right:\n' + bad.join('\n')); process.exit(1) }
