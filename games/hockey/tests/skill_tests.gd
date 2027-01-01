extends "res://tests/test_base.gd"
## Checks the eight main ratings and their parts (Skills), and the traits (SubSkills): old players are split without changing how good
## they are, everything is saved, loaded and shown, and each part does in a game what it says.
## Run: godot --headless --path . --script res://tests/skill_tests.gd    Add `-- data`, `screens`, `league`, or `one`, `two`, `three`, `four` for
## a quarter of the parts in games, or the names of single ones, such as `deking strength`.

const GAMES := 2400
## What a whole team at 90 instead of its own must do for its games: [part, what must go up, by how much at least]. "goals" is the goal
## difference. A minus before a name means it must go down.
const DOES := {
	"one": [["pass_vision", "goals", 0.1], ["shot_vision", "goals", 0.03], ["shot_decisions", "-give", 0.3], ["offensive_positioning", "", 0.0], ["offensive_stick", "", 0.0],
		["takeaways", "take", 0.0], ["defensive_stick", "goals", 0.02], ["defensive_pass_vision", "goals", 0.0]],
	"two": [["defensive_positioning", "goals", 0.1], ["gap_control", "rushes", 0.1], ["wrist_power", "goals", 0.0], ["wrist_accuracy", "goals", 0.05], ["slap_power", "goals", 0.0],
		["slap_accuracy", "goals", 0.0], ["quick_release", "-blocked", 0.3], ["pass_accuracy", "goals", 0.05]],
	"three": [["pass_power", "goals", 0.02], ["deking", "goals", 0.05], ["puck_control", "-give", 0.3], ["puck_protection", "pp", 0.0], ["edge_work", "goals", 0.05], ["strength", "goals", 0.05],
		["toughness", "goals", 0.0], ["balance", "goals", 0.0]],
	"four": [["checking_accuracy", "", 0.0], ["checking_power", "goals", 0.05], ["shot_blocking", "blocks", 1.5], ["stick_checking", "goals", 0.05], ["net_front_hands", "goals", 0.0]],
}


func _initialize() -> void:
	var parts := OS.get_cmdline_user_args()
	if parts.is_empty() or "data" in parts:
		_test_split()
		_test_old_saves()
		_test_setting()
		_test_files()
		_test_traits()
		_test_years()
		_test_durability()
	if parts.is_empty() or "screens" in parts:
		_test_screens()
		_test_grades()
	for part: String in DOES:
		for about: Array in DOES[part]:
			if parts.is_empty() or part in parts or about[0] in parts:
				_test_effect(about)
	if parts.is_empty() or "league" in parts:
		_test_averages()
	_finish()


func _skaters(leagues := 2) -> Array[Player]:
	var found: Array[Player] = []
	for league_seed in leagues:
		for team in _new_league(league_seed + 1).teams:
			found.append_array(team.roster.filter(func(player: Player) -> bool: return not player.is_goalie()))
	return found


func _test_split() -> void:
	var parts: Array = []
	for main: String in Skills.MAIN:
		parts.append_array(Skills.MAIN[main]["parts"])
	parts.append("faceoffs")
	parts.erase(Player.STAMINA)
	parts.erase(Skills.DISCIPLINE)
	var kept := Skills.PARTS.duplicate()
	parts.sort()
	kept.sort()
	_check(parts == kept and Skills.ABOUT.has_all(Skills.PARTS), "every rating that is kept is a part of one main rating, and has words")
	var skaters := _skaters()
	_check(skaters.all(func(player: Player) -> bool: return Skills.is_split(player) and player.ratings.size() == Skills.PARTS.size() and player.ratings.has_all(Skills.PARTS)), "every new skater has all %d of them and nothing else" % Skills.PARTS.size())
	var worst := 0.0
	var wide := 99.0
	for key: String in Skills.FALLBACK:
		var off := 0.0
		var square := 0.0
		for player in skaters:
			var edge := SkillEffects.edge(player, key)
			off += edge / skaters.size()
			square += edge * edge / skaters.size()
		worst = maxf(worst, absf(off))
		wide = minf(wide, sqrt(square) * 20.0)
	_check(worst < 0.09, "on average the parts are what their rating says (at most %.1f points off)" % (worst * 20.0))
	_check(wide > 4.0, "but every one of them sets players apart (by %.1f points or more)" % wide)


