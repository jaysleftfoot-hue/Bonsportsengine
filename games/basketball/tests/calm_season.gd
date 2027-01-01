extends SceneTree
## What Discipline does: a season, by thirds of the players. With "plain" everybody has the same, to compare the averages.
## Start: --script res://tests/calm_season.gd -- [seed] [plain]
func _init() -> void:
	var words := OS.get_cmdline_user_args()
	var league := LeagueLoader.new().load_league(LeagueLoader.DEFAULT_PACK, int(words[0]) if words.size() > 0 else 1)
	if "plain" in words:
		for team in league.teams:
			for player in team.roster:
				player.ratings[Player.DISCIPLINE] = 71
	while league.phase in [League.PRESEASON, League.SEASON]:
		league.advance()
	var sums := {}
	var men: Array[Player] = []
	for team in league.teams:
		sums["games"] = sums.get("games", 0) + team.games()
		for key: String in ["pts", "pf", "tov", "fta"]:
			sums[key] = sums.get(key, 0.0) + team.stats[key]
		men.append_array(team.roster.filter(func(player: Player) -> bool: return player.stats.get("sec", 0) > 60 * 400))
	men.sort_custom(func(a: Player, b: Player) -> bool: return a.rating(Player.DISCIPLINE) < b.rating(Player.DISCIPLINE))
	var games: float = sums["games"]
	print("COLLEGE HOOPS a team and game: %.1f points, %.1f fouls, %.1f lost balls, %.1f free throws" % [sums["pts"] / games, sums["pf"] / games, sums["tov"] / games, sums["fta"] / games])
	for i in 3:
		var some := men.slice(men.size() * i / 3, men.size() * (i + 1) / 3)
		var sum := {"pf": 0.0, "tov": 0.0, "sec": 0.0}
		var calm := 0.0
		var level := 0.0
		for player in some:
			for key: String in sum:
				sum[key] += player.stats.get(key, 0)
			calm += player.rating(Player.DISCIPLINE)
			level += player.overall()
		print("  discipline %.0f overall %.0f: %.2f fouls, %.2f lost balls in 30 minutes" % [calm / some.size(), level / some.size(), sum["pf"] / sum["sec"] * 1800, sum["tov"] / sum["sec"] * 1800])
	quit()
