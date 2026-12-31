# BON SPORTS Franchise: baseball and football

Four franchises you can play for as many years as you like: pro baseball, college baseball, pro football and college football.
Every game is simmed. There is no 3D viewer yet; that comes later.

Start it with `Play.cmd`, pick a game and a team. It saves by itself after every step, and "Save and leave" (the round button at
the top right) goes back to the first screen. Space plays the next game, Esc stops a long sim.

- `core/` the leagues, the games and the calendar. `ball_sim.gd` plays baseball, `grid_sim.gd` football, `season.gd` runs the year:
  games, injuries, trades, signings, playoffs, the summer. `world.gd` makes a new league, `keeper.gd` saves and loads.
- `ui/` the two looks, badges, portraits, buttons and lists
- `pages/` the pages: `shared.gd`, `baseball.gd`, `football.gd`, and `office.gd` for the first screen, playoffs and summer
- `art/` portraits and full-size players. The `_tint` picture says where the team's colors go, so any team can wear them.
- `data/clubs.json` every team's name and two colors, `data/names.json` the player names. Change them there and everything follows
  in the next franchise you start.

Checks, all with `Godot --headless --path . --script res://tests/<file> -- <words>`:
- `season_tests.gd -- all 5 1` plays five years of all four games and compares the numbers with real life
- `play_tests.gd -- football_pro` plays like a person and presses every button (also baseball_pro, baseball_college, football_college)
- `worth_tests.gd -- football` shows which ratings win games. IQ has to come out on top.
- `recruit_tests.gd` checks that working the recruiting board pays
- pictures of every page: `Godot --path . --script res://tests/shots.gd -- <folder> <edition>`
