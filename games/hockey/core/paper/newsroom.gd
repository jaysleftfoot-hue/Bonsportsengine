class_name Newsroom
extends RefCounted
## The league's newspaper desk. It watches every game go by, keeps the few running counts no save has (streaks,
## who is hurt, the week's goalies), and files an edition for each game of the user's team and one for each week.
## An edition is { key, kind ("game" or "week"), year, day, facts, text }. The text is written the first time
## someone reads it, by the writer chosen in Settings, and then kept.
## It never touches the league's own luck, so games go the same way with or without it.

const GAMES_KEPT := 12
const WEEKS_KEPT := 8
const DAYS_IN_WEEK := 7
## How many phrasings the writer remembers having used, so that it reaches for others first.
const MEMORY := 340

## For tests and measurements: nothing is noted or filed while this is true.
static var switched_off := false
## For tests: when this is a list, the fact sheet of every game is added to it, not only those of the user's team.
static var collector: Variant = null

var editions: Array[Dictionary] = []
## Player id -> [games in a row with a point, games in a row with a goal, games in a row without a point].
var runs := {}
## Goalie id -> wins in a row.
var goalie_wins := {}
## Player id -> the day he was hurt, until he plays again.
var out := {}
## Player id -> days he missed, for players back in the game being noted. Not saved.
var returned := {}
## Team ids that are sure of the playoffs, and that are sure to miss them.
var clinched := {}
var eliminated := {}
## Goalie id -> { gp, w, sv, ga, so } since the last weekly edition.
var week_goalies := {}
## Injuries since the last weekly edition: { name, team, what, days }.
var week_hurt: Array[Dictionary] = []
## Team id -> place in the league when the last weekly edition came out.
var places := {}
## Names of the teams that got in, and that fell out, since the last weekly edition.
var week_in: Array[String] = []
var week_out: Array[String] = []
## Phrasings used lately, newest last. See ProceduralWriter.
var memory: Array[int] = []
## How many regular-season games this season has. Counted when needed, not saved.
## The final so far: player id -> his line in it. See CupDesk.
var final_lines := {}
## One entry per champion since the paper began, newest last: the team photo, the final and its MVP. See CupDesk.record.
var cups: Array[Dictionary] = []
## "a|b" of two team ids, a first in the alphabet -> [a's wins, b's wins] in the regular season, this year and last.
var pairs := {}
var pairs_last := {}
## The stories the paper ran about the user's team, newest last. See PaperContext.angle.
var angles: Array[Dictionary] = []
## Each team's power plays and penalty kills this season. See GameStory.count.
var special := {}
## How many articles about the user's team have been written, and for each quote and each look back at the paper's
## own pages, the number of the article that last used it: none comes back within QUIET articles.
const QUIET := 25
var written := 0
var spoken := {}
## What the column has said about teams, for the week it checks its own work: { week, kind, id, the, place }.
var claims: Array[Dictionary] = []
var _scheduled := -1
var _race_seen := -1
## Every team's scheduled regular-season games, counted with _scheduled.
var _slate := {}
## Each team's run of the same result as it stands: team id -> [letter, games in the run, games counted]. Not saved:
## the weekly paper checks the count against the team's games and works the run out from the schedule when they differ.
var form := {}
var year := 0


static func is_on(league: League) -> bool:
	return not switched_off and bool(league.rules.get("newspaper", true))


## Call when a game has been recorded, while its box score is still there.
func note(league: League, fixture: Fixture, result: GameResult) -> void:
	if not is_on(league):
		return
	if league.year != year:
		_new_season(league)
	returned.clear()
	for id: int in result.box:
		var line: Dictionary = result.box[id]
		if out.has(id):
			returned[id] = fixture.day - int(out[id])
			out.erase(id)
		if line.has("sv") or line.has("ga") or line.has("w"):
			_note_goalie(id, line)
			continue
		var run: Array = runs.get(id, [0, 0, 0])
		var goals := int(line.get("g", 0))
		var points := goals + int(line.get("a", 0))
		runs[id] = [int(run[0]) + 1 if points > 0 else 0, int(run[1]) + 1 if goals > 0 else 0, 0 if points > 0 else int(run[2]) + 1]
	for hurt in result.injuries:
		var player: Player = hurt["player"]
		out[player.id] = fixture.day
		var team := fixture.home if fixture.home.has_player(player) else fixture.away
		if int(hurt["days"]) >= 10:
			week_hurt.append({"name": player.full_name(), "team": team.name, "id": team.id, "what": str(hurt["kind"]).to_lower(), "days": int(hurt["days"]), "overall": player.overall()})
	if not fixture.is_playoff():
		for team: Team in [fixture.home, fixture.away]:
			var letter := TeamForm.letter(fixture, team)
			var run: Array = form.get(team.id, ["", 0, 0])
			form[team.id] = [letter, int(run[1]) + 1 if run[0] == letter else 1, int(run[2]) + 1]
	if not fixture.is_playoff() and result.goals[0] != result.goals[1]:
		var pair: Array = pairs.get_or_add(pair_key(fixture.home.id, fixture.away.id), [0, 0])
		pair[int((fixture.home.id < fixture.away.id) != (result.goals[0] > result.goals[1]))] += 1
	GameStory.count(self, fixture, result)
	var cup := _note_final(league, fixture, result)
	if collector is Array:
		var sheet := GameFacts.build(league, fixture, self, fixture.day % 2)
		if not cup.is_empty():
			sheet["cup"] = cup
		sheet["stories"] = Storylines.detect(sheet)
		PaperContext.after_stories(sheet)
		(collector as Array).append(sheet)
	if league.user_team and fixture.involves(league.user_team):
		var facts := GameFacts.build(league, fixture, self, 0 if fixture.home == league.user_team else 1)
		GameStory.add(league, fixture, facts, self)
		if not cup.is_empty():
			facts["cup"] = cup
		facts["stories"] = Storylines.detect(facts)
		PaperContext.after_stories(facts)
		_file("game", league.year, fixture.day, facts)
		angles.append(PaperContext.angle(facts))
		if angles.size() > PaperContext.ANGLES_KEPT:
			angles.remove_at(0)


