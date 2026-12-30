// Makes every sound of a watched game from nothing: node make_sounds.js <folder>. Mono, 16 bits, 32 kHz.
const fs = require("fs"), path = require("path");
const R = 32000, TAU = Math.PI * 2, out = process.argv[2];
let seed = 1;
const rnd = () => { seed = (seed * 1664525 + 1013904223) >>> 0; return seed / 4294967296; };
const noise = () => rnd() * 2 - 1;
const between = (a, b) => a + (b - a) * rnd();
const make = (s, f) => { const a = new Float32Array(Math.round(s * R)); for (let i = 0; i < a.length; i++) a[i] = f(i / R, i); return a; };
const add = (to, from, at = 0, gain = 1) => { const n = Math.round(at * R); for (let i = 0; i < from.length && i + n < to.length; i++) to[i + n] += from[i] * gain; return to; };
// A resonant filter (state variable, two times oversampled). kind: 0 low, 1 band, 2 high.
function filter(a, freq, q, kind) {
	let low = 0, band = 0; const o = new Float32Array(a.length), d = 1 / q;
	for (let i = 0; i < a.length; i++) {
		const f = 2 * Math.sin(Math.PI * Math.min(typeof freq === "function" ? freq(i / R) : freq, R * 0.3) / (R * 2)); let high = 0;
		for (let k = 0; k < 2; k++) { low += f * band; high = a[i] - low - d * band; band += f * high; }
		o[i] = kind === 0 ? low : kind === 1 ? band * d : high;
	}
	return o;
}
const hiss = s => make(s, noise);
const fade = (a, f) => a.map((v, i) => v * f(i / R));
// A struck thing: partials [frequency, loudness, seconds it rings].
const ring = (s, partials) => make(s, t => partials.reduce((sum, [f, g, d]) => sum + g * Math.sin(TAU * f * t) * Math.exp(-t / d), 0));
const thump = (s, from, to, d) => { let p = 0; return make(s, t => { p += TAU * (to + (from - to) * Math.exp(-t * 28)) / R; return Math.sin(p) * Math.exp(-t / d) * Math.min(t / 0.002, 1); }); };
const click = (s, freq, q, d) => fade(filter(hiss(s), freq, q, 1), t => Math.exp(-t / d));
const drive = (a, g) => a.map(v => Math.tanh(v * g));
// The empty space of an arena: many late, dull echoes.
function hall(a, wet, tail = 1.1) {
	const o = new Float32Array(a.length + Math.round(tail * R)); o.set(a);
	const dull = filter(a, 2600, 0.6, 0), n = 90;
	for (let k = 0; k < n; k++) { const at = 0.018 + tail * 0.8 * Math.pow(rnd(), 1.6); add(o, dull, at, wet * Math.exp(-at * 4.2 / tail) * (rnd() < 0.5 ? -1 : 1) / Math.sqrt(n) * 3); }
	return o;
}
function save(name, a, peak = 0.89, loop = false) {
	let m = 0; for (const v of a) m = Math.max(m, Math.abs(v));
	const b = Buffer.alloc(44 + a.length * 2), end = Math.min(400, a.length >> 2);
	b.write("RIFF", 0); b.writeUInt32LE(36 + a.length * 2, 4); b.write("WAVEfmt ", 8); b.writeUInt32LE(16, 16); b.writeUInt16LE(1, 20); b.writeUInt16LE(1, 22);
	b.writeUInt32LE(R, 24); b.writeUInt32LE(R * 2, 28); b.writeUInt16LE(2, 32); b.writeUInt16LE(16, 34); b.write("data", 36); b.writeUInt32LE(a.length * 2, 40);
	for (let i = 0; i < a.length; i++) b.writeInt16LE(Math.round(a[i] / m * peak * (loop ? 1 : Math.min(1, (a.length - i) / end)) * 32767), 44 + i * 2);
	fs.writeFileSync(path.join(out, name + ".wav"), b);
}
// Its end runs into its start, so that it can go on for ever.
function looped(a, over = 0.5) {
	const n = Math.round(over * R), o = a.slice(0, a.length - n);
	for (let i = 0; i < n; i++) { const w = i / n; o[i] = a[i] * Math.sqrt(w) + a[a.length - n + i] * Math.sqrt(1 - w); }
	return o;
}
const mix = (s, ...parts) => { const o = new Float32Array(Math.round(s * R)); for (const [a, g = 1, at = 0] of parts) add(o, a, at, g); return o; };

