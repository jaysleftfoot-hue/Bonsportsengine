extends SceneTree
## Nobody is down before a knee, an elbow or his body touches the ground, or a foot is out of bounds: check_down.gd <from> <to>.
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var wrong := 0
	var ends := {"down": 0, "out": 0, "stopped": 0, "scored": 0, "other": 0}
	var waits := PackedFloat64Array()
	for n in range(int(a[0]), int(a[1]) + 1):
		for kind: String in ["run", "pass"]:
			var s := Snap.new(n, kind)
			while s.time < 14.0 and s.over < 0.0:
				s.step()
			var has: Man = s.ball.holder
			if has == null or s.over < 0.0:
				ends["other"] += 1
				continue
			var low := ""
			for i in [5, 6, 9, 10, 11, 12, 0, 1, 2, 3, 4]:
				if low == "" and has.x[i].y < has.ground[i] + 0.02:
					low = ["back", "chest", "head", "shoulder", "shoulder", "elbow", "elbow", "", "", "hip", "hip", "knee", "knee"][i]
			var out := maxf(absf(has.x[13].z), absf(has.x[14].z)) > Snap.FIELD - 0.06
			var how := "scored" if absf(s.ball.at.x) > 47.9 else "down" if low != "" else "out" if out else "stopped" if s._stuck > Snap.STOPPED - 0.05 else "other"
			ends[how] += 1
			if how == "down" and has.limp:
				waits.append(s.crowd.now - has.down_at)
			if how == "other":
				wrong += 1
				print("  %s %d: whistle at %.2f for %s, and nothing of him is down" % [kind, n, s.over, has.place])
	waits.sort()
	print("DOWN: %s, from the first tip to the ground middle %.2f s, longest %.2f; %s" % [ends, waits[waits.size() / 2] if waits.size() else 0.0, waits[-1] if waits.size() else 0.0, "ALL GOOD" if wrong == 0 else "%d WRONG" % wrong])
	quit()
