extends SceneTree
## Bodies that move by their own muscles: getting up from every side, being held down, tiring, and the same result however many
## cores share the work. Add `talk` to see every try.

const STEP := 1.0 / 60.0
var failed := 0
var talk := false


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	failed += int(not ok)


func _initialize() -> void:
	talk = "talk" in OS.get_cmdline_user_args()
	_gets_up()
	_held_down()
	_tires()
	_spreads()
	_scene_done()


func _scene_done() -> void:
	print("ALL PASSED" if failed == 0 else "%d FAILED" % failed)
	quit(1 if failed else 0)


## Knocked down from eight sides, standing and running, light and heavy.
func _gets_up() -> void:
	var slowest := 0.0
	var quickest := 99.0
	var up := 0
	var fell := 0
	var strain := 0.0
	var knee := 0.0
	var neck := 0.0
	var under := 0.0
	var fastest := 0.0
	var again := 0
	for n in 32:
		var crowd := BseCrowd.new()
		var man := crowd.add(BseAthlete.new("Man", 69.0 + n % 9, 180.0 + (n % 5) * 35.0))
		man.stand_at(Vector3.ZERO, 0.4 * n)
		man.face = 0.4 * n
		for i in 20 + n % 7:
			if n >= 16:
				man.want = man.ahead() * 5.0
			crowd.tick(STEP)
		var way := Vector3(sin(n * TAU / 8), 0, cos(n * TAU / 8))
		for i in BseAthlete.POINTS:
			man.v[i] += way * (10.0 if i < 9 else 0.5)
		man.want = Vector3.ZERO
		var stood := -1.0
		var t := 0.0
		while t < 8.0 and (stood < 0.0 or t < stood + 1.5):
			if man.limp and crowd.now > man.down_at + 0.5:
				man.get_up()
			var was := man.limp
			var before := man.x.duplicate()
			crowd.tick(STEP)
			t += STEP
			if was and not man.limp:
				stood = t
				if talk:
					print("   stands: speed %.1v spin %.1v tilt %.0f, weight %.2v off his feet" % [man.speed, man.spin, rad_to_deg(man.tilt), man.middle - (man.x[13] + man.x[14]) / 2])
				slowest = maxf(slowest, crowd.now - man.down_at)
				quickest = minf(quickest, crowd.now - man.down_at)
			elif stood > 0.0 and man.limp:
				again += 1
				stood = -1.0
			if man.rises >= 0:
				strain = maxf(strain, man.strain())
				knee = maxf(knee, man.wrong_knee())
				neck = maxf(neck, man.neck())
				for i in BseAthlete.POINTS:
					under = maxf(under, man.ground[i] - man.x[i].y)
					fastest = maxf(fastest, man.x[i].distance_to(before[i]) / STEP)
		fell += int(man.down_at > 0.0)
		up += int(man.down_at > 0.0 and not man.limp)
		if talk:
			print("%2d: %s, %s, tilt %.0f, hips %.2f, rises %d" % [n, "fell %.2f" % man.down_at if man.down_at > 0 else "kept his feet", "up at %.2f" % stood, rad_to_deg(man.tilt), man.hips().y, man.rises])
	_check(fell >= 20 and up == fell, "%d of 32 went down, %d of them got up again" % [fell, up])
	_check(again == 0, "nobody falls over again in the second after it (%d)" % again)
	_check(quickest > 1.0 and slowest < 4.0, "it takes %.1f to %.1f seconds from the fall" % [quickest, slowest])
	_check(strain < 0.04 and knee < 12.0 and neck < 60.0, "bones %.1f%% off, knee %.0f, neck %.0f degrees at worst" % [strain * 100, knee, neck])
	_check(under < 0.02 and fastest < 7.0, "%.0f mm into the ground, no part faster than %.1f m/s" % [under * 1000, fastest])


