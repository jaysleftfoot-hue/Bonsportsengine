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

Hockey is also the same with everything the 3D view reads of it. Basketball wasn't at first: a bump was forgotten only when a picture was taken. Since the engine forgets it itself, seeds 1 and 2 are the same for all 18001 steps, watched or not.

Against the first recordings, from the original games, this build parts at step 1 in hockey and at step 104 in basketball (seed 1).

The new trials give the same numbers when everything is loaded and played again. `HockeyFrame` gave back every position of 2 x 6000 steps from bytes alone.

## All suites on the combined build

"First merge" is commit 7afec85, before the changes to shots, goalies and traveling. "Last" is after them. Suites that failed there because of a mistake of the merge, or because the computer was too busy for a time limit, were run again.

| Suite | Result | Code |
|---|---|---|
| basketball.test_court | 15 passed | first merge |
| basketball.test_league | 32 passed | last |
| basketball.test_live joints | 10 passed | before the last change to passing hands |
| basketball.test_live play | 28 passed | last |
| basketball.test_live steps | 36 passed | before the last change to passing hands |
| basketball.test_live throws | 4 passed | last |
| basketball.test_live watch | 8 passed | last |
| basketball.test_menus | 8 passed | first merge |
| basketball.test_players | 60 passed | first merge |
| basketball.test_season | 21 passed | last |
| basketball.test_sim | 31 passed | last |
| hockey.blade_tests | 3 passed | first merge |
| hockey.coach_tests | 10 passed | first merge |
| hockey.deke_tests | 54 passed | first merge |
| hockey.difficulty_tests | 0 passed | first merge |
| hockey.engine_tests | **1 failed**, 37 passed | last |
| hockey.faceoff_tests | 12 passed | first merge |
| hockey.fall_tests | 30 passed | last |
| hockey.fit_tests | 35 passed | first merge |
| hockey.franchise_tests.year | 49 passed | last |
| hockey.gate_tests | 6 passed | first merge |
| hockey.gear_tests | 8 passed | first merge |
| hockey.generational_tests | 16 passed | last |
| hockey.goalie_room_tests | 4 passed | last |
| hockey.goalie_tests | 32 passed | last |
| hockey.grip_tests | 17 passed | last |
| hockey.handedness_tests | 23 passed | first merge |
| hockey.hit_force_tests | 25 passed | first merge |
| hockey.ice_time_tests | 24 passed | first merge |
| hockey.iq_tests | **1 failed**, 10 passed | first merge |
| hockey.level_tests | 36 passed | first merge |
| hockey.line_tests | 5 passed | first merge |
| hockey.live_iq_tests | 30 passed | last |
| hockey.live_penalty_tests | 66 passed | first merge |
| hockey.live_rules_tests | 29 passed | last |
| hockey.live_tactics_tests | 14 passed | last |
| hockey.live_tv_tests | 83 passed | first merge |
| hockey.loan_tests | 126 passed | first merge |
| hockey.lower_third_tests | 78 passed | first merge |
| hockey.menu_tests | 133 passed | last |
| hockey.motion_tests | 5 passed | first merge |
| hockey.official_tests | 21 passed | first merge |
| hockey.one_hand_tests | 9 passed | last |
| hockey.paper_tests | 211 passed | first merge |
| hockey.period_tests | 8 passed | first merge |
| hockey.personality_tests | 66 passed | first merge |
| hockey.player_tests | 76 passed | last |
| hockey.replay_tests | 2 passed | first merge |
| hockey.rig_tests | 65 passed | last |
| hockey.roster_tests | 57 passed | first merge |
| hockey.run_tests | 45 passed | first merge |
| hockey.scorebug_tests | 144 passed | first merge |
| hockey.scouting_tests | 23 passed | first merge |
| hockey.sense_tests | **1 failed**, 29 passed | first merge |
| hockey.shift_tests | 26 passed | first merge |
| hockey.shot_tests | 12 passed | first merge |
| hockey.size_age_tests | 30 passed | first merge |
| hockey.skill_tests.data | 27 passed | last |
| hockey.skill_tests.four | 9 passed | last |
| hockey.skill_tests.league | 1 passed | last |
| hockey.sound_tests | 12 passed | first merge |
| hockey.sponsor_tests | 77 passed | first merge |
| hockey.staff_tests.save | 3 passed | first merge |
| hockey.stick_tests | 28 passed | last |
| hockey.strategy_tests | 32 passed | last |
| hockey.theme_tests | 57 passed | first merge |
| hockey.tv_replay_tests.goals | 13 passed | first merge |
| hockey.tv_replay_tests.penalties | 5 passed | first merge |
| hockey.tv_replay_tests.start | 6 passed | first merge |
| hockey.upset_tests | **1 failed**, 16 passed | first merge |
| hockey.world_tests | 63 passed | first merge |

