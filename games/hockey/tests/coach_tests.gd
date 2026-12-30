extends SceneTree
## Checks the coaches and how the starting prospects are spread.
##   godot --headless --path . --script res://tests/coach_tests.gd
## Add "-- games" to play a lot of games with a good and a bad coach instead.

var _failed := 0


func _initialize() -> void:
	var data := LeagueLoader.new().read_pack(LeagueLoader.DEFAULT_PACK)
	data["world"] = false
	if "games" in OS.get_cmdline_user_args():
		_play(LeagueLoader.new().build(data, LeagueLoader.DEFAULT_PACK, 6))
		_finish()
		return
	var coaches := {}
	var places := {}
	var league: League
	for league_seed in range(1, 7):
		league = LeagueLoader.new().build(data, LeagueLoader.DEFAULT_PACK, league_seed)
		for team in league.teams:
			(coaches.get_or_add(team.level, []) as Array).append(Staff.level(team.coach))
			(places.get_or_add(team.level, []) as Array).append(TeamLevels.prospect_place(league, team))
	var means: Array[float] = []
	for level in TeamLevels.LEVELS:
		means.append(_mean(coaches[level]))
		print("%s: coaches %d to %d, average %.1f; prospects %s to %s, average place %.1f" % [level, coaches[level].min(), coaches[level].max(), means[-1], places[level].min(), places[level].max(), _mean(places[level])])
	_check(means[0] > means[1] and means[1] > means[2] and means[2] > means[3], "better teams usually have better coaches")
	_check(coaches["dumpster_fire"].max() > means[0] and coaches["contender"].min() < means[1], "but not always")
	_check(places["dumpster_fire"].min() <= 8 and places["needs_help"].max() >= 20, "any team can have good or bad prospects")
	_check(_mean(places["needs_help"]) < _mean(places["dumpster_fire"]), "teams that need help usually have better ones than dumpster fires")
	var again := LeagueLoader.new().build(data, LeagueLoader.DEFAULT_PACK, 6)
	_check(_all(again) == _all(league), "the same seed gives the same coaches")
	var loaded := League.from_dict(JSON.parse_string(JSON.stringify(league.to_dict(), "", true, true)))
	_check(_all(loaded) == _all(league), "coaches survive saving and loading")
	var old := league.to_dict()
	for entry: Dictionary in old["teams"]:
		entry.erase("coach")
	_check(League.from_dict(JSON.parse_string(JSON.stringify(old, "", true, true))).teams.all(func(team: Team) -> bool: return team.coach != null and team.coach.xp >= 0), "a save from before gets coaches")
	for year in 8:
		league.year += 1
		Coach.new_year(league)
	_check(_all(league) != _all(loaded) and league.teams.all(func(team: Team) -> bool: return team.coach != null and team.coach.age < 80), "old coaches are followed by new ones")
	data["teams"][0]["coach"] = {"name": "Test Person", "tactics": 91}
	var own := LeagueLoader.new().build(data, LeagueLoader.DEFAULT_PACK, 3).teams[0].coach
	_check(own.name == "Test Person" and own.tactics == 91 and own.teaching >= 40 and own.age > 0, "a team can bring its own coach")
	data["teams"][0]["coach"] = {"name": "Test Person", "tactics": 900}
	_check(LeagueLoader.new().build(data, LeagueLoader.DEFAULT_PACK, 3) == null, "an impossible coach is refused")
	_finish()


func _finish() -> void:
	print("ALL PASSED" if _failed == 0 else "%d FAILED" % _failed)
	quit(_failed)


## The same two rosters, once with the best and once with the worst coach.
func _play(league: League) -> void:
	var team := league.teams[0]
	var other := league.teams[1]
	var before := team.coach
	other.coach = null
	var goals := [0, 0]
	for i in 2:
		team.coach = Coach.from_dict({"name": before.name, "age": 50, "tactics": 74, "teaching": 74, "motivation": [99, 45][i]})
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		for game in 1000:
			var result := GameSim.play(team, other, league.rules, rng)
			goals[i] += result.goals[0] - result.goals[1]
	print("goal difference in 1000 games: %d with the best motivator, %d with the worst" % goals)
	_check(goals[0] > goals[1], "a better coach wins more")
	team.coach = before


func _all(league: League) -> Array:
	return league.teams.map(func(team: Team) -> Dictionary: return team.coach.to_dict())


func _mean(values: Array) -> float:
	return values.reduce(func(total: float, value: int) -> float: return total + value, 0.0) / values.size()


func _check(is_right: bool, what: String) -> void:
	print("PASS  " if is_right else "FAIL  ", what)
	if not is_right:
		_failed += 1