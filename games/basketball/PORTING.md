# What came over from BonHockey

BonHockey was only read, from the build in `bon-hockey-test`. Nothing there was changed.

- **As it is**: copied, with at most a name or a color changed.
- **Adapted**: the idea and a good part of the code came over, the hockey went out.
- **New**: written for basketball.
- **Later**: worth having, not in this version.
- **Left**: hockey only, or being deleted there.

## Order it was done in

1. Look of the menus. 2. League, teams and players. 3. The game sim. 4. A whole year: recruiting, playoffs, portal, growth.
5. Screens. 6. Court, baskets, ball and scoreboards. 7. Conferences, networks and score bugs. 8. Players in 3D with uniforms,
sponsors, accessories and hair. 9. The College Hoops 2K look. 10. Tests and tuning.

## Look and menus

| System | From BonHockey | Verdict | Why |
|---|---|---|---|
| Colors, buttons, type sizes, icons, dials, meters, plates | `ui/ui_kit.gd`, `palette.gd`, `icons.gd`, `ui/parts/` | Adapted | They know nothing about hockey. The look changed to glossy black, chrome and slanted plates, after College Hoops 2K |
| Tables | `ui/stat_table.gd` | Adapted | Goalies, captains and loans went out |
| Hub, search, scores along the bottom, start screen, settings, home | `ui/hub_screen.gd`, `search_box.gd`, `start_screen.gd` and others | Adapted | Same shape, other screens; 320 teams need a conference filter |
| Backgrounds | `ui/backdrop.gd` | New | The old ones are pictures of ice |
| Portraits | `ui/portraits.gd` | Adapted | Pictures of the 3D player |

## League and managing

| System | From BonHockey | Verdict | Why |
|---|---|---|---|
| Game state, saves, daily luck, several threads | `core/league.gd`, `fixture.gd`, `game_result.gd` | Adapted | 320 teams, so box scores are kept only for your games, the latest day and the playoffs |
| League packs and mods folder | `core/league_loader.gd` | Adapted | Still a folder of json files |
| Schedule | `core/schedule_builder.gd` | Adapted | 12 games outside the conference and 18 inside |
| Names, personality, playing styles | `core/world/people.gd`, `personality.gd`, `tendencies.gd` | Adapted | Playing time, winning and distance from home decide who transfers |
| Player randomizer | `core/player_randomizer.gd` | Adapted | Pants in three lengths, sleeves, bands, masks and more instead of sticks and pads |
| Ratings | `core/skills.gd` | New | The 2K breakdown, with offensive and defensive IQ under Mental. IQ counts most |
| Bodies | none | New | 5'8" to 7'6", weights from 882 current college players, growth spurts and freak athletes |
| Growth, injuries, awards, news | `development.gd`, `injuries.gd`, `awards.gd` | Adapted | Ages 18 to 23 |
| Letter grades | `potential_grade.gd`, `prospect_grade.gd` | As it is | The real number never reaches a screen, and a test checks it |
| Scouting | `core/scouting.gd` | Adapted | Became recruiting: weekly points, pitches, offers, visits, gems and busts |
| Assistant, difficulty, owner | `assistant.gd`, `difficulty.gd`, `owner.gd` | Adapted | The owner became the athletic director. Six levels change only how others deal with you |
| Parody sponsors and broadcast partners | `core/sponsors.gd`, `networks.json` | As it is | Same companies and channels |
| Tactics | `sim/tactics.gd` | New | Pace, shots, defense, rebounding |
| Everything in `sim/` | | Left | The basketball sim plays possession by possession |
| Coach and scout levels 1 to 50 with skill trees | `staff.gd`, `skill_tree.gd` | Later | The engine fits; the skills have to be written new |
| Captains, mentors, newspaper, opponent scouting, roster import | `captains.gd`, `mentors.gd`, `roster_import.gd` | Later | They fit college well |
| Contracts, salary cap, trades, waivers, draft picks, farm teams | | Left | Colleges have scholarships and a transfer portal |

## In 3D

| System | From BonHockey | Verdict | Why |
|---|---|---|---|
| Heads, faces, skin, hair and beards | `match/player_looks.gd`, `head_shapes.gd`, shaders, `tools/players/` | Adapted | 40 hairstyles, many new: fades, locs, braids, cornrows, afros |
| Body | `tools/players/build_players.py` | Adapted | Same way of building, new body with bare arms and legs |
| Uniforms, shoes and six apparel brands | `jersey.gdshader` as an example | New | Jersey and shorts for every school, in home, away and alternate |
| Score bugs | `match/scorebugs/` | Adapted | Shot clock, fouls, bonus and timeouts |
| Court, baskets, nets, ball, gyms, jumbotron, wall scoreboards | | New | Three sizes of gym |
| Old match viewer: `match_3d.gd`, `reading_play.gd`, `foul_play.gd`, `deke_show.gd`, `bench_traffic.gd` | | Left | Being deleted there |
| Private logo pack in the BonHockey app data | | Left | Never read, never copied |

