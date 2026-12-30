extends "res://tests/test_base.gd"
## Checks lines, special teams and tactics: that each does what its text says and has a price, that none is best for
## everyone, and that the 3D match shows them. Run from the project folder with:
##   godot --headless --path . --script res://tests/strategy_tests.gd
## Add -- lines, units, plans, tactics, matchups or formations to run only that part.

const GAMES := 1400


func _initialize() -> void:
	var parts := {"lines": _test_lines, "units": _test_units, "plans": _test_plans, "tactics": _test_tactics, "matchups": _test_matchups}
	var wanted := OS.get_cmdline_user_args()
	for part: String in parts:
		if wanted.is_empty() or part in wanted:
			(parts[part] as Callable).call()
	_finish()


func _twin(team: Team, id: String, tactics := {}, change := {}) -> Team:
	var twin := Team.from_dict(team.to_dict())
	twin.id = id
	twin.backup_chance = 0.0
	twin.together = {}
	twin.lines = {}
	twin.tactics = Tactics.complete(tactics)
	for player in team.roster:
		var copy := Player.from_dict(player.to_dict())
		if not copy.is_goalie():
			for key: String in change:
				copy.set_rating(key, clampi(roundi(copy.rating(key)) + int(change[key]), 20, 99))
				# Faster here means quicker too.
				if key == "skating":
					copy.set_rating("acceleration", clampi(roundi(copy.rating("acceleration")) + int(change[key]), 20, 99))
		twin.roster.append(copy)
	return twin


## Averages per game for the first team ("us") and the second ("them"), taking turns at home.
func _series(first: Team, second: Team, rules: Dictionary, games := GAMES) -> Dictionary:
	var results: Array = []
	results.resize(games)
	var work := WorkerThreadPool.add_group_task(func(i: int) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = (i / 2) * 7919 + 11
		results[i] = GameSim.play(first if i % 2 == 0 else second, second if i % 2 == 0 else first, rules, rng), games, 6)
	WorkerThreadPool.wait_for_group_task_completion(work)
	var us := {"wins": 0.0, "shots": 0.0}
	var them := {"wins": 0.0, "shots": 0.0}
	for i in games:
		var result: GameResult = results[i]
		for side in 2:
			var totals := us if side == i % 2 else them
			totals["wins"] += 1.0 if result.winner() == side else 0.0
			totals["shots"] += result.shots[side]
			for key: String in result.team_stats[side]:
				totals[key] = float(totals.get(key, 0.0)) + float(result.team_stats[side][key])
			for player: Player in (first if side == i % 2 else second).roster:
				for key: String in ["give", "take"]:
					totals[key] = float(totals.get(key, 0.0)) + float((result.box.get(player.id, {}) as Dictionary).get(key, 0.0))
	for totals: Dictionary in [us, them]:
		for key: String in totals:
			totals[key] /= games
	return {"us": us, "them": them, "edge": us["xg"] - them["xg"]}


func _forward(tendencies: Dictionary, ratings := {}, shoots := "L") -> Player:
	var player := Player.new()
	player.position = "C"
	player.shoots = shoots
	for key: String in ["skating", "shooting", "passing", "puck_handling", "checking", "defense"]:
		player.ratings[key] = 70
	player.ratings.merge(ratings, true)
	player.tendencies = tendencies
	return player


## Swaps players who are about as good until the lines fit as well or as badly as they can.
func _shuffled(team: Team, is_best: bool) -> void:
	var lineup := team.lineup()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for kind: String in ["forwards", "defense"]:
		var units: Array = lineup[kind]
		var best := _total_fit(units)
		for attempt in 500:
			var slot := rng.randi() % (units[0] as Array).size()
			var one := rng.randi() % units.size()
			var two := rng.randi() % units.size()
			var kept: Player = units[one][slot]
			if absi(kept.overall() - (units[two][slot] as Player).overall()) > 5:
				continue
			units[one][slot] = units[two][slot]
			units[two][slot] = kept
			var fit := _total_fit(units)
			if (fit > best) == is_best:
				best = fit
			else:
				units[two][slot] = units[one][slot]
				units[one][slot] = kept
		team.lines[kind] = LinesTab._ids(units)


