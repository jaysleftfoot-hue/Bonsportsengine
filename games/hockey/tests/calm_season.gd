extends "res://tests/test_base.gd"
## What Discipline does: a season, by thirds of the skaters. With "plain" everybody has the same, to compare the averages.
## Start: --script res://tests/calm_season.gd -- [seed] [plain]
func _initialize() -> void:
	var words := OS.get_cmdline_user_args()
	var league := _new_league(int(words[0]) if words.size() > 0 else 1)
	if "plain" in words:
		for team in league.teams:
			for player in team.roster:
				player.tendencies["discipline"] = 50
	var totals := {}
	var sums := {}
	while league.phase == League.PRESEASON or league.has_games_left() and league.phase != League.PLAYOFFS:
		_step(league)
	for team in league.teams:
		for player in team.roster:
			for key: String in ["g", "pim", "give", "toi"]:
				sums[key] = sums.get(key, 0.0) + player.stats.get(key, 0)
	var men: Array[Player] = []
	for team in league.teams:
		men.append_array(team.roster.filter(func(player: Player) -> bool: return not player.is_goalie() and player.stats.get("gp", 0) > 40))
	men.sort_custom(func(a: Player, b: Player) -> bool: return a.rating("discipline") < b.rating("discipline"))
	var games := league.teams.size() * 82.0
	print("HOCKEY a team and game: %.2f goals, %.2f penalty minutes, %.2f giveaways, %d players" % [sums["g"] / games, sums["pim"] / games, sums["give"] / games, men.size()])
	for i in 3:
		var some := men.slice(men.size() * i / 3, men.size() * (i + 1) / 3)
		var sum := {"pim": 0.0, "give": 0.0, "gp": 0.0}
		var calm := 0.0
		var level := 0.0
		for player in some:
			for key: String in sum:
				sum[key] += player.stats.get(key, 0)
			calm += player.rating("discipline")
			level += player.overall()
		print("  discipline %.0f overall %.0f: %.0f penalty minutes, %.0f giveaways in 82 games" % [calm / some.size(), level / some.size(), sum["pim"] / sum["gp"] * 82, sum["give"] / sum["gp"] * 82])
	quit()