## The 3D game

The folder `live` has it. The ball flies, bounces and rolls by physics, bodies have weight and bump, and hands have to reach the ball.
Players decide with their ratings what to do; whether it works is up to the physics. The figures only draw what the engine did.

| System | From BonHockey | Verdict | Why |
|---|---|---|---|
| Engine: ball, bodies, hands, contact, decisions, rules | The ideas and rules of the new engine | New | Other sport, own physics |
| Figures: planted feet, bent joints, hands first | The ideas | New | The hockey ones skate |
| Replays, camera, watch button | The ideas | New | |
| Crowd, cheers, buzzer, whistle | `sounds/` | Copied | See `CREDITS.md` |

- Dribbling (`live/live_dribble.gd`): the hand meets the ball, rides it and pushes it. Crossover, between the legs, behind the back and
  hesitation are the same with other places for the hand. Who tries what comes from his ball handle and his taste, and a defender can be fooled.
- Jump shots (`live/live_shot.gd`): dip, set point, jump, release on the way up, both arms high, a wide landing. Everybody has his own form for life.
- Joints (`live/live_body.gd`): hands lead, and the elbow goes where shoulder, forearm and wrist can really follow. Collarbones move with
  the arm, and he bends at the hips. `bse/body/bse_joints.gd` holds the real ranges, and `test_live` checks them. The hockey figures could use the same.
- Bony elbows and kneecaps (`players/joint_skin.gd`): the tip of the elbow turns with the forearm, so a bent arm has a corner. Same model as hockey.
- Fingers that lie on a ball of any size (`players/hand_fingers.gd`): each bone is turned until its end is on the surface. The same works for a stick.
- Hands that ease instead of jump (`bse/body/bse_ease.gd`), in game time, so they also keep up at 16x.
- Nothing through anything (`live/live_solid.gd`): every body is a set of capsules, and arms, legs and bodies that touch push each other aside.
- Nobody catches what he doesn't see (`watch`, `sees_ball` and `turn_to` in `live/live_man.gd`): he needs the ball in view for a tenth of a
  second, a passer waits until his man looks, and a runner looks over his shoulder. The hockey engine could use the same for passes.
- The frame of a basketball player (`FRAME`, `BROAD`, `HIPS_IN` and `HEAD` in `players/body_shape.gd`): broad shoulders, narrow waist and hips, slim legs and a smaller head, on top of everybody's own height, wingspan and weight.
- Each jersey is shaded against itself in `tools/players/build_players.py`. BonHockey may have the same grey patches if several versions of one garment share a tree.
- One engine for both: not yet. Games you don't watch still use the faster possession-by-possession sim in `sim`, because a live
  game takes 7 to 18 seconds to work out and a season has thousands. Both are tuned to the same averages.
- Still to do: more rebounds (about 27 a team, really 35), referees, a crowd in the seats, coaches, plays drawn up by the coach.

After that: 15-second parody ads made ahead of time for the four media timeouts in each half, a 3D Golden Ladder, lower thirds,
money for players, and choosing your apparel brand.

## Real numbers it is tuned to

Men's Division I, 2016 to 2025, a team in a game: 72.6 points, 25.8 of 58.1 shots (.443), 7.5 of 21.8 threes (.343), 13.6 of 19.2
free throws (.711), 35.4 rebounds, 13.4 assists, 6.4 steals, 3.3 blocks, 12.6 turnovers, 17.6 fouls. `tests/measure.gd` prints the
same list for the game.

- Seasons: https://www.sports-reference.com/cbb/seasons/men/2025-school-stats.html and the nine before it
- Home court: https://vsin.com/college-basketball/determining-college-basketballs-true-home-court-advantage/
- Upsets: https://www.ncaa.com/news/basketball-men/article/2025-01-28/history-5-seeds-vs-12-seeds-march-madness
- Timeouts: https://en.wikipedia.org/wiki/Television_timeout
- Heights and weights: https://www.espn.com/mens-college-basketball/team/roster/_/id/2509 and 59 more rosters
