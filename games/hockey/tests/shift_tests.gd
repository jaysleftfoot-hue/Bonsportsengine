extends "res://tests/test_base.gd"
## Checks line changes: that they are gradual, that stamina, the coach and the plan matter, and that too many men on the ice
## is called now and then. Run from the project folder with:
##   godot --headless --path . --script res://tests/shift_tests.gd
## Add -- stamina, changes, calls, effects, rules or watching to run only that part.

const TOO_MANY := "too_many"


func _initialize() -> void:
	var parts := {"stamina": _test_stamina, "changes": _test_changes, "calls": _test_calls, "effects": _test_effects, "rules": _test_rules}
	var wanted := OS.get_cmdline_user_args()
	for part: String in parts:
		if wanted.is_empty() or part in wanted:
			(parts[part] as Callable).call()
	_finish()


func _play(home: Team, away: Team, rules: Dictionary, number: int, record := true) -> GameResult:
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	return GameSim.play(home, away, rules, rng, record)


# --- The rating ---

func _test_stamina() -> void:
	var league := _new_league(1)
	var values: Array[float] = []
	var same := true
	var kept := true
	for team in league.teams:
		for player in team.roster:
			if player.is_goalie():
				continue
			values.append(player.rating(Player.STAMINA))
			var data: Dictionary = JSON.parse_string(JSON.stringify(player.to_dict()))
			same = same and Player.from_dict(data).rating(Player.STAMINA) == values[-1]
			kept = kept and not data.has("stamina") and not (data["ratings"] as Dictionary).has("stamina")
	var total := 0.0
	for value in values:
		total += value
	values.sort()
	_check(same and kept, "stamina is the same after saving and loading, and old saves need nothing for it")
	_check(absf(total / values.size() - Stamina.USUAL) < 3.0 and values[values.size() * 9 / 10] - values[values.size() / 10] > 14.0, "players differ around the usual (%.1f on average, from %d to %d)" % [total / values.size(), values[0], values[-1]])
	var player := league.teams[0].roster.filter(func(one: Player) -> bool: return one.position == "C")[0] as Player
	var before := player.overall()
	player.stamina_given = 95
	player.stamina_age = player.age
	player.set_rating("skating", roundi(player.rating("skating")))
	_check(player.rating(Player.STAMINA) == 95.0 and absi(player.overall() - before) <= 2, "a given stamina counts, and hardly changes overall")
	var copy := Player.from_dict(JSON.parse_string(JSON.stringify(player.to_dict())))
	_check(copy.rating(Player.STAMINA) == 95.0, "and it's saved")
	copy.age = 38
	var old := copy.rating(Player.STAMINA)
	copy.age = 19
	copy.stamina_given = 0
	var young := copy.rating(Player.STAMINA)
	copy.age = 26
	_check(old < 95.0 - 5.0 and young < copy.rating(Player.STAMINA), "it grows until the mid-twenties and fades after thirty")
	var path := "user://test_stamina_%d.csv" % OS.get_process_id()
	RosterFile.write_league(path, league)
	var file := RosterFile.read(path)
	DirAccess.remove_absolute(path)
	var found := false
	for label: String in file.squads:
		for list: String in file.squads[label]:
			for entry: Dictionary in file.squads[label][list]:
				if entry["first_name"] == player.first_name and entry["last_name"] == player.last_name and entry.get("stamina", 0) == 95:
					found = Player.from_dict(entry).rating(Player.STAMINA) == 95.0
	_check(found, "roster files can carry it")
	_check(LeagueLoader.player_problem({"position": "C", "stamina": 120}) != "" and LeagueLoader.player_problem({"position": "C", "stamina": 80}) == "", "and a wrong value is explained")


# --- Changes ---

