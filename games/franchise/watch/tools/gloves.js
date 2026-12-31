// Makes the baseball gloves: node gloves.js <folder>. Writes glove.bin, webbed.bin, first.bin and mitt.bin for bake_gloves.gd.
// Everything is in millimetres for a left hand seen from the palm: fingers up, thumb to the left (-x), pocket towards +z.
// A glove is laid out flat (u across, v up) and then bent round the ball. Vertex color: shade, lace, binding, palm leather.
const { clamp, mix, smooth, add, sub, cross, len, unit, bump, limb, soft, poly, Work, LACE, EDGE, dome } = require('./sculpt.js');

function bendOf(thumb, little, curl, from, middle) {
  return (u, v) => {
    const r = u < middle ? thumb : little, a = (u - middle) / r, f = Math.max(v - from, 0) / curl;
    const heel = Math.max(34 - v, 0);
    return [middle + r * Math.sin(a) * (1 - 0.10 * smooth(120, 280, v)), Math.min(v, from) + curl * Math.sin(f), r * (1 - Math.cos(a)) + curl * (1 - Math.cos(f)) * 0.9 + heel * heel * 0.008];
  };
}

function glove(name, tall, basket) {
  const k = tall, w = new Work(bendOf(98, 140, 300, 118, 14));
  const fingers = [[[-22, 60, 21], [-25, 150 * k, 21.5], [-29, 240 * k, 21.5]], [[17, 60, 21], [16.5, 150 * k, 21.5], [14.5, 252 * k, 21.5]], [[56, 60, 21], [57, 150 * k, 21.5], [58.5, 241 * k, 21.5]], [[84, 40, 21], [94, 130 * k, 22], [102.5, 211 * k, 22]]];
  const thumb = [[-44, 34, 26], [-84, 96, 31], [-112, 162, 27], [-126, 204 * k, 20]];
  const palm = [[-42, -4], [62, -4], [84, 14], [92, 60], [88, 138], [-22, 146], [-44, 118], [-74, 96], [-62, 24]];
  const cut = 3.2; // Between two fingers.
  const body = (u, v) => {
    let d = soft(poly(u, v, palm) + 6, limb(u, v, thumb), 26);
    const each = fingers.map(f => { const [a, b, q] = f[2], y = v - b; if (y <= 0) return limb(u, v, f); const x = Math.abs(u - a); return q - Math.pow(x ** 2.7 + y ** 2.7, 1 / 2.7); }), top = Math.max(...each);
    d = Math.max(d, top);
    if (v > 158) { const s = [...each].sort((a, b) => b - a); d = Math.min(d, Math.max((s[0] - s[1]) / 2 - cut / 2 + 6 * (1 - smooth(158, 178, v)), -5)); }
    return d;
  };
  // The outline without the heel, which stays open for the wrist.
  const rim = (u, v) => v < 30 ? Math.min(body(u, 30) , 30) : body(u, v);
  const heel = (u, v) => Math.min(body(u, v), v - 3 - 5 * ((u - 12) / 60) ** 2);
  const front = (u, v) => {
    const d = rim(u, v), e = dome(d, 13);
    let h = 10 + 8 * bump(u, v, -62, 58, 34, 44) + 9 * bump(u, v, 74, 52, 26, 50) + 4 * bump(u, v, 14, 14, 40, 16) - 5 * bump(u, v, -8, 122, 46, 48);
    // Where it folds: from the heel to between first and middle finger, and below the ring finger.
    h -= 3.2 * Math.exp(-(((u + 4 + (v - 60) * 0.10) / 5) ** 2)) * smooth(10, 40, v) * smooth(150, 100, v);
    h -= 2.4 * Math.exp(-(((u - 44 - (v - 60) * 0.05) / 5) ** 2)) * smooth(20, 50, v) * smooth(160, 110, v);
    h += 0.5 * Math.sin(u * 0.33 + v * 0.11) * Math.sin(v * 0.27 - u * 0.09) * smooth(150, 90, v);
    return h * e;
  };
  const ridge = (u, v) => { const s = fingers.map(f => limb(u, v, f)).sort((a, b) => b - a); return dome(Math.max((s[0] - Math.max(s[1], -20)) / 2, 0), 13); };
  const back = (u, v) => -(12 + 11 * smooth(170, 60, v) + 5 * ridge(u, v) * smooth(80, 100, v)) * dome(rim(u, v), 15);
  const hole = (u, v) => 1 - ((u - 20 - (v - 66) * 0.25) / 47) ** 2 - ((v - 74 + 0.10 * (u - 20)) / (v > 70 ? 25 : 17)) ** 2;
  const shell = (u, v) => Math.min(heel(u, v), -hole(u, v) * 20);
  const box = [-165, -9, 135, 300 * k], step = 3;
  const shade = (u, v, e = 9) => 0.62 + 0.38 * smooth(0, e, rim(u, v));
  const rings = w.sheet(box, step, heel, front, (u, v) => { const p = clamp(1.2 * bump(u, v, -8, 110, 60, 66), 0, 1); return [shade(u, v) * (1 - 0.10 * bump(u, v, -8, 118, 34, 34)), 0, 0, p]; });
  w.sheet(box, step, shell, back, (u, v) => [shade(u, v) * (0.72 + 0.28 * mix(1, ridge(u, v), smooth(85, 100, v))), 0, 0, 0], true);
  // The lining, seen through the back.
  w.sheet([-60, 2, 100, 130], 6, (u, v) => Math.min(heel(u, v) - 7, 126 - v), (u, v) => 2, () => [0.30, 0, 1, 0], true);
  // Piping all round the outline, where front and back meet, but not over the heel.
  for (const ring of rings) if (ring.length > 20) {
    const from = ring.findIndex((p, i) => p[1] <= 14 && ring[(i + 1) % ring.length][1] > 14), turned = [...ring.slice(from + 1), ...ring.slice(0, from + 1)].filter(p => p[1] > 14);
    const thin = turned.filter((_, i) => i % 2 == 0);
    w.cord(thin.map(p => w.at(p[0], p[1], 0)), 1.9, 1.9, EDGE, null, 6);
  }
  // Seams between the fingers on the back.
  for (let i = 0; i < 3; i++) {
    const line = []; for (let v = 96 - i * 3; v < 160 * k; v += 6) { let a = fingers[i][0][0], b = fingers[i + 1][0][0]; for (let q = 0; q < 14; q++) { const m = (a + b) / 2; limb(m, v, fingers[i]) > limb(m, v, fingers[i + 1]) ? a = m : b = m; } line.push(w.at(a, v, back(a, v) - 0.6)); }
    w.cord(line, 1.7, 1.7, EDGE, null, 6);
  }
  // Round the opening, and the strap's lower edge.
  const open = []; for (let i = 0; i < 40; i++) { const q = i / 40 * Math.PI * 2; let r = 10; while (hole(20 + Math.cos(q) * r, 74 + Math.sin(q) * r) > 0) r += 0.5; const u = 20 + Math.cos(q) * r, v = 74 + Math.sin(q) * r; open.push(w.at(u, v, back(u, v) + 0.5)); }
  w.cord(open, 3.3, 3.3, EDGE, null, 8, true);
  const low = s => { const line = []; for (let u = -58; u <= 86; u += 6) { const v = 3 + 5 * ((u - 12) / 60) ** 2; if (rim(u, v) > 1) line.push([u, v]); } return line.map(([u, v]) => w.at(u, v, s > 0 ? front(u, v) * 0.75 : back(u, v))); };
  w.cord(low(-1), 3.0, 3.0, EDGE); w.cord(low(1), 5.2, 5.2, EDGE, null, 9);
  w.stitch([[-30, 14], [10, 9], [56, 13]], (u, v) => back(u, v), -1); w.stitch([[-32, 46], [-30, 14]], back, -1); w.stitch([[60, 46], [58, 14]], back, -1);
  // The heel is laced over its roll, through eyelets.
  for (let i = 0; i < 9; i++) {
    const u = -46 + i * 14.5, v = 3 + 5 * ((u - 12) / 60) ** 2, h = front(u, v + 13);
    if (rim(u, v) < 4) continue;
    w.lace([[u + 2, v + 13, h - 2], [u + 1, v + 10, front(u, v + 10) + 1.6], [u - 2, v + 1, front(u, v) * 0.75 + 7], [u - 4, v - 5, front(u, v) * 0.75], [u - 5, v - 2, front(u, v) * 0.75 - 7]], 2.6);
    const ring = []; for (let q = 0; q < 10; q++) { const a = u + 2 + Math.cos(q * Math.PI / 5) * 3.6, b = v + 13.5 + Math.sin(q * Math.PI / 5) * 3.6; ring.push(w.at(a, b, front(a, b) + 0.2)); }
    w.cord(ring, 1.1, 1.1, EDGE, null, 5, true);
  }
  // Finger tips tied to each other.
  for (let i = 0; i < 3; i++) {
    const a = fingers[i][2], b = fingers[i + 1][2], v = Math.min(a[1], b[1]) - 2;
    for (const s of [1, -1]) { const h = (u, y) => s > 0 ? front(u, y) + 0.8 : back(u, y) - 0.8; const x = a[0] + 9, y = b[0] - 9; w.lace([[x - 2, v, h(x, v) - 3 * s], [x + 3, v, h(x + 3, v)], [(x + y) / 2, v + 1, 5 * s], [y - 3, v + 2, h(y - 3, v + 2)], [y + 2, v + 2, h(y, v + 2) - 3 * s]], 2.6); }
    w.lace([[a[0] + 7, v - 9, front(a[0] + 7, v - 9) - 2], [a[0] + 11, v - 7, front(a[0] + 11, v - 7) + 1], [b[0] - 11, v + 4, front(b[0] - 11, v + 4) + 1.6], [b[0] - 7, v + 6, front(b[0] - 7, v + 6) - 2]], 2.4);
  }
  w.tails(...[fingers[3][2][0] + 17, fingers[3][2][1] - 6, 0], [16, 12, -6], [18, -8, -4]);
  // The long lace that shapes little finger and thumb.
  const dash = (a, b, h) => { const m = [(a[0] + b[0]) / 2, (a[1] + b[1]) / 2]; w.lace([[...a, h(...a) - 3], [mix(a[0], b[0], 0.15), mix(a[1], b[1], 0.15), h(...a) + 0.7], [...m, h(...m) + 1.3], [mix(a[0], b[0], 0.85), mix(a[1], b[1], 0.85), h(...b) + 0.7], [...b, h(...b) - 3]], 2.5); };
  for (const [a, b] of [[[91, 88], [94, 108]], [[96, 124], [99, 144]], [[101, 160], [104, 180]], [[70, 70], [64, 84]], [[-62, 104], [-54, 88]]]) dash(a, b, front);
  for (const [a, b] of [[[96, 100], [99, 120]], [[101, 140], [104, 160]], [[-88, 84], [-97, 104]]]) dash(a, b, back);
  w.tails(74, 18, -14, [14, -14, -10], [20, 2, -10]);
  // --- The web, between first finger and thumb. s from finger to thumb, t from the crotch to the top.
  const A = [-46, 128], B = [-49, 252 * k], C = [-78, 122], D = [-108, 214 * k];
  const deep = new Work((s, t) => { const lo = [mix(A[0], C[0], s / 60), mix(A[1], C[1], s / 60)], hi = [mix(B[0], D[0], s / 60), mix(B[1], D[1], s / 60) + 10 * Math.sin(s / 60 * Math.PI)], q = t / 120, u = mix(lo[0], hi[0], q), v = mix(lo[1], hi[1], q); return w.at(u, v, 1 - 15 * Math.sin(clamp(s / 60, 0, 1) * Math.PI) * Math.sin(clamp(q * 0.9 + 0.1, 0, 1) * Math.PI)); });
  web(deep, basket);
  for (const x of ['p', 'n', 'uv', 'c']) deep[x].forEach(y => w[x].push(y));
  const base = w.p.length - deep.p.length; deep.i.forEach(x => w.i.push(x + base));
  // Tied to finger and thumb.
  for (let i = 0; i < 7; i++) {
    const q = 0.08 + i * 0.145;
    for (const [lo, hi, way] of [[A, B, 1], [C, D, -1]]) { const u = mix(lo[0], hi[0], q), v = mix(lo[1], hi[1], q); if (rim(u + way * 9, v) < 4) continue; w.lace([[u - way * 5, v + 1, -1], [u - way * 2, v + 1, 3.5], [u + way * 4, v - 1, front(u + way * 6, v) + 2.2], [u + way * 9, v - 2, front(u + way * 9, v) + 1], [u + way * 11, v - 2, front(u + way * 11, v) - 3]], 2.4); }
  }
  w.tails(B[0] + 6, B[1] + 8, 0, [-7, 24, -3], [9, 22, -6]); w.tails(D[0] - 8, D[1] + 4, 0, [-20, 8, -6], [-10, 18, 2]);
  w.save(name);
}