## A player with the ratings of before this.
func _old_player(position: String, id: int) -> Dictionary:
	var ratings := {"skating": 81, "shooting": 74, "passing": 88, "puck_handling": 85, "checking": 62, "defense": 67, "faceoffs": 71, "offensive_iq": 90, "defensive_iq": 70,
		"stick_checking": 73, "acceleration": 84, "wrist_power": 69, "slap_power": 60}
	for key: String in ratings:
		ratings[key] = clampi(int(ratings[key]) + (id * 7) % 23 - 14, 20, 99)
	return {"id": id, "first_name": "Old", "last_name": "Save%d" % id, "position": position, "age": 25, "potential": 90, "ratings": ratings, "skills": {"gap_control": 85, "puck_protection": 60, "shot_blocking": 70}}


func _test_old_saves() -> void:
	var same := true
	var again := true
	var clean := true
	for i in 200:
		var data := _old_player(["C", "LW", "RW", "D"][i % 4], i)
		var ratings: Dictionary = data["ratings"]
		var total := 0.0
		var weight := 0.0
		for key: String in Player.OLD_WEIGHTS[data["position"]]:
			total += float(ratings[key]) * float(Player.OLD_WEIGHTS[data["position"]][key])
			weight += float(Player.OLD_WEIGHTS[data["position"]][key])
		var one := Player.from_dict(data.duplicate(true))
		same = same and one.overall() == roundi(total / weight)
		again = again and one.ratings == Player.from_dict(data.duplicate(true)).ratings
		clean = clean and Skills.is_split(one) and SubSkills.TRAITS.has_all(one.skills.keys())
	_check(same, "players of old saves keep their overall when their ratings are split")
	_check(again, "and are split the same way every time")
	_check(clean, "nothing of the old ratings is left")
	var apart := {}
	for i in 40:
		var data := _old_player("C", 1)
		data["last_name"] = "Twin%d" % i
		apart[str(Player.from_dict(data).rating("deking"))] = true
	_check(apart.size() > 6, "players who were alike are no longer: %d different numbers for deking" % apart.size())
	var league := _new_league()
	var copy := League.from_dict(JSON.parse_string(JSON.stringify(league.to_dict())))
	var twice := League.from_dict(JSON.parse_string(JSON.stringify(copy.to_dict())))
	var kept := true
	for i in league.teams.size():
		for j in league.teams[i].roster.size():
			var player := league.teams[i].roster[j]
			for key: String in player.ratings:
				kept = kept and player.rating(key) == copy.teams[i].roster[j].rating(key)
			kept = kept and copy.teams[i].roster[j].ratings == twice.teams[i].roster[j].ratings and player.skills == copy.teams[i].roster[j].skills
	_check(kept, "ratings and traits are saved and loaded")
	var player := league.teams[0].roster[0]
	var row := World._to_row(player)
	_check(World._from_row(row).ratings == player.ratings, "also in the rest of the world")


func _test_setting() -> void:
	var player := Player.from_dict(_old_player("C", 3))
	player.set_rating("shooting", 80)
	_check(roundi(player.rating("shooting")) == 80 and player.rating("wrist_power") != player.rating("slap_power"), "setting a main rating moves its parts together")
	player.set_rating("playmaking", 99)
	_check(player.rating("deking") == 99.0 and player.rating("passing") == 99.0, "up to the most there is")
	var before := player.overall()
	player.set_rating(Skills.DURABILITY, 20)
	_check(player.overall() == before, "durability is not in the overall")
	var speed := player.rating(Player.STAMINA)
	player.set_rating("agility", 60)
	_check(player.rating("skating") < 80.0 and player.rating(Player.STAMINA) != speed and not player.ratings.has(Player.STAMINA), "stamina follows by itself")


