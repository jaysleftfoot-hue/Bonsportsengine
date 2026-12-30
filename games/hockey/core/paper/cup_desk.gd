class_name CupDesk
extends RefCounted
## What the newspaper keeps about the playoffs: the cup's name, the final's own statistics, the most valuable
## player of the final, who stands where in the champions' team photo, and the bracket for the weekly.
## It only reads the league and uses no luck, so games go the same way with or without it.

## A goalie's worth in the final: every point of save percentage above this, times nine, for each game he played.
## It is the measure Awards uses for the playoff MVP, so a goalie needs a great final to beat the top scorer.
const USUAL_SAVES := 0.815
const GOALIE_WORTH := 9.0
## How many champions the desk remembers.
const KEPT := 40

static var _names := {}


## What the league plays for. A league that names its championship is taken at its word; otherwise the name the
## playoff network gives its final is used ("BonsterCup Final" gives "BonsterCup"), and failing that "championship".
static func cup_name(league: League) -> String:
	var own := str(league.rules.get("championship_name", "championship"))
	if own != "championship" and own != "":
		return own
	if not _names.has(league.pack):
		var found := "championship"
		var networks: Array = Networks.read(league.pack)["playoffs"]
		if not networks.is_empty():
			var final := str(networks[0].get("final", ""))
			if final.ends_with(" Final") and final.length() > 6:
				found = final.trim_suffix(" Final")
		_names[league.pack] = found
	return _names[league.pack]


## The series a playoff game belongs to, or null.
static func series_of(league: League, fixture: Fixture) -> Playoffs.Series:
	if league.playoffs == null or not fixture.is_playoff():
		return null
	for index in range(league.playoffs.rounds.size() - 1, -1, -1):
		for series: Playoffs.Series in league.playoffs.rounds[index]:
			if series.low and fixture.involves(series.high) and fixture.involves(series.low):
				return series
	return null


static func is_final(league: League, fixture: Fixture) -> bool:
	var playoffs := league.playoffs
	if playoffs == null or not fixture.is_playoff() or playoffs.rounds[-1].size() != 1 or playoffs.round_count() != playoffs.rounds.size():
		return false
	var final: Playoffs.Series = playoffs.rounds[-1][0]
	return final.low != null and fixture.involves(final.high) and fixture.involves(final.low)


## Adds one game of the final to the running lines: player id -> { gp, g, a, s, sv, ga, w, so, goalie }.
static func add_game(lines: Dictionary, result: GameResult) -> void:
	for id: int in result.box:
		var line: Dictionary = result.box[id]
		var total: Dictionary = lines.get(id, {"gp": 0, "g": 0, "a": 0, "s": 0, "sv": 0, "ga": 0, "w": 0, "so": 0, "goalie": false})
		total["gp"] = int(total["gp"]) + 1
		for key: String in ["g", "a", "s", "sv", "ga", "w", "so"]:
			total[key] = int(total[key]) + int(line.get(key, 0))
		if line.has("sv") or line.has("ga") or line.has("w"):
			total["goalie"] = true
		lines[id] = total


## How much a player did in the final, by the lines above. Skaters: goals plus assists. Goalies: see GOALIE_WORTH.
static func worth(line: Dictionary) -> float:
	if bool(line.get("goalie", false)):
		var faced := int(line["sv"]) + int(line["ga"])
		if faced == 0:
			return -1.0
		return (float(int(line["sv"])) / faced - USUAL_SAVES) * GOALIE_WORTH * int(line["gp"])
	return float(int(line["g"]) + int(line["a"]))


## The most valuable player of the final: the champion with the highest worth. Ties go to more goals, then to
## more games, then to the lower player number in the league's books, so the answer is always the same.
static func mvp(league: League, champion: Team, lines: Dictionary) -> Dictionary:
	var best := {}
	var best_key: Array = []
	var ids: Array = lines.keys()
	ids.sort()
	for id: int in ids:
		var player := league.player_by_id(id)
		if player == null or not champion.has_player(player):
			continue
		var line: Dictionary = lines[id]
		var key: Array = [worth(line), int(line["g"]), int(line["gp"]), -id]
		if best.is_empty() or _beats(key, best_key):
			best_key = key
			best = {
				"id": id, "first": player.first_name, "last": player.last_name, "position": player.position, "number": player.number,
				"goalie": bool(line["goalie"]), "gp": int(line["gp"]), "g": int(line["g"]), "a": int(line["a"]), "s": int(line["s"]),
				"sv": int(line["sv"]), "ga": int(line["ga"]), "w": int(line["w"]), "so": int(line["so"]), "line": stat_line(line),
			}
	return best


