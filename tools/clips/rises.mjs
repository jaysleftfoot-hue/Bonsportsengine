// Ways of getting up from the ground, out of recordings, for the engine's bodies (BseRise).
// node tools/clips/rises.mjs recipe.json folder_with_bvh out.json
// Every frame: the hips as a frame of axes and the chest as another (each his left, up the trunk, ahead: nine numbers), the way from neck
// to head, eight limbs as unit vectors (thigh L R, shin L R, upper arm L R, forearm L R), how fast the hips go over the ground in leg
// lengths a second, how high they are in leg lengths, and which feet stand still on the ground: 1 left + 2 right. All of it turned so that he ends up facing ahead (z). Each way is also there
// mirrored.
// Falls are made the same way, with "face": "start" in the recipe: turned so that he faces ahead at the start, the ground is where his feet
// stand in the first half second, and join is the moment his trunk or shoulder meets the ground.
import fs from 'fs'
import { read, sub, len } from './bvh.mjs'
const [recipe, folder, out] = [JSON.parse(fs.readFileSync(process.argv[2])), process.argv[3], process.argv[4]]
const RATE = 30, unit = a => { const l = len(a); return a.map(v => v / l) }, mid = (a, b) => a.map((v, k) => (v + b[k]) / 2)
const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]], dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2]
const LIMBS = [[9, 11], [10, 12], [11, 13], [12, 14], [3, 5], [4, 6], [5, 7], [6, 8]], r3 = a => a.map(v => +v.toFixed(3))
const axes = (left, up) => { const l = unit(left), u = unit(up.map((v, k) => v - l[k] * dot(up, l))); return [l, u, cross(l, u)] }
const clips = []
for (const src of recipe.ways) {
  const { dt, frames } = read(`${folder}/${src.file}.bvh`)
  const soft = frames.map((f, k) => f.slice(0, 17).map((p, j) => [0, 1, 2].map(c => { let s = 0, w = 0; for (let d = -6; d <= 6; d++) { const g = frames[Math.min(frames.length - 1, Math.max(0, k + d))], q = Math.exp(-d * d / 14); s += g[j][c] * q; w += q } return s / w })))
  const at = t => soft[Math.min(soft.length - 1, Math.round(t / dt))]
  const last = at(src.face === 'start' ? src.from : src.to), ahead = axes(sub(last[9], last[10]), sub(mid(last[3], last[4]), mid(last[9], last[10])))[2], yaw = Math.atan2(ahead[0], ahead[2])
  const own = p => [p[0] * Math.cos(yaw) - p[2] * Math.sin(yaw), p[1], p[0] * Math.sin(yaw) + p[2] * Math.cos(yaw)]
  const leg = len(sub(last[9], last[11])) + len(sub(last[11], last[13])), floor = Math.min(...(src.face === 'start' ? soft.slice(Math.round(src.from / dt), Math.round((src.from + .5) / dt)) : soft.slice(-120)).flatMap(f => [f[13][1], f[14][1]]))
  const rows = []
  for (let t = src.from; t <= src.to + 1e-6; t += (src.pace || 1) / RATE) {
    const q = at(t).map(own), a = own(mid(at(t - .05)[9], at(t - .05)[10])), b = own(mid(at(t + .05)[9], at(t + .05)[10]))
    let down = 0; [13, 14].forEach((j, i) => { const c = at(t - .05)[j], d = at(t + .05)[j]; if (Math.hypot(...sub(d, c)) * 10 * (src.pace || 1) < .45 && Math.min(q[j][1], q[j + 2][1] + .06) < floor + .07) down |= 1 << i })
    const hip = mid(q[9], q[10]), sho = mid(q[3], q[4]), up = sub(sho, hip)
    rows.push({ hips: axes(sub(q[9], q[10]), up), chest: axes(sub(q[3], q[4]), up), head: unit(sub(q[2], q[1])), limbs: LIMBS.map(([x, y]) => unit(sub(q[y], q[x]))), goes: [(b[0] - a[0]) * 10 / leg * (src.pace || 1), (b[2] - a[2]) * 10 / leg * (src.pace || 1)], high: (hip[1] - floor) / leg, down })
  }
  const flip = v => [-v[0], v[1], v[2]], turned = m => [flip(m[0]).map(v => -v), flip(m[1]), flip(m[2])]
  const other = rows.map(r => ({ hips: turned(r.hips), chest: turned(r.chest), head: flip(r.head), limbs: [1, 0, 3, 2, 5, 4, 7, 6].map(i => flip(r.limbs[i])), goes: [-r.goes[0], r.goes[1]], high: r.high, down: [0, 2, 1, 3][r.down] }))
  for (const [name, list] of [[src.name, rows], [src.name + ', mirrored', other]])
    clips.push({ name, join: Math.round((src.join - src.from) / (src.pace || 1) * RATE), frames: list.map(r => [r3(r.hips.flat()), r3(r.chest.flat()), r3(r.head), r3(r.limbs.flat()), r3(r.goes), +r.high.toFixed(3), r.down]) })
  console.log(src.name, rows.length, 'frames', (rows.length / RATE).toFixed(1), 's; hips from', rows[0].high.toFixed(2), 'to', rows.at(-1).high.toFixed(2), 'down', rows.map(r => r.down).join(''), 'chest up', rows.map(r => r.chest[1][1].toFixed(1)).filter((_, k) => k % 8 === 0).join(' '))
}
fs.writeFileSync(out, JSON.stringify({ credit: recipe.credit, rate: RATE, clips }))
