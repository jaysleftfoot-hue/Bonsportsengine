// Tests the installer and updater with a stand-in for GitHub on this computer, and with small made-up games.
// node tools/release/test.mjs <BonSportsSetup.exe> <new empty folder>
import { createServer } from 'http'; import { createHash } from 'crypto'; import { execFileSync, spawn } from 'child_process'
import fs from 'fs'; import path from 'path'
const [, , setup, dir] = process.argv
if (fs.existsSync(dir)) throw 'the folder must be new'
const home = path.join(dir, 'BON SPORTS'), log = path.join(dir, 'log.txt')
let now = '', mode = '', bad = 0, got = []
const server = createServer((ask, say) => {
	const name = ask.url.slice(1), file = path.join(dir, now, name)
	got.push(name)
	if (mode === 'private') { say.statusCode = 404; return say.end('{}') }
	if (name === 'latest.json') return say.end(JSON.stringify({ tag_name: now, assets: fs.readdirSync(path.join(dir, now)).filter(f => /zip$|release.json/.test(f)).map(f => ({ name: f, browser_download_url: `http://127.0.0.1:${server.address().port}/${f}` })) }))
	let all = fs.readFileSync(file)
	if (mode === 'damaged' && name === 'hockey.zip') { all = Buffer.from(all); all[30] ^= 255 }
	if (mode === 'cut' && name === 'hockey.zip') { say.writeHead(200, { 'content-length': all.length }); say.write(all.subarray(0, 50)); return setTimeout(() => say.destroy(), 100) }
	say.end(all)
})
await new Promise(r => server.listen(0, '127.0.0.1', r))
const release = (version, parts) => {
	const to = path.join(dir, version); fs.mkdirSync(to, { recursive: true })
	const list = Object.entries(parts).map(([name, files]) => {
		const s = path.join(dir, 'src', version, name)
		for (const [f, text] of Object.entries(files)) { fs.mkdirSync(path.dirname(path.join(s, f)), { recursive: true }); text === null ? fs.copyFileSync(setup, path.join(s, f)) : fs.writeFileSync(path.join(s, f), text) }
		execFileSync('C:/Windows/System32/tar.exe', ['-a', '-cf', path.resolve(to, name + '.zip'), ...fs.readdirSync(s)], { cwd: s })
		const all = fs.readFileSync(path.join(to, name + '.zip'))
		return { name, file: name + '.zip', sha256: createHash('sha256').update(all).digest('hex'), size: all.length }
	})
	fs.writeFileSync(path.join(to, 'release.json'), JSON.stringify({ version, notes: '', parts: list }))
	return to
}
const run = (exe, ...more) => new Promise(done => {
	const words = ['--quiet', `--source=http://127.0.0.1:${server.address().port}/latest.json`, `--log=${log}`, ...more]
	got = []; fs.rmSync(log, { force: true })
	const it = spawn(exe, words), late = setTimeout(() => it.kill(), 15000)
	it.on('exit', () => { clearTimeout(late); done(fs.existsSync(log) ? fs.readFileSync(log, 'utf8') : 'it did not finish') })
})
const read = f => { try { return fs.readFileSync(path.join(home, f), 'utf8') } catch { return null } }
const put = (f, t) => { fs.mkdirSync(path.dirname(path.join(home, f)), { recursive: true }); fs.writeFileSync(path.join(home, f), t) }
const check = (what, good, more = '') => { bad += good ? 0 : 1; console.log(good ? 'ok  ' : 'FAIL', what, good ? '' : more) }

const A = { app: { 'BON SPORTS.exe': null, 'READ ME.txt': 'one' }, hockey: { 'games/hockey/main.gd': 'one', 'games/hockey/old/gone.gd': 'x', 'games/hockey/mods/READ.md': 'one', 'games/hockey/mods/mine.json': 'one', 'games/hockey/mods/plain.json': 'one' }, runtime: { 'runtime/BonSports.exe': 'engine' } }
const B = { app: { 'BON SPORTS.exe': null, 'READ ME.txt': 'two' }, hockey: { 'games/hockey/main.gd': 'two', 'games/hockey/new/fresh.gd': 'x', 'games/hockey/mods/READ.md': 'two', 'games/hockey/mods/mine.json': 'two', 'games/hockey/mods/plain.json': 'two' } }
release('v1', A); release('v2', B)
// The engine is the same file in both releases.
fs.copyFileSync(path.join(dir, 'v1/runtime.zip'), path.join(dir, 'v2/runtime.zip'))
const two = JSON.parse(fs.readFileSync(path.join(dir, 'v2/release.json'))); two.parts.push(JSON.parse(fs.readFileSync(path.join(dir, 'v1/release.json'))).parts.find(p => p.name === 'runtime')); fs.writeFileSync(path.join(dir, 'v2/release.json'), JSON.stringify(two))
const exe = path.join(home, 'BON SPORTS.exe')

