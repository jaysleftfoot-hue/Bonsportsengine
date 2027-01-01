// Draws stick men, so that one can look at a recording or a clip: rows of poses over time. His left side is orange, his right side blue.
// node tools/clips/draw.mjs out.png 16 recording.bvh[@from-to] ...   (16 poses a row, seen from his right and a little from ahead, going to the right)
// node tools/clips/draw.mjs out.png 16 clip.json ...                 (the same out of a clip, built up again from its directions alone)
// Needs ffmpeg for the picture.
import fs from 'fs'
import path from 'path'
import { spawnSync } from 'child_process'
import { pathToFileURL } from 'url'
import { read, sub, len } from './bvh.mjs'
const BONES = [[0, 1], [1, 2], [3, 4], [0, 9], [0, 10], [9, 10], [1, 3], [1, 4], [3, 5], [5, 7], [9, 11], [11, 13], [13, 15], [4, 6], [6, 8], [10, 12], [12, 14], [14, 16]]
const add = (a, b, m = 1) => a.map((v, k) => v + b[k] * m), unit = a => { const l = len(a) || 1; return a.map(v => v / l) }, mid = (a, b) => a.map((v, k) => (v + b[k]) / 2)
// A man of 1.85 m out of one frame of a clip. Without a height in the clip his lower foot stands on the ground.
export function build(pose) {
  const S = { thigh: 0.45, shin: 0.45, upper: 0.30, fore: 0.27, trunk: 0.50, hip: 0.09, sho: 0.19 }, hip = pose.at
  const q = []; const l = pose.left, sl = pose.shoulders, up = pose.up
  q[9] = add(hip, l, S.hip); q[10] = add(hip, l, -S.hip); const c = add(hip, up, S.trunk); q[3] = add(c, sl, S.sho); q[4] = add(c, sl, -S.sho)
  q[0] = add(hip, up, S.trunk * .35); q[1] = add(c, up, .05); q[2] = add(q[1], pose.head || up, .25)
  const L = pose.limbs; q[11] = add(q[9], L[0], S.thigh); q[12] = add(q[10], L[1], S.thigh); q[13] = add(q[11], L[2], S.shin); q[14] = add(q[12], L[3], S.shin)
  q[5] = add(q[3], L[4], S.upper); q[6] = add(q[4], L[5], S.upper); q[7] = add(q[5], L[6], S.fore); q[8] = add(q[6], L[7], S.fore)
  for (const k of [0, 1]) { const shin = L[2 + k], ahead = [l[2], 0, -l[0]].map(v => -v); const f = unit(add(ahead, shin, -(ahead[0] * shin[0] + ahead[1] * shin[1] + ahead[2] * shin[2]) * .9)); q[15 + k] = add(q[13 + k], [f[0], Math.min(f[1], 0) - .25, f[2]], .15) }
  return q
}
const three = a => Array.from({ length: a.length / 3 }, (_, i) => a.slice(i * 3, i * 3 + 3))
export function poses(file) {
  const d = JSON.parse(fs.readFileSync(file)), LEG = 0.90, FOOT = 0.08
  const walk = (rate, list) => { let x = 0, z = 0; return list.map(p => { x += p.go[0] * LEG / rate; z += p.go[1] * LEG / rate; p.at = [x, p.high === undefined ? 0 : p.high * LEG + FOOT, z]; let q = build(p); if (p.high === undefined) { const low = Math.min(q[13][1], q[14][1]) - FOOT; q = q.map(v => [v[0], v[1] - low, v[2]]) } q.down = p.down; return q }) }
  if (d.clips) return d.clips.filter(c => !/mirrored$/.test(c.name)).map(c => ({ title: c.name, dt: 1 / d.rate, from: 0, list: walk(d.rate, c.frames.map(f => { const h = three(f[0]), b = three(f[1]); return { left: h[0], up: unit(add(h[1], b[1])), shoulders: b[0], head: f[2], limbs: three(f[3]), go: f[4], high: f[5], down: f[6] } })) }))
  const way = a => [Math.cos(a * Math.PI / 180), 0, Math.sin(a * Math.PI / 180)]
  return [{ title: d.name, dt: 1 / d.rate, from: d.from, list: walk(d.rate, d.frames.map(f => ({ up: f[0], left: way(f[1]), shoulders: way(f[2]), limbs: three(f[3]), go: f[4], down: f[5], high: f[6], head: f[7] }))) }]
}
export function picture(out, rows, N) {
  const PW = 112, PH = 190, W = PW * N, H = PH * rows.length, im = Buffer.alloc(W * H * 3, 24), texts = []
  const spot = (x, y, r, c, x0, y0) => { for (let b = Math.max(y0, Math.floor(y - r)); b <= Math.min(y0 + PH - 1, y + r); b++) for (let a = Math.max(0, Math.floor(x - r)); a <= Math.min(W - 1, x + r); a++) if ((a - x) ** 2 + (b - y) ** 2 <= r * r) { const k = (b * W + a) * 3; im[k] = c[0]; im[k + 1] = c[1]; im[k + 2] = c[2] } }
  rows.forEach((row, n) => { const y0 = n * PH, K = 78, first = row.list[0][0]
    // Ahead is where his hips look in the first pose; the eye stands at his right, a little ahead.
    const l = unit(sub(row.list[0][9], row.list[0][10])), a = [-l[2], 0, l[0]], c = Math.cos(.55), s = Math.sin(.55), e = [a[0] * c + l[0] * s, 0, a[2] * c + l[2] * s]
    for (let i = 0; i < N; i++) { const k = Math.round(i * (row.list.length - 1) / (N - 1)), q = row.list[k], x0 = i * PW
      const P = p => [x0 + PW / 2 + ((p[0] - q[0][0]) * e[0] + (p[2] - q[0][2]) * e[2]) * K, y0 + PH - 22 - p[1] * K]
      for (let x = x0 + 4; x < x0 + PW - 4; x++) spot(x, y0 + PH - 22, .6, [95, 95, 95], x0, y0)
      for (const [f, g] of BONES) { const A = P(q[f]), B = P(q[g]), col = [3, 5, 7, 9, 11, 13, 15].includes(g) && f !== 0 && f !== 1 ? [255, 165, 50] : [4, 6, 8, 12, 14, 16].includes(g) && f !== 3 && f !== 1 ? [90, 165, 255] : [225, 225, 220]; for (let j = 0; j <= 30; j++) spot(A[0] + (B[0] - A[0]) * j / 30, A[1] + (B[1] - A[1]) * j / 30, 1.8, col, x0, y0) }
      const h = P(q[2]); spot(h[0], h[1], 6, [225, 225, 220], x0, y0)
      if (q.down & 1) spot(x0 + PW / 2 - 6, y0 + PH - 15, 3, [255, 165, 50], x0, y0); if (q.down & 2) spot(x0 + PW / 2 + 6, y0 + PH - 15, 3, [90, 165, 255], x0, y0)
      const far = Math.hypot(q[0][0] - first[0], q[0][2] - first[2])
      texts.push([x0 + 6, y0 + PH - 11, `${(row.from + k * row.dt).toFixed(2)}s ${far.toFixed(1)}m`, 10]) }
    texts.push([6, y0 + 3, row.title, 13]) })
  const safe = t => t.replace(/[\\':%,;\[\]]/g, ' ')
  const script = `${out}.filter.tmp`; fs.writeFileSync(script, texts.map(([x, y, t, z]) => `drawtext=fontfile='C\\:/Windows/Fonts/arial.ttf':text='${safe(t)}':fontsize=${z}:fontcolor=white:x=${x}:y=${y}`).join(','))
  const r = spawnSync('ffmpeg', ['-y', '-loglevel', 'error', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', `${W}x${H}`, '-i', '-', '-/filter:v', script, '-frames:v', '1', out], { input: im, maxBuffer: 1e9 }); fs.unlinkSync(script)
  if (r.status) throw Error(String(r.stderr))
}
if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const [out, n, ...files] = process.argv.slice(2)
  const rows = files.flatMap(f => { if (f.endsWith('.json')) return poses(f); const [name, span] = f.split('@'), { dt, frames } = read(name), [from, to] = span ? span.split('-').map(Number) : [dt, 1e9]; const list = frames.slice(Math.max(1, Math.round(from / dt)), Math.round(to / dt)); return [{ title: path.basename(name) + (span ? ' ' + span : ''), dt, from, list }] })
  picture(out, rows, +n)
}