func _total_fit(units: Array) -> float:
	return units.reduce(func(sum: float, unit: Array) -> float: return sum + float(Lines.chemistry(unit, {})["value"]), 0.0)


func _test_lines() -> void:
	var passer := _forward({"shoot": 15}, {"passing": 84, "shooting": 62})
	var shooter := _forward({"shoot": 90}, {"shooting": 84, "passing": 62}, "R")
	var screen := _forward({"net": 90, "physical": 80, "forecheck": 80}, {"checking": 80})
	var greedy := _forward({"shoot": 88, "risk": 85}, {"shooting": 83, "passing": 63}, "R")
	var good := Lines.chemistry([passer, shooter, screen], {})
	var bad := Lines.chemistry([greedy, shooter, _forward({"shoot": 85, "risk": 88}, {"shooting": 82}, "R")], {})
	_check(good["value"] > 0.7 and bad["value"] < 0.35 and (bad["reasons"] as Array).size() > 1, "a passer, a shooter and a man in front fit (%.2f), three shooters don't (%.2f)" % [good["value"], bad["value"]])
	var league := _new_league(3)
	var team := league.teams[1]

	SeasonCycle.advance(league)
	league.sim_until(25)
	var line: Array = team.lineup()["forwards"][0]
	var new := float(Lines.chemistry(line, {})["value"])
	var used := float(Lines.chemistry(line, team.together)["value"])
	_check(not team.together.is_empty() and used > new, "linemates get to know each other over a season (%.2f new, %.2f now)" % [new, used])
	var copy := _copy(league)
	_check(copy.teams[1].together == team.together and _state(copy) == _state(league), "and it is saved")
	var before: float = team.together.values().max()
	Lines.start_year(team)
	_check(is_equal_approx(team.together.values().max(), snappedf(before / 2.0, 1.0 / 16.0)), "half of it is left after a summer")
	var old := league.teams[2].to_dict()
	old.erase("together")
	old["tactics"] = {"forecheck": "trap", "offense": "shoot", "defense": "collapse", "ice_time": "roll", "match_lines": "yes", "pull_goalie": "early"}
	old["lines"] = {"goalie": 5}
	var loaded := Team.from_dict(old)
	loaded.roster = league.teams[2].roster
	var plan := Tactics.plan_for(loaded)
	_check(plan["forecheck"] == "trap" and plan["defense"] == "collapse" and plan["pull_goalie"] == "early" and plan.has("attack") and loaded.together.is_empty(), "teams from old saves keep their tactics, and the coach picks what is new")

	league = _new_league(3)
	# How much there is to gain depends on who is on the roster, so this is the average of four teams.
	var share := 0.0
	var talent := 0.0
	var close := 0.0
	for i: int in [2, 9, 17, 25]:
		var fits := _twin(league.teams[i], "FITS")
		var clashes := _twin(league.teams[i], "CLASH")
		var better := _twin(league.teams[i], "BETTER", {}, {"skating": 4, "shooting": 4, "passing": 4, "puck_handling": 4, "checking": 4, "defense": 4})
		var slightly := _twin(league.teams[i], "SLIGHTLY", {}, {"skating": 1, "shooting": 1, "passing": 1, "puck_handling": 1, "checking": 1, "defense": 1})
		_shuffled(fits, true)
		for other: Team in [clashes, better, slightly]:
			_shuffled(other, false)
		share += _series(fits, clashes, league.rules, 1500)["us"]["wins"] / 4.0
		talent += _series(better, fits, league.rules, 1500)["us"]["wins"] / 4.0
		close += _series(fits, slightly, league.rules, 1500)["us"]["wins"] / 4.0
	_check(share > 0.51 and share < 0.60, "the same players win %.1f%% with lines that fit against lines that don't" % (share * 100.0))
	_check(talent > 0.51, "but 4 points more talent with bad lines still wins %.1f%%" % (talent * 100.0))
	# Good lines are meant to be worth one point, so this comes out near 50%, with a standard error of 0.65.
	_check(close > 0.485, "and good lines beat 1 point more talent %.1f%% of the time" % (close * 100.0))

	# Jobs decide where shifts start.
	var checking := _twin(league.teams[2], "JOBS", {"match_lines": "yes"})
	checking.lines["jobs"] = ["scoring", "balanced", "checking", "energy"]
	var chosen := Lines.jobs(checking, checking.lineup()["forwards"])
	_check(chosen == (["scoring", "balanced", "checking", "energy"] as Array[String]), "every line does the job it is given")


