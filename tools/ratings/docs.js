// node tools/ratings/docs.js: writes the three rating documents from the kept baseline, the measured reach and the notes below.
// It only reads the baseline. Nothing here can change a rating.
const fs = require("fs"), path = require("path"), crypto = require("crypto");
const W = path.resolve(__dirname, "../..");
const sha = f => crypto.createHash("sha256").update(fs.readFileSync(f)).digest("hex");
const base = {}, reach = {};
for (const g of ["hockey", "basketball"]) {
  base[g] = JSON.parse(fs.readFileSync(`${W}/ratings/baseline/${g}.json`));
  reach[g] = {};
  for (const f of fs.readdirSync(`${W}/ratings`).filter(f => f.startsWith(`reach_${g}_`)).sort()) {
    const found = JSON.parse(fs.readFileSync(`${W}/ratings/${f}`));
    for (const key in found) if (!reach[g][key] || !reach[g][key].reaches) reach[g][key] = { ...found[key], whole: f.includes("_d") };
  }
}
// field: [what it means, how the watched game uses it now, what it could drive in the engine]
const H = {
  pass_vision: ["Sees the open man", "Half of the sense 'decisions' (core/sense.gd FROM_IQ), which steers the carrier's choices, and a fifth of the offensive IQ average, a forward's sense of place", "How many passing lanes he weighs, and how soon after a lane opens"],
  shot_vision: ["Sees where the goalie leaves room", "Only as a fifth of the offensive IQ average, a forward's sense of place. What it says it does, it does in unwatched games (sim/skill_effects.gd SHOT)", "Which part of the net the shot is aimed at, from where the goalie really is"],
  shot_decisions: ["Knows when to shoot and when to wait", "Half of the sense 'decisions', and a fifth of the offensive IQ average", "The worth he gives a shot through traffic"],
  offensive_positioning: ["Finds the open ice", "A fifth of the offensive IQ average, a forward's sense of place (Sense.places)", "How early he moves to the open ice, and how well he times it"],
  offensive_stick: ["Has his stick where the puck will be", "A fifth of the offensive IQ average, a forward's sense of place", "Blade ready for a one-timer or a rebound; reach of a tip"],
  takeaways: ["Reads the play and steps in", "Half of the sense 'anticipation'", "Reaction time to a pass or a loose puck"],
  defensive_stick: ["Keeps his stick in the lane", "One fifth of the defensive IQ average (how well he keeps clear of his goalie)", "Where the blade is held against the nearest passing lane"],
  defensive_pass_vision: ["Sees the pass before it is made", "Half of the sense 'anticipation'", "How far ahead he reads the passer"],
  defensive_positioning: ["Between his man and the net", "A fifth of the defensive IQ average, a defenseman's sense of place and how well anybody keeps clear of his goalie", "Error in the spot he picks on the line from man to net"],
  gap_control: ["Stays close to the carrier", "One fifth of the defensive IQ average", "The gap he keeps, and when he steps up"],
  wrist_power: ["How hard his wrist shot is", "Speed of a wrist shot: 25.5 m/s at 70, 0.22 m/s for a point", "Already physical"],
  wrist_accuracy: ["Picks his spots with a wrist shot", "One fifth of the shooting average (aim error)", "Aim error of wrist shots alone"],
  slap_power: ["How hard his slap shot is", "Speed of a slap shot: 35 m/s at 70, 0.3 m/s for a point", "Already physical"],
  slap_accuracy: ["How often his slap shot goes where he wants it", "One fifth of the shooting average (aim error)", "Aim error of slap shots alone"],
  quick_release: ["Gets the shot away early", "One fifth of the shooting average", "Time from the puck on the blade to the release"],
  pass_accuracy: ["Puts his passes on the stick", "Half of the passing average (angle error)", "Angle error alone"],
  pass_power: ["Passes hard enough to get through", "Half of the passing average", "Most speed he can give a pass"],
  deking: ["Beats a defender one against one", "A third of the puck handling average", "How fast the blade can move the puck across"],
  puck_control: ["Catches hard passes and seldom fumbles", "A third of the puck handling average", "How much speed the blade can take out of a puck"],
  puck_protection: ["Body between puck and defender", "A third of the puck handling average", "Which side he turns to a checker"],
  skating: ["How fast he gets", "Top speed, by the shared curve top_speed.tres", "Already physical"],
  acceleration: ["How quickly he gets up to speed", "Push from standing (sim/skating.gd limits_at); half of how fast he turns", "Already physical"],
  edge_work: ["Turns, cuts and stops", "Unwatched games only", "Turning grip and braking. Today skating and acceleration stand in for it: the clearest gap in the 3D game"],
  strength: ["Wins battles, holds his place", "A third of the checking average; power with one hand on the stick", "Force against another body, and holding his place in front of the net"],
  toughness: ["Plays through hits and small injuries", "Only when somebody is hurt (sim/skill_effects.gd:167). It counts in unwatched games", "How long a hit slows him"],
  balance: ["Stays on his feet when he is hit", "Unwatched games only", "Velocity change he can take before he falls"],
  durability: ["How seldom he gets hurt", "Injuries, after a game", "Leave with injuries. It is not in the overall, on purpose"],
  checking_accuracy: ["Hits cleanly", "A third of the checking average", "How well he lines a hit up, and fouls"],
  checking_power: ["Hits that win the puck back", "A third of the checking average", "Leg drive into a hit, on top of weight and speed"],
  stick_checking: ["Takes the puck off a carrier with his stick", "Half of the defense average, and the stick skill (core/stick_skill.gd)", "Speed and precision of the blade at the puck"],
  shot_blocking: ["Gets in the lane when the shot comes", "Half of the defense average (ShotStyle.blocks)", "Already used for who steps into a lane"],
  faceoffs: ["How often he wins the draw", "The draw (sim/live_game.gd _drop)", "Timing and speed of the blade at the drop"],
  reflexes: ["How fast he reacts to a shot", "Reach for a save after the shot is off", "Already physical in part: reaction time and limb speed"],
  positioning: ["Where he stands", "How well he covers the angle", "Already used"],
  rebounds: ["What he does with what he stops", "How often he holds the puck", "How much speed his pads take out of it"],
  goalie_iq: ["Reads the play", "Through the goalie's senses", "When he comes out, and which threat he covers"],
  butterfly: ["Low saves", "Nothing: the code for it is behind a switch that is off (`craft`, sim/live_game.gd:3124). It counts in unwatched games (sim/goaltending.gd)", "Time to get down, and cover along the ice"],
  stand_up: ["High saves", "Nothing: the code for it is behind a switch that is off (`craft`, sim/live_game.gd:3124). It counts in unwatched games (sim/goaltending.gd)", "Cover up high while he is on his feet"],
};
const B = {
  offensive_iq: ["Reads the floor with the ball", "Quality of the choices in live_mind.gd _decide and of dribble moves", "Already used"],
  defensive_iq: ["Reads the floor without it", "Reaction, by the shared curve reads.tres; help and guard spots", "Already used"],
  close_shot: ["Shots from close up", "Aim error at the rim (shot_touch.gd finish)", "Already physical"],
  driving_layup: ["Layups on the move", "Aim error of a moving finish", "Already physical"],
  driving_dunk: ["Dunks on the move", "Whether he goes up for a dunk, with leap and reach", "Already used"],
  standing_dunk: ["Dunks from standing", "Whether he goes up for a dunk from standing (live/live_mind.gd:602)", "Whether a big man goes straight up. Leap and reach stand in for it today"],
  post_control: ["Backing his man down", "Post play, hooks and close finishes", "Hold of a spot against a push, together with strength"],
  mid_range: ["Jump shots inside the line", "Aim error inside the line", "Already physical"],
  three_point: ["Jump shots from outside", "Aim error outside the line; where he stands; whether he shoots", "Already physical"],
  free_throw: ["Free throws", "Aim error at the line", "Already physical"],
  pass_accuracy: ["Puts his passes where he wants", "Aim error of a pass", "Already physical"],
  ball_handle: ["Dribbles without losing it", "How far off the ball comes back, moves, loose balls", "Already physical"],
  speed_with_ball: ["How fast he is with the ball", "Share of his top speed that is left while he dribbles", "Already physical"],
  interior_defense: ["Defense close to the hoop", "Contests and guard spots inside", "Already used"],
  perimeter_defense: ["Defense outside", "Staying in front, contests outside", "Already used"],
  steal: ["Takes the ball away", "Speed of his hands, and when he pokes", "Already physical"],
  block: ["Blocks shots", "Timing of the jump at a shot", "Already used"],
  offensive_rebound: ["Rebounds at their end", "Who goes, and how well he reads the bounce", "Already used"],
  defensive_rebound: ["Rebounds at his own end", "Who goes, and how well he reads the bounce", "Already used"],
  speed: ["How fast he runs", "Top speed, by the shared curve top_speed.tres", "Already physical"],
  agility: ["How quickly he starts, stops and turns", "Push and turn, by the shared curves; hand speed", "Already physical"],
  strength: ["How strong he is", "Push in a bump, by the shared curve strength.tres", "Already physical"],
  vertical: ["How high he jumps", "Height of a jump, by the shared curve leap.tres", "Already physical"],
  stamina: ["How slowly he tires", "How fast energy goes; tired legs are slower and miss more", "Already used"],
  durability: ["How seldom he gets hurt", "Injuries, after a game", "Leave with injuries"],
};
const OTHER = {
  age: ["Years", "", "Kept with development"], form: ["How his last games went", "Added to his night in the watched game", "Already used"],
  potential: ["How good he may become", "", "Must never be used or shown by the engine"], stamina: ["How slowly he tires", "Energy during a shift", "Already used"],
  "looks.weight": ["Weight in kilograms", "Mass in a collision, with 10 kg of gear", "Already physical"], "looks.height": ["Height in centimetres", "Only the drawn body", "Reach with the stick, and how high he can block"],
  height: ["Inches", "Reach, shot height, stride", "Already physical"], wingspan: ["Inches from hand to hand", "Reach of his arms", "Already physical"], weight: ["Pounds", "Mass in a collision, width of his body", "Already physical"], hand: ["The hand he shoots with", "Which hand dribbles, shoots and finishes", "Already used"],
  position: ["Position", "Role on the floor or the ice", "Already used"], others: ["Other positions he can play", "What being out of place costs", "Already used"], freak: ["A rare body", "In how his body was made", "Already in height, reach and vertical"],
};
for (const [k, what] of Object.entries({ decisions: "Choices with the puck", anticipation: "Reading the play", reads: "Reading a shot", judgment: "When to leave his net", posts: "Holding his post", composure: "Calm under pressure", nerve: "Calm in a tight game" }))
  OTHER["sense." + k] = [what, { composure: "Used as stored", nerve: "Nothing. It counts in unwatched games (sim/hockey_sense.gd)", posts: "Nothing. It counts in unwatched games (sim/hockey_sense.gd)", judgment: "Nothing. It counts in unwatched games (sim/hockey_sense.gd)", decisions: "For a skater it is worked out from his IQ ratings, so this stored number has no say (core/sense.gd, HABITS)", anticipation: "For a skater it is worked out from his IQ ratings, so this stored number has no say (core/sense.gd, HABITS)" }[k] || "Half of it counts next to his goalie IQ, and it only moves a chance", "Decisions, never strength"];
