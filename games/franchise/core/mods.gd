class_name Mods
extends RefCounted
## Leagues, rosters and logos that people bring themselves. Everything about a sport comes from Sport and clubs.json, so a
## new sport or edition can be modded as soon as it is in there. The files are read by BseMods and BseRosterFile.

const CLUBS := "res://data/clubs.json"
const EXTRA_KEYS: Array[String] = ["edition", "name", "short", "groups", "slogans", "clubs", "names", "networks"]
## Other names for positions. One that fits several goes to the one the team has fewest of.
const ALSO := {
	"baseball": {"SP": ["p", "pitcher", "starter"], "RP": ["reliever", "closer", "cl", "cp", "mr"], "C": ["ca"], "1B": ["if", "infield"], "2B": ["if", "infield"], "3B": ["if", "infield"], "SS": ["if", "infield"], "LF": ["of", "outfield"], "CF": ["of", "outfield"], "RF": ["of", "outfield"], "DH": ["ut", "utility"]},
	"football": {"HB": ["rb", "tb", "runningback"], "LT": ["t", "ot", "ol", "tackle"], "RT": ["t", "ot", "ol", "tackle"], "LG": ["g", "og", "ol", "guard"], "RG": ["g", "og", "ol", "guard"], "C": ["ol"], "LE": ["de", "edge", "dl"], "RE": ["de", "edge", "dl"], "DT": ["nt", "dl", "nosetackle"], "LOLB": ["olb", "sam"], "ROLB": ["olb", "will"], "MLB": ["ilb", "lb", "mike"], "CB": ["db"], "FS": ["s", "db", "safety"], "SS": ["s", "db", "safety"], "K": ["pk"]},
	"basketball": {"PG": ["g", "guard", "1"], "SG": ["g", "guard", "2"], "SF": ["f", "forward", "wing", "3"], "PF": ["f", "forward", "4"], "C": ["5", "big"]},
}
## What a letter in the potential column means.
const LETTERS := {"A+": 93, "A": 87, "A-": 82, "B+": 78, "B": 74, "B-": 70, "C+": 66, "C": 62, "C-": 58, "D": 53, "F": 47}
const HELP := """BON SPORTS FRANCHISE: MODS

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

  edition is one of: %s
  A mod for several games has one block for each instead: { "football_pro": { ... }, "baseball_pro": { ... } }

  Clubs whose id the game knows are changed, and all others stay as they are. TEAMS.txt in the graphics folder lists
  the ids. For ids of your own, list every club, with "group" and "division" as in the game's league.
  You can also set "short", "groups" (the names of the leagues or conferences), and "slogans" for conferences.
  A club can have "level", how strong it is from 50 to 98, and "state". In football it can have "book", the id of its playbook.

Players
  A club can have "players": a list of players with first_name, last_name, position and whatever else you know:
  number, age, height (such as 6'4), weight, overall, potential, salary, contract_years, hometown, state and "ratings".
  What you leave out is made up, and empty places on the roster are filled. "Save a template" shows every column.
  It is easier with a spreadsheet: use "Import a roster".

names.json, or "names" in league.json
  { "first": [ ... ], "last": [ ... ], "towns": [ ... ] } for the made-up players of your league.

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
"""
const LOGO_HELP := """TEAM LOGOS

Every team has a folder in here, named by its id. TEAMS.txt says which is which.
Put a picture called logo.png in it (.webp and .jpg work too). A square one with a see-through background looks best,
256 to 1024 pixels wide. Then press "Look again" on the "Mods and rosters" page, or start the game again.
"""

static var _usual := {}


static func usual() -> Dictionary:
	# Several leagues can be made at the same time, each on a thread of its own. They must not share a list.
	if OS.get_thread_caller_id() != OS.get_main_thread_id():
		return JSON.parse_string(FileAccess.get_file_as_string(CLUBS))
	if _usual.is_empty():
		_usual = JSON.parse_string(FileAccess.get_file_as_string(CLUBS))
	return _usual


static func help() -> String:
	return HELP % ", ".join(usual().keys())