## Reads the changes of a game: how many skaters came on at once on the fly, how long whole changes took, and problems.
func _read(result: GameResult, found: Dictionary) -> void:
	var on: Array = [[], []]
	var last: Array = [{}, {}]
	var stopped := true
	var extra := -1
	var time := -1.0
	for play in result.plays:
		var side: int = play["side"]
		if play["time"] != time and extra >= 0 and play["play"] != "penalty":
			found["extra without a call"] = true
		if play["play"] == "faceoff":
			stopped = false
		elif play["play"] in ["period", "goal", "penalty", "fight", "icing", "offside", "out_of_play", "freeze"]:
			stopped = true
		if play["play"] == "too_many":
			extra = side
			found["calls"] = int(found.get("calls", 0)) + 1
			if not play["player"] in on[side] or play["other"] in on[side]:
				found["the wrong extra man"] = true
		if play["play"] == "penalty" and play["foul"] == Shifts.TOO_MANY_FOUL:
			if extra != side or play["minutes"] != 2 or not play["player"] in on[side]:
				found["a wrong call"] = true
			extra = -1
		time = play["time"]
		if play["play"] == "period":
			on = [[], []]
		if play["play"] != "change":
			continue
		var now: Array = play["players"]
		var came := now.filter(func(id: int) -> bool: return not id in on[side]).size()
		var unique := {}
		for id: int in now:
			unique[id] = true
		if unique.size() != now.size():
			found["someone counted twice"] = true
		if not stopped and not on[side].is_empty():
			found[came] = int(found.get(came, 0)) + 1
			if came > 0:
				# A run of changes with less than ten seconds between them belongs together.
				var run: Dictionary = last[side]
				if run.is_empty() or float(play["time"]) - float(run["until"]) > 10.0:
					_note_run(run, found)
					last[side] = {"from": play["time"], "until": play["time"], "men": came}
				else:
					run["until"] = play["time"]
					run["men"] += came
		else:
			_note_run(last[side], found)
			last[side] = {}
		on[side] = now


func _note_run(run: Dictionary, found: Dictionary) -> void:
	if not run.is_empty() and int(run["men"]) >= 3:
		found.get_or_add("runs", []).append(float(run["until"]) - float(run["from"]))


func _test_changes() -> void:
	var league := _new_league(2)
	var found := {}
	for i in 30:
		_read(_play(league.teams[i % 16], league.teams[(i + 5) % 16], league.rules, i), found)
	var runs: Array = found["runs"]
	runs.sort()
	_check(int(found.get(1, 0)) > 20 * int(found.get(3, 0)) and int(found.get(1, 0)) > int(found.get(2, 0)) and not found.has(4) and not found.has(5), "on the fly they come one or two at a time (%d alone, %d in twos)" % [found.get(1, 0), found.get(2, 0)])
	_check(runs[runs.size() / 2] > 3.0 and runs[runs.size() / 10] > 1.0, "a line takes several seconds to change (%.1f s for half of them)" % runs[runs.size() / 2])
	var wrong := found.keys().filter(func(key: Variant) -> bool: return key is String and not key in ["runs", "calls"])
	_check(wrong.is_empty(), "nobody is on the ice twice or once too often %s" % ", ".join(wrong))

	# Whole lines are out there most of the time.
	var together := 0.0
	var all := 0.0
	var team := league.teams[1]
	var lines: Array = team.lineup()["forwards"].map(func(line: Array) -> Array: return line.map(func(player: Player) -> int: return player.id))
	for i in 6:
		var result := _play(team, league.teams[9], league.rules, 50 + i)
		var since := 0.0
		var on: Array = []
		for play in result.plays:
			if play["play"] == "period":
				since = 0.0
				on = []
			if play["play"] == "change" and play["side"] == 0:
				if on.size() == 5:
					var span := float(play["time"]) - since
					all += span
					if lines.any(func(line: Array) -> bool: return line.all(func(id: int) -> bool: return id in on)):
						together += span
				on = play["players"]
				since = play["time"]
	_check(together / all > 0.6, "lines still play together (%.0f%% of the time)" % (100.0 * together / all))
	var ice := {}
	for player in team.roster:
		ice[player.id] = 0.0
	var watched := _play(team, league.teams[9], league.rules, 77, true)
	var simulated := _play(team, league.teams[9], league.rules, 77, false)
	_check(JSON.stringify([watched.goals, watched.shots, watched.box, watched.team_stats, watched.form]) == JSON.stringify([simulated.goals, simulated.shots, simulated.box, simulated.team_stats, simulated.form]), "watching a game changes nothing")


# --- Too many men ---