func _test_units() -> void:
	var league := _new_league(5)
	var team := _twin(league.teams[0], "UNITS")
	var lineup := team.lineup()
	var automatic := Lines.special_units(team, lineup)
	var sizes: bool = automatic["power"].all(func(unit: Array) -> bool: return unit.size() == 5) and automatic["kill"].all(func(unit: Array) -> bool: return unit.size() == 4)
	_check(sizes and (automatic["power"][0][4] as Player).position == "D", "special teams units are picked automatically, with a defenseman at the blue line")
	var third: Array = lineup["forwards"][2]
	var wanted: Array = [third[0], third[1], third[2], lineup["forwards"][3][0], lineup["defense"][2][0]]
	team.lines["power"] = [wanted.map(func(player: Player) -> int: return player.id), []]
	# A single game may not have a power play.
	var out := {}
	for luck in 4:
		for play in _play(team, league.teams[5], league.rules, 3 + luck).plays:
			if play["play"] == "change" and play["side"] == 0:
				out[(play["players"] as Array).duplicate().map(func(id: int) -> int: return id)] = true
	var ids: Array = team.lines["power"][0].duplicate()
	ids.sort()
	var seen := out.keys().any(func(group: Array) -> bool:
		var sorted := group.duplicate()
		sorted.sort()
		return sorted == ids)
	_check(seen, "the power play unit the GM picked goes out together")
	(third[1] as Player).injury = "Knee"
	(third[1] as Player).injury_days = 30
	var patched := Lines.special_units(team, team.lineup())
	var all: Array = patched["power"][0] + patched["power"][1]
	var unique := {}
	for player: Player in all:
		unique[player.id] = true
	_check(all.size() == 10 and unique.size() == 10 and not third[1] in all and third[0] in patched["power"][0], "someone else fills in when one of them is hurt")


func _play(home: Team, away: Team, rules: Dictionary, luck: int, record := true) -> GameResult:
	var rng := RandomNumberGenerator.new()
	rng.seed = luck
	return GameSim.play(home, away, rules, rng, record)


func _test_plans() -> void:
	var counts := {}
	var leagues := 5
	var teams := 0
	for number in leagues:
		var league := _new_league(number + 1)
		for i in league.teams.size():
			teams += 1
			var plan := Tactics.suggest(league.teams[i], league.teams[(i + 3) % 16])
			for topic: String in ["forecheck", "backcheck", "defense", "breakout", "attack", "offense", "power_play", "penalty_kill"]:
				var key := "%s/%s" % [topic, plan[topic]]
				counts[key] = int(counts.get(key, 0)) + 1
	var rare: Array[String] = []
	for topic: String in ["forecheck", "backcheck", "defense", "breakout", "attack", "offense", "power_play", "penalty_kill"]:
		for choice: String in Tactics.OPTIONS[topic]:
			var share := float(counts.get("%s/%s" % [topic, choice], 0)) / teams
			if share < 0.05 or share > 0.75:
				rare.append("%s/%s %.0f%%" % [topic, choice, share * 100.0])
	_check(rare.is_empty(), "coaches choose in different ways %s" % ", ".join(rare))
	var league := _new_league(2)
	var same := true
	var changes := 0
	for i in 16:
		var home := league.teams[i]
		var away := league.teams[(i + 7) % 16]
		var seen := _play(home, away, league.rules, i)
		var unseen := _play(home, away, league.rules, i, false)
		same = same and seen.goals == unseen.goals and seen.box == unseen.box and seen.together == unseen.together and seen.team_stats == unseen.team_stats
		changes += seen.plays.filter(func(play: Dictionary) -> bool: return play["play"] == "tactics").size() - 2
	_check(same, "recording a game changes nothing about it")
	_check(changes > 4, "coaches adjust when the score asks for it (%d times in 16 games)" % changes)


