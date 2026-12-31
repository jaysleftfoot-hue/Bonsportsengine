extends SceneTree
## One man alone: he stands, runs 40 yards, stops, is pushed; then two meet. Run with --headless -s.

func _init() -> void:
	for who: Array in [["WR", 73, 200, {"Speed": 88, "Acceleration": 88}, 4.49], ["HB", 70, 212, {"Speed": 86, "Acceleration": 87}, 4.51], ["DT", 75, 312, {"Strength": 85}, 5.05], ["LT", 78, 316, {"Strength": 85}, 5.14]]:
		var crowd := Crowd.new()
		var man := crowd.add(Man.new(who[0], who[1], who[2], who[3]))
		man.stand_at(Vector3.ZERO, PI / 2)
		var worst := [0.0, 0.0, 0.0, 0.0]
		for i in 60:
			crowd.tick(1.0 / 60)
		var stood := [man.limp, man.middle.length(), rad_to_deg(man.tilt), man.hips().y]
		man.want = Vector3(12, 0, 0)
		var from := man.middle.x
		var t := 0.0
		var ten := 0.0
		var best := 0.0
		while man.middle.x - from < 36.576 and t < 9 and not man.limp:
			crowd.tick(1.0 / 60)
			t += 1.0 / 60
			best = maxf(best, man.speed.x)
			if ten == 0.0 and man.middle.x - from > 9.144:
				ten = t
			worst[0] = maxf(worst[0], man.strain()); worst[1] = maxf(worst[1], man.wrong_knee()); worst[2] = maxf(worst[2], man.neck()); worst[3] = maxf(worst[3], man.tilt)
		man.want = Vector3.ZERO
		var fast := man.speed.x
		var at := man.middle.x
		var stop := 0.0
		while man.speed.length() > 0.5 and stop < 4 and not man.limp:
			crowd.tick(1.0 / 60)
			stop += 1.0 / 60
		print("%s stood %s | 40 yards %.2f s (combine average %.2f), 10 yards %.2f, top %.1f m/s | fell %s | stopped in %.2f s, %.1f m | bones %.1f%% knee %.0f neck %.0f tilt %.0f" % [who[0], stood, t, who[4], ten, best, man.limp, stop, man.middle.x - at, worst[0] * 100, worst[1], worst[2], rad_to_deg(worst[3])])
	quit()
