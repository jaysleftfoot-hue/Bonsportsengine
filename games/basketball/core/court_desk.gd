class_name CourtDesk
extends BseRecruitHost
## What the recruiting of the engine wants to know about college basketball.

const COMMON: Array[String] = ["winning", "coach", "campus", "facilities", "spotlight", "development"]
const POSITION_GROUP := {"PG": ["PG", "SG"], "SG": ["SG", "PG", "SF"], "SF": ["SF", "SG", "PF"], "PF": ["PF", "SF", "C"], "C": ["C", "PF"]}

var league: League
var _players := {}
var _teams := {}
var _ids: Array = []
## By school: how many stay, and who by position. Worked out again every week.
var _next := {}


static func make(new_league: League) -> BseRecruiting:
	var trail := BseRecruiting.new()
	var desk := CourtDesk.new()
	desk.league = new_league
	trail.host = desk
	# Luck of its own: it takes nothing from the luck of the league.
	trail.rng.seed = hash("recruiting %s %d" % [new_league.rng.state, new_league.year])
	desk.meet()
	return trail


## Learns who is who: after making a class or loading a save.
func meet() -> void:
	_players.clear()
	for one in league.recruits:
		_players[one.player.id] = one.player
	_teams.clear()
	_ids.clear()
	for team in league.teams:
		_teams[team.id] = team
		_ids.append(team.id)
	_next.clear()


## A week has gone by, or the teams have changed.
func forget() -> void:
	_next.clear()


func schools() -> Array:
	return _ids


func user() -> String:
	return league.user_team.id if league.user_team else ""


func school_name(school: String) -> String:
	return _teams[school].school


func region_of(school: String) -> String:
	return _teams[school].state


func region_name(region: String) -> String:
	return BseStates.full(region)


func near(a: String, b: String) -> float:
	return BseStates.near(a, b)


func reach(school: String) -> float:
	return league.prestige_place(_teams[school])


func prestige(school: String) -> float:
	return reach(school) * 99.0


func topics() -> Dictionary:
	return Team.TOPICS


func common() -> Array:
	return COMMON


func grade(one: BseRace, school: String, topic: String) -> float:
	var team: Team = _teams[school]
	var effect: String = {"coach": "name", "campus": "campus", "spotlight": "stage"}.get(topic, "")
	return clampf(_grade(one, school, topic, team) + Bench.gives(team, effect) + (Bench.gives(team, "portal") if one and one.from != "" else 0.0), 3.0, 99.0)


func _grade(one: BseRace, school: String, topic: String, team: Team) -> float:
	match topic:
		"playing_time":
			return _minutes(one, school, (_players[one.id] as Player).exact_overall())
		"winning":
			return clampf(team.prestige * 0.62 + team.win_share() * 32.0 + (10.0 if team.rank > 0 else 0.0), 5.0, 99.0)
		"home":
			return clampf(100.0 - BseStates.miles(one.region, team.state) / 19.0, 5.0, 99.0)
		"coach":
			return float(team.coach.overall())
		"campus":
			return float(team.campus)
		"facilities":
			return float(team.facilities)
		"spotlight":
			return clampf(team.prestige * 0.5 + league.conference(team.conference)["strength"] * 0.4 + (12.0 if team.rank > 0 else 0.0), 5.0, 99.0)
		"development":
			return float(team.coach.teaching)
	return 50.0


## The same for the screens. How good he is only shows once he is scouted, so until then it goes by what people say.
func seen_grade(one: BseRace, school: String, topic: String) -> float:
	var trail := league.trail
	if topic != "playing_time" or one.from != "" or known(one) >= 0.85:
		return trail.grade(one, school, topic)
	var fair := _minutes(one, school, ProspectGrade.LOWEST_OF_BEST - ProspectGrade.STEP * ProspectGrade.index(_players[one.id], ProspectGrade.OVERALL))
	return maxf(fair, 0.95 * float(trail.word.get(school, 70.0))) if one.sides.get(school, {}).get("promise", false) else fair


