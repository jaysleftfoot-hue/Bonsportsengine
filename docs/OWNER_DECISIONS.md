# Decisions of the owner

## Decided on 2026-12-30

| Question | Answer |
|---|---|
| Put the combined build into the two real projects, the test copy and the friend's zip | Yes. Done. Backup: `bon-sports-backups/2026-12-30-before-combined` in the user folder |
| Connect the ratings recommended for watched games: butterfly, stand-up, posts, judgment, nerve, toughness | Yes. Done, in `main` and installed |
| Basketball turnovers went from 14.0 to 15.0 a team a game with the traveling rule | Keep it |
| Merge `feature/all-work` into `main` | Yes. Done |

Durability was on the list by mistake. It already decided in watched games who gets hurt and for how long.

## Open

**The ratings check fails on `feature/mods`, for one reason in each game.** The baseline also keeps a fingerprint of the code that rosters come from, and mod support had to change that code: `games/basketball/core/league_loader.gd` and `games/franchise/core/world.gd`. Every player and every rating is the same: 21,440 in basketball, 50,224 in the four football and baseball games. The baseline was not touched. Until the owner has accepted the two changed files, the branch is not merged and not installed.

## Later

Net-front hands and the tendencies fight, play the puck, smother and streaky do nothing in watched games yet. They still work in games that are simmed without watching, and are kept as they are.