func _test_calls() -> void:
	var league := _new_league(3)
	var found := {}
	var pim_wrong := 0
	var games := 260
	var power := 0
	for i in games:
		var home := league.teams[i % 32]
		var away := league.teams[(i + 7) % 32]
		var result := _play(home, away, league.rules, 900 + i)
		_read(result, found)
		var bench := [0, 0]
		for play in result.plays:
			if play["play"] == "penalty" and play.get("bench", false):
				bench[play["side"]] += 2
		for side in 2:
			var own := 0
			for player: Player in (home if side == 0 else away).everyone():
				own += int(result.box.get(player.id, {}).get("pim", 0))
			pim_wrong += 0 if own + bench[side] == int(result.team_stats[side]["pim"]) else 1
	var calls := int(found.get("calls", 0))
	_check(calls > games * 0.09 and calls < games * 0.32, "too many men is called about once in five games (%d in %d)" % [calls, games])
	_check(pim_wrong == 0, "the minutes count for the team and for nobody's own record")
	_check(not found.has("a wrong call") and not found.has("extra without a call"), "it's called on the right team, for two minutes, and served by someone who was out there")

	# With a referee who calls nothing it never happens, and with a strict one more often.
	var none := {}
	var many := {}
	for i in 80:
		_read(_play(league.teams[i % 32], league.teams[(i + 3) % 32], league.rules.merged({"penalties": 0.0}, true), i), none)
		_read(_play(league.teams[i % 32], league.teams[(i + 3) % 32], league.rules.merged({"penalties": 4.0}, true), i), many)
	_check(int(none.get("calls", 0)) == 0, "leagues without penalties never have it")
	_check(int(many.get("calls", 0)) > 80 * 0.3, "strict leagues have it more often (%d in 80 games)" % many.get("calls", 0))


# --- Stamina, coach and plan ---

func _twin(team: Team, id: String, stamina := 0) -> Team:
	var twin := Team.from_dict(team.to_dict())
	twin.id = id
	twin.backup_chance = 0.0
	twin.together = {}
	twin.lines = {}
	twin.tactics = Tactics.complete({})
	twin.coach = Coach.from_dict({"name": "Someone", "age": 50, "tactics": 74, "teaching": 74, "motivation": 74})
	for player in team.roster:
		var copy := Player.from_dict(player.to_dict())
		if stamina > 0:
			copy.stamina_given = stamina
			copy.stamina_age = copy.age
		twin.roster.append(copy)
	return twin


## What the first team's changes were like over some games against the second.
func _habits(first: Team, second: Team, rules: Dictionary, games := 90) -> Dictionary:
	var results: Array = []
	results.resize(games)
	var risks: Array = []
	risks.resize(games)
	var work := WorkerThreadPool.add_group_task(func(i: int) -> void:
		var sim := GameSim.new()
		var rng := RandomNumberGenerator.new()
		rng.seed = i * 31 + 5
		sim._run(first, second, rules, rng, true, [2, 2])
		risks[i] = sim._shifts.risked[0]
		results[i] = sim.result, games, 6)
	WorkerThreadPool.wait_for_group_task_completion(work)
	var spans: Array[float] = []
	var totals := {"calls": 0.0, "goals": 0.0}
	for result: GameResult in results:
		totals["goals"] += result.goals[0] - result.goals[1]
		var on := {}
		for play in result.plays:
			if play["play"] == "period":
				on = {}
			if play["play"] == TOO_MANY and play["side"] == 0:
				totals["calls"] += 1.0
			if play["play"] != "change" or play["side"] != 0:
				continue
			var now := {}
			for id: int in play["players"]:
				now[id] = on.get(id, play["time"])
			for id: int in on:
				if not now.has(id):
					spans.append(float(play["time"]) - float(on[id]))
			on = now
	var total := 0.0
	for span in spans:
		total += span
	totals["length"] = total / spans.size()
	totals["long"] = 100.0 * spans.filter(func(span: float) -> bool: return span > 70.0).size() / spans.size()
	totals["shifts"] = spans.size() / float(games)
	totals["risks"] = risks.reduce(func(sum: int, value: int) -> int: return sum + value) / float(games)
	return totals