// --- Sticks and the puck ---
for (let v = 1; v <= 3; v++) {
	const k = 0.93 + v * 0.045;
	// Taking a pass, or a touch on the blade: a hollow wooden tock.
	save("tap_" + v, hall(mix(0.16, [ring(0.16, [[620 * k, 1, 0.018], [1480 * k, 0.6, 0.011], [2550 * k, 0.3, 0.006]])], [click(0.05, 3200 * k, 1.2, 0.005), 1.1]), 0.1, 0.35), 0.7);
	save("pass_" + v, hall(mix(0.2, [ring(0.2, [[430 * k, 1, 0.024], [1120 * k, 0.6, 0.014], [2100 * k, 0.3, 0.007]])], [click(0.07, 2500 * k, 1, 0.009), 1.2], [thump(0.1, 190, 120, 0.02), 0.5]), 0.12, 0.4), 0.78);
	// A wrist shot: the puck is swept along the ice first, and then snaps off.
	save("wrist_" + v, hall(mix(0.34, [fade(filter(hiss(0.09), 2300, 0.8, 1), t => t / 0.09), 0.5], [click(0.12, 2100 * k, 0.9, 0.014), 1.5, 0.085], [ring(0.2, [[360 * k, 1, 0.03], [980 * k, 0.6, 0.016]]), 1, 0.085], [thump(0.12, 210, 110, 0.03), 0.8, 0.085]), 0.16, 0.5));
	// A slap shot: ice and puck in one crack.
	save("slap_" + v, hall(drive(mix(0.45, [click(0.2, 1700 * k, 0.7, 0.018), 2.4], [click(0.1, 4200, 0.8, 0.006), 1.3], [ring(0.3, [[300 * k, 1, 0.04], [820 * k, 0.8, 0.022], [1900 * k, 0.4, 0.01]]), 1.1], [thump(0.3, 260, 85, 0.05), 1.5]), 1.5), 0.3, 0.9));
	save("clash_" + v, hall(mix(0.2, [ring(0.2, [[880 * k, 1, 0.02], [1730 * k, 0.8, 0.014], [3150 * k, 0.4, 0.008]])], [ring(0.12, [[1010 * k, 0.7, 0.014], [2300 * k, 0.4, 0.008]]), 0.7, 0.028], [click(0.04, 3800, 1, 0.004), 0.9]), 0.12, 0.4), 0.75);
	// --- What the puck hits ---
	save("boards_" + v, hall(drive(mix(0.5, [thump(0.5, 170 * k, 78 * k, 0.09), 1.3], [ring(0.4, [[142 * k, 0.7, 0.1], [233 * k, 0.5, 0.07], [391 * k, 0.4, 0.04]])], [click(0.12, 900 * k, 0.8, 0.018), 1.8]), 1.3), 0.3, 0.9));
	save("glass_" + v, hall(mix(0.55, [ring(0.55, [[247 * k, 0.9, 0.07], [418 * k, 0.8, 0.08], [731 * k, 0.6, 0.06], [1290 * k, 0.35, 0.035]])], [click(0.1, 2400 * k, 0.9, 0.012), 1.4], [fade(filter(hiss(0.4), 1100, 2, 1), t => Math.exp(-t / 0.09) * (0.5 + 0.5 * Math.sin(TAU * 41 * t))), 0.8]), 0.3, 0.9));
	// The iron: everybody in the building knows it.
	save("post_" + v, hall(mix(1.5, [ring(1.5, [[1180 * k, 1, 0.34], [1187 * k, 0.6, 0.3], [2960 * k, 0.7, 0.2], [5240 * k, 0.35, 0.1], [488 * k, 0.4, 0.12]])], [click(0.05, 3600, 1, 0.005), 1.2]), 0.3, 1.2));
	save("pads_" + v, hall(mix(0.3, [thump(0.3, 150 * k, 70, 0.05), 1.5], [fade(filter(hiss(0.2), 620 * k, 0.7, 0), t => Math.exp(-t / 0.022)), 1.6]), 0.2, 0.6), 0.85);
	save("glove_" + v, hall(mix(0.25, [click(0.12, 1250 * k, 0.8, 0.012), 2], [thump(0.2, 240 * k, 120, 0.028), 1.1], [ring(0.1, [[540 * k, 0.6, 0.015]])]), 0.2, 0.6), 0.85);
	save("ice_" + v, hall(mix(0.14, [ring(0.14, [[720 * k, 1, 0.012], [1850 * k, 0.4, 0.007]])], [click(0.04, 2800, 1, 0.004), 0.7]), 0.1, 0.3), 0.6);
	save("net_" + v, mix(0.35, [fade(filter(hiss(0.35), 2700 * k, 0.8, 1), t => Math.min(t / 0.015, 1) * Math.exp(-t / 0.07))], [thump(0.2, 110, 70, 0.04), 0.4]), 0.6);
	// --- Bodies ---
	const pads = fade(filter(hiss(0.3), 480 * k, 0.6, 0), t => Math.exp(-t / 0.03));
	save("hit_" + v, hall(drive(mix(0.45, [thump(0.4, 130 * k, 52 * k, 0.07), 1.8], [pads, 3], [click(0.12, 1100 * k, 0.6, 0.018), 4]), 1.1), 0.22, 0.7));
	// Into the boards with everything he has: they boom, and the glass goes on shaking in its frame.
	const rattle = new Float32Array(Math.round(0.9 * R));
	for (let t = 0.03, gap = 0.021; t < 0.6; t += gap * between(0.85, 1.2), gap *= 1.07) add(rattle, ring(0.09, [[310 * k, 1, 0.02], [690 * k, 0.6, 0.014], [1500 * k, 0.4, 0.007]]), t, Math.exp(-t * 5) * between(0.6, 1));
	save("crunch_" + v, hall(drive(mix(1.0, [thump(0.7, 120 * k, 41 * k, 0.15), 2], [thump(0.5, 210, 88, 0.09), 1], [pads, 2.6], [click(0.18, 850, 0.6, 0.028), 5], [click(0.1, 2300, 0.8, 0.012), 3], [ring(0.4, [[262 * k, 1, 0.09], [447 * k, 0.8, 0.07], [803 * k, 0.5, 0.045]]), 1.1], [rattle, 1.5]), 1.0), 0.45, 1.3));
	save("fall_" + v, hall(mix(0.6, [thump(0.3, 105 * k, 48, 0.06), 1.4], [pads, 1], [fade(filter(hiss(0.55), 1900, 0.6, 1), t => Math.min(t / 0.05, 1) * Math.exp(-t / 0.15)), 0.5, 0.03]), 0.15, 0.5), 0.8);
	// --- Skates ---
	// One push: the edge bites, carves and lets go.
	const push = 0.2 + v * 0.03;
	save("stride_" + v, mix(push, [fade(filter(hiss(push), t => 2100 * k + 2600 * Math.sin(Math.PI * t / push), 1.1, 1), t => Math.pow(Math.sin(Math.PI * Math.min(t / push, 1)), 1.4) * (0.75 + 0.25 * noise()))], [fade(filter(hiss(push), 520, 0.8, 1), t => Math.sin(Math.PI * Math.min(t / push, 1))), 0.35]), 0.6);
	// A hockey stop: snow off both blades.
	save("stop_" + v, hall(mix(0.75, [fade(filter(hiss(0.75), t => 5200 * k - 3300 * t, 0.7, 1), t => Math.min(t / 0.03, 1) * Math.exp(-Math.pow(t / 0.33, 2)) * (0.8 + 0.2 * Math.sin(TAU * 63 * t)))], [fade(filter(hiss(0.6), 950, 1.2, 1), t => Math.min(t / 0.04, 1) * Math.exp(-t / 0.14)), 0.7]), 0.08, 0.4), 0.75);
}
// Blades running over the ice.
save("glide", looped(mix(3.5, [fade(filter(hiss(3.5), 3400, 0.6, 1), t => 0.72 + 0.28 * Math.sin(TAU * 1.7 * t) * Math.sin(TAU * 0.6 * t))], [filter(hiss(3.5), 700, 0.7, 1), 0.4])), 0.6, true);

