// Puts the towns of schools.txt into the college leagues of every game: node tools/schools/make.js
// Conferences, levels, schedules and playbooks stay as they are; only who the teams are changes.
const fs = require("fs"), path = require("path");
const at = (...p) => path.join(__dirname, ...p), root = at("..", "..");
const read = f => JSON.parse(fs.readFileSync(f, "utf8"));
const towns = {}, used = new Set();
for (const line of fs.readFileSync(at("schools.txt"), "utf8").split(/\r?\n/)) {
	if (!line || line[0] == "#") continue;
	const [city, state, name, a, b] = line.split("|");
	if (towns[city]) throw Error("twice: " + city);
	towns[city] = { city, state, name, a, b };
}
// Three letters for each, the best known towns first, the same in every game.
for (const t of Object.values(towns)) {
	const words = t.city.toUpperCase().replace(/[^A-Z ]/g, "").split(" "), all = words.join("");
	const tries = [all.slice(0, 3)];
	if (words.length > 2) tries.unshift(words.map(w => w[0]).join("").slice(0, 3));
	if (words.length == 2) tries.push(words[0].slice(0, 2) + words[1][0], words[0][0] + words[1].slice(0, 2));
	for (let i = 1; i < all.length; i++) for (let k = i + 1; k < all.length; k++) tries.push(all[0] + all[i] + all[k]);
	t.id = tries.find(x => x.length == 3 && !used.has(x));
	if (!t.id) throw Error("no letters left for " + t.city);
	used.add(t.id);
}
const names = {};
for (const t of Object.values(towns)) { if (names[t.name]) console.log("same nickname:", t.name); names[t.name] = 1; }
const who = read(at("members.json")), seen = new Set();
// Best town first, and it gets the strongest place of its conference.
function fill(places, list, level) {
	const mine = list.split(",").map(c => { if (!towns[c]) throw Error("no such town: " + c); seen.add(c); return towns[c]; });
	if (mine.length != places.length) throw Error(`${list.slice(0, 40)}: ${mine.length} towns, ${places.length} places`);
	return [...places].sort((a, b) => b[level] - a[level]).map((p, i) => [p, mine[i]]);
}
const once = l => { const s = new Set(); for (const id of l) { if (s.has(id)) throw Error("twice in one league: " + id); s.add(id); } };

const F = path.join(root, "games/franchise/data/clubs.json"), clubs = read(F);
const book = {};
for (const sport of ["football", "baseball"]) {
	const league = clubs[sport + "_college"];
	league.groups.forEach((group, g) => {
		for (const [club, t] of fill(league.clubs.filter(c => c.group == g), who[sport][group], "level")) {
			if (sport == "football" && club.book) (book[club.book] ||= []).push([club.id, t.id]);
			Object.assign(club, { id: t.id, city: t.city, name: t.name, primary: t.a, secondary: t.b, state: t.state });
		}
	});
	once(league.clubs.map(c => c.id));
}
// The academies run the option, as they do in real life. They trade books with whoever has one.
const P = path.join(root, "games/franchise/data/playbooks.json"), books = read(P), foot = clubs.football_college.clubs;
const style = Object.fromEntries(books.college.map(b => [b.id, b.style]));
const option = ["Flexbone Option", "Wishbone"];
const by = c => foot.find(x => x.id == towns[c].id);
const army = ["Annapolis", "West Point", "Colorado Springs"].map(by);
for (const club of army) if (!option.includes(style[club.book])) {
	const other = foot.find(c => !army.includes(c) && option.includes(style[c.book]));
	[club.book, other.book] = [other.book, club.book];
}
for (const b of books.college) if (b.team !== undefined) { const c = foot.find(c => c.book == b.id); if (c) b.team = c.id; }
// Only the changed values are rewritten, so the files keep their layout.
let words = fs.readFileSync(F, "utf8");
for (const sport of ["football", "baseball"]) {
	const start = words.indexOf('"clubs"', words.indexOf('"' + sport + '_college"'));
	let at = start, out = words.slice(0, start);
	for (const club of clubs[sport + "_college"].clubs) {
		const open = words.indexOf("{", at), shut = words.indexOf("}", open);
		let one = words.slice(open, shut);
		for (const key of ["id", "city", "name", "primary", "secondary", "state", "book"]) if (club[key] !== undefined)
			one = one.replace(new RegExp('("' + key + '"\\s*:\\s*)"[^"]*"'), (_, k) => k + JSON.stringify(club[key]));
		out += words.slice(at, open) + one;
		at = shut;
	}
	words = out + words.slice(at);
}
if (JSON.stringify(JSON.parse(words)) != JSON.stringify(clubs)) throw Error("clubs file not written right");
fs.writeFileSync(F, words);
let pages = fs.readFileSync(P, "utf8");
for (const b of books.college) {
	const here = pages.indexOf('"id": "' + b.id + '"') >= 0 ? pages.indexOf('"id": "' + b.id + '"') : pages.indexOf('"id":"' + b.id + '"');
	if (b.team !== undefined) pages = pages.slice(0, here) + pages.slice(here).replace(/("team"\s*:\s*)"[^"]*"/, (_, k) => k + '"' + b.team + '"');
}
if (JSON.stringify(JSON.parse(pages)) != JSON.stringify(books)) throw Error("playbook file not written right");
fs.writeFileSync(P, pages);

const B = path.join(root, "games/basketball/leagues/default/league.json"), text = fs.readFileSync(B, "utf8"), hoops = JSON.parse(text);
for (const c of hoops.conferences) for (const [team, t] of fill(hoops.teams.filter(x => x.conference == c.id), who.basketball[c.id], "prestige"))
	Object.assign(team, { id: t.id, school: t.city, name: t.name, primary: "#" + t.a, secondary: "#" + t.b, state: t.state });
once(hoops.teams.map(t => t.id));
let out = text;
const from = out.indexOf("[", out.indexOf('"teams"')), to = out.lastIndexOf("]");
out = out.slice(0, from) + "[\n" + hoops.teams.map(t => "\t\t" + JSON.stringify(t).replace(/":/g, "\": ").replace(/,"/g, ", \"").replace("{", "{ ").replace(/}$/, " }")).join(",\n") + "\n\t" + out.slice(to);
if (JSON.stringify(JSON.parse(out)) != JSON.stringify(hoops)) throw Error("basketball file not written right");
fs.writeFileSync(B, out);
console.log(Object.keys(towns).length, "towns; not used:", Object.keys(towns).filter(c => !seen.has(c)).join(", ") || "none");
