extends SceneTree
## Nobody falls for no reason: check_falls.gd alone | plays <kind> <from> <to> [most]
## "alone": one man on an empty field brakes, cuts, turns back and sprints off again. Not one of them may go down.
## "plays": whole plays. A fall nobody touched, held, hit or meant counts as a fall alone; no more than [most] of them (0 if not given).
var wrong := 0

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	if a.is_empty() or a[0] == "alone":
		_alone()
		_stops()
	else:
		_plays(a[1], int(a[2]), int(a[3]), int(a[4]) if a.size() > 4 else 0)
	print("FALLS: %s" % ("ALL GOOD" if wrong == 0 else "%d WRONG" % wrong))
	quit(mini(wrong, 1))


func _alone() -> void:
	var men := [["WR", 72, 195, 93], ["HB", 70, 212, 88], ["MLB", 74, 240, 80], ["RG", 76, 315, 60], ["DT", 75, 305, 64]]
	for pose in ["ready", "run"]:
		for turn: float in [0.0, 45.0, 90.0, 135.0, 180.0]:
			for after: float in [0.0, 5.0, 9.0]:
				var down := []
				for row: Array in men:
					var crowd := Crowd.new()
					var man: Man = crowd.add(Man.new(row[0], row[1], row[2], {"Speed": row[3], "Acceleration": row[3], "Agility": 75, "Change of direction": 75}))
					man.stand_at(Vector3.ZERO, 0.0)
					man.pose = pose
					var way := Vector3(0, 0, 1)
					for i in 60 * 5:
						var t := i / 60.0
						# Off at a sprint, the cut at 2 s, back the first way at 3.2 s.
						var now := way * 9.5 if t < 2.0 or t > 3.2 else way.rotated(Vector3.UP, deg_to_rad(turn)) * after
						man.want = now
						man.face = atan2(now.x, now.z) if now.length() > 0.3 else 0.0
						crowd.tick(1.0 / 60)
						if man.limp:
							down.append("%s at %.1f s" % [row[0], t])
							break
				if not down.is_empty():
					wrong += down.size()
					print("FAIL %s, cut of %d degrees to %d m/s: down %s" % [pose, turn, after, ", ".join(down)])


## Who stops out of a run keeps his chest up and his hands above his knees; he doesn't sit there bent over with his hands on them.
func _stops() -> void:
	for fast: float in [4.5, 7.0]:
		for back: float in [0.5, -2.0]:
			var crowd := Crowd.new()
			var man: Man = crowd.add(Man.new("WR", 72, 195, {"Speed": 90, "Acceleration": 90, "Agility": 80, "Change of direction": 80}))
			man.stand_at(Vector3.ZERO, 0.0)
			man.pose = "run"
			man.lean = 0.2
			man.low = 0.90
			var bent := 0.0
			var low := 9.0
			for i in 60 * 3:
				var t := i / 60.0
				man.want = Vector3(0, 0, fast if t < 1.8 else back)
				crowd.tick(1.0 / 60)
				if t > 2.05 and man.speed.z > 0.3:
					bent = maxf(bent, rad_to_deg(asin(clampf(man.facing.y.z, -1.0, 1.0))))
					low = minf(low, maxf(man.x[7].y, man.x[8].y) - maxf(man.x[11].y, man.x[12].y))
			print("stops from %.1f m/s: bent %.0f degrees at most, a hand at least %.2f m above his knees" % [fast, bent, low])
			if bent > 28.0 or low < 0.12:
				wrong += 1
				print("FAIL: bent over as he stops")


func _plays(kind: String, from: int, to: int, most: int) -> void:
	var alone := 0
	var ticks := 0
	for n in range(from, to + 1):
		var s := Snap.new(n, kind)
		s.checks = false
		var last := {}
		while s.time < 10.0 and s.over < 0.0:
			var was := {}
			for m: Man in s.crowd.men:
				was[m.id] = m.limp
			var had := s.carrier
			s.step()
			ticks += 1
			if s.carrier and s.carrier != had and s.recovered >= 0:
				# He threw himself on a loose ball: that fall is meant.
				last[s.carrier.id] = s.time
			for k in s.crowd.pushes:
				last[int(k) / 100] = s.time
				last[int(k) % 100] = s.time
			for m: Man in s.crowd.men:
				if s.crowd.held(m) > 0 or m.tied[0] or m.tied[1] or m.dazed > 0.05 or m.flies >= 0.0:
					last[m.id] = s.time
				if m.limp and not was[m.id] and s.time - last.get(m.id, -9.0) > 0.75:
					alone += 1
					print("  alone: %s %d, %s (%d) after %.2f s at %.1f m/s" % [kind, n, m.place, m.id, s.time, m.speed.length()])
	if ticks < 60 * (to - from + 1):
		wrong += 1
		print("FAIL: the plays didn't run")
	print("%s %d to %d: %d fell with nobody near, %d allowed" % [kind, from, to, alone, most])
	if alone > most:
		wrong += 1
