extends SceneTree
## Run with: godot --headless --path . --script res://tests/one_hand_tests.gd
## A skater with one hand on his stick has less hold of the puck and less power, whoever he is, and good hands and a strong
## arm lose less of it.

var failed := 0


func _initialize() -> void:
	var league := LeagueLoader.new().load_pack(LeagueLoader.DEFAULT_PACK, 9)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var game := LiveGame.new(league.teams[3], league.teams[12], league.rules, rng)
	var skaters: Array = game.men.filter(func(man: LiveGame.Man) -> bool: return man.role != "G")
	var man: LiveGame.Man = skaters[0]
	man.pos = Vector2.ZERO
	man.facing = Vector2.RIGHT
	_check(not _is_off(man, Vector2(1.1, 0.3)), "a puck in front of him he handles with both hands")
	_check(_is_off(man, Vector2(1.6, 0.3)), "a hand comes off for one far out from him")
	_check(_is_off(man, Vector2(0.4, 0.2)), "a hand comes off for one in at his skates")
	_check(_is_off(man, Vector2(0.4, 1.1)), "a hand comes off for one round on his weak side")
	man.doing = "shoot"
	man.swings = true
	man.one_hand = false
	man.stick = Vector2(1.6, 0.3)
	OneHand.update(man, 200.0)
	_check(not man.one_hand, "a shot he starts with both hands he finishes with both")
	man.doing = ""
	man.swings = false
	var weaker := true
	for one: LiveGame.Man in skaters:
		one.one_hand = false
		weaker = weaker and OneHand.control(one) == 1.0 and OneHand.power(one) == 1.0 and OneHand.wild(one) == 1.0
		one.one_hand = true
		weaker = weaker and OneHand.control(one) <= 0.8 and OneHand.power(one) <= 0.7 and OneHand.wild(one) >= 1.3
	_check(weaker, "with one hand everybody has less control and less power")
	man.hands = 55.0
	var poor := OneHand.control(man)
	man.hands = 90.0
	_check(OneHand.control(man) > poor + 0.1, "good hands keep more of it")
	# In a game he loses it far more often.
	rng = RandomNumberGenerator.new()
	rng.seed = 11
	game = LiveGame.new(league.teams[3], league.teams[12], league.rules, rng)
	var time := [0.0, 0.0]
	var lost := [0.0, 0.0]
	for i in 24000:
		if game.is_over():
			break
		var had := game.owner
		var one := had != null and had.one_hand
		var busy := had != null and had.doing != ""
		game.step()
		if had == null or had.role == "G" or game.phase != LiveGame.Phase.PLAY:
			continue
		time[int(one)] += LiveGame.STEP
		if game.owner != had and not busy:
			lost[int(one)] += 1.0
	var two_rate: float = lost[0] / time[0] * 60.0
	var one_rate: float = lost[1] / time[1] * 60.0
	_check(one_rate > two_rate * 1.8, "he loses the puck more with one hand: %.1f times a minute, %.1f with two" % [one_rate, two_rate])
	var share: float = time[1] / (time[0] + time[1])
	_check(share > 0.1 and share < 0.5, "carriers have one hand off some of the time: %.0f%%" % (share * 100.0))
	print("ALL PASSED" if failed == 0 else "%d FAILED" % failed)
	quit(1 if failed > 0 else 0)


func _is_off(man: LiveGame.Man, stick: Vector2) -> bool:
	man.one_hand = false
	man.one_hand_until = 0.0
	man.stick = man.pos + stick
	OneHand.update(man, 100.0)
	return man.one_hand


func _check(good: bool, what: String) -> void:
	print(("PASS " if good else "FAIL ") + what)
	if not good:
		failed += 1
