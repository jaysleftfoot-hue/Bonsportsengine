extends SceneTree
## A swing with nothing to hit, and what each shift of the hands does to it.
func _init() -> void:
	var its := {"Power": 75, "Contact": 75, "Speed": 60}
	for shift: Vector3 in [Vector3.ZERO, Vector3(0, 0.15, 0), Vector3(0, -0.15, 0), Vector3(0, 0, 0.12), Vector3(0, 0, -0.12)]:
		print(shift, " ", Batter.practise(Man.new("RF", 74, 212, its), shift))
	var knows := Batter.new(Man.new("RF", 74, 212, its))
	var t := Time.get_ticks_msec()
	knows.learn()
	for one: Dictionary in knows._knows:
		print("shift %.2v time %.3f at %.2v fast %.1f off %.3f" % [one["shift"], one["time"], one["at"], one["fast"], one["off"]])
	print("learnt in %d ms" % (Time.get_ticks_msec() - t))
	if OS.get_cmdline_user_args().has("trace"):
		var crowd := Crowd.new()
		var one := Batter.new(crowd.add(Man.new("RF", 74, 212, its)))
		one.ready_up()
		crowd.things.append(one.bat)
		for i in 75:
			if i == 40: one.swing()
			one.think()
			crowd.tick(1.0 / 60)
			if i % 8 == 0 or i >= 40 and i < 62:
				print("%d hands %.2v goal %.2v bat %.2v spin %.0f sweet %.1f m/s at %.2v yaw %.2f real %.2f tilt %.0f pull %.0f chest %.2v %s" % [i, one.man.x[7], one.man.hand_to[0], one.bat.dir(), (one.bat.v[1] - one.bat.v[0]).length() / 0.5925, one.bat.spot_speed(Bat.SWEET).length(), one.bat.spot(Bat.SWEET), one.man._yaw, atan2(one.man.facing.z.x, one.man.facing.z.z), rad_to_deg(one.man.tilt), one.bat.pull, one.man.chest(), "DOWN" if one.man.limp else ""])
	quit()