## A league for an edition: { data, squads, names, notes, error }. Without a pack it is the game's own.
static func read(edition: String, pack := "") -> Dictionary:
	var made := {"data": (usual()[edition] as Dictionary).duplicate(true), "squads": {}, "names": {}, "notes": [], "error": ""}
	if pack == "":
		return made
	var found := BseMods.read_json(BseMods.main_file(pack))
	made["error"] = found["error"]
	if made["error"] != "":
		return made
	var block: Variant = _block(found["data"], edition)
	if not block is Dictionary:
		made["error"] = "This mod has nothing for this game."
		return made
	made["error"] = _merge(made["data"], block)
	if made["error"] == "":
		made["error"] = _read_names(made, pack, block)
	if made["error"] == "":
		made["error"] = Networks.problem_in(pack, edition, block, made["data"])
	if made["error"] != "":
		return made
	var with_players: Array = (block.get("clubs", []) as Array).filter(func(one: Dictionary) -> bool: return one.has("players") or one.has("reserves"))
	if not with_players.is_empty():
		var file := BseRosterFile.from_lists(with_players, form(edition))
		made["notes"] = file.problems
		made["squads"] = file.squads
	return made


static func _block(data: Dictionary, edition: String) -> Variant:
	if data.has(edition):
		return data[edition]
	return data if data.get("edition", "") == edition else null


## Which games a mod is for.
static func editions(pack: String) -> Array[String]:
	var found: Array[String] = []
	var data: Dictionary = BseMods.read_json(BseMods.main_file(pack))["data"]
	for edition: String in usual():
		if _block(data, edition) != null:
			found.append(edition)
	return found


## Every mod for an edition: { path, title, error, teams }. Files that can't be read, or that are for no game at all, are
## listed under every edition, so that nobody looks for them in vain.
static func list(edition: String) -> Array:
	var found: Array = []
	for pack in BseMods.find():
		var file := BseMods.read_json(BseMods.main_file(pack))
		var own := editions(pack)
		if file["error"] == "" and own.is_empty():
			file["error"] = "\"edition\" must be one of %s." % ", ".join(usual().keys())
		if file["error"] != "":
			found.append({"path": pack, "title": pack.get_file().get_basename(), "error": file["error"], "teams": 0, "players": 0, "notes": []})
		elif edition in own:
			var one := read(edition, pack)
			var many := 0
			for id: String in one["squads"]:
				many += one["squads"][id]["players"].size() + one["squads"][id]["reserves"].size()
			var block: Dictionary = _block(file["data"], edition)
			found.append({"path": pack, "title": str(block.get("name", file["data"].get("name", pack.get_file().get_basename()))), "error": one["error"], "teams": (block.get("clubs", []) as Array).size() if block.get("clubs", []) is Array else 0, "players": many, "notes": one["notes"]})
	return found


# Checking

static func _merge(data: Dictionary, block: Dictionary) -> String:
	for key: String in ["name", "short"]:
		if block.has(key):
			if not block[key] is String or (block[key] as String).strip_edges() == "":
				return "\"%s\" must be a word." % key
			data[key] = (block[key] as String).strip_edges().left(40)
	for key: String in ["groups", "slogans"]:
		if block.has(key):
			var many: int = data["groups"].size()
			if not block[key] is Array or block[key].size() != many or not block[key].all(func(one: Variant) -> bool: return one is String):
				return "\"%s\" must be a list of %d names." % [key, many]
			data[key] = block[key].map(func(one: String) -> String: return one.strip_edges().left(60))
	if not block.has("clubs"):
		return ""
	if not block["clubs"] is Array:
		return "\"clubs\" must be a list."
	var known := {}
	for one: Dictionary in data["clubs"]:
		known[one["id"]] = one
	var seen := {}
	var own := false
	for one: Variant in block["clubs"]:
		if not one is Dictionary or not one.get("id") is String:
			return "Every club needs an \"id\"."
		var id: String = one["id"]
		if not BseMods.is_safe(id) or id.length() > 12:
			return "\"%s\" can't be an id. Use up to 12 letters and numbers." % id.left(20)
		if seen.has(id):
			return "Two clubs have the id %s." % id
		seen[id] = true
		own = own or not known.has(id)
		var wrong := _club_problem(one, data["groups"].size())
		if wrong != "":
			return "%s: %s" % [id, wrong]
	if own:
		return _own_clubs(data, block["clubs"])
	for one: Dictionary in block["clubs"]:
		_take(known[one["id"]], one)
	return _shape_problem(data, usual_shape(data))


