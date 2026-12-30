extends "res://tests/test_base.gd"
## The "Sim period" button in a watched game.
##   godot --headless --script res://tests/period_tests.gd

var _league: League


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	_league = _new_league(1)
	await _test_live()
	_finish()


func _luck(number: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	return rng


## Presses the button and waits for it. Returns how long the slowest picture took meanwhile, in milliseconds.
func _press(view: Node3D) -> int:
	view._period_button.pressed.emit()
	var slowest := 0
	while view._is_simming:
		var began := Time.get_ticks_msec()
		view._process(1.0 / 60.0)
		slowest = maxi(slowest, Time.get_ticks_msec() - began)
		await process_frame
	return slowest


func _run(view: Node3D, frames: int) -> void:
	for i in frames:
		view._process(1.0 / 30.0)
		await process_frame


func _test_live() -> void:
	var view := LiveMatch3D.new()
	view.setup(_league.teams[2], _league.teams[7], _league.rules, _luck(11), _league.sponsors)
	root.add_child(view)
	view.set_process(false)
	await process_frame
	await _run(view, 60)
	var alone := LiveDirector.create(_league.teams[2], _league.teams[7], _league.rules, _luck(11))
	var slowest := await _press(view)
	_check(view.sim.live.period == 2 and view.sim.is_period_over(), "live game: it stops when the first period is over")
	while not alone.is_period_over():
		alone.step()
	_check(alone.goals == view.sim.goals and alone.shots == view.sim.shots, "and went exactly as it would have gone")
	_check(view._tv.bug._goal_side < 0 and view._tv.bug._news_left <= 0.0, "the score graphic has no old news")
	await _run(view, 5)
	_check(not view._replays.is_showing and view._replays._starts_in < 0.0, "no replay of a goal nobody saw follows")
	_check(view._tv._break == 1, "the score graphic says the period is over")
	view._speed = 16
	for i in 400:
		if view.sim.phase == MatchDirector.Phase.PLAY:
			break
		await _run(view, 1)
	_check(view.sim.period == 2 and view.sim.phase == MatchDirector.Phase.PLAY, "the second period starts by itself")
	for i in 6:
		if not view.sim.is_finished():
			await _press(view)
	await _run(view, 3)
	_check(view.sim.is_finished(), "pressed again and again the game gets to its end")
	print("slowest picture %d ms" % slowest)
	_check(slowest < 150, "the window never freezes")
	view.queue_free()
