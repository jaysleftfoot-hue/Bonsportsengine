// Makes the baseball gloves: node leather.js <folder> [step]. Writes one .bin for each of the seven models for
// tests/bake_gloves.gd. Everything is in millimetres for a left hand seen from the palm: fingers up, thumb to the left (-x),
// pocket towards +z, the wrist at 0. Each is one solid body round the hand our players have (palm x -46..47, y up to 120,
// z -24..22), skinned with a net, and then laced, bound and stitched.
// Vertex color: shade, lace, binding, palm leather. Lace and binding both 1: the label, with its picture in the numbering.
const { clamp, mix, smooth, add, sub, cross, len, unit, bump, poly, Work, LACE, EDGE } = require('./sculpt.js');
const STEP = +process.argv[3] || 2.6, LABEL = [1, 1, 1, 0], ONLY = process.argv[4];
const join = (a, b, k) => { if (k <= 0) return Math.min(a, b); const h = Math.max(k - Math.abs(a - b), 0) / k; return Math.min(a, b) - h * h * k / 4; };
const carve = (a, b, k) => -join(-a, b, k);

// ---------------------------------------------------------------- shapes, negative inside
// A stuffed finger of leather through [x, y, z, half its width, half its thickness, turned].
function stall(path) {
  const fine = [], n = path.length;
  for (let i = 0; i + 1 < n; i++) for (let k = 0; k < 6; k++) {
    const t = k / 6, a = path[Math.max(i - 1, 0)], b = path[i], c = path[i + 1], d = path[Math.min(i + 2, n - 1)];
    fine.push(b.map((_, q) => 0.5 * (2 * b[q] + (c[q] - a[q]) * t + (2 * a[q] - 5 * b[q] + 4 * c[q] - d[q]) * t * t + (3 * b[q] - a[q] - 3 * c[q] + d[q]) * t ** 3)));
  }
  fine.push(path[n - 1]);
  const rows = fine.map((p, i) => {
    const t = unit(sub(fine[Math.min(i + 1, fine.length - 1)].slice(0, 3), fine[Math.max(i - 1, 0)].slice(0, 3)));
    let side = [Math.cos(p[5] || 0), 0, Math.sin(p[5] || 0)]; side = unit(add(side, t, -(side[0] * t[0] + side[1] * t[1] + side[2] * t[2])));
    return { p, t, side, out: cross(side, t) };
  });
  const far = (x, y, z) => {
    let best = 1e9, at = 0;
    for (let i = 0; i + 1 < rows.length; i++) {
      const a = rows[i].p, b = rows[i + 1].p, dx = b[0] - a[0], dy = b[1] - a[1], dz = b[2] - a[2];
      let t = ((x - a[0]) * dx + (y - a[1]) * dy + (z - a[2]) * dz) / (dx * dx + dy * dy + dz * dz);
      t = clamp(t, 0, 1);
      const q = (x - a[0] - dx * t) ** 2 + (y - a[1] - dy * t) ** 2 + (z - a[2] - dz * t) ** 2;
      if (q < best) { best = q; at = i + t; }
    }
    const i = Math.min(Math.floor(at), rows.length - 2), t = at - i, a = rows[i], b = rows[i + 1];
    const c = a.p.map((v, k) => mix(v, b.p[k], t)), s = a.side.map((v, k) => mix(v, b.side[k], t)), o = a.out.map((v, k) => mix(v, b.out[k], t)), w = a.t;
    const d = [x - c[0], y - c[1], z - c[2]], m = (d[0] * s[0] + d[1] * s[1] + d[2] * s[2]) / c[3], h = (d[0] * o[0] + d[1] * o[1] + d[2] * o[2]) / c[4], l = (d[0] * w[0] + d[1] * w[1] + d[2] * w[2]) / (c[4] * 1.15);
    const r = Math.pow(Math.abs(m) ** 2.5 + Math.abs(h) ** 2.5 + Math.abs(l) ** 2.5, 1 / 2.5);
    return { d: (r - 1) * (r > 1 ? Math.min(c[3], c[4]) * 1.1 : c[4]), at: at / (rows.length - 1), m, h };
  };
  // A place on its skin: q along it, m across (-1..1), on the palm side (1) or the back (-1).
  const on = (q, m, way, more = 0) => {
    const v = clamp(q, 0, 1) * (rows.length - 1), i = Math.min(Math.floor(v), rows.length - 2), t = v - i, a = rows[i], b = rows[i + 1], c = a.p.map((x, k) => mix(x, b.p[k], t));
    const h = Math.pow(Math.max(1 - Math.abs(m) ** 2.5, 0), 1 / 2.5);
    return add(add(c.slice(0, 3), unit(a.side.map((x, k) => mix(x, b.side[k], t))), m * c[3]), unit(a.out.map((x, k) => mix(x, b.out[k], t))), way * (h * c[4] + more));
  };
  return { far, on };
}
const egg = (x, y, z, c, r) => { const a = (x - c[0]) / r[0], b = (y - c[1]) / r[1], d = (z - c[2]) / r[2], k = Math.hypot(a, b, d); return (k - 1) * Math.min(...r); };
// The room for the hand, open to the wrist.
const hand = (x, y, z) => { const dx = Math.abs(x - 1.5) - 42 - 6 * smooth(0, 60, y), dy = y - 116, dz = Math.abs(z + mix(5, 0, smooth(0, 90, y))) - mix(22.5, 17, smooth(60, 118, y)); const q = [Math.max(dx + 9, 0), Math.max(dy + 9, 0), Math.max(dz + 9, 0)]; return Math.hypot(...q) + Math.min(Math.max(dx + 9, dy + 9, dz + 9), 0) - 9; };