static func _club_problem(one: Dictionary, groups: int) -> String:
	for key: String in ["city", "name", "division", "state", "book"]:
		if one.has(key) and (not one[key] is String or (one[key] as String).length() > 40):
			return "\"%s\" must be a word of up to 40 letters." % key
	for key: String in ["city", "name"]:
		if one.has(key) and (one[key] as String).strip_edges() == "":
			return "\"%s\" is empty." % key
	for key: String in ["primary", "secondary"]:
		if one.has(key) and (not one[key] is String or not Color.html_is_valid(one[key])):
			return "\"%s\" must be a color like \"#0b2545\"." % key
	var wrong := BseMods.number_problem(one, "group", [0, groups - 1])
	return wrong if wrong != "" else BseMods.number_problem(one, "level", [50, 98])


## Copies what a mod says about a club, and nothing else.
static func _take(club: Dictionary, one: Dictionary) -> void:
	for key: String in ["city", "name", "division", "state", "book"]:
		if one.has(key):
			club[key] = (one[key] as String).strip_edges()
	for key: String in ["primary", "secondary"]:
		if one.has(key):
			club[key] = (one[key] as String).trim_prefix("#")
	for key: String in ["group", "level"]:
		if one.has(key):
			club[key] = one[key]


## A whole new list of clubs. The schedules need as many in every division as the game's own league has.
static func _own_clubs(data: Dictionary, clubs: Array) -> String:
	var shape := usual_shape(data)
	var made: Array = []
	for i in clubs.size():
		var one: Dictionary = clubs[i]
		for key: String in ["city", "name", "group", "primary", "secondary"]:
			if not one.has(key):
				return "%s needs \"%s\"." % [one["id"], key]
		var club := {"id": one["id"], "division": "", "state": "", "level": 74}
		_take(club, one)
		made.append(club)
	data["clubs"] = made
	return _shape_problem(data, shape)


static func usual_shape(data: Dictionary) -> Dictionary:
	var shape := {}
	for one: Dictionary in data["clubs"]:
		var key := "%d/%s" % [int(one["group"]), one["division"]]
		shape[key] = int(shape.get(key, 0)) + 1
	return shape


static func _shape_problem(data: Dictionary, wanted: Dictionary) -> String:
	var shape := usual_shape(data)
	for key: String in wanted.keys() + shape.keys():
		if shape.get(key, 0) != wanted.get(key, 0):
			var division := key.get_slice("/", 1)
			return "%s%s has %d clubs. It needs %d." % [data["groups"][int(key.get_slice("/", 0))], " " + division if division != "" else "", shape.get(key, 0), wanted.get(key, 0)]
	return ""


static func _read_names(made: Dictionary, pack: String, block: Dictionary) -> String:
	var names: Variant = block.get("names", {})
	if not BseMods.is_file(pack) and FileAccess.file_exists(pack.path_join("names.json")):
		var file := BseMods.read_json(pack.path_join("names.json"))
		if file["error"] != "":
			return file["error"]
		names = file["data"]
	if not names is Dictionary:
		return "\"names\" must hold lists called first, last and towns."
	for key: String in ["first", "last", "towns"]:
		if names.has(key):
			if not names[key] is Array or names[key].size() < 20 or not names[key].all(func(one: Variant) -> bool: return one is String and one.strip_edges() != ""):
				return "\"%s\" in the names must be a list of at least 20 names." % key
			made["names"][key] = names[key].map(func(one: String) -> String: return BseRosterFile.clean(one))
	return ""


# Players

