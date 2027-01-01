// Cuts the sounds of a watched game out of the recordings named in sounds/CREDITS.txt, and makes the few that were not
// recorded: a ball on the ground, a bat through the air and the organ.
//   node tools/cut_sounds.js <folder with the recordings as <freesound number>.ogg> <folder with the crowd of hockey> <where to>
const {execFileSync} = require("child_process");
const fs = require("fs"), path = require("path"), os = require("os");
const [, , from, arena, to] = process.argv;
const RATE = 44100;
const files = {};
let luck = 7;
const chance = () => (luck = (luck * 16807) % 2147483647) / 2147483647;

function read(file, filter = "anull", rate = RATE) {
  const raw = execFileSync("ffmpeg", ["-v", "error", "-i", file, "-af", filter, "-ac", "1", "-ar", "" + rate, "-f", "f32le", "-"], {maxBuffer: 1 << 30});
  return new Float32Array(raw.buffer.slice(raw.byteOffset, raw.byteOffset + (raw.length & ~3)));
}
const own = (number, filter) => read(path.join(from, number + ".ogg"), filter);

/// One blow: it starts two milliseconds before the first loud sample after `after` seconds.
function blow(all, after, long, fade = 0.3) {
  const a = Math.round(after * RATE), b = Math.min(all.length, a + Math.round(0.6 * RATE));
  let top = 0;
  for (let i = a; i < b; i++) top = Math.max(top, Math.abs(all[i]));
  let on = a;
  while (on < b && Math.abs(all[on]) < top * 0.12) on++;
  return piece(all, on / RATE - 0.002, long, 0.0015, long * fade);
}
function piece(all, at, long, into, out) {
  const made = new Float32Array(Math.round(long * RATE)), a = Math.round(at * RATE);
  for (let i = 0; i < made.length; i++) {
    const t = i / RATE, left = long - t;
    made[i] = (all[a + i] || 0) * Math.min(1, t / into) * Math.min(1, left / out) ** 1.5;
  }
  return made;
}
/// The same played slower or faster, through filters of ffmpeg.
function through(wave, filter) {
  const raw = path.join(os.tmpdir(), "cut_" + process.pid + ".f32");
  fs.writeFileSync(raw, Buffer.from(wave.buffer));
  const made = execFileSync("ffmpeg", ["-v", "error", "-f", "f32le", "-ar", "" + RATE, "-ac", "1", "-i", raw, "-af", filter, "-ac", "1", "-ar", "" + RATE, "-f", "f32le", "-"], {maxBuffer: 1 << 28});
  fs.unlinkSync(raw);
  return new Float32Array(made.buffer.slice(made.byteOffset, made.byteOffset + (made.length & ~3)));
}
function keep(name, wave, top = 0.7, rate = RATE, quality = 4) {
  let peak = 0;
  for (const v of wave) peak = Math.max(peak, Math.abs(v));
  const out = Float32Array.from(wave, v => v * top / peak);
  const raw = path.join(os.tmpdir(), "cut_" + process.pid + ".f32");
  fs.writeFileSync(raw, Buffer.from(out.buffer));
  execFileSync("ffmpeg", ["-v", "error", "-y", "-f", "f32le", "-ar", "" + RATE, "-ac", "1", "-i", raw, "-ar", "" + rate, "-c:a", "libvorbis", "-q:a", "" + quality, "-map_metadata", "-1", path.join(to, name + ".ogg")]);
  fs.unlinkSync(raw);
}
const slow = (how) => `asetrate=${Math.round(RATE * how)},aresample=${RATE}`;
// What comes back from the stands after a ball that was hit hard.
const PARK = "apad=pad_dur=0.5,aecho=1:0.9:95|170|260:0.10|0.06|0.03";

// ---- bats
const wood = own(93136, "highpass=f=70");
[4.7, 10.6, 15.55, 20.65].forEach((at, i) => {
  const hit = blow(wood, at, 0.30);
  keep("wood_barrel_" + (i + 1), through(hit, PARK));
  if (i < 3) keep("wood_weak_" + (i + 2), through(hit, slow(0.80) + ",lowpass=f=1500,highpass=f=120"));
});
keep("wood_weak_1", through(blow(own(628352, "highpass=f=90"), 1.3, 0.25), slow(0.85) + ",lowpass=f=2200"));
const tick = blow(own(816772, "highpass=f=300"), 1.2, 0.14);
keep("wood_tip_1", through(tick, slow(0.72) + ",lowpass=f=5000"));
keep("wood_tip_2", through(blow(wood, 10.6, 0.10), slow(1.25) + ",highpass=f=1300"));
keep("wood_tip_3", through(blow(wood, 20.65, 0.10), slow(1.35) + ",highpass=f=1100"));
const metal = own(731821, "highpass=f=110,highpass=f=110");
const alu = own(851452, "highpass=f=90");
keep("metal_barrel_1", through(blow(metal, 3.9, 0.55, 0.6), PARK));
keep("metal_barrel_2", through(blow(metal, 11.85, 0.55, 0.6), PARK));
keep("metal_barrel_3", through(blow(metal, 9.55, 0.50, 0.6), PARK));
keep("metal_barrel_4", through(blow(metal, 19.25, 0.50, 0.6), PARK));
keep("metal_barrel_5", through(blow(alu, 0.0, 0.50, 0.6), PARK), 0.55);
keep("metal_weak_1", blow(metal, 14.45, 0.32));
keep("metal_weak_2", blow(metal, 17.1, 0.32));
keep("metal_weak_3", through(blow(metal, 21.55, 0.18), "lowpass=f=3600"));
keep("metal_tip_1", through(blow(metal, 7.4, 0.16), slow(1.12) + ",highpass=f=1800"));
keep("metal_tip_2", through(blow(metal, 14.45, 0.16), slow(1.18) + ",highpass=f=1500"));
keep("metal_tip_3", through(blow(alu, 0.0, 0.14), slow(1.3) + ",highpass=f=2000"));