// ---------------------------------------------------------------- a net over a solid
function net(w, solid, box, tone, step = STEP) {
  const [x0, y0, z0, x1, y1, z1] = box, nx = Math.ceil((x1 - x0) / step), ny = Math.ceil((y1 - y0) / step), nz = Math.ceil((z1 - z0) / step), X = nx + 1, Y = ny + 1;
  const f = new Float32Array(X * Y * (nz + 1)), at = (i, j, k) => i + X * (j + Y * k);
  for (let k = 0; k <= nz; k++) for (let j = 0; j <= ny; j++) for (let i = 0; i <= nx; i++) f[at(i, j, k)] = solid(x0 + i * step, y0 + j * step, z0 + k * step);
  const ids = new Int32Array(f.length).fill(-1), corners = []; for (let c = 0; c < 8; c++) corners.push([c & 1, c >> 1 & 1, c >> 2 & 1]);
  const edges = []; for (let a = 0; a < 8; a++) for (let b = a + 1; b < 8; b++) if ([1, 2, 4].includes(a ^ b)) edges.push([a, b]);
  const slope = p => { const e = 0.8; return unit([solid(p[0] + e, p[1], p[2]) - solid(p[0] - e, p[1], p[2]), solid(p[0], p[1] + e, p[2]) - solid(p[0], p[1] - e, p[2]), solid(p[0], p[1], p[2] + e) - solid(p[0], p[1], p[2] - e)]); };
  const normals = [];
  for (let k = 0; k < nz; k++) for (let j = 0; j < ny; j++) for (let i = 0; i < nx; i++) {
    const v = corners.map(c => f[at(i + c[0], j + c[1], k + c[2])]); let n = 0, s = [0, 0, 0];
    if (v.every(q => q > 0) || v.every(q => q <= 0)) continue;
    for (const [a, b] of edges) if ((v[a] > 0) !== (v[b] > 0)) { const t = v[a] / (v[a] - v[b]); for (let q = 0; q < 3; q++) s[q] += mix(corners[a][q], corners[b][q], t); n++; }
    let p = [x0 + (i + s[0] / n) * step, y0 + (j + s[1] / n) * step, z0 + (k + s[2] / n) * step];
    let g = slope(p); for (let q = 0; q < 2; q++) { p = add(p, g, -clamp(solid(...p), -step * 0.5, step * 0.5) * 0.8); g = slope(p); }
    // How much sky it sees: dark in the creases and down in the pocket.
    let sky = 0; for (const [r, m] of [[3, 0.28], [8, 0.27], [20, 0.25], [45, 0.20]]) sky += m * clamp(solid(...add(p, g, r)) / r, 0, 1);
    const id = w.put(p, [p[0] - p[2] * Math.sign(p[0] - 8) * 0.7, p[1] + p[2] * 0.25], tone(p, g, 0.16 + 0.84 * Math.pow(sky, 1.15)));
    ids[at(i, j, k)] = id; normals.push([id, g]);
  }
  const quad = (a, b, c, d, flip) => { if (a < 0 || b < 0 || c < 0 || d < 0) return; if (flip) [b, d] = [d, b]; w.tri(a, b, c); w.tri(a, c, d); };
  for (let k = 1; k < nz; k++) for (let j = 1; j < ny; j++) for (let i = 1; i < nx; i++) {
    const o = f[at(i, j, k)] > 0;
    if (o !== f[at(i + 1, j, k)] > 0) quad(ids[at(i, j - 1, k - 1)], ids[at(i, j, k - 1)], ids[at(i, j, k)], ids[at(i, j - 1, k)], o);
    if (o !== f[at(i, j + 1, k)] > 0) quad(ids[at(i - 1, j, k - 1)], ids[at(i - 1, j, k)], ids[at(i, j, k)], ids[at(i, j, k - 1)], o);
    if (o !== f[at(i, j, k + 1)] > 0) quad(ids[at(i - 1, j - 1, k)], ids[at(i, j - 1, k)], ids[at(i, j, k)], ids[at(i - 1, j, k)], o);
  }
  for (const [id, g] of normals) w.n[id] = g;
}
// Onto the skin of the solid, from a place near it, this far above it.
function onto(solid, p, above = 0) {
  const e = 0.6; let g = [0, 0, 1];
  for (let q = 0; q < 8; q++) { const d = solid(...p); g = unit([solid(p[0] + e, p[1], p[2]) - solid(p[0] - e, p[1], p[2]), solid(p[0], p[1] + e, p[2]) - solid(p[0], p[1] - e, p[2]), solid(p[0], p[1], p[2] + e) - solid(p[0], p[1], p[2] - e)]); p = add(p, g, -clamp(d, -6, 6) * 0.85); }
  return { p: add(p, g, above), g };
}
// Down onto the front or the back at x, y.
function drop(solid, x, y, way, above = 0) {
  let z = way * 170; for (let q = 0; q < 400 && solid(x, y, z) > 0.2; q++) z -= way * Math.max(solid(x, y, z) * 0.5, 0.25) * 1;
  return onto(solid, [x, y, z], above);
}
const strap = (w, list, wide = 2.7, thin = 1.15, tone = LACE) => { const c = w.curve(list.map(q => q.p), 5), g = w.curve(list.map(q => q.g), 5); w.cord(c, wide, thin, tone, g.map(unit), 6); };
const knot = (w, o, a, b, tone = LACE) => { for (const q of [a, b]) w.cord(w.curve([o, add(o, q, 0.45), add(add(o, q, 0.8), [0, -3, 2]), add(add(o, q), [0, -Math.abs(q[0]) * 0.35 - 3, 0])], 4), 2.4, 1.1, tone, null, 6); w.cord([add(o, unit(a), -4.5), o, add(o, unit(a), 4.5)], 3.8, 3.3, tone, null, 8); };
// A line of thread on the skin.
function thread(w, solid, points, above = 0.25) {
  for (let i = 0; i + 1 < points.length; i++) { const a = points[i], b = points[i + 1], n = Math.max(1, Math.round(len(sub(b, a)) / 4.6)); for (let k = 0; k < n; k++) { const p = [0.14, 0.86].map(q => onto(solid, a.map((x, c) => mix(x, b[c], (k + q) / n)), above).p); w.cord(p, 0.55, 0.55, [1, 0.72, 0, 0], null, 4); } }
}
const welt = (w, solid, points, r = 1.5, deep = -0.3, tone = EDGE) => w.cord(points.map(p => onto(solid, p, deep).p), r, r, tone, null, 6);
// The woven name on the strap.
function label(w, solid, a, b, c, tall) {
  const nu = 18, nv = 5, id = [], out = [];
  for (let j = 0; j <= nv; j++) for (let i = 0; i <= nu; i++) {
    const t = i / nu, mid = a.map((_, q) => (1 - t) ** 2 * a[q] + 2 * t * (1 - t) * b[q] + t * t * c[q]), o = onto(solid, add(mid, [0, 1, 0], (j / nv - 0.5) * tall), 1.7);
    id.push(w.put(o.p, [t * 60, (1 - j / nv) * 60], LABEL)); if (i == 0 || j == 0 || i == nu || j == nv) out.push([i, j, o.p]);
  }
  for (let j = 0; j < nv; j++) for (let i = 0; i < nu; i++) { const q = j * (nu + 1) + i; w.tri(id[q], id[q + 1 + nu + 1], id[q + 1], false); w.tri(id[q], id[q + nu + 1], id[q + nu + 2], false); }
  const ring = [...out.filter(q => q[1] == 0), ...out.filter(q => q[0] == nu && q[1] > 0), ...out.filter(q => q[1] == nv && q[0] < nu).reverse(), ...out.filter(q => q[0] == 0 && q[1] > 0 && q[1] < nv).reverse()].map(q => q[2]);
  w.cord(ring, 0.9, 0.9, [0.9, 0, 1, 0], null, 5, true);
}
// Round the hole at the back and over the strap: where a ray from inside goes out.
const hole = k => (x, y) => { const a = (x - 4) / k[0], b = (y - k[2]) / (y > k[2] ? k[1] : k[3]); return Math.pow(Math.abs(a) ** 2.3 + Math.abs(b) ** 2.3, 1 / 2.3) - 1; };
function opening(w, solid, k, r = 3.2) {
  const list = []; for (let i = 0; i < 44; i++) { const q = i / 44 * Math.PI * 2; let s = 5; while (hole(k)(4 + Math.cos(q) * s, k[2] + Math.sin(q) * s) < 0.03) s += 0.4; list.push(drop(solid, 4 + Math.cos(q) * (s + 1.0), k[2] + Math.sin(q) * (s + 1.0), -1, -0.6).p); }
  w.cord(list, r, r, EDGE, null, 8, true);
}
// Creases of soft leather.
const creases = (x, y, z) => 0.55 * Math.sin(x * 0.21 + y * 0.07 + 2 * Math.sin(y * 0.045)) * Math.sin(y * 0.16 - x * 0.05 + z * 0.06) + 0.25 * Math.sin(x * 0.43 - y * 0.23 + z * 0.3);