func _test_tactics() -> void:
	var league := _new_league(6)
	# What a tactic does by itself, whoever plays it. How it suits the players is checked in fit_tests.gd.
	var rules := league.rules.merged({"system_fit": false}, true)
	var team := league.teams[2]
	var usual := _series(_twin(team, "A"), _twin(team, "B"), rules)

	# What the text promises (1 for more, -1 for less) and what it costs.
	for what: Array in [
		["forecheck/aggressive", [["us", "attempts", 1]], [["them", "rushes", 1], ["us", "pim", 1]]],
		["forecheck/trap", [["them", "rushes", -1]], [["us", "xg", -1]]],
		["backcheck/hard", [["them", "rushes", -1]], [["us", "rushes", -1]]],
		["backcheck/high", [["us", "rushes", 1]], [["them", "rushes", 1]]],
		["defense/pressure", [["them", "shots", -1]], [["us", "pim", 1]]],
		["defense/collapse", [["us", "blocks", 1]], [["them", "attempts", 1]]],
		["breakout/stretch", [["us", "rushes", 1]], [["them", "attempts", 1]]],
		["breakout/safe", [["us", "give", -1]], [["us", "shots", -1]]],
		["attack/rush", [["us", "rushes", 1]], [["us", "give", 1]]],
		["attack/cycle", [["us", "rushes", -1]], []],
		["offense/shoot", [["us", "shots", 1]], []],
		["offense/patient", [["us", "shots", -1]], []],
	]:
		var topic: String = what[0].get_slice("/", 0)
		var got := _series(_twin(team, "A", {topic: what[0].get_slice("/", 1)}), _twin(team, "B"), rules)

		var wrong: Array[String] = []
		for claim: Array in what[1] + what[2]:
			var change := float(got[claim[0]][claim[1]]) / float(usual[claim[0]][claim[1]]) - 1.0
			# One roster against itself: what depends on the opponent may come out as nothing, give or take luck.
			if change * claim[2] < -0.02:
				wrong.append("%s %s %+.1f%%" % [claim[0], claim[1], change * 100.0])
		_check(wrong.is_empty(), "%s does what it says %s" % [what[0], ", ".join(wrong)])


## A choice that is right against one team or for one roster is wrong for another.
func _test_matchups() -> void:
	var league := _new_league(6)
	# What a tactic does by itself, whoever plays it. How it suits the players is checked in fit_tests.gd.
	var rules := league.rules.merged({"system_fit": false}, true)
	var team := league.teams[2]
	# Each pair: a choice that is better in the first situation than in the second.
	var fast := {"skating": 9, "checking": -9}
	var slow := {"skating": -9, "checking": 3, "defense": 4}
	var strong := {"checking": 11, "skating": -2, "puck_handling": -5}
	for what: Array in [
		["forecheck", "trap", [{}, {"attack": "rush"}], [{}, {"attack": "cycle"}], "a trap works against a rush team, not against dump and chase"],
		["forecheck", "aggressive", [fast, {}], [slow, {}], "a hard forecheck is for fast teams"],
		["defense", "pressure", [fast, {}], [slow, {}], "man to man is for fast teams"],
		["attack", "cycle", [strong, {}], [{"checking": -10, "skating": 2}, {}], "the cycle is for strong teams"],
		["breakout", "stretch", [fast, {"forecheck": "aggressive"}], [slow, {"forecheck": "trap"}], "long passes beat a hard forecheck, and a trap stops them"],
	]:
		var gains: Array[float] = []
		for place: Array in [what[2], what[3]]:
			var theirs := _twin(team, "B", place[1])
			gains.append(_series(_twin(team, "A", {what[0]: what[1]}, place[0]), theirs, rules)["edge"] - _series(_twin(team, "A", {}, place[0]), theirs, rules)["edge"])
		_check(gains[0] > gains[1] + 0.05 and gains[1] < 0.06, "%s (%+.2f and %+.2f expected goals a game)" % [what[4], gains[0], gains[1]])