static func form(edition: String) -> BseRosterForm:
	var sport := edition.get_slice("_", 0)
	var college := edition.ends_with("college")
	var made := BseRosterForm.new()
	for place: String in Sport.PLACES[sport]:
		var others: Array = [BseRosterForm.simplify(Sport.long_name(sport, place))]
		others.append_array(ALSO.get(sport, {}).get(place, []))
		made.positions[place] = others
		made.ratings_at[place] = Array(Sport.rating_names(sport, place))
		for name in Sport.rating_names(sport, place):
			made.ratings[name] = name
	if sport == Sport.BASEBALL:
		made.ratings_also = Ballplayer.ALSO
	elif sport == Sport.FOOTBALL:
		made.ratings_also = Gridder.ALSO
	made.columns.assign(["team", "squad", "first_name", "last_name", "position", "number", "age", "height", "weight", "throws", "bats", "year", "redshirt", "overall", "potential", "salary", "contract_years", "hometown", "state"] + (["stance", "glove", "delivery"] if sport == Sport.BASEBALL else []))
	for key: String in (["age", "contract_years"] if college else ["year", "redshirt"]) + ([] if sport == "baseball" else ["bats"]) + ([] if sport == "baseball" and not college else ["squad"]):
		made.columns.erase(key)
	if sport == Sport.BASEBALL:
		made.columns.insert(made.columns.find("position") + 1, "also_plays")
	made.also = {"also_plays": ["secondary", "secondaryposition", "secondarypositions", "secondpos", "otherpositions"], "throws": ["throws", "hand", "handed", "shoots", "arm"] if sport != "baseball" else ["throws", "hand", "t"], "bats": ["bats", "b", "hits"], "year": ["year", "class", "yr", "grade"], "redshirt": ["redshirt", "rs"]}
	made.numbers = {"number": [0, 99], "age": [15, 46], "height": [60, 92], "weight": [130, 420], "overall": [30, 99], "potential": [30, 99], "salary": [0, 100_000_000], "contract_years": [0, 10]}
	made.fractions = ["salary"]
	made.lengths = ["height"]
	made.grades = {"potential": LETTERS}
	made.choices = {"throws": {"R": ["right"], "L": ["left"]}, "bats": {"R": ["right"], "L": ["left"], "S": ["switch", "both", "b"]}}
	if college:
		made.choices["year"] = {"FR": ["freshman", "1", "rsfr", "frrs"], "SO": ["sophomore", "2", "rsso", "sors"], "JR": ["junior", "3", "rsjr", "jrrs"], "SR": ["senior", "4", "5", "rssr", "srrs", "gr", "graduate"]}
		made.choices["redshirt"] = {"yes": ["y", "true", "1", "x", "rs"], "no": ["n", "false", "0"]}
	made.words = ["hometown", "state"]
	if sport == Sport.BASEBALL:
		made.words.append("also_plays")
		made.words.append("stance")
		made.words.append("glove")
		made.words.append("delivery")
		made.also["stance"] = ["stance", "battingstance"]
		made.also["glove"] = ["glove"]
		made.also["delivery"] = ["delivery"]
	else:
		made.also.erase("also_plays")
	made.rating_limits = [25, 99]
	return made


## Puts the players of a file into their clubs. squads: club id -> { players, reserves }. In a franchise that is being played
## known players keep their history, and those who aren't in the file become free agents.
## Returns { player: what the file pays him }.
static func fill(w: World, squads: Dictionary, running := false) -> Dictionary:
	var paid := {}
	var rows: Array = []
	for id: String in squads:
		for row: Dictionary in squads[id]["players"] + squads[id]["reserves"]:
			rows.append({"team": id, "name": ("%s %s" % [row["first_name"], row["last_name"]]).strip_edges(), "position": row["position"], "height": row.get("height", 0)})
	var known: Array = []
	known.resize(rows.size())
	if running:
		var all := BseRosterKnown.new()
		for club in w.clubs:
			for man: Man in club.men + club.pool:
				all.add(man, club.id, man.full(), man.place, man.height)
		for man in w.free_agents:
			all.add(man, "", man.full(), man.place, man.height)
		known = all.find(rows)
	var at := 0
	var gone: Array[Man] = []
	var farms := w.sport == Sport.BASEBALL and not w.college
	for id: String in squads:
		var club := w.by_id(id)
		var old := known.slice(at, at + squads[id]["players"].size() + squads[id]["reserves"].size())
		at += old.size()
		if club == null or old.is_empty():
			continue
		var men: Array[Man] = []
		for row: Dictionary in squads[id]["players"]:
			men.append(_player(w, club, row, old.pop_front(), paid))
		var farm: Array[Man] = []
		for row: Dictionary in squads[id]["reserves"]:
			(farm if farms else men).append(_player(w, club, row, old.pop_front(), paid))
		gone.append_array(club.men)
		if men.is_empty():
			men = club.men.duplicate()
		if not farm.is_empty():
			gone.append_array(club.pool)
			club.pool = farm
		club.men = men
		_fit(w, club, farms)
	for club in w.clubs:
		for list: Array[Man] in [club.men, club.pool]:
			for man: Man in list.duplicate():
				if man.club != club:
					list.erase(man)
	for id: String in squads:
		var club := w.by_id(id)
		if club:
			for man in club.men:
				if man.number < 0:
					man.number = w.free_number(club, man)
	for club in w.clubs:
		if running:
			_complete(w, club)
		club.forget_orders()
		club.refresh()
		w._rate(club)
	if running:
		for man in gone:
			if man.club == null or not (man in man.club.men or man in man.club.pool):
				man.club = null
				if not w.college and not man in w.free_agents:
					man.pay = w._worth(man)
					man.years = 0
					man.note = "Just wants a chance"
					w.free_agents.append(man)
		w.free_agents.assign(w.free_agents.filter(func(man: Man) -> bool: return man.club == null))
		if not w.college:
			w.sort_market()
	return paid