// ---------------------------------------------------------------- the web
// s 0..1 from the first finger to the thumb, t 0..1 from the crotch to the top.
function webbing(w, kind, lo, hi, sag) {
  const bend = (s, t) => { const a = lo(t), b = hi(t), p = a.map((v, k) => mix(v, b[k], s)), q = Math.sin(clamp(s, 0, 1) * Math.PI); const out = sag(t); return [p[0] + out[0] * q, p[1] + out[1] * q, p[2] + out[2] * q]; };
  const wide = 60, tall = 110, d = new Work((u, v) => bend(u / wide, v / tall)), full = [[0, 0], [60, 0], [60, 110], [0, 110]], all = (s, t) => poly(s, t, full);
  const round = (d, r) => { const t = clamp(d / r, 0, 1); return Math.sqrt(1 - (1 - t) ** 2); };
  const piece = (part, thick, r = 4, tone = 0.95, grain = 0.15, step = 1.8) => { for (const way of [1, -1]) d.sheet([-3, -3, 63, 114], step, part, (s, t) => way * thick * round(part(s, t), r), (s, t) => [tone * (0.55 + 0.45 * smooth(0, 5, part(s, t))), 0, 0, grain], way < 0); };
  const cross = (a, b, h = 4.2) => d.lace([[a[0], a[1], -1], [mix(a[0], b[0], 0.2), mix(a[1], b[1], 0.2), h], [mix(a[0], b[0], 0.8), mix(a[1], b[1], 0.8), h], [b[0], b[1], -1]], 2.6);
  const tie = (s, t, way) => d.lace([[s, t + 2, 1], [s + way * 1, t + 1, 4.4], [s + way * 5, t, 5.0], [s + way * 9, t - 1, 4.4], [s + way * 11, t - 2, 0]], 2.6);
  if (kind == 'trapeze') {
    // The outfielder's: a long tongue of leather, laced across to both sides.
    const tongue = (s, t) => Math.min(poly(s, t, [[21, 0], [39, 0], [41, 96], [19, 96]]), all(s, t)), top = (s, t) => poly(s, t, [[0, 92], [60, 92], [60, 110], [0, 110]]);
    const foot = (s, t) => poly(s, t, [[4, -3], [56, -3], [50, 16], [10, 16]]);
    piece((s, t) => Math.max(tongue(s, t), top(s, t), foot(s, t)), 3.2);
    for (const [a, b] of [[22, 1], [38, 59]]) {
      for (let t = 22; t < 90; t += 11) { const way = Math.sign(b - a); cross([a + way * -4, t], [b, t + 5]); cross([b, t - 2], [a - way * 4, t + 7], 5.6); d.cord([d.at(mix(a, b, 0.52), t + 1, 3), d.at(mix(a, b, 0.52), t + 4.5, 7), d.at(mix(a, b, 0.52), t + 8, 3)], 3.2, 2.6, LACE, null, 6); }
      const rail = []; for (let t = 10; t < 98; t += 6) rail.push(d.at(mix(a, b, 0.52), t, 2.6)); d.cord(rail, 2.3, 1.5, LACE, null, 6);
    }
    d.stitch([[23.5, 18], [22, 92]], 3.3); d.stitch([[36.5, 18], [38, 92]], 3.3); d.stitch([[3, 95.5], [57, 95.5]], 3.3);
  } else if (kind == 'h') {
    // The infielder's: two posts and two bars between them.
    const post = (x) => (s, t) => poly(s, t, [[x - 6.5, 0], [x + 6.5, 0], [x + 6.5, 104], [x - 6.5, 104]]);
    const bar = (y, r, a = 1, b = 59) => (s, t) => poly(s, t, [[a, y - r], [b, y - r], [b, y + r], [a, y + r]]);
    piece((s, t) => Math.max(bar(8, 10)(s, t), bar(100, 11)(s, t), bar(52, 7)(s, t)), 2.6);
    for (const x of [19, 41]) piece(post(x), 4.4);
    for (const x of [19, 41]) { d.stitch([[x - 4.3, 4], [x - 4.3, 100]], 4.0); d.stitch([[x + 4.3, 4], [x + 4.3, 100]], 4.0); }
    d.stitch([[3, 92], [57, 92]], 2.8); for (const x of [19, 41]) { cross([x - 4, 49], [x + 4, 56], 6.2); cross([x + 4, 49], [x - 4, 56], 7.0); }
  } else if (kind == 'bar') {
    // First base: one wide post between two bars.
    const post = (s, t) => poly(s, t, [[17, 0], [43, 0], [40, 104], [20, 104]]), bar = (y, r) => (s, t) => poly(s, t, [[0, y - r], [60, y - r], [60, y + r], [0, y + r]]);
    piece((s, t) => Math.max(bar(10, 13)(s, t), bar(98, 13)(s, t)), 2.8); piece(post, 4.6);
    d.stitch([[21, 4], [23.5, 100]], 4.5); d.stitch([[39, 4], [36.5, 100]], 4.5); d.stitch([[3, 88], [57, 88]], 3.0);
    for (let t = 32; t < 84; t += 12) { cross([20, t], [1, t + 4]); cross([40, t], [59, t + 4]); }
  } else {
    // The catcher's: closed, in two halves laced together.
    const part = (s, t) => Math.min(all(s, t), Math.abs(t - 54) - 0.8);
    piece(part, 4.2, 6, 0.97, 0.3); d.stitch([[4, 4], [4, 47], [56, 47], [56, 4]], 4.4); d.stitch([[4, 104], [4, 61], [56, 61], [56, 104]], 4.4);
    for (let i = 0; i < 6; i++) { const s = 7 + i * 8.6; d.lace([[s, 46, 1], [s, 48, 5], [s + 1.5, 54, 6.6], [s + 3, 60, 5], [s + 3, 62, 1]], 2.5); d.lace([[s + 3, 46, 1], [s + 3, 48, 5], [s + 1.5, 54, 5.4], [s, 60, 5], [s, 62, 1]], 2.5); }
  }
  // Rolled and wound at the top, and tied to finger and thumb.
  const top = []; for (let s = -3; s <= 63; s += 4) top.push(d.at(s, 109, 0)); d.cord(top, 5.2, 5.2, [0.92, 0, 0, 0.1], null, 10);
  for (let s = 4; s < 60; s += 8) d.lace([[s, 101, 2.5], [s, 103.5, 5.0], [s + 1.2, 109, 6.8], [s + 2.4, 115.5, 0.5], [s + 1.5, 109, -6.8], [s, 102, -3.5]], 2.5);
  for (let t = 8; t < 104; t += 12.5) { tie(4, t, -1); tie(56, t, 1); }
  for (const x of ['p', 'n', 'uv', 'c']) for (const y of d[x]) w[x].push(y);
  const from = w.p.length - d.p.length; for (const x of d.i) w.i.push(x + from);
  knot(w, d.at(-3, 109, 4), [-7, 22, 5], [10, 17, 8]); knot(w, d.at(63, 109, 4), [-18, 9, 4], [-8, 20, 6]);
}

