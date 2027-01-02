extends SceneTree
## How open receivers are. For every pass: metres to the nearest defender at the throw and when the ball gets there, by kind of coverage,
## and whether anybody on defense stands idle while the ball is in the air or just after the catch.
## check_coverage.gd <from> <to> [limit]: with a limit it fails when the middle pass is thrown to somebody more open than that.

func _flat(way: Vector3) -> Vector3:
	return Vector3(way.x, 0, way.z)


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var at_throw: Array[float] = []
	var at_catch: Array[float] = []
	for n in range(int(args[0]), int(args[1]) + 1):
		var s := Snap.new(n, "pass")
		var target: Man
		var first := 0.0
		var last := -1.0
		var thrown := 0.0
		var gain := 0.0
		var by := ""
		var idle := 0.0
		var ticks := 0
		for tick in 900:
			s.step()
			if s.thrown and target == null and s.target:
				target = s.target
				thrown = s.time
				first = _nearest(s, target)[0]
				by = _nearest(s, target)[1]
			if target and last < 0.0:
				for k in range(11, 22):
					var man := s.crowd.men[k]
					if man.limp or not man.on_feet:
						continue
					ticks += 1
					if man.speed.length() < 0.7 and _flat(man.middle - target.middle).length() > 3.0:
						idle += 1.0
				if s.result != "" or s.ball.holder or s.over >= 0.0:
					last = _nearest(s, target)[0]
					gain = target.middle.x
			if s.over >= 0.0:
				break
		if target == null:
			print("pass %d: not thrown, %s" % [n, s.result])
			continue
		at_throw.append(first)
		at_catch.append(last)
		print("pass %2d %-18s %-9s %4.1f m deep, thrown %.2f s, open %.1f at the throw (%s), %.1f at the ball, %s, idle %.0f%%" % [n, s.coverage.name, "man" if s.coverage.call.get("plays", "") == "man" else str(s.coverage.call.get("plays", "")), gain, thrown, first, by, last, s.result, 100.0 * idle / maxf(ticks, 1.0)])
	at_throw.sort()
	at_catch.sort()
	var middle := at_throw[at_throw.size() / 2]
	print("SUM %d passes: open %.2f m at the throw, %.2f at the ball" % [at_throw.size(), middle, at_catch[at_catch.size() / 2]])
	if args.size() > 2:
		print("ALL GOOD" if middle <= float(args[2]) else "FAIL receivers are too open")
	quit()


func _nearest(s: Snap, target: Man) -> Array:
	var best := 99.0
	var who := ""
	for k in range(11, 22):
		var man := s.crowd.men[k]
		if man.limp:
			continue
		var off := _flat(man.middle - target.middle).length()
		if off < best:
			best = off
			who = "%s %s" % [man.place, s.coverage.jobs[k - 11]]
	return [best, who]
