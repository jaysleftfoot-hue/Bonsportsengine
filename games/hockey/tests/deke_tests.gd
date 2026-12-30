extends "res://tests/test_base.gd"
## Checks Stick Checking and one against one (StickSkill, PuckBattle): that the rating is made, saved and loaded
## the same every time, that a meeting is decided by the two who meet, that its plays add up, that players of the same
## overall get different stat lines, and that a watched game shows it without changing it.
## Add `-- data`, `sim`, `players` or `watch` for one part.
## Run: godot --headless --path . --script res://tests/deke_tests.gd

const KEY := StickSkill.KEY
const GAMES := 1600


func _initialize() -> void:
	var parts := OS.get_cmdline_user_args()
	if parts.is_empty() or "data" in parts:
		_test_made_up()
		_test_old_players()
		_test_saves()
		_test_files()
		_test_world_rows()
		_test_overall()
		_test_years()
		_test_new_players()
	if parts.is_empty() or "sim" in parts:
		_test_odds()
		_test_off()
		_test_plays()
		_test_ratings()
		_test_shootout()
	if parts.is_empty() or "players" in parts:
		_test_distinct()
	_finish()


# --- The rating ---

func _everyone(leagues := 3) -> Array[Player]:
	var players: Array[Player] = []
	for league_seed in leagues:
		for team in _new_league(league_seed + 1).teams:
			players.append_array(team.roster)
	return players


func _mean(values: Array) -> float:
	var total := 0.0
	for value: float in values:
		total += value
	return total / maxi(values.size(), 1)


func _spread(values: Array) -> float:
	var middle := _mean(values)
	return sqrt(_mean(values.map(func(value: float) -> float: return (value - middle) * (value - middle))))


## How closely two ratings follow each other, from -1 to 1.
func _tied(players: Array, one_key: String, two_key: String) -> float:
	var one: Array = players.map(func(player: Player) -> float: return player.rating(one_key))
	var two: Array = players.map(func(player: Player) -> float: return player.rating(two_key))
	var both := 0.0
	for i in one.size():
		both += (one[i] - _mean(one)) * (two[i] - _mean(two)) / one.size()
	return both / (_spread(one) * _spread(two))


## How closely Stick Checking follows another rating among players who are equally good overall.
func _tied_apart(players: Array, skill: String) -> float:
	var one: Array = players.map(func(player: Player) -> float: return player.rating(KEY) - player.overall())
	var two: Array = players.map(func(player: Player) -> float: return player.rating(skill) - player.overall())
	var both := 0.0
	for i in one.size():
		both += (one[i] - _mean(one)) * (two[i] - _mean(two)) / one.size()
	return both / (_spread(one) * _spread(two))


func _test_made_up() -> void:
	var players := _everyone()
	var skaters := players.filter(func(player: Player) -> bool: return not player.is_goalie())
	var goalies := players.filter(func(player: Player) -> bool: return player.is_goalie())
	_check(skaters.all(func(player: Player) -> bool: return StickSkill.has(player) and player.rating(KEY) >= StickSkill.LOWEST and player.rating(KEY) <= StickSkill.HIGHEST),
		"every new skater has Stick Checking, from %d to %d" % [StickSkill.LOWEST, StickSkill.HIGHEST])
	_check(goalies.all(func(player: Player) -> bool: return not StickSkill.has(player)), "and no goalie does")
	var forwards := skaters.filter(func(player: Player) -> bool: return player.position != "D")
	var defenders := skaters.filter(func(player: Player) -> bool: return player.position == "D")
	var of := func(group: Array) -> float: return _mean(group.map(func(player: Player) -> float: return player.rating(KEY)))
	_check(of.call(defenders) > of.call(forwards) + 4.0, "defensemen have better sticks than forwards (%.1f and %.1f)" % [of.call(defenders), of.call(forwards)])
	var over := func(group: Array) -> float: return _mean(group.map(func(player: Player) -> float: return player.rating(KEY) - player.rating("checking")))
	_check(absf(over.call(forwards)) < 1.0 and absf(over.call(defenders)) < 1.0, "and on average it is where checking is, so a league keeps its level (%+.2f for forwards, %+.2f for defensemen)" % [over.call(forwards), over.call(defenders)])
	var by_style := {}
	for player: Player in skaters:
		(by_style.get_or_add(player.style(), []) as Array).append(player.rating(KEY) - player.overall())
	var gap := func(style: String) -> float: return _mean(by_style.get(style, [0.0]))
	_check(gap.call("Two-way forward") > gap.call("Sniper") + 4.0, "two-way forwards have more of it than snipers of the same overall (%+.1f and %+.1f next to their overall)" % [gap.call("Two-way forward"), gap.call("Sniper")])
	_check(gap.call("Stay-at-home defenseman") > gap.call("Bruiser") + 3.0 and gap.call("Stay-at-home defenseman") > gap.call("Point shooter") + 1.5,
		"and stay-at-home defensemen more than bruisers and point shooters (%+.1f, %+.1f and %+.1f)" % [gap.call("Stay-at-home defenseman"), gap.call("Bruiser"), gap.call("Point shooter")])
	var same: Array = []
	for group: Array in [forwards, defenders]:
		var by_overall := {}
		for player: Player in group:
			(by_overall.get_or_add(player.overall(), []) as Array).append(player.rating(KEY))
		for overall: int in by_overall:
			if by_overall[overall].size() >= 8:
				same.append(_spread(by_overall[overall]))
	_check(_mean(same) > 4.5, "players of the same overall and position differ in it by %.1f points" % _mean(same))
	var most := 0.0
	var which := ""
	# Good players are good at everything, so this compares what is left once his overall is taken off.
	for skill: String in Player.SKATER_RATINGS:
		if skill in [KEY, "faceoffs"]:
			continue
		var tie := _tied_apart(forwards, skill)
		if absf(tie) > most:
			most = absf(tie)
			which = skill
	_check(most < 0.6, "it is not another rating under a new name (strongest tie among forwards of the same overall %.2f, with %s)" % [most, which])