// s 0..60 from finger to thumb, t 0..120 up.
function web(w, kind) {
  const box = [-4, -4, 64, 126], frame = [[0, 0], [60, 0], [60, 121], [0, 121]], all = (s, t) => poly(s, t, frame);
  if (kind == 'basket') {
    // Woven strips inside a frame.
    const n = 5, a = 7, inside = (s, t) => s > a && s < 60 - a && t > 9 && t < 104;
    const h = way => (s, t) => { if (!inside(s, t)) return way * 2.6 * dome(all(s, t), 4); const x = (s - a) / 46 * n, y = (t - 9) / 95 * 8, over = (Math.floor(x) + Math.floor(y)) % 2 ? 1 : -1, fx = Math.abs(x % 1 - 0.5) * 2, fy = Math.abs(y % 1 - 0.5) * 2; return way * 1.6 * dome(1 - Math.max(fx, fy), 0.4) + over * 1.5 * dome(1 - Math.max(fx, fy), 0.35); };
    const tone = (s, t) => { if (!inside(s, t)) return [0.95 * (0.7 + 0.3 * smooth(0, 4, all(s, t))), 0, 0, 0.2]; const x = (s - a) / 46 * n, y = (t - 9) / 95 * 8, q = (Math.floor(x) + Math.floor(y)) % 2, e = 1 - Math.max(Math.abs(x % 1 - 0.5), Math.abs(y % 1 - 0.5)) * 2; return [(0.45 + 0.55 * smooth(0, 0.35, e)) * (q ? 1.12 : 0.9), 0, 0, q ? 0 : 0.6]; };
    w.sheet(box, 1.75, all, h(1), tone); w.sheet(box, 1.75, all, h(-1), tone, true);
    w.stitch([[4, 6], [4, 108], [56, 108], [56, 6]], 2.8);
  } else if (kind == 'post') {
    // The infielder's: a bar at the top and a double post, open beside it.
    const open = (s, t) => Math.max(poly(s, t, [[6, 34], [22, 30], [22, 84], [6, 84]]), poly(s, t, [[38, 30], [54, 34], [54, 84], [38, 84]]));
    const part = (s, t) => Math.min(all(s, t), -open(s, t));
    const h = way => (s, t) => way * (2.8 * dome(part(s, t), 4) + (Math.abs(s - 30) < 1.2 && t < 88 ? -1.2 : 0)), tone = (s, t) => [0.62 + 0.38 * smooth(0, 5, part(s, t)), 0, 0, 0.25];
    w.sheet(box, 2, part, h(1), tone); w.sheet(box, 2, part, h(-1), tone, true);
    for (const s of [25, 35]) w.stitch([[s, 6], [s, 86]], 2.7);
    w.stitch([[5, 90], [55, 90]], 2.9); w.stitch([[5, 112], [55, 112]], 2.9);
  } else {
    // A closed panel in two parts for a mitt, tied together in the middle.
    const part = (s, t) => Math.min(all(s, t), Math.abs(t - 62) - 0.8);
    const h = way => (s, t) => way * 3.4 * dome(part(s, t), 5), tone = (s, t) => [0.6 + 0.4 * smooth(0, 6, part(s, t)), 0, 0, 0.35];
    w.sheet(box, 2, part, h(1), tone); w.sheet(box, 2, part, h(-1), tone, true);
    for (let i = 0; i < 5; i++) { const s = 9 + i * 10.5; for (const way of [1, -1]) w.lace([[s, 52, 1 * way], [s, 55, 4 * way], [s + 3, 62, 5 * way], [s + 5, 69, 4 * way], [s + 5, 72, 1 * way]], 2.5); }
    w.stitch([[4, 6], [4, 54], [56, 54], [56, 6]], 3.6); w.stitch([[4, 108], [4, 70], [56, 70], [56, 108]], 3.6);
  }
  // The top is wound with lace over a roll.
  const top = []; for (let s = -2; s <= 62; s += 4) top.push(w.at(s, 119, 0)); w.cord(top, 4.6, 4.6, [0.95, 0, 0, 0], null, 9);
  for (let s = 5; s < 60; s += 9) w.lace([[s, 111, 3], [s, 114, 4.8], [s + 1.5, 119, 6.2], [s + 2.5, 125.5, 0], [s + 1.5, 119, -6.2], [s, 113, -4]], 2.5);
}

