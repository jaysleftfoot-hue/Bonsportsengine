extends SceneTree
## Minutes for lines and for every player: they are saved, both engines keep to them, and positions cost what they say.
## Add `-- data`, `positions`, `quick` or `live` for one part.

var _failed := 0


func _initialize() -> void:
	var parts := {"data": _data, "positions": _positions, "quick": _quick, "live": _live}
	var wanted := OS.get_cmdline_user_args()
	for part: String in parts:
		if wanted.is_empty() or part in wanted:
			(parts[part] as Callable).call()
	print("%d failed" % _failed)
	quit(1 if _failed else 0)


func _check(is_true: bool, what: String) -> void:
	print(("PASS " if is_true else "FAIL ") + what)
	if not is_true:
		_failed += 1


func _league(seed_number := 5) -> League:
	return LeagueLoader.new().load_pack(LeagueLoader.DEFAULT_PACK, seed_number)


## Gives the first left wing and the third left defender most of the ice at their places.
func _own_minutes(team: Team) -> Array[Player]:
	var lineup := team.lineup()
	team.lines = {
		"forwards": (lineup["forwards"] as Array).map(func(unit: Array) -> Array: return unit.map(func(player: Player) -> int: return player.id)),
		"defense": (lineup["defense"] as Array).map(func(unit: Array) -> Array: return unit.map(func(player: Player) -> int: return player.id)),
	}
	team.ice = IceTime.from_coach(team, {})
	var men := {}
	var wing := [0.44, 0.26, 0.20, 0.10]
	var back := [0.18, 0.32, 0.50]
	for i in 4:
		men[str((lineup["forwards"][i][0] as Player).id)] = wing[i]
	for i in 3:
		men[str((lineup["defense"][i][0] as Player).id)] = back[i]
	team.ice["men"] = men
	return [lineup["forwards"][0][0], lineup["forwards"][3][0], lineup["defense"][2][0], lineup["defense"][0][0]]


func _data() -> void:
	var league := _league()
	var team := league.teams[0]
	_check(not IceTime.by_man(team), "nobody has minutes of his own at first")
	_own_minutes(team)
	var before := team.ice.duplicate(true)
	var back := IceTime.read(JSON.parse_string(JSON.stringify(team.ice)))
	_check((back["men"] as Dictionary).size() == 7 and (back["men"] as Dictionary).keys().all(func(id: String) -> bool: return absf(float(back["men"][id]) - float(before["men"][id])) < 0.0001), "the minutes come back from a save")
	_check(not IceTime.read({"men": {"abc": 3, "7": "x"}}).has("men"), "nonsense in a file is left out")
	var shares := IceTime.give_man([0.3, 0.27, 0.23, 0.2], 0, 0.44, false)
	_check(absf(shares.reduce(func(sum: float, one: float) -> float: return sum + one, 0.0) - 1.0) < 0.001, "the shares of a place always add up")
	_check(shares[0] > 0.42 and shares[1] < 0.27, "more for one is less for the others")
	_check(IceTime.man_shift(0.44, 4) > IceTime.man_shift(0.1, 4), "more minutes also mean longer shifts")
	var same := true
	for other in league.teams:
		for player in other.roster:
			var copy := Player.from_dict(JSON.parse_string(JSON.stringify(player.to_dict())))
			same = same and Positions.text(copy) == Positions.text(player) and copy.position == player.position
	_check(same, "every player keeps his positions through a save")


