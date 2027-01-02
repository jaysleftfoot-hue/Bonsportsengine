// Makes the quarterbacks' other throws out of recordings and of the throw the game has (BseClip reads them).
// node tools/clips/throws.mjs games/franchise/watch/gridiron/throws/throws.recipe.json <folder with the recordings> [only,these]
// Every throw names its sources and what part of him comes from which, then how that is changed: `turns` are smooth keys over time.
// 0 is the moment the ball leaves. x is to his left, y up, z to his man.
import fs from 'fs'
import path from 'path'
import { read, sub, len, dot } from './bvh.mjs'
const [file, folder, only] = process.argv.slice(2), book = JSON.parse(fs.readFileSync(file)), home = path.dirname(file)
const R = 60, FROM = -0.7, TO = 0.8, N = Math.round((TO - FROM) * R) + 1, D = Math.PI / 180
const unit = a => { const l = len(a) || 1; return a.map(v => v / l) }, mix = (a, b, s) => a.map((v, k) => v + (b[k] - v) * s)
const LIMBS = [[9, 11], [10, 12], [11, 13], [12, 14], [3, 5], [4, 6], [5, 7], [6, 8]]
const PARTS = { left_thigh: 0, right_thigh: 1, left_shin: 2, right_shin: 3, left_upper: 4, right_upper: 5, left_fore: 6, right_fore: 7 }
const GROUP = { legs: [0, 1, 2, 3], left_arm: [4, 6], right_arm: [5, 7] }
const near = (a, b) => { while (a - b > 180) a -= 360; while (a - b < -180) a += 360; return a }
const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]
const about = (v, ax, d) => { const c = Math.cos(d * D), s = Math.sin(d * D), k = dot(v, ax), q = cross(ax, v); return v.map((x, i) => x * c + q[i] * s + ax[i] * k * (1 - c)) }
// A smooth line through [time, value] keys that never goes beyond them (monotone cubic); flat before and after.
function key(keys, t) {
  if (typeof keys === 'number') return keys
  if (t <= keys[0][0]) return keys[0][1]
  const n = keys.length; if (t >= keys[n - 1][0]) return keys[n - 1][1]
  const d = [], m = []; for (let i = 0; i < n - 1; i++) d[i] = (keys[i + 1][1] - keys[i][1]) / (keys[i + 1][0] - keys[i][0])
  for (let i = 0; i < n; i++) m[i] = i === 0 || i === n - 1 ? 0 : d[i - 1] * d[i] <= 0 ? 0 : 2 * d[i - 1] * d[i] / (d[i - 1] + d[i])
  const i = keys.findIndex(k => k[0] > t) - 1, h = keys[i + 1][0] - keys[i][0], s = (t - keys[i][0]) / h
  return keys[i][1] * (1 + 2 * s) * (1 - s) ** 2 + h * m[i] * s * (1 - s) ** 2 + keys[i + 1][1] * s * s * (3 - 2 * s) + h * m[i + 1] * s * s * (s - 1)
}
const times = Array.from({ length: N }, (_, k) => FROM + k / R)
// One recording as poses. `zero` is the frame the ball leaves, `mirror` makes a left-hander a right-hander, `turn` corrects where his man is,
// `tempo` says which moment of the recording is shown when.
function recorded(src) {
  const { dt, frames } = read(`${folder}/${src.file}.bvh`), n = frames.length
  const list = src.mirror ? frames.map(f => { const q = f.map(p => [-p[0], p[1], p[2]]); return [0, 1, 2, 4, 3, 6, 5, 8, 7, 10, 9, 12, 11, 14, 13, 16, 15].map(i => q[i]) }) : frames
  const smooth = (src.smooth || 0.016) / dt, wide = Math.ceil(smooth * 2.5)
  const get = f => f.map(q => q)
  const at = (t, j) => { const c = src.zero + t / dt, o = [0, 0, 0]; let w = 0; for (let k = Math.floor(c) - wide; k <= Math.ceil(c) + wide; k++) { const g = list[Math.max(1, Math.min(n - 1, k))], q = Math.exp(-(((k - c) / smooth) ** 2)); for (let i = 0; i < 3; i++) o[i] += g[j][i] * q; w += q } return o.map(v => v / w) }
  const pose = t => Array.from({ length: 17 }, (_, j) => at(t, j))
  const a0 = pose(-0.025), b0 = pose(0.025), v = sub(b0[8], a0[8]), yaw = Math.atan2(v[0], v[2]) + (src.turn || 0) * D
  const own = p => [p[0] * Math.cos(yaw) - p[2] * Math.sin(yaw), p[1], p[0] * Math.sin(yaw) + p[2] * Math.cos(yaw)]
  const leg = (() => { const q = pose(0); return len(sub(q[9], q[11])) + len(sub(q[11], q[13])) })()
  const all = times.map(t => pose(src.tempo ? key(src.tempo, t) : t).map(own)), floor = [13, 14].map(j => Math.min(...all.map(q => q[j][1])))
  let h0 = null, s0
  return all.map((q, k) => {
    const a = all[Math.max(0, k - 1)], b = all[Math.min(N - 1, k + 1)], w = (Math.min(N - 1, k + 1) - Math.max(0, k - 1)) / R
    const hip = f => mix(f[9], f[10], .5), sho = f => mix(f[3], f[4], .5), ang = (l, r) => { const s = sub(q[l], q[r]); return Math.atan2(s[2], s[0]) / D }
    h0 = h0 === null ? near(ang(9, 10), 30) : near(ang(9, 10), h0); s0 = near(ang(3, 4), h0)
    const sp = sub(hip(b), hip(a)).map(c => c / w / leg); let down = 0
    ;[13, 14].forEach((j, i) => { if (len(sub(b[j], a[j])) / w < 0.45 && q[j][1] < floor[i] + 0.07) down |= 1 << i })
    return { up: unit(sub(sho(q), hip(q))), hips: h0, shoulders: s0, limbs: LIMBS.map(([x, y]) => unit(sub(q[y], q[x]))), speed: [sp[0], sp[2]], down }
  })
}
function made(src) { // A clip that is there already, such as today's throw.
  const c = JSON.parse(fs.readFileSync(path.resolve(home, src.clip)))
  const f = c.frames.map(f => ({ up: f[0], hips: f[1], shoulders: f[2], limbs: Array.from({ length: 8 }, (_, i) => f[3].slice(i * 3, i * 3 + 3)), speed: f[4], down: f[5] }))
  return times.map(t => { const k = Math.max(0, Math.min(f.length - 1.001, ((src.tempo ? key(src.tempo, t) : t) - c.from) * c.rate)), i = Math.floor(k), s = k - i, a = f[i], b = f[i + 1]
    return { up: unit(mix(a.up, b.up, s)), hips: a.hips + (b.hips - a.hips) * s, shoulders: a.shoulders + (b.shoulders - a.shoulders) * s, limbs: a.limbs.map((l, j) => unit(mix(l, b.limbs[j], s))), speed: mix(a.speed, b.speed, s), down: a.down } })
}
// Feet that stand still stand still: he starts in the stance he has in the game, his back foot stays where it is until
// the recording lifts it, and the front one goes through the air to where the recording puts it. His hips move as recorded, and his knees
// bend to fit. step: how much of the recorded step he takes (0: the front foot stays). over: how far his hips go over the back foot, as
// keys over time. light: how high the front foot comes off the ground, as keys.
// That stance was measured in the game, in lengths of his leg with his hips as the middle: he stands narrow, with his knees bent.
const SET = { hips: [0, 0.82, 0], feet: [[0, 0, 0.14], [-0.13, 0, -0.13]] }
function stands(frames, base, rec, how) {
  const walk = q => { let h = [0, 0]; return q.map((f, k) => { if (k) h = h.map((v, i) => v + (f.speed[i] + q[k - 1].speed[i]) / 2 / R); const legs = [0, 1].map(i => f.limbs[i].map((v, j) => (v + f.limbs[i + 2][j]) / 2)); const high = Math.max(...legs.map(l => -l[1])); return { hips: [h[0], high, h[1]], feet: legs.map(l => [h[0] + l[0], high + l[1], h[1] + l[2]]), legs } }) }
  const b = walk(rec), at = t => Math.max(0, Math.min(N - 1, Math.round((t - FROM) * R))), ease = s => { s = Math.max(0, Math.min(1, s)); return s * s * (3 - 2 * s) }
  const [up, down] = how.air || [-0.47, -0.2], k0 = at(up), kb = at(down), step = how.step ?? 1
  const A = SET, [front, back] = A.feet
  const goal = step ? [front[0], 0, back[2] + Math.max(0.27, Math.hypot(b[at(0)].feet[0][0] - b[kb].feet[1][0], b[at(0)].feet[0][2] - b[kb].feet[1][2]) * step)] : front
  const off = Math.max(at(-0.1), b.findIndex((q, k) => k > kb && q.feet[1][1] > 0.035)), last = at(0.42)
  const place = frames.map((f, k) => {
    const t = times[k], s = ease((t - up) / (down - up)), B = b[Math.min(k, last)]
    const l = mix(front, goal, s); l[1] = step ? 0.11 * Math.sin(Math.PI * Math.max(0, Math.min(1, (t - up) / (down - up)))) ** 2 : 0
    if (how.light) l[1] += key(how.light, t)
    const q = [...back]; if (off > 0 && k > off) { q[2] += Math.max(0, B.feet[1][2] - b[off].feet[1][2]); q[1] = Math.max(0, B.feet[1][1] - b[off].feet[1][1]) * (1 - ease((t - 0.42) / 0.2)) }
    let h
    if (step) { const to = [front[0], Math.min(b[k].hips[1], 0.87 + 0.05 * ease(t / 0.5)), back[2] + B.hips[2] - b[kb].feet[1][2]]; h = mix(A.hips, to, ease((t - up) / 0.32)) }
    else { h = A.hips.map((v, i) => i === 1 ? v + 0.05 * ease((t - up) / 0.5) : i === 0 ? v - 0.03 * ease((t - up) / 0.3) : v + (b[k].hips[2] - b[k0].hips[2]) * ease((t - up) / 0.2)) }
    if (how.over) { const w = key(how.over, t); h = [h[0] + (back[0] - h[0]) * w, h[1], h[2] + (back[2] - h[2]) * w] }
    return { h, feet: [l, q] } })
  // His hips come down until both legs reach.
  place.forEach(p => { for (const q of p.feet) { const wide = Math.hypot(p.h[0] - q[0], p.h[2] - q[2]); p.h[1] = Math.min(p.h[1], q[1] + Math.sqrt(Math.max(0.1, 0.985 ** 2 - wide * wide))) } })
  const high = place.map((_, k) => { let v = 0, w = 0; for (let d = -5; d <= 5; d++) { const g = Math.exp(-d * d / 12); v += Math.min(place[Math.max(0, Math.min(N - 1, k + d))].h[1], 1) * g; w += g } return v / w })
  place.forEach((p, k) => { p.h[1] = high[k] })
  frames.forEach((f, k) => {
    const p = place[k], n = place[Math.min(N - 1, k + 1)], m = place[Math.max(0, k - 1)], w = (Math.min(N - 1, k + 1) - Math.max(0, k - 1)) / R
    f.speed = [(n.h[0] - m.h[0]) / w, (n.h[2] - m.h[2]) / w]; f.down = 0
    for (const i of [0, 1]) {
      const d = sub(p.feet[i], p.h), far = Math.min(0.995, len(d)), ax = unit(d), toe = [Math.sin(-f.hips * D), 0, Math.cos(f.hips * D)]
      const bends = [base[k], rec[k]].map(q => sub(q.limbs[i], q.limbs[i + 2])), lean = ease((times[k] + 0.4) / 0.3)
      let pole = mix(bends[0], bends[1], lean).map((v, j) => v + toe[j] * 0.35); pole = unit(sub(pole, ax.map(v => v * dot(pole, ax))))
      const out = Math.sqrt(Math.max(0, 1 - far * far)); f.limbs[i] = unit(ax.map((v, j) => v * far + pole[j] * out)); f.limbs[i + 2] = unit(ax.map((v, j) => v * far - pole[j] * out))
      if (p.feet[i][1] < 0.02) f.down |= 1 << i
    } })
}
const r3 = a => a.map(v => +v.toFixed(3) + 0)
for (const one of book.throws) {
  if (only && !only.split(',').includes(one.name)) continue
  const from = Object.fromEntries(Object.entries(one.sources).map(([n, s]) => [n, s.clip ? made(s) : recorded(s)])), names = Object.keys(from)
  // Who gives which part: a name, or {name: share over time}.
  const shares = (part, t) => { const w = one.parts?.[part] ?? (part === 'hips' || part === 'shoulders' ? one.parts?.trunk : null) ?? names[0]; if (typeof w === 'string') return [[w, 1]]; const l = Object.entries(w).map(([n, k]) => [n, Math.max(0, key(k, t))]), sum = l.reduce((s, x) => s + x[1], 0); return l.map(([n, k]) => [n, k / sum]) }
  const frames = times.map((t, k) => {
    const sum = (part, pick) => shares(part, t).reduce((s, [n, w]) => { const v = pick(from[n][k]); return Array.isArray(v) ? (s || v.map(() => 0)).map((x, i) => x + v[i] * w) : (s || 0) + v * w }, null)
    const f = { up: unit(sum('trunk', q => q.up)), hips: sum('hips', q => q.hips), shoulders: sum('shoulders', q => q.shoulders), limbs: [], speed: sum('legs', q => q.speed) }
    for (const [g, ix] of Object.entries(GROUP)) for (const i of ix) f.limbs[i] = unit(sum(g, q => q.limbs[i]))
    f.down = from[shares('legs', t).sort((a, b) => b[1] - a[1])[0][0]][k].down
    return f
  })
  for (const [part, keys] of Object.entries(one.steers || {})) frames.forEach((f, k) => {
    const t = times[k], way = unit([1, 2, 3].map(c => key(keys.map(q => [q[0], unit(q.slice(1, 4))[c - 1]]), t))), w = key(keys.map(q => [q[0], q[4]]), t)
    if (t < keys[0][0] || t > keys.at(-1)[0]) return
    f.limbs[PARTS[part]] = unit(mix(f.limbs[PARTS[part]], way, w)) })
  if (one.feet) stands(frames, from.today, from[one.feet.from], one.feet)
  const T = one.turns || {}
  frames.forEach((f, k) => { const t = times[k], g = n => T[n] === undefined ? 0 : key(T[n], t), Z = [0, 0, 1], X = [1, 0, 0]
    // The arm with his shoulder as the middle: up towards his head (slot), and round him to the front (reach).
    for (const i of [5, 7]) { f.limbs[i] = about(f.limbs[i], Z, -g('slot')); f.limbs[i] = about(f.limbs[i], [0, 1, 0], g('reach')) }
    f.limbs[7] = about(f.limbs[7], Z, -g('fore_slot'))
    // His trunk: over to the side of his front arm, ahead to his man.
    f.up = about(about(f.up, Z, -g('tilt')), X, g('lean'))
    if (g('tilt_arm')) for (const i of [5, 7]) f.limbs[i] = about(f.limbs[i], Z, -g('tilt_arm'))
    f.hips += g('hips'); f.shoulders += g('shoulders')
    const far = T.stride === undefined ? 1 : key(T.stride, t)
    if (far !== 1) {
      const low = [0, 1].map(i => f.limbs[i][1] + f.limbs[i + 2][1])
      for (const i of [0, 1, 2, 3]) f.limbs[i] = unit([f.limbs[i][0], f.limbs[i][1], f.limbs[i][2] * far]); f.speed = f.speed.map(v => v * far)
      // A shorter step would drag the foot through the grass: in the air his knee bends until the foot is as high as it was.
      for (const i of [0, 1]) {
        const w = key([[[-0.5, 0], [-0.42, 1], [-0.3, 1], [-0.2, 0]], [[-0.1, 0], [0.02, 1]]][i], t); if (!w) continue
        const a0 = f.limbs[i], b0 = f.limbs[i + 2]; let lo = 0, hi = 50
        const bent = a => [about(a0, X, -a * (i ? 0 : 1)), about(b0, X, a)]
        if (a0[1] + b0[1] < low[i]) { for (let n = 0; n < 20; n++) { const m = (lo + hi) / 2, [p, q] = bent(m); if (p[1] + q[1] < low[i]) lo = m; else hi = m }
          const [p, q] = bent(lo * w); f.limbs[i] = p; f.limbs[i + 2] = q }
      } }
    if (T.go !== undefined) f.speed = f.speed.map(v => v * key(T.go, t)) })
  // Whatever was put together is made smooth once more, a little.
  const wide = one.smooth ?? 1.1
  const soft = (pick, k) => { let s = null, w = 0; for (let d = -4; d <= 4; d++) { const q = Math.exp(-d * d / (2 * wide * wide)), v = pick(frames[Math.max(0, Math.min(N - 1, k + d))]); s = (s || v.map(() => 0)).map((x, i) => x + v[i] * q); w += q } return s.map(x => x / w) }
  const out = frames.map((f, k) => [r3(unit(soft(q => q.up, k))), +soft(q => [q.hips], k)[0].toFixed(1), +soft(q => [q.shoulders], k)[0].toFixed(1), r3(f.limbs.flatMap((_, i) => unit(soft(q => q.limbs[i], k)))), r3(soft(q => q.speed, k)), f.down])
  fs.writeFileSync(path.join(home, one.name + '.json'), JSON.stringify({ name: one.name, credit: book.credit, rate: R, from: FROM, frames: out }))
  // What came out, on a man of 1.88 m: how his elbow bends, where the hand is from his shoulder, how fast it goes.
  const S = [0.30, 0.34], hand = f => f[3].slice(15, 18).map((v, i) => v * S[0] + f[3][21 + i] * S[1]), bend = f => 180 - Math.acos(Math.max(-1, Math.min(1, dot(f[3].slice(15, 18), f[3].slice(21, 24))))) / D
  console.log('\n' + one.name + '   slot at release ' + (Math.atan2(hand(out[42])[1], -hand(out[42])[0]) / D).toFixed(0))
  out.forEach((f, k) => { if (times[k] > -0.5 && times[k] < 0.45 && k % 3 === 0) { const jump = k ? Math.max(...f[3].map((v, i) => Math.abs(v - out[k - 1][3][i]))) : 0
    console.log(times[k].toFixed(2).padStart(5), 'hips', f[1].toFixed(0).padStart(4), 'sho', f[2].toFixed(0).padStart(4), 'up', f[0].map(v => v.toFixed(2)).join(' '), 'bend', bend(f).toFixed(0).padStart(4), 'hand', hand(f).map(v => v.toFixed(2)).join(' '), 'elbow', f[3].slice(15, 18).map(v => v.toFixed(2)).join(' '), 'most', jump.toFixed(2), 'go', f[4].map(v => v.toFixed(2)).join(' '), 'down', f[5]) } })
}