func _test_old_players() -> void:
	var league := _new_league(4)
	var same := true
	var overalls := true
	var values: Array = []
	for team in league.teams:
		for player in team.roster:
			if player.is_goalie():
				continue
			var old := player.to_dict()
			old["ratings"] = _old_ratings(player, [KEY])
			var one := Player.from_dict(old)
			var two := Player.from_dict(JSON.parse_string(JSON.stringify(old)))
			same = same and StickSkill.has(one) and one.rating(KEY) == two.rating(KEY)
			overalls = overalls and one.overall() == _old_overall(old["ratings"], player.position)
			values.append(one.rating(KEY) - player.rating(KEY))
	_check(same, "a skater from before the rating existed gets one, the same every time he is loaded")
	_check(overalls, "and keeps his overall")
	_check(_spread(values) > 2.0 and absf(_mean(values)) < 1.5, "it comes from who he is and what he can do, not from one formula for all (%.1f points apart from the one he had, %+.1f on average)" % [_spread(values), _mean(values)])
	var state := league.luck.state
	Player.from_dict(league.teams[0].roster[0].to_dict())
	_check(league.luck.state == state, "none of the league's luck is used for it")


func _test_saves() -> void:
	var league := _new_league(4)
	var copy := _copy(league)
	var is_same := true
	for i in league.teams.size():
		for j in league.teams[i].roster.size():
			is_same = is_same and league.teams[i].roster[j].rating(KEY) == copy.teams[i].roster[j].rating(KEY) and league.teams[i].roster[j].ratings.size() == copy.teams[i].roster[j].ratings.size()
	_check(is_same, "the rating is saved and loaded")
	# A save from before: the same file without the rating anywhere.
	var path := "user://test_deke_%d.json" % OS.get_process_id()
	league.save(path)
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	var removed := _strip(data)
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	var one := League.load_save(path)
	var two := League.load_save(path)
	DirAccess.remove_absolute(path)
	var all_have := true
	var all_same := true
	var payroll_same := true
	for i in league.teams.size():
		payroll_same = payroll_same and one.teams[i].payroll() == league.teams[i].payroll()
		for j in league.teams[i].roster.size():
			var player := one.teams[i].roster[j]
			all_have = all_have and (player.is_goalie() or StickSkill.has(player))
			all_same = all_same and player.rating(KEY) == two.teams[i].roster[j].rating(KEY) and (player.is_goalie() or player.overall() == int(_overalls[player.id]))
	_check(removed > 500 and one != null and all_have, "an old save loads, and every skater in it gets the rating (%d players had none)" % removed)
	_check(all_same, "the same one every time, with the overall he had")
	_check(payroll_same, "and no team's payroll changes")


## The overall everyone in the old save had.
var _overalls := {}


