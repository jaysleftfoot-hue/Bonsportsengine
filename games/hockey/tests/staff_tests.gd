extends "res://tests/test_base.gd"
## Checks the coaching staff, the skill tree and both kinds of scouts.
##   godot --headless --path . --script res://tests/staff_tests.gd
## Add "-- worth" to measure what skills and scouting are worth in standings points, or "-- years" to see how coaches grow.


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if "worth" in args:
		_worth(args)
	elif "scouts" in args:
		_scout_years()
	elif "years" in args:
		_years()
	else:
		if "save" in args:
			_test_save()
			_test_old()
			_finish()
			return
		if "old" in args:
			_test_old(args[-1] if args[-1].ends_with(".json") else "")
			_finish()
			return
		_test_tree()
		_test_staff()
		_test_promotion()
		_test_pro()
		_test_amateur()
		_test_scouts()
		_test_save()
		_test_old()
		_test_hiring()
		_test_mods()
	_finish()


func _with_user(league_seed := 1, place := 3) -> League:
	var league := _new_league(league_seed)
	Owner.hire(league, league.teams[place])
	return league


# --- The tree ---

func _test_tree() -> void:
	SkillTree.use(LeagueLoader.DEFAULT_PACK)
	var tree := SkillTree.of()
	_check(tree.problems.is_empty() and tree.kinds.size() == 8 and not SkillTree.effects().any(func(effect: String) -> bool: return effect in SkillTree.GONE), "the skill tree has nothing wrong with it %s" % [tree.problems])
	var all := tree._skills.size() * (BseCoachTree.PRICES[0] + BseCoachTree.PRICES[1] + BseCoachTree.PRICES[2])
	_check(all >= BseCoachTree.points_at(Staff.TOP_LEVEL) * 1.6, "nobody can learn everything (%d points in the tree, %d at the top)" % [all, BseCoachTree.points_at(Staff.TOP_LEVEL)])
	var coach := Coach.new()
	coach.name = "Test Coach"
	coach.xp = Staff.xp_for(4)
	_check(Staff.level(coach) == 4 and SkillTree.points(coach) == 8 and tree.level_of(coach.book) == 4, "a level is worth two points")
	_check(SkillTree.problem(coach, "sixteen_wins") != "" and not tree.open(coach.book, "spring"), "some kinds are closed at first")
	_check(SkillTree.learn(coach, "film_room") == "" and SkillTree.learn(coach, "film_room") == "", "the others can be learned")
	_check(SkillTree.points(coach) == 2 and is_equal_approx(SkillTree.gives(coach)["film"], float(SkillTree.skill("film_room")["gives"]["film"]) * 2.0), "points are spent and skills add up")
	coach.book["deeds"]["series"] = 3
	coach.xp = Staff.xp_for(12)
	_check(tree.open(coach.book, "spring") and SkillTree.learn(coach, "sixteen_wins") == "", "three playoff series open the spring coach")
	coach.xp = 0
	_check(SkillTree.points(coach) == 0 and SkillTree.learn(coach, "film_room") != "", "nothing can be learned without points")
	var given := {}
	for which: String in ["coach", "scout"]:
		for id: String in SkillTree.of(which)._skills:
			given.merge(SkillTree.skill(id, which)["gives"])
			if SkillTree.skill(id, which).get("words", "") == "" or SkillTree.text(id, 3, which).contains("+0 ") or SkillTree.text(id, 1, which).ends_with("+0%"):
				_check(false, "%s says nothing: %s" % [id, SkillTree.text(id, 1, which)])
	var costs := range(1, Staff.TOP_LEVEL).map(func(at: int) -> int: return Staff.xp_for(at + 1) - Staff.xp_for(at))
	var steady := true
	for i in range(1, costs.size()):
		steady = steady and costs[i] >= costs[i - 1]
	_check(steady and costs[24] >= costs[9] * 6, "levels are easy at first and hard from the average on (%d, %d, %d and %d for levels 2, 11, 26 and 50)" % [costs[0], costs[9], costs[24], costs[48]])
	coach.xp = Staff.xp_for(25)
	coach.tactics = 80
	coach.teaching = 70
	coach.motivation = 72
	var before := coach.rating("tactics")
	coach.xp = Staff.xp_for(35)
	_check(is_equal_approx(before, 80.0) and is_equal_approx(coach.rating("tactics"), 88.0), "a higher level makes him better at everything")
	coach.xp = 100_000_000
	coach.favorite = "teacher"
	SkillTree.spend_own(coach)
	_check(Staff.level(coach) == Staff.TOP_LEVEL and SkillTree.points(coach) < 10 and SkillTree.specialty(coach) == "teacher", "a coach left alone spends his points, most of all on his specialty")


