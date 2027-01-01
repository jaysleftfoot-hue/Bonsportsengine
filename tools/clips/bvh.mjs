// Reads a BVH recording and gives the 15 points the engine's bodies are made of, in metres, y up.
// Points: BACK BREAST HEAD SHO_L SHO_R ELB_L ELB_R HAND_L HAND_R HIP_L HIP_R KNEE_L KNEE_R ANK_L ANK_R, then TOE_L TOE_R.
import fs from 'fs'
export const NAMES = ['back', 'breast', 'head', 'shoL', 'shoR', 'elbL', 'elbR', 'handL', 'handR', 'hipL', 'hipR', 'kneeL', 'kneeR', 'ankL', 'ankR', 'toeL', 'toeR']
// Plain names, and ours for them.
const PLAIN = { Neck: 'neck', Head_end: 'head_end', LeftArm: 'lhumerus', RightArm: 'rhumerus', LeftForeArm: 'lradius', RightForeArm: 'rradius', LeftHand: 'lhand', RightHand: 'rhand', LeftUpLeg: 'lfemur', RightUpLeg: 'rfemur', LeftLeg: 'ltibia', RightLeg: 'rtibia', LeftFoot: 'lfoot', RightFoot: 'rfoot', LeftToeBase: 'ltoes', RightToeBase: 'rtoes' }
const mul = (a, b) => { const o = new Array(9); for (let r = 0; r < 3; r++) for (let c = 0; c < 3; c++) o[r * 3 + c] = a[r * 3] * b[c] + a[r * 3 + 1] * b[3 + c] + a[r * 3 + 2] * b[6 + c]; return o }
const app = (m, v) => [0, 1, 2].map(r => m[r * 3] * v[0] + m[r * 3 + 1] * v[1] + m[r * 3 + 2] * v[2])
const rot = (ax, d) => { const c = Math.cos(d * Math.PI / 180), s = Math.sin(d * Math.PI / 180); return ax === 'X' ? [1, 0, 0, 0, c, -s, 0, s, c] : ax === 'Y' ? [c, 0, s, 0, 1, 0, -s, 0, c] : [c, -s, 0, s, c, 0, 0, 0, 1] }
export function read(file) {
  const w = fs.readFileSync(file, 'utf8').split(/\s+/); const joints = []; const stack = []; let i = 0, n = 0
  for (; w[i] !== 'MOTION'; i++) {
    if (w[i] === 'ROOT' || w[i] === 'JOINT') joints.push({ name: w[i + 1], up: stack.length ? stack[stack.length - 1] : -1, off: null, ch: [] }), i++
    else if (w[i] === 'End') joints.push({ name: joints[stack[stack.length - 1]].name + '_end', up: stack[stack.length - 1], off: null, ch: [] }), i++
    else if (w[i] === '{') stack.push(joints.length - 1)
    else if (w[i] === '}') stack.pop()
    else if (w[i] === 'OFFSET') joints[joints.length - 1].off = [+w[i + 1], +w[i + 2], +w[i + 3]], i += 3
    else if (w[i] === 'CHANNELS') { const k = +w[i + 1]; joints[joints.length - 1].ch = w.slice(i + 2, i + 2 + k); n += k; i += 1 + k }
  }
  const count = +w[i + 2]; const dt = +w[i + 5]; i += 6
  const by = Object.fromEntries(joints.map((j, k) => [j.name, k]))
  const frames = []
  // The recordings of Carnegie Mellon are in units of 1/0.45 inches, those of 100STYLE and of ACCAD (Ohio State) in centimetres. The few
  // samples of ACCAD (sprint, handspring) have other names, lhumerus and so on.
  const style = 'RightCollar' in by && 'Chest4' in by
  const U = style || !('LHipJoint' in by) ? 0.01 : 0.0254 / 0.45
  if ('lhumerus' in by) for (const [ours, theirs] of Object.entries(PLAIN)) by[ours] = by[theirs]
  for (let f = 0; f < count; f++) {
    const at = [], turn = []
    for (let j = 0; j < joints.length; j++) {
      const J = joints[j]; let m = [1, 0, 0, 0, 1, 0, 0, 0, 1]; let p = J.off.slice()
      for (const c of J.ch) { const v = +w[i++]; if (c.endsWith('position')) { if (J.up < 0) p['XYZ'.indexOf(c[0])] = v } else m = mul(m, rot(c[0], v)) }
      if (J.up < 0) at[j] = p, turn[j] = m
      else { const q = app(turn[J.up], p); at[j] = at[J.up].map((a, k) => a + q[k]); turn[j] = mul(turn[J.up], m) }
    }
    const g = n => at[by[n]].map(v => v * U)
    if (style) {
      const mid = (a, b, s) => a.map((v, k) => v + (b[k] - v) * s)
      const both = n => [g('Left' + n), g('Right' + n)], [sl, sr] = both('Shoulder'), [hl, hr] = both('Hip')
      const q = [mid(mid(hl, hr, .5), mid(sl, sr, .5), .35), g('Neck'), g('Head_end'), sl, sr, ...both('Elbow'), ...both('Wrist'), hl, hr, ...both('Knee'), ...both('Ankle'), ...both('Toe')]
      // Beyond the 17 points: the ends of fingers and toes, and which way each palm goes (arms out in the rest pose, palms down).
      q.more = { tips: both('Wrist_end'), toes: both('Toe_end'), palms: ['Left', 'Right'].map(s => app(turn[by[s + 'Wrist']], [0, -1, 0])) }
      frames.push(q)
      continue
    }
    const mid = (a, b, s) => a.map((v, k) => v + (b[k] - v) * s)
    const sl = g('LeftArm'), sr = g('RightArm'), hl = g('LeftUpLeg'), hr = g('RightUpLeg')
    frames.push([mid(mid(hl, hr, .5), mid(sl, sr, .5), .35), g('Neck'), g('Head_end'), sl, sr, g('LeftForeArm'), g('RightForeArm'), g('LeftHand'), g('RightHand'), hl, hr, g('LeftLeg'), g('RightLeg'), g('LeftFoot'), g('RightFoot'), g('LeftToeBase'), g('RightToeBase')])
  }
  return { dt, frames }
}
export const sub = (a, b) => a.map((v, k) => v - b[k]), len = a => Math.hypot(...a), dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2]
export const angle = (a, b) => Math.acos(Math.max(-1, Math.min(1, dot(a, b) / len(a) / len(b)))) * 180 / Math.PI
