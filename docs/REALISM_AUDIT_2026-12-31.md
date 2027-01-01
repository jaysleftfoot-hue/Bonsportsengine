# Realism audit of the players, 2026-12-31

Eleven things are graded for each sport, in whole numbers. **7 is the floor**: as good as the best sports games of 2013. 5 is clearly behind them, 3 a placeholder. A grade needs a measurement, a picture somebody looked at, or a line of code. What nobody could check is called unverified and can't get more than 6.

"Before" is commit `90586ea`, kept as it was in its own checkout. "After" is added per sport once its work has been looked at by somebody other than its author.

## Grades

| | Basketball | | Baseball | | Football | | Hockey | |
|---|---|---|---|---|---|---|---|---|
| | before | after | before | after | before | after | before | after |
| Anatomy | 6 | 7 | 6 | 7 | 5 | open | 7 | open |
| Body diversity | 7 | 7 | 5 | 7 | 4 | open | 6 | open |
| Movement | 6 | 7 | 6 | 7 | 3 | open | 6 | open |
| Biomechanics | 5 | 7 | 5 | 7 | 3 | open | 6 | open |
| Animation | 5 | 7 | 4 | 7 | 2 | open | 6 | open |
| Contact | 4 | 7 | 2 | 7 | 4 | open | 6 | open |
| Ground | 5 | 8 | 5 | 8 | 3 (unverified) | open | 5 | open |
| Equipment | 6 | 7 | 6 | 7 | 4 | open | 6 | open |
| Uniforms | 6 | 7 | 5 | 7 | 4 | open | 6 | open |
| Models | 6 | 7 | 6 | 7 | 4 | open | 6 | open |
| Authenticity | 6 | 7 | 5 | 7 | 3 | open | 6 | open |

Football was compared with five recordings of Madden NFL 25 (2013). The other three had no footage beside them, so their grades against 2013 rest on measurements and on judgement.

## Basketball, measured on two games before and after

| | Before | After |
|---|---|---|
| Palm more than 3.5 cm off the ball he holds | 9.2 / 10.2% | 2.2 / 1.2% |
| Planted foot slides, running | 4.8 / 4.5 cm | 1.2 / 0.8 cm |
| Planted foot slides, sideways | 4.0 / 3.7 cm | 0.3 cm |
| Hands jump while holding the ball | 66% | 17% |
| Knee snaps straight | 3.5 / 2.8% | 0.5% |
| Two players more than 1 cm inside each other | 1.5% | 0.8% |

One rule changed: a foul away from the ball is called more often per contact, because there is less contact than before. Fouls stay at 19 a team.

Left: hands are still up to 18% off the ball in finishes at the rim; a middle finger goes 4 to 5 cm into the floor for an instant in a hard fall on the back; the pivot foot lands again in 3 of 152 holds.

## Baseball, measured before and after

| | Before | After |
|---|---|---|
| Hands jump in a swing | up to 39.7 cm | none |
| Bodies inside each other where two men meet | 14.8 cm in the middle case | none over 5 cm |
| Fielder and runner closer than 0.4 m | 107 times | 0 |
| Tags that touch the runner | 1 of 9 | 7 of 7 |
| Glove to the ball, grounders | 81 cm | 4 to 6 cm |
| Glove to the ball, catches | 9.7 cm | 1 to 2 cm |
| Planted foot slides, walking (middle, nine of ten under) | 15.0 / 36.3 cm | 0.2 / 5.2 cm |
| Planted foot slides, running | 2.5 / 8.1 cm | 0.2 / 2.7 cm |
| Planted foot slides, pitching | 15.7 / 26 cm | 0 / 0.2 cm |
| Speed of the barrel | 15 m/s | 30 to 31.5 m/s |
| Speed of the pitching hand | 18 m/s | 36 to 42 m/s |
| Jersey seen through the chest protector | 28.9% | 0.18% |
| Trousers seen through the leg guards | 49% | 1.1% |
| Triangles of everybody on the field | 4.29 million | 2.42 million |
| Posing one man | 73 µs | 129 µs |
| Longest single step | 82 ms | 5 ms |

Contact only just gets a 7: there are still no dives, no knock-downs and no collisions at the plate.

Left: a fielder stands 55 to 62 cm off the bag on some catches; the catcher's hips bend to 155 degrees; a few hands move 18 to 20 cm in one frame; the tip of the protector goes a little into the thighs (0.5% of it, was 0); the front hip looks full in the stride of a swing; faces weren't worked on.

Tests: five watched games have the same scores as before and no errors. `step_tests` can't run because the old recording code it needs is gone (`tests/old_ball.gd`). The tests `level`, `play`, `slow` and `odds` run without an error but say nothing about passing.

## Football, measured before and after

| | Before | After |
|---|---|---|
| Planted foot slides (middle, nine of ten under) | 6.4 / 23.1 cm | 2.5 / 10.1 cm |
| Speed of a foot on the ground, nine of ten under | 2.88 m/s | 1.04 m/s |
| Deepest two bodies are inside each other | 44 mm during the work | 20 mm for one step, mostly 0 to 7 |
| Feet under the turf | | 0 mm |
| Falls in 480 hard cuts | | 1 |

| 40 yards | Prototype | Combine average |
|---|---|---|
| Receiver | 4.52 s | 4.49 s |
| Halfback | 4.55 s | 4.51 s |
| Defensive tackle | 5.08 s | 5.05 s |
| Left tackle | 5.08 s | 5.14 s |

| | Prototype | NFL, about |
|---|---|---|
| Yards per run, average | 6.6 | 4.4 |
| Yards per run, middle | 3.6 | 3 |
| Runs of 10 yards or more | 23% | 11% |
| Runs for nothing or a loss | 22% | 20% |
| Passes caught | 62% | 65% |

The results come from 64 runs and 64 passes, so they are rough.

Left: long runs are too common; no sacks and no interceptions in the last 64 passes; about one player in five plays falls without being touched; feet still slip while braking from full speed.
