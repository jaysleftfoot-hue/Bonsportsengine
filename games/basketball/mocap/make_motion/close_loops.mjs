// close_loops.mjs <motion.json>: a stride that is cut out of a recording never ends quite where it began, and played in a loop that is a
// jerk once a stride. This spreads the difference over the whole stride, and rounds off what is left at the join.
// Written back in place; a loop that is already closed stays as it is.
import fs from 'fs'
const file = process.argv[2], text = fs.readFileSync(file, 'utf8'), data = JSON.parse(text)
const round = v => +v.toFixed(3)
let out = text
function close(a, n) {
  const wide = a.length / n, to = a.slice()
  let worst = [0, 0]
  for (let j = 0; j < wide; j++) {
    let g = Array.from({ length: n }, (_, i) => a[i * wide + j])
    const bend = i => Math.abs(g[(i + 1) % n] - 2 * g[(i + n) % n] + g[(i + n - 1) % n])
    const inside = () => Math.max(...Array.from({ length: n - 4 }, (_, i) => bend(i + 2)))
    const at = () => Math.max(bend(0), bend(n - 1)), before = at()
    if (before <= inside() * 1.1 || before < 0.004) continue
    const off = ((2 * g[n - 1] - g[n - 2] - g[0]) + (g[n - 1] - 2 * g[0] + g[1])) / 2
    g = g.map((v, i) => v - off * (i / (n - 1) - 0.5))
    for (let k = 0; k < 6 && at() > inside(); k++) {
      const was = g.slice()
      for (const i of [n - 2, n - 1, 0, 1]) g[i] = was[i] * 0.5 + (was[(i + 1) % n] + was[(i + n - 1) % n]) * 0.25
    }
    worst = [Math.max(worst[0], before), Math.max(worst[1], at())]
    g.forEach((v, i) => to[i * wide + j] = round(v))
  }
  return [to, worst]
}
for (const way in data.gaits) for (const key of ['trunk', 'feet']) {
  const old = data.gaits[way][key], [now, worst] = close(old, data.samples)
  out = out.replace(`"${key}":${JSON.stringify(old)}`, () => `"${key}":${JSON.stringify(now)}`)
  console.log(way, key, 'kink', worst.map(v => v.toFixed(3)).join(' -> '), 'most changed', Math.max(...old.map((v, i) => Math.abs(v - now[i]))).toFixed(3))
}
JSON.parse(out)
fs.writeFileSync(file, out)