// ---- leather
const mitt = own(432502, "highpass=f=60");
[0.35, 1.3, 2.3, 3.4, 5.45, 6.5].forEach((at, i) => keep("mitt_" + (i + 1), blow(mitt, at, 0.30)));
const soft = own(445527, "highpass=f=80");
[2.9, 4.1, 5.25, 6.4].forEach((at, i) => keep("catch_" + (i + 1), blow(soft, at, 0.28), 0.6));

// ---- ground and wall
const pad = own(733141, "highpass=f=45");
let first = 0;
while (Math.abs(pad[first]) < 0.1) first++;
const thud = blow(pad, Math.max(0, first / RATE - 0.05), 0.6);
keep("wall_1", thud);
keep("wall_2", through(thud, slow(0.88)));
keep("wall_3", through(thud, slow(1.12)));
for (let k = 0; k < 4; k++) {
  const made = new Float32Array(RATE * 0.16), deep = 118 + 22 * k;
  let phase = 0, low = 0, high = 0;
  for (let i = 0; i < made.length; i++) {
    const t = i / RATE;
    phase += 2 * Math.PI * deep * (1 + 0.9 * Math.exp(-t * 90)) / RATE;
    const noise = chance() * 2 - 1;
    low += (noise - low) * 0.24;
    high += (low - high) * 0.03;
    made[i] = Math.min(1, t / 0.0008) * (Math.sin(phase) * Math.exp(-t * 48) * 0.8 + (low - high) * (1.1 * Math.exp(-t * 130) + 0.16 * Math.exp(-t * 32) * (chance() > 0.8 ? 1 : 0.3)));
  }
  keep("ground_" + (k + 1), made, 0.6);
}

// ---- feet
const steps = own(816792, "highpass=f=70");
[0.3, 1.2, 2.05, 2.42].forEach((at, i) => keep("step_" + (i + 1), blow(steps, at, 0.16), 0.5));
const hill = own(537275, "highpass=f=260,highpass=f=260,highpass=f=160");
keep("slide_1", piece(hill, 25.45, 1.1, 0.05, 0.6), 0.6);
keep("slide_2", piece(hill, 27.3, 1.15, 0.05, 0.6), 0.6);
keep("slide_3", piece(own(266596, "highpass=f=120"), 0.58, 0.62, 0.03, 0.2), 0.6);

// ---- a bat that hits nothing
for (let k = 0; k < 3; k++) {
  const made = new Float32Array(RATE * 0.26);
  let a = 0, b = 0;
  for (let i = 0; i < made.length; i++) {
    const t = i / made.length, swell = Math.exp(-(((t - 0.45) / 0.17) ** 2));
    const f = 2 * Math.sin(Math.PI * (260 + (420 + 60 * k) * swell) / RATE);
    a += f * b;
    b += f * ((chance() * 2 - 1) - a - 0.55 * b);
    made[i] = b * swell;
  }
  keep("swing_" + (k + 1), made, 0.35);
}

// ---- the umpire: none
// 625473 (CC0) has four calls and its page names them: "safe", "your out", "strike 3 you're out", "safe". Which is which is
// not settled, and one cut named strike three was heard as ball four. What Windows' recogniser made of them (not reliable):
//   1.80 to 3.45 s   "foul ball" / "time" / "you're out"
//   4.80 to 7.35 s   "you're out", the start like "strike three"
//   8.40 to 9.95 s   "ball", "ball four" (the user heard ball four)
//   11.30 to 12.10 s nothing
// Cut one only after somebody has listened to it, then name it in CALLS of watch/ball_sound.gd.

