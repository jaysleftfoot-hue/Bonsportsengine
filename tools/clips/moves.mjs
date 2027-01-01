// Cuts whole movements out of recordings, one file each, in the form of make.mjs (BseClip reads them) with two things more in every frame:
// how high the hips are over the ankle of a foot on the ground, in leg lengths, and the way from neck to head. So jumps, crouches and low
// starts keep their height. Checks each one and says what it found.
// node tools/clips/moves.mjs moves.recipe.json folder_with_recordings [folder for the clips, else beside the recipe]
// recipe: {credits: {key: text}, rate, moves: [{out, name, for, credit: key, file, from, to, zero, ahead, mirror}]}
//  from, to, zero: seconds in the recording; zero is what the clip is about. "slowest": where he is slowest; "turn": where his way bends most; "foot": where a foot goes
//  fastest; "off": where he has got to a fifth of his top speed.
//  ahead: "start" or "end", the way he goes over the first or last 0.25 s; "hips", where his hips look at zero; "foot", where that foot goes.
//  hips_back: he goes backwards at that moment, so ahead is the other way. mirror: left becomes right.
import fs from 'fs'
import path from 'path'
import { read, sub, len, dot, angle } from './bvh.mjs'
import { build } from './draw.mjs'
const [file, folder] = process.argv.slice(2), recipe = JSON.parse(fs.readFileSync(file)), to = process.argv[4] || path.dirname(file)
const LIMBS = [[9, 11], [10, 12], [11, 13], [12, 14], [3, 5], [4, 6], [5, 7], [6, 8]], SWAP = [0, 1, 2, 4, 3, 6, 5, 8, 7, 10, 9, 12, 11, 14, 13, 16, 15]
const unit = a => { const l = len(a) || 1; return a.map(v => v / l) }, mix = (a, b, s) => a.map((v, k) => v + (b[k] - v) * s), r3 = a => a.map(v => +v.toFixed(3))
const near = (a, b) => { while (a - b > 180) a -= 360; while (a - b < -180) a += 360; return a }
const hip = f => mix(f[9], f[10], .5), sho = f => mix(f[3], f[4], .5)
for (const m of recipe.moves) {
  const { dt, frames } = read(`${folder}/${m.file}.bvh`), R = m.rate || recipe.rate || 30, wide = Math.max(1, Math.round(.025 / dt))
  // Smoothed over a fortieth of a second: the cameras shake by some millimetres. The first frame of Carnegie Mellon's is a T.
  let soft = frames.map((f, k) => f.slice(0, 17).map((_, j) => [0, 1, 2].map(c => { let s = 0, w = 0; for (let d = -wide; d <= wide; d++) { const g = frames[Math.min(frames.length - 1, Math.max(1, k + d))], q = Math.exp(-d * d / (wide * wide * .5)); s += g[j][c] * q; w += q } return s / w })))
  if (m.mirror) soft = soft.map(f => SWAP.map(j => [-f[j][0], f[j][1], f[j][2]]))
  const at = t => { const k = Math.max(1, Math.min(soft.length - 1.001, t / dt)), i = Math.floor(k); return soft[i].map((p, j) => mix(p, soft[i + 1][j], k - i)) }
  const fast = (j, t, h = .04) => sub(typeof j === 'number' ? at(t + h)[j] : j(at(t + h)), typeof j === 'number' ? at(t - h)[j] : j(at(t - h))).map(v => v / 2 / h)
  const flat = v => Math.hypot(v[0], v[2]), times = []; for (let t = m.from; t <= m.to + 1e-6; t += 1 / R) times.push(t)
  const best = f => times.reduce((a, t) => f(t) > f(a) ? t : a, times[0])
  let zero = m.zero, foot = 16
  if (zero === 'slowest') zero = best(t => -flat(fast(hip, t, .1)))
  else if (zero === 'foot') { const top = [15, 16].map(j => best(t => len(fast(j, t)))); foot = len(fast(15, top[0])) > len(fast(16, top[1])) ? 15 : 16; zero = top[foot - 15] }
  else if (zero === 'turn') { const go = t => fast(hip, t, .12), d = .2; zero = best(t => { if (t < m.from + d || t > m.to - d) return -1; const a = go(t - d), b = go(t + d); return flat(a) < .4 || flat(b) < .4 ? -1 : Math.acos(Math.max(-1, Math.min(1, (a[0] * b[0] + a[2] * b[2]) / flat(a) / flat(b)))) }) }
  else if (zero === 'off') { const top = flat(fast(hip, best(t => flat(fast(hip, t, .1))), .1)); zero = times.find(t => flat(fast(hip, t, .1)) > top / 5) }
  const z0 = at(zero), v = m.ahead === 'hips' ? [-sub(z0[9], z0[10])[2], 0, sub(z0[9], z0[10])[0]] : m.ahead === 'foot' ? fast(foot, zero) : m.ahead === 'end' ? sub(hip(at(m.to)), hip(at(m.to - .25))) : sub(hip(at(m.from + .25)), hip(at(m.from)))
  const yaw = Math.atan2(v[0], v[2]) + (m.hips_back ? Math.PI : 0), own = p => [p[0] * Math.cos(yaw) - p[2] * Math.sin(yaw), p[1], p[0] * Math.sin(yaw) + p[2] * Math.cos(yaw)]
  const leg = len(sub(z0[9], z0[11])) + len(sub(z0[11], z0[13]))
  // The ground is where ankles and toes are when they stand still.
  const low = j => { const s = times.filter(t => len(fast(j, t)) < .5).map(t => at(t)[j][1]).sort((a, b) => a - b); return s.length ? s[Math.floor(s.length * .1)] : Math.min(...times.map(t => at(t)[j][1])) }
  const ank = Math.min(low(13), low(14)), toe = Math.min(low(15), low(16))
  // A foot that stands may still creep a little, more in a run than in a slow push.
  const creep = Math.max(.35, Math.min(.9, .2 * Math.max(...times.map(t => flat(fast(hip, t))))))
  let h0 = null, s0 = null; const turn = (q, l, r) => { const s = sub(q[l], q[r]); return Math.atan2(s[2], s[0]) * 180 / Math.PI }
  const rows = times.map(t => { const q = at(t).map(own); h0 = h0 === null ? turn(q, 9, 10) : near(turn(q, 9, 10), h0); s0 = s0 === null ? near(turn(q, 3, 4), h0) : near(turn(q, 3, 4), s0)
    let down = 0; for (const i of [0, 1]) if ((flat(fast(15 + i, t)) < creep && q[15 + i][1] < toe + .05) || (flat(fast(13 + i, t)) < creep * .8 && q[13 + i][1] < ank + .05)) down |= 1 << i
    const s = own(fast(hip, t)).map(c => c / leg)
    return { up: unit(sub(sho(q), hip(q))), hips: h0, shoulders: s0, limbs: LIMBS.map(([a, b]) => unit(sub(q[b], q[a]))), speed: [s[0], s[2]], down, high: (hip(q)[1] - ank) / leg, head: unit(sub(q[2], q[1])) } })
  // One frame of a foot up or down alone is noise.
  for (const i of [1, 2]) for (let k = 1; k + 1 < rows.length; k++) if ((rows[k - 1].down & i) === (rows[k + 1].down & i) && (rows[k].down & i) !== (rows[k - 1].down & i)) rows[k].down ^= i
  const out = { name: m.name, for: m.for, credit: recipe.credits[m.credit], from: +(m.from - zero).toFixed(3), rate: R, recording: `${m.file}, ${m.from} to ${m.to} s${m.mirror ? ', mirrored' : ''}`, frames: rows.map(f => [r3(f.up), +f.hips.toFixed(1), +f.shoulders.toFixed(1), r3(f.limbs.flat()), r3(f.speed), f.down, +f.high.toFixed(3), r3(f.head)]) }
  fs.writeFileSync(path.join(to, m.out + '.json'), JSON.stringify(out))
  // What is wrong with it? How far a standing foot slides, heel or toes, whichever less, is out of the recording; the rest on a man of
  // 1.85 m put together again from the clip alone.
  const way = a => [Math.cos(a * Math.PI / 180), 0, Math.sin(a * Math.PI / 180)]; let x = 0, z = 0
  const man = rows.map(f => { x += f.speed[0] * .9 / R; z += f.speed[1] * .9 / R; return build({ up: f.up, left: way(f.hips), shoulders: way(f.shoulders), limbs: f.limbs, head: f.head, at: [x, f.high * .9 + .08, z] }) })
  const q0 = at(m.from), sides = [[9, 11], [11, 13], [3, 5], [5, 7]].map(([a, b]) => Math.abs(len(sub(q0[a], q0[b])) / len(sub(q0[a + 1], q0[b + 1])) - 1))
  const grow = Math.max(...[[9, 11], [11, 13], [3, 5], [5, 7], [9, 10]].map(([a, b]) => { const l = times.map(t => len(sub(at(t)[a], at(t)[b]))); return Math.max(...l) / Math.min(...l) - 1 }))
  let slide = 0, lowest = 9, wrong = 0, bent = 0, whip = 0, jolt = 0
  for (const i of [0, 1]) { let s = null; rows.forEach((f, k) => { const a = man[k][13 + i]; lowest = Math.min(lowest, a[1] - .08); const spot = [13, 15].map(j => at(times[k])[j + i]); if (f.down & 1 << i) { s ??= spot; slide = Math.max(slide, Math.min(...spot.map((p, n) => flat(sub(p, s[n]))))) } else s = null
    const th = f.limbs[i], sh = f.limbs[2 + i]; if (angle(th, sh) > 30) { bent++; const l = way(f.hips), fwd = [-l[2], 0, l[0]]; if (dot(sub(th, sh), fwd) < 0 && Math.abs(f.up[1]) > .6) wrong++ } }) }
  for (let k = 1; k < rows.length; k++) for (let i = 0; i < 8; i++) { const a = angle(rows[k].limbs[i], rows[k - 1].limbs[i]) * R; whip = Math.max(whip, a); if (k > 1) jolt = Math.max(jolt, angle(rows[k].limbs[i].map((c, n) => c + rows[k - 2].limbs[i][n]), rows[k - 1].limbs[i])) }
  const top = Math.max(...rows.map(f => Math.hypot(...f.speed))) * leg
  console.log(m.out.padEnd(20), `${(times.length / R).toFixed(2)} s from ${out.from}`, `top ${top.toFixed(1)} m/s`, `hips ${Math.min(...rows.map(f => f.high)).toFixed(2)}-${Math.max(...rows.map(f => f.high)).toFixed(2)}`, `turns ${(rows.at(-1).hips - rows[0].hips).toFixed(0)}`, '|', `bones ${(grow * 100).toFixed(1)}%, left/right ${(Math.max(...sides) * 100).toFixed(0)}%`, `standing foot slides ${(slide * 100).toFixed(0)} cm`, `lowest ankle ${(lowest * 100).toFixed(0)} cm`, `knees backwards ${wrong}/${bent}`, `fastest limb ${whip.toFixed(0)} deg/s, sharpest jump ${jolt.toFixed(0)} deg`, `down ${rows.map(f => f.down).join('')}`)
}
