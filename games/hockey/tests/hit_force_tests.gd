extends "res://tests/test_base.gd"
## How hard players hit each other, and that everything which comes of it follows from the one force.
##   godot --headless --path . --script res://tests/hit_force_tests.gd

const LUCK: Array[float] = [0.1, 0.3, 0.5, 0.7, 0.9]


func _initialize() -> void:
	var league := _new_league(3)
	var someone: Player = null
	for player in league.teams[0].roster:
		if player.position == "D":
			someone = player
	_test_hitter(someone)
	_test_target(someone)
	_test_big_and_small(someone)
	_test_square(someone)
	_test_from_behind(someone)
	_test_contact(someone)
	_test_line(someone)
	_test_one_force(someone)
	_finish()


## A man on the ice with this body and these ratings, at a spot with a speed.
func _man(like: Player, kg: int, cm: int, strength: int, checking: int, balance: int, at: Vector2, speed: Vector2) -> LiveGame.Man:
	var player := Player.from_dict(like.to_dict())
	player.looks["weight"] = kg
	player.looks["height"] = cm
	player.set_rating("strength", strength)
	player.set_rating("balance", balance)
	player.set_rating("checking_accuracy", checking)
	player.set_rating("checking_power", checking)
	var man := LiveGame.Man.new()
	man.player = player
	man.body = BodyPlay.of(player)
	man.checking = player.rating("checking")
	man.skate = 70.0
	man.pos = at
	man.vel = speed
	man.vel_in = speed
	man.facing = Vector2.RIGHT
	return man


## The middle force of one man hitting another in the middle of the ice, over some luck.
func _force(by: LiveGame.Man, on: LiveGame.Man, braced := 0.0) -> float:
	var total := 0.0
	for luck in LUCK:
		total += HitForce.check(by, on, (by.vel - on.vel).dot(by.pos.direction_to(on.pos)), luck, braced).force
	return total / LUCK.size()


func _usual(like: Player, at: Vector2, speed: Vector2) -> LiveGame.Man:
	return _man(like, 90, 186, 70, 70, 70, at, speed)


func _test_hitter(like: Player) -> void:
	var on := _usual(like, Vector2(0, 0.8), Vector2(4, 0))
	var at := Vector2.ZERO
	var plain := _force(_usual(like, at, Vector2(4, 5)), on)
	_check(_force(_man(like, 108, 186, 70, 70, 70, at, Vector2(4, 5)), on) > plain * 1.03, "a heavier man hits harder")
	_check(_force(_man(like, 90, 186, 92, 70, 70, at, Vector2(4, 5)), on) > plain * 1.05, "a stronger one too")
	_check(_force(_man(like, 90, 186, 70, 92, 70, at, Vector2(4, 5)), on) > plain * 1.05, "and a better checker")
	_check(_force(_usual(like, at, Vector2(4, 7.5)), on) > plain * 1.1, "and one with more speed")


func _test_target(like: Player) -> void:
	var by := _usual(like, Vector2.ZERO, Vector2(4, 5))
	var there := Vector2(0, 0.8)
	var plain := _force(by, _usual(like, there, Vector2(4, 0)))
	_check(_force(by, _man(like, 108, 186, 70, 70, 70, there, Vector2(4, 0))) < plain * 0.97, "a heavy man is moved less")
	_check(_force(by, _man(like, 90, 186, 92, 70, 70, there, Vector2(4, 0))) < plain * 0.95, "a strong one as well")
	_check(_force(by, _usual(like, there, Vector2(4, 0)), 0.5) < plain * 0.6, "somebody who saw it coming takes much of it in his legs")
	var steady := _man(like, 90, 186, 70, 70, 95, there, Vector2(4, 0))
	var shaky := _man(like, 90, 186, 70, 70, 40, there, Vector2(4, 0))
	var falls := Vector2i.ZERO
	for i in 200:
		# From a bump to the hardest there is.
		var speed := lerpf(3.0, 10.0, i / 200.0)
		by.vel = Vector2(4, speed)
		by.vel_in = by.vel
		falls += Vector2i(int(HitForce.check(by, steady, speed, 0.5, 0.0).falls), int(HitForce.check(by, shaky, speed, 0.5, 0.0).falls))
	_check(falls.x < falls.y, "balance keeps him on his feet (%d falls in 200 against %d)" % [falls.x, falls.y])


