// Makes the hard and padded gear: node gear.js <folder>. Writes one .bin for each piece for bake_gear.gd. Millimetres.
// After photos of a catcher's hockey-style helmet, plated chest protector and double-knee leg guards, and an umpire's mask.
// Vertex color: shade, second color, dark, how hard and glossy it is. Second color and dark together are bare steel.
const { clamp, mix, smooth, add, sub, unit, bump, soft, poly, Work, dome } = require('./sculpt.js');
const STEEL = [1, 1, 1, 1], DARK = [0.9, 0, 1, 0.25], PIPE = [1, 1, 0, 0.3], CLOTHDARK = [0.8, 0, 1, 0];
const table = (rows, v) => { let i = 0; while (i < rows.length - 2 && v > rows[i + 1][0]) i++; const a = rows[i], b = rows[i + 1], t = smooth(a[0], b[0], v); return a.map((x, k) => mix(x, b[k], t)); };
const wave = (a, b, x) => Math.exp(-(((x - a) / b) ** 2));
const line = (u, v, a, b) => { const x = b[0] - a[0], y = b[1] - a[1], t = clamp(((u - a[0]) * x + (v - a[1]) * y) / (x * x + y * y), 0, 1); return Math.hypot(u - a[0] - x * t, v - a[1] - y * t); };
const knob = (w, p, n, r, tone = STEEL) => { for (const [h, q] of [[0, 1], [1, 0.75]]) w.cord([add(p, n, r * 0.45 * h - 1), add(p, n, r * 0.45 * (h + 1) - 1)], r * q, r * q, tone, null, 9); };

// The head from above: u to his left, v to the back, both in hundredths of a radian from the top. Straight sides below the ears.
function headBend(X, Y, Z, low = 0.72) {
  return (u, v) => {
    const r = Math.hypot(u, v) / 100, a = Math.atan2(u, -v), s = r < Math.PI / 2 ? Math.sin(r) : mix(Math.sin(r), 1, low);
    return [X * s * Math.sin(a), Y * Math.cos(r), Z * s * Math.cos(a)];
  };
}
const turnOf = (u, v) => Math.atan2(u, -v), down = (Y, y) => Math.acos(clamp(y / Y, -0.98, 1)) * 100;
// The edge of something on the head: rows of [turn from the front in degrees, height in mm], the same on both sides or not.
function edge(Y, rows, other = rows) { return (u, v) => { const a = turnOf(u, v) * 180 / Math.PI; return down(Y, table(a > 0 ? rows : other, Math.abs(a))[1]) - Math.hypot(u, v); }; }

function shell(w, box, inside, high, tone, inner = 0, step = 5) {
  const rings = w.sheet(box, step, inside, high, tone);
  w.sheet(box, step * 1.4, inside, () => inner, () => [0.5, 0, 1, 0], true);
  return rings.sort((a, b) => b.length - a.length);
}
const HEAD = [-260, -260, 260, 260];