// ---------------------------------------------------------------- fingered gloves
// k: how long the fingers are, curl: how far they come forward, dig: how much deeper the bowl is, in mm.
function glove(name, k, kind, curl = 1, dig = 0) {
  const w = new Work((u, v) => [u, v, 0]), L = y => y > 90 ? 90 + (y - 90) * k : y;
  const P = list => stall(list.map(q => [q[0], L(q[1]), q[1] > 100 && q[2] > 0 ? q[2] * mix(1, curl, smooth(100, 190, q[1])) : q[2], q[3], q[4], q[5] || 0]));
  const fingers = [
    P([[-20, 66, -9, 18, 19], [-23, 112, -8, 21.5, 18], [-29, 160, 4, 22.8, 16], [-36, 208, 30, 22.4, 14.5], [-38, 242, 62, 19.5, 13]]),
    P([[13, 66, -11, 18, 19], [14, 114, -10, 21.5, 18], [13.5, 164, 2, 22.8, 16], [10, 216, 28, 22.4, 14.5], [7, 253, 62, 19.5, 13]]),
    P([[45, 60, -9, 18, 19, 0.12], [51, 110, -4, 21.5, 18, 0.25], [55, 158, 11, 22.8, 16, 0.35], [54, 205, 39, 22.4, 14.5, 0.45], [49, 238, 70, 19.5, 13, 0.5]]),
    P([[66, 30, 0, 20, 21, 0.4], [81, 84, 14, 23, 18.5, 0.7], [90, 130, 35, 24, 16, 0.9], [92, 174, 63, 22.8, 14.5, 1.0], [85, 204, 88, 19.5, 13, 1.05]])];
  const thumb = P([[-38, 18, 4, 22, 21, -0.4], [-64, 66, 20, 27, 19, -0.8], [-83, 114, 46, 26, 16.5, -1.1], [-91, 158, 76, 23.5, 15, -1.2], [-88, 188, 100, 20, 13, -1.2]]);
  const open = hole([43, 25, 72, 27]), top = L(150);
  const outer = (x, y, z) => {
    // The body of the glove round the hand.
    const c = [3, 58, -1], e = [58, 84, 32], a = Math.abs((x - c[0]) / e[0]), b = Math.abs((y - c[1]) / e[1]), h = Math.abs((z - c[2]) / e[2]);
    let d = (Math.pow(a ** 3 + b ** 3 + h ** 2.6, 1 / 2.8) - 1) * 30;
    const pads = Math.min(egg(x, y, z, [60, 48, 26], [29, 54, 23]), egg(x, y, z, [-47, 50, 27], [25, 46, 24])); d = join(d, pads, 14);
    const f = fingers.map(q => q.far(x, y, z).d), soft = mix(16, 3.2, smooth(104, 150, y + z * 0.3)) * (z < -2 ? mix(1, 0.18, smooth(66, 96, y)) : 1);
    let four = f[0]; for (let i = 1; i < 4; i++) four = join(four, f[i], soft);
    d = join(d, join(four, 1e3, 0), 14); d = join(d, thumb.far(x, y, z).d, 24);
    // The crotch under the web, one skin from first finger to thumb.
    d = join(d, egg(x, y, z, [-48, 116, 4], [34, 36, 13]), 16);
    return d;
  };
  const solid = (x, y, z) => {
    let d = outer(x, y, z);
    if (d > 30) return d;
    // The pocket: a deep bowl from the heel to the web.
    d = carve(d, egg(x, y, z, [-20, L(150), 62 - dig], [56 + dig * 0.5, 76 + dig, 54]), 12);
    d = carve(d, egg(x, y, z, [18, 120, 74 - Math.min(dig, 3)], [66, 92 + dig, 50]), 16);
    // Never thinner than the hand in it.
    d = join(d, Math.max(hand(x, y, z) - 5.8, -hand(x, y, z) - 50), 8);
    // Where it folds.
    const fold = (a, b, c, e, r) => { const X = c - a, Y = e - b, t = clamp(((x - a) * X + (y - b) * Y) / (X * X + Y * Y), 0, 1); return Math.exp(-((Math.hypot(x - a - X * t, y - b - Y * t) / r) ** 2)) * (1 - 0.6 * t); };
    if (z > 2) d += 6.0 * fold(-10, 0, -16, 106, 6) + 5.0 * fold(70, 14, 30, 108, 6) + 1.6 * fold(40, 92, -10, 128, 7);
    d += creases(x, y, z) * 0.34;
    d = Math.max(d, -hand(x, y, z));
    // Open at the back and for the wrist.
    if (z < 0) d = Math.max(d, -open(x, y) * 26);
    const heel = z > 0 ? -5 + 5 * ((x - 6) / 55) ** 2 : 3 + 4 * ((x - 6) / 55) ** 2;
    return Math.max(d, heel - y);
  };
  const box = [-136, -12, -52, 130, L(286), 160];
  const inside = (x, y, z) => hand(x, y, z) < 1.4;
  net(w, solid, box, (p, g, s) => { const room = inside(...p); return [room ? s * 0.55 : s, 0, 0, room ? 0.6 : clamp(smooth(-0.1, 0.5, g[2]) * 1.15 * (1 - smooth(150, 235, p[1]) * 0.6), 0, 1)]; });
  // Welts between the fingers, and along thumb and little finger.
  for (let i = 0; i < 3; i++) {
    const a = fingers[i], b = fingers[i + 1], line = [];
    for (let q = 0.10; q < 0.90; q += 0.035) { const p = add(a.on(q, 1, 1).map(v => v / 2), b.on(q, -1, 1).map(v => v / 2)); line.push([p[0], p[1], p[2] - 15 * (1 - q * 0.45)]); }
    welt(w, solid, line, 1.5, -0.2);
  }
  for (const [f, side, from] of [[fingers[3], 1, 0.12], [thumb, -1, 0.12]]) { const line = [], sew = []; for (let q = from; q <= 1.0; q += 0.04) { line.push(f.on(q, side * 0.99, 1)); sew.push(f.on(q, side * 0.72, -1)); } welt(w, solid, line, 2.0, 0.1); thread(w, solid, sew); }
  // Two rows of thread down the back of each finger.
  for (const f of [...fingers, thumb]) for (const m of [-0.55, 0.55]) { const line = []; for (let q = 0.46; q < 0.93; q += 0.06) line.push(f.on(q, m, -1)); thread(w, solid, line); }
  opening(w, solid, [43, 25, 72, 27]);
  // The strap with its label, and its button.
  label(w, solid, [-27, 23.5, -38], [6, 22, -42], [38, 23.5, -38], 19);
  thread(w, solid, [[-42, 38, -36], [-38, 10, -34], [4, 7, -38], [46, 10, -34], [50, 38, -34]]);
  // The heel: a roll, and lace through eyelets.
  const roll = s => { const l = []; for (let x = -52; x <= 66; x += 5) l.push(drop(solid, x, (s > 0 ? -5 : 3) + (s > 0 ? 5 : 4) * ((x - 6) / 55) ** 2 + 2.5, s, -1.5).p); return l.filter(p => p[2] * s > 4 && Math.abs(p[2]) < 150); };
  w.cord(roll(1), 4.6, 4.6, [0.92, 0, 0, 0.3], null, 9); w.cord(roll(-1), 2.8, 2.8, EDGE, null, 8);
  for (let x = -44; x <= 60; x += 13) {
    const y = -3 + 5 * ((x - 6) / 55) ** 2, a = drop(solid, x, y + 18, 1, 0.3), b = drop(solid, x - 1, y + 12, 1, 1.4), c = drop(solid, x - 3, y + 4, 1, 4.2);
    strap(w, [{ p: add(a.p, a.g, -2.5), g: a.g }, { p: add(a.p, a.g, 1), g: a.g }, b, c, { p: [x - 5, y - 6, c.p[2] - 8], g: [0, -1, 0.2] }, { p: [x - 6, y - 3, c.p[2] - 15], g: [0, -0.5, -0.8] }]);
    const ring = []; for (let q = 0; q < 10; q++) ring.push(onto(solid, add(a.p, [Math.cos(q * Math.PI / 5) * 3.4, Math.sin(q * Math.PI / 5) * 3.4, 0]), 0.1).p); w.cord(ring, 1.0, 1.0, EDGE, null, 5, true);
  }
  // Finger tips tied to each other, in front and behind.
  for (let i = 0; i < 3; i++) for (const way of [1, -1]) {
    const a = fingers[i], b = fingers[i + 1], q = 0.87, l = [a.on(q, 0.35, way, -3), a.on(q + 0.01, 0.55, way, 1.0), a.on(q + 0.01, 0.95, way, 1.5), b.on(q + 0.01, -0.95, way, 1.5), b.on(q + 0.01, -0.55, way, 1.0), b.on(q, -0.35, way, -3)];
    const g = [0, -0.35 * way, way]; w.cord(w.curve(l, 5), 2.6, 1.2, LACE, w.curve(l, 5).map(() => unit(g)), 6);
  }
  // The laces that shape little finger and thumb.
  for (const [f, side] of [[fingers[3], 0.45], [thumb, -0.35]]) for (const way of [1, -1]) for (let q = 0.30; q < 0.86; q += 0.17) { const l = [f.on(q, side, way, -3), f.on(q + 0.015, side, way, 1), f.on(q + 0.05, side, way, 1.6), f.on(q + 0.085, side, way, 1), f.on(q + 0.10, side, way, -3)].map((p, i) => i % 4 ? onto(solid, p, 1.0).p : onto(solid, p, -3).p); const c = w.curve(l, 5); w.cord(c, 2.6, 1.2, LACE, c.map(p => onto(solid, p).g), 6); }
  const end = f => f.on(0.93, 0.9, -1, 2); knot(w, end(fingers[3]), [17, 9, -3], [15, -13, -6]);
  const low = drop(solid, 62, 26, -1, 2).p; knot(w, low, [22, -6, -9], [13, -24, -9]); const lowt = drop(solid, -50, 30, -1, 2).p; knot(w, lowt, [-23, 4, -8], [-19, -17, -8]);
  // The web, deep behind the pocket.
  const lo = t => { const f = fingers[0], q = mix(0.34, 0.95, t); return add(f.on(q, -0.86, 1), [2, 0, -5]); }, hi = t => { const q = mix(0.44, 0.97, t); return add(thumb.on(q, 0.86, 1), [-1, 0, -6]); };
  webbing(w, kind, lo, hi, t => [-5 - 6 * t, 12 * t, -14 - 12 * Math.sin(Math.PI * clamp(t, 0, 1))]);
  check(name, solid); w.save(name);
}