## The same for a franchise that is being played, with the pay settled too.
static func fill_running(w: World, squads: Dictionary) -> void:
	pay(w, fill(w, squads, true))
	if w.college:
		w._tiers()
	# Games compare a player with the league as it is now.
	w.measure()
	w.rank_clubs()


## What will be different from the file, for people to read before they use it.
static func roster_notes(edition: String, squads: Dictionary, names: Array) -> Array[String]:
	var notes: Array[String] = []
	var places: Dictionary = Sport.PLACES[edition.get_slice("_", 0)]
	var kind := 1 if edition.ends_with("college") else 0
	var most := 0
	for place: String in places:
		most += int(places[place][kind])
	for team: Array in names:
		if not squads.has(team[0]):
			continue
		var called := "%s %s" % [team[1], team[2]]
		var men: Array = squads[team[0]]["players"]
		if men.size() > most:
			notes.append("%s: %d players, but only %d fit. The best ones stay." % [called, men.size(), most])
		var many := {}
		for one: Dictionary in men:
			many[one["position"]] = int(many.get(one["position"], 0)) + 1
		var missing := 0
		for place: String in places:
			missing += int(not many.has(place))
		if not men.is_empty() and (men.size() < most or missing > 0):
			notes.append("%s: %d players%s. Made-up players fill the empty places." % [called, men.size(), "" if missing == 0 else ", nobody at %d position%s" % [missing, "" if missing == 1 else "s"]])
	return notes


## No more men than allowed, and somebody at every position.
static func _fit(w: World, club: Club, farms: bool) -> void:
	var most := Season.limit(w)
	if club.men.size() > most:
		club.men.sort_custom(func(a: Man, b: Man) -> bool: return a.overall > b.overall)
		for man: Man in club.men.slice(most):
			if farms:
				club.pool.append(man)
			else:
				man.club = null
		club.men = club.men.slice(0, most)
	_complete(w, club)


static func _complete(w: World, club: Club) -> void:
	var places: Dictionary = Sport.PLACES[w.sport]
	var kind := 1 if w.college else 0
	var most := Season.limit(w)
	for depth in 12:
		for place: String in places:
			if depth >= int(places[place][kind]) or club.at(place).size() > depth:
				continue
			if club.men.size() >= most:
				if depth > 0:
					continue
				# Nobody at all there: the last man of the fullest position makes room.
				var full := ""
				var over := 0
				for other: String in places:
					var more := club.at(other).size() - int(places[other][kind])
					if more > over:
						over = more
						full = other
				if full == "":
					continue
				var out: Man = club.at(full)[-1]
				club.men.erase(out)
				out.club = null
			var man := w._man(place, clampf(w.rng.randfn(club.level * 0.42 + 42.0 - depth * 4.0, 3.5), 42, 90), club)
			man.number = -1
			club.men.append(man)
	_even(w, club)
	for man in club.men:
		if man.number < 0:
			man.number = w.free_number(club, man)


