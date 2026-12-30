extends "res://tests/test_base.gd"
## Checks that the puck and the players on the ice move the way real ones can. Run from the project folder with:
##   godot --headless --path . --script res://tests/motion_tests.gd

const STEP := MatchDirector.STEP


func _initialize() -> void:
	_test_aiming()
	_test_skating()
	_finish()


## The puck that was sent off backwards from a place and a time gets there.
func _test_aiming() -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = 1
	var worst := {"along the ice": 0.0, "through the air": 0.0, "off the boards": 0.0}
	for i in 200:
		var from := Vector2(luck.randf_range(-20, 20), luck.randf_range(-9, 9))
		var to := Vector2(luck.randf_range(-20, 20), luck.randf_range(-9, 9))
		var time := maxf(roundf(from.distance_to(to) / luck.randf_range(12, 30) / PuckMotion.PART), 4.0) * PuckMotion.PART
		var ways := {"along the ice": PuckMotion.slide(from, to, time), "off the boards": PuckMotion.bank(from, to, Vector2(0, 1), time * 2.0)}
		for how: String in ways:
			if (ways[how] as Vector3).length() < 40.0 and ways[how] != Vector3.ZERO:
				var end := _send(Vector3(from.x, 0, from.y), ways[how], time * (2.0 if how == "off the boards" else 1.0))
				worst[how] = maxf(worst[how], Vector2(end.x, end.z).distance_to(to))
		var high := Vector3(to.x, luck.randf_range(0.2, 1.2), to.y)
		var throw := PuckMotion.lift(Vector3(from.x, 0, from.y), high, time)
		if throw.length() < 44.0 and throw.y > 0.0:
			worst["through the air"] = maxf(worst["through the air"], _send(Vector3(from.x, 0, from.y), throw, time).distance_to(high))
	for how: String in worst:
		_check(worst[how] < 0.35, "a puck sent %s arrives where and when it should (at most %.2f m off)" % [how, worst[how]])


func _send(from: Vector3, velocity: Vector3, time: float) -> Vector3:
	var puck := PuckMotion.new()
	puck.launch(from, velocity)
	puck.begin()
	puck.run(roundi(time / PuckMotion.PART))
	return puck.pos


## From a standstill, and from full speed to a stop.
func _test_skating() -> void:
	var vel := Vector2.ZERO
	var after_two := 0.0
	for i in 200:
		vel = Skating.change(vel, Vector2(20, 0), Vector2.RIGHT, 70.0)
		if i == 39:
			after_two = vel.x
	var top := vel.x
	var braking := 0.0
	vel = Vector2(8, 0)
	while vel.length() > 0.1:
		vel = Skating.change(vel, Vector2.ZERO, Vector2.RIGHT, 70.0)
		braking += vel.length() * STEP
	_check(after_two > 6.0 and after_two < 8.0 and top > 8.5 and top < 10.0, "skaters speed up like real ones (%.1f m/s after two seconds, %.1f at most)" % [after_two, top])
	_check(braking > 3.0 and braking < 5.5, "a stop from 8 m/s takes %.1f m" % braking)
