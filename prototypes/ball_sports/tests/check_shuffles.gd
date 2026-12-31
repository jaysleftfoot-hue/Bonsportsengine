extends SceneTree
## Defenders who move sideways or backwards and then go after somebody: nobody may fall untouched.

func _init() -> void:
	var fell := 0
	# Backwards or sideways with his eyes on somebody, like a defender, and then after him.
	var others := 0
	for row: Array in [["CB", 71, 194], ["FS", 72, 205], ["LOLB", 75, 246]]:
		var line := "%s shuffles, then goes:" % row[0]
		for looks: float in [90.0, 135.0, 180.0]:
			var downs := 0
			for degrees: float in [-60.0, -30.0, 0.0, 30.0, 60.0]:
				for start in 4:
					var crowd := Crowd.new()
					var man := crowd.add(Man.new(row[0], row[1], row[2], {}))
					man.lean = 0.30
					man.low = 0.90
					man.stand_at(Vector3.ZERO, 0.0)
					man.face = 0.0
					man.want = Vector3(0, 0, 5.0).rotated(Vector3.UP, deg_to_rad(looks))
					for t in 90 + start * 5:
						crowd.tick(1.0 / 60.0, func(_h: float) -> void: pass)
					man.want = Vector3(0, 0, 9.0).rotated(Vector3.UP, deg_to_rad(degrees))
					man.face = deg_to_rad(degrees)
					for t in 120:
						crowd.tick(1.0 / 60.0, func(_h: float) -> void: pass)
						if man.limp: break
					others += 1
					downs += int(man.limp)
			fell += downs
			line += "  %.0f: fell %d" % [looks, downs]
		print(line)
	print("SHUFFLES fell %d of %d" % [fell, others])
	quit()
