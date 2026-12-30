# Test results, 2026-12-30

"Untouched" is the exact copy of each game from before this work (`baseline-2026-12-30`).

## Nothing changed that shouldn't

| Check | Result |
|---|---|
| Stored ratings, 15,049 hockey players from 11 sources: names, values, tables, formulas, loading and saving | 0 differences |
| The same for 21,440 basketball players | 0 differences |
| Hockey games step by step against the untouched game, 4 seeds | The same in every step |
| Basketball games step by step against the first engine step, 2 seeds, 18,001 steps each | The same in every step |
| Basketball's shared body contact against the original formula, 200,000 meetings | Differs by at most 0.0000022 m/s, from rounding |

That rounding makes a basketball game part from the original after 77 to 104 steps, so whole games were compared by their numbers instead. 120 games, untouched and now: points 69.9 and 68.9, field goals .443 and .438, threes .355 and .353, free throws .608 and .623, turnovers 13.6 and 13.6, fouls 17.2 and 17.1, the better team wins 88 and 89. That is about what chance does with 120 games. One and two of them were cut short by a time limit of the test (ENGINE_AUDIT.md, 3).

## The games' own suites

<!-- suites -->
| Suite | Untouched | Engine copy |
|---|---|---|
| basketball.test_court | 15 passed | 15 passed |
| basketball.test_league | 32 passed | 32 passed |
| basketball.test_live | **2 failed**, 48 passed | 50 passed |
| basketball.test_menus | 8 passed | 8 passed |
| basketball.test_players | 60 passed | 60 passed |
| basketball.test_season | 21 passed | 21 passed |
| basketball.test_sim | 31 passed | 31 passed |
| hockey.engine_tests | **1 failed**, 37 passed | **1 failed**, 20 passed when it was stopped or still running |
| hockey.fit_tests | 35 passed | not run |
| hockey.live_rules_tests | 29 passed | 29 passed |
| hockey.player_tests | 63 passed when it was stopped or still running | not run |
| hockey.player_tests.basics | not run | 40 passed |
| hockey.player_tests.defending | not run | 6 passed when it was stopped or still running |
| hockey.player_tests.goalies | 9 passed when it was stopped or still running | not run |
| hockey.player_tests.puck | not run | 5 passed when it was stopped or still running |
| hockey.roster_tests | 57 passed | 57 passed |
| hockey.run_tests | 45 passed | 45 passed |
| hockey.sense_tests | **1 failed**, 29 passed | not run |
| hockey.skill_tests | 89 passed when it was stopped or still running | not run |
| hockey.skill_tests.data | not run | 27 passed |
| hockey.skill_tests.four | 9 passed | not run |
| hockey.skill_tests.league | 1 passed | not run |
| hockey.stick_tests | **2 failed**, 25 passed | not run |
<!-- end -->

`test_live` doesn't give the same answer every time: on the engine copy it passed once and failed one check once, on the untouched game it failed two checks both times. No improvement is claimed.

## Seen in 3D

Filmed in a real window and looked at: all four trials in both sports, a minute of the hockey exhibition and 45 seconds of the basketball one. Out of bounds or invalid positions: none.

The launcher's buttons for both games, both exhibitions and one lab trial of each sport were pressed by a check, and each program was running 14 seconds later. `Start.cmd` opens the launcher. Nobody has played through the games' menus from it yet.

## On the build all-work-2026-12-30

Ten minutes of each game, seeds 1 to 3, are kept in `recordings/all-work-2026-12-30`. For seeds 1 and 2 of both sports every step was the same when played twice, one step at a time, at normal speed and at 16 times the speed. This went through the shared clock without a picture.

Hockey is also the same with everything the 3D view reads of it. **Basketball isn't**: a game whose `LiveFrame` is taken after each step parts from the plain one at step 6283 (seed 1) and 671 (seed 2), see ROADMAP.md, number 9. With `knock` put back after each frame it was the same for all 18001 steps.

Against the first recordings, from the original games, this build parts at step 1 in hockey and at step 104 in basketball (seed 1).

The new trials give the same numbers when everything is loaded and played again. `HockeyFrame` gave back every position of 2 x 6000 steps from bytes alone.

## Not tested

- Another computer or operating system. Nothing is claimed about the same game coming out there.
- A full season on the engine copies.