# --- The staff ---

func _test_staff() -> void:
	var league := _with_user()
	_check(league.teams.all(func(team: Team) -> bool: return team.assistants.size() == 2), "every team has two assistants")
	var names := {}
	var levels: Array[int] = []
	for team in league.teams:
		for coach in Staff.of(team):
			names[coach.name] = true
			levels.append(Staff.level(coach))
	levels.sort()
	print("      levels %d to %d, middle %d" % [levels[0], levels[-1], levels[levels.size() / 2]])
	var heads := 0.0
	for team in league.teams:
		heads += float(Staff.level(team.coach)) / league.teams.size()
	_check(absf(heads - Staff.AVERAGE_LEVEL) < 3.0 and levels[-1] < Staff.TOP_LEVEL, "an average head coach is about level %d (%.1f)" % [Staff.AVERAGE_LEVEL, heads])
	_check(names.size() > league.teams.size() * 3 * 0.95, "they are different people")
	for effect in SkillTree.effects():
		if effect in Staff.OWN_ONLY:
			continue
		var total := 0.0
		for team in league.teams:
			total += Staff.effect(team, effect)
		if absf(total) > 0.001:
			_check(false, "%s doesn't come out even over the league" % effect)
	_check(true, "what staffs give comes out even over the league")
	var mine := league.user_team
	var free := SkillTree.points(mine.coach)
	_check(free >= 6 and free <= 16, "a new GM has a few points to spend (%d)" % free)
	var valid := true
	for id: String in mine.coach.skills:
		valid = valid and int(mine.coach.skills[id]) in [1, 2, 3] and SkillTree.of().is_open(mine.coach.book, SkillTree.of()._skills[id][1]["id"])
	_check(valid, "what is left still holds together")
	var assistant := mine.assistants[0]
	var before := SkillTree.spent(assistant)
	var known := mine.coach.skills.duplicate()
	Staff.reward(league, mine, 6000)
	_check(mine.coach.skills == known and SkillTree.points(mine.coach) > free, "the head coach waits for the GM to spend his points")
	_check(SkillTree.spent(assistant) > before, "assistants spend their own")
	league.coach_decides = true
	Staff.reward(league, mine, 9000)
	_check(mine.coach.skills != known and SkillTree.points(mine.coach) < 10, "unless the GM leaves it to him")
	var xp := mine.coach.xp
	league.sim_until(20)
	_check(mine.coach.xp > xp, "games give experience")
	# A skill does what it says.
	var player: Player = mine.roster.filter(func(one: Player) -> bool: return one.position == "C")[0]
	mine.coach.skills.erase("forward_school")
	Staff.refresh(league)
	var slow := Staff.learning(mine, player)
	mine.coach.skills["forward_school"] = 3
	Staff.refresh(league)
	_check(Staff.learning(mine, player) > slow, "skills change growth")
	league.rules["coach_impact"] = 0.0
	Staff.refresh(league)
	_check(mine.staff.is_empty() and Staff.edge(mine).kinds[0] == Vector4.ZERO, "the rule turns it off")


