// Brings the live football play from prototypes/ into the franchise game, where a class called Man already exists.
//   node tools/football_live.mjs          makes games/franchise/watch/gridiron/live/ again
//   node tools/football_live.mjs check    says whether what is there is still what it would make
// Never edit those files by hand: change the ones in prototypes/ and run this. It stops when a place it has to hook into is gone.
// A stopgap until the play lives in one place that both load.
import fs from 'fs';
import path from 'path';
const root = path.resolve(path.dirname(new URL(import.meta.url).pathname.replace(/^\/([A-Za-z]:)/, '$1')), '..');
const to = root + '/games/franchise/watch/gridiron/live/';
const from = root + '/prototypes/';
const names = { Man: 'GridBody', Crowd: 'GridCrowd', OvalBall: 'GridBall', Snap: 'GridSnap', ThrowMotion: 'GridThrow', PassRush: 'GridRush', Coverage: 'GridCoverage', DefenseCalls: 'GridCalls', PlayCrew: 'GridCrewBase' };
const files = {
	'ball_sports/body/man.gd': 'grid_body.gd', 'ball_sports/body/crowd.gd': 'grid_crowd.gd', 'ball_sports/balls/oval_ball.gd': 'grid_ball.gd',
	'ball_sports/football/snap.gd': 'grid_snap.gd', 'ball_sports/football/throw_motion.gd': 'grid_throw.gd', 'ball_sports/football/pass_rush.gd': 'grid_rush.gd', 'ball_sports/football/coverage.gd': 'grid_coverage.gd', 'ball_sports/football/defense_calls.gd': 'grid_calls.gd', 'gridiron/play/play_crew.gd': 'grid_crew_base.gd' };
// Who plays, from a roster: call["men"] holds for each team, in the order of the line-up, [inches, pounds, ratings].
const hooks = {
	'ball_sports/football/snap.gd': [
		["\t\t\tvar man := crowd.add(Man.new(place, BUILD[place][0] + taller, roundf(BUILD[place][1] * heavier), its))\n",
		 "\t\t\tvar its_own: Array = call[\"men\"][team][crowd.men.size() - team * 11] if call.has(\"men\") else [BUILD[place][0] + taller, roundf(BUILD[place][1] * heavier), its]\n\t\t\tvar man := crowd.add(Man.new(place, its_own[0], its_own[1], its_own[2]))\n"],
		// What was called: how deep, and who is looked at first, by his number.
		["\tif _first < 0:\n", "\tif _first < 0 and _call.has(\"first\"):\n\t\t_first = _call[\"first\"]\n\t\t_depth = _call[\"depth\"]\n\tif _first < 0:\n"],
		// A passer who can't make up his mind, and one who doesn't see the man who covers.
		["\t\tif _wind < 0.0 and clock > 1.15 and ", "\t\tif _wind < 0.0 and clock > float(_call.get(\"waits\", 1.15)) and "],
		["\t\tvar with: Vector3 = how[\"with\"]\n", "\t\tvar with: Vector3 = how[\"with\"]\n\t\tif _call.has(\"blind\"):\n\t\t\tvar theirs := _reads_wrong(how)\n\t\t\twith += theirs / float(how[\"time\"])\n\t\t\thow[\"to\"] += theirs\n"],
		["\t\tchance *= 0.62\n", "\t\tchance *= 0.62 if not _call.has(\"blind\") else 1.0\n"],
		["\t\t\t\t\tif worth > best:\n", "\t\t\t\t\tif _call.has(\"blind\"):\n\t\t\t\t\t\tworth -= minf(open, 4.0) * 1.8\n\t\t\t\t\tif worth > best:\n"],
		["\n\n## The ball high in front of the throwing shoulder", "\n\n## From where he should throw it to where the nearest defender will be, whom he takes for no danger.\nfunc _reads_wrong(how: Dictionary) -> Vector3:\n\tvar off := Vector3(99, 0, 0)\n\tfor man in crowd.men:\n\t\tif man.team == 1 and not man.limp:\n\t\t\tvar to := _flat(man.middle + man.speed * float(how[\"time\"]) * 0.8 - (how[\"to\"] as Vector3))\n\t\t\tif to.length() < off.length():\n\t\t\t\toff = to\n\treturn off * 0.9 if off.length() < 6.0 else Vector3.ZERO\n\n\n## The ball high in front of the throwing shoulder"]],
	// The men are dressed once for a whole game: GridCrew does that.
	'gridiron/play/play_crew.gd': [[/\nfunc _init\(its: Snap\) -> void:\n(?:\t.*\n|\n(?=\t))+/, "\n"]] };
const made = {};
for (const [file, name] of Object.entries(files)) {
	let text = fs.readFileSync(from + file, 'utf8').replace(/\r\n/g, '\n');
	for (const [old, now] of hooks[file] ?? []) {
		const many = text.split(old).length - 1;
		if (many !== 1) { console.error(`${file}: a hook fits ${many} times instead of once:\n${old}`); process.exit(1); }
		text = text.replace(old, () => now);
	}
	// Only whole names in code: not in comments or in quotes.
	text = text.split('\n').map(line => line.replace(/"(?:[^"\\]|\\.)*"|#.*$|\b[A-Z][A-Za-z]*\b/g, one => /^["#]/.test(one) ? one : names[one] ?? one)).join('\n');
	made[name] = text.replace(/^(class_name .*\nextends .*\n)/, `$1## Made by tools/football_live.mjs from prototypes/${file}. Change that one, not this.\n`);
}
for (const clip of fs.readdirSync(from + 'ball_sports/football/clips')) made['clips/' + clip] = fs.readFileSync(from + 'ball_sports/football/clips/' + clip, 'utf8');
if (process.argv[2] === 'check') {
	const bad = Object.keys(made).filter(name => !fs.existsSync(to + name) || fs.readFileSync(to + name, 'utf8').replace(/\r\n/g, '\n') !== made[name].replace(/\r\n/g, '\n'));
	console.log(bad.length ? 'NOT THE SAME: ' + bad.join(', ') : 'PASS');
	process.exit(bad.length ? 1 : 0);
}
fs.mkdirSync(to + 'clips', { recursive: true });
for (const name in made) fs.writeFileSync(to + name, made[name]);
console.log('made ' + Object.keys(made).length + ' files');