// ---------------------------------------------------------------- mitts
function mitt(name, o) {
  const w = new Work((u, v) => [u, v, 0]), X = o.wide, Y = o.tall, mid = o.mid;
  // Seen flat: the paddle of the four fingers, the thumb, and the gap for the web.
  const paddle = (x, y) => { const a = -0.10, u = (x - 30 * X) * Math.cos(a) - (y - mid) * Math.sin(a), v = (x - 30 * X) * Math.sin(a) + (y - mid) * Math.cos(a), rx = 74 * X, ry = 122 * Y, q = Math.pow(Math.abs(u / rx) ** 2.3 + Math.abs(v / ry) ** 2.3, 1 / 2.3); return (1 - q) * rx; };
  const limb = (x, y, path) => { let best = -1e9; for (let i = 0; i + 1 < path.length; i++) { const [a, b, r] = path[i], [c, d, s] = path[i + 1], X = c - a, Y = d - b, t = clamp(((x - a) * X + (y - b) * Y) / (X * X + Y * Y), 0, 1); best = Math.max(best, mix(r, s, t) - Math.hypot(x - a - X * t, y - b - Y * t)); } return best; };
  const T = [[-28 * X, 46, 42 * X], [-64 * X, 96 * Y, 35 * X], [-84 * X, 148 * Y, 28 * X], [-88 * X, 178 * Y, 24 * X]];
  const gap = [[-36 * X, 138 * Y], [-54 * X, 132 * Y], [-70 * X, 206 * Y], [-64 * X, 300 * Y], [-12 * X, 300 * Y], [-31 * X, 232 * Y]];
  const body = (x, y) => { const a = paddle(x, y), b = limb(x, y, T), k = 34, h = Math.max(k - Math.abs(a - b), 0) / k; return Math.min(Math.max(a, b) + h * h * k / 4, -poly(x, y, gap)); };
  // The bowl it is bent into: deep, with thumb, top and little finger coming forward.
  const c = o.deep, bowl = (x, y) => { const u = (x - c[0]) / c[2], v = (y - c[1]) / (y > c[1] ? c[3] : c[4]), r = Math.hypot(u, v); return c[5] * smooth(0, 1.25, r) * r - 3 + (o.floor || 0); };
  const open = hole(o.open), base = x => 4 + 5 * ((x - 6) / 60) ** 2;
  const solid = (x, y, z) => {
    const d = Math.min(body(x, y), 60), m = bowl(x, y), in_ = clamp(d, 0, 60);
    // A padded lip that rolls over into the pocket, all one piece of leather.
    const lip = o.lip * (1 - smooth(22, 54, in_)) + 5.5, t = clamp(in_ / (o.lip * 0.95), 0, 1), e = Math.sqrt(1 - (1 - t) ** 2);
    const front = z - m - lip * e, back = m - z - (o.back + 4 * smooth(170, 60, y)) * Math.sqrt(1 - (1 - clamp(in_ / 24, 0, 1)) ** 2);
    let q = Math.max(front * 0.75, back * 0.75, -d);
    const fold = (a, b, c, e, r) => { const X = c - a, Y = e - b, t = clamp(((x - a) * X + (y - b) * Y) / (X * X + Y * Y), 0, 1); return Math.exp(-((Math.hypot(x - a - X * t, y - b - Y * t) / r) ** 2)) * (1 - 0.55 * t); };
    q = z > m ? join(q, Math.max(hand(x, y, z) - 5.4, y - 132, -d + 3), 10) : join(join(q, Math.max(egg(x, y, z, [3, 46, 4], [64, 104, 42]), -d + 2), 30), Math.max(hand(x, y, z) - 5.2, y - 126), 14);
    if (z > m) q += o.lip * 0.30 * (fold(-10, 0, -18, 88, 6.5) + 0.85 * fold(98 * X, 56, 44, 96, 7)) + 1.6 * (fold(34, 250 * Y, 20, 176, 6) + fold(-8, 236 * Y, 2, 168, 6));
    else for (const [a, b, e, f] of o.lines) q += 2.2 * fold(a, b, e, f, 3.6);
    q += creases(x, y, z) * 0.35;
    q = Math.max(q, -hand(x, y, z));
    if (z < 0) q = Math.max(q, -open(x, y) * 26);
    const end = (z > 0 ? base(x) - 8 : base(x)) - y; return q > 8 || end > 8 ? Math.max(q, end) : carve(q, -end, 7);
  };
  const box = [-140 * X, -12, -56, 130 * X, mid + 138 * Y, 165];
  net(w, solid, box, (p, g, s) => { const room = hand(...p) < 1.4; return [room ? s * 0.55 : s, 0, 0, room ? 0.6 : smooth(18, 46, body(p[0], p[1])) * smooth(0, 0.4, g[2])]; });
  // Bound and laced tightly all the way round.
  const scan = new Work((u, v) => [u, v, 0]), rings = scan.sheet([-142 * X, 6, 132 * X, mid + 138 * Y], 3, body, () => 0, () => [1, 0, 0, 0]), ring = rings.sort((a, b) => b.length - a.length)[0];
  let area = 0; ring.forEach((p, i) => { const q = ring[(i + 1) % ring.length]; area += p[0] * q[1] - q[0] * p[1]; }); if (area < 0) ring.reverse();
  const rim = ring.filter(p => p[1] > 14);
  // The ring starts anew where it was cut at the heel.
  let cut = rim.findIndex((p, i) => len(sub(p, rim[(i + 1) % rim.length])) > 12), line = cut < 0 ? rim : [...rim.slice(cut + 1), ...rim.slice(0, cut + 1)];
  const edge = line.map(p => [p[0], p[1], bowl(...p)]); let piece = []; for (const [i, p] of [...edge, [1e6, 0, 0]].entries()) { if (piece.length && len(sub(p, edge[i - 1])) > 14) { if (piece.length > 8) w.cord(piece.filter((_, k) => k % 2 == 0), 3.0, 3.0, EDGE, null, 7); piece = []; } piece.push(p); }
  let run = 0;
  for (let i = 1; i + 1 < line.length; i++) {
    const p = line[i], q = line[i + 1]; run += Math.hypot(q[0] - p[0], q[1] - p[1]); if (run < 11) continue; run = 0;
    if (poly(p[0], p[1], gap) > -3 && p[1] < 226 * Y) continue;
    const a = line[i - 1], t = unit([q[0] - a[0], q[1] - a[1]]), n = [-t[1], t[0]], m = bowl(...p), put = (d, s, way, up) => drop(solid, p[0] + n[0] * d + t[0] * s, p[1] + n[1] * d + t[1] * s, way, up);
    const A = put(15, -2, 1, 0.4), B = put(9, -1, 1, 1.5), C = put(4, 0, 1, 1.5), E = put(5, 4, -1, 1.5), F = put(12, 5, -1, 0.4), o2 = [-n[0], -n[1], 0];
    strap(w, [{ p: add(A.p, A.g, -3), g: A.g }, { p: add(A.p, A.g, 0.8), g: A.g }, B, C, { p: [p[0] - n[0] * 3.9 + t[0] * 2, p[1] - n[1] * 3.9 + t[1] * 2, m], g: o2 }, E, { p: add(F.p, F.g, 0.6), g: F.g }, { p: add(F.p, F.g, -3), g: F.g }], 2.7, 1.15);
  }
  opening(w, solid, o.open, 3.4); label(w, solid, [-26, 23, -42], [6, 22, -48], [38, 23, -42], 19);
  thread(w, solid, [[-40, 40, -38], [-36, 12, -36], [4, 9, -42], [46, 12, -36], [48, 40, -36]]);
  for (const s of [1, -1]) { const l = []; for (let x = -50; x <= 62; x += 5) { let y = base(x) - (s > 0 ? 8 : 0) + 3, p = drop(solid, x, y, s, -1.5).p; while (!(Math.abs(p[2]) < 150) && y < 30) p = drop(solid, x, y += 2, s, -1.5).p; if (Math.abs(p[2]) < 150) l.push(p); } if (l.length > 3) w.cord(l, s > 0 ? 4.6 : 3.0, s > 0 ? 4.6 : 3.0, s > 0 ? [0.92, 0, 0, 0.3] : EDGE, null, 8); }
  for (const [a, b, e, f] of o.lines) { const l = []; for (let t = 0; t <= 1; t += 0.08) l.push(drop(solid, mix(a, e, t), mix(b, f, t), -1, 0).p); w.cord(l, 1.5, 1.5, EDGE, null, 6); }
  // The web.
  const lo = t => { const x = mix(-34 * X, -25 * X, t), y = mix(140 * Y, 236 * Y, t); return [x, y, bowl(x, y) + 3]; }, hi = t => { const x = mix(-58 * X, -70 * X, t), y = mix(134 * Y, 200 * Y, t); return [x, y, bowl(x, y) + 3]; };
  webbing(w, o.web, lo, hi, t => [-2, 14 * t, -8 - 6 * Math.sin(Math.PI * clamp(t, 0, 1))]);
  knot(w, drop(solid, 92 * X, 66, -1, 2).p, [21, -11, -10], [24, 7, -8]); knot(w, drop(solid, 44, 18, -1, 2).p, [13, -21, -8], [25, -10, -8]);
  check(name, solid); w.save(name);
}

