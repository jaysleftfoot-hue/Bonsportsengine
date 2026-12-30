extends SceneTree
## Prints the averages of simmed seasons beside the real ones, for tuning. It isn't a test.
## godot --headless --path . --script res://tests/measure.gd -- [seasons] [seed]

const REAL := {"pts": 72.6, "fgm": 25.75, "fga": 58.1, "tpm": 7.47, "tpa": 21.8, "ftm": 13.6, "fta": 19.2, "orb": 10.2, "reb": 35.4, "ast": 13.4, "stl": 6.4, "blk": 3.3, "tov": 12.6, "pf": 17.6, "poss": 69.1}


## Heights, weights and freaks, and how much everybody grew since the last look.
var _was := {}


func _bodies(league: League) -> void:
	var low := 200
	var high := 0
	var heaviest := 0
	var lightest := 999
	var freaks := 0
	var fresh_freaks := 0
	var grown := [0, 0, 0, 0, 0, 0]
	var by_position := {}
	var now := {}
	for team in league.teams:
		for player in team.roster:
			low = mini(low, player.height)
			high = maxi(high, player.height)
			heaviest = maxi(heaviest, player.weight)
			lightest = mini(lightest, player.weight)
			freaks += int(player.freak != "")
			fresh_freaks += int(player.freak != "" and player.year == 1 and not player.redshirted)
			if not by_position.has(player.position):
				by_position[player.position] = []
			by_position[player.position].append(player.height)
			now[player.id] = player.height
			if _was.has(player.id):
				grown[mini(player.height - _was[player.id], 5)] += 1
	_was = now
	var text := ""
	for position: String in Team.SPOTS:
		var heights: Array = by_position[position]
		text += " %s %.1f" % [position, heights.reduce(func(sum: float, height: int) -> float: return sum + height, 0.0) / heights.size()]
	print("  bodies: %d to %d in, %d to %d lb, average%s, freaks %d (%d new), grew 0-5+ in: %s" % [low, high, lightest, heaviest, text, freaks, fresh_freaks, grown])


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var seasons := int(args[0]) if args.size() > 0 else 1
	var league := LeagueLoader.new().load_league(LeagueLoader.DEFAULT_PACK, int(args[1]) if args.size() > 1 else 1)
	league.staff_recruits = true
	for season in seasons:
		var clock := Time.get_ticks_msec()
		_levels(league)
		_bodies(league)
		while league.phase in [League.PRESEASON, League.SEASON]:
			league.advance()
		_season(league)
		while league.phase in [League.CONFERENCE_WEEK, League.PLAYOFFS]:
			league.advance()
		_playoffs(league)
		_leaders(league)
		var leaving := league.leaving.size()
		while league.phase != League.PRESEASON:
			league.advance()
		var sizes := {}
		var transfers := 0
		var fresh := 0
		for team in league.teams:
			sizes[team.roster.size()] = int(sizes.get(team.roster.size(), 0)) + 1
			for player in team.roster:
				transfers += int(player.career.size() > 0 and str(player.career[-1]["team_id"]) != team.id)
				fresh += int(player.career.is_empty())
		print("  portal %d, signed %d, new %d, roster sizes %s, %.1f s" % [leaving, transfers, fresh, sizes, (Time.get_ticks_msec() - clock) / 1000.0])
	quit()



## The best averages, beside about what leads the real country in most years.
func _leaders(league: League) -> void:
	var text := ""
	for part: Array in [["pts", "25"], ["reb", "12.5"], ["ast", "8"], ["stl", "3"], ["blk", "3.5"], ["tpm", "4.2"]]:
		var values: Array[float] = []
		for team in league.teams:
			for player in team.roster:
				if player.stats.get("gp", 0) >= 20:
					values.append(player.per_game(part[0]))
		values.sort()
		values.reverse()
		text += "  %s %.1f, 10th %.1f (real first %s)" % [part[0], values[0], values[9], part[1]]
		if part[0] == "pts":
			text += " over 20: %d (real 25)" % values.filter(func(value: float) -> bool: return value >= 20.0).size()
	print("  leaders:", text)


