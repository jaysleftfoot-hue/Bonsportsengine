extends SceneTree
## Pitches from several seeds without a window: what happened, what broke a rule, what it cost. from=1 to=6 [quick] [each]

func _init() -> void:
	var from := 1
	var to := 6
	var words := OS.get_cmdline_user_args()
	for text in words:
		if text.begins_with("from="): from = int(text.trim_prefix("from="))
		elif text.begins_with("to="): to = int(text.trim_prefix("to="))
	for number in range(from, to + 1):
		var game := AtBat.new(number)
		game.checks = not words.has("quick")
		var spent := 0
		var most := 0
		while game.time < 16.0 and (game.over < 0.0 or game.time < game.over + 0.5):
			var t := Time.get_ticks_usec()
			game.step()
			t = Time.get_ticks_usec() - t
			spent += t
			most = maxi(most, t)
		print("%d: %s | %s" % [number, game.result, ", ".join(game.log.map(func(e: Dictionary) -> String: return "%.2f %s" % [e["time"], e["what"]]))])
		print("   ", game.hit)
		print("   ", game.facts, " takes %.3f meets %.2v fast %.1f" % [game.batter.takes, game.batter.meets, game.batter.fast])
		var fell := game.crowd.men.filter(func(m: Man) -> bool: return m.limp).map(func(m: Man) -> String: return m.place)
		print("   %d ticks %.1f ms each, worst %.1f | overlap %.0f mm (%s), ball %.0f, bat %.0f mm %s, bones %.0f%%, knee %.0f, neck %.0f | down %s" % [game.tick, spent / 1000.0 / game.tick, most / 1000.0, game.worst["overlap"] * 1000, game.worst["what"], game.worst["ball"] * 1000, game.worst["bat"] * 1000, game.worst.get("bat what", ""), game.worst["bone"] * 100, game.worst["knee"], game.worst["neck"], fell])
	quit()