func _test_effects() -> void:
	var league := _new_league(4)
	var base := league.teams[6]
	var rules := league.rules
	var other := _twin(base, "OTHER")
	var fit := _habits(_twin(base, "FIT", 92), other, rules)
	var unfit := _habits(_twin(base, "UNFIT", 52), other, rules)
	_check(fit["length"] > unfit["length"] + 4.0, "stamina makes shifts longer (%.1f and %.1f s)" % [fit["length"], unfit["length"]])

	var good := _twin(base, "GOOD")
	good.coach.tactics = 92
	good.coach.motivation = 92
	var weak := _twin(base, "WEAK")
	weak.coach.tactics = 50
	weak.coach.motivation = 50
	# With strict referees the difference shows in fewer games.
	var strict := rules.merged({"penalties": 6.0}, true)
	var sharp := _habits(good, other, strict)
	var loose := _habits(weak, other, strict)
	_check(sharp["long"] < loose["long"] and sharp["length"] < loose["length"], "a good coach keeps shifts short and catches fewer out there too long (%.1f and %.1f s, %.1f and %.1f%% over 70 s)" % [sharp["length"], loose["length"], sharp["long"], loose["long"]])
	_check(sharp["calls"] < loose["calls"], "and has too many men on the ice less often (%d and %d times)" % [sharp["calls"], loose["calls"]])

	_check(sharp["risks"] < loose["risks"] * 0.8, "and is caught changing less often (%.1f and %.1f men a game)" % [sharp["risks"], loose["risks"]])
	# The same players with one coach and the other, and then the poor coach's team with better players.
	var coached := _wins(good, weak, rules)
	var better := _twin(weak, "BETTER")
	for player: Player in better.roster:
		if not player.is_goalie():
			for key in Player.SKATER_RATINGS:
				player.set_rating(key, clampi(roundi(player.rating(key)) + 3, 20, 99))
	var talented := _wins(better, weak, rules)
	_check(coached > 0.53, "the same players win %.1f%% with a good coach against a poor one" % (coached * 100.0))
	_check(talented > coached + 0.03, "but three points of overall are worth more (%.1f%%)" % (talented * 100.0))

	var hard := _twin(base, "HARD")
	hard.tactics = Tactics.complete({"forecheck": "aggressive", "backcheck": "hard"})
	var easy := _twin(base, "EASY")
	easy.tactics = Tactics.complete({"forecheck": "trap"})
	var busy := _habits(hard, other, rules)
	var calm := _habits(easy, other, rules)
	_check(busy["length"] < calm["length"] - 2.0, "an aggressive plan needs shorter shifts than a passive one (%.1f and %.1f s)" % [busy["length"], calm["length"]])


## How many of these games the first team wins, half of them at home.
func _wins(first: Team, second: Team, rules: Dictionary, games := 3000) -> float:
	var won: Array = []
	won.resize(games)
	var work := WorkerThreadPool.add_group_task(func(i: int) -> void:
		var is_home := i % 2 == 0
		var rng := RandomNumberGenerator.new()
		rng.seed = i / 2 + 100
		var result := GameSim.play(first if is_home else second, second if is_home else first, rules, rng)
		won[i] = 1 if result.winner() == (0 if is_home else 1) else 0, games, 6)
	WorkerThreadPool.wait_for_group_task_completion(work)
	return won.reduce(func(sum: int, value: int) -> int: return sum + value) / float(games)


# --- Unusual games ---

func _test_rules() -> void:
	var league := _new_league(5)
	var found := {}
	var sizes := {}
	for change: Dictionary in [{"overtime_skaters": 3, "period_minutes": 2}, {"overtime_skaters": 4, "period_minutes": 2, "penalties": 8.0}, {"penalties": 8.0, "injuries": 40.0}, {"overtime_minutes": 5, "endless_overtime": true, "shootout": false, "period_minutes": 2}]:
		for i in 16:
			var result := _play(league.teams[i], league.teams[20 - i if i != 10 else 30], league.rules.merged(change, true), i)
			_read(result, found)
			for play in result.plays:
				if play["play"] == "change":
					sizes[(play["players"] as Array).size()] = true
	var wrong := found.keys().filter(func(key: Variant) -> bool: return key is String and not key in ["runs", "calls"])
	_check(wrong.is_empty() and sizes.keys().min() >= 3 and sizes.keys().max() <= 6, "overtime, playoffs, many penalties and injuries keep the right number on the ice %s" % ", ".join(wrong))
	var small := _twin(league.teams[3], "SMALL")
	var left := {"F": 7, "D": 4, "G": 1}
	for player: Player in small.roster.duplicate():
		left[player.group()] -= 1
		if left[player.group()] < 0:
			small.roster.erase(player)
	var fine := {}
	for i in 10:
		_read(_play(small, league.teams[8], league.rules.merged({"penalties": 4.0, "shootout": false}, true), i), fine)
	wrong = fine.keys().filter(func(key: Variant) -> bool: return key is String and not key in ["runs", "calls"])
	_check(wrong.is_empty(), "a team with eleven skaters can still change %s" % ", ".join(wrong))
