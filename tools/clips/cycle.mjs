// Makes one running or walking cycle out of a recording: the average of all its whole strides, from one landing of the left foot to the next.
// node tools/clips/cycle.mjs recipe.json folder_with_bvh out.json
// recipe: {name, credit, gaits: [{name, file, mirror}]}. Everything is in the same directions as in make.mjs, with speed in leg lengths a second,
// pace in strides a second, stand the share of a stride one foot is down, and high the height of the hips over the ankle in leg lengths.
import fs from 'fs'
import { read, sub, len } from './bvh.mjs'
const [recipe, folder, out] = [JSON.parse(fs.readFileSync(process.argv[2])), process.argv[3], process.argv[4]]
const N = 32, LIMBS = [[9, 11], [10, 12], [11, 13], [12, 14], [3, 5], [4, 6], [5, 7], [6, 8]]
const SWAP = [0, 1, 2, 4, 3, 6, 5, 8, 7, 10, 9, 12, 11, 14, 13, 16, 15]
const unit = a => { const l = len(a) || 1; return a.map(v => v / l) }, mix = (a, b, s) => a.map((v, k) => v + (b[k] - v) * s), r3 = a => a.map(v => +v.toFixed(3))
function strides(file) {
  const { dt, frames } = read(`${folder}/${file}.bvh`)
  const soft = frames.map((f, k) => f.map((p, j) => [0, 1, 2].map(c => { let s = 0, w = 0; for (let d = -3; d <= 3; d++) { const g = frames[Math.min(frames.length - 1, Math.max(0, k + d))], q = Math.exp(-d * d / 4); s += g[j][c] * q; w += q } return s / w })))
  const leg = len(sub(soft[0][9], soft[0][11])) + len(sub(soft[0][11], soft[0][13]))
  const hip = f => mix(f[9], f[10], .5), sho = f => mix(f[3], f[4], .5)
  const floor = [13, 14].map(j => Math.min(...soft.map(f => f[j][1])))
  const toe = [15, 16].map(j => Math.min(...soft.map(f => f[j][1])))
  // A foot is down while its toes or its heel stand nearly still on the ground.
  const down = [0, 1].map(i => soft.map((f, k) => { const a = soft[Math.max(0, k - 1)], b = soft[Math.min(soft.length - 1, k + 1)]; const sp = j => Math.hypot(b[j][0] - a[j][0], b[j][2] - a[j][2]) / (2 * dt); return (sp(15 + i) < 1.3 && f[15 + i][1] < toe[i] + 0.035) || (sp(13 + i) < 1.0 && f[13 + i][1] < floor[i] + 0.04) }))
  const lands = i => { const r = []; for (let k = 3; k < soft.length - 3; k++) if (down[i][k] && !down[i][k - 1] && down[i][k + 2] && (!r.length || k - r[r.length - 1] > 0.3 / dt)) r.push(k); return r }
  const res = []
  for (const side of [0, 1]) { const L = lands(side)
    for (let n = 0; n + 1 < L.length; n++) { const a = L[n], b = L[n + 1], go = sub(hip(soft[b]), hip(soft[a])); const yaw = Math.atan2(go[0], go[2]), T = (b - a) * dt
      const own = p => { const x = p[0] * Math.cos(yaw) - p[2] * Math.sin(yaw), z = p[0] * Math.sin(yaw) + p[2] * Math.cos(yaw); return [side ? -x : x, p[1], z] }
      const fr = []
      for (let s = 0; s < N; s++) { const k = a + (b - a) * s / N, i = Math.floor(k); let q = soft[i].map((p, j) => own(mix(p, soft[i + 1][j], k - i))); if (side) q = SWAP.map(j => q[j])
        const ang = (l, r) => { const v = sub(q[l], q[r]); return Math.atan2(v[2], v[0]) * 180 / Math.PI }
        fr.push({ up: unit(sub(sho(q), hip(q))), hips: ang(9, 10), sho: ang(3, 4), limbs: LIMBS.map(([x, y]) => unit(sub(q[y], q[x]))), high: (hip(q)[1] - Math.min(...floor)) / leg }) }
      const share = i => { let c = 0; for (let k = a; k < b; k++) c += down[i][k]; return c / (b - a) }
      res.push({ fr, T, speed: Math.hypot(go[0], go[2]) / T / leg, stand: (share(0) + share(1)) / 2 }) } }
  return res
}
const gaits = recipe.gaits.map(g => { const all = g.files.flatMap(strides); const avg = f => all.reduce((s, x) => s + f(x), 0) / all.length
  const frames = Array.from({ length: N }, (_, s) => { const m = f => { const v = all.map(x => f(x.fr[s])); return v[0].map((_, c) => v.reduce((a, y) => a + y[c], 0) / v.length) }
    return [r3(unit(m(f => f.up))), ...r3(m(f => [f.hips, f.sho])), r3(Array.from({ length: 8 }, (_, i) => unit(m(f => f.limbs[i]))).flat()), +m(f => [f.high])[0].toFixed(3)] })
  const o = { name: g.name, speed: +avg(x => x.speed).toFixed(2), pace: +(1 / avg(x => x.T)).toFixed(3), stand: +avg(x => x.stand).toFixed(3), frames }
  const knee = f => { const a = f[3].slice(0, 3), b = f[3].slice(6, 9); return Math.acos(Math.min(1, a[0] * b[0] + a[1] * b[1] + a[2] * b[2])) * 57.3 }, elb = f => { const a = f[3].slice(12, 15), b = f[3].slice(18, 21); return Math.acos(Math.min(1, a[0] * b[0] + a[1] * b[1] + a[2] * b[2])) * 57.3 }
  const R = (h) => { const v = frames.map(h); return Math.min(...v).toFixed(0) + '..' + Math.max(...v).toFixed(0) }
  console.log(o.name, 'strides', all.length, 'speed', o.speed, 'legs/s =', (o.speed * .93).toFixed(1), 'm/s for 1.9 m; pace', o.pace, 'stand', o.stand, 'knee', R(knee), 'elbow', R(elb), 'hips', R(f => f[1]), 'sho', R(f => f[2]), 'thigh', R(f => Math.atan2(f[3][2], -f[3][1]) * 57.3), 'lean', R(f => Math.atan2(f[0][2], f[0][1]) * 57.3), 'high', frames.map(f => f[4]).filter((_, i) => i % 4 == 0).join(' '))
  return o })
fs.writeFileSync(out, JSON.stringify({ credit: recipe.credit, gaits }))
