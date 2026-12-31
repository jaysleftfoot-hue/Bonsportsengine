extends SceneTree
## Plays the same games with the old all-at-once sim and the stepped one. Both must end exactly alike, watched or not.

const OLD: Array[String] = ["g", "gs", "pa", "ab", "h", "d", "t", "hr", "bb", "so", "r", "rbi", "sb", "outs", "k", "er", "w", "l", "sv"]


func _initialize() -> void:
	var wrong := 0
	var kinds := {}
	for college: bool in [false, true]:
		var worlds: Array = []
		for way in 3:
			worlds.append(World.make("baseball", college, "", 100))
		for n in 400:
			var ends: Array = []
			for way in 3:
				var w: World = worlds[way]
				w.rng.seed = n * 7 + 1
				var game: Dictionary = w.games[n]
				if way == 0:
					load("res://tests/old_ball.gd").play(w, game, true)
				elif way == 1:
					BallSim.play(w, game, true)
				else:
					var sim := BallSim.new(w, game, true)
					sim.told = true
					var runs := [0, 0]
					while not sim.over:
						var was := sim.side
						var play := sim.step()
						kinds[play["kind"]] = int(kinds.get(play["kind"], 0)) + 1
						runs[was] += (play["scored"] as Array).size() + (play.get("wild_scored", []) as Array).size()
						if play["kind"] == "" and not play["wild"]:
							print("a play without a name")
							wrong += 1
					if runs != [game["away_score"], game["home_score"]]:
						print("runs told ", runs, " final ", game["away_score"], "-", game["home_score"])
						wrong += 1
				var sums := [game["away_score"], game["home_score"], str(game["box"]["line"]), str(game["box"]["hits"]), w.rng.state]
				for man: Man in (game["home"] as Club).men + (game["away"] as Club).men:
					sums.append(OLD.map(func(key: String) -> int: return int(man.raw.get(key, 0))))
				ends.append(sums)
			if ends[0] != ends[1] or ends[0] != ends[2]:
				wrong += 1
	print("STEP TESTS %s, %d wrong " % ["passed" if wrong == 0 else "FAILED", wrong], kinds)
	quit()
