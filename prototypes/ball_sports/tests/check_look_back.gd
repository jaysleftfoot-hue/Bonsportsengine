extends SceneTree
## A receiver at full speed looks round for the ball to his left and to his right, and cuts. Does he stay up?
func _init() -> void:
	for how: Array in [[0.75, 0.0], [-0.75, 0.0], [0.0, 1.0], [0.0, 1.57]]:
		var crowd := Crowd.new()
		var man := crowd.add(Man.new("WR", 73, 200, {"Speed": 88, "Acceleration": 88}))
		man.lean = 0.2; man.low = 0.95
		man.stand_at(Vector3.ZERO, PI / 2)
		var tilt := 0.0
		for i in 270:
			var way: float = PI / 2 + (how[1] if i > 150 else 0.0)
			man.want = Vector3(sin(way), 0, cos(way)) * 9.0
			man.face = way + (how[0] if i > 150 else 0.0)
			crowd.tick(1.0 / 60)
			tilt = maxf(tilt, man.tilt)
			if man.limp: break
		print("looks %.2f cuts %.2f: %s, speed %.1f, most tilt %.0f" % [how[0], how[1], "fell %.2f s after it" % (man.down_at - 2.5) if man.limp else "up", man.speed.length(), rad_to_deg(tilt)])
	quit()