## Keeps the final's own statistics, and when the last game of it is in, the champions' record. Returns that record
## for the game that decided it, and {} for every other game.
func _note_final(league: League, fixture: Fixture, result: GameResult) -> Dictionary:
	if not fixture.is_playoff() or not CupDesk.is_final(league, fixture):
		return {}
	CupDesk.add_game(final_lines, result)
	if not league.playoffs.is_over() or (not cups.is_empty() and int(cups[-1]["year"]) == league.year):
		return {}
	cups.append(CupDesk.record(league, league.playoffs.champion(), final_lines))
	if cups.size() > CupDesk.KEPT:
		cups.remove_at(0)
	return cups[-1]


func _note_goalie(id: int, line: Dictionary) -> void:
	var week: Dictionary = week_goalies.get(id, {"gp": 0, "w": 0, "sv": 0, "ga": 0, "so": 0})
	week["gp"] = int(week["gp"]) + 1
	for key: String in ["w", "sv", "ga", "so"]:
		week[key] = int(week[key]) + int(line.get(key, 0))
	week_goalies[id] = week
	if int(line.get("w", 0)) > 0:
		goalie_wins[id] = int(goalie_wins.get(id, 0)) + 1
	else:
		goalie_wins.erase(id)


## Call when a day is over. Files the weekly edition when a week is, and keeps track of who is in and out.
func day_done(league: League) -> void:
	if not is_on(league) or not league.phase in [League.SEASON, League.PLAYOFFS]:
		return
	if league.year != year:
		_new_season(league)
	if league.phase == League.SEASON and bool(league.rules["playoffs"]):
		_follow_race(league)
	var finished := league.phase == League.PLAYOFFS and league.playoffs != null and league.playoffs.is_over()
	if league.day % DAYS_IN_WEEK != 0 and not finished:
		return
	var from := (league.day - 1) / DAYS_IN_WEEK * DAYS_IN_WEEK
	var key := _key("week", league.year, from)
	if editions.any(func(edition: Dictionary) -> bool: return edition["key"] == key):
		return
	var facts := WeekFacts.build(league, self, from, league.day)
	if facts.is_empty():
		return
	if league.phase == League.PLAYOFFS and league.playoffs:
		facts["bracket"] = CupDesk.bracket(league)
		if finished and not cups.is_empty() and int(cups[-1]["year"]) == league.year:
			facts["cup"] = cups[-1]
	_file("week", league.year, from, facts)
	week_goalies.clear()
	week_hurt.clear()
	week_in.clear()
	week_out.clear()
	places.clear()
	var table := league.standings()
	for index in table.size():
		places[table[index].id] = index + 1


## Late in the season, who is sure of the playoffs and who is sure to miss them.
func _follow_race(league: League) -> void:
	if clinched.size() + eliminated.size() >= league.teams.size():
		return
	# A cheap look first, since this runs every day: nothing is decided in the first part of a season.
	if _scheduled < 0:
		_scheduled = 0
		_slate.clear()
		for fixture in league.fixtures:
			if not fixture.is_playoff():
				_scheduled += 1
				_slate[fixture.home.id] = int(_slate.get(fixture.home.id, 0)) + 1
				_slate[fixture.away.id] = int(_slate.get(fixture.away.id, 0)) + 1
	var played := 0
	for team in league.teams:
		played += team.games_played()
	if played / 2 < int(_scheduled * GameFacts.RACE_FROM) - 1:
		return
	# Nothing can have changed on a day without games.
	if played == _race_seen:
		return
	_race_seen = played
	# Games left, from what is scheduled and what is played: no need to walk the schedule every day.
	var left := {}
	for team in league.teams:
		left[team.id] = maxi(int(_slate.get(team.id, 0)) - team.games_played(), 0)
	if _scheduled - played / 2 > league.fixtures.size() * (1.0 - GameFacts.RACE_FROM):
		return
	var race := GameFacts.race_of(league, left)
	for team in league.teams:
		if bool(race[team.id]["in"]) and not clinched.has(team.id):
			clinched[team.id] = true
			week_in.append(team.name)
		if bool(race[team.id]["out"]) and not eliminated.has(team.id):
			eliminated[team.id] = true
			week_out.append(team.name)