const GROUP = { tendencies: "A habit: what he likes to do, from 0 to 99", sense: "A sense from before ratings had parts, kept for old saves", personality: "Personality: contracts, mentoring, morale", skills: "Stick skill" };
const why = (g, key) => {
  const [a, b] = key.split(".");
  if (a === "ratings") return (g === "hockey" ? H : B)[b];
  return OTHER[key] || OTHER[key.replace("looks_", "looks.")] || (GROUP[a] ? [`${GROUP[a]} (${b})`, "", a === "personality" ? "None. It isn't physical" : "Keep as a choice, never as strength"] : null);
};
const reached = (g, key) => reach[g][key] || reach[g][key.replace("looks_", "looks.")];
const said = r => r === undefined ? "not measured" : r.reaches ? `yes, after ${r.after.toFixed(1)} s` : r.whole ? "**no**, in two whole games" : "**no**";
const names = { hockey: "Pro Hockey Manager", basketball: "College Basketball" };
const src = { hockey: "core/player.gd, core/skills.gd, core/tendencies.gd, core/sense.gd, core/stamina.gd", basketball: "core/player.gd, core/body_size.gd" };
let inv = "# Ratings inventory\n\nEvery stored field of a player in both games, as found on 2026-12-30 before any engine work. Written by `node tools/ratings/docs.js` from `ratings/baseline`. **No field was removed, renamed, merged or rescaled, and both games keep their own scales.**\n\n";
let map = "# How ratings reach the engine\n\nEngine code never writes a rating. `HockeyAttributes` and `BasketballAttributes` hand it read-only copies under the original names and scales.\n\n**Reaches the 3D game** was measured, not read from the code: the same watched game was played again for up to eight minutes with that one field changed and the same lines. What showed nothing was tried again in hockey for two whole games, changed for one side only. \"Yes\" is the moment the first thing differed. \"No\" means nothing differed at all, so the rating does nothing in a watched game there, or only in a rare situation that didn't come up. Those are flagged, kept, and waiting for a decision.\n\n";
const flagged = {};
for (const g of ["hockey", "basketball"]) {
  const f = base[g].fields; flagged[g] = [];
  inv += `## ${names[g]}\n\nDefined in ${src[g]}. ${Object.values(base[g].sources).reduce((a, b) => a + b, 0)} stored players read from ${Object.keys(base[g].sources).length} sources: ${Object.keys(base[g].sources).join(", ")}.\n\n| Field | Kind | Lowest found | Highest found | Players with it | What it means |\n|---|---|---|---|---|---|\n`;
  map += `## ${names[g]}\n\n| Field | Reaches the 3D game | What it does there now | What it could drive |\n|---|---|---|---|\n`;
  for (const key of Object.keys(f)) {
    const d = f[key], n = why(g, key);
    if (key.startsWith("ratings.") && !n) console.log("NO NOTE", g, key);
    inv += `| ${key} | ${d.kind === "number" ? (d.whole ? "whole number" : "number") : d.kind} | ${d.low ?? ""} | ${d.high ?? ""} | ${d.count} | ${n ? n[0] : "Kept as stored"} |\n`;
    const r = reached(g, key);
    if (r && !r.reaches && !key.startsWith("personality.") && key !== "potential") flagged[g].push(key);
    map += `| ${key} | ${said(r)} | ${n ? n[1] || "" : ""} | ${n ? n[2] : ""} |\n`;
  }
  inv += `\n### Tables and formulas that decide what they are worth\n\n`;
  for (const file of Object.keys(base[g].constants)) inv += `- \`${file.replace("res://", "")}\`: ${Object.keys(base[g].constants[file]).join(", ")}\n`;
  inv += "\n"; map += "\n";
}
map += "## Kept, and doing nothing in the watched game\n\n" + ["hockey", "basketball"].map(g => `- **${names[g]}** (${flagged[g].length}): ${flagged[g].map(k => k.replace("ratings.", "")).join(", ") || "none"}`).join("\n") + "\n\nThey still work in games that are simmed without watching, in development, contracts and the overall, wherever the inventory says so. Connecting them changes how games go, so each one is a step of its own with its own statistics.\n\n## Curves that can be edited\n\n`games/<game>/bse_sport/curves/*.tres` open in Godot as resources: the rating, the unit, and the worth at each knot. A curve only says what a rating is worth in physical units. The rating itself is never touched.\n";
fs.writeFileSync(`${W}/docs/RATINGS_INVENTORY.md`, inv);
fs.writeFileSync(`${W}/docs/RATINGS_ENGINE_MAPPING.md`, map);
const man = { about: "What must stay exactly as it was before the engine work. Checked by tools/ratings/<game>.gd -- <workspace> check. Never regenerate it to make a check pass.", made: "2026-12-30", games: {} };
for (const g of ["hockey", "basketball"]) man.games[g] = { fields: base[g].fields, constants: base[g].constants, files: base[g].files, sources: base[g].sources, records_sha256: base[g].records_sha256, baseline: `ratings/baseline/${g}.json`, baseline_sha256: sha(`${W}/ratings/baseline/${g}.json`), players: `ratings/baseline/${g}_players.tsv`, players_sha256: sha(`${W}/ratings/baseline/${g}_players.tsv`) };
const out = `${W}/docs/RATINGS_PRESERVATION_MANIFEST.json`, text = JSON.stringify(man, null, "\t") + "\n";
if (fs.existsSync(out) && fs.readFileSync(out, "utf8") !== text) { console.log("THE MANIFEST DIFFERS FROM THE BASELINE. Not overwritten."); process.exitCode = 1; } else fs.writeFileSync(out, text);
console.log(JSON.stringify(flagged));
