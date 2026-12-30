extends "res://tests/test_base.gd"
## Checks the shooting hand: who has which, what it does, and that it gives nobody a free advantage.
## Run from the project folder with:
##   godot --headless --path . --script res://tests/handedness_tests.gd
## Add "-- 40000" to play that many games for the balance check.


func _initialize() -> void:
	_test_shares()
	_test_missing_hands()
	_test_effects()
	_test_lineups()
	_test_roster_files()
	_test_balance()
	_finish()


func _test_shares() -> void:
	var left := {}
	var total := {}
	for league_seed in 4:
		var league := _new_league(league_seed)
		for team in league.teams:
			for player in team.everyone():
				var group := "G" if player.is_goalie() else player.position
				total[group] = int(total.get(group, 0)) + 1
				left[group] = int(left.get(group, 0)) + (1 if player.hand() == "L" else 0)
	var skaters := 0
	var left_skaters := 0
	for position: String in ["C", "LW", "RW", "D"]:
		skaters += int(total[position])
		left_skaters += int(left[position])
	var share := left_skaters / float(skaters)
	_check(share > 0.58 and share < 0.67, "%d%% of skaters shoot left" % roundi(share * 100))
	_check(left["LW"] / float(total["LW"]) > 0.7 and left["RW"] / float(total["RW"]) < 0.45, "wingers mostly suit their side")
	_check(left["G"] / float(total["G"]) > 0.84, "%d%% of goalies catch left" % roundi(left["G"] * 100.0 / total["G"]))


func _test_missing_hands() -> void:
	var data := _new_league().teams[0].roster[3].to_dict()
	data.erase("shoots")
	var first := Player.from_dict(data).shoots
	var same := range(20).all(func(_i: int) -> bool: return Player.from_dict(data).shoots == first)
	_check(first in ["L", "R"] and same, "a player saved without a hand always gets the same one")
	var left := 0
	for i in 1000:
		left += 1 if Player.from_dict({"id": i, "first_name": "Bo", "last_name": "Stone", "position": "C"}).shoots == "L" else 0
	_check(left > 620 and left < 780, "with the usual mix (%d of 1000 centers shoot left)" % left)
	var goalie := Player.new()
	goalie.position = "G"
	goalie.shoots = "R"
	_check(goalie.hand() == "L", "a goalie with the stick in his right hand catches left")


func _test_effects() -> void:
	var player := Player.new()
	var rules := LeagueLoader.DEFAULT_RULES
	player.shoots = "R"
	for slot: String in ["RW", "RD", "C", "G"]:
		_check(Handedness.multipliers(player, slot, rules).values() == [1.0, 1.0, 1.0], "a right shot is normal at %s" % slot)
	var wing := Handedness.multipliers(player, "LW", rules)
	var defense := Handedness.multipliers(player, "LD", rules)
	_check(wing["shooting"] > 1.0 and wing["passing"] < 1.0 and wing["defending"] < 1.0, "and trades passing and defending for shooting on the left wing")
	_check(defense["shooting"] > 1.0 and defense["passing"] < 1.0 and defense["defending"] < 1.0, "and on left defense")
	_check(Handedness.multipliers(player, "LW", rules.merged({"shooting_hand_matters": false}, true))["shooting"] == 1.0, "a league can switch it off")
	_check(Handedness.multipliers(player, "LW", rules.merged({"off_wing": {"shooting": 10}}, true))["shooting"] == 1.1, "or change the numbers")
	_check(Handedness.multipliers(player, "LW", {})["shooting"] > 1.0, "rules from before this existed work")
	_check(Handedness.note(player, "LW", rules) == "Off wing: a little better at shooting, a little worse at passing and defending", "the note explains it")


func _defender(id: int, overall: int, hand: String) -> Player:
	var player := Player.new()
	player.id = id
	player.position = "D"
	player.shoots = hand
	player.side = "LD" if hand == "L" else "RD"
	player.contract_years = 1
	for key in Player.SKATER_RATINGS:
		player.set_rating(key, overall)
	return player


func _pairs(defenders: Array[Player]) -> Array:
	var team := _new_league().teams[0]
	for player in team.everyone():
		if player.position == "D":
			Rosters.leave(team, player)
	team.roster.append_array(defenders)
	return team.lineup(RandomNumberGenerator.new())["defense"]


