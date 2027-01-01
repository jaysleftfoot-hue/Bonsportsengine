// Strides of somebody who runs forwards, backwards or sideways while he looks ahead, with what his hands, ankles and toes do, out of 100STYLE.
// node tools/clips/ways.mjs recipe.json folder_with_bvh out.json
// Everything is as he sees it himself: x to his left, y up, z ahead. Whoever steps to his right is mirrored, so "side" always goes left.
// A hand is told by his arm: x towards his middle round the hinge of the elbow, y along the forearm, z = x cross y.
import fs from 'fs'
import { read, sub, len, dot } from './bvh.mjs'
const [recipe, folder, out] = [JSON.parse(fs.readFileSync(process.argv[2])), process.argv[3], process.argv[4]]
const N = 32, LIMBS = [[9, 11], [10, 12], [11, 13], [12, 14], [3, 5], [4, 6], [5, 7], [6, 8]]
const SWAP = [0, 1, 2, 4, 3, 6, 5, 8, 7, 10, 9, 12, 11, 14, 13, 16, 15]
const unit = a => { const l = len(a) || 1; return a.map(v => v / l) }, mix = (a, b, s) => a.map((v, k) => v + (b[k] - v) * s), r3 = a => a.map(v => +v.toFixed(3))
const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]
const cuts = Object.fromEntries(fs.readFileSync(`${folder}/Frame_Cuts.csv`, 'utf8').trim().split(/\r?\n/).slice(1).map(l => { const c = l.split(','); return [c[0], c] }))
const COL = { BR: 1, BW: 3, FR: 5, FW: 7, ID: 9, SR: 11, SW: 13 }
function strides(file, want) {
  const [style, kind] = file.split('_'), from = +cuts[style][COL[kind]], to = +cuts[style][COL[kind] + 1]
  const { dt, frames } = read(`${folder}/${file}.bvh`)
  const all = frames.slice(from, to)
  const flat = f => [...f, ...f.more.tips, ...f.more.toes, ...f.more.palms]
  const raw = all.map(flat)
  const soft = raw.map((f, k) => f.map((p, j) => [0, 1, 2].map(c => { let s = 0, w = 0; for (let d = -2; d <= 2; d++) { const g = raw[Math.min(raw.length - 1, Math.max(0, k + d))], q = Math.exp(-d * d / 2); s += g[j][c] * q; w += q } return s / w })))
  const leg = len(sub(soft[0][9], soft[0][11])) + len(sub(soft[0][11], soft[0][13]))
  const hip = f => mix(f[9], f[10], .5), sho = f => mix(f[3], f[4], .5)
  const low = j => { const v = soft.map(f => f[j][1]).sort((a, b) => a - b); return v[Math.floor(v.length * .02)] }
  const floor = [low(13), low(14)], toe = [low(15), low(16)]
  // Down is a foot near the ground that hardly moves, heel or toes; the recordings drift a little.
  const down = [0, 1].map(i => soft.map((f, k) => { const a = soft[Math.max(0, k - 1)], b = soft[Math.min(soft.length - 1, k + 1)]; const sp = j => Math.hypot(b[j][0] - a[j][0], b[j][2] - a[j][2]) / (2 * dt); return (sp(15 + i) < 0.9 && f[15 + i][1] < toe[i] + 0.05) || (sp(13 + i) < 0.7 && f[13 + i][1] < floor[i] + 0.05) }))
  const lands = i => { const r = []; for (let k = 3; k < soft.length - 3; k++) if (down[i][k] && !down[i][k - 1] && !down[i][k - 2] && down[i][k + 1] && down[i][k + 2] && (!r.length || k - r[r.length - 1] > 0.25 / dt)) r.push(k); return r }
  const res = []
  for (const side of [0, 1]) { const L = lands(side)
    for (let n = 0; n + 1 < L.length; n++) { const a = L[n], b = L[n + 1], T = (b - a) * dt; if (T > (/W$/.test(kind) ? 1.6 : 1.1)) continue
      // Ahead is where his hips look, over the whole stride.
      let fx = 0, fz = 0; for (let k = a; k < b; k++) { const v = unit(sub(soft[k][9], soft[k][10])); fx += -v[2]; fz += v[0] }
      const yaw = Math.atan2(fx, fz)
      const own = p => { const x = p[0] * Math.cos(yaw) - p[2] * Math.sin(yaw), z = p[0] * Math.sin(yaw) + p[2] * Math.cos(yaw); return [x, p[1], z] }
      const go = own(sub(hip(soft[b]), hip(soft[a]))), speed = Math.hypot(go[0], go[2]) / T / leg, dir = [go[0] / T / leg / speed, go[2] / T / leg / speed]
      // For a step to the right everything is mirrored, for a stride that starts with the right foot too.
      const sideways = want === 'side'
      if (sideways ? Math.abs(dir[0]) < .92 : (want === 'back' ? -dir[1] : dir[1]) < .95) continue
      const flip = sideways ? dir[0] < 0 : side === 1
      if (sideways && (side === 1) !== flip) continue // it starts with the foot that leads
      const turned = soft.slice(a, b + 2).map(f => { let q = f.map(own); if (flip) { q = q.map(p => [-p[0], p[1], p[2]]); q = [...SWAP, 18, 17, 20, 19, 22, 21].map(j => q[j]) } return q })
      const fr = []
      // Sideways the two feet don't land half a stride apart. The engine's do, so the other leg's share is moved there.
      const other = flip ? 0 : 1, first = [...Array(b - a).keys()].find(k => k > 3 && down[flip ? (sideways ? 0 : other) : 1][a + k] && !down[flip ? (sideways ? 0 : other) : 1][a + k - 1])
      const late = first === undefined ? 0 : first / (b - a) - .5
      const at = k => { k = ((k % (b - a)) + (b - a)) % (b - a); const i = Math.floor(k); return turned[i].map((p, j) => mix(p, turned[i + 1][j], k - i)) }
      for (let s = 0; s < N; s++) { const k = (b - a) * s / N, q = at(k)
        { const o = at(k + late * (b - a)), d = sub(hip(q), hip(o)); for (const j of [10, 12, 14, 16, 20]) q[j] = o[j].map((v, c) => v + d[c]) }
        const ang = (l, r) => { const v = sub(q[l], q[r]); return Math.atan2(v[2], v[0]) * 180 / Math.PI }
        const hands = [0, 1].map(h => { const up = unit(sub(q[5 + h], q[3 + h])), y = unit(sub(q[7 + h], q[5 + h])); let x = unit(cross(y, up)); if (h === 1) x = x.map(v => -v); const z = cross(x, y); const told = v => { const r = [dot(v, x), dot(v, y), dot(v, z)]; return h === 1 ? [r[0], r[1], -r[2]] : r }; return [told(unit(sub(q[17 + h], q[7 + h]))), told(unit(q[21 + h]))] })
        // How far the toes point down against the shin (0 is a right angle), and the toes against the foot.
        const feet = [0, 1].map(h => { const shin = unit(sub(q[13 + h], q[11 + h])), foot = unit(sub(q[15 + h], q[13 + h])), toes = unit(sub(q[19 + h], q[15 + h])); return [Math.PI / 2 - Math.acos(Math.max(-1, Math.min(1, dot(shin, foot)))), Math.asin(Math.max(-1, Math.min(1, toes[1]))) - Math.asin(Math.max(-1, Math.min(1, foot[1])))] })
        fr.push({ up: unit(sub(sho(q), hip(q))), hips: ang(9, 10), sho: ang(3, 4), limbs: LIMBS.map(([x, y]) => unit(sub(q[y], q[x]))), high: (hip(q)[1] - Math.min(...floor)) / leg, hands: hands.flat(2), feet: feet.flat() }) }
      const share = i => { let c = 0; for (let k = a; k < b; k++) c += down[i][k]; return c / (b - a) }
      res.push({ fr, T, speed, stand: (share(0) + share(1)) / 2 }) } }
  return res
}
const deg = v => (v * 57.3).toFixed(0)
const ways = {}
for (const g of recipe.gaits) {
  let all = g.files.flatMap(f => strides(f, g.way))
  const med = k => { const v = all.map(x => x[k]).sort((a, b) => a - b); return v[Math.floor(v.length / 2)] }
  const [T, sp] = [med('T'), med('speed')]
  all = all.filter(x => Math.abs(x.T / T - 1) < .2 && Math.abs(x.speed / sp - 1) < .3)
  const avg = f => all.reduce((s, x) => s + f(x), 0) / all.length
  const frames = Array.from({ length: N }, (_, s) => { const m = f => { const v = all.map(x => f(x.fr[s])); return v[0].map((_, c) => v.reduce((a, y) => a + y[c], 0) / v.length) }
    const h = m(f => f.hands)
    return [r3(unit(m(f => f.up))), ...r3(m(f => [f.hips, f.sho])), r3(Array.from({ length: 8 }, (_, i) => unit(m(f => f.limbs[i]))).flat()), +m(f => [f.high])[0].toFixed(3), r3([0, 1, 2, 3].flatMap(i => unit(h.slice(i * 3, i * 3 + 3)))), r3(m(f => f.feet))] })
  const o = { name: g.name, speed: +avg(x => x.speed).toFixed(2), pace: +(1 / avg(x => x.T)).toFixed(3), stand: +avg(x => x.stand).toFixed(3), frames }
  ;(ways[g.way] ??= []).push(o)
  const few = f => frames.filter((_, i) => i % 4 === 0).map(f).join(' ')
  console.log(g.way, o.name, 'strides', all.length, 'speed', o.speed, 'pace', o.pace, 'stand', o.stand, '\n  ankleL', few(f => deg(f[6][0])), '| toesL', few(f => deg(f[6][1])), '| ankleR', few(f => deg(f[6][2])), '\n  thighL z/x', few(f => deg(Math.atan2(f[3][2], -f[3][1])) + '/' + deg(Math.atan2(f[3][0], -f[3][1]))), '\n  footL along x', few(f => (f[3][0] + f[3][6]).toFixed(2)), ' footR', few(f => (f[3][3] + f[3][9]).toFixed(2)), '\n  handL fingers', few(f => f[5].slice(0, 3).map(v => v.toFixed(1)).join(',')), ' palm', few(f => f[5].slice(3, 6).map(v => v.toFixed(1)).join(',')), '\n  handR palm', few(f => f[5].slice(9, 12).map(v => v.toFixed(1)).join(',')))
}
fs.writeFileSync(out, JSON.stringify({ credit: recipe.credit, ways }))