## Turns everything that looks like a player into what it was before the rating existed. Returns how many had it.
func _strip(data: Variant) -> int:
	var count := 0
	if data is Dictionary:
		if data.has("ratings") and data["ratings"] is Dictionary and (data["ratings"] as Dictionary).has(KEY):
			var player := Player.from_dict(data)
			data["ratings"] = _old_ratings(player, [KEY])
			_overalls[player.id] = _old_overall(data["ratings"], player.position)
			count += 1
		for key: Variant in data:
			count += _strip(data[key])
	elif data is Array:
		for entry: Variant in data:
			count += _strip(entry)
	return count


func _test_files() -> void:
	var league := _new_league(4)
	var path := "user://test_deke_%d.csv" % OS.get_process_id()
	RosterFile.write_league(path, league)
	var file := RosterFile.read(path)
	var player := league.teams[0].roster.filter(func(one: Player) -> bool: return not one.is_goalie())[0] as Player
	var is_same := false
	for label: String in file.squads:
		for entry: Dictionary in file.squads[label]["players"]:
			if entry["last_name"] == player.last_name and entry["first_name"] == player.first_name:
				is_same = is_same or int((entry["ratings"] as Dictionary).get(KEY, -1)) == int(player.rating(KEY))
	_check(is_same and file.problems.is_empty(), "roster files keep the rating")
	var plain := FileAccess.open(path, FileAccess.WRITE)
	plain.store_string("team,name,position,age,overall\nHFX,Sam Rivers,C,24,80\nHFX,Al Berg,D,30,75\n")
	plain.close()
	file = RosterFile.read(path)
	DirAccess.remove_absolute(path)
	var entries: Array = []
	for label: String in file.squads:
		entries.append_array(file.squads[label]["players"])
	var none := entries.size() == 2 and entries.all(func(entry: Dictionary) -> bool: return not (entry["ratings"] as Dictionary).has(KEY))
	_check(none and file.problems.is_empty(), "a file from before it is read without it, so the game works it out instead of copying the overall")
	if entries.size() == 2:
		var one := Player.from_dict(entries[0])
		var two := Player.from_dict(entries[0])
		var other := Player.from_dict(entries[1])
		_check(StickSkill.has(one) and one.rating(KEY) == two.rating(KEY) and one.overall() == 80 and other.overall() == 75 and StickSkill.has(other), "and the player gets the same one every time (%d for the center, %d for the defenseman)" % [one.rating(KEY), other.rating(KEY)])


func _test_world_rows() -> void:
	var league := _new_league(4)
	var player := league.teams[0].roster.filter(func(one: Player) -> bool: return not one.is_goalie())[0] as Player
	var row := World._to_row(player)
	var back := World._from_row(JSON.parse_string(JSON.stringify(row)))
	_check((row[12] as Array).size() == Player.SKATER_RATINGS.size() and back.rating(KEY) == player.rating(KEY), "players in the rest of the world keep it, with their other ratings")
	_check(back.ratings == player.ratings, "and those are all the same")
	row[12] = Skills.OLD.slice(0, Skills.OLD.find(KEY)).map(func(key: String) -> int: return roundi(player.rating(key)))
	var one := World._from_row(JSON.parse_string(JSON.stringify(row)))
	var two := World._from_row(JSON.parse_string(JSON.stringify(row)))
	_check(StickSkill.has(one) and one.rating(KEY) == two.rating(KEY) and absf(one.rating("faceoffs") - player.rating("faceoffs")) <= 6.0, "and a row from before it gets one, the same every time (faceoffs %d, were %d)" % [one.rating("faceoffs"), player.rating("faceoffs")])
	var goalie := league.teams[0].roster.filter(func(one_player: Player) -> bool: return one_player.is_goalie())[0] as Player
	_check(not StickSkill.has(World._from_row(World._to_row(goalie))), "goalies' rows are as they were")


func _test_overall() -> void:
	var same := true
	for player in _everyone(1):
		var total := 0.0
		var weights := 0.0
		for key: String in Player.OVERALL_WEIGHTS[player.position]:
			total += player.rating(key) * float(Player.OVERALL_WEIGHTS[player.position][key])
			weights += float(Player.OVERALL_WEIGHTS[player.position][key])
		same = same and player.overall() == roundi(total / weights)
	_check(same, "the overall is the main ratings by their weights")


