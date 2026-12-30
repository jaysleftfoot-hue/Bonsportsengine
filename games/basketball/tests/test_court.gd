extends "res://tests/test_base.gd"
## The court, the ball and the baskets as real things: bounces, shots that go in, and a rim and a board that are solid.

var _scored := 0


func _init() -> void:
	Engine.physics_ticks_per_second = 960
	Engine.max_physics_steps_per_frame = 240
	Engine.time_scale = 4.0
	_run.call_deferred()


func _run() -> void:
	var court := Court.make("Test", "Testers", Color.RED, Color.WHITE)
	root.add_child(court)
	var ball := Ball.new()
	court.add_child(ball)
	await physics_frame
	var basket: Basket = court.baskets[1]
	for one in court.baskets:
		one.scored.connect(func(_ball: Ball) -> void: _scored += 1)
	_check(court.baskets.size() == 2 and absf(court.baskets[0].global_position.x + basket.global_position.x) < 0.01, "two baskets, equally far from the middle")
	_check(absf(Basket.HEIGHT - 3.048) < 0.001, "rims at ten feet")
	# Dropped from six feet the top of a ball has to come back to between 49 and 54 inches.
	ball.throw(Vector3(0, 1.8288 + Ball.RADIUS, 3), Vector3.ZERO, 0.0)
	var low := false
	var back := 0.0
	for i in 400:
		await physics_frame
		low = low or ball.linear_velocity.y > 0.5
		if low:
			back = maxf(back, ball.global_position.y + Ball.RADIUS)
	_check(back > 1.245 and back < 1.372, "a ball dropped from 1.83 m bounces back to %.2f m" % back)
	for spot: Vector3 in [Vector3(-4.2, 2.2, 0), Vector3(-6.8, 2.3, 0), Vector3(-5.0, 2.3, 4.8), Vector3(-1.4, 2.4, 6.6), Vector3(-1.0, 2.4, -2.0), Vector3(-12.0, 2.1, 1.0)]:
		var from := basket.global_position * Vector3(1, 0, 1) + spot
		var before := _scored
		ball.throw(from, basket.throw_from(from))
		await _until(ball, 700)
		_check(_scored == before + 1, "a good shot from %.1f m goes in" % Vector2(spot.x, spot.z).length())
	# Too hard and flat: off the glass, never through it.
	var before := _scored
	var from := basket.global_position * Vector3(1, 0, 1) + Vector3(-5, 2.2, 0)
	ball.throw(from, Vector3(13.0, 4.6, 0.0))
	var deepest := -100.0
	for i in 200:
		await physics_frame
		if ball.global_position.y > 2.95:
			deepest = maxf(deepest, ball.global_position.x)
	_check(deepest > basket.global_position.x - 0.5 and deepest < basket.global_position.x + 0.45, "the backboard stops a hard throw (%.2f m past the rim's middle)" % (deepest - basket.global_position.x))
	_check(_scored <= before + 1, "and it counts once at most")
	ball.throw(basket.global_position * Vector3(1, 0, 1) + Vector3(0, 1.0, 0), Vector3(0, 8.5, 0))
	before = _scored
	for i in 60:
		await physics_frame
	_check(_scored == before, "a ball from below doesn't count on its way up")
	court.free()
	_gyms()
	_finish()


func _until(ball: Ball, most: int) -> void:
	for i in most:
		await physics_frame
		if ball.global_position.y < 0.3:
			return


func _gyms() -> void:
	for size in 3:
		var gym := Gym.make("Test", "Testers", Color.RED, Color.WHITE, [], ["Conference champions"], size)
		root.add_child(gym)
		_check((gym.scoreboard != null) == (size == 2) or gym.walls.size() > 0, "gym of size %d: %d rows, %d wall boards%s" % [size, gym.rows, gym.walls.size(), ", a Jumbotron" if gym.scoreboard else ""])
		gym.free()
