extends SceneTree
## The physics that all games share: nothing gets through anything, nothing comes out of nothing, and working backwards agrees
## with going forwards. godot --headless --path launcher --script res://tests/physics_tests.gd

var _bad := 0


func _check(fine: bool, text: String) -> void:
	print("PASS  " if fine else "FAIL  ", text)
	_bad += 0 if fine else 1


func _init() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	_through(dice)
	_lines(dice)
	_meetings(dice)
	_ground()
	_backwards(dice)
	print("ALL PASSED" if _bad == 0 else "%d FAILED" % _bad)
	quit(_bad)


## Fast balls straight at thin things, in slow steps, from places a little apart.
func _through(dice: RandomNumberGenerator) -> void:
	for fast: float in [12.0, 27.0, 45.0, 52.0]:
		for step: float in [1.0 / 20, 1.0 / 60, 1.0 / 240]:
			var gone := 0
			var unseen := 0
			var early := 0.0
			for i in 200:
				var ball := BseBall.new()
				ball.at = Vector3(3.0 + i * 0.0037, 0, 0)
				# The stick turns towards the ball while it comes.
				var turns := dice.randf_range(-20.0, 20.0)
				var met := false
				var seen := false
				for k in ceili(4.5 / (fast * step)):
					ball.was = ball.at
					ball.at.x -= fast * step
					var a := Vector3(0, -1, 0).rotated(Vector3.RIGHT, turns * k * step)
					var b := Vector3(0, -1, 0).rotated(Vector3.RIGHT, turns * (k + 1) * step)
					seen = seen or BseSolid.gap(ball.at, b, -b) < 0.033 + ball.radius
					var share := ball.reaches(a, -a, b, -b, 0.033)
					if share >= 0.0 and not met:
						met = true
						var there := ball.was.lerp(ball.at, share)
						early = maxf(early, absf(BseSolid.gap(there, a.lerp(b, share), -a.lerp(b, share)) - 0.033 - ball.radius))
				gone += int(not met)
				unseen += int(not seen)
			_check(gone == 0 and early < 0.0005, "%d m/s in steps of 1/%d s: %d of 200 get through (%d if only the ends are looked at), met within %.2f mm" % [fast, roundi(1.0 / step), gone, unseen, early * 1000.0])


func _lines(dice: RandomNumberGenerator) -> void:
	var most := 0.0
	var flat := 0.0
	for i in 2000:
		var at: Array[Vector3] = []
		for k in 4:
			at.append(Vector3(dice.randf_range(-1, 1), dice.randf_range(-1, 1), dice.randf_range(-1, 1)))
		var near := BseSolid.nearest(at[0], at[1], at[2], at[3])
		var far := at[0].lerp(at[1], near.x).distance_to(at[2].lerp(at[3], near.y))
		most = maxf(most, absf(BseSolid.deep(at[0], at[1], at[2], at[3], 0.0) + far))
		var from := Vector2(at[0].x, at[0].z)
		var to := Vector2(at[1].x, at[1].z)
		var share := BseSolid.comes_within(from, to, 0.3)
		var swept := BseSolid.meets(Vector3(from.x, 0, from.y), Vector3(to.x, 0, to.y), Vector3.UP, Vector3.DOWN, Vector3.UP, Vector3.DOWN, 0.3)
		if share > 0.0 and swept >= 0.0:
			flat = maxf(flat, from.lerp(to, share).distance_to(from.lerp(to, swept)))
		elif (share < 0.0) != (swept < 0.0) and absf(Geometry2D.get_closest_point_to_segment(Vector2.ZERO, from, to).length() - 0.3) > 0.001:
			flat = INF
	_check(most < 0.001, "two ways to find where lines come nearest agree within %.3f mm" % (most * 1000.0))
	_check(flat < 0.02, "and so do the flat and the full way to find a meeting, within %.1f mm" % (flat * 1000.0))


