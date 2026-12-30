# Audit of both live engines

Made on 2026-12-30 on exact copies of the two installed games (git tag `baseline-2026-12-30`). Line numbers are of that tag. Paths are inside `games/hockey` or `games/basketball`.

## One possession, from a decision to the box score

### Hockey: carry, shot, save or goal

| Step | Where | What happens |
|---|---|---|
| Clock | `match/live_match_3d.gd:162` | Each picture adds real time × speed; the game moves in fixed steps of 0.05 s |
| One step | `sim/live_game.gd:529` `step()` | Decide, move bodies, move sticks, move the puck, rules, notes |
| Decide | `sim/live_game.gd:1042` `_think()`, `:1276` `_carry()` | The carrier compares skating on, passing and shooting. Senses and habits set how well he judges, and dice add doubt |
| Shoot | `sim/live_game.gd:1618` `_shoot()` | Wrist or slap; speed from `wrist_power` or `slap_power`; aim error from `shooting` |
| Let go | `sim/live_game.gd:1807` `_release()` | Nobody owns the puck any more |
| Puck | `sim/puck_motion.gd:185` `run()`, `:225` boards, `:254` goal frame | Friction, air, bounces, posts, 6 parts a step |
| Bodies | `sim/skating.gd`, `sim/contact.gd`, `sim/live_game.gd:2108`, `:2313` | Push, brake and grip limits; collisions by weight and speed |
| Result | `sim/live_game.gd:3159` `_save()` or `:3247` `_goal()` | From where the puck really went |
| Note | `sim/live_game.gd:3362` `_note()` | One entry in `events` |
| Box score | `sim/live_book.gd:52` `read()`, `:157` `goal()` | Events become a `GameResult` |
| League | `ui/main.gd` `show_match` → `core/league.gd:254` `keep()` → `:277` `sim_day()` | The watched result is the one that counts |
| Picture | `match/live_match_3d.gd` `_draw_state` → `match/skater_figure.gd` | Drawn between the last two steps; sticks and hands by inverse kinematics |

### Basketball: drive or jump shot, rim, rebound

| Step | Where | What happens |
|---|---|---|
| Clock | `live/live_view.gd` `_process` | The same idea, in steps of 1/30 s |
| One step | `live/live_game.gd:144` `step()` | Think, act, move, bodies, ball, rules, clock |
| Decide | `live/live_mind.gd:36` `think()`, `:363` `_with_ball()`, `:418` `_decide()` | He weighs shot, drive and pass by what he believes each is worth |
| Shoot | `live/live_game.gd:307` `_shooting()`, `:371` `_let_fly()` | Aim error from `live/shot_touch.gd`, more with a hand in his face, on the move or tired |
| Ball | `live/ball_flight.gd` | Real flight, rim, board and floor |
| Result | `live/live_game.gd:1127` `_basket()`, `:1100` `_missed()` | Only when the ball falls through, or doesn't |
| Box score | `_score()`, lines of `GameSim.Man` | Written straight into the box score |
| League | `ui/main.gd` `show_live` → `core/league.gd` `advance()` → `finish_game()` | The watched result counts |
| Picture | `live/live_frame.gd` → `live/live_figure.gd`, `live/live_body.gd` | A snapshot after each step, drawn between two of them |

## Side by side

