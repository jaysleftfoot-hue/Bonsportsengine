// Turns the hand-keyed skating into clips of directions, in the same form as the engine's gaits (BseGait): 32 frames a clip, each with
// which way the trunk goes up, how far hips and shoulders are turned to his right (degrees), eight unit vectors (thigh L R, shin L R,
// upper arm L R, forearm L R; x to the left, y up, z ahead) and how high the hips are, in lengths of the leg. Besides, for skates:
//  hips: where the middle of the hips is over the spot he is at (x, z) and how far they are tipped; skates: toes out to the left and
//  toes down, for the left and the right one; down: which skates are on the ice, 1 left + 2 right.
// turns: how much further hips and shoulders wind up and come round in a shot, and how his weight moves, 33 places over the clip.
// node tools/clips/make_skating.mjs tools/clips/skating_keys.json assets/clips/skating.json
import fs from 'fs'
const [keysAt, out] = process.argv.slice(2)
const keys = JSON.parse(fs.readFileSync(keysAt)), N = 32, LEG = 0.92, PART = 0.46, RAD = Math.PI / 180
// Smooth from key to key and round the end to the start, never past a key: Fritsch and Carlson.
function at(list, t) {
  const n = list.length; t = ((t % 1) + 1) % 1
  const K = i => { const w = Math.floor(i / n), k = list[i - w * n]; return [k[0] + w, ...k.slice(1)] }
  let i = n - 1; while (i >= 0 && list[i][0] > t) i--
  const slope = (a, b, c) => { const d = (b[c] - a[c]) / (b[0] - a[0]); return d }
  const tangent = (j, c) => { const a = slope(K(j - 1), K(j), c), b = slope(K(j), K(j + 1), c); if (a * b <= 0) return 0
    const h0 = K(j)[0] - K(j - 1)[0], h1 = K(j + 1)[0] - K(j)[0], w1 = 2 * h1 + h0, w2 = h1 + 2 * h0; return (w1 + w2) / (w1 / a + w2 / b) }
  const a = K(i), b = K(i + 1), h = b[0] - a[0], s = (t - a[0]) / h
  return a.slice(1).map((_, q) => { const c = q + 1; return a[c] * (1 + 2 * s) * (1 - s) ** 2 + h * tangent(i, c) * s * (1 - s) ** 2 + b[c] * s * s * (3 - 2 * s) + h * tangent(i + 1, c) * s * s * (s - 1) })
}
const sub = (a, b) => a.map((v, k) => v - b[k]), add = (a, b, m = 1) => a.map((v, k) => v + b[k] * m), dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2]
const len = a => Math.hypot(...a), unit = a => { const l = len(a) || 1; return a.map(v => v / l) }
const r3 = a => a.map(v => +v.toFixed(3)), flip = f => [-f[0], f[1], f[2]]
const worst = {}
function frame(c, t, name) {
  // Half a stride later everything is the other way round.
  const late = c.half && t >= 0.5
  const hips = at(c.half ? [...c.hips, ...c.hips.map(k => [k[0] + 0.5, -k[1], k[2], k[3], -k[4], -k[5]])] : c.hips, t)
  const trunk = at(c.half ? [...c.trunk, ...c.trunk.map(k => [k[0] + 0.5, k[1], -k[2], -k[3]])] : c.trunk, t)
  const feet = [at(c.left, t), c.right ? at(c.right, t) : at(c.left, t + 0.5)]
  if (!c.right) { feet[1][0] *= -1; feet[1][3] *= -1 }
  const [yaw, roll] = [hips[3] * RAD, hips[4] * RAD], middle = hips.slice(0, 3)
  // Yaw above 0 turns his right hip ahead, as hips and shoulders in the shared clips.
  const aside = [Math.cos(yaw) * Math.cos(roll), Math.sin(roll), -Math.sin(yaw) * Math.cos(roll)]
  const limbs = [[], []], skates = []; let down = 0
  for (let k = 0; k < 2; k++) {
    const side = k ? -1 : 1, hip = add(add(middle, aside, 0.105 * side), [0, -0.02, 0]); const goal = feet[k].slice(0, 3)
    let line = sub(goal, hip); const far = Math.min(len(line), 0.97 * LEG); worst[name] = Math.max(worst[name] || 0, len(line) / LEG)
    line = unit(line); const ankle = add(hip, line, far)
    // The knee goes ahead between where his hips and his toes point.
    const turn = (feet[k][3] * RAD + yaw) * 0.5; let pole = [Math.sin(turn), 0, Math.cos(turn)]; pole = unit(sub(pole, line.map(v => v * dot(pole, line))))
    const half = far / 2, knee = add(add(hip, line, half), pole, Math.sqrt(Math.max(PART * PART - half * half, 0)))
    limbs[k] = [unit(sub(knee, hip)), unit(sub(ankle, knee))]; skates.push(feet[k][3], feet[k][4]); if (feet[k][1] < 0.158) down |= 1 << k
  }
  const lean = trunk[0] * RAD, over = trunk[1] * RAD, up = unit([Math.tan(over) * Math.cos(lean), Math.cos(lean), Math.sin(lean)])
  // Loose arms that swing against the legs, for whoever has no stick to hold: the arm goes ahead with the other leg.
  const arms = [0, 1].map(k => { const swing = (limbs[1 - k][0][2] - limbs[k][0][2]) * 0.7, s = k ? -1 : 1; const upper = unit([0.3 * s, -0.9, swing + 0.1]); return [upper, unit([0.12 * s, -0.75, swing + 0.55])] })
  const all = [limbs[0][0], limbs[1][0], limbs[0][1], limbs[1][1], arms[0][0], arms[1][0], arms[0][1], arms[1][1]]
  return { f: [r3(up), +(-hips[3]).toFixed(1), +(-trunk[2]).toFixed(1), r3(all.flat()), +((middle[1] - 0.14) / LEG).toFixed(4)], hips: r3([middle[0] / LEG, middle[2] / LEG, hips[4]]), skates: r3(skates), down }
}
const gaits = []
for (const [name, c] of Object.entries(keys.clips)) {
  const fs_ = [...Array(N)].map((_, k) => frame(c, k / N, name))
  gaits.push({ name, length: c.length, arms: c.arms, speed: 0, stand: +(fs_.filter(f => f.down & 1).length / N).toFixed(3), frames: fs_.map(f => f.f), hips: fs_.map(f => f.hips), skates: fs_.map(f => f.skates), down: fs_.map(f => f.down) })
}
const swap = a => [1, 0, 3, 2, 5, 4, 7, 6].map(i => a.slice(i * 3, i * 3 + 3)).map(v => [-v[0], v[1], v[2]]).flat().map(v => v || 0)
for (const [name, [from, later]] of Object.entries(keys.mirrors)) {
  const g = gaits.find(g => g.name === from), pick = l => [...Array(N)].map((_, k) => l[(k + Math.round(later * N)) % N])
  gaits.push({ ...g, name, frames: pick(g.frames).map(f => [flip(f[0]), -f[1], -f[2], swap(f[3]), f[4]]), hips: pick(g.hips).map(h => [-h[0], h[1], -h[2]]), skates: pick(g.skates).map(s => [-s[2], s[3], -s[0], s[1]]), down: pick(g.down).map(d => (d & 1) << 1 | d >> 1) })
}
const turns = Object.fromEntries(Object.entries(keys.turns).map(([name, list]) => [name, [...Array(N + 1)].map((_, k) => r3(at(list, k / N)))]))
fs.writeFileSync(out, '{"credit":' + JSON.stringify(keys.credit) + ',"gaits":[\n' + gaits.map(g => JSON.stringify(g)).join(',\n') + '\n],"turns":' + JSON.stringify(turns) + '}\n')
console.log('longest leg asked for, in legs:', Object.entries(worst).map(([k, v]) => `${k} ${v.toFixed(3)}`).join(', '))
// How fast knees fold and open at the quickest pace a clip is played at. A leg that comes back folds at about 600 to 900.
const QUICKEST = 1.9
for (const g of gaits) {
  const folds = [0, 1].map(k => g.frames.map(f => Math.acos(Math.min(1, [0, 1, 2].reduce((a, i) => a + f[3][k * 3 + i] * f[3][6 + k * 3 + i], 0))) / RAD))
  const pace = folds.flatMap(l => l.map((v, i) => (l[(i + 1) % N] - v) * N * QUICKEST / g.length))
  console.log(g.name.padEnd(12), 'folds', Math.max(...pace).toFixed(0), 'opens', (-Math.min(...pace)).toFixed(0), 'degrees a second; left knee', folds[0].filter((_, i) => i % 2 === 0).map(v => v.toFixed(0)).join(' '))
}