## With somebody on his back he gets up later or not at all, and always once he is let go.
func _held_down() -> void:
	var times: Array[float] = []
	for pounds: float in [0.0, 200.0, 310.0]:
		var crowd := BseCrowd.new()
		var one := crowd.add(BseAthlete.new("Under", 74, 210))
		one.stand_at(Vector3.ZERO, 0.0)
		for i in BseAthlete.POINTS:
			one.v[i] += Vector3(0, 0, 10.0 if i < 9 else 0.5)
		for i in 90:
			crowd.tick(STEP)
		var two: BseAthlete
		if pounds > 0.0:
			two = crowd.add(BseAthlete.new("On top", 76, pounds))
			# Laid on him, belly down, the same way round.
			two.stand_at(Vector3(one.middle.x, 0.0, one.middle.z), one._yaw)
			var way := one.facing.y
			way.y = 0.0
			var lies := Basis(Vector3.UP.cross(way.normalized()), way.normalized(), Vector3.DOWN)
			lies.x = lies.y.cross(lies.z)
			var middle := two.middle
			var turned := two.facing.inverse()
			for i in BseAthlete.POINTS:
				two.x[i] = lies * (turned * (two.x[i] - middle)) + Vector3(one.middle.x, 0.62, one.middle.z)
				two.prev[i] = two.x[i]
				two.v[i] = Vector3.ZERO
			two.look()
			two.limp = true
			two.down_at = crowd.now
		for i in 30:
			crowd.tick(STEP)
		if two:
			for hand in 2:
				two.x[7 + hand] = one.chest() + one.facing.x * (0.2 - 0.4 * hand)
				crowd.take_hold(two, hand, one, 4000.0, [0, 1] as Array[int], 0.6)
		var took := 9.0
		for i in 360:
			one.get_up()
			crowd.tick(STEP)
			if not one.limp and took > 8.0:
				took = i * STEP
		times.append(took)
		if two:
			crowd.holds.clear()
			for i in 360:
				one.get_up()
				two.get_up()
				crowd.tick(STEP)
			_check(not one.limp and not two.limp, "let go by %d pounds, both are on their feet" % pounds)
			_check(crowd.deepest()["deep"] < 0.03, "and %.0f mm inside each other" % (crowd.deepest()["deep"] * 1000))
	_check(times[1] > times[0] and times[2] > times[0] * 1.5, "up after %.1f s alone, %.1f s with 200 pounds holding on to his back, %.1f s with 310 (9 is never)" % times)


func _tires() -> void:
	var fresh := BseStamina.new()
	var t := 0.0
	while fresh.store > 0.0 and t < 600.0:
		fresh.spend(BseStamina.costs(8.0), 0.1)
		t += 0.1
	_check(t > 35.0 and t < 90.0, "flat out at 8 m/s he is spent after %.0f s, a 400 m runner after about 45 to 55" % t)
	var jog := BseStamina.new()
	for i in 6000:
		jog.spend(BseStamina.costs(3.5), 0.1)
	_check(jog.tired() == 0.0, "ten minutes of jogging at 3.5 m/s don't tire him")
	t = 0.0
	while fresh.store < fresh.full * 0.5 and t < 900.0:
		fresh.spend(BseStamina.costs(0.8), 0.1)
		t += 0.1
	_check(t > 40.0 and t < 200.0, "walking about, half of it is back after %.0f s" % t)
	# The same man over the same 40 yards, fresh and spent.
	var times: Array[float] = []
	for spent in 2:
		var crowd := BseCrowd.new()
		var man := crowd.add(BseAthlete.new("Runner", 73, 205))
		man.stamina = BseStamina.new()
		man.stamina.store *= 1.0 - spent
		man.stand_at(Vector3.ZERO, 0.0)
		t = 0.0
		while man.middle.z < 36.576 and t < 12.0:
			man.want = Vector3(0, 0, 12)
			crowd.tick(STEP)
			t += STEP
		times.append(t)
	_check(times[1] > times[0] * 1.08 and times[1] < times[0] * 1.35, "40 yards in %.2f s fresh and %.2f s spent" % [times[0], times[1]])


## Fourteen men run into each other: one core and all of them give the same to the last digit.
func _spreads() -> void:
	var ends: Array[int] = []
	var cost: Array[float] = []
	for spread: bool in [false, true, true]:
		var crowd := BseCrowd.new()
		crowd.spreads = spread
		for i in 22:
			var man := crowd.add(BseAthlete.new("Man %d" % i, 70 + i % 8, 190 + (i % 6) * 22))
			man.stamina = BseStamina.new()
			man.stand_at(Vector3((i % 11) * 0.9 - 4.5, 0, -3.0 if i < 11 else 3.0), 0.0 if i < 11 else PI)
		var used := 0
		for n in 300:
			for man in crowd.men:
				man.want = man.ahead() * 6.0 if n < 120 else Vector3.ZERO
				if man.limp and crowd.now > man.down_at + 0.8:
					man.get_up()
			var from := Time.get_ticks_usec()
			crowd.tick(STEP)
			used += Time.get_ticks_usec() - from
		var all := []
		for man in crowd.men:
			all.append(man.x)
			all.append(man.v)
		ends.append(all.hash())
		cost.append(used / 300.0 / 1000.0)
		if talk:
			print("poses+finding %.1f, muscles %.1f, bones %.1f, contacts %.1f" % Array(crowd.cost).map(func(c: float) -> float: return c / 300000.0))
	_check(ends[0] == ends[1] and ends[1] == ends[2], "22 men, five seconds: the same on one core and on all, twice (%x)" % ends[0])
	print("      %.1f ms a tick on one core, %.1f on all" % [cost[0], cost[1]])
