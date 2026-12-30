extends "res://tests/test_base.gd"
## Checks that a player's style and the systems his team plays belong together (SystemFit): that the table makes sense,
## that the wrong system sinks a good team while the right one only helps a little, that coaches see it, that a league
## can turn it off, and that watching or saving a game changes nothing. Run from the project folder with:
##   godot --headless --path . --script res://tests/fit_tests.gd
## Add -- table, sizes, styles, coaches, off or same to run only that part.

const GAMES := 1500


func _initialize() -> void:
	var parts := {"table": _test_table, "sizes": _test_sizes, "styles": _test_styles, "coaches": _test_coaches, "off": _test_off, "same": _test_same}
	var wanted := OS.get_cmdline_user_args()
	for part: String in parts:
		if wanted.is_empty() or part in wanted:
			(parts[part] as Callable).call()
	_finish()


func _skater_styles() -> Array:
	return Tendencies.STYLES.keys().filter(func(style: String) -> bool: return not style.ends_with("goalie"))


func _test_table() -> void:
	var known := SystemFit.read(LeagueLoader.DEFAULT_PACK)
	_check((known["problems"] as Array).is_empty(), "systems.json has nothing wrong with it %s" % [known["problems"]])
	var missing: Array[String] = []
	var loose: Array[String] = []
	for topic in SystemFit.TOPICS:
		for choice: String in Tactics.OPTIONS[topic]:
			var system: Dictionary = known["systems"].get("%s/%s" % [topic, choice], {})
			if system.is_empty() or system["why"] == "" or (system["fits"] as Dictionary).is_empty():
				missing.append("%s/%s" % [topic, choice])
				continue
			var asks: Vector4 = system["asks"]
			if absf(asks.x + asks.y + asks.z + asks.w - 1.0) > 0.01:
				loose.append("%s/%s" % [topic, choice])
	_check(missing.is_empty(), "every system says whom it suits and why %s" % [missing])
	_check(loose.is_empty(), "what a system asks for adds up to one %s" % [loose])
	# Nobody is left without a place: every style has a system it can play in every part of the plan, and one it is good at.
	var stuck: Array[String] = []
	var plain: Array[String] = []
	var same := 0
	var styles := _skater_styles()
	for style: String in styles:
		var best := -1.0
		var worst := 1.0
		for topic in SystemFit.TOPICS:
			var most := -1.0
			for choice: String in Tactics.OPTIONS[topic]:
				var value := SystemFit.of_style(style, topic, choice)
				most = maxf(most, value)
				best = maxf(best, value)
				worst = minf(worst, value)
			# Not everyone belongs on the special teams.
			if most < 0.0 and topic in SystemFit.EVEN:
				stuck.append("%s in %s" % [style, topic])
		if best <= 0.0 or (worst >= 0.0 and not style in ["All-round forward", "Two-way defenseman"]):
			plain.append(style)
	for i in styles.size():
		for j in range(i + 1, styles.size()):
			var equal := true
			for key: String in known["systems"]:
				equal = equal and known["systems"][key]["fits"].get(styles[i], 0.0) == known["systems"][key]["fits"].get(styles[j], 0.0)
			same += 1 if equal else 0
	_check(stuck.is_empty(), "every style can play something in every part of the plan at even strength %s" % [stuck])
	_check(plain.is_empty() and same == 0, "every style has systems it is good in, specialists have some they aren't, and no two are alike %s" % [plain])

	# The style is the one the game already works out, and it decides the fit.
	var league := _new_league(4)
	var by_style := {}
	for team in league.teams:
		for player in team.roster:
			if not player.is_goalie():
				by_style[player.style()] = player
	var grinder: Player = by_style.get("Grinder")
	var playmaker: Player = by_style.get("Playmaker")
	var stay: Player = by_style.get("Stay-at-home defenseman")
	var goalie: Player = league.teams[0].depth("G")[0]
	_check(by_style.size() == styles.size(), "a league has players of every style (%d of %d)" % [by_style.size(), styles.size()])
	_check(grinder and SystemFit.level(grinder, "forecheck", "aggressive") == 2 and SystemFit.level(grinder, "offense", "patient") == -2
		and playmaker and SystemFit.level(playmaker, "offense", "patient") == 2 and SystemFit.level(playmaker, "breakout", "safe") == -2
		and stay and SystemFit.level(stay, "defense", "collapse") == 2 and SystemFit.level(stay, "power_play", "umbrella") == -2,
		"a grinder is made for a hard forecheck, a playmaker for a patient attack and a stay-at-home defenseman for a collapse")
	_check(SystemFit.level(goalie, "forecheck", "aggressive") == 0 and SystemFit.extremes(goalie)["best"].is_empty(), "goalies fit everything")
	var found := SystemFit.extremes(grinder)
	_check("forecheck/aggressive" in found["best"] and "offense/patient" in found["worst"] and SystemFit.list(grinder, Tactics.complete({})).size() == SystemFit.TOPICS.size(),
		"a player's page can say where he is best and worst")

	# What is usual in systems.json is what rosters really come to, so that a usual roster gains and loses nothing.
	var totals := {}
	for team in league.teams:
		var raw := SystemFit.roster_fit(team, team.lineup(), true, true)
		for key: String in raw:
			totals[key] = float(totals.get(key, 0.0)) + float(raw[key]) / league.teams.size()
	var off: Array[String] = []
	for key: String in totals:
		if absf(float(totals[key]) - float(known["systems"][key]["usual"])) > 0.045:
			off.append("%s %.3f, not %.3f" % [key, totals[key], known["systems"][key]["usual"]])
	_check(off.is_empty(), "\"usual\" in systems.json is what rosters come to %s" % [off])
	_check(SystemFit.effect(0.1) > 0.0 and SystemFit.effect(-0.03) == 0.0 and SystemFit.effect(-0.1) < -3.0 * SystemFit.effect(0.1), "fitting gains a little, a fair fit costs nothing and a poor one costs a lot")

	# Whatever suits a roster worst is always clearly worse than what suits it best, and there is always something that works.
	var lowest_best := INF
	var least_apart := INF
	for team in league.teams:
		lowest_best = minf(lowest_best, SystemFit.plan_fit(team, SystemFit.extreme_plan(team, true)))
		least_apart = minf(least_apart, SystemFit.plan_fit(team, SystemFit.extreme_plan(team, true)) - SystemFit.plan_fit(team, SystemFit.extreme_plan(team, false)))
	_check(lowest_best > 0.0, "every roster has a plan that suits it (the least suited by %.3f)" % lowest_best)
	_check(least_apart > 0.04, "and one that suits it clearly less (by %.3f at least)" % least_apart)


