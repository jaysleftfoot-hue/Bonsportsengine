extends SceneTree
## A lineman comes out of his stance with nobody in front of him: does he stay on his feet?
func _init() -> void:
	for lean: float in [0.42, 0.62]:
		var crowd := Crowd.new()
		var man := crowd.add(Man.new("LG", 76, 314, {"Strength": 80, "Footwork": 75}))
		man.pose = "three"; man.lean = 1.05; man.low = 0.66
		man.stand_at(Vector3.ZERO, PI / 2)
		for i in 180:
			if i == 60:
				man.pose = "block"; man.lean = lean; man.low = 0.82; man.want = Vector3(6, 0, 0)
			crowd.tick(1.0 / 60)
			if i % 10 == 9 and i < 130:
				print("%d x %.2f v %.2f hips %.2f com %.2f goal %.2f tilt %.0f %s" % [i, man.middle.x, man.speed.x, man.hips().y, man.middle.y, man._goal_high, rad_to_deg(man.tilt), "down" if man.limp else ""])
	quit()
