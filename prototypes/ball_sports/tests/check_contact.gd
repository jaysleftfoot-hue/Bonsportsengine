extends SceneTree
## Two men meet: a tackle at different heights, speeds and weights, then a block with low and with high pads.
const STEP := 1.0 / 60

func _init() -> void:
	print("A tackle head on: runner HB 212 lb; both run until they meet")
	for row: Array in [["CB", 71, 194, 70, 8.0, 0.55], ["MLB", 73, 238, 80, 8.0, 0.55], ["MLB", 73, 238, 80, 8.0, 0.2], ["DT", 75, 312, 80, 6.0, 0.5], ["CB", 71, 194, 70, 3.0, 0.5]]:
		var crowd := Crowd.new()
		var runner := crowd.add(Man.new("HB", 70, 212, {"Speed": 86, "Acceleration": 87, "Break tackle": 75}))
		var other := crowd.add(Man.new(row[0], row[1], row[2], {"Tackling": row[3], "Speed": 80}))
		runner.stand_at(Vector3(-9, 0, 0), PI / 2)
		runner.pose = "carry"
		other.stand_at(Vector3(9 if row[4] > 4 else 4, 0, 0.0), -PI / 2)
		other.lean = row[5]
		other.low = 0.86
		runner.want = Vector3(9, 0, 0)
		var before := Vector3.ZERO
		var met := -1.0
		var speeds := []
		var deep := 0.0
		var strain := 0.0
		var knee := 0.0
		var neck := 0.0
		for i in 60 * 5:
			other.want = Vector3(-row[4], 0, 0)
			var gap := runner.middle.distance_to(other.middle)
			if gap < 1.6 and not other.limp:
				var back := runner.chest() * 0.5 + runner.hips() * 0.5
				for k in 2:
					other.hand_to[k] = back + Vector3(0.12, 0, (1 if k else -1) * 0.22)
					crowd.take_hold(other, k, runner, 600.0 + 14.0 * other.rating("Tackling"), [0, 1, 2, 8, 9])
			if met < 0.0:
				before = crowd.momentum()
				speeds = [runner.speed.x, other.speed.x]
			crowd.tick(STEP)
			if met < 0.0 and not crowd.pushes.is_empty():
				met = crowd.now
			if met >= 0.0:
				var worst := crowd.deepest()
				deep = maxf(deep, worst["deep"])
				for man in crowd.men:
					strain = maxf(strain, man.strain()); knee = maxf(knee, man.wrong_knee()); neck = maxf(neck, man.neck())
				if crowd.now > met + 2.5:
					break
		print("%s %d lb lean %.1f: met at %.1f and %.1f m/s | hardest tick %.0f Ns | runner %s, tackler %s | ends %.1f m from the hit | overlap %.0f mm, bones %.0f%%, knee %.0f, neck %.0f, holds %d torn %d" % [row[0], row[2], row[5], speeds[0], speeds[1], crowd.hardest, "down after %.2f s" % (runner.down_at - met) if runner.limp else "up", "down" if other.limp else "up", runner.middle.x + 0.0, deep * 1000, strain * 100, knee, neck, crowd.holds.size(), crowd.torn])
	print("A block: both 310 lb, how far the blocker gets in 2.5 s")
	for row: Array in [[80, 80, 0.6, 0.6], [80, 80, 0.6, 0.25], [80, 80, 0.25, 0.6], [95, 60, 0.6, 0.6], [60, 95, 0.6, 0.6]]:
		var crowd := Crowd.new()
		var one := crowd.add(Man.new("LG", 76, 310, {"Strength": row[0], "Footwork": 70}))
		var two := crowd.add(Man.new("DT", 75, 310, {"Strength": row[1], "Footwork": 70}))
		one.stand_at(Vector3(-0.75, 0, 0.05), PI / 2)
		two.stand_at(Vector3(0.75, 0, -0.05), -PI / 2)
		for i in 2:
			crowd.men[i].lean = row[2 + i]
			crowd.men[i].low = 0.80 if row[2 + i] > 0.5 else 0.93
			crowd.men[i].pose = "block"
		var deep := 0.0
		var fell := -1
		for i in 150:
			for man: Man in crowd.men:
				var to: Man = crowd.men[1 - man.id]
				man.work(to, Vector3(1 if man.id == 0 else -1, 0, 0), 3.0)
				man.drives = man.middle.distance_to(to.middle) < 1.9
				for k in 2:
					man.hand_to[k] = to.chest() - man.ahead() * 0.12 + Vector3(0, -0.1, (0.14 if k == int(man.id == 0) else -0.14))
					if man.id == 0 and man.middle.distance_to(to.middle) < 1.9:
						crowd.take_hold(man, k, to, 500.0, [0, 1], 0.07)
			crowd.tick(STEP)
			if i % 10 == 0 and row[0] == 80 and OS.get_cmdline_user_args().has("trace"):
				print("  %d x %.2f %.2f z %.2f %.2f hips %.2f %.2f tilt %.0f %.0f load %.0f %.0f feet back %.2f %.2f lean %.2f %.2f" % [i, one.middle.x, two.middle.x, one.middle.z, two.middle.z, one.hips().y, two.hips().y, rad_to_deg(one.tilt), rad_to_deg(two.tilt), one.load, two.load, one.middle.x - (one.x[13].x + one.x[14].x) / 2, (two.x[13].x + two.x[14].x) / 2 - two.middle.x, acos(one.facing.y.y), acos(two.facing.y.y)])
			deep = maxf(deep, crowd.deepest()["deep"])
			if fell < 0 and (one.limp or two.limp):
				fell = i
		print("Strength %d against %d, lean %.2f against %.2f: moved %.2f m, fell %s %s (tick %d), overlap %.0f mm, load %.0f N" % [row[0], row[1], row[2], row[3], (one.middle.x + two.middle.x) / 2, one.limp, two.limp, fell, deep * 1000, one.load])
	quit()
