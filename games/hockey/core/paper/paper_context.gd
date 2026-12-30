class_name PaperContext
extends RefCounted
## What a writer who follows the league would know besides the box score: the earlier meetings, when a streak began,
## the month and the home and road records, where a player came from, and what this paper itself wrote before.
## Everything here is read from the league's own records at the moment the game is filed, and goes on the fact sheet
## under "context", so the writer can use it and a test can check it. Only the user's team's games get one.

const DEMONYMS := {
	"CAN": "Canadian", "USA": "American", "SWE": "Swedish", "RUS": "Russian", "FIN": "Finnish", "CZE": "Czech", "SUI": "Swiss", "SVK": "Slovak",
	"GER": "German", "LAT": "Latvian", "DEN": "Danish", "BLR": "Belarusian", "AUT": "Austrian", "NOR": "Norwegian", "FRA": "French", "UKR": "Ukrainian",
	"SLO": "Slovenian", "GBR": "British", "KAZ": "Kazakh", "ITA": "Italian", "HUN": "Hungarian", "POL": "Polish", "EST": "Estonian", "LTU": "Lithuanian",
	"NED": "Dutch", "JPN": "Japanese", "KOR": "Korean", "AUS": "Australian",
}
## How many of its own stories the desk remembers.
const ANGLES_KEPT := 40


static func add(league: League, fixture: Fixture, facts: Dictionary, desk: Newsroom) -> void:
	var side := int(facts["side"])
	var sides: Array[Team] = [fixture.home, fixture.away]
	var own := sides[side]
	var other := sides[1 - side]
	var playoff := fixture.is_playoff()
	var meetings: Array = []
	# Each team's regular-season games so far, this one included: [day, letter, at home, opponent, for, against].
	var games: Array = [[], []]
	for game in league.fixtures:
		# Most of the schedule is other teams' games: out with those first, this runs for every game of the user's team.
		if (game.home != own and game.away != own and game.home != other and game.away != other) or game.result == null or game.is_playoff() or game.day > fixture.day:
			continue
		for i in 2:
			if game.involves(sides[i]):
				var home := game.home == sides[i]
				var rival := game.away if home else game.home
				(games[i] as Array).append([game.day, TeamForm.letter(game, sides[i]), home, the(rival), game.result.goals[0 if home else 1], game.result.goals[1 if home else 0]])
		if game != fixture and game.involves(own) and game.involves(other):
			meetings.append(_meeting(league, game, own))
	for i in 2:
		(games[i] as Array).sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	meetings.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["day"]) < int(b["day"]))
	var context := {"meetings": meetings, "coach": [], "titles": [], "streaks": [], "people": {}}
	var now := _meeting(league, fixture, own)
	context["led"] = int(now["led"])
	context["trailed"] = int(now["trailed"])
	context["total"] = fixture.result.goals[0] + fixture.result.goals[1]
	if not playoff:
		var series := {"no": meetings.size() + 1, "wins": 0, "losses": 0, "blown": 0, "rallies": 0}
		for game: Dictionary in meetings + [now]:
			series["wins"] = int(series["wins"]) + int(game["letter"] == "W")
			series["losses"] = int(series["losses"]) + int(game["letter"] in ["L", "O"])
			series["blown"] = int(series["blown"]) + int(int(game["led"]) >= 2 and game["letter"] != "W")
			series["rallies"] = int(series["rallies"]) + int(int(game["trailed"]) >= 2 and game["letter"] == "W")
		context["series"] = series
	# The score before the goal that decided it, when that goal broke a tie.
	var decider := GameFacts._winning_goal(facts)
	if not decider.is_empty():
		var before: Array[int] = [int(decider["home"]) - int(int(decider["side"]) == 0), int(decider["away"]) - int(int(decider["side"]) == 1)]
		if before[0] == before[1]:
			context["tied"] = "%d-%d" % before
	var last: Array = desk.pairs_last.get(Newsroom.pair_key(own.id, other.id), [])
	if last.size() == 2 and int(last[0]) + int(last[1]) > 0:
		context["last_year"] = [int(last[0 if own.id < other.id else 1]), int(last[1 if own.id < other.id else 0]), int(last[0]) + int(last[1])]
	for i in 2:
		(context["coach"] as Array).append(sides[i].coach.name if sides[i].coach else "")
		(context["titles"] as Array).append(sides[i].titles.duplicate())
		(context["streaks"] as Array).append({} if playoff else _streak(league, games[i]))
	if not playoff:
		var mine: Array = games[side]
		var month := str(facts["iso"]).left(7)
		var this_month: Array = []
		var at_home: Array = []
		var away: Array = []
		for game: Array in mine:
			(at_home if bool(game[2]) else away).append(game[1])
		# The month's games are the last ones; stop at the first that is not.
		for index in range(mine.size() - 1, -1, -1):
			if league.date_text(int(mine[index][0])).left(7) != month:
				break
			this_month.push_front(mine[index][1])
		var letters: Array = mine.map(func(game: Array) -> String: return game[1])
		context["home"] = {"games": at_home.size(), "record": TeamForm.record_text(at_home), "wins": at_home.count("W")}
		context["road"] = {"games": away.size(), "record": TeamForm.record_text(away), "wins": away.count("W")}
		context["month"] = {"name": PaperText.MONTHS[int(month.right(2)) - 1], "games": this_month.size(), "record": TeamForm.record_text(this_month), "wins": this_month.count("W")}
		context["last10"] = {"games": mini(letters.size(), 10), "record": TeamForm.record_text(letters.slice(-10)), "wins": letters.slice(-10).count("W")}
	for key: String in facts["players"]:
		var player := GameFacts.find(league, int(key))
		if player:
			var about := _person(league, player, sides[int(facts["players"][key]["side"])], sides[1 - int(facts["players"][key]["side"])], int(facts["season_games"]), playoff)
			if not about.is_empty():
				context["people"][key] = about
	context["past"] = desk.angles.filter(func(angle: Dictionary) -> bool: return int(angle["year"]) == league.year).slice(-10)
	facts["context"] = context


