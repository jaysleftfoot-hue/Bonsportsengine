extends SceneTree
func _init() -> void:
	var crowd := Crowd.new()
	var man := crowd.add(Man.new("WR", 73, 200, {"Speed": 88, "Acceleration": 88}))
	man.stand_at(Vector3.ZERO, PI / 2)
	for i in 90:
		if i == 40 and OS.get_cmdline_user_args().has("run"):
			man.want = Vector3(12, 0, 0)
		if i % 4 == 0:
			print("%2d mid %.2v v %.2v spin %.2v hips %.2f tilt %.0f feet %.2v L %.2v R %.2v on %s up %.2v" % [i, man.middle, man.speed, man.spin, man.hips().y, rad_to_deg(man.tilt), man._feet, man.x[13] - man.middle, man.x[14] - man.middle, man.on_feet, man.facing.y])
		crowd.tick(1.0 / 60)
	quit()