func _twin(team: Team, id: String, tactics: Dictionary, boost := 0) -> Team:
	var twin := Team.from_dict(team.to_dict())
	twin.id = id
	twin.backup_chance = 0.0
	twin.together = {}
	twin.lines = {}
	twin.tactics = Tactics.complete(tactics)
	for player in team.roster:
		var copy := Player.from_dict(player.to_dict())
		if not copy.is_goalie():
			for key: String in Player.SKATER_RATINGS:
				copy.set_rating(key, clampi(roundi(copy.rating(key)) + boost, 20, 99))
		twin.roster.append(copy)
	return twin


## Averages per game for the first team, taking turns at home.
func _series(first: Team, second: Team, rules: Dictionary, games := GAMES) -> Dictionary:
	var results: Array = []
	results.resize(games)
	var work := WorkerThreadPool.add_group_task(func(i: int) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = (i / 2) * 7919 + 11
		results[i] = GameSim.play(first if i % 2 == 0 else second, second if i % 2 == 0 else first, rules, rng), games, 6)
	WorkerThreadPool.wait_for_group_task_completion(work)
	var us := {"wins": 0.0, "goals": 0.0, "against": 0.0, "shots": 0.0, "shots_against": 0.0, "points": {}}
	for i in games:
		var result: GameResult = results[i]
		var side := i % 2
		us["wins"] += 1.0 / games if result.winner() == side else 0.0
		us["goals"] += float(result.goals[side]) / games
		us["against"] += float(result.goals[1 - side]) / games
		us["shots"] += float(result.shots[side]) / games
		us["shots_against"] += float(result.shots[1 - side]) / games
		for player in first.roster:
			var line: Dictionary = result.box.get(player.id, {})
			us["points"][player.id] = float(us["points"].get(player.id, 0.0)) + float(line.get("g", 0)) + float(line.get("a", 0))
	return us


