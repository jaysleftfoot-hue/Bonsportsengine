extends SceneTree
## Follows the champion of every game through the playoffs: until he has the cup he must never count as out.

func _initialize() -> void:
	var wrong := 0
	for one: Array in [["baseball", false], ["baseball", true], ["football", false], ["football", true], ["basketball", false]]:
		# The same league twice: once to see who wins, once to follow him.
		var out := {}
		var days := 0
		var w := World.make(one[0], one[1], "", 11)
		w.rng.seed = 5
		while w.phase == "season":
			Season.step(w)
		while w.phase == "playoffs":
			var last: Array = w.bracket[-1]
			for tie: Dictionary in last:
				for club: Club in [tie["a"], tie["b"]]:
					if not w.alive(club) and tie["winner"] != null and tie["winner"] == club:
						out[club] = true
					if w.alive(club) and tie["winner"] != null and tie["winner"] != club:
						out[club] = true
			days += 1
			Season.step(w)
		wrong += int(not out.is_empty())
		print("%s: %d steps, %s" % [w.edition(), days, "good" if out.is_empty() else "BAD %d clubs" % out.size()])
	print("ALIVE TESTS %s" % ("ALL GOOD" if wrong == 0 else "BAD"))
	quit()