Watched and simmed hockey, goals a game: 7.00 give or take 0.39 (16 games) and 6.07 give or take 0.14 (320). Shots 58.0 and 59.0. Before goalies read the drawn-back shot it was 8.00 goals.
<!-- all -->

## Goalie craft, decisions, nerve and toughness in watched games (feature/live-ratings)

- 16 whole games with them and 16 without: expected goals 8.01 give or take 0.51 and 7.90 give or take 0.47; goals 6.88 give or take 0.74 and 8.63 give or take 0.64; shots 63.0 and 59.6. The expected goals say it is neutral; 16 games are too few to read much into the goals.
- Over 1,030 shots of those with them 12.4% are expected to go in, and shots from inside 6 m bring 63% of the goals. Watched games still score more than simmed ones (6.07).
- live_ratings_tests: all passed. Run again on this build, all passed: hit_force, size_age, live_rules, goalie_room, one_hand, live_iq, goalie, live_tv, level, difficulty, rig, motion.
- live_tactics_tests: 1 of 14 failed over 3 games (cycle: 0.34 more forwards low, 0.35 wanted). Over 9 games it is 0.51, and 0.65 without the new ratings, so the plan works. stick_tests passed. Ratings: 0 differences in 15,049 players. Seeds 1 and 2 twice, and seed 1 watched: the same for all 12,001 steps.
- sense_tests: the same 1 failure as before (a goalie's pads 1.8 cm in the ice at the post).
- **fall_tests is not steady.** Seeds 1 and 2 pass, seeds 3 and 53 fail 3 and 2 checks: falls that jump on the way down or up, and one fall that never lay down. The build before (33c3960) fails the very same ones, so it is older than this change.
- **live_penalty_tests: 1 failed.** A man let out of the box is sometimes changed for a mate from the bench in the same moment. The build before does the same in the same games; the side has the right number of skaters.

## Falls without a jump (feature/smooth-falls)

- fall_tests with seeds 1, 3, 7, 31, 32 and 53: all passed. Seeds 3 and 53 failed before. The session that made it also ran 2, 4-6, 8, 9, 11, 13-18, 22 and 24. Seed 23 still fails one check: a knee 11 degrees off its hinge when he is knocked down from behind.
- hit_force, motion, live_ratings, rig, one_hand, live_rules, stick, size_age: all passed. Only the drawing changed: seeds 1 and 2 are the same as the recordings of live-ratings for all 12,001 steps, and seed 1 is the same watched. Ratings: 0 differences.
- Reported by that session, not measured again here: 8 to 11 ms per picture on an RTX 5070, with and without it.

## College recruiting (feature/pro-basketball), 2026-12-31

- **Stored ratings.** Basketball: 21,440 players, 0 different; the check still reports 6 differences, all code (three new tables in `player.gd`, three edited files). Franchise, compared player by player with the commit before: pro football (7,944 rows) and pro baseball (10,240) the same; pro basketball checked against its baseline, only two code files differ. College football and baseball: ratings, overall and ceiling of every player on a team are the same. Two notes on some of them differ, stars and how well he is scouted (1,650 of 54,352 rows in football, 1,064 of 38,912 in baseball, two leagues before and after saving), because players who leave are now marked when the portal opens and not on the first day. The recruits are made anew. No baseline was touched.
- **Games.** Pro baseball, football and basketball (seeds 1, 3, 5, 331 steps) are the same as the recordings, and so is college basketball (seed 1, 18,001 steps). The college seeds 2 and 4 have new recordings: `recordings/recruiting-2026-12-31`.
- **Suites.** Basketball: test_menus, test_season, test_league, test_mods, test_players, test_recruiting and two old saves passed on the last code. Football and baseball: season, tier and play tests and old saves passed. No script errors.
- **Is it worth doing oneself?** Football, three years: planned weeks 4.5 stars a recruit and class places 1, 1, 2; the staff 3.8 stars and places 20, 9, 14. Baseball: 4.4 stars and 1, 1, 1 against 3.8 and 4, 1, 69. Basketball: about 3.0 stars against 2.65.
- **Is it too tame?** Basketball: 11 to 16 recruits a year change their mind, 3 to 8 of about 26 five-stars go outside the best 15 % of schools.
- **After the merge with the ratings of The Show:** pro baseball and college baseball season tests, tier and play tests, and four saves from before the merge passed; football and basketball games are the same as the recordings. Baseball over three years with other luck: planned weeks 4.6 stars and class places 52, 33, 36, the staff 4.0 stars and 65, 26, 71. That school had only three to seven free places a year.
- Seen in pictures, not played by hand.

## Not tested

- Another computer or operating system. Nothing is claimed about the same game coming out there.
- A full season on the engine copies.

## Shared physics (feature/shared-physics, 2026-12-31)

- **Same games.** Hockey seeds 1 and 2 against `live-ratings-2026-12-30`, all 12,001 steps, and seed 1 watched for 60 s; basketball seeds 1, 2 and 3 against `combined-2026-12-30`, all 18,001 steps: the same in every step. Compare for 600 s: a shorter run says "parts" at the step where it stops.
- **Same drawing in hockey.** A print of every bone of every figure in every picture, as drawn, is the same before and after the change: 1,200 pictures of play and 900 of a fall (seed 53). An earlier version of this print read the bones without the last corrections to hands, stick and feet, and proved less than was written here; `BsePosePrint` reads them at the right moment.
- **Shared code alone.** `launcher/tests/physics_tests.gd`: 0 of 2,400 fast balls get through a thin turning stick, a meeting takes away and adds no momentum, nothing comes out faster than it went in, throws and slides end where they should.
- **Football and baseball prototype.** Five baseball plays and a football pass have the same print as before, and so has every number of `check_ball.gd`.
- **Nothing goes through players in basketball already.** `tests/measure_through.gd`: 0 times in 135 minutes of nine games, while the ball met somebody 136 times.
- **Ratings.** Hockey 0 differences; basketball 0 of 21,440 players different, and the same 6 differences in code as before.
- **Speed.** A step of the puck went from about 4.6 to 5.2 millionths of a second, one of the ball near a basket stayed at 8 to 9. A game step takes far longer than either.
- `fall_tests` needs `--fixed-fps 60`, as its first lines say. Without it, on a busy computer, "without a jump" failed in 2 of 3 runs after and 0 of 3 before; with it both pass and are the same.

## Shared body (feature/shared-body, 2026-12-31)

- **Same games.** Hockey seeds 1 and 2 (12,001 steps each) and basketball seeds 1, 2 and 3 (18,001 each) against the recordings: the same in every step.
- **Same drawing.** A print of every bone as drawn is the same before and after: hockey 1,200 pictures of play and 900 of a fall, basketball 1,200 pictures.
- **Shared code alone.** `launcher/tests/body_tests.gd`: bones keep their length, hands get to what is in reach, shoulders, elbows and wrists stop where real ones do, planted feet don't slide. One known exception, from before: in a sprint a foot drags up to 6 cm in the last sixtieth of a second before it comes up.
- **Suites.** Hockey's figure suites (motion, grip, one hand, hit force, goalie, goalie room, shot, faceoff, stick, handedness, rig, deke, official, blade, fall) and basketball's live, court and players passed. `test_live` depends on how busy the computer is: with nine Godots running it failed twice on hands; side by side afterwards the new version passed and the old one failed on the same check.
- **Ratings.** Hockey 0 differences; basketball 0 of 21,440 players different, and the same 6 accepted differences in code.
- **Not measured:** speed on another computer.