static func _beats(key: Array, other: Array) -> bool:
	for index in key.size():
		if key[index] != other[index]:
			return key[index] > other[index]
	return false


static func stat_line(line: Dictionary) -> String:
	var games := int(line["gp"])
	var played := "%d game%s" % [games, "" if games == 1 else "s"]
	if bool(line.get("goalie", false)):
		var faced := int(line["sv"]) + int(line["ga"])
		var share := ("%.3f" % (float(int(line["sv"])) / maxi(faced, 1))).trim_prefix("0")
		var shutouts := int(line["so"])
		return "%d win%s, %s save percentage%s in %s" % [int(line["w"]), "" if int(line["w"]) == 1 else "s", share, ", %d shutout%s" % [shutouts, "" if shutouts == 1 else "s"] if shutouts > 0 else "", played]
	var goals := int(line["g"])
	var assists := int(line["a"])
	return "%d goal%s, %d assist%s, %d point%s in %s" % [goals, "" if goals == 1 else "s", assists, "" if assists == 1 else "s", goals + assists, "" if goals + assists == 1 else "s", played]


## The man in the middle of the photo: the captain. If he isn't on the active roster, the oldest skater among
## the team's twelve best, the better one if two are the same age.
static func captain(team: Team) -> Player:
	for player in team.roster:
		if player.id == team.captain:
			return player
	var skaters: Array = team.roster.filter(func(player: Player) -> bool: return not player.is_goalie())
	skaters.sort_custom(func(a: Player, b: Player) -> bool: return a.overall() > b.overall() if a.overall() != b.overall() else a.id < b.id)
	var best: Player = null
	for player: Player in skaters.slice(0, 12):
		if best == null or player.age > best.age:
			best = player
	return best


## Everything a champion edition shows, as plain data that can be saved:
## { year, season, title, team, city, name, coach, captain, skaters, goalies, runner_up, score, mvp }.
static func record(league: League, champion: Team, lines: Dictionary) -> Dictionary:
	var skaters: Array = []
	var goalies: Array = []
	# The active roster is in the picture, not the reserves.
	var everyone := champion.roster.duplicate()
	everyone.sort_custom(func(a: Player, b: Player) -> bool: return a.overall() > b.overall() if a.overall() != b.overall() else a.id < b.id)
	for player in everyone:
		(goalies if player.is_goalie() else skaters).append(player.id)
	var leader := captain(champion)
	var final: Playoffs.Series = league.playoffs.rounds[-1][0]
	var other := final.low if champion == final.high else final.high
	var path: Array = []
	for index in league.playoffs.rounds.size():
		for series: Playoffs.Series in league.playoffs.rounds[index]:
			if series.low != null and series.winner() == champion:
				var beaten := series.low if champion == series.high else series.high
				path.append({"round": league.playoffs.round_name(index), "rival": PaperContext.the(beaten), "games": series.wins[0] + series.wins[1]})
	return {
		"path": path, "titles": champion.titles.size(), "title_no": champion.titles.size() + 1, "last_title": league.season_text(champion.titles[-1]) if not champion.titles.is_empty() else "",
		"repeat": not champion.titles.is_empty() and champion.titles[-1] == league.year - 1,
		"year": league.year, "season": league.season_text(), "title": cup_name(league), "team": champion.id, "city": champion.city, "name": champion.name,
		"coach": champion.coach.name if champion.coach else "", "captain": leader.id if leader else -1, "skaters": skaters, "goalies": goalies,
		"runner_up": other.name if other.name != "" else other.city, "score": "%d-%d" % [final.wins.max(), final.wins.min()], "mvp": mvp(league, champion, lines),
	}


## The whole bracket for the weekly: one list per round of { high, low, wins, over, winner, bye }, with team ids.
static func bracket(league: League) -> Dictionary:
	var playoffs := league.playoffs
	if playoffs == null:
		return {}
	var rounds: Array = []
	for index in playoffs.round_count():
		var list: Array = []
		if index < playoffs.rounds.size():
			for series: Playoffs.Series in playoffs.rounds[index]:
				var winner := series.winner()
				list.append({"high": series.high.id, "low": series.low.id if series.low else "", "wins": [series.wins[0], series.wins[1]],
					"over": winner != null, "winner": winner.id if winner else "", "bye": series.low == null})
		rounds.append({"name": playoffs.round_name(index), "series": list})
	return {"rounds": rounds, "title": cup_name(league), "first": playoffs.rounds[0].size()}
