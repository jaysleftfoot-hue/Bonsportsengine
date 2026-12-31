# More than one sport

The owner's direction, 2026-12-30: launch with one sport, on a foundation that takes others without being rebuilt. On the list: baseball (MLB), football (NFL and NCAA), MMA (UFC and other promotions), basketball (NBA and NCAA), hockey (NHL), soccer, boxing and tennis. Each has its own statistics, scoring rules, data, analytics and screens.

Baseball and football, pro and college, are in the build since 2026-12-30 as `games/franchise`: whole seasons can be played, and every game is simmed. A 3D viewer for them doesn't exist. `prototypes/baseball` and `prototypes/football` show the stadiums with players who stand in position. This says what is ready, what is in the way, and what gets built when the sport that needs it does.

## Who owns what

| Shared, `engine/bse` | Each sport, `games/<sport>` |
|---|---|
| Fixed steps, pause, single step, speed | Rules, scoring, periods, rounds, innings or sets |
| Recording, comparing, limits, event log | Decisions, movement, ball or puck, shots, strikes |
| Dice by name from one seed | Statistics, awards, records, analytics |
| Rating curves with units, read-only ratings | Ratings under their own names and scales |
| Body contact, trials, diagnostics, stage | Teams, players, league files, contracts, schedule |
| | Screens and look |

A sport is a folder of its own with a `bse_sport/sport.cfg`. The launcher shows every folder that has one, so adding a sport doesn't change the launcher or the engine. `tools/check_shared.sh` fails if the engine names a class or a word of a sport, or if a game lacks a part.

## What was checked

`launcher/tests/shape_tests.gd` plays made-up games of other shapes on the engine as it is: one against one without a ball, 22 players, turns without a clock, and players who are replaced. Clock, recorder, limits, event log, dice and contact take all of them. It shows that these parts don't stand in the way. It doesn't show that a whole sport works.

## What each sport would need that doesn't exist

| Sport | Fits as it is | Missing |
|---|---|---|
| Soccer | Running, contact, ball in the open, two teams | Feet on a ball, heading, 22 bodies in the picture at a price a mid-grade PC can pay |
| Football | Contact by weight and speed | Plays with a plan for everybody, tackles that hold on, piles, 22 bodies |
| Tennis | Small, two or four players | Racket and spin, a net and a bounce that decide points |
| Baseball | Turns and innings as events | Bat on ball, long flight with spin and air, base running, throws |
| Boxing | Two bodies | Punches that land on a part of the body, a guard, fatigue and damage |
| MMA | The same as boxing | Everything boxing needs, and holds and ground work: two bodies in contact all the time |

Boxing and MMA are the farthest away. `BseContact` works on speeds seen from above, for bodies that meet and part.

## What isn't shared yet and should be before the third sport

1. **Bodies and joints.** Each game has its own figure. The largest saving for every further sport, planned after hockey's work on joints and solid objects is finished.
2. **Replay from snapshots.** Basketball has it, hockey doesn't.
3. **League, saves, schedule, contracts, menus.** Two separate programs today, with classes of the same name. What both really share is taken out one piece at a time, with old saves still opening. It isn't guessed in advance.

## Data and names

- Leagues are files of each sport. A new source of players means a new file or a reader for it in that sport, and the engine never sees the source. Hockey does this today with `leagues/default`.
- NHL, MLB, NFL, NCAA, NBA, UFC and their teams, logos and players are other people's names and marks. Being free doesn't change that. The games as shipped use made-up leagues. Real ones need permission first.
- No connection to a live data service exists. Its price and terms are the owner's decision.

## What each sport's players have to be able to do

From the owner's brief of 2026-12-30. Each sport keeps its own movements, equipment and physics. Shared are only the tools under them: fitting a motion to a body, blending, hands and feet that reach a place, and the moment of contact.

| Sport | Movements |
|---|---|
| Hockey | Skating, shooting, checking, stickhandling |
| Baseball | Pitching, batting, catching, throwing |
| Football | Passing, tackling, blocking, route running |
| MMA | Striking, kicking, grappling, takedowns |
| Basketball | Dribbling, shooting, dunking, defending |
| Soccer | Passing, kicking, tackling, goalkeeping |
| Boxing | Punching, slipping, guarding, footwork |
| Tennis | Serving, returning, groundstrokes, volleys |

A game doesn't have to be two teams. A bout has fighters and rounds and a result without home and away. `shape_tests.gd` runs one against one on the engine; leagues, schedules and results outside it still assume two teams.

## Order

**Hockey is launched first** (the owner, 2026-12-30). Finish it, then share bodies and replay, then choose the third sport. Soccer or tennis would reuse the most.
