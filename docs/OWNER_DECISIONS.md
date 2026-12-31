# Decisions of the owner

## Decided on 2026-12-30

| Question | Answer |
|---|---|
| Put the combined build into the two real projects, the test copy and the friend's zip | Yes. Done. Backup: `bon-sports-backups/2026-12-30-before-combined` in the user folder |
| Connect the ratings recommended for watched games: butterfly, stand-up, posts, judgment, nerve, toughness | Yes. Done, in `main` and installed |
| Basketball turnovers went from 14.0 to 15.0 a team a game with the traveling rule | Keep it |
| Merge `feature/all-work` into `main` | Yes. Done |
| Simulate league games with the engine of the watched games (audit, need 1) | No, the quick sim stays (2026-12-31). Timed on this computer, one thread, no picture: hockey 49.2 s a game against 0.040 s, college basketball 15.8 s against 0.007 s. What is left of need 1: both must give the same averages |

Durability was on the list by mistake. It already decided in watched games who gets hurt and for how long.

## Open

**The ratings check fails on `feature/mods`, for one reason in each game.** The baseline also keeps a fingerprint of the code that rosters come from, and mod support had to change that code: `games/basketball/core/league_loader.gd` and `games/franchise/core/world.gd`. Every player and every rating is the same: 21,440 in basketball, 50,224 in the four football and baseball games. The baseline was not touched. **Accepted by the owner on 2026-12-31 ("Install it"), merged into `main` and installed.** The baseline is still the old one.

**The new recruiting adds to that list (`feature/pro-basketball`). Accepted by the owner on 2026-12-31, merged and installed.** College basketball: `core/player.gd` has two new fields, `tier` and `pay`, and three new tables (TIERS, GROWS, KEYS), and `core/development.gd` lets the tier decide how fast a player gets better, as asked for. All 21,440 stored players are still the same. Football and baseball: `man.gd` and `world.gd` are edited, ratings, overall and ceiling of every player on a team are the same. Two notes on some of them differ, stars and how well he is scouted (1,650 of 54,352 rows in football, 1,064 of 38,912 in baseball, two leagues before and after saving), because players who leave are now marked when the portal opens and not on the first day. The recruits are made anew. College football: a new class no longer has kickers, punters and fullbacks among its top 130.

**The ratings checks of the four older franchise games also differ since pro basketball came in (`feature/pro-basketball`).** This comes from what the owner asked for: more schools, tiers, draft classes. Compared player by player with the baseline of 2026-12-30: in pro baseball and pro football every player of a club is the same, and only the made-up draft classes differ (636 of 10,240 and 916 of 7,944). College baseball went from 9,000 to 45,600 players and college football from 23,040 to 60,672, so those leagues are made anew. The old baselines are kept. Pro basketball has a first baseline of its own.

**Baseball has the ratings of MLB The Show since 2026-12-31**, asked for by the owner in another session and installed there. Old baseball ratings are turned into the new ones when a save is opened, so the baseball baselines of 2026-12-30 no longer fit. They are kept, and a new one has not been made.

**Playbooks in pro football:** `books_tests -- pro` finds two that win too often, Read and Throw (.557) and Wide Zone (.545), where .545 is the most allowed. It is the same in the version as delivered.

## Later

Net-front hands and the tendencies fight, play the puck, smother and streaky do nothing in watched games yet. They still work in games that are simmed without watching, and are kept as they are.
