# Changes

## Unreleased

- Basketball: a player goes for the ball only when he sees it, or saw it so shortly ago that his IQ can judge where it is (0.15 to 1 second; the longer ago and the lower his IQ, the more he is off). What happened to it since then he doesn't know. Otherwise he looks for it first, hands at home. He reaches only for what he faces, and turns all of him to a pass before it arrives. As drawn, a raised free arm never goes behind his shoulders. Both hands go round the ball where it arrives, and a high pass is reached for with longer arms and the elbows in front. Games change on purpose. No rating was edited. Measured with `tests/measure_reach.gd` and `tests/film_catch.gd`. NOT FINISHED: the full tests, the 40 half games and new recordings (`see-the-ball-2026-12-31`) have not been run on this version, and it is not merged or installed. About half of the high catches measured are still made with elbows bent over 90 degrees.
- The shared body was installed in all projects on 2026-12-31.
- Shared body: limbs, joint limits, solid parts, planted feet and smooth hands are in the engine (`engine/bse/body`). Hockey and basketball bend arms and legs on them. Every pose and every game is the same as before. Tests: `launcher/tests/body_tests.gd`. No rating was touched.
- An audit of the build against the master plan: `AUDIT_2026-12-31.md`.
- Shared physics: solid things that nothing gets through, flight, sliding and bounces are in the engine (`bse_solid`, `bse_flight`, `bse_ball`), and hockey's puck and basketball's ball run on them. Games are the same in every step. Tests: `launcher/tests/physics_tests.gd`. No rating was touched.
- The first menu has one row for each sport, with Pro and College beside each other, whichever program a game is in. `games` in a `sport.cfg` says where its buttons go. The franchise program opens with one game only when told `game=<edition>`.
- Installed on 2026-12-31 in hockey, college basketball and the franchise program, with backups.
- Baseball has the ratings of MLB The Show, merged from the installed game. Recordings of baseball: `recordings/show-ratings-2026-12-31`.
- College recruiting is new in basketball, football and baseball, with one shared core (`engine/bse/recruiting`). Every recruit cuts his list from eight schools to three and decides in his own way. Weekly points go into calls, scouting, home and campus visits and work in a state; sponsor deals, promises of playing time, friends, flips, gems and busts and coaches with habits of their own do the rest. The staff recruits until the user takes over. Pages: My board, Find recruits, Battles, Pipelines, Classes. Saves from before still open.
- College basketball: recruits show four key stats as letters instead of overall and potential, and every player has a development tier (Normal, Impact, Star, Elite) that decides how fast he gets better. A gem is Impact or better, a bust Impact at most. New fields of a player: `tier` and `pay`. No old field has changed.
- Football: kickers, punters and fullbacks are no longer among the top recruits.
- Every game has its own `mods` folder, in the game's folder beside the project or the program, hockey too. Before, it was hidden among Godot's own data; mods there are still found. Logos people add go in there as well. The engine holds no mods, only the code that reads them (`engine/bse/leagues`).
- Pro basketball, 304 college baseball and 158 college football schools, playbooks, real-life schedules, draft classes, awards and recruit tiers are in the build, as delivered. Recordings: `recordings/franchise-basketball-2026-12-30`. The older recordings and ratings baselines are kept as they were.
- An imported team that is short at a position moves somebody of its own there, so that real rosters can play at once.
- Players who share a name keep their own history when rosters are replaced.
- Mods and rosters in football, baseball, pro basketball and college basketball, like hockey's: leagues of one's own as a folder or a single file, players from a spreadsheet or a .json file with a look at them first, a new league or new rosters in a running one with a backup, export, a template, and logos. Hockey keeps its own reader.
- Football: the depth chart shows both units in 3D, in their stances and in the team's colors. The pictures come from `prototypes/football/field/depth_pictures.gd`.
- Baseball and football, pro and college, are in the build: `games/franchise`, one program with four games, with the game code exactly as it was. New around it: a reader, read-only ratings, a ratings baseline for each of the four, a year of each recorded in `recordings/franchise-2026-12-30`, and a card in the launcher. A card can say `simmed=true`: then the game has no stage and no trials yet, and `check_shared.sh` says so.
- `prototypes/`: the looks of a ballpark and a football stadium.
- Hockey: a goalie's butterfly, stand-up, post play, decisions and nerve count in a watched game, as much as in a simmed one (`GoalieMind`). A tough skater shakes a check off sooner. `live_ratings_tests` checks each of them.
- `tools/install.sh` puts one game of this build into its real project, with a backup.
- All finished work of both games is in one build: hockey's newest merged build with the gear, shots, edge work, player size and age, hit force and joint limits, and basketball's newest build with the recorded dunks and layups.
- Basketball: real traveling. The engine keeps the pivot foot and the steps of whoever has the ball, and calls it.
- Basketball: a game goes the same way whether somebody watches it or not. A bump is now forgotten in the engine, not when a picture is taken.
- Basketball: whoever stands in the way of a throw-in lets the thrower by.
- Hockey: both hands stay on the stick for a wrist and a snap shot. A shot leaves at its real speed, and goalies read a puck that is drawn back.
- Hockey: skaters out of the picture work out their arms in every third picture.
- Whole games can be shown and measured with `stage.tscn -- game`.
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
