extends "res://tests/sense_tests.gd"
## Checks offensive and defensive IQ: that they count in the overall more than anything else, are filled in for older saves
## without changing the overall, and decide as much in a game as the hands do. Add `-- data` or `sim` for one part.
## Run: godot --headless --path . --script res://tests/iq_tests.gd

const IQ_GAMES := 2000
const MORE := 8


func _initialize() -> void:
	var parts := OS.get_cmdline_user_args()
	if parts.is_empty() or "data" in parts:
		_test_overall()
		_test_older_data()
		_test_growing_up()
	if parts.is_empty() or "sim" in parts:
		_test_games()
	_finish()


func _test_overall() -> void:
	for position: String in ["C", "LW", "RW", "D"]:
		var weights: Dictionary = Player.OVERALL_WEIGHTS[position]
		var most := 0
		for key: String in weights:
			if not key in Player.IQ_RATINGS:
				most = maxi(most, int(weights[key]))
		var main := "defensive_iq" if position == "D" else "offensive_iq"
		_check(int(weights[main]) > most, "%s counts most for %s" % [Player.rating_title(main), position])
	var league := _new_league(4)
	var skater := league.teams[0].roster.filter(func(player: Player) -> bool: return not player.is_goalie())[0] as Player
	var clever := Player.from_dict(skater.to_dict())
	clever.set_rating("offensive_iq", int(skater.rating("offensive_iq")) - 20)
	_check(clever.overall() < skater.overall() and Sense.edge(clever, "decisions") < Sense.edge(skater, "decisions"), "less offensive IQ means a lower overall and worse decisions")
	_check(is_equal_approx(Sense.edge(clever, "anticipation"), Sense.edge(skater, "anticipation")), "and reads the play as well as before without the puck")


func _test_older_data() -> void:
	var is_same := true
	var league := _new_league(5)
	var furthest := 0
	for team in league.teams:
		for player in team.roster:
			if player.is_goalie():
				continue
			var old := player.to_dict()
			old["ratings"] = _old_ratings(player, Player.IQ_RATINGS)
			var one := Player.from_dict(old)
			is_same = is_same and one.ratings == Player.from_dict(old).ratings and one.ratings.size() == Player.SKATER_RATINGS.size()
			furthest = maxi(furthest, absi(one.overall() - _old_overall(old["ratings"], player.position)))
	_check(is_same, "a player from an old save gets the same IQ every time")
	_check(furthest <= 1, "and keeps his overall (at most %d off)" % furthest)


func _test_growing_up() -> void:
	var league := _new_league(6)
	var legs := 0.0
	var head := 0.0
	for team in league.teams:
		for player in team.roster:
			if player.is_goalie():
				continue
			var old := Player.from_dict(player.to_dict())
			old.age = 31
			old.potential = old.overall()
			var before := [old.rating("skating"), old.rating("defensive_iq")]
			for year in 5:
				Development.age_player(old, league.rng)
			legs += old.rating("skating") - float(before[0])
			head += old.rating("defensive_iq") - float(before[1])
	_check(head > legs * 0.85, "the head lasts longer than the legs")


## What eight more points of a rating are worth to a team, in goals a game.
func _test_games() -> void:
	var worth := {}
	for key: String in ["offensive_iq", "defensive_iq", "passing", "defense"]:
		worth[key] = _worth(key)
	var others := 0.0
	for key: String in worth:
		if not key in Player.IQ_RATINGS:
			others = maxf(others, worth[key])
	_check(worth["offensive_iq"] > 0.15 and worth["defensive_iq"] > 0.15, "both win games (%.2f and %.2f goals a game)" % [worth["offensive_iq"], worth["defensive_iq"]])
	_check(minf(worth["offensive_iq"], worth["defensive_iq"]) > others - 0.08, "and matter at least as much as passing and defending (up to %.2f)" % others)


func _worth(key: String) -> float:
	var pairs: Array[Array] = []
	for i in 8:
		var league := _new_league(i + 1)
		var one := league.teams[i]
		var two := _twin(one)
		one.backup_chance = 0.0
		for player in one.roster + two.roster:
			player.form = 0.0
		for player in one.roster:
			if not player.is_goalie():
				player.set_rating(key, roundi(player.rating(key)) + MORE)
		pairs.append([one, two, league.rules])
	var gaps: Array[float] = []
	gaps.resize(IQ_GAMES)
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(func(i: int) -> void:
		var pair: Array = pairs[i % 8]
		var us := (i / 8) % 2
		var luck := RandomNumberGenerator.new()
		luck.seed = 900 + i * 31
		var game := GameSim.play(pair[us], pair[1 - us], pair[2], luck)
		gaps[i] = game.goals[us] - game.goals[1 - us], IQ_GAMES, 6))
	return _mean(gaps)