## How much somebody this good would play: fewer minutes for everybody better who is still there.
func _minutes(one: BseRace, school: String, skill: float) -> float:
	var ahead := 0.0
	var group: Array = POSITION_GROUP[one.position]
	var stay: Dictionary = _team(school)["at"]
	for i in group.size():
		for other: float in stay.get(group[i], []):
			# A little better counts a little, much better counts fully.
			ahead += clampf((other - skill - 1.0) / 4.0, 0.0, 1.0) * (1.0 if i == 0 else 0.75)
	for other: BseRace in league.trail.class_of(school):
		ahead += float(other.position == one.position and other != one) * 0.8
	return clampf(98.0 - ahead * 19.0, 8.0, 98.0)


## Who is still there next season.
func _team(school: String) -> Dictionary:
	if not _next.has(school):
		var at := {}
		var stay := 0
		for player: Player in (_teams[school] as Team).roster:
			if player.years_left() > 0:
				stay += 1
				at.get_or_add(player.position, []).append(player.exact_overall())
		_next[school] = {"stay": stay, "at": at}
	return _next[school]


func openings(school: String) -> int:
	return maxi(int(league.rules.get("scholarships", 13)) - int(_team(school)["stay"]), 0)


func need(school: String, position: String) -> float:
	var there: int = (_team(school)["at"].get(position, []) as Array).size()
	for one: BseRace in league.trail.class_of(school):
		there += int(one.position == position)
	return clampf((2.6 - there) / 2.6, -0.5, 1.0) * 22.0


func recruiter(school: String) -> float:
	return clampf((_teams[school] as Team).coach.recruiting + Bench.gives(_teams[school], "sway") * 240.0, 25.0, 120.0)


func warmth() -> float:
	return Difficulty.warmth(league)


func restless() -> float:
	return 2.5


func points() -> int:
	return points_of(user())


func points_of(school: String) -> int:
	return snappedi(roundi(int(league.rules.get("recruiting_points", 500)) * (1.0 + Bench.gives(_teams.get(school), "points"))), 5)


## Points for looks before the season.
func looks() -> int:
	return roundi(int(league.rules.get("recruiting_points", 500)) * 0.08 * (1.0 + Bench.gives(league.user_team, "looks"))) * 10


func eye() -> float:
	return 1.0 + Bench.gives(league.user_team, "scouting")


func roads(school: String) -> float:
	return 1.0 + Bench.gives(_teams[school], "roads")


func before_season() -> bool:
	return league.phase == League.PRESEASON


func visits() -> int:
	return int(league.rules.get("visits", 6)) + roundi(Bench.gives(league.user_team, "visits"))


func next_visit() -> int:
	var days := visit_days(1)
	return days[0].day if not days.is_empty() else -1


## The user's next home games.
func visit_days(most: int) -> Array[Fixture]:
	var found: Array[Fixture] = []
	for fixture in league.fixtures:
		if fixture.result == null and fixture.day >= league.day and fixture.home == league.user_team and not fixture.neutral:
			found.append(fixture)
			if found.size() >= most:
				break
	return found


## For newcomers alone, in thousands a year. What the others get comes out of another pot.
func fund(school: String) -> float:
	return (150.0 + 2850.0 * pow(reach(school), 1.7)) * (1.0 + Bench.gives(_teams[school], "money"))


func opinion(one: BseRace) -> float:
	return Recruiting.public_value(_players[one.id])


func truth(one: BseRace) -> float:
	var player: Player = _players[one.id]
	return Recruiting.public_value(player) - player.scout_error


func known(one: BseRace) -> float:
	return (_players[one.id] as Player).scouted


func learn(one: BseRace, share: float) -> void:
	Recruiting.scout(_players[one.id], share)


func name_of(one: BseRace) -> String:
	return (_players[one.id] as Player).full_name()


func what_of(one: BseRace) -> String:
	var what: String = Player.POSITION_NAMES[one.position].to_lower()
	return "%d-star %s" % [one.stars, what] if one.from == "" else "%s from %s" % [what, school_name(one.from)]


func tell(text: String, one: BseRace, school: String, mine: bool) -> void:
	var about: Team = _teams.get(school)
	if mine and league.user_team:
		league.add_news(text, [league.user_team] if about == null or about == league.user_team else [about, league.user_team])
	league.wire.push_front({"day": league.day, "text": text, "player": one.id, "team": school})
	if league.wire.size() > 60:
		league.wire.pop_back()


func reranked() -> void:
	for one in league.recruits:
		if one.from == "":
			one.player.stars = one.race.stars