// --- The building ---
// A pealess whistle: three pipes that beat against each other, with breath in it.
const blow = (s, f) => { const a = make(s, t => { const e = Math.min(t / 0.018, 1) * Math.min(Math.max(s - t, 0) / 0.05, 1), w = 1 + 0.006 * Math.sin(TAU * 11 * t); return e * (Math.sin(TAU * 2790 * f * w * t) + 0.9 * Math.sin(TAU * 3080 * f * t) + 0.8 * Math.sin(TAU * 3430 * f * t)); }); return add(a, fade(filter(hiss(s), 3300, 1.5, 1), t => Math.min(t / 0.02, 1)), 0, 0.5); };
save("whistle_1", hall(blow(0.62, 1), 0.3, 1.2), 0.7);
save("whistle_2", hall(blow(0.4, 1.01), 0.3, 1.2), 0.7);
save("whistle_3", hall(mix(0.95, [blow(0.22, 1)], [blow(0.6, 1), 1, 0.3]), 0.3, 1.2), 0.7);
// The goal horn: three air horns in a chord, slowly getting up to pitch, with all their brass.
const brass = (s, f) => { let p = between(0, 1), q = between(0, 1); return make(s, t => { const bend = 1 - 0.05 * Math.exp(-t * 14) - 0.03 * Math.max(0, t - s + 0.3); p += f * bend / R; q += f * 1.004 * bend / R; return (2 * (p % 1) - 1 + 2 * (q % 1) - 1) * Math.min(t / 0.06, 1) * Math.min(Math.max(s - t, 0) / 0.25, 1); }); };
const horn = s => filter(drive(mix(s, [brass(s, 233.1)], [brass(s, 293.7)], [brass(s, 349.2)], [brass(s, 116.5), 0.8]), 0.7), 2300, 0.8, 0);
save("horn", hall(horn(4.6), 0.5, 1.8));
// The end of a period: one flat, ugly tone.
save("buzzer", hall(filter(drive(make(1.9, t => (Math.sign(Math.sin(TAU * 196 * t)) + Math.sign(Math.sin(TAU * 247.6 * t)) + 0.6 * Math.sign(Math.sin(TAU * 98 * t))) * Math.min(t / 0.01, 1) * Math.min(Math.max(1.9 - t, 0) / 0.05, 1)), 0.9), 2600, 0.7, 0), 0.4, 1.4));