## Over eight teams, because the wrong systems cost some rosters much more than others.
func _test_sizes() -> void:
	const TEAMS := 8
	var names: Array[String] = ["sunk", "plain", "right", "right_plain", "one", "none"]
	var sums := {}
	for number in TEAMS:
		var league := _new_league(number + 1)
		var rules := league.rules
		var off := rules.merged({"system_fit": false}, true)
		var team := league.teams[number * 3]
		var coach := Tactics.suggest(team)
		var best := SystemFit.extreme_plan(team, true)
		var worst := SystemFit.extreme_plan(team, false)
		var ordinary := _twin(team, "B", coach)
		# The one choice that suits the roster least.
		var fits := SystemFit.roster_fit(team, team.lineup())
		var topic := ""
		for other in SystemFit.EVEN:
			if topic == "" or float(fits["%s/%s" % [other, worst[other]]]) < float(fits["%s/%s" % [topic, worst[topic]]]):
				topic = other
		var one := coach.merged({topic: worst[topic]}, true)
		var cases: Array = [[worst, 4, rules], [worst, 4, off], [best, 0, rules], [best, 0, off], [one, 0, rules], [one, 0, off]]
		for i in cases.size():
			var got := _series(_twin(team, "A", cases[i][0], cases[i][1]), ordinary, cases[i][2], 400)
			var own: Dictionary = sums.get_or_add(names[i], {})
			for key: String in ["wins", "goals", "against", "shots", "shots_against"]:
				own[key] = float(own.get(key, 0.0)) + float(got[key]) / TEAMS
	var sunk: Dictionary = sums["sunk"]
	var plain: Dictionary = sums["plain"]
	_check(plain["wins"] > 0.62, "four points better wins most of its games when style doesn't matter (%.1f%%)" % (plain["wins"] * 100.0))
	_check(sunk["wins"] - 0.5 < (plain["wins"] - 0.5) * 0.4, "the wrong systems cost a team that is four points better most of its lead (%.1f%% wins)" % (sunk["wins"] * 100.0))
	_check(sunk["shots"] < plain["shots"] and sunk["shots_against"] > plain["shots_against"] and sunk["goals"] < plain["goals"] and sunk["against"] > plain["against"],
		"it shows at both ends: shots %.1f-%.1f instead of %.1f-%.1f, goals %.2f-%.2f instead of %.2f-%.2f" % [
			sunk["shots"], sunk["shots_against"], plain["shots"], plain["shots_against"], sunk["goals"], sunk["against"], plain["goals"], plain["against"]])
	var right: float = sums["right"]["wins"]
	var right_plain: float = sums["right_plain"]["wins"]
	_check(right - right_plain > -0.03 and right - right_plain < (plain["wins"] - sunk["wins"]) * 0.3,
		"the right systems gain little next to what the wrong ones cost (%.1f%% wins instead of %.1f%%)" % [right * 100.0, right_plain * 100.0])
	var one_wrong: float = sums["one"]["wins"]
	var none: float = sums["none"]["wins"]
	_check(one_wrong < none - 0.015 and one_wrong > none - 0.15,
		"one wrong choice hurts without sinking the team (%.1f%% wins instead of %.1f%%)" % [one_wrong * 100.0, none * 100.0])


## Players with the same ratings and different styles do differently in the same systems.
func _test_styles() -> void:
	var league := _new_league(6)
	var rules := league.rules
	var team := league.teams[2]
	var plan := {}
	var ordinary := _twin(team, "B", Tactics.suggest(team))
	var found := {}
	var styles := {}
	for style: String in ["Grinder", "Playmaker"]:
		var changed := _twin(team, "A", plan)
		var count := 0
		for player in changed.roster:
			if player.group() != "F":
				continue
			player.tendencies.merge({"shoot": 50, "net": 50, "physical": 50, "forecheck": 50, "risk": 50, "block": 50, "discipline": 50, "fight": 10}, true)
			for key: String in ["skating", "shooting", "passing", "puck_handling", "checking", "defense"]:
				player.set_rating(key, 76)
			player.tendencies.merge({"forecheck": 95, "physical": 85} if style == "Grinder" else {"shoot": 5}, true)
			count += 1 if player.style() == style else 0
		styles[style] = count
		# The plan is the one that suits the grinders best.
		if plan.is_empty():
			plan = SystemFit.extreme_plan(changed, true)
		changed.tactics = Tactics.complete(plan)
		found[style] = _series(changed, ordinary, rules)["wins"] - _series(changed, ordinary, rules.merged({"system_fit": false}, true))["wins"]
	_check(styles["Grinder"] >= 12 and styles["Playmaker"] >= 12, "forwards with the same ratings can be grinders or playmakers %s" % [styles])
	_check(plan["forecheck"] == "aggressive" and plan["breakout"] == "safe" and plan["attack"] == "cycle", "what suits a team of grinders best is to chase, to keep it simple and to cycle")
	_check(found["Grinder"] > -0.02 and found["Playmaker"] < -0.1,
		"a plan made for grinders costs a team of playmakers %.1f%% of its wins, and a team of grinders %.1f%%" % [-found["Playmaker"] * 100.0, -found["Grinder"] * 100.0])