function catcherHelmet() {
  const Y = 122, w = new Work(headBend(101, Y, 124));
  const rim = edge(Y, [[0, 14], [38, 12], [58, -8], [74, -62], [92, -92], [128, -88], [180, -74]]);
  // Long vents beside the crown, over the ears and at the back, sunk into raised plates.
  const vents = [[[40, -46], [52, -4], 8], [[-40, -46], [-52, -4], 8], [[34, 36], [30, 74], 7], [[-34, 36], [-30, 74], 7], [[104, -36], [112, 14], 7], [[-104, -36], [-112, 14], 7], [[112, 44], [92, 84], 6], [[-112, 44], [-92, 84], 6]];
  const vent = (u, v) => Math.min(...vents.map(([a, b, r]) => line(u, v, a, b) - r));
  const crown = (u, v) => 26 + 10 * smooth(-120, 60, v) - Math.abs(u), side = (u, v) => Math.min(Math.abs(u) - 66, 132 - Math.abs(u), 118 - v, v + 74);
  const high = (u, v) => {
    const d = rim(u, v), q = vent(u, v);
    let h = 4 + 4 * dome(d, 6) + 4.5 * smooth(0, 5, crown(u, v)) + 3.6 * smooth(0, 5, side(u, v));
    h += 2.4 * smooth(9, 3, Math.abs(d - 9));
    return Math.max(h - 7 * smooth(2.5, -1.5, q), 0) * smooth(-1, 3, d);
  };
  shell(w, HEAD, rim, high, (u, v) => { const q = vent(u, v), c = Math.min(Math.abs(crown(u, v) - 1), Math.abs(side(u, v) - 1)); return [(0.62 + 0.38 * smooth(0, 5, c)) * (0.7 + 0.3 * smooth(0, 6, q)), 0, smooth(1.5, -1, q), 1]; }, 0, 4);
  // The cage stands on its own round surface in front of the face.
  const face = (a, y) => { const [, x, z] = table([[-172, 52, 128], [-150, 66, 146], [-110, 84, 154], [-60, 98, 153], [6, 104, 142]], y), q = a * Math.PI / 180; return [x * Math.sin(q), y, z * Math.cos(q) - 4 + 4 * Math.cos(q)]; };
  const bar = (list, r = 2.7, closed = false) => w.cord(w.curve(list.map(p => face(...p)), 6), r, r, STEEL, null, 8, closed);
  const both = (list, r) => { bar(list, r); bar(list.map(([a, y]) => [-a, y]), r); };
  bar([[-74, -4], [-60, 7], [-30, 9], [0, 10], [30, 9], [60, 7], [74, -4]], 3.1);
  bar([[-74, 6], [-50, 15], [0, 18], [50, 15], [74, 6]], 2.6);
  both([[74, -4], [77, -26], [73, -50], [60, -92], [46, -130], [26, -156], [0, -163]], 3.1);
  bar([[-76, -40], [-45, -45], [0, -47], [45, -45], [76, -40]], 3.0);
  bar([[-68, -70], [-35, -79], [0, -82], [35, -79], [68, -70]]);
  bar([[-58, -98], [-30, -108], [0, -110], [30, -108], [58, -98]]);
  bar([[-46, -128], [-24, -135], [0, -137], [24, -135], [46, -128]]);
  both([[44, 14], [44, -44], [40, -100], [34, -148]]); both([[15, -46], [15, -100], [13, -160]]);
  for (const s of [1, -1]) for (const [a, y] of [[52, 18], [22, 22]]) { const p = face(a * s, y); knob(w, add(p, unit(p), -3), unit([p[0], 0, p[2]]), 6); }
  // The cup for the chin, and the strap under it.
  const cup = new Work((u, v) => { const p = face(u, v), k = 0.86; return [p[0] * k, p[1], p[2] * k - 4]; });
  const pad = (u, v) => Math.min(46 - Math.abs(u), v + 158 - 0.012 * u * u, -104 - v - 0.010 * u * u);
  cup.sheet([-60, -170, 60, -95], 4, pad, (u, v) => 11 * dome(pad(u, v), 12), (u, v) => [0.65 + 0.35 * smooth(0, 8, pad(u, v)), 0, v < -140 ? 1 : 0, 0.15]);
  cup.sheet([-60, -170, 60, -95], 6, pad, () => 0, () => [0.4, 0, 1, 0], true);
  join(w, cup); w.save('catcher_helmet');
}
function join(w, more) { const from = w.p.length; for (const x of ['p', 'n', 'uv', 'c']) for (const y of more[x]) w[x].push(y); for (const x of more.i) w.i.push(x + from); }

