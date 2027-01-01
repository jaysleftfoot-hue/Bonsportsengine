// node clip_verdict.mjs file...: adds up what clip_check.gd wrote in several runs and says PASS or FAIL.
// Each rule: kind, which rows, worst allowed, column of the share (0: over 5, 1: over 10, 2: over 20; for jumps 50, 100, 200), share allowed in percent, name.
import fs from 'fs'
const RULES = [
  ['IN', /^ball (tucked|two hands|throwing|held out).*\| (shirt|sleeve|upper arm|neck|face|helmet|trouser|belt|forearm)/, 8, 0, 2, 'held ball in his own body or clothes'],
  ['IN', /^ball (tucked|two hands|throwing|held out).*\| (palm|index|middle|ring|pinky|thumb)/, 8, 0, 3, 'held ball in the hand that holds it'],
  ['IN', /^ball being taken.*\| (?!in any|OTHER|percent)/, 12, 1, 2, 'ball in him while it is taken'],
  ['IN', /^ball.*percent/, 2, 0, 0, 'ball hidden under cloth, percent of its skin'],
  ['IN', /^ball (?!on the ground, snap).*in any OTHER MAN/, 15, 0, 5, 'ball in another man'],
  ['IN', /^ball on the ground, snap.*in any OTHER MAN/, 10, 0, 5, 'snap: ball in the centre\'s hand'],
  ['IN', /^ball.*\| ground/, 5, 0, 0, 'ball in the ground'],
  ['OFF', /^ball tucked \| ribs/, 15, 1, 5, 'tucked: air between ball and ribs or upper arm'],
  ['OFF', /^ball tucked \| forearm/, 20, 1, 10, 'tucked: air between ball and forearm'],
  ['OFF', /^ball tucked \| ball outside/, 30, 2, 0, 'tucked: the arm is between him and the ball'],
  ['IN', /^ball after.*in his (body|hands)/, 12, 1, 2, 'from his fall on: ball in him'],
  ['IN', /^ball after.*turf/, 5, 0, 0, 'from his fall on: ball in the turf'],
  ['IN', /^ball after.*another man/, 15, 1, 5, 'from his fall on: ball in another man'],
  ['OFF', /^ball after.*palm/, 30, 2, 5, 'from his fall on: air under the palm'],
  ['OFF', /^ball after.*ribs/, 30, 2, 5, 'from his fall on: air between ball and ribs or upper arm'],
  ['OFF', /^ball after.*ball outside/, 30, 2, 0, 'from his fall on: the arm is between him and the ball'],
  ['OFF', /^ball (tucked|two hands|throwing|held out) \| palm/, 15, 1, 5, 'air under the palm'],
  ['OFF', /^ball (tucked|two hands|throwing|held out) \| thumb(_|$)/, 15, 1, 5, 'thumb off the ball'],
  ['OFF', /^ball (tucked|two hands|throwing|held out) \| fingers that/, 20, 1, 5, 'more than one finger off the ball'],
  ['OFF', /^ball (tucked|two hands|throwing|held out) \| fist/, 10, 0, 2, 'a closed fist beside the ball'],
  ['OFF', /^ball (tucked|two hands|throwing|held out) \| thumb on/, 20, 1, 5, 'thumb on the side of the fingers'],
  ['OFF', /^ball two hands \| hands on its ends/, 1, 0, 0, 'two hands on the ends of the ball'],
  ['IN', /^clothes.*sock through the trousers/, 3, 0, 0, 'sock through the trousers'],
  ['IN', /^clothes.*sock through the shoe/, 8, 0, 2, 'sock through the shoe'],
  ['IN', /^clothes.*arm or neck/, 8, 0, 1, 'arm or neck through the shirt'],
  ['OFF', /^collar.*than it was sewn/, 12, 1, 2, 'collar standing open'],
  ['IN', /^himself.*\| (hand|forearm|upper arm) in (shirt|trouser|helmet|face)/, 20, 1, 2, 'his hand or arm in himself'],
  ['IN', /^himself.*trouser leg in shirt/, 40, 2, 5, 'his thigh in his shirt'],
  ['IN', /^himself.*(trouser leg in trouser leg|shoe in|sock in sock|sock in shoe|sock in trouser)/, 25, 1, 3, 'his legs in each other'],
  ['IN', /^himself.*towel/, 25, 2, 5, 'towel in him'],
  ['IN', /^two men.*on his feet.*(helmet|face) in (helmet|face)/, 10, 0, 1, 'heads in each other, on their feet'],
  ['IN', /^two men.*on his feet \| deepest/, 25, 1, 5, 'men in each other, on their feet'],
  ['IN', /^two men.*down.*deepest/, 40, 2, 5, 'men in each other, going down or lying'],
  ['IN', /^ground.*(before|on his feet).*\| shoe/, 25, 2, 1, 'shoes in the ground'],
  ['IN', /^ground.*down/, 30, 2, 3, 'somebody lying in the ground'],
  ['JUMP', /^ball/, 50, 0, 0, 'the held ball jumps'],
  ['JUMP', /^(hand|forearm|head)/, 150, 1, 0.1, 'hands, forearms or heads jump'],
  ['JUMP', /^(foot|shin)/, 250, 2, 0.05, 'feet or shins jump'],
]
const rows = new Map(); let plays = 0
for (const f of process.argv.slice(2)) for (const line of fs.readFileSync(f, 'utf8').split(/\r?\n/)) {
  if (/^CLIP (run|pass) \d+:/.test(line)) plays++
  if (/SCRIPT ERROR|no skins|WARNING/.test(line)) console.log('!! ' + line)
  const c = line.split('\t'); if (!/^(IN|OFF|JUMP)$/.test(c[0]) || c.length < 10) continue
  const id = c[0] + '\t' + c[1], n = c.slice(6, 10).map(Number), old = rows.get(id)
  if (!old) rows.set(id, { kind: c[0], key: c[1], worst: +c[2], at: `${c[3]} at ${c[4]}, ${c[5]}`, n })
  else { old.n = old.n.map((v, i) => v + n[i]); if (+c[2] > old.worst) { old.worst = +c[2]; old.at = `${c[3]} at ${c[4]}, ${c[5]}` } }
}
console.log(`${plays} plays`); let bad = plays ? 0 : 1
for (const [kind, which, most, col, share, name] of RULES) {
  const mine = [...rows.values()].filter(r => r.kind === kind && which.test(r.key))
  if (!mine.length) { console.log(`--    ${name}: never looked at`); continue }
  const w = mine.reduce((a, b) => b.worst > a.worst ? b : a)
  const looks = mine.map(r => r.n[0] < 20 ? 0 : 100 * r.n[col + 1] / r.n[0]), top = Math.max(...looks), where = mine[looks.indexOf(top)]
  const ok = w.worst <= most && top <= share; if (!ok) bad++
  console.log(`${ok ? 'PASS ' : 'FAIL '} ${name}: worst ${w.worst} of ${most} (${w.key.split('| ').pop()}; ${w.at}); over ${(kind === 'JUMP' ? [50, 100, 200] : [5, 10, 20])[col]} in ${top.toFixed(1)}% of ${share}% allowed (${where.key})`)
}
console.log(bad ? `FAIL: ${bad} rules broken` : 'ALL GOOD'); process.exit(bad ? 1 : 0)
