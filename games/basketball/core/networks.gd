class_name Networks
extends RefCounted
## The TV networks that show a league's games, and which of them shows which game.
## They come from networks.json in the league pack. Each is a set of named values:
##   id, name, short, slogan
##   role      "regional", "prime_time" or "playoffs"
##   design    the score graphic, one of DESIGNS. A playoff network can have a list, one for every round of the playoffs
##   mark      the logo, one of MARKS, or nothing for the short name. A picture can replace it, see NetworkMark
##   colors    main (behind the mark), dark, accent and ink
##   conferences   whose games it shows, for regional networks. Conferences nobody lists are shared out evenly
##   event, final   what a playoff network calls the playoffs and the last game
## Nothing here uses the league's luck or changes the league.

const FILE := "networks.json"
const HOME := "res://leagues/default"
const ROLES: Array[String] = ["regional", "prime_time", "playoffs"]
const DESIGNS: Array[String] = ["wedge", "pill", "tiles", "ribbon", "stack", "ring", "bsn_slate", "bsn_rail", "bsn_crest", "bsn_crown"]
const MARKS: Array[String] = ["faux", "xyz", "csb", "nbd", "yapn", "boom", "bsn"]
const COLORS := {"main": "#1c2a44", "dark": "#0d1420", "accent": "#ffc629", "ink": "#ffffff"}
const PRIME_TIME_PER_WEEK := 6
const WEEK := 7
## Only used if even the game's own file can't be read.
const SPARE := {"id": "tv", "name": "Basketball TV", "short": "TV", "role": "regional", "design": "pill"}


# --- Reading the file ---

## What is wrong with a pack's networks, or "". No file is fine.
static func problem_in(pack: String, conferences: Array) -> String:
	var path := pack.path_join(FILE)
	if not FileAccess.file_exists(path):
		return ""
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		return "%s, line %d: %s" % [FILE, json.get_error_line() + 1, json.get_error_message()]
	var ids: Array[String] = []
	for entry: Dictionary in conferences:
		ids.append(str(entry["id"]))
	return problem(json.data, ids)


## What is wrong with the contents of networks.json, or "". Without `conferences`, any id is accepted.
static func problem(data: Variant, conferences: Array[String] = []) -> String:
	if not data is Dictionary or not (data as Dictionary).get("networks", []) is Array:
		return "networks.json needs a \"networks\" list."
	var weekly: Variant = data.get("prime_time_per_week", PRIME_TIME_PER_WEEK)
	if not (weekly is float or weekly is int) or weekly < 0 or weekly > 50:
		return "networks.json: \"prime_time_per_week\" must be a number from 0 to 50."
	var ids := {}
	var shown := {}
	var list: Array = data.get("networks", [])
	for i in list.size():
		if not list[i] is Dictionary:
			return "networks.json: network %d must be a set of named values." % (i + 1)
		var network: Dictionary = list[i]
		var id := str(network.get("id", ""))
		if not id.is_valid_filename():
			return "networks.json: network %d needs an \"id\" of plain letters." % (i + 1)
		var where := "networks.json, \"%s\": " % id
		if ids.has(id):
			return where + "two networks share this id."
		ids[id] = true
		var wrong := _entry_problem(network)
		if wrong != "":
			return where + wrong
		for entry: Variant in network.get("conferences", []):
			if not conferences.is_empty() and not str(entry) in conferences:
				return where + "no conference has the id \"%s\"." % entry
			if shown.has(str(entry)):
				return where + "%s is already on \"%s\"." % [entry, shown[str(entry)]]
			shown[str(entry)] = id
	return ""


static func _entry_problem(network: Dictionary) -> String:
	if str(network.get("name", "")).strip_edges() == "":
		return "it needs a \"name\"."
	if not str(network.get("role", "")) in ROLES:
		return "\"role\" must be regional, prime_time or playoffs."
	var designs: Array = _designs(network)
	if designs.is_empty():
		return "\"design\" can't be an empty list."
	for design: Variant in designs:
		if not str(design) in DESIGNS:
			return "there is no design called \"%s\". Use one of: %s." % [design, ", ".join(DESIGNS)]
	if network.has("mark") and not str(network["mark"]) in MARKS:
		return "there is no mark called \"%s\". Use one of: %s, or leave it out." % [network["mark"], ", ".join(MARKS)]
	if not network.get("colors", {}) is Dictionary:
		return "\"colors\" must be a set of named colors."
	for key: Variant in network.get("colors", {}):
		if not COLORS.has(key):
			return "\"colors\" can have main, dark, accent and ink, not \"%s\"." % key
		if not network["colors"][key] is String or not Color.html_is_valid(network["colors"][key]):
			return "color \"%s\" must be like \"#0b3d6e\"." % key
	if not network.get("conferences", []) is Array:
		return "\"conferences\" must be a list of conference ids."
	return ""