func _test_years() -> void:
	var league := _new_league(4)
	var before := {}
	var defense := {}
	for team in league.teams:
		for player in team.roster:
			before[player] = player.rating(KEY)
			defense[player] = player.rating("defense")
	var state_before := league.rng.state
	Development.new_year(league)
	var changes: Array = []
	var others: Array = []
	var all_fine := true
	for player: Player in before:
		if player.is_goalie():
			continue
		all_fine = all_fine and StickSkill.has(player) and player.rating(KEY) >= StickSkill.LOWEST and player.rating(KEY) <= StickSkill.HIGHEST
		changes.append(player.rating(KEY) - float(before[player]))
		others.append(player.rating("defense") - float(defense[player]))
	_check(all_fine and league.rng.state != state_before, "a year later every skater still has it")
	_check(absf(_mean(changes) - _mean(others)) < 1.0 and _spread(changes) > 0.8, "and it grows and fades with his other ratings (%+.2f a year, defense %+.2f)" % [_mean(changes), _mean(others)])


## Everyone who turns up later has it too: draft classes, juniors abroad, whoever fills a roster.
func _test_new_players() -> void:
	var league := _league_of(6, 4, {"games_per_team": 20})
	league.user_team = league.teams[2]
	_play_until(league, league.year + 1, League.PRESEASON)
	var everyone: Array[Player] = league.free_agents.duplicate()
	for team in league.teams:
		everyone.append_array(team.everyone())
	if league.draft:
		everyone.append_array(league.draft.prospects)
	var here := everyone.size()
	if league.world:
		everyone.append_array(league.world.everyone())
	var without := everyone.filter(func(player: Player) -> bool: return not player.is_goalie() and not StickSkill.has(player))
	_check(without.is_empty(), "a year on, every skater in the league and around it has the rating (%d here, %d elsewhere, %d without)" % [here, everyone.size() - here, without.size()])
	var copy := _copy(league)
	_play_until(league, league.year, League.SEASON)
	_play_until(copy, copy.year, League.SEASON)
	_play_until(league, league.year + 1, League.PRESEASON)
	_play_until(copy, copy.year + 1, League.PRESEASON)
	_check(_state(league) == _state(copy), "and a saved league plays out exactly like the one it was saved from")


# --- In a game ---

func _skater(handling: float, stick: float, is_defender := false) -> GameSim.Skater:
	var player := Player.new()
	player.position = "D" if is_defender else "C"
	for key: String in Player.SKATER_RATINGS:
		player.set_rating(key, 75)
	player.set_rating("puck_handling", roundi(handling))
	player.set_rating(KEY, roundi(stick))
	PlayerRandomizer.fill(player, "test/%d/%d" % [handling, stick])
	for key: String in player.tendencies:
		player.tendencies[key] = 50
	for key: String in player.sense:
		player.sense[key] = 70
	player.looks["height"] = 185
	return GameSim.Skater.new(player, "LD" if is_defender else "C", LeagueLoader.complete_rules({}), 0.0)


func _test_odds() -> void:
	var usual := PuckBattle.odds(_skater(75, 75), _skater(75, 75, true), PuckBattle.ENTRY)
	var good_hands := PuckBattle.odds(_skater(90, 75), _skater(75, 75, true), PuckBattle.ENTRY)
	var good_stick := PuckBattle.odds(_skater(75, 75), _skater(75, 90, true), PuckBattle.ENTRY)
	_check(good_hands.x > usual.x * 1.5 and good_hands.y < usual.y * 0.7, "good hands beat a man more often and are stripped less (%.0f%% and %.0f%%, from %.0f%% and %.0f%%)" % [good_hands.x * 100.0, good_hands.y * 100.0, usual.x * 100.0, usual.y * 100.0])
	_check(good_stick.x < usual.x * 0.7 and good_stick.y > usual.y * 1.5, "a good stick is beaten less often and strips more (%.0f%% and %.0f%%)" % [good_stick.x * 100.0, good_stick.y * 100.0])
	var best := PuckBattle.odds(_skater(99, 75), _skater(40, 40, true), PuckBattle.BREAKOUT)
	var worst := PuckBattle.odds(_skater(40, 75), _skater(99, 99, true), PuckBattle.ATTACK)
	_check(best.x + best.y <= 0.9401 and worst.x + worst.y <= 0.9401 and best.y > 0.0 and worst.x > 0.01, "nobody always wins: the best against the worst is still stripped %.1f%% of the time, and the worst against the best beats him %.1f%%" % [best.y * 100.0, worst.x * 100.0])
	var tired := _skater(75, 75, true)
	tired.energy = 0.3
	_check(PuckBattle.odds(_skater(75, 75), tired, PuckBattle.ENTRY).x > usual.x * 1.3, "tired legs are beaten more easily")
	var defender := _skater(75, 75, true)
	_check(PuckBattle.foul(defender, PuckBattle.BEATEN) > PuckBattle.foul(defender, PuckBattle.HELD) * 3.0 and PuckBattle.foul(defender, PuckBattle.BEATEN) < 0.1, "a beaten defender takes a penalty more often than one who holds him up, and still seldom (%.1f%% and %.1f%%)" % [PuckBattle.foul(defender, PuckBattle.BEATEN) * 100.0, PuckBattle.foul(defender, PuckBattle.HELD) * 100.0])
	var tall := _skater(75, 75, true)
	var short := _skater(75, 75, true)
	tall.player.looks["height"] = 200
	short.player.looks["height"] = 172
	var rules := LeagueLoader.complete_rules({})
	var reach: float = GameSim.Skater.new(tall.player, "LD", rules, 0.0).duel[PuckBattle.STICK] - GameSim.Skater.new(short.player, "LD", rules, 0.0).duel[PuckBattle.STICK]
	_check(is_equal_approx(reach, 28.0 * PuckBattle.REACH), "how tall he is counts as much as PuckBattle.REACH says: not at all for now, because looks never change a game")


