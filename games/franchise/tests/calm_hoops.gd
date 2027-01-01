extends SceneTree
## What Discipline does in pro basketball: a league season, by thirds of the players. Start: --script res://tests/calm_hoops.gd -- [seed] [plain]
## With "plain" everybody has the same discipline, to compare the averages.
func _initialize() -> void:
	var words := OS.get_cmdline_user_args()
	var w := World.make("basketball", false, "", int(words[0]) if words.size() > 0 else 4)
	if "plain" in words:
		for man: Man in w.everybody():
			man.ratings["Discipline"] = 72
	var points := 0.0
	var games := 0
	for game: Dictionary in w.games:
		w.play(game)
		games += 1
		points += game["away_score"] + game["home_score"]
	var men: Array = w.everybody().filter(func(man: Man) -> bool: return man.raw.get("sec", 0) > 60 * 800)
	men.sort_custom(func(a: Man, b: Man) -> bool: return a.ratings.get("Discipline", 0) < b.ratings.get("Discipline", 0))
	var all := {"pf": 0.0, "tov": 0.0}
	for man: Man in w.everybody():
		for key: String in all:
			all[key] += man.raw.get(key, 0)
	print("PRO HOOPS %d games, %.1f points, %.1f fouls and %.1f lost balls a game" % [games, points / games, all["pf"] / games, all["tov"] / games])
	for i in 3:
		var some := men.slice(men.size() * i / 3, men.size() * (i + 1) / 3)
		var sum := {"pf": 0.0, "tov": 0.0, "sec": 0.0, "d": 0.0, "o": 0.0}
		for man: Man in some:
			for key: String in ["pf", "tov", "sec"]:
				sum[key] += man.raw.get(key, 0)
			sum["d"] += man.ratings["Discipline"]
			sum["o"] += man.overall
		print("  discipline %.0f overall %.0f: %.2f fouls, %.2f lost balls in 36 minutes" % [sum["d"] / some.size(), sum["o"] / some.size(), sum["pf"] / sum["sec"] * 2160, sum["tov"] / sum["sec"] * 2160])
	quit()