function umpireMask() {
  const w = new Work((u, v) => [u, v, 0]);
  const face = (a, y) => { const [, x, z] = table([[-166, 44, 122], [-140, 66, 140], [-90, 92, 150], [-30, 104, 150], [40, 98, 140], [72, 70, 118]], y), q = a * Math.PI / 180; return [x * Math.sin(q), y, z * Math.cos(q)]; };
  const BLACK = [1, 0, 1, 1], bar = (list, r = 2.8, closed = false) => w.cord(w.curve(list.map(p => face(...p)), 6), r, r, BLACK, null, 8, closed);
  const both = (list, r) => { bar(list, r); bar(list.map(([a, y]) => [-a, y]), r); };
  both([[0, 68], [34, 60], [58, 34], [70, 0], [72, -40], [64, -90], [48, -130], [24, -154], [0, -160]], 3.2);
  bar([[-68, 8], [-34, 14], [0, 16], [34, 14], [68, 8]], 3.1); bar([[-70, -4], [-34, 3], [0, 5], [34, 3], [70, -4]], 2.8);
  bar([[-71, -46], [-35, -52], [0, -54], [35, -52], [71, -46]], 3.1); bar([[-66, -78], [-34, -88], [0, -90], [34, -88], [66, -78]]); bar([[-52, -118], [-26, -126], [0, -128], [26, -126], [52, -118]]);
  both([[16, 66], [18, 40], [22, 14]]); both([[15, -53], [15, -90], [12, -157]]); both([[40, -52], [38, -90], [32, -146]]);
  // The loops beside the ears.
  for (const s of [1, -1]) w.cord(w.curve([face(68 * s, 10), [112 * s, 14, 62], [128 * s, -6, 40], [126 * s, -34, 40], [108 * s, -48, 60], face(70 * s, -46)], 6), 2.8, 2.8, BLACK, null, 8);
  // Leather pads on the forehead and along both cheeks down to the chin.
  const pads = new Work((u, v) => { const p = face(u, v), k = 0.84; return [p[0] * k, p[1], p[2] * k - 2]; });
  const brow = (u, v) => Math.min(50 - Math.abs(u), v - 14 - 0.003 * u * u, 54 - v - 0.006 * u * u) * 1.0;
  const cheek = (u, v) => 17 - Math.min(line(Math.abs(u), v, [60, -28], [54, -86]), line(Math.abs(u), v, [54, -86], [24, -134]), line(Math.abs(u), v, [24, -134], [0, -140]));
  for (const [f, box, seams] of [[brow, [-60, 8, 60, 60], [-18, 18]], [cheek, [-84, -164, 84, -4], []]]) {
    pads.sheet(box, 3.4, f, (u, v) => 17 * dome(f(u, v), 13) - seams.reduce((s, x) => s + 6 * wave(x, 3, u), 0), (u, v) => [(0.6 + 0.4 * smooth(0, 7, f(u, v))) * seams.reduce((s, x) => s - 0.35 * wave(x, 2.5, u), 1), 1, 0, 0.35]);
    pads.sheet(box, 6, f, () => -3, () => [0.5, 0, 1, 0], true);
  }
  join(w, pads);
  // The harness round the cap.
  for (const y of [34, -6]) w.cord([...Array(19)].map((_, i) => { const q = (70 + i * 220 / 18) * Math.PI / 180; return [99 * Math.sin(q), y - 10 * Math.sin((i / 18) * Math.PI), 118 * Math.cos(q)]; }), 9, 1.4, CLOTHDARK, [...Array(19)].map((_, i) => { const q = (70 + i * 220 / 18) * Math.PI / 180; return [Math.sin(q), 0, Math.cos(q)]; }), 6);
  w.save('umpire_mask');
}

function battingHelmet() {
  const Y = 121, X = 101, Z = 122, w = new Work(headBend(X, Y, Z));
  // An ear flap on the side of the pitcher, the other side is cut higher.
  const rim = edge(Y, [[0, 6], [44, 3], [62, -20], [76, -78], [96, -88], [114, -70], [134, -52], [180, -50]], [[0, 6], [50, 2], [74, -20], [100, -40], [134, -50], [180, -50]]);
  const ear = (u, v) => { const p = w.bend(u, v); return p[0] > 0 ? Math.hypot((p[2] - 4) / 1.0, (p[1] + 46) / 1.25) - 10 : 99; };
  const vents = [[[24, 30], [24, 62], 5], [[-24, 30], [-24, 62], 5], [[0, 40], [0, 76], 5], [[70, -10], [74, 24], 5], [[-70, -10], [-74, 24], 5], [[46, -52], [54, -24], 4.5], [[-46, -52], [-54, -24], 4.5]];
  const vent = (u, v) => Math.min(...vents.map(([a, b, r]) => line(u, v, a, b) - r)), body = (u, v) => Math.min(rim(u, v), ear(u, v));
  const plate = (u, v) => Math.min(92 - Math.abs(u), v + 88, 118 - v);
  const high = (u, v) => { const d = body(u, v); return Math.max(3 + 4 * dome(d, 6) + 1.8 * smooth(8, 3, Math.abs(d - 6)) + 2.2 * smooth(-2, 6, plate(u, v)) - 7 * smooth(1.5, -1.5, vent(u, v)), 0) * smooth(-1, 3, d); };
  shell(w, HEAD, body, high, (u, v) => [(0.72 + 0.28 * smooth(0, 6, vent(u, v))) * (0.8 + 0.2 * smooth(0, 5, body(u, v))), 0, smooth(1, -1, vent(u, v)), 1], 0, 4);
  // Foam round the inside, as far as it is seen.
  brim(w, X + 4, Z + 5, 60, 4, 0.0036, 1); w.save('batting_helmet');
}
// The peak in front: X and Z of the crown, how far it goes out, where it starts, how much it bends down at the sides.
function brim(w, X, Z, long, y, arch, hard) {
  const b = new Work((u, v) => [u, y - arch * u * u - 0.16 * (-v - Z * 0.8), -v]);
  const inside = (u, v) => { const z = -v, q = Math.sqrt(Math.max(1 - (u / (X * 0.90)) ** 2, 0)), back = Z * Math.sqrt(Math.max(1 - (u / X) ** 2, 0)) - 7; return Math.min((back + 7 + long * Math.pow(q, 0.75) - z), z - back, (X * 0.90 - Math.abs(u)) * 1.2); };
  const box = [-X, -Z - long - 6, X, 10], sewn = (u, v) => hard ? 0 : [6, 13, 20, 27, 34, 41, 48].reduce((s, x) => s + wave(x, 0.9, inside(u, v)), 0);
  b.sheet(box, 3, inside, (u, v) => 2.4 * dome(inside(u, v), 3) - 0.5 * sewn(u, v), (u, v) => [1 - 0.22 * sewn(u, v), 1, 0, hard]);
  b.sheet(box, 4, inside, (u, v) => -2.4 * dome(inside(u, v), 3), () => [0.62, hard ? 1 : 0, hard ? 0 : 1, hard * 0.6], true);
  join(w, b);
}