func _text(result: GameResult) -> String:
	var box := {}
	for id: int in result.box:
		box[id] = result.box[id]
	return JSON.stringify([result.to_dict(), box, result.injuries.size()], "", true, true)


func _test_off() -> void:
	var league := _new_league(2)
	var off := league.rules.duplicate()
	off["dekes"] = 0.0
	var plain: Array[String] = []
	var dekes := 0
	var counted := 0
	for i in 6:
		var luck := RandomNumberGenerator.new()
		luck.seed = 70 + i
		var result := GameSim.play(league.teams[i], league.teams[i + 9], off, luck, true)
		plain.append(_text(result))
		dekes += result.plays.filter(func(play: Dictionary) -> bool: return play["play"] in ["deke", "breakaway"] or play.has("deke")).size()
		for id: int in result.box:
			counted += int(result.box[id].get("dk", 0)) + int(result.box[id].get("stl", 0))
	_check(dekes == 0 and counted == 0, "with the rule \"dekes\" at 0 nobody takes anyone on")
	for team in league.teams:
		for player in team.roster:
			if StickSkill.has(player):
				player.set_rating(KEY, 99 if player.id % 2 == 0 else 25)
	var differs := false
	for i in 6:
		var luck := RandomNumberGenerator.new()
		luck.seed = 70 + i
		differs = differs or _text(GameSim.play(league.teams[i], league.teams[i + 9], league.rules, luck, true)) != plain[i]
	_check(differs, "with the rule on it is another game")
	_check(LeagueLoader.complete_rules({})["dekes"] == 1.0 and LeagueLoader.RULE_LIMITS.has("dekes"), "the rule is on in a new league, and a league pack can set it")