func _test_files() -> void:
	var path := "user://test_skills_%d.csv" % OS.get_process_id()
	FileAccess.open(path, FileAccess.WRITE).store_string("team,name,position,age,overall,Shot Blocking,skill_net_front_hands,deking,durability\nHFX,Sam Rivers,C,24,80,91,yes,95,40\nHFX,Al Berg,D,30,75,,,,\n")
	var file := RosterFile.read(path)
	DirAccess.remove_absolute(path)
	var list: Array = file.squads[file.squads.keys()[0]]["players"]
	var sam: Dictionary = list[0]
	_check(file.problems.is_empty() and sam["skills"] == {"net_front_hands": "yes"} and int(sam["ratings"]["deking"]) == 95, "roster files can have parts and traits (%s)" % [file.problems])
	var made := []
	for entry: Dictionary in list:
		made.append(Player.from_dict(entry))
	_check(made[0].rating("shot_blocking") == 91.0 and made[0].rating("deking") == 95.0 and made[0].rating("durability") == 40.0 and absi(made[0].overall() - 80) <= 5,
		"what the file says is kept, and the rest is filled in (%d overall)" % made[0].overall())
	_check(made[1].overall() == 75, "someone with only an overall gets exactly that (%d)" % made[1].overall())
	var few := Player.new()
	few.position = "LW"
	few.ratings = {"shooting": 90, "playmaking": 70, "agility": 80, "physical": 60, "defending": 65, "offensive_iq": 85, "defensive_iq": 72, "faceoffs": 50}
	Skills.settle(few, "eight")
	_check(Skills.is_split(few) and absf(few.rating("shooting") - 90.0) < 4.0 and absf(few.rating("defending") - 65.0) < 4.0, "the eight main ratings are enough too")
	var league := _new_league()
	RosterFile.write_league(path, league)
	file = RosterFile.read(path)
	DirAccess.remove_absolute(path)
	var same := file.problems.is_empty()
	for team in league.teams:
		for i in team.roster.size():
			var read: Dictionary = file.squads[team.id]["players"][i]["ratings"]
			for key: String in team.roster[i].ratings:
				same = same and int(read.get(key, -1)) == int(team.roster[i].ratings[key])
	_check(same, "an exported roster brings every rating back %s" % [file.problems.slice(0, 2)])


func _test_traits() -> void:
	var skaters := _skaters()
	var forwards := skaters.filter(func(player: Player) -> bool: return player.position != "D")
	var having := forwards.filter(func(player: Player) -> bool: return SubSkills.has_trait(player, "net_front_hands"))
	var share := 100.0 * having.size() / forwards.size()
	var lean := 0.0
	for player: Player in having:
		lean += float(player.tendencies["net"]) / having.size()
	_check(share > 6.0 and share < 22.0 and lean > 58.0, "some forwards have net-front hands (%.0f%%), mostly those who play there (net tendency %.0f)" % [share, lean])
	_check(having.size() == skaters.filter(func(player: Player) -> bool: return SubSkills.has_trait(player, "net_front_hands")).size(), "and no defenseman")
	_check(PlayerRandomizer.problem({"skills": {"net_front_hands": "yes"}}) == "" and PlayerRandomizer.problem({"skills": {"net_front_hands": "maybe"}}) != "", "a league pack can set it, and is told about mistakes")


func _test_years() -> void:
	var skaters := _skaters(1).slice(0, 300)
	var young := {}
	var old := {}
	for player in skaters:
		var copy := Player.from_dict(player.to_dict())
		var twin := Player.from_dict(player.to_dict())
		for each: Player in [copy, twin]:
			each.age = 34
			for i in 3:
				each.age += 1
				Skills.change(each, -1.5, 1.0, true)
		if young.is_empty():
			_check(copy.ratings == twin.ratings, "a year changes the parts the same way every time")
		for key: String in ["skating", "takeaways", "strength"]:
			young[key] = float(young.get(key, 0.0)) + player.rating(key) / skaters.size()
			old[key] = float(old.get(key, 0.0)) + copy.rating(key) / skaters.size()
	_check(young["skating"] - old["skating"] > young["strength"] - old["strength"] + 1.0 and young["strength"] - old["strength"] > young["takeaways"] - old["takeaways"] + 0.5,
		"the legs go first, then the strength, and the head last (%.1f, %.1f, %.1f)" % [old["skating"] - young["skating"], old["strength"] - young["strength"], old["takeaways"] - young["takeaways"]])


func _test_durability() -> void:
	var player := _skaters(1)[0]
	var days := [0.0, 0.0]
	for i in 2:
		player.set_rating(Skills.DURABILITY, [45, 95][i])
		var luck := RandomNumberGenerator.new()
		luck.seed = 4
		for n in 2000:
			days[i] += float(Injuries.roll(player, luck)["days"]) / 2000.0
	_check(days[0] > days[1] * 1.4, "someone fragile is out longer for the same (%.0f and %.0f days)" % days)
	player.set_rating(Skills.DURABILITY, 45)
	var often := SkillEffects.hurts(player)
	player.set_rating(Skills.DURABILITY, 95)
	_check(often > SkillEffects.hurts(player) * 2.0, "and gets hurt more often")
	var goalie: Player = _new_league().teams[0].depth("G")[0]
	_check(goalie.ratings.has(Skills.DURABILITY), "goalies have it too")


