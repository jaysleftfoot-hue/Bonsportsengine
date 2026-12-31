# How the Bon Sports Engine is put together

One maintained copy of the shared code lives in `engine/bse`. Both games and the launcher load that same folder as `res://bse` through a folder link that `tools/link.sh` makes. Nothing is copied: change a file there and both games have it at the next start. The Engine Diagnostics page of the launcher compares the files and says so if a link is missing.

```
engine/bse/            shared, knows no sport
  core/                clock, reader, recorder, limits, named dice
  attributes/          read-only ratings, curves
  body/                limbs, joints, solid parts, planted feet, smooth hands
  physics/             body contact, solid things, flight and bounce, a ball in the air
  lab/                 measured trials
  recruiting/, leagues/  college recruiting, mods and rosters
  presentation/        overlay, side camera, stage
  tools/               recordings, reach of ratings
games/hockey/          the hockey game
  bse_sport/           what hockey tells the engine, its curves, exhibition and lab
games/basketball/      the basketball game, the same way
launcher/              starts every game that has a bse_sport/sport.cfg
tools/  recordings/  ratings/  docs/
```

## What each part does, and who uses it

| Part | Job | Hockey | Basketball |
|---|---|---|---|
| `BseClock` | Real time in, whole fixed steps out. Speed, pause, single step, how far between two steps the picture is | `match/live_match_3d.gd` | `live/live_view.gd` |
| `BseContact` | What two bodies do to each other's speed when they meet | `sim/contact.gd` | `live/live_game.gd` |
| `BseLimb`, `BseJoints` | Arms and legs that bend to a place, joints held within what is real (ANIMATION_SYSTEM.md) | `match/skater_figure.gd`, `true_arms.gd`, `true_joints.gd` | `live/live_body.gd` |
| `BseArm`, `BseParts`, `BseFeet` | Shoulders and wrists, solid parts of a body, planted feet | not yet | `live/live_body.gd`, `live_solid.gd`, `live_steps.gd` |
| `BseSolid`, `BseFlight` | What nothing gets through; flight, sliding and bounces | the puck | the ball |
| `BseCurve` | A rating to a physical worth, as a resource that can be edited | `sim/skating.gd` | `live/live_man.gd` |
| `BseAttributes` | A read-only copy of one athlete's ratings, under their own names | lab | lab |
| `BseReader` | A sport's answer to "what does a step look like": numbers of the puck or ball and of every body, events, limits | `hockey_reader.gd` | `basketball_reader.gd` |
| `BseRecorder` | A fingerprint of every step, kept snapshots, a log of events, and the first step where two games part | overlay, checks | overlay, checks |
| `BseGuard` | Numbers that can't be: not a number, off the ice, faster than anybody goes | overlay, checks | overlay, checks |
| `BseStreams` | Dice by name from one seed, so that one part's luck can't move another's | not yet | not yet |
| `BseTrial` | A sprint, a shuttle or a collision, measured | lab | lab |
| `BseSeries` | The same task many times over with the same dice for everybody: mean, spread and share | lab | lab |
| `BseOverlay`, `BseStage`, `BseSideCamera` | Diagnostics, exhibitions and trials | stage | stage |

The games themselves decide, move, shoot and score. The engine never does that for them.

## Rules

- The shared folder never names a class of a game.
- Nothing shared writes a rating. Things are tried on copies with an id of their own.
- The shared folder takes any number of players, no ball, and turns instead of a clock. `launcher/tests/shape_tests.gd` checks it. MULTI_SPORT_PLAN.md says what further sports need.
- A new shared piece needs both games using it. Otherwise it belongs to the sport.
- The same steps give the same game. What was checked: the same computer, the same build of Godot, headless. Other computers and systems are untested, and nothing is claimed for them.

## One program each

Both games have classes with the same names, so one Godot project can't hold both. The launcher starts each as its own program with `--path games/<game>`. `res://bse_sport/stage.tscn` is the way in for exhibitions and the lab.