static func _designs(network: Dictionary) -> Array:
	var design: Variant = network.get("design", "pill")
	return design if design is Array else [design]


## Fills in what a network leaves out, and turns its colors into Colors.
static func complete(network: Dictionary) -> Dictionary:
	var done := network.duplicate(true)
	done["short"] = str(network.get("short", str(network["name"]).left(5))).to_upper()
	done["slogan"] = str(network.get("slogan", ""))
	done["mark"] = str(network.get("mark", ""))
	done["design"] = _designs(network)
	done["conferences"] = network.get("conferences", [])
	done["event"] = str(network.get("event", "Playoffs"))
	done["final"] = str(network.get("final", "Final"))
	done["pictures"] = []
	var colors := {}
	for key: String in COLORS:
		colors[key] = Color(str((network.get("colors", {}) as Dictionary).get(key, COLORS[key])))
	done["colors"] = colors
	return done


## A pack's networks by role, with the number of prime time games: { regional, prime_time, playoffs, per_week }.
## A role that the pack leaves out keeps the game's own networks.
static func read(pack: String) -> Dictionary:
	var found := {"regional": [], "prime_time": [], "playoffs": [], "per_week": PRIME_TIME_PER_WEEK}
	var counted := false
	for folder: String in [pack, HOME]:
		var path := folder.path_join(FILE)
		if not FileAccess.file_exists(path):
			continue
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		var wrong := problem(data)
		if wrong != "":
			push_warning("%s The game's own networks are used." % wrong)
			continue
		if not counted:
			found["per_week"] = int(data.get("prime_time_per_week", PRIME_TIME_PER_WEEK))
			counted = true
		for role in ROLES:
			if (found[role] as Array).is_empty():
				for entry: Dictionary in data.get("networks", []):
					if entry["role"] == role:
						var network := complete(entry)
						network["pictures"] = [pack.path_join("graphics/networks")]
						found[role].append(network)
	return found


# --- Who shows what ---

## Everything the TV graphics need to know about a game: { network, design }, and in tournaments also { round (its name),
## is_final, show (the name of the tournament), special (the name of a game that has one, such as Bon's Birthday Game) }.
static func plan(league: League, fixture: Fixture) -> Dictionary:
	var networks := read(league.pack)
	if fixture.kind == Fixture.Kind.TOURNAMENT and league.national:
		var network: Dictionary = networks["playoffs"][0] if networks["playoffs"] else complete(SPARE)
		var rounds: Array = league.national.round_names
		var index := maxi(rounds.find(fixture.title), 0)
		return {"network": network, "design": design_for_round(network["design"], index, rounds.size()), "round": fixture.title,
			"is_final": index == rounds.size() - 1, "show": league.playoffs_nickname(), "special": fixture.event,
			"region": region(league, fixture)}
	var own: Dictionary = regional(league.conferences, networks["regional"]).get(fixture.home.conference, complete(SPARE))
	if fixture.kind == Fixture.Kind.CONFERENCE_TOURNAMENT:
		var conference := league.conference(fixture.home.conference)
		return {"network": own, "design": own["design"][0], "round": fixture.title, "is_final": fixture.title == "Final", "show": "%s Tournament" % conference.get("short", conference["name"]), "special": ""}
	var network: Dictionary = prime_time(league, fixture.day / WEEK, networks).get(fixture, own)
	return {"network": network, "design": network["design"][0]}


## The part of the bracket a game of the national playoffs is in, such as "Harbor Region", or "" for the bubble and the Bon Four.
static func region(league: League, fixture: Fixture) -> String:
	var stages := league.national.stages()
	for stage in range(1, 5):
		for i in (stages[stage] as Array).size():
			if int(stages[stage][i]["fixture"]) == fixture.id:
				return "%s Region" % league.national.region_of(i * (1 << (stage - 1)))
	return ""


