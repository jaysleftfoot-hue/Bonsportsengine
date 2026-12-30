extends "res://tests/test_base.gd"
## Goalie IQ, butterfly and stand-up: they are part of the overall, older goalies get them without changing theirs, and each
## stops the shots it should. Add `-- data` for all but the games, or `-- worth` and a
## number from 0 to 5 for one kind of goalie only, or `-- draft` for goalies in draft classes.

const GAMES := 2000


func _initialize() -> void:
	var part := "" if OS.get_cmdline_user_args().is_empty() else OS.get_cmdline_user_args()[0]
	if part in ["", "data"]:
		_test_overall()
		_test_older()
		_test_style()
		_test_growing_old()
	if part in ["", "worth"]:
		_test_worth()
	if part in ["", "draft"]:
		_test_draft()
	_finish()


func _goalies(league: League) -> Array[Player]:
	var found: Array[Player] = []
	for team in league.teams:
		found.append_array(team.everyone().filter(func(player: Player) -> bool: return player.is_goalie()))
	return found


func _test_overall() -> void:
	var weights: Dictionary = Player.OVERALL_WEIGHTS["G"]
	_check(weights.has_all(Player.GOALIE_CRAFT) and weights.values().max() == weights["goalie_iq"], "all three count towards the overall, and goalie IQ the most")
	for parts: Dictionary in [Goaltending.FAR, Goaltending.CLOSE, Goaltending.AROUND, Goaltending.ALONE]:
		var total := 0.0
		for key: String in parts:
			total += float(parts[key])
		_check(is_equal_approx(total, 1.0) and weights.has_all(parts.keys()), "the parts of a save add up")
	var goalies := _goalies(_new_league(3))
	_check(goalies.all(func(player: Player) -> bool: return player.ratings.has_all(Player.GOALIE_CRAFT)), "every goalie has them (%d)" % goalies.size())
	var goalie := goalies[0]
	var before := goalie.overall()
	for key in Player.GOALIE_CRAFT:
		var was := int(goalie.rating(key))
		goalie.set_rating(key, was - 20)
		_check(goalie.overall() < before, "20 points less %s takes %d off his overall" % [Player.rating_title(key), before - goalie.overall()])
		goalie.set_rating(key, was)
	var skater := _new_league(3).teams[0].depth("C")[0]
	_check(not Player.GOALIE_CRAFT.any(func(key: String) -> bool: return skater.ratings.has(key)), "skaters don't have them")


## From an old save, an old farm row and a roster file.
func _test_older() -> void:
	var worst := 0
	var same := true
	var spread := {"goalie_iq": [], "butterfly": [], "stand_up": []}
	for goalie in _goalies(_new_league(4)):
		var data := goalie.to_dict()
		for key in Player.GOALIE_CRAFT:
			(data["ratings"] as Dictionary).erase(key)
		var old: Dictionary = data["ratings"]
		var overall := roundi((float(old["reflexes"]) * 5.0 + float(old["positioning"]) * 5.0 + float(old["rebounds"]) * 2.0) / 12.0)
		var read := Player.from_dict(data)
		worst = maxi(worst, absi(read.overall() - overall))
		same = same and read.ratings == Player.from_dict(data).ratings and Player.from_dict(goalie.to_dict()).ratings == goalie.ratings
		var row := World._to_row(goalie)
		_ok(World._from_row(row).ratings == goalie.ratings, "a farm goalie keeps his ratings")
		row[12] = (row[12] as Array).slice(0, 3)
		worst = maxi(worst, absi(World._from_row(row).overall() - overall))
		for key: String in spread:
			spread[key].append(absf(read.rating(key) - overall))
	_check(worst <= 1, "goalies from older saves get them and keep their overall (at most %d off)" % worst)
	_check(same, "the same ones every time, and saved ones stay")
	var apart := func(key: String) -> float: return spread[key].reduce(func(sum: float, value: float) -> float: return sum + value, 0.0) / spread[key].size()
	_check(apart.call("goalie_iq") > 2.0 and apart.call("stand_up") > 3.0, "and they differ from each other (%.1f, %.1f and %.1f points from the overall)" % [apart.call("goalie_iq"), apart.call("butterfly"), apart.call("stand_up")])


