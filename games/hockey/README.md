# Bon Sports: Pro Hockey Manager

An unlicensed, easily customizable hockey general manager sim with a 3D match engine. Built with Godot 4.8.

## Make your own league

A league is a folder with a `league.json` file. Copy `leagues/default` into either place, rename it and edit it:

- `leagues/` in this project, for leagues that ship with the game
- the folder opened by **Open mods folder** under **Mods and rosters** on the main menu, for player-made leagues

It then shows up in the league list under **New league**. If something is wrong with the file, that screen says what.

**Teams:** list at least 2. Each needs a unique `id`, plus `city`, `name`, `conference`, `division`, and `primary` and `secondary` colors.

**Players:** rosters are filled with generated players. To add your own, give a team a `players` list. Only `position` (C, LW, RW, LD, RD or G) is required. Other positions he knows come after it, such as `"LW/C"` or `"RD/LD"`. Plain `D` also works, and then the game picks his side:

```json
"players": [
	{
		"first_name": "Sam", "last_name": "Rivers", "position": "C", "age": 24, "number": 19,
		"potential": 92, "salary": 9500000, "contract_years": 5,
		"ratings": { "offensive_iq": 93, "defensive_iq": 76, "shooting": 88, "playmaking": 91, "agility": 90, "physical": 70, "defending": 66, "faceoffs": 80, "wrist_power": 95, "deking": 96 }
	}
]
```