static func pair_key(a: String, b: String) -> String:
	return "%s|%s" % [a, b] if a < b else "%s|%s" % [b, a]


func _new_season(league: League) -> void:
	if year == league.year - 1:
		pairs_last = pairs
	else:
		pairs_last = {}
	pairs = {}
	year = league.year
	_scheduled = -1
	_race_seen = -1
	form.clear()
	for group: Dictionary in [runs, goalie_wins, out, clinched, eliminated, week_goalies, places, final_lines, special]:
		group.clear()
	claims.clear()
	week_hurt.clear()
	week_in.clear()
	week_out.clear()


static func _key(kind: String, for_year: int, day: int) -> String:
	return "%s/%d/%d" % [kind, for_year, day]


func _file(kind: String, for_year: int, day: int, facts: Dictionary) -> void:
	editions.append({"key": _key(kind, for_year, day), "kind": kind, "year": for_year, "day": day, "facts": facts, "text": {}})
	for limit: Array in [["game", GAMES_KEPT], ["week", WEEKS_KEPT]]:
		var count := 0
		for index in range(editions.size() - 1, -1, -1):
			if editions[index]["kind"] == limit[0]:
				count += 1
				if count > int(limit[1]):
					editions.remove_at(index)


## The newest edition of a kind, or {}.
func latest(kind := "") -> Dictionary:
	for index in range(editions.size() - 1, -1, -1):
		if kind == "" or editions[index]["kind"] == kind:
			return editions[index]
	return {}


func edition_for(fixture: Fixture, for_year: int) -> Dictionary:
	var key := _key("game", for_year, fixture.day)
	for edition in editions:
		if edition["key"] == key:
			return edition
	return {}


## The edition's words, written now if nobody has read it yet: { headline, subhead, paragraphs, by }.
func read(edition: Dictionary) -> Dictionary:
	if (edition.get("text", {}) as Dictionary).is_empty():
		edition["text"] = ProceduralWriter.new(self).write(edition["facts"])
	return edition["text"]


## Remembers a phrasing as used.
func remember(phrase: int) -> void:
	memory.append(phrase)
	if memory.size() > MEMORY:
		memory = memory.slice(memory.size() - MEMORY)


func to_dict() -> Dictionary:
	return {
		"editions": editions, "runs": runs, "goalie_wins": goalie_wins, "out": out, "clinched": clinched, "eliminated": eliminated,
		"week_goalies": week_goalies, "week_hurt": week_hurt, "week_in": week_in, "week_out": week_out, "places": places, "memory": memory, "year": year,
		"final_lines": final_lines, "cups": cups, "pairs": pairs, "pairs_last": pairs_last, "angles": angles,
		"special": special, "written": written, "spoken": spoken, "claims": claims,
	}


## Saves from before the newspaper have no data, which gives an empty desk.
static func from_dict(data: Variant) -> Newsroom:
	var desk := Newsroom.new()
	if not data is Dictionary:
		return desk
	desk.editions.assign((data as Dictionary).get("editions", []))
	desk.year = int(data.get("year", 0))
	for key: Variant in data.get("runs", {}):
		desk.runs[int(key)] = data["runs"][key]
	desk.cups.assign(data.get("cups", []))
	desk.angles.assign(data.get("angles", []))
	desk.pairs = data.get("pairs", {})
	desk.pairs_last = data.get("pairs_last", {})
	# From the third writer on; an older desk starts these empty.
	desk.special = data.get("special", {})
	desk.written = int(data.get("written", 0))
	for key: Variant in data.get("spoken", {}):
		desk.spoken[int(key)] = int(data["spoken"][key])
	desk.claims.assign(data.get("claims", []))
	for name: String in ["goalie_wins", "out", "week_goalies", "final_lines"]:
		var into: Dictionary = desk.get(name)
		for key: Variant in data.get(name, {}):
			into[int(key)] = data[name][key]
	desk.clinched = data.get("clinched", {})
	desk.eliminated = data.get("eliminated", {})
	desk.places = data.get("places", {})
	desk.week_hurt.assign(data.get("week_hurt", []))
	desk.week_in.assign(data.get("week_in", []))
	desk.week_out.assign(data.get("week_out", []))
	for phrase: Variant in data.get("memory", []):
		desk.memory.append(int(phrase))
	return desk