func _test_promotion() -> void:
	var league := _with_user(2)
	var taken_over := 0
	for team in league.teams:
		if team != league.user_team:
			team.coach.age = 80
	var helped := {}
	for team in league.teams:
		for coach in team.assistants:
			helped[coach] = true
	Coach.new_year(league)
	for team in league.teams:
		taken_over += 1 if helped.has(team.coach) else 0
	_check(taken_over > 5 and taken_over < 31, "assistants become head coaches (%d of 31)" % taken_over)
	var twice := {}
	var fine := true
	for team in league.teams:
		fine = fine and team.assistants.size() == 2 and team.coach != null
		for coach in Staff.of(team):
			fine = fine and not twice.has(coach) and coach.xp >= 0 and coach.name != ""
			twice[coach] = true
	_check(fine, "every job is filled by somebody of his own")


# --- Pro scouts ---

func _test_pro() -> void:
	var league := _with_user()
	var mine := league.user_team
	var other := league.teams[10]
	_check(ProScouting.share(mine, other) < 0.25 and is_equal_approx(ProScouting.share(other, mine), clampf(0.5 + Staff.effect(other, "film"), 0.5, 1.0)), "the user knows little at first, computer teams the usual")
	_check(ProScouting.plan(league, other, 200) == "" and ProScouting.plan(league, league.teams[11], 200) != "" and ProScouting.plan(league, mine, 50) != "", "points can be planned until there are none left")
	var guard := 0
	while league.day < 14:
		league.sim_day()
		guard += 1
	_check(ProScouting.share(mine, other) > 0.7, "a team on the board is known soon (%.2f)" % ProScouting.share(mine, other))
	league.pro_board.clear()
	var totals: Array[float] = []
	while league.day < 120:
		var next := league.next_fixture(mine)
		if next and next.day == league.day:
			totals.append(ProScouting.share(mine, next.away if next.home == mine else next.home))
		league.sim_day()
	var usual: float = totals.reduce(func(sum: float, one: float) -> float: return sum + one, 0.0) / totals.size()
	print("      without a plan the next opponent is known for %.2f" % usual)
	_check(usual > 0.35 and usual < 0.65, "scouts without a plan know the next opponent about as well as computer teams do")
	var star: Player = ProScouting.key_players(other, 30).filter(func(one: Player) -> bool: return not one.is_goalie())[0]
	league.pro_seen[other.id] = 0.0
	var few := Skills.MAIN.keys().filter(func(key: String) -> bool: return ProScouting.knows(league, star, key)).size()
	league.pro_seen[other.id] = ProScouting.FULL * 0.8
	_check(few > 1 and few < 8 and Skills.MAIN.keys().all(func(key: String) -> bool: return ProScouting.knows(league, star, key)), "ratings of opponents come in with the reports (%d known at first)" % few)
	_check(Skills.MAIN.keys().all(func(key: String) -> bool: return ProScouting.knows(league, mine.roster[0], key)), "the GM knows his own players")
	_check(ProScouting.areas(league, other).size() == ProScouting.AREAS.size(), "a team has strengths and weaknesses")
	# A coach can't stop what nobody has told him about.
	league.pro_known[other.id] = 0.0
	_check(Tactics.suggest(mine, other) == Tactics.suggest(mine), "without a report the coach plays his own game")
	var answered := 0
	for team in league.teams:
		answered += ProScouting.answers(team).size()
		for answer in ProScouting.answers(team):
			if not (Tactics.OPTIONS[answer["topic"]] as Dictionary).has(answer["choice"]):
				_check(false, "%s is not a choice" % [answer])
	_check(answered > 40, "there are ways to beat them (%d)" % answered)


# --- Amateur scouts ---