func _test_lineups() -> void:
	var pairs := _pairs([_defender(9001, 80, "R"), _defender(9002, 79, "L"), _defender(9003, 75, "L"), _defender(9004, 74, "R"),
		_defender(9005, 70, "R"), _defender(9006, 69, "L"), _defender(9007, 68, "L")])
	var ids := pairs.map(func(pair: Array) -> Array: return pair.map(func(player: Player) -> int: return player.id))
	_check(ids == [[9002, 9001], [9003, 9004], [9006, 9005]], "close defensemen are put on their natural sides")
	pairs = _pairs([_defender(9001, 85, "L"), _defender(9002, 84, "L"), _defender(9003, 76, "L"), _defender(9004, 75, "L"),
		_defender(9005, 72, "L"), _defender(9006, 71, "L"), _defender(9007, 60, "R")])
	var top: Array = pairs[0].map(func(player: Player) -> int: return player.id)
	var bench := pairs.all(func(pair: Array) -> bool: return pair.all(func(player: Player) -> bool: return player.id != 9007))
	_check(top == [9001, 9002] and bench, "a clearly better player keeps his place whatever his hand")


func _test_roster_files() -> void:
	var path := "user://test_hands_%d.csv" % OS.get_process_id()
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("team,name,position,Shoots/Catches\nHFX,Bo Stone,C,RIGHT\nHFX,Al Berg,G,left\nHFX,Cy Park,LW,both\nHFX,Di Voss,D,\n")
	file.close()
	var read := RosterFile.read(path)
	DirAccess.remove_absolute(path)
	var players: Array = read.squads["HFX"]["players"]
	_check(players[0]["shoots"] == "R" and players[1]["shoots"] == "R", "a roster file can say who shoots right and who catches left")
	_check(read.problems.size() == 1 and "\"both\" isn't a hand. Use L or R" in read.problems[0] and not players[2].has("shoots") and not players[3].has("shoots"),
		"anything else is explained and a hand is chosen")
	var league := _new_league()
	var copy := _copy(league)
	_check(range(league.teams[0].roster.size()).all(func(i: int) -> bool: return league.teams[0].roster[i].shoots == copy.teams[0].roster[i].shoots), "hands are saved")


## Two copies of the same team play each other, one with every winger (then defenseman) on the wrong side.
func _test_balance() -> void:
	var args := OS.get_cmdline_user_args()
	var games := int(args[0]) if not args.is_empty() else 4000
	var league := _new_league(8)
	for kind: String in ["wingers", "defensemen"]:
		var teams: Array[Team] = [Team.from_dict({"id": "A", "tactics": Tactics.complete({})}), Team.from_dict({"id": "B", "tactics": Tactics.complete({})})]
		for side in 2:
			teams[side].backup_chance = 0.0
			for player in league.teams[2].roster:
				var twin := Player.from_dict(player.to_dict())
				# Lines are set by hand, so that only the hand differs.
				var left := twin.position == "LW" or (twin.position == "D" and league.teams[2].depth("D").find(player) % 2 == 0)
				var natural := "L" if left else "R"
				var wrong := side == 1 and (twin.position in ["LW", "RW"] if kind == "wingers" else twin.position == "D")
				twin.shoots = natural if not wrong else ("R" if left else "L")
				teams[side].roster.append(twin)
			var defenders := teams[side].depth("D")
			teams[side].lines = {"defense": range(3).map(func(i: int) -> Array: return [defenders[i * 2].id, defenders[i * 2 + 1].id])}
		var goals: Array[int] = [0, 0]
		var shots: Array[int] = [0, 0]
		var wins := 0
		var rng := RandomNumberGenerator.new()
		rng.seed = 17
		for i in games:
			# Take turns at home.
			var home := i % 2
			var result := GameSim.play(teams[home], teams[1 - home], league.rules, rng)
			for side in 2:
				var team := home if side == 0 else 1 - home
				goals[team] += result.goals[side]
				shots[team] += result.shots[side]
			wins += 1 if (home if result.winner() == 0 else 1 - home) == 1 else 0
		var share := wins / float(games)
		# Three standard errors on top of the 2% that is allowed.
		_check(absf(share - 0.5) < 0.02 + 1.5 / sqrt(games), "%s on the wrong side win %.1f%% of %d games against their equals: %.3f goals for, %.3f against, %.1f shots for, %.1f against" % [
			kind, share * 100.0, games, goals[1] / float(games), goals[0] / float(games), shots[1] / float(games), shots[0] / float(games)])
