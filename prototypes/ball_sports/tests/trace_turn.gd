extends SceneTree
## Turns the trunk as for a swing without a bat: hands free, hands ahead, then with the bat held loosely.
func _init() -> void:
	for how in 4:
		var crowd := Crowd.new()
		var one := Batter.new(crowd.add(Man.new("RF", 74, 212, {"Power": 75})))
		one.ready_up()
		if how == 3: crowd.things.append(one.bat)
		var words := ""
		for i in 62:
			if i == 40: one.swing()
			one.think()
			if how == 0: one.man.hand_to = [Vector3.INF, Vector3.INF]
			if how == 1: one.man.hand_to = [Vector3.INF, one.man.hand_to[1]]
			if how == 3: one.bat.wrists = 1.0
			crowd.tick(1.0 / 60)
			if i >= 40 and i % 2 == 0:
				words += "%.2f/%.1f " % [atan2(one.man.facing.z.x, one.man.facing.z.z), one.man.trunk_spin.y]
		print(how, " ", words)
	quit()
