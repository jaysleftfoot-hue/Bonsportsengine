extends SceneTree
## check_drive.gd from to : six inside runs from one formation, then play action, next to the same play action without the runs before it.
const SHOWN := {"formation": "back behind", "strong": 1.0, "gap": 0.9}


func _run(snap: Snap) -> Dictionary:
	snap.checks = false
	var found := {"came_up": 9.0, "open": 0.0, "read": 9.0}
	var mlb := snap.man_at("MLB")
	var te := snap.man_at("TE")
	while snap.time < 9.0 and snap.over < 0.0:
		snap.step()
		if snap.time < 2.6:
			found["came_up"] = minf(found["came_up"], minf(mlb.middle.x, snap.man_at("LOLB").middle.x))
		if found["read"] == 9.0 and snap.time > 0.0 and mlb.speed.x < -2.0:
			found["read"] = snap.time
		if not snap.thrown:
			var gap := 99.0
			for man in snap.crowd.men:
				if man.team == 1:
					gap = minf(gap, man.middle.distance_to(te.middle))
			found["open"] = gap
	found["spot"] = snap.spot
	found["result"] = snap.result
	found["to"] = snap.target.place if snap.target else "-"
	return found


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	for n in range(int(a[0]), int(a[1]) + 1):
		var drive := Drive.new(n)
		var line := ""
		for k in 6:
			var snap := drive.snap("run", SHOWN)
			var e: Dictionary = snap.expects[15]
			var got := _run(snap)
			line += " %d:%.2fs/%.0fyd%s" % [e["stage"], got["read"], got["spot"], "!" if e["jumps"] else ""]
			drive.watched(snap)
		# The call stays hidden: with the same memory everybody expects the same, whatever comes, and stands the same at the snap.
		var said := []
		var stood := []
		for kind: String in ["run", "pass", "fake"]:
			var own := SHOWN.duplicate()
			own["teams"] = n
			var one := Snap.new(n * 100 + 7, kind, own)
			one.remember(drive.minds)
			while one.time < 0.0:
				one.step()
			said.append(str(one.expects))
			stood.append(str(one.crowd.men.slice(11, 22).map(func(m: Man) -> Vector3: return m.middle)))
		var hidden: bool = said[0] == said[1] and said[1] == said[2] and stood[0] == stood[1] and stood[1] == stood[2]
		var primed := _run(drive.snap("fake", SHOWN))
		var fresh_drive := Drive.new(n)
		fresh_drive.plays = 6
		var fresh := _run(fresh_drive.snap("fake", SHOWN))
		print("D %d runs%s | hidden %s | after runs: up to %.1f m, TE free %.1f m, %s %s %.0f yd | cold: %.1f, %.1f, %s %s %.0f" % [n, line, hidden, primed["came_up"], primed["open"], primed["to"], primed["result"], primed["spot"], fresh["came_up"], fresh["open"], fresh["to"], fresh["result"], fresh["spot"]])
	quit()