func _test_grades() -> void:
	var league := _new_league()
	var class_of := league.draft.prospects
	_check(class_of.all(ProspectGrade.hides) and not league.teams.any(func(team: Team) -> bool: return team.everyone().any(ProspectGrade.hides)), "prospects have grades, and everyone with a team has numbers")
	var counts := {}
	var off := 0.0
	var off_after := 0
	for player in class_of:
		var first := ProspectGrade.index(player, ProspectGrade.OVERALL)
		counts[ProspectGrade.of(player).left(1)] = int(counts.get(ProspectGrade.of(player).left(1), 0)) + 1
		var cell: Dictionary = StatTable.overall(player)
		off_after += 1 if str(player.overall()) in str(cell["text"]) + str(cell["sort"] + 100) and cell["sort"] + 100 != ProspectGrade.level(player) else 0
		var before := player.scouted
		player.scouted = Scouting.FULL
		off += absf(first - ProspectGrade.index(player, ProspectGrade.OVERALL)) / class_of.size()
		var top := ProspectGrade.LOWEST_OF_BEST + (ProspectGrade.GOALIE_USUAL if player.is_goalie() else 0) - 3 * ProspectGrade.index(player, ProspectGrade.OVERALL)
		off_after += 0 if player.overall() >= top or ProspectGrade.index(player, ProspectGrade.OVERALL) == 12 else 1
		player.scouted = before
	_check(int(counts.get("A", 0)) >= 3 and int(counts.get("A", 0)) < class_of.size() / 5 and counts.size() >= 4, "a few get an A, and most something in the middle %s" % [counts])
	_check(off > 0.3 and off < 1.6 and off_after == 0, "without scouting a grade is off by %.1f steps, and it is right in the end" % off)
	var player := class_of[0]
	player.scouted = Scouting.FULL
	var box := VBoxContainer.new()
	box.theme = UiKit.make_theme()
	root.add_child(box)
	Attributes.build(box, player, Attributes.usual(league, player.position), 26, true, league, true)
	SenseRows.build(box, player, {}, 26)
	RatingDial.overall(box, player)
	var numbers := box.find_children("*", "Label", true, false).filter(func(label: Label) -> bool: return label.text.is_valid_int())
	_check(numbers.is_empty() and box.find_children("*", "Control", true, false).all(func(each: Control) -> bool: return RegEx.create_from_string("[0-9]").search(each.tooltip_text) == null), "his page has no number, also not in a tip")
	box.queue_free()
	player.drafted = {"year": 1, "round": 1, "number": 1, "team": "X"}
	_check(StatTable.overall(player) is int, "once he is drafted the numbers are there")


func _test_screens() -> void:
	var league := _new_league()
	var player: Player = league.teams[0].roster.filter(func(each: Player) -> bool: return not each.is_goalie())[0]
	player.set_rating("gap_control", 88)
	var box := VBoxContainer.new()
	box.theme = UiKit.make_theme()
	root.add_child(box)
	Attributes.build(box, player, Attributes.usual(league, player.position), 26, false, null, true)
	var words := box.find_children("*", "Label", true, false).map(func(label: Label) -> String: return label.text)
	_check(Skills.MAIN.keys().all(func(key: String) -> bool: return Player.rating_title(key) in words), "the player page shows the eight main ratings")
	_check(Skills.PARTS.all(func(key: String) -> bool: return Player.rating_title(key) in words) and "88" in words, "and all their parts")
	UiKit.clear(box)
	Attributes.build(box, league.draft.prospects[0], {}, 24, true, null, true)
	box.queue_free()
	var shown := {}
	for page: String in RosterTab.RATING_PAGES:
		for key: String in RosterTab.RATING_PAGES[page][1]:
			shown[key] = true
	_check(shown.has_all(Skills.PARTS + Skills.MAIN.keys() + Player.GOALIE_RATINGS + [Player.STAMINA]), "every rating has a place on the roster page")
	var goalies := RosterTab.RATING_PAGES.keys().filter(func(page: String) -> bool: return RosterTab.RATING_PAGES[page][1].size() > 8)
	_check(goalies.is_empty(), "and no page has too many of them %s" % [goalies])


# --- In games ---

