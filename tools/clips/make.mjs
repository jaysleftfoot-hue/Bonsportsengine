// Makes a clip for the engine's bodies (BseClip) out of one or two recordings.
// node tools/clips/make.mjs recipe.json folder_with_bvh out.json
// What is kept are directions, not places, so that a clip fits a body of any size:
//  up: the trunk; hips, shoulders: how far they are turned, in degrees, 0 = square to where the clip goes; limbs: eight unit vectors
//  (thigh L R, shin L R, upper arm L R, forearm L R) as x to the left, y up, z ahead; speed of the hips in leg lengths a second;
//  down: which feet stand, 1 left + 2 right.
import fs from 'fs'
import { read, sub, len } from './bvh.mjs'
const [recipe, folder, out] = [JSON.parse(fs.readFileSync(process.argv[2])), process.argv[3], process.argv[4]]
const R = recipe.rate || 60, unit = a => { const l = len(a); return a.map(v => v / l) }, mix = (a, b, s) => a.map((v, k) => v + (b[k] - v) * s)
const LIMBS = [[9, 11], [10, 12], [11, 13], [12, 14], [3, 5], [4, 6], [5, 7], [6, 8]]
const near = (a, b) => { while (a - b > 180) a -= 360; while (a - b < -180) a += 360; return a }
function one(src) {
  const { dt, frames } = read(`${folder}/${src.file}.bvh`)
  // A little smoothing: the cameras shake by some millimetres.
  const soft = frames.map((f, k) => f.map((p, j) => [0, 1, 2].map(c => { let s = 0, w = 0; for (let d = -3; d <= 3; d++) { const g = frames[Math.min(frames.length - 1, Math.max(0, k + d))]; const q = Math.exp(-d * d / 4); s += g[j][c] * q; w += q } return s / w })))
  const z = src.zero; // Ahead is where the right hand goes at that moment, or where his hips look.
  const v = src.ahead === 'hips' ? [-sub(soft[z][9], soft[z][10])[2], 0, sub(soft[z][9], soft[z][10])[0]] : sub(soft[z + 3][8], soft[z - 3][8]); const yaw = Math.atan2(v[0], v[2]) + (src.turn || 0) * Math.PI / 180
  const own = p => [p[0] * Math.cos(yaw) - p[2] * Math.sin(yaw), p[1], p[0] * Math.sin(yaw) + p[2] * Math.cos(yaw)]
  const get = t => { const k = z + t / dt, i = Math.max(0, Math.min(frames.length - 2, Math.floor(k))); return soft[i].map((p, j) => own(mix(p, soft[i + 1][j], Math.max(0, Math.min(1, k - i))))) }
  const leg = len(sub(soft[z][9], soft[z][11])) + len(sub(soft[z][11], soft[z][13]))
  const floor = [13, 14].map(j => Math.min(...soft.map(f => f[j][1])))
  const res = []; let h0 = null, s0 = null
  for (let t = recipe.from; t <= recipe.to + 1e-6; t += 1 / R) {
    const q = get(t), a = get(t - 1 / R), b = get(t + 1 / R); const hip = f => mix(f[9], f[10], .5), sho = f => mix(f[3], f[4], .5)
    const ang = (l, r) => { const s = sub(q[l], q[r]); return Math.atan2(s[2], s[0]) * 180 / Math.PI }
    h0 = h0 === null ? ang(9, 10) : near(ang(9, 10), h0); s0 = near(ang(3, 4), h0)
    const sp = sub(hip(b), hip(a)).map(c => c * R / 2 / leg)
    let down = 0; [13, 14].forEach((j, k) => { const s = Math.hypot(...sub(b[j], a[j])) * R / 2; if (s < 0.45 * Math.max(1, 60 / R / 4) && q[j][1] < floor[k] + 0.07) down |= 1 << k })
    res.push({ up: unit(sub(sho(q), hip(q))), hips: h0, shoulders: s0, limbs: LIMBS.map(([x, y]) => unit(sub(q[y], q[x]))), speed: [sp[0], sp[2]], down })
  }
  return res
}
const made = recipe.from_recordings.map(one); const [A, B] = made
const r3 = a => a.map(v => +v.toFixed(3))
const frames = A.map((a, k) => { const b = B && B[k]; if (!b) return a; const w = recipe.second
  return { up: unit(mix(a.up, b.up, w.trunk)), hips: a.hips + (b.hips - a.hips) * w.trunk, shoulders: a.shoulders + (b.shoulders - a.shoulders) * w.trunk,
    limbs: a.limbs.map((l, i) => unit(mix(l, b.limbs[i], i < 4 ? w.legs : i % 2 ? w.right_arm : w.left_arm))), speed: a.speed, down: a.down } })
// Where the recording isn't how it should look, a recipe steers: "steers": {"right_upper": [[time, x, y, z, how much], ...]}.
const PARTS = { left_thigh: 0, right_thigh: 1, left_shin: 2, right_shin: 3, left_upper: 4, right_upper: 5, left_fore: 6, right_fore: 7 }
for (const [part, keys] of Object.entries(recipe.steers || {})) frames.forEach((f, k) => {
  const t = recipe.from + k / R; let i = keys.findIndex(q => q[0] > t); if (i <= 0) return
  const a = keys[i - 1], b = keys[i]; let s = (t - a[0]) / (b[0] - a[0]); s = s * s * (3 - 2 * s) * 0.5 + s * 0.5
  const way = unit(mix(unit(a.slice(1, 4)), unit(b.slice(1, 4)), s)), w = a[4] + (b[4] - a[4]) * s
  if (part === 'trunk') f.up = unit(mix(f.up, way, w)); else f.limbs[PARTS[part]] = unit(mix(f.limbs[PARTS[part]], way, w))
})
fs.writeFileSync(out, JSON.stringify({ name: recipe.name, credit: recipe.credit, rate: R, from: recipe.from, frames: frames.map(f => [r3(f.up), +f.hips.toFixed(1), +f.shoulders.toFixed(1), r3(f.limbs.flat()), r3(f.speed), f.down]) }))
frames.forEach((f, k) => { if (k % 4 === 0) { const U = f.limbs[5], F = f.limbs[7]; const c = U[0] * F[0] + U[1] * F[1] + U[2] * F[2]
  console.log((recipe.from + k / R).toFixed(2), 'hips', f.hips.toFixed(0), 'sho', f.shoulders.toFixed(0), 'up', r3(f.up).join(' '), 'elbow bend', (180 - Math.acos(c) * 57.3).toFixed(0), 'elbow', r3(U).join(' '), 'speed', r3(f.speed).join(' '), 'down', f.down) } })