func _positions() -> void:
	var league := _league()
	var count := {"LD": 0, "RD": 0, "forward": 0, "second": 0}
	var wrong := 0
	for team in league.teams:
		for player in team.roster:
			if player.position == "D":
				count[Positions.natural(player)] += 1
			elif player.position != "G":
				count["forward"] += 1
				count["second"] += 1 if not Positions.seconds(player).is_empty() else 0
		for pair: Array in team.lineup()["defense"]:
			for slot in 2:
				wrong += 1 if Positions.cost(pair[slot], Team.DEFENSE_SLOTS[slot]) > Positions.SECOND else 0
	_check(count["LD"] > 80 and count["RD"] > 80, "there are enough left and right defensemen (%d and %d)" % [count["LD"], count["RD"]])
	_check(count["second"] > count["forward"] * 0.35 and count["second"] < count["forward"] * 0.65, "about half the forwards know a second position (%d of %d)" % [count["second"], count["forward"]])
	_check(wrong <= 10, "coaches rarely play a defenseman on a side he doesn't know (%d of 192)" % wrong)
	var player := Player.from_dict({"first_name": "Test", "last_name": "Man", "position": "RD/LD", "shoots": "R"})
	_check(player.position == "D" and player.side == "RD" and player.others == (["LD"] as Array[String]), "a pack can say RD/LD")
	_check(Positions.cost(player, "RD") == 0.0 and Positions.cost(player, "LD") == Positions.SECOND, "his second position costs almost nothing")
	_check(Positions.cost(player, "C") > Positions.WING_TO_CENTER, "a defenseman at center costs a lot")
	var wing := Player.from_dict({"first_name": "Test", "last_name": "Wing", "position": "LW", "others": []})
	_check(Positions.cost(wing, "RW") == Positions.WRONG_SIDE and Positions.cost(wing, "C") == Positions.WING_TO_CENTER, "a wing loses more at center than on the other side")
	# Every center and wing on one team changes places.
	var team := league.teams[2]
	var other := league.teams[3]
	var lineup := team.lineup()
	var right := _goals(league, team, other, 700)
	team.lines = {"forwards": (lineup["forwards"] as Array).map(func(unit: Array) -> Array: return [(unit[1] as Player).id, (unit[0] as Player).id, (unit[2] as Player).id])}
	var moved := _goals(league, team, other, 700)
	league.rules["out_of_position"] = 0.0
	var free := _goals(league, team, other, 700)
	print("goal difference a game: at home %.2f, moved %.2f, moved with the rule off %.2f" % [right, moved, free])
	_check(moved < right - 0.15, "playing everyone out of position loses goals")
	_check(free > moved + 0.1, "the rule can be turned off")


func _goals(league: League, team: Team, other: Team, games: int) -> float:
	var luck := RandomNumberGenerator.new()
	luck.seed = 11
	var sum := 0.0
	for i in games:
		var result := GameSim.play(team, other, league.rules, luck, false)
		sum += result.goals[0] - result.goals[1]
	return sum / games


func _even(results: Array, player: Player) -> float:
	var sum := 0.0
	for result: GameResult in results:
		var line: Dictionary = result.box.get(player.id, {})
		sum += float(line.get("toi", 0)) - float(line.get("pptoi", 0)) - float(line.get("shtoi", 0))
	return sum / 60.0 / results.size()


func _check_minutes(results: Array, men: Array[Player]) -> void:
	var got := men.map(func(player: Player) -> float: return _even(results, player))
	print("minutes: %.1f of 21.6, %.1f of 4.9, %.1f of 24.5, %.1f of 8.8" % got)
	_check(got[0] > 16.5, "the busy wing gets his minutes")
	_check(got[1] < 7.5, "the last one stays on the bench")
	_check(got[2] > 18.5, "a third pair defender can be the busiest")
	_check(got[3] < 13.0, "a first pair defender can rest")


func _quick() -> void:
	var league := _league()
	var men := _own_minutes(league.teams[3])
	var luck := RandomNumberGenerator.new()
	luck.seed = 8
	var results: Array = []
	for i in 60:
		results.append(GameSim.play(league.teams[3], league.teams[4], league.rules, luck, false))
	_check_minutes(results, men)


func _live() -> void:
	var league := _league()
	var men := _own_minutes(league.teams[3])
	Positions.fill_team(league.teams[3])
	Positions.fill_team(league.teams[4])
	var results: Array = [null, null, null, null]
	var task := WorkerThreadPool.add_group_task(func(i: int) -> void:
		var luck := RandomNumberGenerator.new()
		luck.seed = 80 + i
		var game := LiveGame.new(league.teams[3], league.teams[4], league.rules, luck)
		while not game.is_over():
			game.step()
		results[i] = game.result(), 4)
	WorkerThreadPool.wait_for_group_task_completion(task)
	_check_minutes(results, men)
