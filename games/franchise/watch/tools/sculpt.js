// Shared by gloves.js and gear.js: surfaces that are laid out flat and bent round something, cords, laces and stitches.
const fs = require('fs'), out = process.argv[2];
const clamp = (x, a, b) => Math.min(Math.max(x, a), b), mix = (a, b, t) => a + (b - a) * t;
const smooth = (a, b, x) => { const t = clamp((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t); };
const add = (a, b, s = 1) => a.map((x, i) => x + b[i] * s), sub = (a, b) => add(a, b, -1);
const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
const len = a => Math.hypot(...a), unit = a => { const l = len(a) || 1; return a.map(x => x / l); };
const bump = (u, v, a, b, r, s = r) => Math.exp(-(((u - a) / r) ** 2) - ((v - b) / s) ** 2);
// How far inside a tapering limb through these [u, v, radius] a point is.
function limb(u, v, path) {
  let best = -1e9;
  for (let i = 0; i + 1 < path.length; i++) {
    const [a, b, r] = path[i], [c, d, s] = path[i + 1], x = c - a, y = d - b;
    const t = clamp(((u - a) * x + (v - b) * y) / (x * x + y * y), 0, 1);
    best = Math.max(best, mix(r, s, t) - Math.hypot(u - a - x * t, v - b - y * t));
  }
  return best;
}
const soft = (a, b, k) => { const h = Math.max(k - Math.abs(a - b), 0) / k; return Math.max(a, b) + h * h * k / 4; };
// Inside a polygon, positive, else negative.
function poly(u, v, p) {
  let d = 1e9, inside = false;
  for (let i = 0, j = p.length - 1; i < p.length; j = i++) {
    const [a, b] = p[i], [c, e] = p[j], t = clamp(((u - a) * (c - a) + (v - b) * (e - b)) / ((c - a) ** 2 + (e - b) ** 2), 0, 1);
    d = Math.min(d, Math.hypot(u - a - (c - a) * t, v - b - (e - b) * t));
    if ((b > v) !== (e > v) && u < (c - a) * (v - b) / (e - b) + a) inside = !inside;
  }
  return inside ? d : -d;
}
class Work {
  constructor(bend) { this.bend = bend; this.p = []; this.n = []; this.uv = []; this.c = []; this.i = []; }
  side(u, v) { const e = 0.5, a = sub(this.bend(u + e, v), this.bend(u - e, v)), b = sub(this.bend(u, v + e), this.bend(u, v - e)); return unit(cross(a, b)); }
  at(u, v, h) { return add(this.bend(u, v), this.side(u, v), h); }
  put(p, uv, c) { this.p.push(p); this.uv.push(uv); this.c.push(c); this.n.push([0, 0, 0]); return this.p.length - 1; }
  tri(a, b, c, flip) {
    if (flip) [b, c] = [c, b];
    const n = cross(sub(this.p[b], this.p[a]), sub(this.p[c], this.p[a]));
    if (len(n) < 1e-7) return;
    for (const k of [a, b, c]) this.n[k] = add(this.n[k], n);
    this.i.push(a, b, c);
  }
  // One side of a piece of leather: where inside(u, v) > 0, this high above the bend.
  sheet(box, step, inside, high, tone, back = false) {
    const [u0, v0, u1, v1] = box, w = Math.ceil((u1 - u0) / step), h = Math.ceil((v1 - v0) / step), d = [], made = new Map(), edges = new Map();
    for (let j = 0; j <= h; j++) for (let i = 0; i <= w; i++) d.push(inside(u0 + i * step, v0 + j * step));
    const point = (key, u, v) => {
      if (!made.has(key)) made.set(key, this.put(this.at(u, v, high(u, v)), [u, v], tone(u, v)));
      return made.get(key);
    };
    for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) {
      const c = [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]], ring = [], cut = [];
      for (let k = 0; k < 4; k++) {
        const a = c[k], b = c[(k + 1) % 4], ia = a[1] * (w + 1) + a[0], ib = b[1] * (w + 1) + b[0], da = d[ia], db = d[ib];
        if (da > 0) ring.push(point('c' + ia, u0 + a[0] * step, v0 + a[1] * step));
        if ((da > 0) !== (db > 0)) {
          const t = da / (da - db), u = u0 + mix(a[0], b[0], t) * step, v = v0 + mix(a[1], b[1], t) * step, key = Math.min(ia, ib) + '_' + Math.max(ia, ib);
          ring.push(point('e' + key, u, v)); cut.push([u, v]);
        }
      }
      for (let k = 1; k + 1 < ring.length; k++) this.tri(ring[0], ring[k], ring[k + 1], back);
      if (cut.length == 2) edges.set(edges.size, cut);
    }
    return this.chain([...edges.values()]);
  }
  chain(parts) {
    const key = p => p.map(x => x.toFixed(3)).join(), next = new Map(), rings = [];
    for (const [a, b] of parts) for (const [x, y] of [[a, b], [b, a]]) next.set(key(x), [...(next.get(key(x)) || []), y]);
    const seen = new Set();
    for (const [a] of parts) {
      if (seen.has(key(a))) continue;
      const ring = [a]; seen.add(key(a));
      for (let on = a; ;) { const to = (next.get(key(on)) || []).find(p => !seen.has(key(p))); if (!to) break; seen.add(key(to)); ring.push(to); on = to; }
      rings.push(ring);
    }
    return rings;
  }
  // A cord or strap through 3D points. flat: the way its thin side looks, for each point.
  cord(path, wide, thin, mask, flat = null, around = 8, closed = false) {
    path = path.filter((p, i) => !i || len(sub(p, path[i - 1])) > 0.05);
    const rows = [], n = path.length; let up = flat ? null : [0.31, 0.2, 0.93];
    for (let i = 0; i < n; i++) {
      const a = path[closed ? (i + n - 1) % n : Math.max(i - 1, 0)], b = path[closed ? (i + 1) % n : Math.min(i + 1, n - 1)], t = unit(sub(b, a));
      if (flat) up = flat[Math.min(i, flat.length - 1)];
      const x = unit(cross(up, t)), z = unit(cross(t, x)); if (!flat) up = z;
      const row = [];
      for (let k = 0; k < around; k++) { const q = k / around * Math.PI * 2; row.push(this.put(add(add(path[i], x, Math.cos(q) * wide), z, Math.sin(q) * thin), [i * 3, k * 2], mask)); }
      rows.push(row);
    }
    for (let i = 0; i < (closed ? n : n - 1); i++) for (let k = 0; k < around; k++) {
      const a = rows[i][k], b = rows[i][(k + 1) % around], c = rows[(i + 1) % n][(k + 1) % around], d = rows[(i + 1) % n][k];
      this.tri(a, b, c); this.tri(a, c, d);
    }
    if (!closed) for (const [row, way] of [[rows[0], 1], [rows[n - 1], 0]]) for (let k = 1; k + 1 < around; k++) way ? this.tri(row[0], row[k + 1], row[k]) : this.tri(row[0], row[k], row[k + 1]);
  }
  curve(points, parts = 5) {
    const made = [], n = points.length;
    for (let i = 0; i + 1 < n; i++) for (let k = 0; k < parts; k++) {
      const t = k / parts, a = points[Math.max(i - 1, 0)], b = points[i], c = points[i + 1], d = points[Math.min(i + 2, n - 1)];
      made.push(b.map((_, q) => 0.5 * (2 * b[q] + (c[q] - a[q]) * t + (2 * a[q] - 5 * b[q] + 4 * c[q] - d[q]) * t * t + (3 * b[q] - a[q] - 3 * c[q] + d[q]) * t ** 3)));
    }
    made.push(points[n - 1]); return made;
  }
  // A flat rawhide lace through [u, v, height] points on this bend.
  lace(points, wide = 2.5, tone = LACE) { const c = this.curve(points, 5); this.cord(c.map(p => this.at(...p)), wide, 1.05, tone, c.map(p => this.side(p[0], p[1])), 6); }
  // Two loose ends and a knot.
  tails(u, v, h, a, b) {
    const o = this.at(u, v, h);
    for (const w of [a, b]) this.cord(this.curve([o, add(o, w, 0.5), add(add(o, w), [0, -Math.abs(w[0]) * 0.18, 0])], 4), 2.3, 1.0, LACE, null, 5);
    this.cord([add(o, unit(a), -4), add(o, unit(a), 4)], 3.4, 3.0, LACE, null, 7);
  }
  stitch(points, h, back = 1) { for (let i = 0; i + 1 < points.length; i++) { const a = points[i], b = points[i + 1], n = Math.max(1, Math.round(Math.hypot(b[0] - a[0], b[1] - a[1]) / 5)); for (let k = 0; k < n; k++) { const q = [0.15, 0.85].map(s => { const t = (k + s) / n, u = mix(a[0], b[0], t), v = mix(a[1], b[1], t); return this.at(u, v, (typeof h == 'function' ? h(u, v) : h) + 0.35 * back); }); this.cord(q, 0.55, 0.45, LACE, null, 4); } } }
  save(name) {
    const n = this.p.length, b = Buffer.alloc(8 + n * 48 + this.i.length * 4); let o = 0;
    b.writeInt32LE(n, 0); b.writeInt32LE(this.i.length, 4); o = 8;
    for (let k = 0; k < n; k++) for (const x of [...this.p[k].map(x => x / 1000), ...unit(this.n[k]), this.uv[k][0] / 60, this.uv[k][1] / 60, ...this.c[k]]) { b.writeFloatLE(x, o); o += 4; }
    for (const k of this.i) { b.writeInt32LE(k, o); o += 4; }
    fs.writeFileSync(`${out}/${name}.bin`, b); console.log(name, n, 'points', this.i.length / 3, 'triangles');
  }
}
const LACE = [1, 1, 0, 0], EDGE = [1, 0, 1, 0];
const dome = (d, w) => { const t = clamp(d / w, 0, 1); return Math.sqrt(1 - (1 - t) ** 2); };
module.exports = { out, clamp, mix, smooth, add, sub, cross, len, unit, bump, limb, soft, poly, Work, LACE, EDGE, dome };