func _test_big_and_small(like: Player) -> void:
	var there := Vector2(0, 0.8)
	var big := _man(like, 108, 198, 90, 88, 80, Vector2.ZERO, Vector2(4, 5))
	var small := _man(like, 76, 175, 52, 50, 60, there, Vector2(4, 0))
	var big_on := _man(like, 108, 198, 90, 88, 80, there, Vector2(4, 0))
	var small_by := _man(like, 76, 175, 52, 50, 60, Vector2.ZERO, Vector2(4, 5))
	var down := HitForce.check(big, small, 5.0, 0.5, 0.0)
	var up := HitForce.check(small_by, big_on, 5.0, 0.5, 0.0)
	_check(down.force > up.force * 1.8, "a big, strong checker on a small man against the other way round: %.1f and %.1f m/s" % [down.force, up.force])
	_check(up.back.length() > up.change.length() and up.bounce > 0.0, "the small one bounces off (%.1f m/s back against %.1f given)" % [up.back.length(), up.change.length()])
	_check(down.back.length() < down.change.length() * 0.8 and down.bounce < up.bounce, "the big one skates on")


func _test_square(like: Player) -> void:
	var by := _man(like, 104, 193, 86, 86, 75, Vector2.ZERO, Vector2(0, 8))
	var set_up := _usual(like, Vector2(0, 0.8), Vector2(2, 0))
	var caught := _usual(like, Vector2(0, 0.8), Vector2(2, 0))
	caught.reach = Vector2(0.9, 0)
	caught.spin = 2.5
	_check(HitForce.check(by, caught, 8.0, 0.8, 0.0).force > HitForce.check(by, set_up, 8.0, 0.8, 0.0).force * 1.05, "reaching and turning, he is caught square")
	_check(HitForce.check(by, caught, 8.0, 0.8, 0.0).falls and HitForce.check(by, caught, 8.0, 0.8, 0.0).kind == "heavy", "and flattened")
	_check(is_zero_approx(HitForce.square(by, caught, 0.4)), "but not if he saw it coming")
	var slow := _usual(like, Vector2.ZERO, Vector2(2, 3))
	_check(HitForce.check(slow, caught, 3.0, 0.3, 0.0).kind != "heavy" and not HitForce.check(slow, caught, 3.0, 0.3, 0.0).falls, "ordinary contact stays ordinary")


## Catching up with somebody who skates away is leaning on him, however strong and lucky the man behind is.
func _test_from_behind(like: Player) -> void:
	var on := _usual(like, Vector2(0.8, 0), Vector2(6, 0))
	var by := _man(like, 96, 188, 93, 93, 80, Vector2.ZERO, Vector2(8.5, 0))
	var hit := HitForce.check(by, on, 2.5, 1.0, 0.0)
	_check(2.5 < HitForce.LEAST and not hit.falls and hit.kind != "heavy", "a nudge from behind is no hit and puts nobody on the ice (%.1f m/s)" % hit.force)