// Does the hand of the nine men who were measured stay inside, and how deep is the pocket?
function check(name, solid) {
  const fs = require('fs'), file = __dirname + '/../../../../out/fix/hands.jsonl';
  const front = (x, y) => drop(solid, x, y, 1).p[2];
  let low = [1e9, 0, 0]; for (let x = -40; x <= 30; x += 4) for (let y = 110; y <= 190; y += 4) { const z = front(x, y); if (z > -40 && z < low[0]) low = [z, x, y]; }
  const B = { mitt: [4, 132, 72.5], first: [4, 112, 66], glove: [4, 124, 53.5], post: [4, 124, 53.5], webbed_h: [4, 140, 47.5], basket: [4, 131, 49.4], first_h: [4, 112, 66], webbed: [4, 140, 47.5] }[name]; B[0] *= -1; let gap = 1e9;
  for (let i = 0; i < 500; i++) { const u = 1 - 2 * (i + 0.5) / 500, q = i * 2.39996, r = Math.sqrt(1 - u * u); gap = Math.min(gap, solid(B[0] + 36.6 * r * Math.cos(q), B[1] + 36.6 * r * Math.sin(q), B[2] + 36.6 * u)); }
  let rim = -99; for (let y = 60; y < 240; y += 6) for (const x of [-100, -90, -80, 70, 80, 90]) rim = Math.max(rim, front(x, y));
  console.log(name, 'ball to leather', gap.toFixed(1), 'rim z', rim.toFixed(0));
  let out = 0, most = 0, all = 0;
  if (fs.existsSync(file)) for (const row of fs.readFileSync(file, 'utf8').trim().split('\n').map(JSON.parse)) for (let p of row.p) {
    if (p[1] < 12) continue; if (row.side == 'R') p = [-p[0], p[1], p[2]]; all++;
    // In the leather or in front of it.
    if (p[2] > 0) { const d = p[2] - front(p[0], p[1]); if (d > -1.5) { out++; most = Math.max(most, d); } }
  }
  console.log(name, 'pocket bottom z', low.map(x => Math.round(x)).join(), 'skin through the palm', out, 'of', all, 'most mm', most.toFixed(1));
}
const jobs = {
  // Short and shallow on the infield, where the ball has to come out at once; long and deep in the outfield; the pitcher's lies between.
  glove: () => glove('glove', 0.91, 'h', 0.84, -5), post: () => glove('post', 0.91, 'bar', 0.84, -5), basket: () => glove('basket', 1.03, 'closed'), webbed: () => glove('webbed', 1.18, 'trapeze', 1.14, 7), webbed_h: () => glove('webbed_h', 1.18, 'h', 1.14, 7),
  mitt: () => mitt('mitt', { wide: 1.10, tall: 0.96, mid: 122, lip: 27, back: 17, floor: 5, deep: [-2, 132, 92, 104, 112, 92], open: [43, 24, 76, 27], lines: [[-10, 116, -14, 216], [20, 118, 24, 226], [50, 112, 62, 210]], web: 'closed' }),
  first: () => mitt('first', { wide: 1.02, tall: 1.16, mid: 140, lip: 19, back: 15, floor: 4, deep: [-4, 134, 84, 142, 118, 92], open: [43, 24, 76, 27], lines: [[-8, 116, -12, 250], [20, 118, 22, 262], [48, 112, 58, 246]], web: 'bar' }), first_h: () => mitt('first_h', { wide: 1.02, tall: 1.16, mid: 140, lip: 19, back: 15, floor: 4, deep: [-4, 134, 84, 142, 118, 92], open: [43, 24, 76, 27], lines: [[-8, 116, -12, 250], [20, 118, 22, 262], [48, 112, 58, 246]], web: 'h' }) };
for (const k in jobs) if (!ONLY || ONLY == k) jobs[k]();