func _meetings(dice: RandomNumberGenerator) -> void:
	var lost := 0.0
	var gained := 0.0
	var differs := 0.0
	for i in 500:
		var ball := BseBall.new()
		ball.speed = Vector3(dice.randf_range(-40, 40), dice.randf_range(-40, 40), dice.randf_range(-40, 40))
		ball.spin = Vector3(dice.randf_range(-200, 200), dice.randf_range(-200, 200), dice.randf_range(-200, 200))
		var out := Vector3(dice.randfn(), dice.randfn(), dice.randfn()).normalized()
		var other := Vector3(dice.randf_range(-10, 10), 0, dice.randf_range(-10, 10))
		var before := ball.speed * ball.weight
		var energy := _energy(ball) + 0.5 * 0.9 * other.length_squared()
		var gave := ball.meet(out, other, 1.0 / 0.9, 0.5, 0.5)
		lost = maxf(lost, (ball.speed * ball.weight - before - gave).length())
		gained = maxf(gained, _energy(ball) + 0.5 * 0.9 * (other - gave / 0.9).length_squared() - energy)
		# Something that doesn't move may be worked out the short way.
		var still := BseBall.new()
		still.speed = ball.speed
		still.spin = ball.spin
		var short := BseFlight.off_spinning(ball.speed, ball.spin, out, 0.5, 0.5, ball.radius, ball.heavy_rim)
		still.meet(out, Vector3.ZERO, 0.0, 0.5, 0.5)
		differs = maxf(differs, maxf((still.speed - short[0]).length(), (still.spin - short[1]).length() * ball.radius))
		var slid := BseFlight.off(ball.speed, out, maxf(-ball.speed.dot(out), 0.0), 0.5, 0.2)
		gained = maxf(gained, slid.length_squared() - ball.speed.length_squared())
	_check(lost < 0.0001, "a meeting takes nothing away and adds nothing (%.7f of 5.8 kg m/s)" % lost)
	_check(gained < 0.001, "and nothing comes out faster than it went in")
	_check(differs < 0.001, "off the ground and off something that moves are the same sum (%.5f m/s apart)" % differs)
	var bumped := BseContact.changes(Vector2(8, 0), Vector2(-2, 1), 90.0, 80.0, Vector2.RIGHT, 0.1)
	_check((bumped[0] * 90.0 + bumped[1] * 80.0).length() < 0.001, "two bodies push each other just as hard")


func _energy(ball: BseBall) -> float:
	return 0.5 * ball.weight * ball.speed.length_squared() + 0.5 * ball.heavy_rim * ball.weight * ball.radius * ball.radius * ball.spin.length_squared()


## A ball dropped from two metres comes up as high as it should at any size of step.
func _ground() -> void:
	for step: float in [1.0 / 30, 1.0 / 240]:
		var at := Vector3(0, 2.0, 0)
		var speed := Vector3.ZERO
		var high := 0.0
		var hit := false
		for i in ceili(1.3 / step):
			at = BseFlight.path(at, speed, step)
			speed.y -= BseFlight.PULL * step
			if at.y < 0.12 and speed.y < 0.0:
				if hit:
					break
				hit = true
				var up := BseFlight.off_ground(-speed.y, 0.12 - at.y, 0.785, 0.12)
				at.y = up.x
				speed.y = up.y
			if hit:
				high = maxf(high, at.y)
		var should := 0.12 + (2.0 - 0.12) * 0.785 * 0.785
		_check(absf(high - should) < 0.03, "dropped from 2 m in steps of 1/%d s it comes up to %.3f m (%.3f is right)" % [roundi(1.0 / step), high, should])


func _backwards(dice: RandomNumberGenerator) -> void:
	var fell := 0.0
	var slid := 0.0
	var flew := 0.0
	for i in 60:
		var from := Vector3(0, dice.randf_range(0.5, 2.2), 0)
		var to := Vector3(dice.randf_range(3, 9), dice.randf_range(0.5, 3.0), dice.randf_range(-4, 4))
		var time := dice.randf_range(0.4, 1.4)
		fell = maxf(fell, BseFlight.path(from, BseFlight.throw_in(from, to, time), time).distance_to(to))
		var by := BseFlight.throw(from, to, 1.0)
		var takes := Vector2(to.x, to.z).length() / Vector2(by.x, by.z).length()
		fell = maxf(fell, BseFlight.path(from, by, takes).distance_to(to))
		# Along the ground.
		var speed := Vector3(BseFlight.slide_speed(12.0, time, 0.004, 1.0), 0, 0)
		var at := 0.0
		for k in 1000:
			var after := BseFlight.slowed(speed, 0.004, 1.0, time / 1000)
			at += (speed.x + after.x) * 0.5 * time / 1000
			speed = after
		slid = maxf(slid, absf(at - 12.0))
		# Through the air.
		var part := time / ceili(time / 0.01)
		speed = BseFlight.throw_against(from, to, time, 0.004, part, 99.0)
		var place := from
		for k in roundi(time / part):
			var after := BseFlight.slowed(speed, 0.004, 0.0, part) + Vector3(0, -BseFlight.PULL * part, 0)
			place += (speed + after) * 0.5 * part
			speed = after
		flew = maxf(flew, place.distance_to(to))
	_check(fell < 0.001, "a throw comes down where it was meant to, within %.2f mm" % (fell * 1000.0))
	_check(slid < 0.05, "a slide covers its distance in time, within %.1f cm" % (slid * 100.0))
	_check(flew < 0.10, "and so does one against the air, within %.1f cm" % (flew * 100.0))
