extends SceneTree
## Nobody of the offense may move in the last moment before the snap: a foot tap there would be a false start. The viewer holds the film for
## 2.4 s at 0.14 s before the snap and breathes over the 0.1 s before that, so this is all anybody sees.
## check_still.gd <from> <to>
const FEET := 0.015
const BODY := 0.03

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var wrong := 0
	var men := 0
	var worst := {"foot": 0.0, "body": 0.0}
	for kind: String in ["pass", "run"]:
		for n in range(int(args[0]), int(args[1]) + 1):
			var s := Snap.new(n, kind)
			while s.time < -0.245:
				s.step()
			var feet: Array = []
			var body: Array = []
			for man in s.crowd.men.slice(0, 22):
				feet.append([man.x[13], man.x[14]])
				body.append(man.middle)
			while s.time < -0.025 and not s.snapped:
				s.step()
			for man in s.crowd.men.slice(0, 22):
				var foot: float = maxf(man.x[13].distance_to(feet[man.id][0]), man.x[14].distance_to(feet[man.id][1]))
				var all: float = man.middle.distance_to(body[man.id])
				if man.id < 11:
					men += 1
					worst["foot"] = maxf(worst["foot"], foot)
					worst["body"] = maxf(worst["body"], all)
				if man.id < 11 and (foot > FEET or all > BODY):
					wrong += 1
					if wrong < 15:
						print("  %s %d, %s (%d) %s: foot %.0f mm, body %.0f mm" % [kind, n, man.place, man.id, man.pose, foot * 1000, all * 1000])
	print("STILL: %d men, worst foot %.0f mm, body %.0f mm; %s" % [men, worst["foot"] * 1000, worst["body"] * 1000, "ALL GOOD" if wrong == 0 else "FAIL %d moved" % wrong])
	quit()