func _test_plays() -> void:
	var league := _new_league(3)
	var problems := {}
	var sums := {}
	var fouls := {"beaten": 0, "held": 0}
	var met := {"beaten": 0, "held": 0}
	var is_same := true
	const COUNT := 120
	var results: Array = []
	results.resize(COUNT)
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(func(i: int) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = i + 500
		results[i] = GameSim.play(league.teams[i % 16], league.teams[(i + 5) % 16 + 16], league.rules, rng, true), COUNT, 6))
	for i in COUNT:
		var result: GameResult = results[i]
		if i < 10:
			var rng := RandomNumberGenerator.new()
			rng.seed = i + 500
			var unseen := GameSim.play(league.teams[i % 16], league.teams[(i + 5) % 16 + 16], league.rules, rng)
			is_same = is_same and unseen.goals == result.goals and unseen.shots == result.shots and unseen.box == result.box
		var seen := {"dk": 0, "dkw": 0, "stl": 0, "take": 0, "ent": 0}
		var on_ice: Array = [[], []]
		for k in result.plays.size():
			var play := result.plays[k]
			match play["play"]:
				"change":
					on_ice[play["side"]] = play["players"]
				"deke":
					seen["dk"] += 1
					seen["dkw"] += 1 if play["result"] == "beaten" else 0
					seen["stl"] += 1 if play["result"] == "stripped" else 0
					if not play["player"] in on_ice[play["side"]] or not play["other"] in on_ice[1 - play["side"]]:
						problems["a meeting with someone on the bench"] = true
					var next: Dictionary = result.plays[k + 1]
					if play["result"] == "stripped":
						if next["play"] != "takeaway" or next["player"] != play["other"] or next["other"] != play["player"] or next["time"] != play["time"]:
							problems["a stripped puck that isn't the defender's takeaway"] = true
					elif play["foul"]:
						fouls[play["result"]] += 1
						if next["play"] != "penalty" or next["player"] != play["other"] or not next["foul"] in PuckBattle.FOULS or next["minutes"] != 2:
							problems["a foul without its penalty"] = true
					elif play["where"] == "entry" and play["result"] == "beaten":
						if next["play"] != "entry" or not next["control"] or next["player"] != play["player"]:
							problems["a man beaten at the line without carrying it in"] = true
					elif play["where"] == "attack" and play["result"] == "beaten":
						if next["play"] != "shot":
							problems["a man beaten in their end without a shot"] = true
					if met.has(play["result"]):
						met[play["result"]] += 1
				"takeaway":
					seen["take"] += 1
				"entry":
					seen["ent"] += 1 if play["control"] else 0
				"breakaway":
					var shot: Dictionary = result.plays[k + 1]
					if shot["play"] != "shot" or shot.get("deke", "") != "alone" or shot["player"] != play["player"] or shot["result"] == "block":
						problems["a breakaway without his own shot"] = true
				"shot":
					if play.get("around", false):
						seen["dk"] += 1
						seen["dkw"] += 1 if play["result"] == "goal" else 0
						if not play.has("deke") or play["kind"] != "crease":
							problems["going around the goalie from far out"] = true
		for key: String in seen:
			var counted := 0
			for id: int in result.box:
				counted += int(result.box[id].get(key, 0))
			if counted != seen[key]:
				problems["%s: %d in the box score and %d plays" % [key, counted, seen[key]]] = true
			sums[key] = int(sums.get(key, 0)) + counted
	_check(is_same, "recording a game doesn't change it")
	_check(problems.is_empty(), "meetings add up: dekes, steals, takeaways and carried entries are in the plays and in the box score alike %s" % ("" if problems.is_empty() else str(problems.keys())))
	var per := COUNT * 2.0
	_check(sums["dk"] / per > 12.0 and sums["dk"] / per < 40.0, "a team takes someone on %.1f times a game, wins %.1f of them and is stripped %.1f times" % [sums["dk"] / per, sums["dkw"] / per, sums["stl"] / per])
	var after_beaten := float(fouls["beaten"]) / maxi(met["beaten"], 1)
	var after_held := float(fouls["held"]) / maxi(met["held"], 1)
	_check(after_beaten > after_held * 2.0 and after_beaten < 0.06, "a beaten defender hooks or trips him %.1f%% of the time, one who holds him up %.1f%%" % [after_beaten * 100.0, after_held * 100.0])


## One team against itself with other ratings: what is different for the first, per game. `changes` is { rating: points }.
func _against_itself(changes: Dictionary, games := GAMES) -> Dictionary:
	var pairs: Array[Array] = []
	for i in 8:
		var league := _new_league(i + 1)
		var one := league.teams[i * 2]
		var two := _twin(one)
		one.backup_chance = 0.0
		for player in one.roster:
			player.form = 0.0
			for key: String in changes:
				if not player.is_goalie():
					player.set_rating(key, roundi(player.rating(key)) + int(changes[key]))
		for player in two.roster:
			player.form = 0.0
		pairs.append([one, two, league.rules])
	var results: Array[Dictionary] = []
	results.resize(games)
	var play := func(i: int) -> void:
		var pair: Array = pairs[i % 8]
		var us := (i / 8) % 2
		var luck := RandomNumberGenerator.new()
		luck.seed = 900 + i * 31
		var game := GameSim.play(pair[us], pair[1 - us], pair[2], luck)
		var counts := {"wins": float(game.goals[us] > game.goals[1 - us]), "goals": float(game.goals[us] - game.goals[1 - us])}
		for stat: String in ["dk", "dkw", "stl", "take", "give", "ent", "hit"]:
			for side in 2:
				var total := 0.0
				for player: Player in pair[side].roster:
					total += float(game.box.get(player.id, {}).get(stat, 0))
				counts["%s_%s" % [stat, "us" if side == 0 else "them"]] = total
		results[i] = counts
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(play, games, 6))
	var means := {}
	for counts in results:
		for stat: String in counts:
			means[stat] = float(means.get(stat, 0.0)) + float(counts[stat]) / games
	return means


func _twin(team: Team) -> Team:
	var twin := Team.from_dict(JSON.parse_string(JSON.stringify(team.to_dict())))
	twin.id = "TWIN"
	twin.backup_chance = 0.0
	for player in team.roster:
		var copy := Player.from_dict(player.to_dict())
		copy.id += 1000000
		twin.roster.append(copy)
	return twin


