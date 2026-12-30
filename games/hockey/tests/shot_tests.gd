extends SceneTree
## Run with: godot --headless --path . --script res://tests/shot_tests.gd
## How a man shoots in a live game: what kind of shot, how long it takes him, and how good he is at that kind.

const TRIES := 600

var failed := 0
var _game: LiveGame


func _initialize() -> void:
	var league := LeagueLoader.new().load_pack(LeagueLoader.DEFAULT_PACK, 9)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	_game = LiveGame.new(league.teams[3], league.teams[12], league.rules, rng)
	var skaters: Array = _game.men.filter(func(one: LiveGame.Man) -> bool: return one.role != "G" and one.side == 0)
	var man: LiveGame.Man = skaters[0]
	for other in _game.men:
		if other != man:
			other.pos = Vector2(-20.0 * _game.dir(0), 10.0)
	man.wrist = 75.0
	man.slap = 75.0

	var close := _kinds(man, 5.0)
	var far := _kinds(man, 16.0)
	_check(close.get("slap", 0.0) == 0.0, "nobody takes a slap shot from five metres")
	_check(far.get("slap", 0.0) > 0.4, "with room from the point most are slap shots: %.0f%%" % (100.0 * far.get("slap", 0.0)))
	_check(close.get("wrist", 0.0) > close.get("snap", 0.0) and close.get("snap", 0.0) > 0.05, "in close wrist shots and some snap shots")
	man.slap = 95.0
	var bomber: float = _kinds(man, 14.0).get("slap", 0.0)
	man.slap = 55.0
	var soft: float = _kinds(man, 14.0).get("slap", 0.0)
	_check(bomber > soft + 0.2, "who has a big slap shot uses it more: %.0f%% against %.0f%%" % [bomber * 100.0, soft * 100.0])
	man.slap = 75.0

	_place(man, 16.0)
	man.got_at = _game.clock
	man.fed = true
	ShotChoice.choose(_game, man, 0.35)
	_check(man.once, "a pass he shoots at once is a one-timer")
	man.fed = false
	ShotChoice.choose(_game, man, 0.35)
	_check(not man.once, "a loose puck he shoots at once is not")

	var ratings: Dictionary = {}
	for key: String in ["quick_release", "wrist_accuracy", "slap_accuracy"]:
		ratings[key] = man.player.rating(key)
	_check(ratings.values().all(func(one: float) -> bool: return one > 20.0), "everybody has a release and an accuracy for both shots")
	man.back_move = false
	man.kind = "wrist"
	var wrist := ShotChoice.accuracy(man)
	man.kind = "slap"
	var slap := ShotChoice.accuracy(man)
	_check(is_equal_approx(wrist - slap, ratings["wrist_accuracy"] - ratings["slap_accuracy"]), "his wrist shot and his slap shot are as accurate as their own ratings")

	# Of all the skaters, the quick ones are quicker with the same shot.
	var quick: LiveGame.Man = man
	var slow: LiveGame.Man = man
	for one: LiveGame.Man in _game.men:
		if one.role == "G":
			continue
		if one.player.rating("quick_release") > quick.player.rating("quick_release"):
			quick = one
		if one.player.rating("quick_release") < slow.player.rating("quick_release"):
			slow = one
	var times := [_time(quick), _time(slow)]
	_check(times[0] < times[1], "a quick release is quicker: %.2f against %.2f seconds" % times)

	# A slap shot isn't swung at a puck that is running away.
	_place(man, 16.0)
	man.doing = "shoot"
	man.kind = "slap"
	man.lead = 0.45
	man.swing_at = _game.clock
	var way := (_game.net_of(1) - man.pos).normalized()
	var spot := man.pos + way * 0.95 + way.orthogonal() * MatchDirector.BLADE.x
	_game.puck.pos = Vector3(spot.x, 0.0, spot.y)
	_game.puck.vel = Vector3.ZERO
	_check(ShotChoice.is_set(_game, man), "he swings at a puck that lies where he wants it")
	_game.puck.vel = Vector3(way.x, 0.0, way.y) * 3.0
	_check(not ShotChoice.is_set(_game, man), "he sets one that is running away first")
	man.swing_at = _game.clock - 1.0
	_check(ShotChoice.is_set(_game, man) and man.kind == "wrist", "if it won't lie still he takes a wrist shot")

	print("ALL PASSED" if failed == 0 else "%d FAILED" % failed)
	quit(1 if failed > 0 else 0)


func _place(man: LiveGame.Man, distance: float) -> void:
	var net := _game.net_of(1 - man.side)
	man.pos = net - Vector2(_game.dir(man.side) * (distance + 0.95), 0.0)
	man.facing = Vector2(_game.dir(man.side), 0.0)
	man.vel = Vector2.ZERO
	man.back_move = false
	man.got_at = -9.0
	_game.puck.pos = Vector3(man.pos.x + man.facing.x * 0.95, 0.0, man.pos.y)
	_game.puck.vel = Vector3.ZERO


func _kinds(man: LiveGame.Man, distance: float) -> Dictionary:
	_place(man, distance)
	var found := {}
	for i in TRIES:
		ShotChoice.choose(_game, man, 0.35)
		found[man.kind] = found.get(man.kind, 0.0) + 1.0 / TRIES
	return found


func _time(man: LiveGame.Man) -> float:
	_place(man, 5.0)
	var total := 0.0
	var count := 0
	for i in TRIES:
		var takes := ShotChoice.choose(_game, man, 0.35)
		if man.kind == "wrist":
			total += takes
			count += 1
	return total / count


func _check(good: bool, what: String) -> void:
	print(("PASS " if good else "FAIL ") + what)
	if not good:
		failed += 1
