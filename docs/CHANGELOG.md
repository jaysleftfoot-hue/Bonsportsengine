# Changes

## Unreleased

- Recordings by the name of the build, next to the first ones: `recordings/all-work-2026-12-30`. The trace check also compares the same seed twice, one step at a time and fast, and watched and not.
- Simulation Lab: a shot from one spot and a pass in both sports, a check and the fall after it in hockey, a jump in basketball. Every try is measured.
- Hockey: `HockeyFrame`, a plain copy of one moment that a replay could be drawn from. The replays don't use it yet.
- Hockey: edge work decides how hard a skater turns and stops in a watched game.
- Hockey: shots are drawn back and swept through, the backhand has a motion of its own, and there is a shooting range (SHOOTING_MOTION.md).
- Hockey: new skater gear, built around how the engine moves him: gloves with fingers that close on the stick, a cuff the wrist turns in, a closer jersey and boxier shin pads. The top hand holds the stick from above. The game reads the sizes of the gear from the model.

## 0.1.0, Foundation (2026-12-30)

- Exact copies of both games under version control, tagged `baseline-2026-12-30`, and a second untouched checkout to compare with.
- Every stored player field, scale, weight table and formula recorded, with a check that reports any difference.
- Shared code used by both games: the clock, body contact and rating curves.
- A recorder that fingerprints every step and finds the first step where two games part.
- Simulation Lab in both sports: real players as copies, with one rating changed at a time.
- Exhibitions: hockey with two skaters and a goalie a side, basketball three on three.
- Diagnostics in a game: F3, single steps, the same game again.
- A launcher.

Changed in the games themselves: hockey `match/live_match_3d.gd`, `sim/skating.gd`, `sim/contact.gd`, `sim/live_director.gd`; basketball `live/live_view.gd`, `live/live_man.gd`, `live/live_game.gd`, `live/live_mind.gd`, `live/live_figure.gd` (the bench is worked out again only when it moves). No rating, save format, menu or league file.
