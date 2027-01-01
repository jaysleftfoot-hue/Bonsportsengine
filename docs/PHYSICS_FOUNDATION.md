# The shared physics: what is there, what was missing, what was chosen

31 December 2026. One physics for basketball, football, baseball and hockey, built on what the engine already has. Nothing here
changes a stored rating: every sport reads its own ratings and says itself what they mean for a body (`learn()`).

## What was already good and stays

| Part | Where | Used by |
|---|---|---|
| Ball flight with drag, spin and lift; bounce with real spin exchange | `engine/bse/physics/bse_ball.gd`, `bse_flight.gd` | all |
| Solid shapes, nearest points, contacts | `bse_solid.gd`, `bse_contact.gd` | all |
| Limbs, joints that only bend as real ones do, feet that stay put | `engine/bse/body/` | all |
| Skating with push, brake and edges that share one grip, late-shift tiredness | `games/hockey/sim/skating.gd` | hockey |
| Hits from weight, speed, strength, balance, angle and boards | `games/hockey/sim/hit_force.gd`, `contact.gd` | hockey |
| Rim, net, glass, spin and layups | `games/basketball/live/` | basketball |

## What was added

| Part | Where | What it does |
|---|---|---|
| `BseAthlete` | `engine/bse/physics/bse_athlete.gd` | An active ragdoll: 15 weighted points, 12 solid parts. Muscles pull him into a pose; only the ground and other bodies move or turn him. Balance, momentum, falls, joint limits, and **getting up** over hands and knees and one knee, which fails under a heavy man. |
| `BseCrowd` | `bse_crowd.gd` | Everybody's contacts, holds that slip or tear, and the ground. Works on all processor cores and gives the same result as on one. |
| `BseOval` | `bse_oval.gd` | A football: spiral, wobble, bounce on its points. |
| `BseStamina` | `bse_stamina.gd` | Tiredness from the work really done, in joules and watts for each kilogram. |

Tests: `launcher/tests/athlete_tests.gd` (`physics_tests.gd` for balls).

## Free tools that were looked at

| Tool | License | Decision and why |
|---|---|---|
| Jolt Physics (inside Godot 4.8) | MIT, notice needed | Fast: 22 ragdolls in a heap took 2.5 to 3.3 ms. But Godot gives scripts no way to step it by hand, so a watched and a fast-forwarded game couldn't be the same, and its docs promise no repeatable result. It can't decide plays. Fine for things that only have to look good. |
| Rapier (godot-rapier-physics) | Apache-2.0 and MIT, notices needed | Replaces Jolt for the whole project, and its authors call the 3D part unfinished. Not used. |
| Blender Rigify | GPL-2.0-or-later (the tool; what is exported from it is the maker's own, by Blender's general rule) | It makes controls for hand animation. These players are moved by code on their own skeleton, so it gains nothing measurable. Not used. |
| CMU motion capture | Free for commercial use; the recordings themselves may not be sold; credit asked for | Already used for basketball, and since 2026-12-31 for the football throw: `prototypes/ball_sports/football/throw_motion.gd` holds the angles measured from five throws (33_01, 143_22, 79_91), with the pitch 124_01 for a hard one. It also has pitches, swings and getting up (`140_01` to `04`), but no skating, tackling or blocking. The license page didn't open for us on this date; the terms are from a copy. |
| 100STYLE | CC BY 4.0, credit needed | Ways of walking and running. A candidate, not used yet. |
| Quaternius animation library | CC0 | No sports moves. Not used. |
| Mixamo | Adobe's terms, no raw files may be passed on | Not used: mods and shared project files would pass them on. |
| Bandai Namco, LAFAN1, AMASS, SFU | Not for commercial use | Must not be used. |