## Two cars: head on is one thing, and a scrape along the side another, at the very same speed.
func _test_contact(like: Player) -> void:
	var forces: Array[float] = []
	var in_step := true
	for beside: float in [0.0, 0.2, 0.4, 0.55]:
		var by := _usual(like, Vector2.ZERO, Vector2(0, 7))
		var on := _usual(like, Vector2(beside, sqrt(0.64 - beside * beside)), Vector2.ZERO)
		forces.append(HitForce.check(by, on, by.vel_in.dot(by.pos.direction_to(on.pos)), 0.7, 0.0).force)
		in_step = in_step and (forces.size() < 2 or forces[-1] < forces[-2])
	_check(in_step, "the less of him he hits, the less it does (%s m/s)" % ", ".join(forces.map(func(f: float) -> String: return "%.1f" % f)))
	_check(forces[3] < forces[0] * 0.3, "a scrape is nothing against dead on")
	var past := HitForce.full(_usual(like, Vector2.ZERO, Vector2(0, 7)), _usual(like, Vector2(0.7, 0.4), Vector2.ZERO))
	_check(past < HitForce.BRUSH, "and brushing past him is no hit")


## The same chances for a smart, good checker, an ordinary one and a poor one: who gets there, how soon and how full.
func _test_line(like: Player) -> void:
	var good := _runs(like, 90, 1.5)
	var usual := _runs(like, 70, 0.0)
	var poor := _runs(like, 48, -1.5)
	_check(good.x > usual.x and usual.x > poor.x, "smarter, better checkers catch more of him (%.2f, %.2f, %.2f of him)" % [good.x, usual.x, poor.x])
	_check(good.y < usual.y and usual.y < poor.y, "and are there sooner (%.2f, %.2f, %.2f s)" % [good.y, usual.y, poor.y])
	var smart := _runs(like, 70, 1.5)
	var skilled := _runs(like, 92, 0.0)
	_check(smart.x > usual.x and skilled.x > usual.x, "sense alone helps, and so does checking alone")


## The middle contact, 0 where he misses, and the middle time to get there, over many runs at a carrier who skates past.
func _runs(like: Player, checking: int, sense: float) -> Vector2:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var total := Vector2.ZERO
	for i in 300:
		var from := rng.randf_range(-1.0, 1.0)
		var on := _usual(like, Vector2.ZERO, Vector2(5, 0))
		var by := _man(like, 90, 186, 70, checking, 70, Vector2(3.6 + from, 3.6 - from), Vector2(0, -3))
		by.defends = sense
		var beside := CheckLine.misses_by(by, rng)
		var time := 0.0
		var contact := 0.0
		while time < 2.0:
			time += LiveGame.STEP
			var want := Vector2(0, -3)
			if by.pos.distance_to(on.pos) < CheckLine.starts(by):
				want = CheckLine.skates(by, on, beside)
			by.vel = by.vel.move_toward(want, 9.0 * LiveGame.STEP)
			by.vel_in = by.vel
			by.pos += by.vel * LiveGame.STEP
			on.pos += on.vel * LiveGame.STEP
			if by.pos.distance_to(on.pos) < 1.0:
				contact = HitForce.full(by, on)
				break
		total += Vector2(contact, time)
	return total / 300.0


## The harder it lands, the more of everything: never two answers to how hard a hit was.
func _test_one_force(like: Player) -> void:
	var by := _usual(like, Vector2.ZERO, Vector2(4, 6))
	var on := _usual(like, Vector2(0, 0.8), Vector2(4, 0))
	var last := HitForce.check(by, on, 6.0, 0.0, 0.0)
	var in_step := true
	for i in range(1, 101):
		var hit := HitForce.check(by, on, 6.0, i / 100.0, 0.0)
		in_step = in_step and hit.force >= last.force and hit.hurts >= last.hurts and hit.severity >= last.severity and hit.stagger >= last.stagger and int(hit.falls) >= int(last.falls)
		last = hit
	_check(in_step, "force, stagger, falls and how likely and how bad an injury is all rise together")
	var note := last.note(on)
	_check(note["on"] == on.player.id and note["force"] == last.force and note["hurts"] == last.hurts and note["severity"] == last.severity, "the note of the hit says all of it")
	_check(HitForce.check(by, _usual(like, Vector2(0, 0.8), Vector2(4, 0)), 6.0, 0.5, 0.0).hurts <= HitForce.HURTS_MOST, "with an end to it")
