extends SceneTree
## The baseball alone against measured facts: carry, break, tunnelling, bounces, momentum.

func _init() -> void:
	for mph: float in [80.0, 90.0, 100.0, 103.0, 110.0]:
		var words := ""
		for up: float in [10.0, 20.0, 27.5, 35.0]:
			var ball := Baseball.new()
			var a := deg_to_rad(up)
			var with := Vector3(cos(a), sin(a), 0) * mph * 0.44704
			ball.throw_it(Vector3(0, 0.9, 0), with, Baseball.whirl(with, 1000.0 + up * 60.0))
			while ball.at.y > 0.0:
				ball.fly(1.0 / 240)
			words += "  %.1f deg %.0f ft" % [up, ball.at.x / 0.3048]
		print("carry at %.0f mph:%s" % [mph, words])
	var from := Vector3(16.6, 1.85, -0.5)
	for one: Array in [["four-seam 94 mph 2260 rpm", 94.0, 2260.0, 0.0], ["curve 78 mph 2500 rpm topspin", 78.0, -2500.0, 0.0]]:
		var how := Baseball.aim(from, Vector3(0.2, 0.8, 0), one[1] * 0.44704, one[2], one[3])
		var ends: Array[Vector3] = []
		for spins in [true, false]:
			var ball := Baseball.new()
			ball.throw_it(from, how["with"], Baseball.whirl(how["with"], one[2], one[3]) if spins else Vector3.ZERO)
			while ball.at.x > 0.43:
				ball.fly(1.0 / 960)
			ends.append(ball.at)
			if spins: print(one[0], ": reaches the plate at %.1f mph after %.3f s" % [ball.speed.length() / 0.44704, how["time"]])
		print("   spin moves it %.1f inches up" % ((ends[0].y - ends[1].y) / 0.0254))
	# The same flight in steps of the engine and in very fine ones.
	for h: float in [1.0 / 60, 1.0 / 120, 1.0 / 240, 1.0 / 1920]:
		var ball := Baseball.new()
		var with := Vector3(cos(0.48), sin(0.48), 0) * 46.0
		ball.throw_it(Vector3(0, 0.9, 0), with, Baseball.whirl(with, 2500))
		var t := 0.0
		while t < 4.0 - h * 0.5:
			ball.fly(h)
			t += h
		print("steps of 1/%d s: after 4 s at %.3v" % [roundi(1.0 / h), ball.at])
	# Tunnelling: straight at the middle of a bat, a forearm and a chest, from 200 slightly different places.
	for fast: float in [60.0, 95.0, 115.0]:
		for thing: Array in [["bat barrel", 0.033], ["forearm", 0.042], ["trunk", 0.125]]:
			var words := ""
			for h: float in [1.0 / 60, 1.0 / 240]:
				for swept in [false, true]:
					var missed := 0
					for i in 200:
						var ball := Baseball.new()
						ball.swept = swept
						ball.throw_it(Vector3(3.0 + i * 0.0037, 0, 0), Vector3(-fast * 0.44704, 0, 0), Vector3.ZERO)
						var met := false
						for k in 60:
							ball.fly(h)
							ball.at.y = 0.0
							ball.was.y = 0.0
							if ball.reaches(Vector3(0, -1, 0), Vector3(0, 1, 0), Vector3(0, -1, 0), Vector3(0, 1, 0), thing[1]) >= 0.0:
								met = true
								break
						missed += int(not met)
					words += "  %s at 1/%d s: %d of 200 go through" % ["swept" if swept else "not swept", roundi(1.0 / h), missed]
			print("%.0f mph at a %s:%s" % [fast, thing[0], words])
	# A meeting with a free body keeps momentum.
	var ball := Baseball.new()
	ball.throw_it(Vector3.ZERO, Vector3(-40, 3, 2), Vector3(0, 100, 50))
	var before := ball.speed * Baseball.WEIGHT
	var gave := ball._meet(Vector3(0.9, 0.3, 0.1).normalized(), Vector3(5, 0, 0), 1.0 / 0.9, 0.5, 0.55)
	print("momentum lost in a meeting: ", (ball.speed * Baseball.WEIGHT - before - gave).length())
	for dirt in [false, true]:
		var roller := Baseball.new()
		roller.throw_it(Vector3(0, 0.8, 0), Vector3(36, -3, 0), Vector3(0, 0, -100))
		var said := ""
		var t := 0.0
		while roller.speed.length() > 0.2 and t < 20.0:
			roller.fly(1.0 / 240)
			roller.ground(1.0 / 240, func(_at: Vector3) -> bool: return dirt)
			t += 1.0 / 240
			if roller.at.x > 38.0 and said == "":
				said = "passes 38 m after %.2f s at %.1f m/s with %d bounces" % [t, roller.speed.length(), roller.bounces]
		print("grounder at 81 mph on %s: %s, stops at %.0f m after %.1f s" % ["dirt" if dirt else "grass", said, roller.at.x, t])
	quit()