func _test_amateur() -> void:
	var league := _with_user()
	_check(league.scouts.size() == AmateurScouts.COUNT, "there are four amateur scouts")
	var speeds: Array[float] = []
	for player in league.draft.prospects:
		speeds.append(AmateurScouts.speed(league, player))
	var mean: float = speeds.reduce(func(sum: float, one: float) -> float: return sum + one, 0.0) / speeds.size()
	print("      reports come in at %.2f, from %.2f to %.2f" % [mean, speeds.min(), speeds.max()])
	var all := 0.0
	for league_seed in range(1, 40):
		league.rng.seed = league_seed
		league.scouts.clear()
		AmateurScouts.fill(league)
		for player in league.draft.prospects:
			all += AmateurScouts.speed(league, player) / league.draft.prospects.size() / 39.0
	_check(absf(all - 1.0) < 0.06, "usual scouts are as fast as before there were any (%.3f)" % all)
	for scout in league.scouts:
		scout.region = "canada"
		scout.skills.clear()
	var here: Player = league.draft.prospects.filter(func(one: Player) -> bool: return one.nationality == "CAN")[0]
	var away: Player = league.draft.prospects.filter(func(one: Player) -> bool: return one.nationality == "USA")[0]
	_check(AmateurScouts.speed(league, here) > AmateurScouts.speed(league, away) + 0.2, "scouts work where they are sent")
	_check(AmateurScouts.work_out(league, here) != "", "nobody comes for a workout before he is half scouted")
	here.scouted = Scouting.FULL
	var doubt := absf(Scouting.own_error(here))
	_check(AmateurScouts.work_out(league, here) == "" and absf(Scouting.own_error(here)) <= doubt and AmateurScouts.work_out(league, here) != "", "a workout takes doubt away, once")
	_check(AmateurScouts.workouts_left(league) == AmateurScouts.workouts(league) - 1, "there are only so many")
	for player in league.draft.prospects.slice(0, 40):
		if AmateurScouts.reminds_of(league, player) == null or AmateurScouts.ready_text(league, player) == "":
			_check(false, "%s has no full report" % player.full_name())
	_check(true, "every prospect reminds the scouts of someone")
	for nation: String in league.world.people.table:
		if nation in ["AUS", "JPN", "KOR"]:
			continue
		var found := AmateurScouts.REGIONS.values().any(func(region: Array) -> bool: return nation in region[1])
		if not found:
			_check(false, "nobody looks after %s" % nation)