func _ok(passed: bool, what: String) -> void:
	if not passed:
		_check(false, what)


func _test_style() -> void:
	var goalie := _goalies(_new_league(5))[0]
	for key: String in Player.GOALIE_RATINGS:
		goalie.set_rating(key, 75)
	for key: String in goalie.tendencies:
		goalie.tendencies[key] = 50
	goalie.set_rating("butterfly", 88)
	var down := goalie.style()
	goalie.set_rating("butterfly", 66)
	goalie.set_rating("stand_up", 88)
	_check(down == "Butterfly goalie" and goalie.style() == "Stand-up goalie", "his style follows what he is good at: %s, %s" % [down, goalie.style()])
	var kinds := {}
	for seed_number in 3:
		for each in _goalies(_new_league(10 + seed_number)):
			kinds[each.style()] = int(kinds.get(each.style(), 0)) + 1
	_check(kinds.size() >= 6 and kinds.values().max() < kinds.values().reduce(func(sum: int, value: int) -> int: return sum + value, 0) / 2, "a league has all kinds: %s" % kinds)
	goalie.set_rating("goalie_iq", 60)
	var dull := Sense.level(goalie, "reads")
	goalie.set_rating("goalie_iq", 90)
	_check(Sense.level(goalie, "reads") > dull + 20.0, "goalie IQ is most of how he reads the play")


func _test_growing_old() -> void:
	var change := {}
	var goalies := _goalies(_new_league(6))
	for goalie in goalies:
		var before := goalie.ratings.duplicate()
		var rng := RandomNumberGenerator.new()
		rng.seed = goalie.id
		Development._change_ratings(goalie, -1.0, 1.0, rng, true)
		for key in Player.GOALIE_RATINGS:
			change[key] = float(change.get(key, 0.0)) + (goalie.rating(key) - float(before[key])) / goalies.size()
	_check(change["goalie_iq"] > change["reflexes"] + 0.3, "a veteran's head goes last (IQ %+.2f, reflexes %+.2f a year)" % [change["goalie_iq"], change["reflexes"]])


# --- Games ---

func _one_goalie(team: Team, id: String, changes: Dictionary) -> Team:
	var twin := Team.from_dict(JSON.parse_string(JSON.stringify(team.to_dict())))
	twin.id = id
	twin.backup_chance = 0.0
	for player in team.roster:
		if player.is_goalie() and player != team.depth("G")[0]:
			continue
		var copy := Player.from_dict(player.to_dict())
		copy.id += 1000000 if id == "A" else 2000000
		twin.roster.append(copy)
	var goalie := twin.depth("G")[0]
	for key in Player.GOALIE_RATINGS:
		goalie.set_rating(key, 78 + int(changes.get(key, 0)))
	for key: String in goalie.tendencies:
		goalie.tendencies[key] = 50
	for key: String in goalie.sense:
		goalie.sense[key] = 72
	return twin


## His save percentage and the share of games won, against a usual goalie.
func _play(league: League, changes: Dictionary) -> Dictionary:
	var team := _one_goalie(league.teams[0], "A", changes)
	var usual := _one_goalie(league.teams[0], "B", {})
	var goalie := team.depth("G")[0]
	var counts: Array = []
	counts.resize(GAMES)
	var work := WorkerThreadPool.add_group_task(func(i: int) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = i * 104729 + 7
		var mine := i % 2
		var result := GameSim.play(team if mine == 0 else usual, usual if mine == 0 else team, league.rules, rng)
		var line: Dictionary = result.box[goalie.id]
		counts[i] = {"won": 1.0 if result.winner() == mine else 0.0, "sv": line.get("sv", 0), "ga": line.get("ga", 0)}, GAMES, 4)
	WorkerThreadPool.wait_for_group_task_completion(work)
	var total := {}
	for found: Dictionary in counts:
		Player.add_totals(total, found)
	return {"overall": goalie.overall(), "wins": float(total["won"]) / GAMES, "saves": Player.save_percentage(total)}


