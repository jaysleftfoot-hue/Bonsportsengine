extends SceneTree
## Where punts from around midfield end up, by how good the punter is. Start: --script res://tests/punt_average.gd

func _initialize() -> void:
	World.names()
	var w := World.make(Sport.FOOTBALL, false, "", 5)
	var foot: Man = w.clubs[1].men.filter(func(m: Man) -> bool: return m.place == "P")[0]
	var game := GridGame.new(w, {"home": w.clubs[1], "away": w.clubs[2], "day": 0})
	print("IQ acc | from own 30, 50, their 40: starts at yard line (inside the 10 %, touchback %, tries the corner %)")
	for man: Array in [[62, 62], [70, 80], [77, 77], [86, 70], [88, 90], [96, 96]]:
		foot.ratings["Awareness"] = man[0]
		foot.ratings["Kick accuracy"] = man[1]
		foot.ratings["Kick power"] = 77
		var line := "%d %d" % man
		for spot: int in [30, 50, 60]:
			game.spot = spot
			var sum := 0.0
			var close := 0.0
			var back := 0.0
			var corner := 0.0
			for k in 20000:
				var to: int = game.roll({"what": "punt", "foot": foot})["to"]
				sum += to
				close += float(to <= 10)
				back += float(to == 20)
				corner += float(GridGame.goes_for_corner(foot, 100 - spot, (k + 0.5) / 20000.0))
			line += " | %.1f (%.0f, %.0f, %.0f)" % [sum / 20000, close / 200, back / 200, corner / 200]
		print(line)
	quit()