func _levels(league: League) -> void:
	var total := 0.0
	var count := 0
	var years := [0.0, 0.0, 0.0, 0.0, 0.0]
	var many := [0, 0, 0, 0, 0]
	var best := 0
	var keys := {}
	for team in league.teams:
		for player in team.rotation().slice(0, 8):
			total += player.exact_overall()
			count += 1
			years[player.year] += player.exact_overall()
			many[player.year] += 1
			best = maxi(best, player.overall())
			for key in Player.RATINGS:
				keys[key] = float(keys.get(key, 0.0)) + player.rating(key)
	var text := ""
	for i in range(1, 5):
		text += " %s %.1f (%d)" % [Player.YEARS[i], years[i] / maxf(many[i], 1), many[i]]
	var strengths := league.teams.map(func(team: Team) -> float: return team.strength())
	strengths.sort()
	print("%d: regulars %.1f, best %d,%s, teams %.1f / %.1f / %.1f" % [league.year, total / count, best, text, strengths[0], strengths[strengths.size() / 2], strengths[-1]])
	var means := ""
	for key: String in keys:
		means += "%s %.0f, " % [key, keys[key] / count]
	print("  ", means)


func _season(league: League) -> void:
	var sums := {}
	var games := 0
	var home := 0
	var overtime := 0
	var gap := 0.0
	var equal := [0, 0]
	var close := 0
	for fixture in league.fixtures:
		if not fixture.result:
			continue
		games += 1
		home += int(fixture.result.winner() == 0)
		overtime += int(fixture.result.overtimes() > 0)
		gap += absi(fixture.result.score[0] - fixture.result.score[1])
		close += int(absi(fixture.result.score[0] - fixture.result.score[1]) <= 5)
		if fixture.kind == Fixture.Kind.CONFERENCE:
			equal[0] += int(fixture.result.winner() == 0)
			equal[1] += 1
	for team in league.teams:
		for key: String in team.stats:
			sums[key] = float(sums.get(key, 0.0)) + team.stats[key]
	sums["reb"] = sums["orb"] + sums["drb"]
	var line := "  "
	for key: String in REAL:
		line += "%s %.1f (%.1f)  " % [key, sums[key] / (games * 2.0), REAL[key]]
	print(line)
	print("  FG %.3f (.443)  3P %.3f (.343)  FT %.3f (.711)  home wins %.3f, in conference %.3f, overtime %.3f, usual margin %.1f, within five %.2f" % [sums["fgm"] / sums["fga"], sums["tpm"] / sums["tpa"], sums["ftm"] / sums["fta"], float(home) / games, float(equal[0]) / equal[1], float(overtime) / games, gap / games, float(close) / games])
	var order := Rankings.by_power(league)
	print("  best %s, worst %s" % [", ".join(order.slice(0, 4).map(func(team: Team) -> String: return "%s %s %.1f" % [team.school, team.record_text(), team.power])), order[-1].school + " %s %.1f" % [order[-1].record_text(), order[-1].power]])
	for key: String in ["pts", "reb", "ast", "blk", "stl", "min"]:
		var top: Array = []
		for team in league.teams:
			for player in team.roster:
				if int(player.stats.get("gp", 0)) > 15:
					top.append([player.per_game(key), player])
		top.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		print("  %s: %s" % [key, ", ".join(top.slice(0, 4).map(func(entry: Array) -> String: return "%s %s %d %.1f" % [entry[1].short_name(), entry[1].position, entry[1].overall(), entry[0]]))])
	var minutes := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	for team in league.teams:
		var values := team.roster.map(func(player: Player) -> float: return float(player.stats.get("sec", 0)) / 60.0 / maxf(team.games(), 1))
		values.sort()
		values.reverse()
		for i in 10:
			minutes[i] += values[i] / league.teams.size()
	print("  minutes by place: ", minutes.map(func(value: float) -> String: return "%.0f" % value))


func _playoffs(league: League) -> void:
	var upsets := {}
	for entry: Dictionary in league.national.rounds[0]:
		var low := mini(entry["seed_a"], entry["seed_b"])
		if upsets.get(low) == null:
			upsets[low] = 0
		upsets[low] += int((entry["winner"] == entry["a"]) != (entry["seed_a"] == low))
	var line := "  upsets of four:"
	for low in range(1, 9):
		line += " %d-%d: %d" % [17 - low, low, upsets[low]]
	print(line, ". Champion %s, seed %d" % [league.team_by_id(league.national.champion).school, league.team_by_id(league.national.champion).seed_number])