function cap() {
  const Y = 82, X = 89, Z = 109, round = headBend(X, Y, Z, 0.9);
  // Stiff in front, softer behind.
  const w = new Work((u, v) => { const p = round(u, v), a = turnOf(u, v), r = Math.hypot(u, v); p[2] += 7 * Math.max(Math.cos(a), 0) * wave(95, 45, r); p[1] += 5 * Math.max(Math.cos(a), 0) * wave(60, 40, r); return p; });
  const rim = edge(Y, [[0, -2], [60, -6], [110, -24], [180, -34]]);
  const seam = (u, v) => { const r = Math.hypot(u, v), a = Math.abs(turnOf(u, v)); return Math.min(...[0, 60, 120, 180].map(d => { const x = Math.abs(a - d * Math.PI / 180); return r * Math.sin(Math.min(x, 1.57)); })); };
  const hole = (u, v) => { const r = Math.hypot(u, v), a = Math.abs(turnOf(u, v)); return Math.min(...[30, 90, 150].map(d => Math.hypot(r * Math.sin(a - d * Math.PI / 180), (Math.cos(a - d * Math.PI / 180) > 0 ? r * Math.cos(a - d * Math.PI / 180) : 99) - 52))); };
  const high = (u, v) => { const s = seam(u, v), e = hole(u, v); return 2.2 + 0.7 * wave(3, 1.6, s) - 0.9 * wave(0, 1.0, s) + 0.8 * wave(3.6, 1.2, e) + 0.35 * Math.sin(u * 0.11 + 1) * Math.sin(v * 0.09) * smooth(20, 90, v) * 2; };
  shell(w, HEAD, rim, high, (u, v) => { const s = seam(u, v), e = hole(u, v); return [(1 - 0.35 * wave(0, 1.6, s)) * (0.86 + 0.14 * smooth(0, 8, rim(u, v))) * (1 - 0.75 * wave(0, 2.0, e)), 0, 0, 0]; }, 0, 4);
  knob(w, [0, Y + 3, 0], [0, 1, 0], 6.5, [1, 1, 0, 0]);
  brim(w, X + 3, Z + 8, 76, 5, 0.0062, 0); w.save('cap');
}

