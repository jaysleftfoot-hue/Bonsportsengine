class_name Networks
extends RefCounted
## The TV networks that show a league's games, and which of them shows which game. See BseNetworks in the engine for what
## is in networks.json in the league pack. A regional network can list the "conferences" whose games it shows.
## Nothing here uses the league's luck or changes the league.

const FILE := BseNetworks.FILE
const HOME := "res://leagues/default"
const GROUPS := "conferences"
const ROLES := BseNetworks.ROLES
const DESIGNS := BseNetworks.DESIGNS
const MARKS := BseNetworks.MARKS
const PRIME_TIME_PER_WEEK := 6
const WEEK := BseNetworks.WEEK
## Only used if even the game's own file can't be read.
const SPARE := {"id": "tv", "name": "Basketball TV", "short": "TV", "role": "regional", "design": "pill"}


# --- Reading the file ---

## What is wrong with a pack's networks, or "". `conferences` are the entries of league.json. No file is fine.
static func problem_in(pack: String, conferences: Array) -> String:
	return BseNetworks.problem_in(pack.path_join(FILE), GROUPS, conferences.map(func(entry: Dictionary) -> String: return str(entry["id"])))


## What is wrong with the contents of networks.json, or "". Without `conferences`, any id is accepted.
static func problem(data: Variant, conferences: Array[String] = []) -> String:
	return BseNetworks.problem(data, GROUPS, conferences)


## Fills in what a network leaves out, and turns its colors into Colors.
static func complete(network: Dictionary) -> Dictionary:
	return BseNetworks.complete(network, GROUPS)


## A pack's networks by role, with the number of prime time games: { regional, prime_time, playoffs, per_week }.
## A role that the pack leaves out keeps the game's own networks.
static func read(pack: String) -> Dictionary:
	return BseNetworks.gather(BseNetworks.files([pack, HOME]), GROUPS, PRIME_TIME_PER_WEEK, [pack.path_join("graphics/networks")])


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


static func design_for_round(designs: Array, index: int, rounds: int) -> String:
	return BseNetworks.design_for_round(designs, index, rounds)


## The network of every conference, by its id. Those that no network asks for are shared out strongest first, so that
## everybody gets a big one.
static func regional(conferences: Array[Dictionary], networks: Array) -> Dictionary:
	return BseNetworks.share_out(conferences.map(func(entry: Dictionary) -> String: return str(entry["id"])), networks, GROUPS)


## The week's prime time games: Fixture -> network. Big schools, good teams that are close, and conference games come
## first, and no team is on twice. Only results from before the week count, so the choice stays the same all week.
static func prime_time(league: League, week: int, networks: Dictionary) -> Dictionary:
	var stations: Array = networks["prime_time"]
	if stations.is_empty() or int(networks["per_week"]) <= 0:
		return {}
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
			choices.append([0.0, i, fixture, fixture.day, fixture.home, fixture.away])
	for choice in choices:
		choice[0] = _appeal(league, choice[2], records)
	return BseNetworks.pick(choices, stations, int(networks["per_week"]))


static func _appeal(league: League, fixture: Fixture, records: Dictionary) -> float:
	var home: float = records[fixture.home][0] / records[fixture.home][1] + fixture.home.prestige * 0.02
	var away: float = records[fixture.away][0] / records[fixture.away][1] + fixture.away.prestige * 0.02
	var name := "%s/%d/%d/%s/%s" % [league.rng.seed, league.year, fixture.day, fixture.home.id, fixture.away.id]
	return BseNetworks.appeal(home, away, 0.1 if fixture.kind == Fixture.Kind.CONFERENCE else 0.0, name, 0.15)


# --- Words ---

## What the round is called on TV, such as "Bon Four" or "Quarterfinals".
static func round_text(shown: Dictionary) -> String:
	return BseNetworks.round_text(shown)


## The line under the logo before a game, such as "Bon May Madness, Sweaty Sixteen".
static func show_name(shown: Dictionary) -> String:
	var network: Dictionary = shown["network"]
	if not shown.has("round"):
		return str(network["slogan"]) if network["slogan"] != "" else str(network["name"])
	return "  •  ".join([shown["special"]] if str(shown.get("special", "")) != "" else [shown["show"], round_text(shown)])