func _test_scouts() -> void:
	SkillTree.use(LeagueLoader.DEFAULT_PACK)
	var tree := SkillTree.of("scout")
	_check(tree.problems.is_empty() and tree.kinds.size() == 7, "the scouts' tree has nothing wrong with it %s" % [tree.problems])
	var given := {}
	for id: String in tree._skills:
		given.merge(SkillTree.skill(id, "scout")["gives"])
	_check(SkillTree.effects("scout").all(func(effect: String) -> bool: return given.has(effect)), "every effect is in the tree")
	var league := _with_user(6)
	_check(int(league.rules["scouting_points"]) == 400, "400 points a week are for everyone")
	var free: Array = league.scouts.map(func(scout: Scout) -> int: return SkillTree.points(scout))
	var levels: Array = league.scouts.map(func(scout: Scout) -> int: return Staff.level(scout))
	_check(free.min() >= 6 and free.max() <= 16, "a new GM has a few points to spend on every scout %s, levels %s" % [free, levels])
	print("      %d points a week to begin with" % Scouting.points(league))
	_check(Scouting.points(league) >= 420 and Scouting.points(league) <= 620, "usual scouts bring some more (%d)" % Scouting.points(league))
	var one := league.scouts[0]
	for scout in league.scouts:
		scout.skills.clear()
		scout.book.merge({"nature": "perfect", "opened": []}, true)
		scout.xp = Staff.xp_for(15)
	var before := Scouting.points(league)
	_check(before == 460, "every level is worth a point (%d)" % before)
	_check(SkillTree.learn(one, "frequent_flyer") == "" and Scouting.points(league) == before + int(SkillTree.skill("frequent_flyer", "scout")["gives"]["points"]), "so are skills")
	_check(SkillTree.learn(one, "loud_voice") != "" and SkillTree.learn(one, "film_room") != "", "scouts have a tree of their own")
	one.region = "canada"
	for scout in league.scouts.slice(1):
		scout.region = "states"
	var here: Player = league.draft.prospects.filter(func(player: Player) -> bool: return player.nationality == "CAN" and player.group() == "F")[0]
	var was := [AmateurScouts.speed(league, here), AmateurScouts.certainty(league, here)]
	one.xp = Staff.xp_for(35)
	one.skills = {"forward_eye": 3, "good_notes": 3}
	_check(AmateurScouts.speed(league, here) > was[0] + 0.4 and AmateurScouts.certainty(league, here) > was[1] + 0.5, "a better scout is faster (%.2f, was %.2f) and surer (%.2f, was %.2f)" % [AmateurScouts.speed(league, here), was[0], AmateurScouts.certainty(league, here), was[1]])
	# How far off reports are with him and without him, from the first ones to the last.
	for part: float in [0.3, 0.6, 1.0]:
		var off := [0.0, 0.0]
		for player in league.draft.prospects:
			var kept := [player.scouted, player.sure]
			player.scouted = roundi(Scouting.FULL * part)
			for i in 2:
				player.sure = 0.0 if i == 0 else 0.6
				off[i] += absf(Scouting.own_error(player)) / league.draft.prospects.size()
			player.scouted = kept[0]
			player.sure = kept[1]
		_check(off[1] < off[0] - 0.2, "his reports are closer to the truth at %d%% (%.1f instead of %.1f off)" % [part * 100, off[1], off[0]])
	one.skills = {"good_notes": 2, "gut_feeling": 3}
	var gem: Player = null
	for player in league.draft.prospects:
		if player.nationality == "CAN" and player.verdict == "" and player.scout_error <= -Scouting.SURPRISE and player.potential >= float(league.talent[player.group()]) - Scouting.GOOD_ENOUGH and not Generational.is_one(player):
			gem = player
	if gem:
		var xp := one.xp
		gem.scouted = 290
		Scouting._study(league, gem, 20)
		_check(gem.verdict == "gem" and gem.scouted < Scouting.FULL and one.xp > xp, "he calls a gem early and learns from it")
	one.skills = {"local_rinks": 2, "bigger_binder": 3, "always_learning": 3, "open_door": 2, "house_calls": 3, "night_shift": 3, "breaks_tape": 3, "long_memory": 3}
	_check(Scouting.board_size(league) == Scouting.BOARD_SIZE + 3 and AmateurScouts.workouts(league) == AmateurScouts.WORKOUTS + 2 and ProScouting.points(league) == int(league.rules["pro_scouting_points"]) + roundi(3 * float(SkillTree.skill("night_shift", "scout")["gives"]["pro_points"]) + float(tree.perk(one.book)["gives"]["pro_points"])), "the board, workouts and pro scouting grow with skills")
	league.scouts_decide = false
	one.xp = Staff.xp_for(20) - 1
	one.skills = {}
	AmateurScouts.reward(league, one, 5)
	_check(Staff.level(one) == 20 and SkillTree.points(one) == 40 and str(league.news[-1]["text"]).contains(one.name), "a scout waits for the GM to spend his points")
	league.scouts_decide = true
	AmateurScouts.reward(league, one, 5000)
	_check(SkillTree.points(one) < 8, "unless the GM leaves it to him")
	var loaded := League.from_dict(JSON.parse_string(JSON.stringify(league.to_dict(), "", true, true)))
	var same := loaded.scouts_decide and loaded.scouts.size() == 4
	for i in 4:
		same = same and loaded.scouts[i].to_dict() == league.scouts[i].to_dict()
	_check(same and Scouting.points(loaded) == Scouting.points(league), "scouts and their skills are saved")
	var old: Dictionary = JSON.parse_string(JSON.stringify(league.to_dict(), "", true, true))
	old["scouts"] = [{"name": "Old Timer", "age": 50, "eye": 82, "home": "canada", "knack": "F", "region": "states"}]
	old["rules"]["scouting_points"] = 500
	old["teams"][3]["coach"]["skills"] = {"network": 3, "keen_eye": 2, "film_room": 1}
	loaded = League.from_dict(old)
	_check(loaded.scouts.size() == 4 and loaded.scouts[0].name == "Old Timer" and Staff.level(loaded.scouts[0]) == 21 and loaded.scouts[0].region == "states" and int(loaded.rules["scouting_points"]) == 400, "scouts of an older save get a level for their eye")
	_check(SkillTree.spent(loaded.user_team.coach) == BseCoachTree.PRICES[0], "and what the coach spent on scouting can be spent again")