## One team against itself, better at one thing. Returns averages per game: ours less theirs.
func _against_itself(key: String) -> Dictionary:
	var pairs: Array[Array] = []
	for i in 6:
		var league := _new_league(i + 1)
		var one := league.teams[i]
		one.backup_chance = 0.0
		var two := Team.from_dict(JSON.parse_string(JSON.stringify(one.to_dict())))
		two.id = "TWIN"
		two.backup_chance = 0.0
		for player in one.roster:
			var copy := Player.from_dict(player.to_dict())
			copy.id += 1000000
			two.roster.append(copy)
		for team: Team in [one, two]:
			for player in team.roster:
				player.form = 0.0
				if player.is_goalie():
					continue
				if key in Skills.PARTS:
					# Only this part. The rating it belongs to stays what it was, so that this is about the part alone.
					player.set_rating(key, clampi(roundi(SkillEffects._base(player, key)), 20, 99) if Skills.FALLBACK.has(key) else 70)
					if team == one:
						player.set_rating(key, mini(int(player.rating(key)) + 20, 99))
				elif player.position != "D":
					player.skills[key] = "yes" if team == one else "no"
		pairs.append([one, two, league.rules])
	var results: Array[Dictionary] = []
	results.resize(GAMES)
	var play := func(i: int) -> void:
		var pair: Array = pairs[i % 6]
		var us := (i / 6) % 2
		var luck := RandomNumberGenerator.new()
		luck.seed = 900 + i * 31
		var game := GameSim.play(pair[us], pair[1 - us], pair[2], luck)
		var counts := {"wins": float(game.goals[us] > game.goals[1 - us]), "goals": float(game.goals[us] - game.goals[1 - us])}
		for stat: String in ["rushes", "pp", "blocks", "hits"]:
			counts[stat] = float(game.team_stats[us][stat]) - float(game.team_stats[1 - us][stat])
		counts["blocked"] = -counts["blocks"]
		for stat: String in ["take", "give"]:
			counts[stat] = 0.0
			for player: Player in pair[0].roster + pair[1].roster:
				counts[stat] += float((game.box.get(player.id, {}) as Dictionary).get(stat, 0)) * (1.0 if player in pair[0].roster else -1.0)

		results[i] = counts
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(play, GAMES, 5))
	var means := {}
	for counts in results:
		for stat: String in counts:
			means[stat] = float(means.get(stat, 0.0)) + float(counts[stat]) / GAMES
	return means


func _test_effect(about: Array) -> void:
	var found := _against_itself(about[0])
	print("      %-22s %.1f%% wins, %+.2f goals, %+.2f blocks, %+.2f rushes, %+.2f power plays, %+.2f hits, %+.2f takeaways, %+.2f giveaways" % [about[0], found["wins"] * 100.0, found["goals"], found["blocks"], found["rushes"], found["pp"], found["hits"], found["take"], found["give"]])
	_check(found["wins"] < 0.66 and found["wins"] > 0.46, "%s: a whole team of them doesn't always win (%.0f%%)" % [about[0], found["wins"] * 100.0])
	if about[1] != "":
		var down := str(about[1]).begins_with("-")
		var value: float = found[str(about[1]).trim_prefix("-")] * (-1.0 if down else 1.0)
		_check(value > float(about[2]), "%s: %s by %.2f a game" % [about[0], ("fewer " if down else "more ") + {"take": "takeaways", "give": "giveaways", "pp": "power plays", "goals": "goals than the others"}.get(str(about[1]).trim_prefix("-"), str(about[1]).trim_prefix("-")), value])


## A league keeps its averages: the same games with the parts players have, and with every part the same as its rating.
func _test_averages() -> void:
	var with := _league_goals(false)
	var without := _league_goals(true)
	_check(absf(with - without) < 0.14, "a league scores as much as when nobody has strong and weak parts (%.2f and %.2f goals a team)" % [with, without])


func _league_goals(plain: bool) -> float:
	var league := _new_league(4)
	if plain:
		for team in league.teams:
			for player in team.roster:
				if player.is_goalie():
					continue
				var level := {}
				for group in Skills.OLD_GROUPS:
					level[group] = player.rating(group)
				for group: String in level:
					for key: String in Skills.GROUPS[group]:
						player.set_rating(key, clampi(roundi(level[group] + float((SkillEffects.USUAL[player.group()] as Dictionary).get(key, 0.0))), 20, 99))
				for key: String in ["edge_work", "balance", "toughness"]:
					player.set_rating(key, clampi(roundi(SkillEffects._base(player, key) + float((SkillEffects.USUAL[player.group()] as Dictionary).get(key, 0.0))), 20, 99))
	var goals: Array[int] = []
	goals.resize(GAMES)
	var play := func(i: int) -> void:
		var luck := RandomNumberGenerator.new()
		luck.seed = 77 + i * 13
		var other := (i + 1 + i / 32) % 32
		var game := GameSim.play(league.teams[i % 32], league.teams[other if other != i % 32 else (i + 1) % 32], league.rules, luck)
		goals[i] = int(game.goals[0]) + int(game.goals[1])
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(play, GAMES, 5))
	var sum := 0.0
	for each in goals:
		sum += each
	return sum / GAMES / 2.0
