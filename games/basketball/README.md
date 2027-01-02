# BonSports College Basketball GM

Run a made-up college basketball program: recruit, coach, survive the transfer portal and win Bon May Madness.
Built with Godot 4.8. All schools, players, brands and channels are invented.

## Play

Open the folder in Godot 4.8 and press F5. Choose a school, then use the gold button at the top right to move on.

A year: preseason, 30 games from December 27, conference tournaments, Bon May Madness (64 teams, the last four from The Bubble),
players leaving, the transfer portal, summer. The champion gets the Golden Ladder. Every May 9 has Bon's Birthday Game.

To see your next game in 3D, press Watch in the top bar or on the home page. Its result counts. Keys: Space pauses, 1 to 5 set the
speed from 1x to 16x, and Skip to end plays the rest at once.

## Where things are

| Folder | What |
|---|---|
| `leagues/default` | Schools, names, brands, networks, looks: all plain json |
| `core` | League, teams, players, the calendar, and `court_desk.gd`, which tells the shared recruiting (`bse/recruiting`) about basketball |
| `sim` | The game, possession by possession |
| `live` | The 3D game you watch: ball, bodies, decisions, rules, figures, camera, sound |
| `ui` | Menus |
| `court` | Court, baskets, ball, gyms, scoreboards |
| `players` | 3D players, uniforms, hair, accessories |
| `tv` | Score bugs and network logos |
| `tools/players` | Builds the 3D players in Blender |
| `tests` | Tests, measuring and pictures |

## Make it yours

Everything is under "Mods and rosters", on the start screen and in the settings: choose a league, import players from a spreadsheet
or a .json file, export them, save a template, and give schools their own logos. An import is shown first, and changes nothing until you say so.

For a league of your own, copy `leagues/default` into its own folder in the mods folder and change what you like. Files you leave out come
from the default league. A single `.json` file works too. The README in the mods folder lists the rules and their limits.

- `league.json`: conferences, schools, colors, sponsors.
- `brands.json`: the apparel companies, their logos and shoes. Each school has one, and wears only its shoes.
- `players.json`: how common each hairstyle, beard and accessory is.
- `names.json`, `personality.json`, `networks.json`: names, characters, channels.

## Tests

```
godot --headless --path . --import
godot --headless --path . --script res://tests/test_league.gd
```

The others are `test_sim`, `test_season`, `test_players`, `test_court`, `test_menus`, `test_mods` and `test_live`. Each ends with `ALL PASSED`. `test_live` is long: `-- play`, `-- joints`, `-- throws`, `-- cores` or `-- watch` runs one part of it, so that the parts can run side by side.
How players run, slide, dribble, shoot and lay the ball up comes from `live/motion.json`, made from recordings of real players; `mocap/make_motion/README.md` says how.
`tests/measure.gd` plays seasons and prints the averages. `tests/measure_live.gd` does the same for the 3D game. `tests/measure_frame.gd` measures the milliseconds a frame takes.
`tests/film_dribble.gd` films one player alone who dribbles or shoots, and `tests/measure_joints.gd` measures how far every joint bends in a live game.

## Build the 3D players again

```
blender-launcher --background --factory-startup --python tools/players/build_players.py -- player heads
```

Then import the project again. See `PORTING.md` for what came from BonHockey and what is next, and `CREDITS.md` for the
things others made.