## One game between the two, as the paper's team saw it.
static func _meeting(league: League, game: Fixture, own: Team) -> Dictionary:
	var home := game.home == own
	var mine := 0 if home else 1
	var led := 0
	var trailed := 0
	var tally: Array[int] = [0, 0]
	for goal in game.result.scoring:
		tally[int(goal["side"])] += 1
		led = maxi(led, tally[mine] - tally[1 - mine])
		trailed = maxi(trailed, tally[1 - mine] - tally[mine])
	var iso := league.date_text(game.day)
	return {
		"day": game.day, "date": PaperText.short_date(iso), "home": home, "letter": TeamForm.letter(game, own), "for": game.result.goals[mine], "against": game.result.goals[1 - mine],
		"decided": game.result.decided_in, "led": led, "trailed": trailed,
	}


## The run a team is on and the game before it began: { kind, games, since, where, rival, score }.
static func _streak(league: League, games: Array) -> Dictionary:
	if games.is_empty():
		return {}
	var won := str(games[-1][1]) == "W"
	var length := 0
	for index in range(games.size() - 1, -1, -1):
		if (str(games[index][1]) == "W") != won:
			break
		length += 1
	if length < 3 or length == games.size():
		return {"kind": "W" if won else "L", "games": length}
	var before: Array = games[games.size() - length - 1]
	return {
		"kind": "W" if won else "L", "games": length, "since": PaperText.short_date(league.date_text(int(before[0]))), "home": bool(before[2]), "rival": str(before[3]),
		"score": "%d-%d" % [maxi(int(before[4]), int(before[5])), mini(int(before[4]), int(before[5]))], "letter": str(before[1]),
	}


## Where a player comes from and how his season is going. Only what his record holds.
static func _person(league: League, player: Player, club: Team, rival: Team, season_games: int, playoff: bool) -> Dictionary:
	var about := {}
	if DEMONYMS.has(player.nationality):
		about["nation"] = DEMONYMS[player.nationality]
	if not player.drafted.is_empty() and int(player.drafted.get("number", 0)) > 0:
		about["draft"] = {"year": int(player.drafted["year"]), "round": int(player.drafted["round"]), "number": int(player.drafted["number"]), "own": str(player.drafted.get("team", "")) == club.id}
	var seasons := 1
	for index in range(player.career.size() - 1, -1, -1):
		if str(player.career[index]["team"]) != club.id:
			break
		seasons += 1
	about["seasons"] = seasons
	if not player.career.is_empty() and seasons == 1:
		var from := league.team_by_id(str(player.career[-1]["team"]))
		if from and from != club and int(player.career[-1]["year"]) == league.year - 1:
			about["from"] = the(from)
			about["from_bare"] = from.name if from.name != "" else from.city
	var there := 0
	for season in player.career:
		there += int(str(season["team"]) == rival.id)
	if there > 0:
		about["former"] = there
	var gp := player.stat("gp")
	if not playoff and not player.is_goalie() and gp >= 20 and gp < season_games:
		about["pace"] = int(round(player.stat("g") * season_games / float(gp)))
		about["pace_points"] = int(round((player.stat("g") + player.stat("a")) * season_games / float(gp)))
	return about


static func the(team: Team) -> String:
	return "the " + team.name if team.name != "" else team.city


## After the stories are known: whether the paper has had this kind of story lately.
static func after_stories(facts: Dictionary) -> void:
	var stories: Array = facts.get("stories", [])
	var context: Dictionary = facts.get("context", {})
	if stories.is_empty() or context.is_empty():
		return
	var same: Array = (context["past"] as Array).filter(func(past: Dictionary) -> bool: return past["tag"] == stories[0]["tag"])
	if not same.is_empty():
		context["again"] = {"tag": str(stories[0]["tag"]), "n": same.size() + 1, "date": str(same[0]["date"])}


## What the desk keeps of a story it ran, so that a later one can look back on it.
static func angle(facts: Dictionary) -> Dictionary:
	var stories: Array = facts.get("stories", [])
	var side := int(facts["side"])
	var teams: Array = facts["teams"]
	var goals: Array = facts["goals"]
	var top: Dictionary = stories[0] if not stories.is_empty() else {}
	var key := str(top.get("player", ""))
	var player: Dictionary = facts["players"].get(key, {})
	return {
		"year": int(facts["year"]), "day": int(facts["day"]), "date": PaperText.short_date(str(facts["iso"])), "tag": str(top.get("tag", "")),
		"player": key if int(player.get("side", -1)) == side else "", "name": ("%s %s" % [player.get("first", ""), player.get("last", "")]).strip_edges() if int(player.get("side", -1)) == side else "",
		"rival": ("the " + str(teams[1 - side]["name"])) if str(teams[1 - side]["name"]) != "" else str(teams[1 - side]["city"]), "letter": str(teams[side]["letter"]), "score": "%d-%d" % [maxi(int(goals[0]), int(goals[1])), mini(int(goals[0]), int(goals[1]))],
		"playoff": bool(facts["playoff"]),
	}
