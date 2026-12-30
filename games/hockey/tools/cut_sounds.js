// Cuts the game's sounds out of the recordings named in sounds/CREDITS.txt.
// node cut_sounds.js <folder with the recordings as 32 kHz mono wav> <folder with the sounds to match in loudness> <folder to write to>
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
// Steady noise made of many short overlapping bits of real skating.
function grains(spots, long) {
	const n = long * SR, y = new Float64Array(n), g = 0.18 * SR | 0;
	for (let k = 0; k < long * 45; k++) {
		const [id, a, b] = spots[k % spots.length], x = rec(id), s = (a + rnd() * (b - a - 0.18)) * SR | 0, o = rnd() * n | 0;
		let e = 0; for (let i = 0; i < g; i++) e += x[s + i] * x[s + i];
		const level = 1 / Math.sqrt(e / g + 1e-9);
		for (let i = 0; i < g; i++) y[(o + i) % n] += x[s + i] * level * Math.pow(Math.sin(Math.PI * i / g), 2);
	}
	return y;
}
// Its end runs into its own beginning.
function loop(x, over) {
	const f = over * SR | 0, n = x.length - f, y = x.slice(0, n);
	for (let i = 0; i < f; i++) { const t = i / f; y[i] = x[i] * Math.sqrt(t) + x[n + i] * Math.sqrt(1 - t); }
	return y;
}
// Only the first of two knocks close together.
function once(x, until) { const k = until * SR; return x.map((v, i) => v * (i < k ? 1 : 0.25 + 0.75 * Math.exp(-(i - k) / 60))); }
const out = {};
const many = (name, list) => list.forEach((x, i) => out[`${name}_${i + 1}`] = x);
const stick = "826199";
const bangs = [["416981", 214.62], ["416981", 208.95], ["542621", 80.35], ["416981", 87.64], ["542620", 173.5], ["416981", 74.07], ["542620", 166.6], ["416981", 37.12]];
many("tap", [[0.05, 1], [0.64, 1], [1.52, 1], [0.35, 1.08], [0.92, 1.1], [0.05, 0.92]].map(([t, p]) => fade(once(high(blow(stick, t, 0.12, 0.25, p), 90), 0.035), 0.002, 0.18)));
many("pass", [[stick, 0.35, 0.92], [stick, 0.92, 0.95], [stick, 0.05, 0.88], ["416981", 171.49, 1], ["542620", 162.61, 1], [stick, 1.52, 0.86]].map(([id, t, p]) => fade(once(high(blow(id, t, 0.12, 0.3, p), 90), 0.045), 0.002, 0.2)));
many("clash", [["416981", 15.1], ["542621", 19.33], ["416981", 27.78], ["542620", 112.21], ["542620", 158.69], ["416981", 10.22]].map(([id, t]) => fade(high(blow(id, t, 0.15, 0.32), 250), 0.002, 0.26)));
many("ice", [[1.04, 1], [1.21, 1], [2.11, 1], [1.04, 0.88], [1.21, 1.12]].map(([t, p]) => fade(high(blow(stick, t, 0.1, 0.17, p), 90), 0.002, 0.13)));
many("wrist", [1, 0.93, 1.07, 0.88, 1.13].map((p) => fade(high(cut("826200", 0.31, 0.42, p), 80), 0.03, 0.2)));
many("slap", [1, 0.93, 1.06, 0.88, 1.11].map((p) => fade(high(blow("826198", 1.0, 0.1, 0.8, p), 70), 0.002, 0.6)));
many("boards", bangs.map(([id, t]) => fade(high(blow(id, t, 0.15, 0.85), 60), 0.002, 0.7)));
many("glass", [1, 0.92, 1.08, 0.86, 1.15].map((p) => fade(high(blow("826195", 0.53, 0.1, 0.95, p), 80), 0.002, 0.6)));
many("post", [1, 0.96, 1.05, 0.91, 1.1].map((p) => fade(high(blow("826197", 0.16, 0.1, 1.6, p), 150), 0.002, 0.9)));
// The big check, with a different bang of the boards under it each time.
const check = (p, long, k) => mix([cut("161996", 4.66, long, p), 1], [blow(...bangs[k], 0.15, long * 0.7), [1.2, 1.2, 4, 1.3, 3, 2, 2.5, 2][k], 0.03]);
many("crunch", [[1, 5], [0.9, 0], [1.08, 3], [0.84, 1], [1.15, 7]].map(([p, k]) => fade(high(check(p, 1.5, k), 45), 0.012, 1.0)));
const pillow = [["388035", 0.25], ["190396", 0.3], ["190396", 1.33], ["344669", 0.11], ["190396", 2.72], ["190396", 3.2], ["190396", 2.4], ["190396", 4.33]];
many("hit", [[0.86, 0], [0.78, 2], [0.94, 3], [0.82, 4], [0.9, 5], [0.74, 6]].map(([p, k]) => { const x = cut("161996", 4.68, 0.55, p), y = blow(...pillow[k], 0.15, 0.3, 0.9); return fade(high(mix([low(x, 900), 1.4], [x, 0.25], [low(y, 1800), 0.5 * loud(x) / loud(y)]), 45), 0.008, 0.42); }));
many("fall", [["637241", 0.75, 1, 0.3], ["614064", 0.02, 1, 1.65], ["637241", 0.75, 0.88, 4.75], ["614064", 0.02, 0.9, 5.98]].map(([id, t, p, scrape]) => { const x = low(blow(id, t, 0.12, 0.6, p), 2500), y = high(cut("593623", scrape, 0.5), 300); return fade(high(mix([x, 1], [y, 0.22 * loud(x) / loud(y), 0.08]), 45), 0.003, 0.4); }));
many("glove", [["816984", 0, 0.9], ["813394", 1.04, 0.85], ["164499", 0.2, 0.9], ["816984", 0, 0.78], ["164499", 0.2, 1]].map(([id, t, p]) => fade(high(blow(id, t, 0.12, 0.3, p), 80), 0.002, 0.22)));
many("pads", pillow.map(([id, t]) => fade(high(low(blow(id, t, 0.15, 0.3, 0.92), 2600), 60), 0.002, 0.22)));
many("net", [["816989", 0.08, 1], ["813410", 1.33, 1], ["816989", 0.08, 0.88], ["813410", 1.33, 1.1]].map(([id, t, p]) => fade(high(blow(id, t, 0.15, 0.4, p), 150), 0.002, 0.3)));
many("stride", [["593623", 0.28, 0.42], ["655958", 1.32, 0.38], ["593623", 1.62, 0.36], ["593623", 3.28, 0.4], ["593623", 4.75, 0.42], ["655958", 0.35, 0.36], ["655958", 2.12, 0.4], ["655958", 3.12, 0.4], ["826196", 1.72, 0.4]].map(([id, t, l]) => fade(high(cut(id, t, l), 150), 0.05, 0.2)));
many("stop", [["826196", 4.15, 0.95, 1], ["826202", 0.42, 0.85, 1], ["593623", 2.05, 0.62, 1], ["593623", 3.35, 0.7, 0.95], ["826196", 4.15, 0.95, 1.1], ["826202", 0.42, 0.85, 1.12]].map(([id, t, l, p]) => fade(high(cut(id, t, l, p), 110), 0.05, 0.3)));
many("whistle", [["218318", 0.07, 1.25, 1], ["538422", 0.0, 0.52, 1], ["218318", 0.07, 1.25, 0.96], ["538422", 0.0, 0.52, 0.95]].map(([id, t, l, p]) => fade(high(cut(id, t, l, p), 300), 0.004, 0.25)));
out.glide = high(grains([["593623", 3.35, 4.0], ["826202", 0.5, 1.05], ["593623", 4.8, 5.3], ["655958", 1.3, 1.65]], 4), 200);
// Shouts come from small groups: several of them at once, not quite together, make a full house.
const house = (parts, long) => fade(high(mix(...parts.map(([id, t, l, p, at, v]) => [fade(cut(id, t, l, p), 0.08, 0.5), v || 1, at])), 90).slice(0, long * SR), 0.03, long * 0.4);
const oohs = [["264499", 6.0, 1.7, 1, 0], ["264499", 0.05, 1.5, 0.93, 0.05, 2.2], ["264499", 11.1, 1.7, 1.06, 0.02, 1.6], ["264499", 6.0, 1.7, 0.88, 0.09, 0.9], ["264499", 0.05, 1.5, 1.1, 0.12, 2]];
many("ooh", [house(oohs, 2.3), fade(high(cut("268932", 125.3, 3), 120), 0.15, 1.2), fade(high(cut("268932", 175.6, 3.4), 120), 0.15, 1.2)]);
many("groan", [[["763880", 1.15, 4.8, 1, 0], ["763880", 1.15, 4.8, 0.9, 0.08], ["763880", 6.4, 3.4, 0.95, 0.02], ["763880", 1.15, 4.8, 1.08, 0.13]], [["763880", 6.3, 3.6, 0.94, 0], ["763880", 6.3, 3.6, 1.04, 0.1], ["763880", 1.15, 4.8, 0.87, 0.15]]].map((p) => low(house(p, 3.8), 4500)));
many("boo", [[0.2, 8, 15], [4, 11, 18], [7, 14, 0.5]].map(([a, b, c]) => house([["678539", a, 6, 1, 0], ["678539", b, 6, 0.92, 0.1], ["678539", c, 6, 1.06, 0.2]], 5)));
many("applause", [[0.3, 9, 18], [13, 2, 20], [5, 14, 11]].map(([a, b, c]) => house([["707871", a, 7, 1, 0], ["707871", b, 7, 0.95, 0.1], ["707871", c, 7, 1.05, 0.05]], 6)));
many("cheer", [[2.6, 18.2, 29.5], [28.8, 3.6, 17.8], [17.6, 31, 3]].map(([a, b, c]) => house([[ "730908", a, 9.5, 1, 0], ["730908", b, 7.5, 0.94, 0.1], ["730908", c, 9.5, 1.05, 0.05]], 9)));
// The horn at the end of a period: a clean blast of it held longer, running into the long one with the crowd.
const blast = cut("361436", 63.72, 1.1), wave = 274, held = new Float64Array(2.2 * SR);
for (let i = 0; i < held.length; i++) {
	// Goes back whole waves at a time, one place fading into the other.
	const a = 0.25 * SR, back = wave * 80, f = 3200;
	let p = i, t = 0;
	if (i > a + back) { p = a + (i - a) % back; }
	const into = p - a;
	held[i] = blast[Math.floor(p)];
	if (i > a + back && into < f) { t = into / f; held[i] = blast[Math.floor(p)] * Math.sqrt(t) + blast[Math.floor(p + back)] * Math.sqrt(1 - t); }
}
// The horn itself comes out over the people when waves that repeat are added up.
const long = cut("361436", 93.4, 3.6), clear = long.map((v, i) => (v + (long[i - 69] || 0) + (long[i - 138] || 0) + (long[i - 206] || 0)) / 2.4);
out.buzzer = high(mix([fade(held, 0.01, 1.2), 0.8 / loud(held)], [fade(clear, 0.5, 1.4), 0.7 / loud(clear), 0.1]), 120);
out.crowd = loop(high(cut("706497", 1, 21), 90), 3);
for (const [name, x] of Object.entries(out)) {
	const plain = name.replace(/_\d$/, ""), nth = (+name.slice(-1) - 1) % 3 + 1;
	const old = [`${plain}_${nth}`, plain].map((n) => path.join(like, n + ".wav")).find((f) => fs.existsSync(f)), want = loud(read(old));
	let top = 0; for (const v of x) top = Math.max(top, Math.abs(v));
	// Short knocks may round off at the very top rather than come out quieter.
	const gain = Math.min(want / loud(x), (/slap|boards|crowd|hit/.test(name) ? 3.2 : 1.6) / top);
	write(path.join(to, name + ".wav"), x.map((v) => { const s = v * gain, a = Math.abs(s); return a < 0.7 ? s : Math.sign(s) * (0.7 + 0.28 * Math.tanh((a - 0.7) / 0.28)); }));
	const now = loud(read(path.join(to, name + ".wav")));
	console.log(name.padEnd(10), (x.length / SR).toFixed(2) + "s", "level", (20 * Math.log10(now)).toFixed(1), "was", (20 * Math.log10(want)).toFixed(1), "gain", (20 * Math.log10(gain)).toFixed(0));
}