A skater has eight main ratings, each the average of its parts (see [Ratings](#ratings)). Give the main ones, single parts, or both: a part you give is kept, and the rest is filled in around it. Files with the older ratings (`skating`, `shooting`, `passing`, `puck_handling`, `checking`, `defense`, `faceoffs` and so on) still work, and those players keep their overalls.

Goalies use the ratings `goalie_iq`, `reflexes`, `positioning`, `butterfly`, `stand_up`, `rebounds` and `durability`; goalie IQ counts most. Main ratings you leave out are set to 60, except for the two IQs, and `goalie_iq`, `butterfly` and `stand_up` for goalies: those are worked out from the others.

`shoots` is `"L"` or `"R"`: the side a skater shoots from. For a goalie it is the hand that holds the stick, so the usual goalie, who catches left, is `"R"`. Leave it out and one is chosen. A team can also have a `reserves` list, written the same way, for players who are not on the active roster.

Hockey sense goes in `sense`, next to `ratings`: `anticipation`, `decisions` and `composure` for skaters, and `reads`, `posts`, `judgment` and `nerve` for goalies. Each is a number from 20 to 99, where 70 is a usual regular. What you leave out is made up to fit his age, ratings and style.

Traits go in `skills`. So far there is one, for forwards: `net_front_hands`, `"yes"` or `"no"`.

**Rules:** season length, periods, overtime, shootout, points, salary cap, roster size and everything in the table below are under `rules`. Anything left out uses the defaults in `core/league_loader.gd`.

| Rule | Default | What it does |
| --- | --- | --- |
| `salary_cap` | 90000000 | 0 means no cap |
| `salary_cap_growth` | 0 | Percent the cap rises each year |
| `roster_max`, `reserve_max` | 23, 27 | Most players on the active roster and in the reserves |
| `max_contract_years`, `entry_contract_years` | 7, 3 | Longest contract, and the length of a drafted player's first one |
| `free_agency_days` | 10 | Days between re-signing and training camp |
| `playoffs` | true | false gives the title to whoever finishes first |
| `playoff_teams` | 0 | 0 picks a sensible number for the size of the league |
| `playoff_best_of` | 7 | An odd number, or a list with one for each round, such as `[3, 5, 7]` |
| `championship_name` | "championship" | What the winners win |
| `award_names` | {} | New names for the awards, using the names in `core/awards.gd` |
| `draft_rounds` | 7 | 0 means no draft |
| `scouting_points` | 400 | What there is to spend on prospects every week. Your scouts bring more on top. 0 means nobody finds out anything |
| `draft_lottery_teams` | -1 | How many teams are in the lottery. -1 is everyone who missed the playoffs, 0 is no lottery |
| `future_pick_years` | 2 | How many years ahead picks can be traded |
| `trade_deadline` | 0.75 | Share of the season after which trading stops |
| `trade_difficulty` | 1.0 | Higher makes other teams ask for more |
| `trade_activity` | 1.0 | How often other teams trade and make offers. 0 is never |
| `injuries` | 1.0 | How often players get hurt. 0 is never |
| `penalties` | 1.0 | How often penalties are called. 0 is never |
| `fighting` | 1.0 | How often players fight. 0 is never |
| `personalities` | 1.0 | How much players' characters matter for contracts and for growing up. 0 is not at all, 2 is the most |
| `dekes` | 1.0 | How often players take each other on one against one, up to 3. 0 is never |
| `goalie_impact` | 1.0 | How far a goalie's ratings move the score. 0 makes them all alike, 2 doubles the difference. At 1, five points of overall are worth about 0.007 of save percentage and three wins in 82 games |
| `goalie_fatigue` | 1.0 | How much a goalie suffers from playing two days in a row, or from more than six starts without a night off. 0 is never |
| `backup_starts` | 0.3 | About how often the backup goalie starts in the regular season. A good backup plays more than a poor one, and coaches use him when the starter is tired |
| `coach_impact` | 1.0 | How much the skills of coaches and assistants do. 0 turns the skill tree off, 2 doubles it |
| `pro_scouting_points` | 300 | What your pro scouts can spend on opponents every week. 0 means everybody knows everything about every team |
| `owner_can_fire` | true | Whether the owner can let you go |
| `out_of_position` | 1 | How much playing away from his own position costs a player: 0 turns it off, 2 doubles it |
| `shooting_hand_matters` | true | Whether the side a player is on makes a difference |
| `system_fit` | true | Whether a player's style has to suit the systems his team plays |
| `computer_loans` | true | Whether computer teams send prospects on loan too. The user can change it in the settings |
| `off_wing`, `off_side_defense` | see below | How much it matters |

**Shooting hand:** a winger or defenseman whose shot doesn't suit his side is a little better at shooting and a little worse at passing and defending. The numbers are percentages and can be changed:

```json
"off_wing": { "shooting": 4, "passing": -3, "defending": -3 },
"off_side_defense": { "shooting": 2, "passing": -3, "defending": -3 }
```

**Names:** `names.json` holds the first and last names for generated players, in `first` and `last`, and a list for each country in `countries`. It is optional.

Changes to a pack apply to new leagues, not to saved ones.

**Scouting:** put up to 35 prospects on your board in the Draft tab and give each up to 100 points a week. A prospect is fully scouted at 400. His ratings show up one by one, as grades, the one for his potential gets more reliable, and at the end you learn whether he is a gem, a bust or about what people think. Points you don't plan are spread out by your scouts, who get much less out of them. The numbers are at the top of `core/scouting.gd`.

**Amateur scouts:** four scouts work for you, each with a level, a home region and a kind of player he knows best. Send them to regions on the Scouting screen. Where nobody is, reports come in slowly. A better scout brings more points (one a week for each of his levels), his reports come in faster, and they are closer to the truth from the first one on. A report has parts: a first look at 25%, how far away he is at 50%, his character and a player he is like at 75%, and gem or bust at 100%. Six prospects a year can come for a private workout, which takes away much of the doubt about them. The numbers are at the top of `core/amateur_scouts.gd`.

**Scout skills:** scouts have levels from 1 to 50 like coaches, and a skill tree of their own on the Scouting screen, under Scout skills. Most start around level 15. They learn from every week on the road, full reports, the gems and busts they call, the players you draft because of them, and those of them who make it. Every level brings two skill points, and three from level 26 on. You decide what they go to, or leave it to them. There are seven kinds of scouts; the War room has to be earned first. The tree is in the pack, in `scout_skills.json`, in the same form as the coaches' one. Its `about` says what each effect does. Some count for all your prospects (points, places on the board, workouts, pro scouting) and some only for those the scout watches himself (speed and accuracy).

**Pro scouts** watch the other teams. At 25% you know their systems, at 50% their special teams, strengths and weaknesses, at 75% every rating of their players and what to do about the best ones, and at 100% how to beat them. Your coach can only prepare for what they have found out, and a well scouted opponent is easier to play. Points you don't plan go to your next opponents. What is known about a team fades over the weeks, because teams change. The numbers and the advice are in `core/pro_scouting.gd`.

**Potential:** the game shows it as a grade from A+ to F, never as a number. It is what your scouts expect, and even with a fully scouted player they can be off by a grade or two; a question mark means they have seen little of him. Only a pack or a roster file sets the real number (`potential`). An exported roster file holds the scouts' guess. The grades are in `core/potential_grade.gd`.

**Goalies in the draft** are few, about one pick in ten, and seldom go in the first round. Nobody looks like a star at 18: their grades are no better than those of skaters picked near them. They grow slowly and can surprise until they are 26, so a few late picks become starters and most early ones don't. The numbers are `GOALIE_GAP` in `core/draft.gd` and `GOALIE_SURPRISES` in `core/development.gd`.

**The draft in 3D:** "Next pick" makes one pick, "My next pick" goes on until it's your turn. With "3D draft" on, Commissioner Bon reads the picks on a stage and the player walks out in his new jersey. Turn it on or off on the Draft page or in the settings. The stage is `stage/draft_show.gd`. Bon and the walk (`bon.scn`, `walk.res`) are recorded from the franchise games with their `tests/record_bon.gd`.

**Generational talents:** at least once in seven drafts there is a player everybody has been waiting for, marked with a gold star. He can play in the league at 18 and becomes one of the best there are. How often he comes and how good he is stands at the top of `core/generational.gd`.

### How good the teams are

`"team_levels"` at the top level of league.json says how many teams start at each level. The made-up players are dealt out to match, and other teams get the good ones in every new league:

```json
"team_levels": { "contender": 8, "middle": 12, "needs_help": 6, "dumpster_fire": 6 }
```

- `contender`: strong now, with little cap space.
- `needs_help`: weak, but with cap space and prospects.
- `dumpster_fire`: hard mode. Weak, with bad contracts, a buyout to pay and few prospects.

The numbers are scaled if the league has more or fewer teams. Give a team its own `"level"` to keep it at one. Teams with their own players keep them and get no level. Leave out `"team_levels"` to make all teams about equal.

A team can bring its own coach in `league.json`: `"coach": { "name": "Dale Moreau", "age": 54, "level": 31 }`. Only the name is needed. `"tactics"`, `"teaching"` and `"motivation"` (40 to 99) say what he is better or worse at than his level. Teams without one get a made-up coach.

### Coaches and their skills

Every team has a head coach and two assistants. How good a coach is shows in his level, from 1 to 50. An average head coach is level 25, and 50 is for the Hall of Fame. They learn from games, from the playoffs and from young players who get better, and every level brings two skill points, and three from level 26 on. The first levels come quickly. From 15 on each one takes longer, and from 25 on ordinary games teach little: what counts is winning in the playoffs, titles and doing better than expected. You spend the points of your head coach on the Coaches screen, or let him decide. There are eight kinds of coaches with four skills each, and every skill has three steps, for 2, 4 and 6 points. Spring coach and Builder have to be earned first, and opening one costs 5 points. Who masters a skill of his main kind also gets what that kind is known for. Assistants use the same tree but always choose for themselves. Three quarters of what they know in the kinds their job is about reach the team, and a third of the rest. Between seasons you can hire other assistants. When a head coach leaves, an assistant often takes over.

The tree is in the pack, in `coach_skills.json`. It is the one all BonSports games use (`engine/bse/coaching`). Each of its `kinds` has a list of `skills`, and each skill has a `name`, `words` and `gives` (what every step adds). `needs` closes a kind until a coach has done something, and `perk` is what the kind is known for. A pack only has to list the kinds it changes or adds. Files from before there were kinds, with `branches` and `costs`, still work. A pack without the file uses the usual one. If something is wrong with it, the console says what and the rest still works.

A team's overall compares it with the rest of its league: the best quarter gets 87 to 90, the middle 80 to 86, the next 73 to 79 and the worst up to 72.

## What sets players apart

Every player has three things besides his ratings:

- **Looks:** skin tone (1 is the lightest, 10 the darkest), one of 20 faces, hair, beard, scars, height and weight. Beards grow during the playoffs.
- **Gear:** helmet, visor or cage, gloves, laces, stick, tape and so on, and a mask, cage and pads for goalies.
- **Tendencies:** how he likes to play, from 0 to 100, with 50 in the middle. They change what he does in a game, and every one has a price. Together with his ratings they give his style, such as "Sniper" or "Stay-at-home defenseman".

Looks and gear are only for show. Looks are drawn apart from ratings and tendencies, so appearance never says anything about how good a player is or how he plays, and a check in `tests/player_tests.gd` keeps it that way.

| Tendency | For | Near 0 | Near 100 |
| --- | --- | --- | --- |
| `shoot` | skaters | Looks for a teammate: more assists | Shoots whenever he can: more shots and goals |
| `net` | skaters | Shoots from further out | Lives in front of the net: fewer shots, but better ones, and more hits taken |
| `power` | skaters | Quick release, hard to block | Winds up: harder to stop, but blocked and missed more |
| `risk` | skaters | The simple play | More entries and chances, more giveaways |
| `join` | defensemen | Stays home | Joins the rush: more points, more chances against |
| `forecheck` | forwards | Waits and saves his legs | Goes deep: wins more pucks, but tires and leaves room |
| `physical` | skaters | Steals pucks with his stick | Hits everything, steals less |
| `discipline` | skaters | Hard to get past, and often in the box | Rarely in the box, but gives opponents room |
| `fight` | skaters | Never | Often |
| `block` | skaters | Gives the goalie a clear view | Blocks shots, and hides others from the goalie |
| `streaky` | everyone | The same every night | Great nights and poor ones. A goalie's hot and cold spells last for weeks |
| `challenge` | goalies | Deep: better in close, on rebounds and against teams that pass well | Comes out: better on long shots |
| `smother` | goalies | Keeps play going: more rebounds, few faceoffs beside him | Freezes the puck: fewer rebounds, many faceoffs beside him |
| `play_puck` | goalies | Stays in net: no mistakes, but dump-ins work against him | Stops dump-ins and helps the breakout, and now and then gives a goal away |

To set them for a player in `league.json`, add any of these. Whatever you leave out is made up. Wrong values are explained on the New league screen:

```json
"looks": { "skin": 4, "hair_style": "side part", "hair": "red", "beard": "full beard", "height": 191, "weight": 95 },
"gear": { "visor": "smoke", "laces": "yellow", "blade_tape": "toe" },
"tendencies": { "shoot": 85, "net": 30 }
```

**The odds** for made-up players are in `leagues/default/players.json`, which lists every option. Copy it into your own pack and keep only what you want to change. Most numbers are weights: 20 comes up twice as often as 10, and 0 never. An `average` and `spread` make most players land near the average. `from_ratings` is how much a tendency follows from what a player is good at, and 0 makes it pure chance. Each entry under `people` lists faces, hair and eyes that go with a range of skin tones, and its `weight` says how common it is.

**Personalities:** every player has seven hidden traits: drive, ambition, loyalty, money, leadership, cool and spotlight. How often each comes up is under `personality` in `players.json`. The types, jokes and reasons people read are in `personality.json`; without one a pack uses the default. A player in `league.json` can have his own, such as `"personality": { "drive": 90, "loyalty": 20 }`, from 0 to 100. The rest is made up.

**Newspaper:** after each of your games the local paper prints a page about it, with an article written from what happened, the box score and the standings, and a weekly edition covers the league. Find them under Newspaper. Settings decides whether the paper opens after games, and `"newspaper": false` in the rules of a league turns it off.

**Speed** is `skating` in files, and **Acceleration** is how quickly a skater gets there. Stamina is not in files as a rating: it comes from his age, skating and style unless you give it.

**Stamina** is how slowly a skater tires, how fast he recovers and how long his shifts can be. **Stick Checking** is how well he takes the puck away with his stick. Neither is part of his overall. Puck handling against Stick Checking decides whether a carrier beats his man, is held up, is stripped, or draws a penalty. The numbers are in `core/stamina.gd`, `sim/shifts.gd` and `sim/puck_battle.gd`.

Making new ones from code: `PlayerRandomizer.randomize_players(players, ["looks", "gear"], league.odds, ["height", "weight"])` changes one player, a team or a league, and leaves the last list alone.

## The other leagues

Around the main league are a farm league, two leagues for young Americans, three for young Canadians, and two in each of eight countries abroad: one for professionals and one for juniors. Players come from there, are drafted from there and can go back there.

- Every main league team has a **farm team**. Its reserves play there from the age of 20. Younger ones stay in junior, college or abroad.
- Players can also be sent **on loan** to a club in another league, from the Farm page or their own page. They stay in your reserves, can go once a season, can be brought back any day, and are back when the season ends. Who takes them depends on the league's `ages`, `level`, `kind` and `imports`, so leagues in a pack work without anything extra.
- The **draft class** is made of the 18-year-olds who play in these leagues, with their real numbers.
- Players who are 20 or older and belong to nobody can be signed from any professional league, from their own page.
- Everyone has a country and a hometown. If a country has no league, its players go to the closest country that has one.
- Playing a lot, at a level that tests them, helps young players develop.

These games are simulated lightly and can't be watched.

All of it can be changed in a `world` folder inside your league pack. Use the one in `leagues/default/world` as an example. What you leave out comes from there.

**`world/leagues/`** has one file for each league. A file with the name of one of the game's own leagues replaces it, a new name adds a league, and `{ "skip": true }` leaves one out.

| Setting | What it is |
| --- | --- |
| `name` | The league's name. Needed |
| `kind` | `farm`, `top` (professionals), `junior`, `college` or `school`. Needed |
| `country`, or a list in `countries` | Whose players are at home here, by their code in `countries.json`. Needed |
| `regions` | Only for people from these parts of the country |
| `ages` | The youngest and the oldest, such as `[15, 20]`. Needed |
| `level` | The usual overall of a player. Needed |
| `games`, `playoff_teams`, `best_of` | 40, 4 and 5 when left out |
| `imports` | The largest share of players from elsewhere, from 0 to 1. 0.25 when left out |
| `trophy`, `about`, `sponsors` | Texts |
| `teams` | At least two. Each needs an `id` (unique in the league), a `city` and a `name`. `school`, `primary`, `secondary`, `arena`, `about`, `slogan`, `mascot` and `sponsor` are optional |

In the farm league, `"parent": "HFX"` makes a team the farm team of the main league team with that id. Teams without a parent are spares. They go to main league teams that have none, and if there aren't enough, farm teams are made up. So a pack with other teams, or any number of them, works without a `world` folder.

**`world/countries.json`** says how many of the best players each country produces (`share`, compared with the others), where it is (`position`, latitude and longitude, used for the closest league), its `cities`, and which list in `names.json` it uses (`names`, its own code when left out). Countries in your file are added to the game's own.

**`world/settings.json`** has the rest:

| Setting | Default | What it does |
| --- | --- | --- |
| `enabled` | true | false leaves out everything here |
| `default_leagues` | true | false leaves out the game's own leagues, so that only yours are there |
| `team_size` | 13 F, 7 D, 2 G | Players on each team |
| `youngest` | 15 | The age at which players first appear |
| `farm_age` | 20 | The age from which reserves play for the farm team |
| `sign_age` | 20 | The age from which players can be signed without a draft |
| `ice_time_matters` | 1.0 | How much ice time and level help or hurt development. 0 is not at all |
| `free_agents_from_abroad` | 6 | How many try the free agent market each summer, for 16 main league teams |
| `history_years` | 8 | How many past winners are kept |
| `farm_names`, `farm_blurbs` | | For made-up farm teams. `{parent}` is the main league team's name |

If something is wrong with a file, the New league screen says which file and what.

## Mods

Press **Open mods folder** under **Mods and rosters** on the main menu (or in Settings) and drop a mod in: either a single league `.json` file, or a folder with a `league.json` inside (plus, if you like, `names.json`, `players.json` and a `graphics` folder with one folder per team id). It shows up as "Mod: ..." in the New league list. The folder is `mods`, in the game's own folder, and holds a README for players. Mods only make new leagues; saved leagues and the built-in league are untouched. A mod's file can also be read by Settings > Import custom roster.

To test a mod's scoring: `godot --headless --path . --script res://tools/sim_report.gd -- 4 res://mods/my_mod`.

## Import rosters from a spreadsheet

**Mods and rosters** on the main menu, and **Settings** in the GM's office, have **Import custom roster**. It reads a `.csv` file, which any spreadsheet can save, or a `.json` file with players written as above. You see what was found before anything changes. Then start a new league with the players, or replace the rosters in the league you're playing. Replacing is possible from free agency until opening day, and saves a backup first.

**Export current rosters** and **Save a template** write files that can be changed and imported again. The first row holds the column names, in any order:

```
team,squad,name,position,shoots_catches,age,number,overall,salary,contract_years
HFX,active,Sam Rivers,C,L,24,19,84,"$6,500,000",4
HFX,reserves,Al Berg,G,L,20,35,62,900k,3
```

- Only `team`, `position` and a name (`name`, or `first_name` and `last_name`) are needed.
- `team` can be the id, the name or the city. Teams that aren't recognized can be matched by hand.
- `shoots_catches` is L, R, Left or Right: how a skater shoots, or the hand a goalie catches with.
- Give main ratings (`shooting`, `agility` and so on), single parts (`deking`, `wrist_power`), or `overall` to set them all.
- Hockey sense has columns that start with `sense_`, such as `sense_anticipation` or `sense_posts`. Empty ones are made up.
- Traits have columns that start with `skill_`, such as `skill_net_front_hands`.
- Rows with mistakes are listed by number. Empty places are filled with made-up players.

## Jerseys and sponsors

Two optional settings in `league.json`:

- `"jersey"` on a team: `"band"`, `"stripes"` or `"shoulders"`. Teams without one are given a style.
- `"sponsors"` at the top level: the companies on the rink boards. A plain name is enough, such as `["Joe's Pizza", "City Bank"]`, or describe one:

```json
{"name": "JOE'S PIZZA", "kind": "food", "color": "#a3161f", "ink": "#ffffff", "accent": "#f2b01e",
 "lines": ["HOT. MOSTLY ROUND."], "rival": "BIG PINE PIZZA", "jabs": ["PINE BELONGS IN FORESTS."]}
```

Every game shows one of the `"lines"`. Two companies that name each other as `"rival"` advertise on either side of centre ice, and may use their `"jabs"` instead. `"ink"` is the color of the name and `"accent"` that of the slogan.

## TV networks

Every watched game is on one of the TV networks in `networks.json` in the league pack, such as `leagues/my_league/networks.json`, and each has its own score graphic. The easiest start is a copy of `leagues/default/networks.json`. Without that file, the game's own networks are used: FAUX, XYZ, CSB and NBD for regional games, YAPN and BOOM for prime time, and BonSportsNetwork for the playoffs.

```json
{"prime_time_per_week": 4,
 "networks": [
  {"id": "lake", "name": "Lake TV", "short": "LAKE", "slogan": "Water you watching?", "role": "regional",
   "design": "pill", "teams": ["HFX", "TOR"],
   "colors": {"main": "#0b3d6e", "dark": "#081a2c", "accent": "#f2b01e", "ink": "#ffffff"}}
 ]}
```

| Setting | What it does |
| --- | --- |
| `"role"` | `"regional"`, `"prime_time"` or `"playoffs"`. A role that no network has is filled by the game's own networks. Only the first playoff network is used |
| `"design"` | The score graphic: `wedge`, `pill`, `tiles`, `ribbon`, `stack`, `ring`, `bsn_slate`, `bsn_rail`, `bsn_crest` or `bsn_crown`. A playoff network can have a list, from the first round to the final |
| `"lower_third"` | The graphic near the bottom with goals, penalties and players, with the same names as `"design"`. Leave it out for the one that goes with the score graphic. A list goes along with the list of score graphics |
| `"lower_third_colors"` | Colors for it that differ from `"colors"`, by the same names |
| `"teams"` | Whose home games a regional network shows. Teams that nobody lists are shared out evenly |
| `"mark"` | A logo drawn by the game: `faux`, `xyz`, `csb`, `nbd`, `yapn`, `boom` or `bsn`. Leave it out to show the short name |
| `"short"`, `"slogan"` | The name on the score graphic when there is no logo, up to about five letters, and the line shown in the opening of a match |
| `"colors"` | `main` is behind the logo, `dark` is the background, and `accent` and `ink` are for writing |
| `"event"`, `"final"` | What a playoff network calls the playoffs and the last round |

Only the id, name and role are needed. To use your own logo, put a picture called `<id>.png` in a `networks` folder next to the team graphics, or in `graphics/networks` inside the pack.

The playoffs and the final each have their own art on the ice, with the words from "event" and "final". To use your own, put `ice_playoffs.png` and `ice_final.png` in the same folder: 11 wide by 8 high, such as 1408 by 1024, on a clear background. `ice_playoffs_middle.png` and `ice_final_middle.png` replace the round picture at centre ice, which has the home team's logo on the cup.

A home team is always on the same regional network. Each week, `"prime_time_per_week"` games go to prime time: good teams that are close in the standings, and division rivals. A league with fewer than four playoff rounds skips the first graphics, so the final always gets the last one. The networks change nothing about the games. Mistakes in the file are reported when you start a league.

## Team graphics

Every team's look can be replaced with your own picture files, with no code or rebuilding. Open **Settings** and press **Team graphics**. A folder opens with one folder per team, instructions and painting templates. Put any of these in a team's folder:

| File | What it replaces |
| --- | --- |
| `logo.png` | Jersey front, shoulders, mask, centre ice and menus |
| `shoulder.png` | Just the shoulder logo |
| `jersey_home.png`, `jersey_away.png` | The whole jersey, painted over `jersey_template.png` |
| `mask.png` | The goalie mask, painted over `mask_template.png` |
| `ice.png` | Centre ice |
| `font.ttf` or `font.otf` | Names and numbers |
| `settings.json` | Number colors, and turning the front or shoulder logo off |

Pictures can be PNG, WebP or JPG. Clear areas of a jersey or mask show the game's own design. Wide pictures in the `ads` folder replace the sponsor names on the boards. Anything missing or unreadable falls back to the game's own design. Changes show up the next time you watch a game.

To include graphics in a league you share, put them in a `graphics` folder inside the league pack, such as `leagues/my_league/graphics/HFX/logo.png`. Only share pictures you have the right to use.

After changing the jersey or mask model, redraw the templates with `godot --path . --script res://tools/make_templates.gd`.

## Arenas

There are twelve arenas: `bowl` (big modern bowl), `barn` (old brick hall), `octagon` (1970s concrete), `glasshouse` (glass end wall), `timber` (wooden mountain lodge), `community` (small-town rink), `saddle` (concrete with a dipping roof), `drum` (round big-city hall), `foundry` (old factory), `sails` (cloth roof on masts), `theatre` (black box with neon) and `stack` (four steep decks). Pick one for a team in `league.json` with `"arena": "barn"`. Teams without one share the twelve evenly.

Two teams in the same kind of arena still play in different places. Seats, walls, boards and flags follow the team's colors by themselves, a team hangs a banner for every championship it wins, and an interior block changes anything else:

```json
{ "id": "BOS", "arena": "barn",
  "interior": {
    "seats": [["secondary"], ["primary"], ["secondary"]],
    "mural": { "back": "primary", "words": "secondary" },
    "decor": { "style": "lanterns", "count": 21, "color": "secondary", "other": "primary" },
    "fans": { "wear": "primary", "other": "secondary", "share": 0.46 }
  } }
```

| Part | What it does |
|---|---|
| `seats` | Colors of each ring of seats, lowest first |
| `mural` | The painting on the walls: `walls` is `ends`, `far` or `all`, `show` is `both`, `name`, `crest` or `none`. `text` replaces the name |
| `decor` | What hangs from the roof: `pennants`, `lanterns`, `neon`, `drapes`, `streamers`, `sails` or `none` |
| `fans` | Which colors the home crowd wears, and how many of them do |

Anything from an arena file works here too, such as `wall`, `lights` or `tint`. The same settings can go in `arena.json` in the team's graphics folder, with `banner.png` and `wall.png` (four times as wide as it is high) for your own pictures.

Each arena is one file in `rink/arenas/`. The benches and penalty boxes (`rink/benches.gd`) are the same everywhere, in the teams' colours, and the first rows of seats make way for them. To make your own, put a file such as `my_barn.json` in an `arenas` folder next to the team graphics folders, and set `"arena": "my_barn"`. It only needs what you want to change:

```json
{ "base": "barn", "house_light": 0.6, "wall": { "color": "#5a6570" }, "outside": { "wall_color": "#5a6570" } }
```

Copy one of the twelve to see everything you can set. Colors are `primary`, `secondary`, `dark` or a color code. Numbers that would block the cameras are corrected, and anything wrong or missing falls back to the usual arena.

## City, weather and the opening shot

A match you watch opens outside the arena, with weather that suits the city and the date. A click or key skips it, and it never changes a result. You can turn it off in Settings, or put this in `settings.cfg` in the game's user data folder:

```ini
[match]
opening=false
```

Known cities get their own climate and scenery from `outside/places.json`. Any other city gets a mild climate with four seasons. A team can choose instead, in `league.json`:

```json
"climate": "prairie",
"scenery": "harbour"
```

- **Climates:** any city in the file, or `temperate`, `northern`, `prairie`, `arctic`, `coastal`, `lakeside`, `mountain`, `desert`, `mediterranean` or `subtropical`
- **Sceneries:** `city`, `harbour`, `old town`, `river city`, `seaport`, `lakefront`, `brew town`, `midwest`, `river bluffs`, `prairie`, `foothills`, `pine valley`, `northern inlet`, `palm bay`, `gulf plain`, `high desert` or `valley`

Both can also be your own settings on top of another, and single months can be changed:

```json
"climate": { "base": "coastal", "wind": 30, "months": { "1": { "high": -5, "low": -12, "snow_days": 14 } } },
"scenery": { "base": "harbour", "towers": 80, "trees": ["conifer", "birch"] }
```

The names of all settings are in `outside/places.json`. Mistakes are ignored.

## Replays

After a goal or a penalty, the match shows it again in slow motion. A goal gets two or three cameras, picked to suit how it was scored. A penalty gets one, on the two players. The match stands still meanwhile, so a replay never changes anything. Any key or click skips it.

Goals are shown at every speed, penalties at 1x and 2x. **Highlights**, next to the speed buttons, shows any of them again, during the match or after it. In Settings you can choose all replays, goals only or none. The list still fills up with none.

The colors are `replay_wipe`, `replay_tag` and `replay_panel` in `theme.json`. The wipe shows the network's logo. For your own picture, such as a league logo, put `replay.png` in the theme folder. The length, the speed and the cameras are at the top of `match/replay_angles.gd`.

## Menu themes

**Settings**, **Look**, **Theme** changes the whole look of the menus at once: panels, buttons, bars, fonts, backdrop and movement. Matches always have the graphics of the TV network.

| Theme | Folder in `ui/themes` | In a Roblox version |
| --- | --- | --- |
| Bon Sports, the usual look | none, it is in `ui/theme.json` | yes |
| Next Gen, a futuristic broadcast | `future` | yes |
| Old Time Hockey, an old game program | `vintage` | yes |
| Saturday Cartoon | `cartoon` | yes |
| Thunder Bay, for Tampa Bay fans | `tampa` | no |
| Windy City, for Chicago fans | `chicago` | no |

- A theme is a folder with `theme.json` (colors, fonts and the name), `look.gd` (the shapes), `backdrop.webp` and `fonts`. `ui/themes/menu_look.gd` explains what `look.gd` can change.
- For a new theme, copy a folder and add its name to `ORDER` in `menu_look.gd`. To leave a theme out, delete its folder.
- `"roblox": false` in `theme.json` marks the fan themes. `MenuLook.for_roblox()` lists the ones a Roblox version may have.
- The backdrops are drawn by `tools/theme_art`. Make them again with `godot --path . --script res://tools/make_theme_art.gd`.
- `tools/theme_shots.gd` takes pictures of the screens in every theme, looks for words that are cut off or hard to read, and measures how long a frame takes.
- In the themes, ordinary words must have a contrast of at least 7 against what they lie on, and colored words 5.5. `tests/theme_tests.gd` checks it.
- The fonts and who made them are in `ui/themes/CREDITS.md`.

## Change the colors of the menus

**Settings** has **Open theme folder**. It makes a `theme.json` there, which you can change in a text editor. Then press **Read the theme again**. Delete the file to get the usual colors back. To change the colors for everyone who gets your version of the game, edit `ui/theme.json` instead.

The file is a copy of the theme that is chosen when it is made. Your colors win over every theme. In a full copy, only the lines you changed count for the other themes.

| Name | What it colors |
| --- | --- |
| `background`, `panel`, `stripe`, `raised`, `line` | The tint over the arena behind the pages, the panels, every other row, buttons, and thin lines |
| `text`, `muted` | Writing, and quieter writing |
| `accent` | Chosen and main buttons, links and the keyboard outline |
| `go` | The button that goes on to the next step |
| `good`, `warning`, `bad` | Wins and room under the cap, things to look at, losses and injuries |
| `night` | Dark plates in a theme with light panels, such as the tiles of the teams |
| `team_bar` | true fills the bar at the top with your team's color, false keeps it plain |
| `ratings` | The color of a rating, starting from the number in `from` |

Names you leave out keep their usual color. If something is wrong with the file, Settings and the main menu say what. Colors that are hard to read are pointed out too. Your team's own colors come from the league pack, and are made lighter or darker where writing would be hard to read.

## Lines and tactics

Everything is picked by your coach until you change it, one thing at a time.

- **Chemistry** says how well linemates fit: a passer with a shooter, someone in front of the net, someone who wins pucks, a left and a right shot. Players who want the same thing get in each other's way. It grows with minutes together and half of it is lost every summer. Good lines instead of bad ones are worth about as much as one point of rating for everybody.
- **Line jobs:** scoring lines start in their end, checking lines in ours and against their best at home, and energy lines hit and tire.
- **Styles and systems.** Every skater has a style (sniper, grinder, stay-at-home defenseman and so on), and every system suits some styles and not others. A team in systems that suit its players plays a little better than its ratings. A team in the wrong systems plays far worse. The Tactics screen says how each choice fits your players before you pick it, the Lines screen which lines suit the plan, and a player's page where he fits. `systems.json` in a league pack says which styles suit which systems. After changing it, run `godot --headless --path . --script res://tools/system_fit_report.gd` and copy its `usual` and `level` numbers into the file, so league averages stay where they were.
- **Line changes** happen on the fly, a few players at a time. Bad ones leave a gap, and now and then too many men are on the ice.
- **Tactics** depend on your players and on the other team. A trap stops a team that carries the puck in, but not one that shoots it in and chases. A hard forecheck is for fast, physical teams. The Tactics screen shows what the next opponent usually does.
- Coaches who **change with the score** chase late when they are behind and protect a lead.

The numbers are at the top of `sim/lines.gd` and in `meet()` and the functions after it in `sim/tactics.gd`. The places on the ice are in `sim/systems.gd`.

## Upsets and difficulty

Any team can beat any other on a given night, and nobody is helped in secret: not the underdog, not a computer team, not you. How often upsets happen follows from the numbers at the top of `sim/game_sim.gd`, which were compared with five years of NHL betting lines and results. These matter most:

| Number | What it does |
| --- | --- |
| `goalie_impact` (rule) | How much the better goalie decides |
| `NIGHT`, `GOALIE_NIGHT` | How much better or worse than usual a player can be on one night. Higher means more upsets |
| `PUSH`, `PUSH_QUALITY` | How hard a team that is behind comes back. Higher means closer games |

A season is long enough for good decisions to show, so being a good GM pays slowly. These make it easier or harder:

| Setting | Where | What it does |
| --- | --- | --- |
| `trade_difficulty` | rule | How much more than fair value other teams want |
| `MARGIN` | `core/trades.gd` | The same, for every trade in every league |
| `TESTS_MARKET` | `core/contracts.gd` | How many players want to hear other offers when their contract ends |
| `BETTER_PLAYER` | `core/rosters.gd` | How quickly computer teams pick up a good free agent nobody has signed |

Computer teams follow the same rules as each other on every level: the same cap, roster limits, prices and trade values.

There are six levels, which you choose for a new league and can change in Settings: High School, Junior, College, Pro, All-Star and Bon Hall of Fame. Pro is the normal one. A level never changes a game on the ice. It changes how others deal with you, and the numbers are at the top of `core/difficulty.gd`, one for each level:

| Number | What it does |
| --- | --- |
| `TRADES`, `SALARIES` | What other GMs and players ask of you, against what they ask of anyone else |
| `WARY` | On All-Star and Hall of Fame, how much more other GMs want for each trade you made lately. It wears off |
| `WINNERS_PAY` | On the same two, how much more players ask of you after you finished near the top |
| `OWNER` | How much a bad season costs you with the owner |
| `TRADE_BAR` | How exactly the bar on the Trades screen shows what the other team thinks. Where it says yes is right on every level |

Your assistant gets worse with every level, and is hardly any help on Hall of Fame. How often he is wrong and how much he overpays is at the top of `core/assistant.gd`.

## Hockey sense

Every skater has an `offensive_iq` for when his team has the puck and a `defensive_iq` for when it doesn't. Together they count for more of the overall than anything else, and in a game they decide as much as the best of his skills: how well his team gets out, sets up chances, covers and wins the puck back. They fade last, after the legs have gone.

Hockey sense is how that shows on the ice. For skaters it comes from the parts of the two IQs: decisions and anticipation. Where he goes without the puck is his whole defensive IQ if he is a defenseman, and his whole offensive IQ if he is a forward. Composure, how he holds up under pressure, is his own and **not part of the overall**. A goalie's sense, and everyone's composure, are all habit. Computer teams value habits less than they are worth, so they are something to look for.

| Skaters | |
| --- | --- |
| Anticipation | Gets to loose pucks and steps into passes. When he guesses wrong there is a rush the other way |
| Decisions | Better but fewer shots, and fewer giveaways, icings, offsides and careless penalties |
| Composure | Only matters late in close games and in overtime |

| Goalies | |
| --- | --- |
| Reads | Set before shots through traffic and passes across. No help on rebounds |
| Post play | Closes the short side, and knows when to leave the post |
| Decisions | Covers dangerous rebounds, which means more faceoffs beside him |
| Composure | The next few minutes after a goal, and late in close games |

**Positions** (`core/positions.gd`): defensemen are left or right ones, and about half the skaters know a second position. What it costs in rating points, on everything a player does:

| Where he plays | Points |
|---|---|
| His own position | 0 |
| A second position he knows | 1.5 |
| The other side (left or right) | 4 |
| A center on the wing | 5 |
| A wing at center | 8 |
| A forward on defense, or the other way round | 16 |

**Ice time** (Lines, then Ice time): minutes and shift lengths for every line and pair, or minutes for every player. A player's minutes become shifts of his own (`sim/own_shifts.gd`): he goes off when his shift is up, and whoever is furthest behind his minutes comes on.

**Watched games** are played by the live engine (`sim/live_game.gd`) as you watch, and the result counts. "Skip to end" plays the rest at once. The **Labels** button, or N, puts numbers, names, both or nothing above the players.

`defense` is how well a skater checks the man in front of him; his IQ decides where he is before there is a man to check. A goalie's `positioning` is his angle on a shooter he can see; his sense is being set in time and choosing well.

Who gets how much is under `sense` in `players.json`, and how it grows is at the top of `core/sense.gd`. What it does in a game is in `sim/hockey_sense.gd`, where `STRENGTH` turns all of it up or down. How it looks in the 3D match is in `sim/live_sense.gd`, with all its numbers at the top: which pass or shot a skater picks, where he goes without the puck and which man he takes. It only chooses, and makes nobody faster or stronger. What he does alone against the goalie or two against one (go in, deke, shoot or pass across) is in `sim/live_rush.gd`.

## Ratings

Every skater has eight main ratings. Each is the average of its parts, and the parts are what counts in a game, so two players with the same overall can be very different. The overall comes from the main ratings, and the two IQs count most (`OVERALL_WEIGHTS` in `core/player.gd`).

| Main rating | Part | In files | What it does |
| --- | --- | --- | --- |
| Offensive IQ | Pass vision | `pass_vision` | Sees the open man. His team creates more. |
| Offensive IQ | Shot vision | `shot_vision` | Sees where the goalie leaves room. His chances are better. |
| Offensive IQ | Shot decisions | `shot_decisions` | Knows when to shoot and when to wait. Fewer shots into a defender, fewer pucks given away. |
| Offensive IQ | Positioning | `offensive_positioning` | Finds the open ice in front of the net, and is there for a pass. |
| Offensive IQ | Stick positioning | `offensive_stick` | Has his stick where the puck will be. Better on chances in close. |
| Defensive IQ | Takeaways | `takeaways` | Reads the play and steps in to take the puck. |
| Defensive IQ | Stick positioning | `defensive_stick` | Keeps his stick in the passing lane. |
| Defensive IQ | Pass vision | `defensive_pass_vision` | Sees the pass before it is made, so less gets through. |
| Defensive IQ | Positioning | `defensive_positioning` | Stands between his man and the net. |
| Defensive IQ | Gap control | `gap_control` | Stays close to the one who carries the puck in. Fewer get past him, and there are fewer rushes. |
| Shooting | Wrist power | `wrist_power` | How hard his wrist shot is. |
| Shooting | Wrist accuracy | `wrist_accuracy` | How well he picks his spots with a wrist shot. |
| Shooting | Slap power | `slap_power` | How hard his slap shot is. Matters most from the point. |
| Shooting | Slap accuracy | `slap_accuracy` | How often his slap shot goes where he wants it. Matters most from the point. |
| Shooting | Quick release | `quick_release` | Gets the shot away before a defender or the goalie is ready. |
| Playmaking | Pass accuracy | `pass_accuracy` | Puts his passes on the stick. |
| Playmaking | Pass power | `pass_power` | Passes hard enough to get through, up the ice and across. |
| Playmaking | Deking | `deking` | Beats a defender one against one. |
| Playmaking | Puck control | `puck_control` | Catches hard passes and seldom fumbles. |
| Playmaking | Puck protection | `puck_protection` | Keeps his body between the puck and the defender, and draws penalties. |
| Agility | Speed | `skating` | How fast he gets. |
| Agility | Acceleration | `acceleration` | How quickly he gets up to speed. |
| Agility | Stamina | `stamina` | How slowly he tires, how fast he recovers on the bench and how long his shifts can be. |
| Agility | Edge work | `edge_work` | Turns, cuts and stops. Harder to catch with the puck and to lose without it. |
| Physical | Strength | `strength` | Wins battles along the boards and holds his place in front of the net. |
| Physical | Toughness | `toughness` | Plays through hits and small injuries, and drops the gloves more often. |
| Physical | Balance | `balance` | Stays on his feet and keeps the puck when he is hit. |
| Physical | Durability | `durability` | How seldom he gets hurt and how soon he is back. It doesn't count towards his overall. |
| Defense | Checking accuracy | `checking_accuracy` | Hits cleanly: more hits that land and fewer penalties. |
| Defense | Checking power | `checking_power` | Hits that win the puck back. |
| Defense | Stick checking | `stick_checking` | Takes the puck off a carrier with his stick. |
| Defense | Shot blocking | `shot_blocking` | Gets in the lane when the shot comes. |
| Faceoffs | Faceoffs | `faceoffs` | How often he wins the draw. |

Durability is shown with the physical ratings but counts for nothing in the overall. Goalies have it too.

The list and how old players are split is in `core/skills.gd`. What each part does in a game is in `sim/skill_effects.gd`.

**Net-front hands** is a trait: some forwards have it, more of them among those who play in front of the net. They get to more tips and rebounds and finish more of them. The odds are under `skills` in `players.json`.

### Grades for prospects

Until a team has drafted him, nobody has the numbers of a young player. His overall and ratings are grades from A+ to F next to other prospects, where a C is usual. A grade can be a step or two off until your scouts have seen enough of him, and on draft day you get the numbers. The scale is at the top of `core/prospect_grade.gd`.

## Saved leagues

The main menu shows **Continue** for the league saved last, with its team, record and date, and **Load** for all of them. Every league keeps its own file in `user://saves`, so a new league never writes over an old one. `user://saves/cards` holds a small card for each with what the menu shows. Cards can be deleted, and are made again from the save. Backups from before an import are in the list too, and playing one makes a new save.

## Sandbox mode

A new league can be made with sandbox mode. It lets you change everything: players with their looks, ratings, contracts and stats, what is normally hidden about them (potential, scouting errors, character, tendencies and special traits), teams, coaches, scouts and the rules. **Quick move** sends players between two teams, or to and from the free agents, one or many at once, and takes moves back. All of it is on the **Sandbox** screen next to Home, which only such leagues have. Sandbox mode can't be turned on or off later. Players in the other leagues can't be changed there.

What can be changed is in `core/sandbox.gd` and moving players is in `core/sandbox_moves.gd`. The page comes from the engine, and `ui/tabs/sandbox_tab.gd` gives it the look of this game.

## The trade bar

The bar on the Trades screen shows what the other team gets against what it wants, and the line is where it says yes. Both come from `Trades.answer()`, which is also what **Propose trade** asks, so they can't disagree. It goes by what every scout in the league thinks a player can become, never by the truth. The five small bars beside a piece are its value to that team in wide steps. Up to Pro the bar is exact to 5 or 10%, and the team says why it wants more. On All-Star the steps are 25% and on Hall of Fame 50%, with the reason only after you propose, so you have to know the players yourself.

## Keys in the menus

| Key | What it does |
| --- | --- |
| Space | The Continue button |
| Alt + Left, Alt + Right, or the side buttons of a mouse | Back and forward |
| Ctrl + F | Search players, teams and screens |
| Ctrl + S | Save |
| Esc | Leave a player, a game report, Settings, Load or a new league |
| Tab, arrows, Enter | Move around. In a table, go up from the first row to pick a heading to sort by |

## How the code is organized

| Folder | What it does |
| --- | --- |
| `core/world/` | The other leagues. `world.gd` keeps track of who plays where, `world_year.gd` moves everyone between two seasons and makes the draft class, `world_league.gd` plays the games, `people.gd` picks countries, hometowns and names, and `world_loader.gd` reads the files |
| `core/` | League data and the GM side. `season_cycle.gd` runs the year; rosters, contracts, trades, draft, playoffs, development, injuries, awards, the owner and roster files each have their own file |
| `sim/` | `game_sim.gd` decides games, play by play; `lines.gd` is who plays with whom: chemistry, line jobs and special teams units; `tactics.gd` is what a coach can choose, what it does and how computer coaches choose; `live_game.gd` plays the watched games, moment by moment, within what `puck_motion.gd`, `skating.gd` and `contact.gd` say a puck, a skater and two colliding bodies can do; `live_director.gd` shows it to the 3D match, and `match_director.gd` is what the 3D match can ask for; `systems.gd` holds the places of the special teams; `hockey_sense.gd` is what hockey sense does to a play, and `live_sense.gd` what it does in a watched game, with `live_rush.gd` for breakaways and two on ones; `sim_math.gd` holds shared formulas and `handedness.gd` is what the shooting hand does |
| `match/` | Draws a match in 3D, with the scoreboard and speed controls. `body_motion.gd` adds lean and balance to the animations; `net_motion.gd`, `ice_spray.gd` and `puck_view.gd` are the goal nets, the snow and the puck, and `post_hug.gd` puts a goalie against his post. The TV score graphics are in `match/scorebugs/`: `scorebug.gd` is what they share, and each design has its own file. The graphics with goals, penalties and players are in `match/lower_thirds/` in the same way: `tv_facts.gd` is what they say and `tv_desk.gd` when they come up |
| `rink/` | The 3D arena: ice, boards, team benches, penalty boxes, stands, crowd and lights, with one file per arena in `arenas/` |
| `outside/` | The opening shot: arena exteriors, cities, climates and weather |
| `assets/hockey/pro/players/` | The skater and goalie models, ten heads, and the face pictures in `faces/` |
| `tools/players/` | Blender scripts that build those models and their animations |
| `ui/` | Main menu, new league (`start_screen.gd`), settings and the GM's office. `ui_kit.gd` is the look, with every kind of button, and `palette.gd` reads the colors. `stat_table.gd` is the table used everywhere. The screens are in `ui/tabs/` and small parts, such as meters, charts and the team pictures on top of a page, in `ui/parts/`. `portraits.gd` takes the pictures of players and `backdrop.gd` shows the arena behind the pages |
| `leagues/` | League packs |
| `tests/` | Automated checks |

To add a screen to the office, make a script that extends `HubTab` in `ui/tabs/` and add a line to `SCREENS` in `ui/hub_screen.gd`. It then shows up in the strip of screens at the top and in the search.

`core/` and `sim/` don't depend on the screens. Watched and simulated games both end in a `GameResult`.

To run the checks: `godot --headless --path . --script res://tests/run_tests.gd`. The same command runs the other scripts in `tests/`:

- `franchise_tests.gd`: ten seasons with 2, 5, 16 and 32 teams, saves, trades and contracts. Add `-- 32` for one size, or `-- year` for everything but those.
- `roster_tests.gd`: lines, roster moves, import and export
- `world_tests.gd`: farm teams, countries, call-ups, the leagues around the main one, old saves and packs with mistakes
- `handedness_tests.gd`: shooting hands, and that they give nobody a free advantage
- `engine_tests.gd`: the play-by-play adds up, talent, goalies and tactics matter the right amount, tired goalies are rested, and recording a game never changes it
- `strategy_tests.gd`: line chemistry, special teams units and tactics do what they say, each has a price, none is best for everyone. Add `-- lines`, `units`, `plans`, `tactics` or `matchups` for one part.
- `iq_tests.gd`: offensive and defensive IQ count most in the overall, are filled in for older saves without changing it, and win as many games as passing and defending
- `loan_tests.gd`: sending players to other leagues, who takes them, getting them back, saves
- `personality_tests.gd`: characters stay the same through saves and trades, contracts and mentors do what they say, and nobody gains by moving players around
- `shift_tests.gd`: line changes are gradual, stamina matters, and too many men are called now and then. Add `-- stamina`, `changes`, `calls`, `effects` or `rules` for one part
- `fit_tests.gd`: the wrong systems sink a good team while the right ones only help a little. Add `-- table`, `sizes`, `styles`, `coaches`, `off` or `same` for one part
- `deke_tests.gd`: Stick Checking and one-on-one battles. Add `-- data`, `sim` or `players` for one part
- `stick_tests.gd`: lost and broken sticks, and fetching a new one at the bench. Add `-- rare`, `view` or `games` for one part
- `ice_time_tests.gd`: minutes for lines and for every player are saved and kept to in both engines, and positions cost what they say. Add `-- data`, `positions`, `quick` or `live` for one part
- `period_tests.gd`: the "Sim period" button stops at the horn and changes nothing about the result
- `player_tests.gd`: looks, gear and tendencies are made, saved, imported and exported correctly, appearance has nothing to do with ability, equally good players play differently, and every kind of goalie is worth the same at the same overall
- `staff_tests.gd`: the skill trees, assistants and both kinds of scouts. Add `-- years` to see how coaches grow, `-- scouts` for the scouts, or `-- worth 12000 offense` to measure what a branch is worth
- `sandbox_tests.gd`: sandbox mode stays on and is saved, every field takes what is put in, moves are taken back exactly, and a season still runs after many changes. `sandbox_shots.gd` takes pictures of every page
- `level_tests.gd`: new leagues have the right number of teams at each level, and the levels really differ
- `upset_tests.gd`: underdogs win about as often as in the real NHL, seasons are as close, and a GM who knows what he is doing beats one who doesn't. Add `-- games`, `seasons` or `managers` for one part. `gm_career.gd` holds the simulated GMs.
- `difficulty_tests.gd`: every level asks what it says, success makes the top two harder, and the assistant gets worse with each
- `skill_tests.gd`: the eight ratings and their parts are split, saved, loaded and shown, prospects have grades, and each part does in a game what it says. Add `-- data`, `screens`, `league`, or `one` to `four` for a quarter of the parts in games
- `sense_tests.gd`: hockey sense is saved and loaded, does what it says without deciding games, and goalies fit the post
- `live_penalty_tests.gd`: penalties in the live engine, from the foul to full strength again. Add a part such as `-- shapes` to run only that
- `gear_tests.gd`: goalie gear has real sizes on small and large goalies, and stays out of the ice
- `motion_tests.gd`: a puck and a skater move the way real ones can
- `line_tests.gd`: offsides, icings and pucks out of play happen as often as in real games
- `official_tests.gd`: referees and linesmen change nothing about a game, skate believably, stay out of the way and are there for every puck drop. Add `-- same`, `skating` or `view` for one part.
- `lower_third_tests.gd`: the networks' graphics with names fit every team, stay readable and clear of everything else, and change nothing about a game. Add `-- fit`, `places` or `files` for one part.
- `scorebug_tests.gd`: the TV networks, which game is on which, and their score graphics. Add `-- files`, `choice`, `playoffs`, `colors` or `states` for one part.

`tools/sim_report.gd` plays whole seasons and compares them with ten real ones. Run it the same way after changing the engine.

## Changing the player models

The models are built by script, so you can change shapes in `tools/players/body.py` (the goalie's pads and blocker are in `goalie_gear.py` and the catching glove in `trapper.py`, skates in `skate.py` and sticks in `stick.py`, all in `tools/players/`, with their artwork in `match/skates_sticks.gdshaderinc`) and poses in `tools/players/rig.py` (falls in `falls.py`, goalies at the post in `posts.py`) and faces in `tools/players/heads.py`, then rebuild them with Blender 5.3:

`blender-launcher --background --factory-startup --python tools/players/build_players.py`

Add `-- heads` to rebuild only the heads and hair, which takes about a minute.

The officials' model is built the same way by `tools/players/build_official.py`.

Faces come from the [MakeHuman](https://static.makehumancommunity.org) base model, whose shapes and pictures are CC0 (free for any use, including games you sell). The parts used are kept in `tools/players/makehuman/` with their licence. `heads.glb` holds one head, the middle of all faces, and how each face, feature and expression differs from it. `SHAPES` in `heads.py` lists the features: change their strengths there, or how far players go in `FEATURES`, `DETAILS` and `EXPRESSIONS` in `match/player_looks.gd`. To add a face, add a line to `HEADS` in `heads.py`, raise the limit of `face` in `core/player_randomizer.gd` and give it a weight in `players.json`. Hairstyles, beards, skin tones and hair colors are listed at the top of `match/player_looks.gd`. Buzz cuts and curls are thin layers over the skin, drawn by `match/fuzz.gdshader`. Beards are small cards with hairs on them, made by `tools/players/beards.py` and drawn by `match/beard.gdshader`; stubble is drawn on the skin itself, by `match/skin.gdshader`. `BEARDS` in `match/player_looks.gd` says how thick the stubble of each kind of beard is, and `WHISKERS` how long and full its hair is: to make a kind shorter, lower its second number (1.0 is the full length). Where each kind grows is in `match/hairline.gdshaderinc`.

The leather, nylon, mesh, plastic and rubber on the gear are CC0 pictures from [ambientCG](https://ambientcg.com) (Leather025, Fabric081A, Fabric070, Plastic013B and Rubber004), packed by `tools/players/materials.py`. Which part uses which is set by `MADE_OF` in `match/skater_figure.gd`, and stitching is drawn by `match/gear.gdshader`.

Goalie mask artwork is drawn by `match/mask.gdshader`; each goalie gets one of four designs in their team's colors.

Team colors, stripes, names and numbers are added in the game by `match/skater_figure.gd`, so one model works for every team.

## Pictures and writing in the menus

Everything is made from the game itself, so team graphics and custom leagues show up in the menus too:

- **Players** are photographed off screen, a few each frame, using the 3D models in the team's jersey. Until a picture is ready there is an outline.
- **Arenas** are pictures in `ui/backdrops/`. After changing an arena, take them again with `godot --path . --script res://tools/make_backdrops.gd`.
- **Team crests** are drawn by `ui/icons.gd` for teams without a `logo.png`.

The font is [Barlow](https://github.com/jpt/barlow) by Jeremy Tribby, under the SIL Open Font License, which allows using it in games you sell. The licence is in `ui/fonts/OFL.txt` and has to stay with the fonts. Letters it doesn't have come from the font Godot brings. To use your own, put `text`, `bold`, `label`, `heading` or `title` as `.ttf` or `.otf` in a `fonts` folder next to your `theme.json`.

**Reduce motion** in Settings makes pages, bars and pictures appear at once.

## Exporting

When exporting the game, add `*.json` to the export preset's non-resource file filter so the league packs and `ui/theme.json` are included.

## Not built yet

- Team budgets, tickets and staff
- Wraparounds and shots from behind the goal line
- In-game league editor
- Right-handed shooters in the 3D view, facial expressions and body checks
