BON SPORTS FRANCHISE: MODS

A mod is a folder in here with a league.json in it, or a single .json file. It shows up under "Mods and rosters"
on the first screen. Nothing in a mod is ever run as a program: it is only names, numbers and pictures.

league.json
  {
    "edition": "football_pro",
    "name": "My League",
    "clubs": [
      { "id": "MAD", "city": "Springfield", "name": "Tigers", "primary": "#101820", "secondary": "#f2a922" }
    ]
  }

  edition is one of: baseball_pro, football_pro, baseball_college, football_college, basketball_pro
  A mod for several games has one block for each instead: { "football_pro": { ... }, "baseball_pro": { ... } }

  Clubs whose id the game knows are changed, and all others stay as they are. TEAMS.txt in the graphics folder lists
  the ids. For ids of your own, list every club, with "group" and "division" as in the game's league.
  You can also set "short", "groups" (the names of the leagues or conferences), and "slogans" for conferences.
  A club can have "level", how strong it is from 50 to 98, and "state". In football it can have "book", the id of its playbook.

Players
  A club can have "players": a list of players with first_name, last_name, position and whatever else you know:
  also_plays (baseball, such as 2B/3B), number, age, height (such as 6'4), weight, overall, potential, salary, contract_years, hometown, state and "ratings".
  What you leave out is made up, and empty places on the roster are filled. "Save a template" shows every column.
  It is easier with a spreadsheet: use "Import a roster".

names.json, or "names" in league.json
  { "first": [ ... ], "last": [ ... ], "towns": [ ... ] } for the made-up players of your league.

coaches.json
  Changes the coaches and their skill trees. It is made like the game's own data/coaches_<sport>.json, and you only write what
  you want to change. A coach kind with an id the game knows replaces ours, and a new id is added. Jobs, tastes, natures and
  the wage list can be changed too.

farms.json (pro baseball)
  { "leagues": [ { "id": "INT", "name": "My Triple-A League" } ],
    "clubs": { "MAD": { "teams": [ { "city": "Des Moines", "state": "IA", "name": "Detasselers" } ] } } }
  Renames the minor leagues and the farm teams. The teams of a club stand in the order Triple-A, Double-A, High-A, Single-A.
  All names are in the game's own data/farm_baseball.json.

networks.json, or "networks" in league.json
  The TV networks. { "prime_time_per_week": 4, "networks": [ { "id": "abc", "name": "ABC Sports", "short": "ABC",
  "slogan": "Always on.", "role": "regional", "design": "pill",
  "colors": { "main": "#16191d", "dark": "#16191d", "accent": "#ffd21f", "ink": "#ffffff" } } ] }
  role is regional, prime_time or playoffs. Roles you leave out keep the game's networks.
  design is the score graphic: wedge, pill, tiles, ribbon, stack, ring, bsn_slate, bsn_rail, bsn_crest or bsn_crown.
  A playoff network can have a list of them, from the first round to the final, and names for the playoffs ("event")
  and the last round ("final"). A regional network can list whose games it shows, with "teams" (their ids) or in
  college "conferences" (their names). A picture graphics/networks/abc.png is its logo.
  A file for several games has one block for each, as in league.json.

Logos
  "Team logos" makes a folder for every team. Put a logo.png (or .webp or .jpg) in it.

Franchises you have started keep their teams and names, even when you take the mod away again.