function chest() {
  // Depth in front and half width of the shirt by height over the chest bone; over the collarbones it goes back.
  const rows = [[-235, 146, 128], [-150, 146, 134], [-85, 146, 156], [-20, 150, 174], [45, 153, 181], [110, 143, 180], [165, 130, 182], [205, 104, 184], [238, 70, 182], [262, 28, 176]];
  const w = new Work((u, v) => { const [, f, s] = table(rows, v), q = u / 165, y = v < 205 ? v : 205 + (v - 205) * 0.95; return [s * Math.sin(q), y, mix(f * Math.cos(q), f - (1 - Math.cos(q)) * 40, smooth(120, 235, v))]; });
  const half = [[0, -222], [52, -214], [92, -180], [124, -120], [158, -50], [186, 10], [182, 62], [160, 110], [166, 160], [178, 200], [160, 246], [112, 258], [84, 246], [74, 205], [48, 168], [0, 156]];
  const outline = [...half, ...half.slice(1, -1).reverse().map(([u, v]) => [-u, v])], inside = (u, v) => poly(u, v, outline);
  // Ribs down the middle that get wider, plates beside them.
  const middle = [[34, 156], [54, 60], [104, -60], [112, -140]], split = v => { let i = 0; while (i < 2 && v < middle[i + 1][1]) i++; const [a, b] = middle[i], [c, d] = middle[i + 1]; return a + (c - a) * (v - b) / (d - b); };
  const centre = (u, v) => (split(v) - Math.abs(u)) * 0.88;
  const ribs = (u, v) => { const x = (v + 0.0030 * u * u + 400) / 36, f = x - Math.floor(x); return Math.min(f, 1 - f) * 36; };
  const plates = (u, v) => { const a = Math.abs(u); return Math.min(line(a, v, [54, 60], [200, 96]), line(a, v, [84, -14], [200, 16]), line(a, v, [66, 128], [200, 168]), line(a, v, [118, 78], [128, 0])); };
  const seam = (u, v) => Math.min(Math.abs(centre(u, v)), centre(u, v) > 0 ? ribs(u, v) : plates(u, v));
  const high = (u, v) => { const d = inside(u, v), s = seam(u, v); return 3 + 9 * dome(d, 10) + 13 * dome(s, 13) * dome(d, 16) + 0.7 * Math.sin(u * 0.21) * Math.sin(v * 0.17); };
  const tone = (u, v) => { const s = seam(u, v), d = inside(u, v); return [(0.52 + 0.48 * smooth(0, 7, s)) * (0.75 + 0.25 * smooth(0, 9, d)), centre(u, v) > 0 ? 0 : 1, 0, 0.12]; };
  const box = [-200, -235, 200, 270], ring = shell(w, box, inside, high, tone, -4, 5)[0];
  w.cord(ring.filter((p, i) => i % 2 == 0).map(p => w.at(p[0], p[1], 5)), 5, 7, [1, 0, 1, 0.2], null, 8, true);
  // The harness over the shoulders, crossed on the back, and round the ribs.
  const strap = (list, wide = 13) => { const c = w.curve(list, 6); w.cord(c, wide, 1.8, CLOTHDARK, c.map(p => unit([p[0] * 0.6, p[1] > 200 ? 90 : 0, p[2]])), 6); };
  for (const s of [1, -1]) {
    strap([[118 * s, 246, 34], [112 * s, 262, -14], [92 * s, 236, -76], [58 * s, 172, -118], [12 * s, 96, -134], [-60 * s, 20, -132], [-128 * s, -46, -96], [-166 * s, -74, -20], [-150 * s, -84, 56], [-122 * s, -86, 92]]);
  }
  w.cord([[-24, 98, -138], [24, 98, -138]], 24, 2.2, CLOTHDARK, [[0, 0, -1], [0, 0, -1]], 8);
  w.save('chest_protector');
}

