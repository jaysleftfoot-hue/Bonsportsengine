# Adding or changing a sport

What a sport gives the engine, with hockey's and basketball's as examples in `games/<game>/bse_sport`.

1. **A reader**, `extends BseReader`: `head()` and `body()` name the numbers of a step, `read(game)` fills them in the same order, `events()` and `event_count()` hand over what happened, `limits()` says what can't be. Give everything that decides the next step, or two games can part without anybody seeing where.
2. **Attributes**: one function that copies a player's ratings into a `BseAttributes` with the original names and scales, and one that makes a copy of a player for trying things on.
3. **Curves**, `*.tres` of `BseCurve`, for ratings with a physical worth. Start with the numbers the game has now, and show with the recordings that nothing changed. Tune afterwards, as a change of its own.
4. **A lab game**: the sport's own game with only the athletes of a trial, moved by the sport's own movement to `BseTrial.goal(i)`, with `BseTrial.note()` after each step. For something done many times over, such as a shot, use `BseSeries`: the lab game puts the men in their places, lets the game's own code do it, and hands over the numbers of each try with `keep()`.
5. **A stage**, `extends BseStage`, with a scene next to it.
6. **The clock**: replace the view's own counting with `BseClock`.
7. **A card**, `bse_sport/sport.cfg`: name, color, exhibition and trials for the launcher. The launcher itself isn't changed. A game without a 3D viewer says `simmed=true` and leaves out 4 and 5 until it gets one, as `games/franchise` does.

## Checks, before and after every change

| What | How |
|---|---|
| Same game, step by step | `sh tools/godot.sh hockey res://bse_sport/tests/trace.gd <workspace> check 1 600 set=all-work-2026-12-30` (without `set=`: the recordings of the original games) |
| Same seed twice, one step at a time and fast, watched and not | the same with `twice`, `paced` or `watched` instead of `check` |
| The measured trials, twice, and the league's ratings untouched | `sh tools/godot.sh hockey res://bse_sport/tests/tries.gd tries=100 twice` |
| A kept frame is enough to draw from (hockey) | `sh tools/godot.sh hockey res://bse_sport/tests/frames.gd 1,2 300` |
| Ratings untouched | `godot --headless --path games/hockey -s <workspace>/tools/ratings/hockey.gd -- <workspace> check` |
| The game's own suites | `sh tools/suites.sh <workspace> out/tests hockey.run_tests basketball.test_live` |
| The engine knows no sport, every game has all parts | `sh tools/check_shared.sh` |
| Which ratings reach the game | `sh tools/godot.sh hockey res://bse_sport/tests/reach.gd <workspace> 0 2` |

If a recording differs on purpose, say why, compare full-game statistics, and keep the old recording. If the ratings check differs, stop.

## Ratings

Never delete, rename, merge, rescale or overwrite one. A new field needs a reason and the owner's yes.