func _test_save() -> void:
	var league := _with_user(3)
	ProScouting.plan(league, league.teams[7], 100)
	league.sim_until(9)
	var text := JSON.stringify(league.to_dict(), "", true, true)
	var again := League.from_dict(JSON.parse_string(text))
	# Loading turns whole numbers into floats here and there, which changes nothing.
	var second := JSON.stringify(again.to_dict(), "", true, true)
	_check(JSON.parse_string(second) == JSON.parse_string(text), "all of it is saved")
	var same := true
	for i in league.teams.size():
		same = same and _near(league.teams[i].staff, again.teams[i].staff)
	_check(same and ProScouting.share(again.user_team, again.teams[7]) == ProScouting.share(league.user_team, league.teams[7]), "and does the same after loading")
	var old: Dictionary = JSON.parse_string(text)
	for key: String in ["scouts", "workouts", "pro_board", "pro_known", "pro_seen", "coach_decides"]:
		old.erase(key)
	for team: Dictionary in old["teams"]:
		team.erase("assistants")
		for key: String in ["xp", "favorite", "skills"]:
			(team["coach"] as Dictionary).erase(key)
	var loaded := League.from_dict(old)
	_check(loaded.scouts.size() == 4 and loaded.teams.all(func(team: Team) -> bool: return team.assistants.size() == 2 and team.coach.xp >= 0) and loaded.user_team.reports != null, "a league from before gets a staff and scouts")
	loaded.sim_until(loaded.day + 3)


## A league saved before there were kinds of coaches: what everybody had learned, at one point a level, is carried over.
## "-- old file.json" does it with a whole save.
func _test_old(path := "") -> void:
	var saved: Dictionary
	if path != "":
		saved = JSON.parse_string(FileAccess.get_file_as_string(path))
	else:
		saved = JSON.parse_string(JSON.stringify(_with_user(3).to_dict(), "", true, true))
		var dice := RandomNumberGenerator.new()
		dice.seed = 5
		saved.erase("coach_market")
		var shapes: Array = [{"own_end": 3, "penalty_kill": 3, "puck_hunters": 3, "lockdown": 1}, {"pep_talk": 3, "road_warriors": 2}, {"breakaway": 2}, {"forward_school": 3, "defense_school": 1, "film_room": 1}]
		for team: Dictionary in saved["teams"]:
			for entry: Dictionary in [team["coach"]] + team["assistants"]:
				_make_old(entry, shapes[dice.randi() % shapes.size()], "defense")
		for entry: Dictionary in saved["scouts"]:
			_make_old(entry, {"good_notes": 3, "gut_feeling": 1, "frequent_flyer": 1}, "eye")
	var before := {}
	var people: Array = saved["scouts"].duplicate()
	for team: Dictionary in saved["teams"]:
		people.append_array([team["coach"]] + team["assistants"])
	for entry: Dictionary in people:
		before[entry["name"]] = entry
	var league := League.from_dict(saved.duplicate(true))
	var now := []
	now.append_array(league.scouts)
	for team in league.teams:
		now.append_array(Staff.of(team))
	var levels := true
	var kept := true
	var fair := 0.0
	var worst := 0.0
	var over := 0
	for who: Learner in now:
		var old: Dictionary = before[who.name]
		levels = levels and who.xp == int(old["xp"]) and who.favorite == old["favorite"]
		for id: String in old["skills"]:
			kept = kept and int(who.skills.get(id, 0)) >= 1
		var part := minf(float(SkillTree.old_spent(old["skills"])) / Staff.level(who), 1.0)
		var off := part - float(SkillTree.spent(who)) / BseCoachTree.points_at(Staff.level(who))
		fair += off / now.size()
		worst = maxf(worst, absf(off) * BseCoachTree.points_at(Staff.level(who)))
		over += 1 if SkillTree.of(who.tree()).points(who.book) < 0 else 0
		if not who.old_skills.is_empty():
			kept = false
	_check(levels and now.size() == people.size(), "everybody of an older save keeps his level and his kind (%d people)" % now.size())
	_check(kept, "and knows something of every skill he had")
	_check(over == 0 and absf(fair) < 0.05 and worst <= 6.0, "and has spent the same share of his points, within one step (%.3f, at most %.0f points)" % [fair, worst])
	_check(league.teams.all(func(team: Team) -> bool: return team.assistants.size() == 2 and int(team.assistants[0].book["seat"]) == 1 and int(team.assistants[1].book["seat"]) == 2), "assistants get a job each")
	var again := League.from_dict(JSON.parse_string(JSON.stringify(league.to_dict(), "", true, true)))
	var same := true
	for i in league.teams.size():
		for k in 3:
			same = same and Staff.of(league.teams[i])[k].to_dict() == Staff.of(again.teams[i])[k].to_dict()
	for i in league.scouts.size():
		same = same and league.scouts[i].to_dict() == again.scouts[i].to_dict()
	_check(same, "and nothing changes when it is saved again")
	if path != "":
		_play_until(league, league.year + 1, League.PRESEASON)
		_check(league.teams.all(func(team: Team) -> bool: return Staff.of(team).size() == 3), "the league goes on for a year")