function legGuard() {
  // y goes down the shin from the knee, z is forward. Over the knee it curls back.
  const T = 28, R = 96, w = new Work((u, v) => {
    const [, f, s] = table([[-90, 78, 80], [T, 82, 78], [120, 76, 74], [200, 74, 72], [300, 64, 62], [400, 58, 55]], v), q = u / 78;
    if (v >= T) return [s * Math.sin(q), v, f * Math.cos(q)];
    const p = (T - v) / R; return [s * Math.sin(q), T - R * Math.sin(p), (f - R) * 1 + R * Math.cos(p) - (1 - Math.cos(q)) * f];
  });
  const piece = (box, inside, high, tone, inner = -3, pipe = PIPE) => { const ring = shell(w, box, inside, high, tone, inner, 3.6)[0]; if (pipe) w.cord(ring.filter((p, i) => i % 2 == 0).map(p => w.at(p[0], p[1], 2)), 3, 3.6, pipe, null, 7, true); };
  const shade = (f, k = 8) => (u, v) => 0.6 + 0.4 * smooth(0, k, f(u, v));
  const round = (u0, v0, a, b, n) => (u, v) => (1 - Math.pow(Math.pow(Math.abs((u - u0) / a), n) + Math.pow(Math.abs((v - v0) / b), n), 1 / n)) * Math.min(a, b);
  // The shin: a raised spine, sunk slots beside it, wings round the calf.
  const shin = (u, v) => Math.min(100 - 22 * smooth(180, 380, v) + 10 * wave(170, 60, v) - Math.abs(u), v - 96 - 0.002 * u * u, 372 - v - 0.004 * u * u);
  const spine = (u, v) => Math.min(30 - 6 * smooth(120, 380, v) - Math.abs(u), v - 116, 356 - v), wing = (u, v) => Math.min(Math.abs(u) - 40, v - 124, 344 - v, 84 - 16 * smooth(180, 380, v) - Math.abs(u));
  const slot = (u, v) => { let d = 99; for (let i = 0; i < 5; i++) d = Math.min(d, line(Math.abs(u), v, [50, 176 + i * 32], [68 - i * 2, 168 + i * 32]) - 4.2); return d; };
  const scoop = (u, v) => Math.hypot(u / 1.1, (v - 146) / 0.8) - 15;
  piece([-116, 90, 116, 380], shin, (u, v) => 5 + 5 * dome(shin(u, v), 7) + 7 * smooth(0, 6, spine(u, v)) + 4 * smooth(0, 5, wing(u, v)) - 6 * smooth(1.5, -1.5, slot(u, v)) - 3.5 * smooth(2, -3, scoop(u, v)),
    (u, v) => [shade(shin)(u, v) * (0.70 + 0.30 * Math.min(smooth(0, 5, Math.abs(spine(u, v) - 1)), smooth(0, 4, Math.abs(wing(u, v) - 1)))) * (1 - 0.3 * wave(0, 2, scoop(u, v))), 0, smooth(1, -1, slot(u, v)), 0.9]);
  // A roll under the knee, the big cap on it, the second cap over it.
  const roll = round(0, 86, 92, 24, 3.2), knee = round(0, 34, 100, 48, 2.8), over = round(0, -38, 92, 40, 2.8);
  piece([-104, 55, 104, 116], roll, (u, v) => 6 + 9 * dome(roll(u, v), 16), (u, v) => [shade(roll)(u, v), 0, 0, 0.75]);
  piece([-110, -24, 110, 90], knee, (u, v) => 9 + 17 * dome(knee(u, v), 34) - 3 * wave(0, 3, Math.abs(u) - 52 - 0.004 * (v - 34) ** 2), (u, v) => [shade(knee)(u, v) * (1 - 0.35 * wave(0, 2.4, Math.abs(u) - 52 - 0.004 * (v - 34) ** 2)), 0, 0, 0.9]);
  piece([-104, -86, 104, 10], over, (u, v) => 5 + 13 * dome(over(u, v), 28), (u, v) => [shade(over)(u, v), 0, 0, 0.85]);
  for (const s of [1, -1]) for (const [u, v, h] of [[80, 34, 19], [66, -38, 14], [78, 86, 13], [78, 140, 10], [72, 236, 10], [62, 330, 10]]) knob(w, w.at(u * s, v, h), w.side(u * s, v), 4.2);
  // The flap over the instep.
  const foot = new Work((u, v) => { const t = v / 92, q = u / 66; return [60 * Math.sin(q) * (1 + 0.12 * t), 372 + 40 * t + 14 * t * t + (1 - Math.cos(q)) * 34 * t, 60 * Math.cos(q) + 6 + 62 * t]; });
  const flap = (u, v) => (1 - Math.pow(Math.pow(Math.abs(u / 72), 2.6) + Math.pow(Math.abs((v - 42) / 46), 2.6), 1 / 2.6)) * 46, fold = (u, v) => Math.abs(v - 44);
  const ring = shell(foot, [-80, -8, 80, 92], flap, (u, v) => 4 + 11 * dome(flap(u, v), 14) * (0.45 + 0.55 * dome(fold(u, v), 9)), (u, v) => [shade(flap)(u, v) * (0.6 + 0.4 * smooth(0, 6, fold(u, v))), 0, 0, 0.75], -2, 4)[0];
  foot.cord(ring.filter((p, i) => i % 2 == 0).map(p => foot.at(p[0], p[1], 2)), 3, 3.4, PIPE, null, 7, true);
  join(w, foot);
  // Straps behind the calf.
  for (const [v, x, z] of [[140, 73, 66], [226, 70, 74], [318, 56, 62]]) { const path = [...Array(15)].map((_, i) => { const q = (85 + i * 190 / 14) * Math.PI / 180; return [x * Math.sin(q), v, z * Math.cos(q) - 4]; }); w.cord(path, 10, 1.6, CLOTHDARK, path.map(p => unit([p[0], 0, p[2]])), 6); }
  w.save('leg_guard');
}
catcherHelmet(); umpireMask(); battingHelmet(); cap(); chest(); legGuard();