func _test_ratings() -> void:
	var start := Time.get_ticks_msec()
	var found := _against_itself({"puck_handling": 10})
	print("      %.1f ms a simulated game" % ((Time.get_ticks_msec() - start) / float(GAMES)))
	var ours: float = found["dkw_us"] / found["dk_us"]
	var theirs: float = found["dkw_them"] / found["dk_them"]
	_check(ours > theirs + 0.06 and found["stl_them"] < found["stl_us"] - 0.2, "ten points of puck handling for a whole team: it beats its man %.0f%% of the time instead of %.0f%%, and is stripped %.1f times a game instead of %.1f" % [ours * 100.0, theirs * 100.0, found["stl_them"], found["stl_us"]])
	_check(found["ent_us"] > found["ent_them"] + 1.0 and found["goals"] > 0.2 and found["wins"] < 0.75, "it carries the puck in more often and wins more, but far from always (%+.1f entries and %+.2f goals a game, %.0f%% of the games)" % [found["ent_us"] - found["ent_them"], found["goals"], found["wins"] * 100.0])
	found = _against_itself({KEY: 10})
	ours = found["dkw_us"] / found["dk_us"]
	theirs = found["dkw_them"] / found["dk_them"]
	_check(theirs < ours - 0.06 and found["stl_us"] > found["stl_them"] + 0.8 and found["take_us"] > found["take_them"] + 1.0, "ten points of Stick Checking: its opponents beat their man %.0f%% of the time instead of %.0f%%, and it steals %.1f pucks a game with the stick instead of %.1f" % [theirs * 100.0, ours * 100.0, found["stl_us"], found["stl_them"]])
	_check(found["goals"] > 0.2 and found["wins"] < 0.75 and absf(found["hit_us"] - found["hit_them"]) < 1.5, "that wins games too, without more hitting (%+.2f goals a game, %.0f%% of the games, %+.1f hits)" % [found["goals"], found["wins"] * 100.0, found["hit_us"] - found["hit_them"]])


func _test_shootout() -> void:
	var league := _new_league(2)
	var goalie := league.teams[0].roster.filter(func(player: Player) -> bool: return player.is_goalie())[0] as Player
	var deker := Player.new()
	var shooter := Player.new()
	for player: Player in [deker, shooter]:
		player.position = "C"
		for key: String in Player.SKATER_RATINGS:
			player.set_rating(key, 78)
	deker.set_rating("puck_handling", 95)
	deker.set_rating("shooting", 70)
	shooter.set_rating("shooting", 95)
	shooter.set_rating("puck_handling", 70)
	_check(PuckBattle.dekes_in_shootout(deker) and not PuckBattle.dekes_in_shootout(shooter), "in a shootout everyone does what he does best")
	_check(PuckBattle.shootout_chance(deker, goalie) > SimMath.goal_chance(deker, goalie, PuckBattle.SHOOTOUT) * 1.10 and is_equal_approx(PuckBattle.shootout_chance(shooter, goalie), SimMath.goal_chance(shooter, goalie, PuckBattle.SHOOTOUT)),
		"good hands with a poor shot score more often than they used to (%.0f%% instead of %.0f%%), and a shooter as often as before" % [PuckBattle.shootout_chance(deker, goalie) * 100.0, SimMath.goal_chance(deker, goalie, PuckBattle.SHOOTOUT) * 100.0])
	var total := 0.0
	var before := 0.0
	var count := 0
	for team in league.teams:
		var order := SimMath.shootout_order(team.lineup(), true)
		var old_order := SimMath.shootout_order(team.lineup())
		for i in 3:
			total += PuckBattle.shootout_chance(order[i], goalie)
			before += SimMath.goal_chance(old_order[i], goalie, PuckBattle.SHOOTOUT)
			count += 1
	_check(absf(total - before) / count < 0.03, "and a league's shootouts are as hard as they were (%.1f%% of attempts go in, %.1f%% before)" % [total / count * 100.0, before / count * 100.0])


# --- Players of the same overall ---