## Real rosters rarely have exactly what a team needs, such as two centers. Somebody who can do it plays there, so that the
## team can start at once. His ratings stay as they are.
static func _even(w: World, club: Club) -> void:
	var least := Season.fewest(w)
	var places: Array = Sport.PLACES[w.sport].keys()
	for place: String in least:
		while club.at(place).size() < least[place]:
			var best: Man = null
			var most := -INF
			for man in club.men:
				if man.place == place or Sport.kind(w.sport, man.place) != Sport.kind(w.sport, place) or club.at(man.place).size() <= int(least.get(man.place, 0)):
					continue
				var fits := -10.0 * absi(places.find(man.place) - places.find(place))
				if w.sport == Sport.BASKETBALL:
					fits += Hoops.overall_at(man, place)
				elif w.sport == Sport.BASEBALL:
					fits = man.ratings.get("Stamina", 0) if place == "SP" else -man.overall
				else:
					fits -= man.overall * 0.1
				if fits > most:
					most = fits
					best = man
			if best == null:
				break
			if w.sport == Sport.BASEBALL:
				best.also = Ballplayer.read_places(best.also + "," + best.place, place)
			best.place = place
			w.judge(best)
	if Season.trouble(w, club) != "":
		Season.tidy(w, club)


static func _player(w: World, club: Club, row: Dictionary, man: Man, paid: Dictionary) -> Man:
	var given: Dictionary = row["ratings"]
	var level := club.level * 0.42 + 42.0
	if row.has("overall"):
		level = row["overall"]
	elif not given.is_empty():
		level = 0.0
		for name: String in given:
			level += float(given[name]) / given.size()
	if man == null:
		man = w._man(row["position"], level, club)
		man.first = row["first_name"]
		man.last = row["last_name"]
	elif Sport.kind(w.sport, man.place) != Sport.kind(w.sport, row["position"]):
		man.ratings = {}
		man.place = row["position"]
		w._ratings(man, level if row.has("overall") or not given.is_empty() else float(man.overall))
	var before := man.overall
	var moved: bool = man.place != row["position"]
	man.place = row["position"]
	man.club = club
	man.number = row.get("number", -1)
	for pair: Array in [["age", "age"], ["height", "height"], ["weight", "weight"], ["throws", "hand"], ["bats", "bats"], ["hometown", "town"], ["state", "state"], ["contract_years", "years"]]:
		if row.has(pair[0]):
			man.set(pair[1], row[pair[0]])
	if w.college:
		if row.has("redshirt"):
			man.redshirt = row["redshirt"] == "yes"
		if row.has("year"):
			man.year = Man.CLASSES.find(row["year"])
			man.age = 18 + man.year + int(man.redshirt)
	if w.sport == Sport.BASEBALL:
		Ballplayer.complete(w, man)
		if row.has("also_plays"):
			man.also = Ballplayer.read_places(row["also_plays"], man.place)
		elif moved or man.hand == "L" and man.also != "":
			Ballplayer.learn_places(w.rng, man)
		if BatStance.good(str(row.get("stance", ""))):
			man.stance = row["stance"]
		if GloveStyle.good(str(row.get("glove", ""))):
			man.glove = row["glove"]
		if PitchStyle.good(str(row.get("delivery", ""))) and PitchStyle.pitches(man):
			man.delivery = row["delivery"]
	elif w.sport == Sport.FOOTBALL:
		Gridder.complete(w, man)
	man.ratings.merge(given, true)
	w.judge(man)
	if row.has("overall"):
		_settle(w, man, given, row["overall"])
	if row.has("potential"):
		man.ceiling = maxf(row["potential"], man.overall)
		man.doubt = 0.0
	else:
		man.ceiling = clampf(maxf(man.ceiling + man.overall - before, man.overall), man.overall, 99)
	if row.has("salary"):
		# Millions a year in the pros, thousands of sponsor money in college. A small number was already written that way.
		var money := float(row["salary"])
		if money >= 1000.0:
			money /= 1000.0 if w.college else 1_000_000.0
		man.pay = snappedf(money, 5.0 if w.college else 0.01)
		paid[man] = man.pay
	elif man.overall != before:
		man.pay = w._worth(man)
	return man


