# Changes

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
