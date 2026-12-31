extends SceneTree
## Cuts, reversals and starts of men who run alone: nobody may fall untouched, and how sharp a cut is has to look like a real one.

func _init() -> void:
	var fell := 0
	var all := 0
	for row: Array in [["CB", 71, 194], ["HB", 70, 212], ["LOLB", 75, 246], ["DT", 75, 312]]:
		for pace: float in [4.0, 6.0, 8.0, 12.0]:
			var line := "%s at %.0f m/s:" % [row[0], pace]
			for degrees: float in [30.0, 60.0, 90.0, 135.0, 180.0]:
				var downs := 0
				var took := 0.0
				var worst := 0.0
				for start in 6:
					var crowd := Crowd.new()
					var man := crowd.add(Man.new(row[0], row[1], row[2], {}))
					man.lean = 0.30
					man.low = 0.90
					man.stand_at(Vector3.ZERO, 0.0)
					man.want = Vector3(0, 0, pace)
					for t in 150 + start * 5:
						crowd.tick(1.0 / 60.0, func(_h: float) -> void: pass)
					var to := Vector3(0, 0, 1).rotated(Vector3.UP, deg_to_rad(degrees))
					man.want = to * 9.0
					man.face = atan2(to.x, to.z)
					var there := 0
					for t in 120:
						crowd.tick(1.0 / 60.0, func(_h: float) -> void: pass)
						worst = maxf(worst, man.tilt)
						if man.limp: break
						if there == 0 and man.speed.length() > 3.0 and man.speed.normalized().dot(to) > 0.95: there = t
					all += 1
					downs += int(man.limp)
					took += there / 360.0
				fell += downs
				line += "  %.0f: fell %d, %.2f s, tilt %.2f" % [degrees, downs, took, worst]
			print(line)
	print("CUTS fell %d of %d" % [fell, all])
	quit()
