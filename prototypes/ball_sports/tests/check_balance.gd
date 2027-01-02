extends SceneTree
## Where his centre of gravity is: as high as measured on people, over the middle of his feet when he stands, and over them while he
## stops, whatever he weighs and however tall he is.

var wrong := 0


func _init() -> void:
	for who: Array in [["CB", 70, 185], ["WR", 76, 205], ["HB", 70, 215], ["QB", 76, 222], ["LT", 78, 320], ["DT", 74, 310]]:
		var man := Man.new(who[0], float(who[1]), float(who[2]))
		man.stand_at(Vector3.ZERO, 0.0)
		# Upright, as they measure people: the share of his height.
		var high := 0.0
		for i in BseAthlete.POINTS:
			high += BseAthlete.STAND[i].y * BseAthlete.SHARE[i]
		high /= 1.93
		man.low = 1.0
		man.lean = 0.0
		var crowd := Crowd.new()
		crowd.add(man)
		for t in 180:
			crowd.tick(1.0 / 60.0, func(_h: float) -> void: pass)
		var ankles := (man.x[13] + man.x[14]) * 0.5
		var off := Basis(Vector3.UP, man._yaw).inverse() * (man.middle - ankles)
		var ahead := off.z / man.size
		_say("%s %d in %d lb: %.1f%% of his height, %.1f cm ahead of his ankles, %.1f cm to the side" % [who[0], who[1], who[2], high * 100.0, ahead * 100.0, absf(off.x) * 100.0],
			high > 0.55 and high < 0.59 and ahead > 0.02 and ahead < 0.08 and absf(off.x) < 0.03 and not man.limp)
	# Runs each way without turning, and stops: nobody goes over, and he comes to rest with his weight between heels and toes.
	for way in 8:
		for who: Array in [["FS", 72, 200], ["ROLB", 75, 245], ["LT", 78, 320]]:
			var man := Man.new(who[0], float(who[1]), float(who[2]))
			man.stand_at(Vector3.ZERO, 0.0)
			var crowd := Crowd.new()
			crowd.add(man)
			man.face = 0.0
			var goes := Vector3(sin(way * TAU / 8.0), 0, cos(way * TAU / 8.0))
			var fell := false
			var most := 0.0
			for t in 260:
				man.want = goes * 5.0 if t < 110 else Vector3.ZERO
				crowd.tick(1.0 / 60.0, func(_h: float) -> void: pass)
				fell = fell or man.limp
				most = maxf(most, man.tilt)
			var off := Basis(Vector3.UP, man._yaw).inverse() * (man.middle - (man.x[13] + man.x[14]) * 0.5)
			_say("%s goes %d degrees and stops: %.2f rad off at most, rests %.1f cm ahead of his ankles" % [who[0], way * 45, most, off.z * 100.0], not fell and off.z > -0.02 and off.z < 0.13 and absf(off.x) < 0.10, way == 2 or way == 4)
	print("BALANCE: ", "ALL GOOD" if wrong == 0 else "%d WRONG" % wrong)
	quit(1 if wrong else 0)


func _say(what: String, fine: bool, always := true) -> void:
	if not fine:
		wrong += 1
	if always or not fine:
		print("  ok    " if fine else "  WRONG ", what)