func _make_old(entry: Dictionary, skills: Dictionary, favorite: String) -> void:
	for key: String in ["tree", "face", "second", "nature", "talent", "seat", "opened", "deeds", "lost", "restarted", "years", "won", "beaten"]:
		entry.erase(key)
	entry["favorite"] = favorite
	entry["skills"] = {}
	# As much of it as his level pays for.
	for id: String in skills:
		entry["skills"][id] = skills[id]
		if SkillTree.old_spent(entry["skills"]) > Staff.level_at(int(entry["xp"])):
			entry["skills"].erase(id)


func _test_hiring() -> void:
	var league := _with_user(4)
	var mine := league.user_team
	_check(Staff.for_hire(league, 1).size() == Staff.FOR_HIRE and Staff.for_hire(league, 2).size() == Staff.FOR_HIRE, "there are assistants to hire for both jobs")
	var can := Staff.for_hire(league, 1).filter(func(one: Coach) -> bool: return Staff.refuses(league, 1, one) == "")
	_check(not can.is_empty() and can.size() < Staff.FOR_HIRE * 2, "the money is enough for some of them (%d)" % can.size())
	var old := mine.assistants[0]
	_check(Staff.hire(league, 1, can[0]) == "" and mine.assistants[0] == can[0] and mine.assistants.size() == 2 and old in league.coach_market, "one is hired, and the old one looks for a job")
	_check(Staff.hire(league, 1, old) == "" and mine.assistants[0] == old, "he can come back")
	can[0].xp = Staff.xp_for(49)
	_check(Staff.hire(league, 1, can[0]) != "", "the best are too expensive")
	league.sim_until(league.day + 3)
	league.phase = League.SEASON
	_check(Staff.hire(league, 2, Staff.for_hire(league, 2)[0]) == Staff.CLOSED, "nobody changes jobs during the season")