func _test_distinct() -> void:
	var league := _new_league(6)
	var team := league.teams[3]
	team.backup_chance = 0.0
	var lineup := team.lineup()
	var wingers: Array[Player] = [lineup["forwards"][0][0], lineup["forwards"][0][2]]
	var pair: Array[Player] = [lineup["defense"][0][0], lineup["defense"][0][1]]
	for player: Player in wingers + pair:
		for key: String in Player.SKATER_RATINGS:
			player.set_rating(key, 82)
		for key: String in player.tendencies:
			player.tendencies[key] = 50
		for key: String in player.sense:
			player.sense[key] = 70
		player.looks["height"] = 185
		player.shoots = "L"
	for player in wingers:
		player.set_rating("faceoffs", 50)
		player.position = "LW"
	# A stickhandler, and a winger who is as good without the puck as the other is with it.
	wingers[0].set_rating("puck_handling", 94)
	wingers[0].set_rating("checking", 70)
	wingers[0].set_rating("defense", 70)
	wingers[1].set_rating("puck_handling", 70)
	wingers[1].set_rating("checking", 94)
	wingers[1].set_rating("defense", 94)
	# A defenseman with a stick, and one with a shoulder.
	pair[0].set_rating(KEY, 94)
	pair[0].set_rating("checking", 70)
	pair[1].set_rating(KEY, 70)
	pair[1].set_rating("checking", 94)
	# How a man plays is not part of his overall: one uses his stick, the other his body.
	pair[0].tendencies["physical"] = 25
	pair[1].tendencies["physical"] = 75
	# Whatever is left between them is made up with ratings that have nothing to do with any of this.
	for two: Array in [wingers, pair]:
		for i in 40:
			var low: Player = two[0] if two[0].overall() < two[1].overall() else two[1]
			if two[0].overall() == two[1].overall():
				break
			low.set_rating("shooting" if i % 2 == 0 else "passing", int(low.rating("shooting" if i % 2 == 0 else "passing")) + 1)
	var same_overall := wingers[0].overall() == wingers[1].overall() and pair[0].overall() == pair[1].overall()
	const COUNT := 480
	var results: Array = []
	results.resize(COUNT)
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(func(i: int) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = i * 13 + 7
		var other := league.teams[(i % 30) + (0 if i % 30 < 3 else 1)]
		results[i] = GameSim.play(team, other, league.rules, rng) if i % 2 == 0 else GameSim.play(other, team, league.rules, rng), COUNT, 6))
	var lines := {}
	for player: Player in wingers + pair:
		lines[player] = {}
		for result: GameResult in results:
			Player.add_totals(lines[player], result.box.get(player.id, {}))
	var per := func(player: Player, key: String) -> float: return float(lines[player].get(key, 0.0)) / COUNT * 82.0
	_check(same_overall, "two wingers and two defensemen of the same overall (%d and %d), on the same line and pair" % [wingers[0].overall(), pair[0].overall()])
	for i in 2:
		print("      the %s: %d dekes, %d won, %d carried in, %d giveaways, %d takeaways, %d hits, %d points in 82 games" % [["stickhandler", "other winger"][i], per.call(wingers[i], "dk"), per.call(wingers[i], "dkw"), per.call(wingers[i], "ent"), per.call(wingers[i], "give"), per.call(wingers[i], "take"),
			per.call(wingers[i], "hit"), per.call(wingers[i], "g") + per.call(wingers[i], "a")])
	_check(per.call(wingers[0], "dk") > per.call(wingers[1], "dk") * 1.4 and per.call(wingers[0], "dkw") > per.call(wingers[1], "dkw") * 2.0, "the stickhandler takes men on more often and beats far more of them")
	var loses := func(player: Player) -> float: return per.call(player, "give") / per.call(player, "ent") * 100.0
	_check(per.call(wingers[0], "ent") > per.call(wingers[1], "ent") * 1.3 and loses.call(wingers[0]) < loses.call(wingers[1]) * 0.75, "he carries the puck in far more often and gives it away less for it (%.0f giveaways for every 100 times he carries it in, the other %.0f)" % [loses.call(wingers[0]), loses.call(wingers[1])])
	_check(per.call(wingers[1], "hit") > per.call(wingers[0], "hit") * 1.5, "the other one hits more")
	for i in 2:
		print("      the defenseman with the %s: %d takeaways, %d of them with the stick, %d hits, %d blocks in 82 games" % [["stick", "shoulder"][i], per.call(pair[i], "take"), per.call(pair[i], "stl"), per.call(pair[i], "hit"), per.call(pair[i], "blk")])
	_check(per.call(pair[0], "take") > per.call(pair[1], "take") * 1.5 and per.call(pair[0], "stl") > per.call(pair[1], "stl") * 1.5, "the defenseman with the stick takes far more pucks away")
	_check(per.call(pair[1], "hit") > per.call(pair[0], "hit") * 1.5, "and the one with the shoulder hits far more")


# --- In the 3D match ---