| | Hockey | Basketball | Verdict |
|---|---|---|---|
| Fixed step | 0.05 s, clock inside the view | 1/30 s, clock inside the view | **Combined**: `BseClock`. Each keeps its step |
| Body contact | Momentum and weight, `sim/contact.gd` | The same sum, written again | **Combined**: `BseContact` |
| What a rating is worth | Numbers in the code | Numbers in the code | **Combined where physical**: `BseCurve` resources. The rest one at a time |
| Movement | Edges: push, brake and grip share one limit, builds up at 75 m/s³ | Feet: push and turn by agility | **Kept apart**: ice and wood are different |
| Puck and ball | Slides, stands up, boards, posts | Flies, spins, rim, board | **Kept apart**, one per sport |
| Dice | One generator for a game, the coach has his own | One generator for a game | **Adapt later**: `BseStreams` is ready. Changing it changes every seeded game |
| Events | A list of notes read by a book | Signals, and lines written directly | **Adapt**: both can be read as `BseReader.events`. Basketball should get a book of its own |
| Snapshots | The view reads the game itself | `LiveFrame` after each step | **Adapt**: basketball's way is the better one and is what a replay needs |
| Replay | `match/live_replays.gd`, clips of states | Frames of the last seconds | **Adapt later**, on top of snapshots |
| Skeleton | 3 bones a limb, built by script, clips plus code | Built by script, code only | **Adapt later**: same builder, two bodies. See ANIMATION_SYSTEM.md |
| Solid bodies | Being worked on in another session | `live/live_solid.gd` | **Wait** for that work before combining |
| Fatigue | Length of a shift, in the coach | Energy of a man, in `GameSim.Man` | **Kept apart** |
| Tactics | `sim/tactics.gd`, `live_coach.gd` | `sim/tactics.gd`, `live_mind.gd` | **Kept apart** |
| Lighting, arenas | `rink/`, a lit shader on the ice | `court/gym.gd`, a reflection probe | **Kept apart** |
| Saves | Own files | Own files | **Untouched** |

## Found on the way

1. **A watched game and a simmed one are different engines, in both games.** `League.sim_day()` in hockey and `League._play()` in basketball use `GameSim`; watching uses `LiveGame`. The comment at hockey `core/league.gd` `play()` still says they are the same. Nothing is broken, but the two have to be kept in balance by statistics, or watching favors somebody.
2. **Several hockey ratings do nothing in a watched game**, among them edge work and balance. Measured, not guessed: see RATINGS_ENGINE_MAPPING.md. A goalie's butterfly and stand-up are in the code of the watched game but behind a switch that is off (`craft`, `sim/live_game.gd:3124`). They count in simmed games, so this is one place where watching and simming can differ for the same player.
3. **A basketball game played without a picture can end early on a slow computer.** `live/live_game.gd:81` gives up after 60 seconds of real time. On a busy machine 1 of 120 games stopped in the second half, and on the next run 2 did. The league doesn't use this function; `tests/measure_live.gd` does, and then stops with a script error and never quits.
4. **A watched basketball game can't be repeated.** `ui/main.gd` takes its seed from the global `randi()` and doesn't keep it. Hockey takes it from the league's own luck.
5. **Two checks in `test_live` fail on the untouched basketball game**: sudden jumps of a hand or forearm (4.7% and 1.8%) and fingers inside the ball (20 of 971). They are kept as they are and count as the starting point.
6. **Same class names in both games** (`Player`, `League`, `LiveGame` and about 60 more). They can't be opened in one Godot project without renaming, so the launcher starts each as its own program.
7. **One very large file.** `sim/live_game.gd` has 3,369 lines with decisions, sticks, puck and rules together. Splitting it now would collide with the work of other sessions.
8. **The figure is the largest part of the picture's cost** in both games. Numbers are in PERFORMANCE_REPORT.md.
9. **Height does nothing in a hockey game** beyond the size of the body that is drawn.
10. **A save in hockey is still drawn by lot.** `sim/live_game.gd:3095` works out how far the goalie can reach in the time he has and turns it into a chance. The puck is real, his body isn't yet. Basketball's blocks and rebounds do need a hand on the ball.
11. **Hockey suites that fail on the untouched game too**: `engine_tests` (skater minutes 267 to 275 in the play-by-play), `sense_tests` (pads 1.8 cm in the ice at the post), `stick_tests` (lost sticks, twice). They count as the starting point. See TEST_RESULTS.md.
12. **The basketball bench cost more than the players.** 19 sitting players had their bodies worked out again in every picture, though they move in every fifth. That alone was 6 ms, and a picture took 20 to 23 ms. Fixed in this copy (`live/live_figure.gd`), not yet in the real project.

## Leave alone

Menus, league, contracts, scouting, papers, announcers, arenas and saves of both games. The engine has no reason to touch them.

## Risks

- Other sessions are changing hockey's live engine right now. The hooks here are few and small (four files in hockey, four in basketball) and have to be put on top of their merged build, not the other way round.
- Moving more code into the shared engine is only safe with the recordings: any step that differs is found at once, with its tick.
- Real sizes in the two games differ in units (kilograms and centimetres, pounds and inches). The adapters say so and nothing converts a stored value.