func _test_coaches() -> void:
	var words := {}
	var gap_sharp := 0.0
	var gap_poor := 0.0
	var teams := 0
	var picks := {}
	for number in 2:
		var league := _new_league(number + 1)
		for i in league.teams.size():
			var team := league.teams[i]
			var best := SystemFit.plan_fit(team, SystemFit.extreme_plan(team, true))
			var word := SystemFit.group_word(SystemFit.plan_fit(team, Tactics.plan_for(team, league.teams[(i + 3) % league.teams.size()])))
			words[word] = int(words.get(word, 0)) + 1
			teams += 1
			for topic in SystemFit.TOPICS:
				var key := "%s/%s" % [topic, Tactics.plan_for(team)[topic]]
				picks[key] = int(picks.get(key, 0)) + 1
			var kept := team.coach.tactics
			team.coach.tactics = 95
			gap_sharp += best - SystemFit.plan_fit(team, Tactics.plan_for(team))
			team.coach.tactics = 55
			gap_poor += best - SystemFit.plan_fit(team, Tactics.plan_for(team))
			team.coach.tactics = kept
	var wrong := int(words.get("Bad", 0)) + int(words.get("Poor", 0))
	_check(int(words.get("Bad", 0)) == 0 and wrong <= teams / 16, "computer coaches stay away from plans their players can't play (%s of %d teams)" % [words, teams])
	_check(gap_sharp < gap_poor * 0.8, "a sharp coach gets closer to what suits his players than a poor one (%.3f and %.3f away)" % [gap_sharp / teams, gap_poor / teams])
	var rare: Array[String] = []
	for topic in SystemFit.TOPICS:
		for choice: String in Tactics.OPTIONS[topic]:
			var share := float(picks.get("%s/%s" % [topic, choice], 0)) / teams
			if share < 0.05 or share > 0.75:
				rare.append("%s/%s %.0f%%" % [topic, choice, share * 100.0])
	_check(rare.is_empty(), "and they still don't all play the same way %s" % ", ".join(rare))
	# A coach is talked out of what he likes when his players can't play it.
	var league := _new_league(3)
	var team := league.teams[5]
	var before := Tactics.plan_for(team)
	var topic := "forecheck"
	var style := "Playmaker" if before[topic] == "aggressive" else ("Grinder" if before[topic] == "trap" else "")
	if style == "":
		topic = "breakout"
		style = "Playmaker" if before[topic] == "safe" else ("Bruiser" if before[topic] == "stretch" else "Enforcer")
	# Everyone becomes a player the system doesn't suit.
	for player in team.roster:
		if not player.is_goalie():
			match style:
				"Playmaker": player.tendencies.merge({"shoot": 0, "net": 30, "physical": 20, "forecheck": 20, "fight": 5, "risk": 50, "join": 50, "block": 40}, true)
				"Grinder": player.tendencies.merge({"forecheck": 100, "physical": 90, "shoot": 50, "net": 50, "fight": 10, "risk": 40, "join": 20, "block": 50}, true)
				_: player.tendencies.merge({"physical": 100, "fight": 100, "forecheck": 60, "shoot": 50, "net": 50, "risk": 30, "join": 30, "block": 50}, true)
	var after := Tactics.plan_for(team)
	_check(after[topic] != before[topic], "a coach gives up a system when his players turn out wrong for it (%s: %s, then %s)" % [topic, before[topic], after[topic]])


func _play(home: Team, away: Team, rules: Dictionary, luck: int, record := false) -> GameResult:
	var rng := RandomNumberGenerator.new()
	rng.seed = luck
	return GameSim.play(home, away, rules, rng, record)