now = 'v1'; mode = 'private'
let said = await run(setup, `--dir=${home}`); check('a release that is not open is said plainly', /isn't open to you/.test(said), said)
mode = ''; said = await run(setup, `--dir=${home}`); check('installs', /^installed v1/.test(said) && read('games/hockey/main.gd') === 'one' && fs.existsSync(exe), said)
said = await run(exe); check('a second look finds nothing new', said === 'up to date v1' && !got.some(f => /zip/.test(f)), said + got)
put('games/hockey/mods/mine.json', 'my own'); put('games/hockey/mods/new_team.json', 'my team'); put('games/hockey/my notes.txt', 'mine')
now = 'v2'; mode = 'damaged'; said = await run(exe); check('a damaged download changes nothing', /damaged/.test(said) && read('games/hockey/main.gd') === 'one' && read('READ ME.txt') === 'one', said)
mode = 'cut'; said = await run(exe); check('a lost connection changes nothing', /stopped|damaged/.test(said) && read('games/hockey/main.gd') === 'one' && read('READ ME.txt') === 'one', said)
mode = ''; said = await run(exe); check('updates, itself included', /^installed v2/.test(said) && read('games/hockey/main.gd') === 'two' && read('READ ME.txt') === 'two' && read('games/hockey/new/fresh.gd') === 'x', said)
check('loads only the parts that changed', !got.includes('runtime.zip'), got.join())
check('files that are gone from the game are removed', read('games/hockey/old/gone.gd') === null && !fs.existsSync(path.join(home, 'games/hockey/old')))
check('mods the player changed or added stay', read('games/hockey/mods/mine.json') === 'my own' && read('games/hockey/mods/new_team.json') === 'my team' && read('games/hockey/my notes.txt') === 'mine')
check('mods the player did not touch are updated', read('games/hockey/mods/plain.json') === 'two')
// The computer stops in the middle of putting files in place: half is there, the list still says v1.
now = 'v1'; said = await run(exe); now = 'v2'; fs.renameSync(path.join(home, 'installed.json'), path.join(dir, 'kept.json'))
const kept = JSON.parse(fs.readFileSync(path.join(dir, 'kept.json'))); fs.writeFileSync(path.join(home, 'installed.json'), JSON.stringify(kept))
const files = {}; for (const [p, all] of Object.entries(B)) files[p] = Object.keys(all); files.runtime = ['runtime/BonSports.exe']
put('update/new/games/hockey/main.gd', 'two'); put('update/ready.json', JSON.stringify({ version: 'v2', parts: Object.fromEntries(two.parts.map(p => [p.name, p.sha256])), files, mods: {} })); put('games/hockey/new/fresh.gd', 'x')
said = await run(exe); check('an update that was cut off is finished at the next start', said === 'up to date v2' && read('games/hockey/main.gd') === 'two' && !fs.existsSync(path.join(home, 'update')), said)
// A game that is still open: a real program that runs from the runtime folder.
fs.copyFileSync(process.execPath, path.join(home, 'runtime/game.exe')); const game = spawn(path.join(home, 'runtime/game.exe'), ['-e', 'setTimeout(()=>{},60000)']); await new Promise(r => setTimeout(r, 800))
now = 'v1'; said = await run(exe); check('asks to close a game that is open', /still open/.test(said) && read('games/hockey/main.gd') === 'two', said)
game.kill(); await new Promise(r => setTimeout(r, 500)); fs.unlinkSync(path.join(home, 'runtime/game.exe'))
said = await run(setup, `--dir=${home}`, '--uninstall'); check('removing keeps what the player made', said === 'removed' && read('games/hockey/mods/new_team.json') === 'my team' && read('games/hockey/main.gd') === null && !fs.existsSync(exe), said)
console.log(bad ? `RELEASE: ${bad} FAILED` : 'RELEASE: ALL GOOD'); server.close(); process.exit(bad ? 1 : 0)