// --- The crowd ---
// One voice: a buzzing throat behind a mouth of two or three resonances.
const VOWELS = { a: [760, 1250, 2600], o: [480, 860, 2450], u: [340, 760, 2300], e: [540, 1750, 2500], y: [330, 2150, 2900] };
function voice(s, pitch, vowel, loud) {
	let p = rnd(); const rough = between(0.01, 0.035);
	const throat = make(s, t => { p += pitch(t) * (1 + noise() * rough * 3) / R; const x = p % 1; return (x < 0.6 ? Math.sin(Math.PI * x / 0.6) : 0) - 0.38 + noise() * 0.12; });
	const size = between(0.92, 1.16), o = new Float32Array(throat.length);
	VOWELS[vowel].forEach((f, i) => add(o, filter(throat, f * size, 6, 1), 0, [1, 0.6, 0.25][i]));
	return fade(o, loud);
}
// People talking, each at his own speed and with pauses.
function talk(s) {
	const o = new Float32Array(Math.round(s * R)), base = rnd() < 0.6 ? between(95, 150) : between(170, 240);
	for (let t = -between(0, 1); t < s;) {
		const n = between(0.11, 0.26);
		if (t >= 0 && t + n < s) { const f = base * between(0.85, 1.25), v = "aoeuy"[Math.floor(rnd() * 5)]; add(o, voice(n, x => f * (1 - 0.15 * x / n), v, x => Math.pow(Math.sin(Math.PI * Math.min(x / n, 1)), 0.7)), t, between(0.4, 1)); if (rnd() < 0.4) add(o, fade(filter(hiss(0.05), 4200, 1, 1), x => Math.sin(Math.PI * Math.min(x / 0.05, 1))), t, 0.25); }
		t += n + (rnd() < 0.15 ? between(0.3, 1.4) : between(0.01, 0.06));
	}
	return o;
}
const far = (a, wet) => hall(filter(a, 3000, 0.6, 0), wet, 1.4);
{
	const s = 9.5, o = new Float32Array(s * R);
	for (let i = 0; i < 90; i++) add(o, talk(s), 0, Math.pow(rnd(), 1.5) + 0.2);
	save("crowd", looped(far(mix(s, [o], [filter(hiss(s), 420, 0.5, 0), 0.9]), 0.5).slice(0, s * R), 1.2), 0.8, true);
}
// Many people making the same noise, each a little early or late. shape: loudness over the time.
function shout(s, count, vowels, low, high, bend, shape, spread) {
	const o = new Float32Array(Math.round(s * R));
	for (let i = 0; i < count; i++) {
		const f = rnd() < 0.62 ? between(low, high) : between(low, high) * 1.75, late = Math.pow(rnd(), 1.5) * spread, long = (s - late) * between(0.65, 1), w = between(3, 6);
		add(o, voice(long, t => f * bend(t / long) * (1 + 0.012 * Math.sin(TAU * w * t)), vowels[i % vowels.length], t => shape(t / long)), late, between(0.35, 1));
	}
	return o;
}
function claps(s, people, shape) {
	const o = new Float32Array(Math.round(s * R)), kinds = [900, 1150, 1400, 1750, 2100].map(f => click(0.03, f, 1.3, 0.005));
	for (let i = 0; i < people; i++) { const every = between(0.19, 0.3), g = between(0.3, 1); for (let t = between(0, 0.5); t < s - 0.1; t += every * between(0.92, 1.08)) add(o, kinds[i % 5], t, g * shape(t / s)); }
	return o;
}
const swell = (up, down) => x => Math.min(x / up, 1) * Math.pow(Math.max(1 - Math.max(x - 0.35, 0) / 0.65, 0), down);
{
	const s = 7.5, roar = fade(filter(hiss(s), 1150, 0.5, 1), t => swell(0.05, 1.2)(t / s));
	save("cheer", far(mix(s, [shout(s, 110, ["a", "a", "e", "o"], 190, 330, x => 0.9 + 0.2 * Math.sin(Math.PI * Math.min(x * 1.6, 1)), swell(0.05, 1.2), 0.5)], [roar, 6], [claps(s, 60, swell(0.2, 0.8)), 5]), 0.5));
}
{
	const s = 2.6;
	// A near miss: up, and down again.
	save("ooh", far(mix(s, [shout(s, 80, ["o", "u", "o"], 170, 270, x => 1.12 - 0.3 * x, swell(0.1, 1.5), 0.25)], [fade(filter(hiss(s), 700, 0.7, 1), t => swell(0.1, 1.5)(t / s)), 2.5]), 0.5), 0.8);
	save("groan", far(mix(s, [shout(s, 70, ["a", "o", "o"], 125, 200, x => 1.05 - 0.38 * x, swell(0.07, 1.3), 0.3)], [fade(filter(hiss(s), 480, 0.7, 1), t => swell(0.1, 1.5)(t / s)), 2]), 0.5), 0.8);
	save("boo", far(shout(3.4, 80, ["u", "u", "o"], 120, 190, x => 1 - 0.1 * x, swell(0.15, 1), 0.7), 0.5), 0.8);
	save("applause", far(mix(4, [claps(4, 110, swell(0.12, 1.1)), 5], [shout(4, 14, ["a", "e"], 200, 330, x => 1 + 0.1 * x, swell(0.2, 2), 1.5), 0.5]), 0.4), 0.75);
}
