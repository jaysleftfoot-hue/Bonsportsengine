extends SceneTree
## Checks the levels teams start at.
##   godot --headless --path . --script res://tests/level_tests.gd

var _failed := 0


func _initialize() -> void:
	var data := LeagueLoader.new().read_pack(LeagueLoader.DEFAULT_PACK)
	data["world"] = false
	var contenders := {}
	var before: League
	for league_seed in range(1, 5):
		var league := _build(data, league_seed)
		var counts := {}
		var strengths := {}
		var spent := {}
		for team in league.teams:
			counts[team.level] = int(counts.get(team.level, 0)) + 1
			(strengths.get_or_add(team.level, []) as Array).append(team.strength())
			(spent.get_or_add(team.level, []) as Array).append(float(league.payroll(team)) / league.salary_cap())
			if team.level == "contender":
				contenders[team.id] = true
		_check(counts == {"contender": 8, "middle": 12, "needs_help": 6, "dumpster_fire": 6}, "8, 12, 6 and 6 teams (%s)" % counts)
		var in_order := true
		for i in 3:
			in_order = in_order and strengths[TeamLevels.LEVELS[i]].min() >= strengths[TeamLevels.LEVELS[i + 1]].max()
		_check(in_order, "every team is stronger than every team a level below")
		_check(spent["dumpster_fire"].min() > 0.9 and spent["dumpster_fire"].max() <= 1.0, "dumpster fires have hardly any cap space (%.2f to %.2f)" % [spent["dumpster_fire"].min(), spent["dumpster_fire"].max()])
		_check(spent["needs_help"].max() < 0.93, "teams that need help have room (%.2f at most)" % spent["needs_help"].max())
		_check(league.teams.all(func(team: Team) -> bool: return Rosters.season_problems(league, team).is_empty()), "no team breaks the cap or roster rules")
		_check(league.teams.all(func(team: Team) -> bool: return Player.POSITIONS.all(func(position: String) -> bool: return team.depth(position).size() >= league.quota(position))), "every roster is full")
		var bands_fit := true
		for team in league.teams:
			var band: Array = TeamLevels.OVERALLS[team.level]
			if team.overall() > band[0] or team.overall() < band[1]:
				bands_fit = false
				print(team.id, " ", team.level, " ", team.overall(), " ", team.strength())
		_check(bands_fit, "every overall fits its level")
		before = league
	_check(contenders.size() > 14, "other teams are good in other leagues (%d different contenders in 4)" % contenders.size())

	var loaded := League.from_dict(JSON.parse_string(JSON.stringify(before.to_dict(), "", true, true)))
	_check(loaded.teams.map(func(team: Team) -> int: return team.overall()) == before.teams.map(func(team: Team) -> int: return team.overall()), "overalls survive saving and loading")
	var best := loaded.teams[0]
	for team in loaded.teams:
		best = team if team.overall() > best.overall() else best
	var overall := best.overall()
	for player in best.roster:
		for key: String in player.ratings:
			player.set_rating(key, mini(roundi(player.rating(key)) + 3, 99))
	_check(best.overall() > overall and best.overall() <= 95, "better players make a better team (%d to %d)" % [overall, best.overall()])

	var again := _build(data, 4)
	_check(again.teams.map(func(team: Team) -> String: return team.level) == before.teams.map(func(team: Team) -> String: return team.level), "the same seed gives the same levels")
	data["teams"][0]["level"] = "dumpster_fire"
	data["teams"][1]["level"] = "contender"
	var league := _build(data, 9)
	_check(league.teams[0].level == "dumpster_fire" and league.teams[1].level == "contender" and league.teams[1].strength() > league.teams[0].strength(), "a team can ask for a level")
	data["teams"][0]["level"] = "awful"
	_check(LeagueLoader.new().build(data, LeagueLoader.DEFAULT_PACK, 1) == null, "an unknown level is refused")
	data["teams"][0].erase("level")
	data["teams"][1].erase("level")
	data["teams"] = data["teams"].slice(0, 10)
	league = _build(data, 2)
	_check(league.teams.filter(func(team: Team) -> bool: return team.level == "contender").size() in [2, 3], "smaller leagues get fewer of each")
	data.erase("team_levels")
	_check(_build(data, 2).teams.all(func(team: Team) -> bool: return team.level == ""), "a league can do without levels")
	print("ALL PASSED" if _failed == 0 else "%d FAILED" % _failed)
	quit(_failed)


func _build(data: Dictionary, league_seed: int) -> League:
	return LeagueLoader.new().build(data, LeagueLoader.DEFAULT_PACK, league_seed)


func _check(is_right: bool, what: String) -> void:
	print("PASS  " if is_right else "FAIL  ", what)
	if not is_right:
		_failed += 1