## What each does, and that goalies with the same overall are worth the same whatever it is made of.
func _test_worth() -> void:
	var gain := func(key: String, parts: Dictionary) -> float: return float(parts.get(key, 0.0))
	_check(gain.call("stand_up", Goaltending.FAR) > gain.call("stand_up", Goaltending.CLOSE) * 2.0, "stand-up helps most from far out")
	_check(gain.call("butterfly", Goaltending.CLOSE) > gain.call("butterfly", Goaltending.FAR) * 2.0, "butterfly helps most in close")
	var only := int(OS.get_cmdline_user_args()[1]) if OS.get_cmdline_user_args().size() > 1 else -1
	var league := _new_league(4)
	var kinds: Array[Dictionary] = [{"goalie_iq": 16, "reflexes": -12, "positioning": -12}, {"goalie_iq": -14, "butterfly": 14, "stand_up": 14}, {"butterfly": 12, "stand_up": -24}, {"butterfly": -10, "stand_up": 20}, {"rebounds": 16, "reflexes": -12}]
	for i in kinds.size():
		if only >= 0 and only != i:
			continue
		var one := _play(league, kinds[i])
		_check(one["overall"] == 78 and absf(one["wins"] - 0.5) < 0.035, "%s: overall %d, wins %.1f%%, saves %.4f" % [kinds[i], one["overall"], one["wins"] * 100.0, one["saves"]])
	if only < 0 or only == 5:
		var clever := _play(league, {"goalie_iq": 20})
		_check(clever["wins"] > 0.51, "20 points of goalie IQ win games: %.1f%%, saves %.4f" % [clever["wins"] * 100.0, clever["saves"]])


## In a draft class goalies are few, seldom go early, and look neither better nor worse than they are next to skaters.
func _test_draft() -> void:
	const CLASSES := 40
	const SIZE := 292
	var league := _new_league(11)
	var goalies := 0
	var first_round := 0
	var picked := 0
	var bias := {true: [], false: []}
	# How many have a grade of B+ or better: goalies and everybody, with and without scouting.
	var good := {0: [0, 0], Scouting.FULL: [0, 0]}
	for i in CLASSES:
		var players := Draft.make_class(league, SIZE)
		Draft.sort_by_scouts(league, players)
		for place in players.size():
			var player := players[place]
			bias[player.is_goalie()].append(float(player.scouted_potential() - player.potential))
			for known: int in good:
				player.scouted = known
				if player.potential_level() >= PotentialGrade.level(83):
					good[known][0] += int(player.is_goalie())
					good[known][1] += 1
			if player.is_goalie():
				goalies += 1
				first_round += int(place < league.teams.size())
				picked += int(place < league.teams.size() * Draft.rounds(league))
	var share := goalies / float(CLASSES * SIZE)
	var of_picks := picked / float(CLASSES * league.teams.size() * Draft.rounds(league))
	_check(of_picks > 0.07 and of_picks < 0.115, "%.1f%% of the picks are goalies" % (of_picks * 100.0))
	_check(first_round > 0 and first_round <= CLASSES * 1.2, "one goes in the first round every %.1f years" % (CLASSES / maxf(first_round, 1.0)))
	for known: int in good:
		_check(good[known][0] <= good[known][1] * share * 1.3, "%s, goalies have %d of the %d best grades" % ["fully scouted" if known > 0 else "with no scouting", good[known][0], good[known][1]])
	var average := func(values: Array) -> float: return values.reduce(func(sum: float, value: float) -> float: return sum + value, 0.0) / values.size()
	_check(absf(average.call(bias[true]) - average.call(bias[false])) < 1.0, "people are as wrong about goalies as about skaters (%.1f and %.1f points)" % [average.call(bias[true]), average.call(bias[false])])
	# A save from before this has goalies who look too good.
	var data := league.to_dict()
	var level := func(from: League) -> float: return average.call(from.draft.prospects.filter(func(player: Player) -> bool: return player.is_goalie()).map(func(player: Player) -> float: return float(player.potential)))
	var now: float = level.call(League.from_dict(data))
	_check(is_equal_approx(now, level.call(league)), "a saved class stays as it is")
	data["draft"].erase("goalie_gap")
	_check(level.call(League.from_dict(data)) < now - 4.0, "goalies in a class from an older save come down to the others")