// ---- the crowd
function even(wave, want, over = 1.0) {
  // Brought to the same loudness all the way, so that a loop does not breathe.
  const made = new Float32Array(wave.length), n = Math.round(over * RATE);
  let sum = 0;
  const loud = [];
  for (let i = 0; i < wave.length + n; i++) {
    sum += (wave[i] || 0) ** 2 - (i >= 2 * n ? (wave[i - 2 * n] || 0) ** 2 : 0);
    if (i >= n) loud.push(Math.sqrt(Math.max(sum, 1e-9) / Math.min(i, 2 * n)));
  }
  for (let i = 0; i < wave.length; i++) made[i] = wave[i] * Math.min(want / loud[i], 12);
  return made;
}
function loop(parts, cross) {
  // Each part runs over into the next, and the last into the first.
  const c = Math.round(cross * RATE), long = parts.reduce((s, p) => s + p.length - c, 0), made = new Float32Array(long);
  let at = 0;
  for (const p of parts) {
    for (let i = 0; i < p.length; i++) {
      const gain = Math.sin(Math.PI / 2 * Math.min(1, i / c)) * Math.sin(Math.PI / 2 * Math.min(1, (p.length - 1 - i) / c));
      made[(at + i) % long] += p[i] * gain;
    }
    at += p.length - c;
  }
  return made;
}
const park = own(675325, "highpass=f=90");
const cut = (a, b) => park.slice(Math.round(a * RATE), Math.round(b * RATE));
keep("crowd", loop([even(cut(9.5, 24), 0.08), even(cut(56, 72.5), 0.08)], 2.0), 0.5, 32000, 3);
const roar = own(130568, "highpass=f=70");
keep("roar_1", piece(roar, 0.1, 9.2, 0.25, 3.5), 0.7, 32000, 3);
keep("roar_2", piece(roar, 12.2, 7.0, 0.5, 3.0), 0.7, 32000, 3);
const cross = own(675066, "highpass=f=90");
keep("unhappy_1", piece(cross, 0.0, 4.6, 0.15, 1.8), 0.6, 32000, 3);
keep("unhappy_2", piece(cross, 5.0, 5.0, 0.2, 2.0), 0.6, 32000, 3);
for (const name of ["cheer_1", "cheer_2", "cheer_3", "ooh_1", "ooh_2", "ooh_3", "groan_1", "groan_2", "boo_1", "boo_2", "boo_3", "applause_1", "applause_2", "applause_3"])
  keep(name, read(path.join(arena, name + ".wav")), 0.65, 32000, 3);

// ---- the organ. Three short tunes of our own: [half tones from A4, or more of them at once; beats]
const TUNES = [
  [152, [[[-9], .5], [[-5], .5], [[-7], .5], [[0], 1], [[-2], .5], [[-5], .5], [[-4], .5], [[-9, -5, 0], 1.5], [[-11, -7, -2], .5], [[-9, -5, 3], 2]]],
  [132, [[[3], .75], [[2], .25], [[0], .5], [[-5], 1], [[0], .5], [[-2], .75], [[-4], .25], [[-5], .5], [[-9], 1], [[-7, -4, 0], .5], [[-9, -5, -2], 1], [[-9, -5, -2, 3], 2]]],
  [168, [[[-9, -5], .5], [null, .5], [[-7, -4], .5], [[-5, -2], 1], [[-7, -4], .5], [null, .5], [[-2, 1], .5], [[0, 3], 1], [[-2, 2], .5], [[-5, 0], .5], [[-9, -5, 3], 2.5]]],
];
TUNES.forEach(([pace, notes], k) => {
  const beat = 60 / pace, long = notes.reduce((s, n) => s + n[1], 0) * beat + 0.5;
  const made = new Float32Array(Math.round(long * RATE));
  let at = 0;
  for (const [tones, beats] of notes) {
    const lasts = beats * beat;
    for (const tone of tones || []) {
      const pitch = 440 * 2 ** (tone / 12);
      for (let i = 0; i < (lasts + 0.05) * RATE; i++) {
        const t = i / RATE, held = Math.min(1, t / 0.008) * Math.min(1, Math.max(0, (lasts * 0.93 + 0.04 - t) / 0.04));
        if (!held) continue;
        const now = at + t, turn = 0.0042 * Math.sin(2 * Math.PI * 6.6 * now) / 6.6;
        let v = 0;
        for (const [times, loud] of [[0.5, .55], [1, 1], [1.5, .45], [2, .7], [3, .35], [4, .28], [6, .12], [8, .10]])
          v += loud * Math.sin(2 * Math.PI * pitch * times * (now + turn));
        made[Math.round(now * RATE)] += v * held * (1 + 0.12 * Math.sin(2 * Math.PI * 6.6 * now)) / Math.sqrt(tones.length);
      }
    }
    at += lasts;
  }
  keep("organ_" + (k + 1), through(made, "aecho=1:0.9:130|230|370:0.18|0.11|0.06,lowpass=f=5200"), 0.5, 32000, 3);
});