static func _same(one: GameResult, other: GameResult) -> bool:
	return one.goals == other.goals and one.shots == other.shots and one.box == other.box and one.together == other.together and one.team_stats == other.team_stats


func _test_off() -> void:
	var league := _league_of(8, 3, {"system_fit": false})
	var on := _league_of(8, 3)
	_check(league != null and not SystemFit.is_on(league.rules) and SystemFit.is_on(on.rules) and SystemFit.is_on({}), "a league can turn it off, and a league that says nothing has it on")
	# A league that has it off never looks at the table: nothing changes when the table does.
	var real := SystemFit.table()
	var wild: Dictionary = real.duplicate(true)
	wild["loss"] = 400.0
	wild["gain"] = 100.0
	wild["coach_avoids"] = 50.0
	var unchanged := true
	var changed := false
	var differs := false
	for i in 6:
		var games: Array = []
		for table: Dictionary in [real, wild]:
			SystemFit._table = table
			games.append(_play(league.teams[i], league.teams[7 - i], league.rules, i))
			games.append(_play(on.teams[i], on.teams[7 - i], on.rules, i))
		SystemFit._table = real
		unchanged = unchanged and _same(games[0], games[2])
		changed = changed or not _same(games[1], games[3])
		differs = differs or not _same(games[0], games[1])
	_check(unchanged, "with the rule off, games don't depend on the table")
	_check(changed and differs, "with the rule on, they do")
	SystemFit.use(league.rules, league.pack)
	var plan := Tactics.plan_for(league.teams[0])
	_check(Tactics.read_team(league.teams[0], league.teams[0].lineup()).fit.is_empty() and plan == Tactics.plan_for(league.teams[0]), "and coaches don't look at it either")
	SystemFit.use(on.rules, on.pack)
	_check(not Tactics.read_team(on.teams[0], on.teams[0].lineup()).fit.is_empty(), "screens follow the league they show")
	# A pack can bring its own table, on top of the usual one.
	var folder := "user://fit_test_pack_%d" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(folder)
	var file := FileAccess.open(folder.path_join(SystemFit.FILE), FileAccess.WRITE)
	file.store_string(JSON.stringify({"loss": 10, "systems": {"forecheck/trap": {"why": "Ours.", "asks": {"guard": 1}, "fits": {"Sniper": 2}}}}))
	file.close()
	var own := SystemFit.read(folder)
	DirAccess.remove_absolute(folder.path_join(SystemFit.FILE))
	DirAccess.remove_absolute(folder)
	_check(own["loss"] == 10.0 and own["gain"] == real["gain"] and own["systems"]["forecheck/trap"]["fits"] == {"Sniper": 1.0}
		and own["systems"]["forecheck/aggressive"]["fits"] == real["systems"]["forecheck/aggressive"]["fits"], "a pack can change part of the table")


func _test_same() -> void:
	var league := _league_of(8, 2)
	var same := true
	for i in 6:
		same = same and _same(_play(league.teams[i], league.teams[7 - i], league.rules, i, true), _play(league.teams[i], league.teams[7 - i], league.rules, i))
	_check(same, "recording a game for the 3D match changes nothing about it")
	_play_until(league, league.year, League.SEASON)
	league.sim_until(league.day + 4)
	var copy := _copy(league)
	var text := _state(league)
	_check(not text.contains("\"fit\"") and _state(copy) == text, "nothing about it is saved, and a saved league comes back the same")
	var fixture: Fixture = null
	for other in league.fixtures:
		if other.day == league.day and other.result == null:
			fixture = other
			break
	var twin: Fixture = copy.fixtures[league.fixtures.find(fixture)]
	var watched := _watch(league, fixture)
	copy.sim_until(copy.day + 1)
	_check(_same(watched, twin.result), "a watched game ends like the same game simulated in a saved copy")
	# A save from before this existed has no rule for it: it loads, plays, and has it on.
	var old: Dictionary = JSON.parse_string(JSON.stringify(league.to_dict()))
	(old["rules"] as Dictionary).erase("system_fit")
	var loaded := League.from_dict(old)
	loaded.luck.seed = 5
	loaded.sim_until(loaded.day + 6)
	_check(SystemFit.is_on(loaded.rules) and _broken_rules(loaded).is_empty(), "an older save loads and plays on, with styles and systems tied together")