## Moves the ratings that the file doesn't give until the overall is the one it does give.
static func _settle(w: World, man: Man, fixed: Dictionary, wanted: int) -> void:
	for attempt in 40:
		var off := wanted - man.overall
		if off == 0 or fixed.size() >= man.ratings.size():
			return
		for name: String in man.ratings:
			if not fixed.has(name) and name != "Discipline":
				man.ratings[name] = clampi(man.ratings[name] + off, 25, 99)
		w.judge(man)


## The players keep the pay from their file, and a club that pays more than it may gets the money for it.
static func pay(w: World, paid: Dictionary) -> void:
	for man: Man in paid:
		man.pay = paid[man]
	if w.college:
		return
	for club in w.clubs:
		if club.payroll() > club.budget:
			club.budget = ceili(club.payroll() * 1.03)


## Why rosters can't be replaced right now, or "".
static func replace_problem(w: World) -> String:
	if w.phase == "camp" or w.phase == "season" and w.cursor == 0:
		return ""
	return "Rosters can be replaced in camp or before the first game of a season. You can start a new franchise with them at any time."


# Writing

static func export(w: World, path: String) -> Error:
	var rows: Array = []
	for club in w.clubs:
		for man in club.men:
			rows.append(_row(w, club, man, ""))
		for man in club.pool:
			rows.append(_row(w, club, man, "farm"))
	return BseRosterFile.write(path, form(w.edition()), rows)


static func _row(w: World, club: Club, man: Man, squad: String) -> Dictionary:
	# Potential is the letter the scouts give him, so that the file gives nothing away.
	return {"team": club.id, "squad": squad, "first_name": man.first, "last_name": man.last, "position": man.place, "also_plays": man.also.replace(", ", "/") if man.also != "" else "none", "number": man.number, "age": man.age, "height": man.height, "weight": man.weight, "throws": man.hand, "bats": man.bats, "year": Man.CLASSES[clampi(man.year, 0, 3)], "redshirt": "yes" if man.redshirt else "no", "overall": man.overall, "potential": man.potential, "salary": roundi(man.pay * (1000.0 if w.college else 1_000_000.0)), "contract_years": man.years, "hometown": man.town, "state": man.state, "stance": man.stance, "glove": man.glove, "delivery": man.delivery, "ratings": man.ratings}


## An example player for every position of the first club.
static func template(edition: String, path: String) -> Error:
	var sport := edition.get_slice("_", 0)
	var club: Dictionary = usual()[edition]["clubs"][0]
	var rows: Array = []
	for place: String in Sport.PLACES[sport]:
		var ratings := {}
		for name in Sport.rating_names(sport, place):
			ratings[name] = 70
		rows.append({"team": club["id"], "squad": "", "first_name": "Example", "last_name": Sport.long_name(sport, place), "position": place, "also_plays": {"SS": "2B/3B", "CF": "LF/RF"}.get(place, ""), "number": rows.size() + 1, "age": 25, "height": Sport.PLACES[sport][place][2], "weight": Sport.PLACES[sport][place][3], "throws": "R", "bats": "R", "year": "SO", "redshirt": "no", "overall": 70, "potential": "B", "salary": 50000 if edition.ends_with("college") else 2500000, "contract_years": 2, "hometown": "Madison", "state": "WI", "ratings": ratings})
	return BseRosterFile.write(path, form(edition), rows)


## [id, city, name] of every club, for finding the teams of a file.
static func teams(data: Dictionary) -> Array:
	return data["clubs"].map(func(one: Dictionary) -> Array: return [one["id"], one["city"], one["name"]])


static func logo(club: Club) -> Texture2D:
	return BseMods.picture(club.pack, club.id, "logo", club.home) if club.home != "" else null


static func logo_folder(edition: String, pack: String) -> String:
	return BseMods.prepare_pictures(pack, teams(read(edition, pack)["data"]).map(func(team: Array) -> Array: return [team[0], team[1] + " " + team[2]]), LOGO_HELP.replace("\n", "\r\n"), edition)