## Packs with a file from before there were kinds still work.
func _test_mods() -> void:
	var wrong: Array[String] = []
	var made := BseCoachTree.make(JSON.parse_string(FileAccess.get_file_as_string("res://leagues/default/coach_skills.json")), SkillTree._from_branches({"zamboni": {"title": "Zamboni man", "skills": [
		{"id": "fresh_ice", "title": "Fresh ice", "costs": [1, 1, 2], "gives": {"fresh": 0.1}, "text": "The day after a game costs {n} less energy."}]}}, "x", wrong))
	var one := made.skill("fresh_ice")
	_check(wrong.is_empty() and made.kinds.size() == 9 and one["words"] == "The day after a game costs less energy" and is_equal_approx(one["gives"]["fresh"], 0.15), "a branch of an older pack becomes a kind %s" % [one])


func _near(a: Dictionary, b: Dictionary) -> bool:
	for key: String in a:
		if absf(float(a[key]) - float(b.get(key, 99.0))) > 0.00001:
			return false
	return a.size() == b.size()


# --- Measuring ---

## What one thing is worth to a team, in standings points a season. Every try is a run of its own, so they can go side by side:
## "-- worth 12000 offense" for a head coach who knows a whole branch, or "known 1" for full reports. "usual" is the yardstick.
func _worth(args: PackedStringArray) -> void:
	var games := args[1].to_int()
	var what := args[2]
	var league := _with_user(4)
	var mine := league.user_team
	SkillTree.use(league.pack)
	for coach in Staff.of(mine):
		coach.skills.clear()
	if SkillTree.branches().has(what):
		for entry: Dictionary in SkillTree.branches()[what]["skills"]:
			mine.coach.skills[entry["id"]] = BseCoachTree.STEPS
	Staff.refresh(league)
	for team in league.teams:
		league.pro_known[team.id] = (args[3].to_float() if what == "known" else 0.5) * ProScouting.FULL
	var others := league.teams.filter(func(team: Team) -> bool: return team != mine)
	var points: Array[int] = []
	points.resize(games)
	var play := func(i: int) -> void:
		var other: Team = others[i % others.size()]
		var home := i % 2 == 0
		var dice := RandomNumberGenerator.new()
		dice.seed = i
		var rest: Array[int] = [1 + i / 2 % 2, 1 + i / 4 % 2]
		var result := GameSim.play(mine if home else other, other if home else mine, league.rules, dice, false, rest)
		points[i] = 2 if (result.winner() == 0) == home else (0 if result.decided_in == "REG" else 1)
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(play, games, 3))
	var total := 0.0
	for one in points:
		total += one
	print("WORTH %s %s: %.1f points a season" % [what, args[3] if args.size() > 3 else "", total * 82.0 / games])


## How fast scouts get better, and what they bring. "-- scouts" shows it.
func _scout_years() -> void:
	var league := _with_user(5)
	league.scouts_decide = true
	for year in 10:
		print("%d: levels %s, %d points, %d pro points, sure %.2f" % [league.year, league.scouts.map(func(scout: Scout) -> int: return Staff.level(scout)), Scouting.points(league), ProScouting.points(league), league.draft.prospects.reduce(func(sum: float, player: Player) -> float: return sum + AmateurScouts.certainty(league, player) / league.draft.prospects.size(), 0.0) if league.draft else 0.0])
		_play_until(league, league.year + 1, League.PRESEASON)


func _years() -> void:
	var league := _new_league(5)
	Owner.hire(league, league.teams[4])
	for year in 16:
		var levels: Array = []
		var heads: Array = []
		for team in league.teams:
			for coach in Staff.of(team):
				(heads if coach == team.coach else levels).append(Staff.level(coach))
		levels.sort()
		heads.sort()
		var spread: Array = league.teams.map(func(team: Team) -> float: return Staff.effect(team, "attack") + Staff.effect(team, "defense") + Staff.effect(team, "lift") * 2.0)
		print("%d: head coaches %d-%d, middle %d; assistants %d-%d, middle %d; the GM's coach %d with %d points; edges %.2f to %.2f" % [league.year, heads[0], heads[-1], heads[16], levels[0], levels[-1], levels[32], Staff.level(league.user_team.coach), SkillTree.points(league.user_team.coach), spread.min(), spread.max()])
		_play_until(league, league.year + 1, League.PRESEASON)
