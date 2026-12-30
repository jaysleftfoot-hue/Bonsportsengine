const fs = require("fs"), path = require("path");
const [from, like, to] = process.argv.slice(2);
const SR = 32000;
let seed = 7;
const rnd = () => (seed = (seed * 1103515245 + 12345) & 0x7fffffff) / 0x7fffffff;
function read(f) {
	const b = fs.readFileSync(f); let o = 12;
	while (b.toString("latin1", o, o + 4) != "data") o += 8 + b.readUInt32LE(o + 4);
	const n = Math.min(b.readUInt32LE(o + 4), b.length - o - 8) >> 1, x = new Float64Array(n);
	for (let i = 0; i < n; i++) x[i] = b.readInt16LE(o + 8 + i * 2) / 32768;
	return x;
}
function write(f, x) {
	const b = Buffer.alloc(44 + x.length * 2);
	b.write("RIFF", 0); b.writeUInt32LE(36 + x.length * 2, 4); b.write("WAVEfmt ", 8); b.writeUInt32LE(16, 16);
	b.writeUInt16LE(1, 20); b.writeUInt16LE(1, 22); b.writeUInt32LE(SR, 24); b.writeUInt32LE(SR * 2, 28); b.writeUInt16LE(2, 32); b.writeUInt16LE(16, 34);
	b.write("data", 36); b.writeUInt32LE(x.length * 2, 40);
	for (let i = 0; i < x.length; i++) b.writeInt16LE(Math.round(Math.max(-1, Math.min(1, x[i])) * 32767), 44 + i * 2);
	fs.writeFileSync(f, b);
}
const kept = {};
const rec = (id) => kept[id] ??= read(path.join(from, id + ".wav"));
// A stretch of a recording; pitch above 1 is higher and shorter.
function cut(id, at, long, pitch = 1) {
	const x = rec(id), n = Math.round(long * SR / pitch), y = new Float64Array(n);
	for (let i = 0; i < n; i++) { const p = at * SR + i * pitch, k = Math.floor(p), f = p - k; y[i] = (x[k] || 0) * (1 - f) + (x[k + 1] || 0) * f; }
	return y;
}
// The same, starting just before the blow found in the window.
function blow(id, at, window, long, pitch = 1) {
	const x = rec(id), a = Math.round(at * SR), w = Math.round(window * SR); let top = 0;
	for (let i = a; i < a + w; i++) top = Math.max(top, Math.abs(x[i]));
	let i = a; while (Math.abs(x[i]) < top * 0.35) i++;
	return cut(id, Math.max(0, i / SR - 0.004), long, pitch);
}
// Two passes of a one-pole filter.
function low(x, hz) { const a = 1 - Math.exp(-2 * Math.PI * hz / SR); let p = 0, q = 0; return x.map((v) => { p += a * (v - p); q += a * (p - q); return q; }); }
function high(x, hz) { const a = 1 - Math.exp(-2 * Math.PI * hz / SR); let p = 0; return x.map((v) => { p += a * (v - p); return v - p; }); }
function fade(x, rise, fall) {
	const n = x.length, r = rise * SR, f = fall * SR;
	return x.map((v, i) => v * Math.min(1, i / r) * Math.pow(Math.min(1, (n - 1 - i) / f), 1.5));
}
function mix(...parts) {
	const y = new Float64Array(Math.max(...parts.map(([x, , at]) => x.length + Math.round((at || 0) * SR))));
	for (const [x, loud, at] of parts) { const o = Math.round((at || 0) * SR); for (let i = 0; i < x.length; i++) y[o + i] += x[i] * loud; }
	return y;
}
// How loud its loudest twentieth of a second is.
function loud(x) {
	const w = Math.min(x.length, SR / 20); let e = 0, top = 0;
	for (let i = 0; i < x.length; i++) { e += x[i] * x[i]; if (i >= w) e -= x[i - w] * x[i - w]; top = Math.max(top, e); }
	return Math.sqrt(top / w);
}
// Cuts the goal horns: node cut_horns.js <recordings as 32 kHz mono wav> <folder with horn.wav to match> <folder to write to>
// Every horn: its name, the recording, the blasts in it as [from, how long, pitch], the seconds between them, how much of an arena goes round it.
const HORNS = [
	["vancouver", "702099", [[3.6, 7.4]], 0, 0],
	["islanders", "580524", [[4.75, 9.55]], 0, 0],
	["harbour", "573826", [[5.05, 6.75]], 0, 0.3],
	["cruise", "352374", [[5.65, 6]], 0, 0.4],
	["foundry", "188240", [[1.15, 8.3]], 0, 0.4],
	["gulf", "777497", [[0.35, 6.2]], 0, 0.4],
	["express", "591874", [[0, 9.4]], 0, 0.35],
	["lighthouse", "234681", [[0.65, 3.4], [5.15, 3.3]], 0.3, 0.4],
	["queen", "252866", [[0.95, 5.5]], 0, 0.3],
	["privateer", "162350", [[8.3, 4.9]], 0, 0.4],
	["ironclad", "726544", [[1.8, 5.2]], 0, 0.3],
	["trucks", "570603", [[1, 7.6]], 0, 0.4],
	["air", "64476", [[0.45, 6]], 0, 0.45],
	["freight", "866941", [[0.15, 6.1]], 0, 0.35],
	["commuter", "783763", [[1.2, 2.1], [1.2, 2.1], [1.2, 2.4]], 0.25, 0.4],
	["motor", "504565", [[0.75, 2], [15.35, 3.4]], 0.25, 0.45],
	["lake", "99630", [[0.05, 4.4], [0.05, 2.6]], 0.3, 0.35],
	["juggernaut", "328541", [[0, 3.4], [0, 3.4]], 0.15, 0.4],
	["prairie", "788420", [[10, 6.2]], 0, 0.2],
	["summit", "500146", [[2.95, 5.3]], 0, 0.3],
	["falcon", "37914", [[0.35, 2, 1.12], [0.35, 3.9, 1.12]], 0.2, 0.4],
	["aurora", "371290", [[0.1, 3.7], [5.5, 3.5]], 0.25, 0.4],
	["foothills", "346108", [[0.35, 2.4], [0.35, 3.1]], 0.2, 0.45],
	["voyageur", "673668", [[5.2, 5.4]], 0, 0.35],
	["mile_high", "131930", [[0.35, 1.8], [0.35, 1.8], [0.35, 1.9]], 0.2, 0.45],
	["norse", "181949", [[0.2, 2.8], [0.2, 2.8, 0.89]], 0.1, 0.45],
	["surge", "208891", [[1.1, 3.8], [10.9, 3.9]], 0.2, 0.3],
	["rig", "157284", [[1, 5.3]], 0, 0.3],
	["desert", "667749", [[1.5, 2.9], [1.5, 2.9]], 0.15, 0.35],
	["gold_rush", "71778", [[0.5, 2.3], [0.5, 2.3]], 0.2, 0.4],
	["sound", "64601", [[6.2, 7]], 0, 0.3],
	["pacific", "636075", [[0, 5.3]], 0, 0.3],
	["neon", "441223", [[2, 1.6], [9.8, 1.6], [2, 1.6], [9.8, 3.2]], 0.05, 0.45],
	["niagara", "420716", [[0, 5.1]], 0, 0.35],
	["glades", "317386", [[1.2, 3.5], [6, 3.7]], 0.2, 0.4],
	["cape", "882934", [[0, 7.2]], 0, 0.4],
	["ferry", "261847", [[0.15, 2.6], [0.15, 2.6]], 0.2, 0.35],
	["docks", "849648", [[1.2, 3.9], [16.1, 4.6]], 0.2, 0.3],
	["cannon", "135825", [[0.05, 3.7], [0.05, 3.7, 0.84]], 0.1, 0.35],
];
// The hall: many walls, each giving a little back, and less of the high notes every time.
function hall(x, much) {
	if (!much) return x;
	const n = x.length + 2 * SR, wet = new Float64Array(n);
	for (const wall of [1427, 1693, 1933, 2137, 2389, 2647]) {
		const line = new Float64Array(wall); let k = 0, soft = 0;
		for (let i = 0; i < n; i++) { const back = line[k]; soft += 0.45 * (back - soft); line[k] = (i > 640 ? x[i - 640] || 0 : 0) + soft * 0.88; wet[i] += back / 6; k = (k + 1) % wall; }
	}
	const dry = loud(x), w = loud(wet);
	return wet.map((v, i) => (x[i] || 0) + v * much * dry / w);
}
// How loud it is to the ear: the low notes count for less, and only its loudest second counts.
function ear(x) { const y = high(x, 400), w = Math.min(SR, y.length); let e = 0, top = 0; for (let i = 0; i < y.length; i++) { e += y[i] ** 2; if (i >= w) e -= y[i - w] ** 2; top = Math.max(top, e); } return Math.sqrt(top / w); }
const want = ear(read(path.join(like, "horn.wav")));
for (const [name, id, blasts, gap, room] of HORNS) {
	const parts = []; let at = 0;
	for (const [from_, long, pitch] of blasts) { const x = cut(id, from_, long, pitch || 1); parts.push([fade(x, 0.02, room ? 0.12 : 0.9), 1 / loud(x), at]); at += x.length / SR + gap; }
	let x = high(hall(mix(...parts), room), 35);
	x = fade(x, 0.001, room ? 0.8 : 0.3);
	let top = 0; for (const v of x) top = Math.max(top, Math.abs(v));
	const gain = Math.min(want / ear(x), 2.2 / top);
	const y = x.map((v) => { const s = v * gain, a = Math.abs(s); return a < 0.7 ? s : Math.sign(s) * (0.7 + 0.28 * Math.tanh((a - 0.7) / 0.28)); });
	write(path.join(to, "goal_" + name + ".wav"), y);
	console.log(name.padEnd(11), (y.length / SR).toFixed(1) + "s", "ear", (20 * Math.log10(ear(y) / want)).toFixed(1), "of 0; peak gain", (gain * top).toFixed(2));
}