## The last round always has the last design. With fewer designs than rounds, the first one is repeated.
static func design_for_round(designs: Array, index: int, rounds: int) -> String:
	return designs[clampi(designs.size() - rounds + index, 0, designs.size() - 1)]


## The network of every conference, by its id. Those that no network asks for go to the ones with the fewest, strongest
## first, so that everybody gets a big one.
static func regional(conferences: Array[Dictionary], networks: Array) -> Dictionary:
	var shown := {}
	if networks.is_empty():
		return shown
	var counts: Array[int] = []
	for network: Dictionary in networks:
		counts.append((network["conferences"] as Array).size())
		for id: Variant in network["conferences"]:
			shown[str(id)] = network
	for entry in conferences:
		if not shown.has(entry["id"]):
			var least := counts.find(counts.min())
			shown[entry["id"]] = networks[least]
			counts[least] += 1
	return shown


## The week's prime time games: Fixture -> network. Big schools, good teams that are close, and conference games come
## first, and no team is on twice. Only results from before the week count, so the choice stays the same all week.
static func prime_time(league: League, week: int, networks: Dictionary) -> Dictionary:
	var picked := {}
	var stations: Array = networks["prime_time"]
	if stations.is_empty() or int(networks["per_week"]) <= 0:
		return picked
	var records := {}
	for team in league.teams:
		# Starts everyone at even, so that the first few games don't decide everything.
		records[team] = [2.5, 5.0]
	var choices: Array[Array] = []
	for i in league.fixtures.size():
		var fixture := league.fixtures[i]
		if fixture.is_playoff():
			continue
		if fixture.day < week * WEEK and fixture.result:
			records[fixture.winner()][0] += 1.0
			records[fixture.home][1] += 1.0
			records[fixture.away][1] += 1.0
		elif fixture.day / WEEK == week:
			choices.append([0.0, i, fixture])
	for choice in choices:
		choice[0] = _appeal(league, choice[2], records)
	choices.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] or (a[0] == b[0] and a[1] < b[1]))
	var busy := {}
	var counts: Array[int] = []
	counts.resize(stations.size())
	for choice in choices:
		var fixture: Fixture = choice[2]
		var tonight: Array = busy.get_or_add(fixture.day, [])
		if busy.has(fixture.home) or busy.has(fixture.away) or tonight.size() == stations.size():
			continue
		var station := -1
		for i in stations.size():
			if not i in tonight and (station < 0 or counts[i] < counts[station]):
				station = i
		tonight.append(station)
		counts[station] += 1
		busy[fixture.home] = true
		busy[fixture.away] = true
		picked[fixture] = stations[station]
		if picked.size() == int(networks["per_week"]):
			break
	return picked


static func _appeal(league: League, fixture: Fixture, records: Dictionary) -> float:
	var home: float = records[fixture.home][0] / records[fixture.home][1] + fixture.home.prestige * 0.02
	var away: float = records[fixture.away][0] / records[fixture.away][1] + fixture.away.prestige * 0.02
	var name := "%s/%d/%d/%s/%s" % [league.rng.seed, league.year, fixture.day, fixture.home.id, fixture.away.id]
	return home + away - absf(home - away) * 0.8 + (0.1 if fixture.kind == Fixture.Kind.CONFERENCE else 0.0) + (hash(name) & 0xffff) / 65535.0 * 0.15


# --- Words ---

## What the round is called on TV, such as "Bon Four" or "Quarterfinals".
static func round_text(shown: Dictionary) -> String:
	if not shown.has("round"):
		return ""
	return shown["network"]["final"] if shown["is_final"] and shown["network"]["role"] == "playoffs" else shown["round"]


## The line under the logo before a game, such as "Bon May Madness, Sweaty Sixteen".
static func show_name(shown: Dictionary) -> String:
	var network: Dictionary = shown["network"]
	if not shown.has("round"):
		return str(network["slogan"]) if network["slogan"] != "" else str(network["name"])
	return "  •  ".join([shown["special"]] if str(shown.get("special", "")) != "" else [shown["show"], round_text(shown)])