function mitt(name, wide, tall, lip, kind, bends) {
  const X = wide, Y = tall, w = new Work(bendOf(...bends, 96 * Y, 6));
  // The paddle of the four fingers and the shorter one of the thumb.
  const paddle = (u, v) => { const a = -0.10, x = (u - 30 * X) * Math.cos(a) - (v - 134 * Y) * Math.sin(a), y = (u - 30 * X) * Math.sin(a) + (v - 134 * Y) * Math.cos(a), rx = 86 * X, ry = 130 * Y, q = Math.pow(Math.pow(Math.abs(x / rx), 2.3) + Math.pow(Math.abs(y / ry), 2.3), 1 / 2.3); return (1 - q) * rx * 0.96; };
  const thumb = [[-34 * X, 52 * Y, 48 * X], [-82 * X, 108 * Y, 41 * X], [-108 * X, 172 * Y, 31 * X], [-114 * X, 196 * Y, 27 * X]];
  // The gap the web goes in.
  const gap = [[-41 * X, 142 * Y], [-60 * X, 138 * Y], [-94 * X, 236 * Y], [-92 * X, 300 * Y], [-24 * X, 300 * Y], [-33 * X, 252 * Y]];
  const body = (u, v) => { let d = soft(paddle(u, v), limb(u, v, thumb), 40); return Math.min(d, -poly(u, v, gap)); };
  const base = u => 6 + 6 * ((u - 12) / 60) ** 2;
  const heel = (u, v) => Math.min(body(u, v), v - base(u));
  const rim = (u, v) => Math.min(body(u, Math.max(v, 34)), v < 34 ? 60 : 1e9);
  const front = (u, v) => {
    const d = heel(u, v);
    // A thick padded lip that rolls over into a deep pocket, all one piece of leather.
    let h = mix(7, lip, smooth(74, 20, d)) * dome(d, 17);
    h += lip * 0.30 * bump(u, v, 44, 40, 34, 26) + lip * 0.30 * bump(u, v, -56, 62, 26, 34);
    // The two breaks that let it close, and the marks of the fingers.
    const fold = (a, b, c, e, r) => { const x = c - a, y = e - b, t = clamp(((u - a) * x + (v - b) * y) / (x * x + y * y), 0, 1); return Math.exp(-((Math.hypot(u - a - x * t, v - b - y * t) / r) ** 2)) * (1 - 0.55 * t); };
    h -= lip * 0.42 * (fold(-12, 4, -22, 96, 6.5) + 0.8 * fold(98 * X, 52, 40, 96, 6.5));
    h -= lip * 0.14 * (fold(34, 262 * Y, 22, 170, 5) + fold(74 * X, 238 * Y, 48, 160, 5));
    h += 0.6 * Math.sin(u * 0.27 + v * 0.13) * Math.sin(v * 0.22 - u * 0.10) * smooth(10, 60, d);
    return Math.max(h, 0) * smooth(-0.5, 3, d);
  };
  const hole = (u, v) => 1 - ((u - 10 - (v - 78) * 0.35) / 50) ** 2 - ((v - 84 + 0.12 * (u - 10)) / (v > 82 ? 24 : 17)) ** 2;
  const lines = [[-14, 118, -20, 235], [20, 118, 22, 248], [54, 112, 66, 236]];
  const back = (u, v) => { const d = rim(u, v); let h = (15 + 12 * smooth(190, 70, v)) * dome(d, 26); for (const [a, b, c, e] of lines) { const t = clamp((v - b) / (e * Y - b), 0, 1), x = (u - mix(a, c * X, t)) / 4; h -= 3.0 * Math.exp(-x * x) * smooth(b - 8, b + 8, v) * smooth(e * Y, e * Y - 20, v); } return -Math.max(h, 0); };
  const shell = (u, v) => Math.min(heel(u, v), -hole(u, v) * 20), box = [-160 * X, 0, 130 * X, 280 * Y], step = 3.2;
  const rings = w.sheet(box, step, heel, front, (u, v) => { const d = heel(u, v); return [(0.60 + 0.40 * smooth(0, 9, d)) * (1 - 0.14 * bump(u, v, -12, 128, 40, 44)), 0, 0, smooth(20, 62, d)]; });
  w.sheet(box, step, shell, back, (u, v) => [0.62 + 0.38 * smooth(0, 10, rim(u, v)), 0, 0, 0], true);
  w.sheet([-60, 6, 100, 130], 6, (u, v) => Math.min(heel(u, v) - 9, 126 - v), () => 1, () => [0.30, 0, 1, 0], true);
  // Laced tightly all the way round.
  const ring = rings.sort((a, b) => b.length - a.length)[0]; let run = 0, area = 0;
  ring.forEach((p, i) => { const q = ring[(i + 1) % ring.length]; area += p[0] * q[1] - q[0] * p[1]; }); if (area < 0) ring.reverse();
  w.cord(ring.filter((p, i) => i % 2 == 0).map(p => w.at(p[0], p[1], body(...p) < 1.5 || p[1] > 34 ? 0 : 2)), 2.6, 2.6, EDGE, null, 7, true);
  for (let i = 0; i < ring.length; i++) {
    const p = ring[i], q = ring[(i + 1) % ring.length]; run += Math.hypot(q[0] - p[0], q[1] - p[1]);
    if (run < 11.5) continue; run = 0;
    if (poly(p[0], p[1], gap.map(([a, b]) => [a, b])) > -3 && p[1] < 262 * Y) continue;
    const t = unit([q[0] - p[0], q[1] - p[1]]), n = [-t[1], t[0]], at = (d, s, h) => { const u = p[0] + n[0] * d + t[0] * s, v = p[1] + n[1] * d + t[1] * s; return [u, v, h(u, v)]; };
    const open = p[1] < base(p[0]) + 1.5;
    w.lace([at(13, -2, (u, v) => front(u, v) - 3), at(11, -1.5, (u, v) => front(u, v) + 0.8), at(5, 0, (u, v) => front(u, v) + 2.0), at(-3.4, 2.5, () => open ? 4 : 0), ...(open ? [at(2, 4, () => -6)] : [at(4, 4, (u, v) => back(u, v) - 1.8), at(11, 6, (u, v) => back(u, v) - 0.8), at(13, 6.5, (u, v) => back(u, v) + 3)])], 2.7);
  }
  const open = []; for (let i = 0; i < 40; i++) { const q = i / 40 * Math.PI * 2; let r = 10; while (hole(10 + Math.cos(q) * r, 84 + Math.sin(q) * r) > 0) r += 0.5; const u = 10 + Math.cos(q) * r, v = 84 + Math.sin(q) * r; open.push(w.at(u, v, back(u, v) + 0.5)); }
  w.cord(open, 3.4, 3.4, EDGE, null, 8, true);
  const low = []; for (let u = -62; u <= 88; u += 6) if (rim(u, base(u)) > 1) low.push(w.at(u, base(u), back(u, base(u)))); w.cord(low, 3.2, 3.2, EDGE);
  for (const [a, b, c, e] of lines) { const line = []; for (let t = 0; t <= 1; t += 0.1) { const v = mix(b, e * Y - 14, t), u = mix(a, c * X, t); line.push([u, v]); } w.cord(line.map(([u, v]) => w.at(u, v, back(u, v) - 0.4)), 1.5, 1.5, EDGE, null, 6); }
  w.stitch([[-40, 54], [-34, 20], [10, 13], [54, 20], [56, 54]], back, -1);
  // The web.
  const A = [-37 * X, 146 * Y], B = [-31 * X, 246 * Y], C = [-64 * X, 140 * Y], D = [-97 * X, 220 * Y];
  const deep = new Work((s, t) => { const q = t / 120, x = s / 60, u = mix(mix(A[0], C[0], x), mix(B[0], D[0], x), q), v = mix(mix(A[1], C[1], x), mix(B[1], D[1], x), q) + 12 * Math.sin(clamp(x, 0, 1) * Math.PI) * q; return w.at(u, v, 3 - 13 * Math.sin(clamp(x, 0, 1) * Math.PI) * Math.sin(clamp(q * 0.9 + 0.1, 0, 1) * Math.PI)); });
  web(deep, kind);
  for (const x of ['p', 'n', 'uv', 'c']) for (const y of deep[x]) w[x].push(y);
  const from = w.p.length - deep.p.length; for (const x of deep.i) w.i.push(x + from);
  for (let i = 0; i < 7; i++) { const q = 0.10 + i * 0.14; for (const [lo, hi, way] of [[A, B, 1], [C, D, -1]]) { const u = mix(lo[0], hi[0], q), v = mix(lo[1], hi[1], q), h = x => Math.max(front(x, v), 3); w.lace([[u - way * 6, v + 2, 1], [u - way * 3, v + 2, 5], [u + way * 5, v, h(u + way * 7) + 3], [u + way * 14, v - 2, h(u + way * 14) + 1.2], [u + way * 17, v - 2, h(u + way * 17) - 3]], 2.7); w.lace([[u - way * 5, v - 4, -3], [u, v - 4, -6], [u + way * 9, v - 1, back(u + way * 10, v) - 1.6], [u + way * 14, v, back(u + way * 14, v) + 3]], 2.5); } }
  w.tails(B[0] + 4, B[1] + 12, -6, [-10, 26, -4], [12, 24, -8]); w.tails(D[0] - 12, D[1] + 4, -4, [-24, 10, -6], [-14, 20, 0]); w.tails(92 * X, 60 * Y, -14, [20, -12, -12], [24, 6, -10]); w.tails(40, 8, -24, [10, -20, -8], [24, -12, -10]);
  w.save(name);
}
glove('glove', 1.0, 'post'); glove('webbed', 1.05, 'basket');
mitt('mitt', 1.04, 0.93, 27, 'panel', [112, 170, 250]); mitt('first', 0.98, 1.10, 15, 'post', [100, 150, 270]);
