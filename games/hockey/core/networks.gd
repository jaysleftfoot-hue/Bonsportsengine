class_name Networks
extends RefCounted
## The TV networks that show a league's games, and which of them shows which game. See BseNetworks in the engine for what
## is in networks.json in the league pack. A regional network can list the "teams" whose home games it shows.
## Nothing here uses the league's luck or changes the league.

const FILE := BseNetworks.FILE
const HOME := "res://leagues/default"
const GROUPS := "teams"
const ROLES := BseNetworks.ROLES
const DESIGNS := BseNetworks.DESIGNS
const MARKS := BseNetworks.MARKS
const PRIME_TIME_PER_WEEK := 4
const WEEK := BseNetworks.WEEK
## Only used if even the game's own file can't be read.
const SPARE := {"id": "tv", "name": "Hockey TV", "short": "TV", "role": "regional", "design": "pill"}

## The network showing the match on screen: name, short, slogan and colors (as Colors). For anything drawn over the
## match. NetworkMark.of(Networks.on_air, height) gives its logo.
static var on_air := complete(SPARE)


# --- Reading the file ---

## What is wrong with a pack's networks, or "". `teams` are the entries of league.json. No file is fine.
static func problem_in(pack: String, teams: Array) -> String:
	return BseNetworks.problem_in(pack.path_join(FILE), GROUPS, teams.map(func(entry: Dictionary) -> String: return str(entry["id"])))


## What is wrong with the contents of networks.json, or "". Without `teams`, any id is accepted.
static func problem(data: Variant, teams: Array[String] = []) -> String:
	return BseNetworks.problem(data, GROUPS, teams)


## Fills in what a network leaves out, and turns its colors into Colors.
static func complete(network: Dictionary) -> Dictionary:
	return BseNetworks.complete(network, GROUPS)


## A pack's networks by role, with the number of prime time games: { regional, prime_time, playoffs, per_week }.
## A role that the pack leaves out keeps the game's own networks.
static func read(pack: String) -> Dictionary:
	return BseNetworks.gather(BseNetworks.files([pack, HOME]), GROUPS, PRIME_TIME_PER_WEEK, [League.own_graphics_folder(pack).path_join("networks"), pack.path_join("graphics/networks")])


# --- Who shows what ---

## Everything the TV graphics need to know about a game: { network, design }, and in the playoffs also
## { round (its name), is_final, game (number), best_of, teams ([high, low]), wins }.
static func plan(league: League, fixture: Fixture) -> Dictionary:
	var networks := read(league.pack)
	if fixture.is_playoff() and league.playoffs:
		return _playoff_plan(league.playoffs, fixture, networks)
	var network: Dictionary = prime_time(league, fixture.day / WEEK, networks).get(fixture, {})
	if network.is_empty():
		network = regional(league.teams, networks["regional"]).get(fixture.home.id, complete(SPARE))
	return {"network": network, "design": network["design"][0]}


## For a match that belongs to no league: the first regional network of the game's own.
static func usual() -> Dictionary:
	var networks: Array = read(HOME)["regional"]
	var network: Dictionary = networks[0] if networks else complete(SPARE)
	return {"network": network, "design": network["design"][0]}


static func _playoff_plan(playoffs: Playoffs, fixture: Fixture, networks: Dictionary) -> Dictionary:
	var network: Dictionary = networks["playoffs"][0] if networks["playoffs"] else complete(SPARE)
	var index := playoffs.rounds.size() - 1
	var series: Playoffs.Series = playoffs.rounds[index][fixture.series]
	return {
		"network": network, "design": design_for_round(network["design"], index, playoffs.round_count()),
		"round": playoffs.round_name(index), "is_final": index == playoffs.round_count() - 1,
		"game": series.wins[0] + series.wins[1] + 1, "best_of": series.best_of, "teams": [series.high, series.low], "wins": series.wins.duplicate(),
	}


static func design_for_round(designs: Array, index: int, rounds: int) -> String:
	return BseNetworks.design_for_round(designs, index, rounds)


## The network of every team's home games, by team id. Teams that no network asks for are shared out in the order of the
## league, so that every division sees all of them.
static func regional(teams: Array[Team], networks: Array) -> Dictionary:
	return BseNetworks.share_out(teams.map(func(team: Team) -> String: return team.id), networks, GROUPS)


## The week's prime time games: Fixture -> network. Good teams, close in the standings, and division rivals come first, and
## no team is on twice. Only results from before the week count, so the choice stays the same all week and after loading.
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
			for side in 2:
				var record: Array = records[fixture.home if side == 0 else fixture.away]
				var winner := fixture.result.winner()
				record[0] += 1.0 if winner == side else (0.5 if winner == -1 or fixture.result.decided_in != "REG" else 0.0)
				record[1] += 1.0
		elif fixture.day / WEEK == week:
			choices.append([0.0, i, fixture, fixture.day, fixture.home, fixture.away])
	for choice in choices:
		choice[0] = _appeal(league, choice[2], records)
	return BseNetworks.pick(choices, stations, int(networks["per_week"]))


static func _appeal(league: League, fixture: Fixture, records: Dictionary) -> float:
	var home: float = records[fixture.home][0] / records[fixture.home][1]
	var away: float = records[fixture.away][0] / records[fixture.away][1]
	var rivals := fixture.home.division != "" and fixture.home.division == fixture.away.division and fixture.home.conference == fixture.away.conference
	var name := "%s/%d/%d/%s/%s" % [league.rng.seed, league.year, fixture.day, fixture.home.id, fixture.away.id]
	return BseNetworks.appeal(home, away, 0.2 if rivals else 0.0, name, 0.2)


# --- Words ---

## Such as "PHI leads 2-1", "Series tied 1-1" or "PHI wins 4-2". `winner` is who has just won this game, if it is over.
static func series_text(shown: Dictionary, winner: Team = null) -> String:
	return BseNetworks.series_text(shown, winner)


## What the round is called on TV, such as "BonsterCup Final" or "First round".
static func round_text(shown: Dictionary) -> String:
	return BseNetworks.round_text(shown)


## The line under the logo before a game, such as "BonsterCup Playoffs, First round, Game 4".
static func show_name(shown: Dictionary) -> String:
	var network: Dictionary = shown["network"]
	if not shown.has("round"):
		return str(network["slogan"]) if network["slogan"] != "" else str(network["name"])
	var words := [network["final"]] if shown["is_final"] else [network["event"], shown["round"]]
	if int(shown["best_of"]) > 1:
		words.append("Game %d" % shown["game"])
	return "  •  ".join(words)
