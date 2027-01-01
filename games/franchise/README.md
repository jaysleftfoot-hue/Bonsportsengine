# BON SPORTS Franchise: baseball, football and basketball

Five franchises you can play for as many years as you like: pro and college baseball, pro and college football, and pro basketball.
Every game is simmed. There is no 3D viewer yet; that comes later.

Start it with `Play.cmd`, pick a game and a team. It saves by itself after every step, and "Save and leave" (the round button at
the top right) goes back to the first screen. Space plays the next game, Esc stops a long sim. Older saves keep working.

## Good to know
- **Baseball ratings** are the ones of MLB The Show: contact and power against right- and left-handers, plate vision, discipline,
  clutch, fielding, reaction, arm, running and bunting for hitters, blocking and pop time for catchers, and H/9, K/9, BB/9, HR/9,
  clutch, velocity, control, break and stamina for pitchers. A player's card has them all under "All ratings".
  Older baseball franchises are changed over when you open them; everybody keeps his overall.
- **Playbooks** (football, Team > Playbook): every pro team has its own, college has 80. Each has 200 to 300 plays.
- **Teams**: 32 in pro football, 30 in pro baseball and pro basketball, 158 in college football (138 BonsterBowlSeries and
  20 Bonster Champion Series) and 304 in college baseball.
- **Schedules** follow the rules of the real leagues, the basketball cup in the season included.
- **Recruits** show four key stats as letters and how fast they develop: Normal, Impact, Star or Elite. Scouting makes both clearer.
  A gem is Impact or better, a bust is Impact at most. Overall and the true tier show once he is on your team.
- **Awards** are under League > Awards: the race now, the best team of the year and past winners.
- **The minor leagues** of pro baseball have a page group of their own (Farm): six teams for every club in 14 leagues, from
  Triple-A to the Dominican league, with their games, numbers and champions. You call up, send down, skip levels, keep the
  40-man list, claim players on waivers, sign teenagers abroad and hold the Rule 5 draft, or leave all that to your assistant.
- **Contracts** in pro baseball (Moves > Contracts) go by time in the big leagues: the lowest pay for three years, arbitration up
  to six, then free agency. You meet halfway, go to a hearing, sign somebody for longer or let him go. A qualifying offer
  brings an extra draft pick when he leaves, and costs his new club one.
- **The draft** of pro baseball is in July, during the break (Moves > The draft). The season stops for it, your picks can play
  the same day, and next year's class is on the draft board right after. The order comes from last season, with a lottery.
- **The draft show** (pro games): Commissioner Bon reads every pick you want to see on a 3D stage. In baseball the player walks
  out in his new jersey; in football and basketball he is shown on the big screen. "3D stage" in the draft room turns it off.
- **Second positions** in baseball: some players can also play elsewhere, shortstops and center fielders most often. They lose
  little there. The lineup page also has a 3D depth chart.
- **The look of pro baseball** is that of a console game of around 2010: `looks/baseball_pro.gd`, `pages/pro_baseball.gd`, and
  the shapes in `ui/steel.gd`, which the draft show uses as well.
- **Draft classes**: export one in a college game (League > Draft class, or signing day), import it in the pro game (Scouting).
  They are plain text files in the folder the button opens, so you can write your own.

## Where things are
- `core/` the leagues, the games and the calendar. `ball_sim.gd` plays baseball, `grid_sim.gd` football, `hoop_sim.gd` basketball,
  `playbook.gd` holds the plays, `calendar.gd` makes the schedules, `season.gd` runs the year: games, injuries, trades, signings,
  playoffs, awards, the summer. `world.gd` makes a new league, `keeper.gd` saves and loads, `draft_class.gd` reads and writes classes.
  `farm.gd` plays the minor leagues and teaches the young ones, `farm_rules.gd` has the 40-man list, options, waivers and Rule 5,
  `pay_rules.gd` arbitration, longer contracts and qualifying offers.
  `ballplayer.gd` has the baseball ratings, what each counts at every position and the kinds of players.
- `ui/` the looks, badges, portraits, buttons and lists
- `pages/` the pages: `shared.gd`, `baseball.gd`, `football.gd`, `basketball.gd`, `book_pages.gd`, `class_pages.gd`, `award_pages.gd`,
  and `office.gd` for the first screen, playoffs and summer
- `art/` portraits and full-size players. The `_tint` picture says where the team's colors go, so any team can wear them.
- `data/farm_baseball.json` the minor leagues and their teams
- `data/clubs.json` every team's name and two colors, `data/names.json` the player names. Change them there and everything follows
  in the next franchise you start.
- `sounds/` what a watched baseball game sounds like, with `CREDITS.txt`; `tools/cut_sounds.js` cut them, `watch/ball_sound.gd` says
  when they are heard

## Checks
All with `Godot --headless --path . --script res://tests/<file> -- <words>`. An edition is baseball_pro, baseball_college, football_pro,
football_college or basketball_pro.
- `season_tests.gd -- all 5 1` plays five years of every game and compares the numbers with real life
- `play_tests.gd -- football_pro` plays like a person and presses every button (`0/2` and `1/2` share the work)
- `worth_tests.gd -- football` shows which ratings win games
- `spread.gd` shows how baseball ratings are spread, `cards.gd -- <folder> baseball_pro` takes pictures of player cards
- `schedule_tests.gd -- baseball_pro 10` checks ten schedules against the real rules
- `farm_tests.gd -- rules` checks the minor leagues, `farm_tests.gd -- years 10` how their players turn out over ten years
- `books_tests.gd -- pro` compares the playbooks
- `tier_tests.gd -- football_college` checks key stats, tiers, gems, busts and awards
- `class_tests.gd -- football` takes a draft class from college to the pros
- `level_tests.gd -- baseball_college 6` checks that players don't get better and better over the years
- `coach_tests.gd -- baseball_pro 3` checks the coaches: skill trees, hiring, wages and what they change
- `slow_tests.gd -- baseball_college` times every page
- `old_save_tests.gd -- user://franchises/<file>` opens an older save and plays on
- `recruit_tests.gd` checks that working the recruiting board pays
- `fielder_tests.gd -- 300 tell` measures what all nine in the field do on that many balls in play: who waits, covers, backs up,
  cuts off a throw or holds the ball too long; `tell` names the plays
- `sound_tests.gd` checks the sounds of watched baseball: files, credits, loudness, wood and metal, and silence when off
- pictures of every page: `Godot --path . --script res://tests/shots.gd -- <folder> <edition>`

## Mods

Leagues, rosters and logos of your own go into `mods`, in the folder of the game. **Mods and rosters** on the first screen opens it, imports players from a spreadsheet and makes a template. The README in there says how a mod is made. `mod_tests -- <edition>` checks it.
