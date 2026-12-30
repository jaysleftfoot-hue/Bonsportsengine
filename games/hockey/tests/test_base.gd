extends SceneTree
## Shared helpers for the test scripts.

var _failures := 0


func _finish() -> void:
	print("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(passed: bool, what: String) -> void:
	print("PASS  " if passed else "FAIL  ", what)
	if not passed:
		_failures += 1


func _new_league(league_seed := 1) -> League:
	var league := LeagueLoader.new().load_pack(LeagueLoader.DEFAULT_PACK, league_seed)
	league.luck.seed = league_seed
	return league


## A league of any size, made from the default pack. Extra teams get new ids.
## Without conferences unless there are at least 8 teams.
func _league_of(size: int, league_seed := 1, rules := {}) -> League:
	var loader := LeagueLoader.new()
	var data := loader.read_pack(LeagueLoader.DEFAULT_PACK)
	var teams: Array = data["teams"]
	var listed := teams.size()
	while teams.size() < size:
		var copy: Dictionary = teams[teams.size() % listed].duplicate()
		copy["id"] = "T%d" % teams.size()
		teams.append(copy)
	# Fewer teams than in the pack are taken evenly from its divisions, or from the top for a tiny league.
	data["teams"] = range(size).map(func(i: int) -> Dictionary: return teams[i if size < 8 else i * teams.size() / size])
	if size < 8:
		for team: Dictionary in data["teams"]:
			team.erase("conference")
			team.erase("division")
	(data["rules"] as Dictionary).merge(rules, true)
	var league := loader.build(data, LeagueLoader.DEFAULT_PACK, league_seed)
	if league == null:
		print("      ", loader.error)
	else:
		league.luck.seed = league_seed
	return league


## Moves a league on by one step, doing the user's jobs like a computer team would.
func _step(league: League) -> void:
	if league.has_games_left() and league.phase != League.PRESEASON:
		league.sim_until(league.day + 5)
		return
	SeasonCycle.let_assistant_handle(league)
	SeasonCycle.advance(league)


func _play_until(league: League, year: int, phase: String) -> void:
	while league.year < year or league.phase != phase:
		_step(league)


## A saved and loaded copy.
func _copy(league: League) -> League:
	var path := "user://test_save_%d.json" % OS.get_process_id()
	league.save(path)
	var copy := League.load_save(path)
	DirAccess.remove_absolute(path)
	# Saves leave this out on purpose, but here both have to play the same games.
	copy.luck.seed = league.luck.seed
	copy.luck.state = league.luck.state
	return copy


## Watches one of today's games with the same luck it would get if the day were simulated.
func _watch(league: League, fixture: Fixture) -> GameResult:
	var luck := RandomNumberGenerator.new()
	luck.seed = league.luck.seed
	luck.state = league.luck.state
	for other in league.fixtures:
		if other.day == league.day and other.result == null:
			var game_seed := luck.randi()
			if other == fixture:
				league._watched[fixture] = league.play_with(fixture, game_seed, true)
	return league.play(fixture)


## Everything about a league as text, to compare two of them.
func _state(league: League) -> String:
	return JSON.stringify(JSON.parse_string(JSON.stringify(league.to_dict(), "", true, true)), "", true, true)


## Problems that should never happen, such as a player on two teams.
func _broken_rules(league: League) -> Array[String]:
	var broken: Array[String] = []
	var seen := {}
	var groups: Array = [["free agents", league.free_agents]]
	for team in league.teams:
		groups.append([team.id, team.everyone()])
	if league.draft:
		groups.append(["draft class", league.draft.prospects])
	for group: Array in groups:
		for player: Player in group[1]:
			if seen.has(player.id):
				broken.append("%s is with %s and %s" % [player.full_name(), seen[player.id], group[0]])
			seen[player.id] = group[0]
	var picks := {}
	for pick in league.picks:
		var key := "%d/%d/%s" % [pick.year, pick.draft_round, pick.original.id]
		if picks.has(key) or not pick.owner in league.teams:
			broken.append("pick %s is wrong" % key)
		picks[key] = true
	for pick_year in range(league.draft.year + 1, league.draft.year + int(league.rules["future_pick_years"]) + 1):
		for draft_round in range(1, Draft.rounds(league) + 1):
			for team in league.teams:
				if not picks.has("%d/%d/%s" % [pick_year, draft_round, team.id]):
					broken.append("the %d round %d pick of %s is gone" % [pick_year, draft_round, team.id])
	if league.phase in [League.SEASON, League.PLAYOFFS]:
		for team in league.teams:
			for problem in Rosters.season_problems(league, team):
				broken.append("%s: %s" % [team.id, problem])
			var lineup := team.lineup(RandomNumberGenerator.new())
			var skaters := {}
			for unit: Array in lineup["forwards"] + lineup["defense"]:
				for player: Player in unit:
					if player:
						skaters[player.id] = true
			if skaters.size() != 18 or not (lineup["goalie"] as Player).is_goalie():
				broken.append("%s can't fill its lines" % team.id)
	return broken


## A skater's ratings as saves had them before they were split into parts, but for those in `without`.
func _old_ratings(player: Player, without: Array = []) -> Dictionary:
	var ratings := {}
	for key: String in Skills.OLD:
		if not key in without:
			ratings[key] = roundi(player.rating(key))
	return ratings


## The overall those ratings meant.
func _old_overall(ratings: Dictionary, position: String) -> int:
	var total := 0.0
	var weights := 0.0
	for key: String in Player.OLD_WEIGHTS[position]:
		if ratings.has(key):
			total += float(ratings[key]) * float(Player.OLD_WEIGHTS[position][key])
			weights += float(Player.OLD_WEIGHTS[position][key])
	return roundi(total / weights)
