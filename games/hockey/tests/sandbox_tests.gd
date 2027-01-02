extends "res://tests/test_base.gd"
## Sandbox mode: a league without it has no trace of it, once it is on it stays on, every field does what it says, quick moves
## can be taken back to the last detail, and the league still runs after all of it.
## Start: --headless --script res://tests/sandbox_tests.gd, with "-- page" for only the page itself

## Fields whose value may come out a little different than asked, or that ask for more than one thing at once.
const LOOSE: Array[String] = ["Overall", "All of it", "True potential", "Position", "Team", "Place", "Number", "Letter on his jersey"]


func _initialize() -> void:
	if "page" in OS.get_cmdline_user_args():
		await _test_page()
		_finish()
		return
	_test_switch()
	_test_looking()
	_test_fields()
	_test_ratings()
	_test_positions()
	_test_hidden()
	_test_coaches()
	_test_teams()
	_test_moves()
	await _test_page()
	_test_season()
	_finish()


func _sandbox(league_seed := 5) -> League:
	var league := _new_league(league_seed)
	league.sandbox = true
	Owner.hire(league, league.teams[0])
	return league


func _test_switch() -> void:
	var league := _new_league(5)
	Owner.hire(league, league.teams[0])
	_check(not league.sandbox and not _copy(league).sandbox, "a league is a normal one unless somebody asks for it, also after loading")
	var old: Dictionary = JSON.parse_string(JSON.stringify(league.to_dict()))
	old.erase("sandbox")
	old.erase("any_trade")
	_check(not League.from_dict(old).sandbox, "a save from before sandbox mode loads as a normal league")
	var office := HubScreen.new()
	office.league = league
	_check(not "Sandbox" in _titles(office._screens()), "a normal league has no Sandbox screen")
	league.any_trade = true
	var offer := _bad_offer(league)
	_check(not Trades.answer(league, offer, offer.teams[1])["accepted"], "trades are judged as always without sandbox mode")
	league.any_trade = false
	league.sandbox = true
	league.sandbox = false
	_check(league.sandbox, "once it is on it can't be turned off")
	_check(_copy(league).sandbox, "it is still on after saving and loading")
	_check("Sandbox" in _titles(office._screens()), "a sandbox league has the screen")
	_check(not Trades.answer(league, offer, offer.teams[1])["accepted"], "trades are still judged until the user asks for more")
	league.any_trade = true
	_check(Trades.answer(league, offer, offer.teams[1])["accepted"] and _copy(league).any_trade, "then every trade is accepted")
	office.free()


func _titles(screens: Dictionary) -> Array:
	var all: Array = []
	for group: String in screens:
		all.append_array(screens[group].keys())
	return all


## The user's worst player for the best one of another team.
func _bad_offer(league: League) -> TradeOffer:
	var offer := TradeOffer.new(league.user_team, league.teams[1])
	var mine := league.user_team.everyone()
	var theirs := league.teams[1].everyone()
	mine.sort_custom(func(a: Player, b: Player) -> bool: return a.overall() < b.overall())
	theirs.sort_custom(func(a: Player, b: Player) -> bool: return a.overall() > b.overall())
	offer.assets[0].append(mine[0])
	offer.assets[1].append(theirs[0])
	return offer


## Everything in every list can be opened, and that alone changes no rating and no contract.
func _test_looking() -> void:
	var league := _sandbox()
	var before := _ratings_of(league)
	var opened := 0
	for kind: Array in Sandbox.KINDS:
		if kind[0] == "move":
			continue
		for group: Array in Sandbox.groups(league, kind[0]) if kind[2] else [["", ""]]:
			for row: Array in Sandbox.things(league, kind[0], group[0]):
				Sandbox.title(league, kind[0], row[0])
				for sheet: Array in Sandbox.sheets(league, kind[0], row[0]):
					for field: Dictionary in sheet[1]:
						if field.has("now"):
							field["now"].call()
							opened += 1
	_check(opened > 10000, "all %d fields can be read" % opened)
	_check(_ratings_of(league) == before, "looking at them changes no rating, potential, salary or team")


func _ratings_of(league: League) -> Dictionary:
	var all := {}
	for team in league.teams:
		for player in team.everyone():
			all[player.id] = [player.ratings.duplicate(), player.overall(), player.rating("stamina"), player.potential, player.salary, team.id, player.personality.duplicate(), player.tendencies.duplicate(), player.skills.duplicate()]
	for player in league.free_agents:
		all[player.id] = [player.ratings.duplicate(), player.overall(), player.rating("stamina"), player.potential, player.salary, "", player.personality.duplicate()]
	return all


## Every field takes another value, shows it, and takes the old one back.
func _test_fields() -> void:
	var league := _sandbox()
	var wrong := {}
	var tried := 0
	var people: Array = []
	for team in [league.user_team, league.teams[3]]:
		for position in ["C", "W", "D", "G"]:
			for player in team.everyone():
				if position == player.position or position == "W" and player.position in ["LW", "RW"]:
					people.append(["players", player])
					break
	SandboxMoves.move(league, league.teams[5].roster[0], SandboxMoves.FREE)
	people.append(["players", league.free_agents[0]])
	for coach in Staff.of(league.user_team) + Staff.of(league.teams[3]):
		people.append(["staff", coach])
	people.append(["staff", league.scouts[0]])
	people.append(["teams", league.teams[3]])
	people.append(["teams", league.user_team])
	people.append(["league", league])
	for one: Array in people:
		for sheet: Array in Sandbox.sheets(league, one[0], one[1]):
			for field: Dictionary in sheet[1]:
				if field["kind"] in ["heading", "action"]:
					continue
				var was: Variant = field["now"].call()
				var next: Variant = _another(field, was)
				if next == null:
					continue
				tried += 1
				var said: String = field["put"].call(next)
				var place := "%s: %s: %s" % [one[0], sheet[0], field["name"]]
				if not field["name"] in LOOSE:
					if said != "" or not _same(field["now"].call(), next):
						wrong["%s, %s became %s (%s)" % [place, next, field["now"].call(), said]] = true
				field["put"].call(was)
				if not _same(field["now"].call(), was):
					wrong["%s, back to %s became %s" % [place, was, field["now"].call()]] = true
	for text: String in wrong:
		print("      ", text)
	_check(tried > 1000 and wrong.is_empty(), "%d fields take a new value and the old one again" % tried)
	_check(_all_well(league) == "", "every team can still play " + _all_well(league))


func _another(field: Dictionary, was: Variant) -> Variant:
	match field["kind"]:
		"number":
			var step := float(field["step"])
			var next := float(was) + step * 3.0
			if next > float(field["most"]):
				next = float(was) - step * 3.0
			return clampf(next, field["least"], field["most"])
		"words":
			return "Somebody"
		"color":
			return Color("2e7d32")
	for option: Array in field["options"]:
		if option[0] != was:
			return option[0]
	return null


func _same(a: Variant, b: Variant) -> bool:
	return absf(float(a) - float(b)) < 0.011 if (a is float or a is int) and (b is float or b is int) else a == b


func _test_ratings() -> void:
	var league := _sandbox()
	var wrong := 0
	for player: Player in [league.user_team.roster[0], league.user_team.depth("D")[2], league.user_team.depth("G")[0]]:
		for wanted: int in [95, 40, 77]:
			Sandbox.set_overall(league, player, wanted)
			var all_legal := player.ratings.values().all(func(value: Variant) -> bool: return int(value) >= Skills.LOWEST and int(value) <= Skills.HIGHEST)
			if player.overall() != wanted or not all_legal or player.potential < wanted:
				wrong += 1
				print("      %s %d became %d" % [player.position, wanted, player.overall()])
	_check(wrong == 0, "a player can be made exactly as good as wanted, and his potential is never below that")
	var skater := league.user_team.depth("C")[1]
	var legs := skater.rating("stamina")
	for sheet: Array in Sandbox.sheets(league, "players", skater):
		for field: Dictionary in sheet[1]:
			if field["name"] in ["Last name", "Age"]:
				field["put"].call("Otherman" if field["name"] == "Last name" else 33.0)
	_check(skater.last_name == "Otherman" and skater.age == 33 and skater.rating("stamina") == legs, "another name and another age leave his stamina alone")
	var again := _copy(league)
	var him := again.user_team.everyone().filter(func(one: Player) -> bool: return one.id == skater.id)[0] as Player
	_check(him.last_name == "Otherman" and him.overall() == skater.overall() and him.rating("stamina") == legs, "and it is all still so after saving and loading")


func _test_positions() -> void:
	var league := _sandbox()
	var skater := league.user_team.depth("LW")[0]
	var ratings := skater.ratings.duplicate()
	var level := skater.overall()
	Sandbox.new_place(league, skater, "RD")
	_check(skater.ratings == ratings and Positions.natural(skater) == "RD" and skater.position == "D", "a skater keeps his ratings at another position")
	var on_defense := skater.overall()
	Sandbox.new_place(league, skater, "G")
	_check(skater.is_goalie() and skater.overall() == on_defense, "a skater can become a goalie who is just as good")
	_check(Player.GOALIE_RATINGS.all(func(key: String) -> bool: return skater.ratings.has(key)), "with the ratings of one")
	_check(_all_well(league) == "", "and his team is still complete " + _all_well(league))
	Sandbox.new_place(league, skater, "LW")
	_check(skater.ratings == ratings and skater.overall() == level, "and gets his own ratings back when he returns")
	var loaded := _copy(league)
	_check(loaded.user_team.everyone().size() == league.user_team.everyone().size(), "and the league loads")


## What nobody is shown can be given, changed and taken away.
func _test_hidden() -> void:
	var league := _sandbox()
	var player: Player = league.user_team.depth("C")[0]
	var names := {}
	for sheet: Array in Sandbox.sheets(league, "players", player):
		if sheet[0] == "Hidden":
			for field: Dictionary in sheet[1]:
				names[field["name"]] = field
	_check(names.has("True potential") and names.has("Scouts see too much") and names.has("What he is called") and names.has("Kind of person"), "the Hidden tab has potential, scouting and character")
	_check(Personality.TRAITS.all(func(key: String) -> bool: return names.has(Sandbox.CHARACTER[key])), "and every trait of his character")
	for key in SubSkills.keys_for(player.position):
		var field: Dictionary = names[SubSkills.TRAITS[key]["title"]]
		field["put"].call(true)
		var has := SubSkills.has_trait(player, key)
		field["put"].call(false)
		_check(has and not SubSkills.has_trait(player, key), "the trait %s can be given and taken away" % SubSkills.TRAITS[key]["title"])
	var wrong: Array = []
	for type: String in Personality.texts(league)["types"]:
		Sandbox.become(league, player, type)
		if Personality.type_of(league, player.personality) != type:
			wrong.append("%s became %s" % [type, Personality.type_of(league, player.personality)])
	_check(wrong.is_empty(), "he can become every kind of person " + ", ".join(wrong))
	names["What he is called"]["put"].call(Generational.VERDICT)
	names["True potential"]["put"].call(99.0)
	var again := _copy(league)
	var him := again.user_team.everyone().filter(func(one: Player) -> bool: return one.id == player.id)[0] as Player
	_check(him.verdict == Generational.VERDICT and him.potential == 99 and him.personality == player.personality and him.skills == player.skills, "hidden changes are saved with the league")


func _test_coaches() -> void:
	var league := _sandbox()
	var coach := league.user_team.coach
	Sandbox.set_level(league, coach, 50)
	_check(Staff.level(coach) == 50, "a coach gets to level 50")
	var tree := SkillTree.of("coach")
	for kind: Dictionary in tree.kinds:
		for skill: Dictionary in kind["skills"]:
			Sandbox.teach(coach, kind["id"], skill["id"], BseCoachTree.STEPS)
	_check(SkillTree.points(coach) >= 0 and tree.kinds.all(func(kind: Dictionary) -> bool: return kind["skills"].all(func(skill: Dictionary) -> bool: return BseCoachTree.step_of(coach.book, skill["id"]) == BseCoachTree.STEPS)), "and can know everything")
	Sandbox.set_level(league, coach, 1)
	_check(Staff.level(coach) == 1 and SkillTree.points(coach) == 0 and not coach.skills.is_empty(), "and back to level 1 without losing what he knows")
	var again := _copy(league)
	_check(Staff.level(again.user_team.coach) == 1 and again.user_team.coach.skills == coach.skills, "a changed coach is saved")


func _test_teams() -> void:
	var league := _sandbox()
	var team := league.teams[4]
	var before := team.everyone().size()
	for slot in Positions.SLOTS:
		var player := SandboxMoves.add(league, team, slot)
		if Positions.natural(player) != slot:
			_check(false, "a new %s plays there" % slot)
	_check(team.everyone().size() == before + Positions.SLOTS.size() and _all_well(league) == "", "a new player at every position " + _all_well(league))
	for player in team.everyone():
		player.injury = Injuries.KINDS[0]
		player.injury_days = 20
	Sandbox.heal(league, team.everyone())
	_check(team.everyone().all(func(player: Player) -> bool: return player.injury_days == 0 and player.injury == ""), "everybody can be healed")
	for goalie in team.everyone().filter(func(player: Player) -> bool: return player.is_goalie()):
		SandboxMoves.remove(league, goalie)
	_check(_all_well(league) == "", "a team without goalies finds new ones " + _all_well(league))
	var old := league.user_team
	Sandbox.take_over(league, team)
	_check(league.user_team == team and league.user_team != old and _all_well(league) == "", "the user can take over another team")
	_check(_copy(league).user_team.id == team.id, "and still has it after loading")


func _test_moves() -> void:
	var league := _sandbox()
	var one := league.user_team
	var two := league.teams[7]
	var was := _whole(league)
	var left := [one.roster[0], one.roster[3]]
	var right := [two.roster[1]]
	var news := league.news.size()
	SandboxMoves.quick(league, left, one.id, right, two.id)
	_check(left.all(func(player: Player) -> bool: return two.has_player(player) and not one.has_player(player)) and one.has_player(right[0]), "players change teams both ways at once")
	_check(_all_well(league) == "", "nobody is on two teams and everybody can play " + _all_well(league))
	_check(league.news.size() > news or league.news.size() == League.NEWS_LIMIT, "it is in the news")
	SandboxMoves.take_back(league)
	_check(_whole(league) == was, "taking it back gives exactly the same league")
	# A whole team to the free agents and a star from there, again and again.
	for turn in 3:
		SandboxMoves.quick(league, two.everyone(), two.id, league.free_agents.slice(turn, turn + 1), SandboxMoves.FREE)
		if _all_well(league) != "":
			_check(false, "a team that lost everybody can play " + _all_well(league))
	_check(two.everyone().size() >= Rosters.MINIMUM.values().reduce(func(sum: int, one: int) -> int: return sum + one, 0), "a team that lost everybody three times still has a lineup")
	for turn in 3:
		SandboxMoves.take_back(league)
	_check(_whole(league) == was, "and all three moves are taken back exactly")
	_check(SandboxMoves.take_back(league) == "There is nothing to take back.", "then there is nothing more to take back")
	# The league went on in between.
	var star: Player = two.roster[0]
	SandboxMoves.move(league, star, one.id)
	_play_until(league, league.year, League.SEASON)
	league.sim_until(league.day + 6)
	SandboxMoves.take_back(league)
	_check(two.has_player(star) and not one.has_player(star) and _all_well(league) == "", "a move from last week can be taken back too " + _all_well(league))
	_check(_all_well(_copy(league)) == "", "and the league loads")


func _whole(league: League) -> String:
	return JSON.stringify(league.to_dict())


## What is wrong with the teams of the league, or "".
func _all_well(league: League) -> String:
	var seen := {}
	for team in league.teams:
		for player in team.everyone():
			if seen.has(player.id):
				return "%s is on two teams" % player.full_name()
			seen[player.id] = true
			if player.contract_years < 1 or player.salary <= 0:
				return "%s has no contract" % player.full_name()
		if team.roster.size() > Rosters.active_limit(league):
			return "the %s have %d active players" % [team.name, team.roster.size()]
		for position: String in Rosters.MINIMUM:
			if team.depth(position).size() < int(Rosters.MINIMUM[position]):
				return "the %s have %d at %s" % [team.name, team.depth(position).size(), position]
		if not team.captain in team.everyone().map(func(player: Player) -> int: return player.id):
			return "the %s have no captain" % team.name
		var numbers := {}
		for player in team.everyone():
			numbers[player.number] = true
		if numbers.size() < team.everyone().size():
			return "two of the %s wear the same number" % team.name
	for player in league.free_agents:
		if seen.has(player.id):
			return "%s is a free agent with a team" % player.full_name()
		seen[player.id] = true
	return ""


## The page in the office: changes stay on it, a deleted player goes, and the office is built anew for other colors.
func _test_page() -> void:
	await process_frame
	root.size = Vector2i(1280, 720)
	var league := _sandbox()
	SandboxTab.show_first(league, "players", league.user_team.id, league.user_team.roster[0], 0)
	var office := HubScreen.new()
	office.league = league
	office.first_tab = "Sandbox"
	office.theme = UiKit.make_theme(league.user_team)
	root.add_child(office)
	office.size = Vector2(1280, 720)
	var built := [0]
	office.team_changed.connect(func() -> void: built[0] += 1)
	for i in 6:
		await process_frame
	var tab := office._tabs["Sandbox"] as SandboxTab
	var board := tab._board
	_check(board != null and not board._rows.is_empty(), "the page opens with the user's team")
	if board == null:
		return
	var player: Player = league.user_team.roster[0]
	board._put(_field(league, "players", player, "Last name"), "Pageman")
	for i in 4:
		await process_frame
	_check(player.last_name == "Pageman" and is_same(tab._board, board), "a change counts at once and leaves the page where it is")
	board.changed.emit((_field(league, "players", player, "Take him out of the league")["put"] as Callable).call())
	for i in 4:
		await process_frame
	_check(not Sandbox.is_here(league, player) and not is_same(tab._board.at.get("thing"), player) and _all_well(league) == "", "a deleted player is gone from the page and the league")
	for kind: Array in tab._board.kinds:
		SandboxTab.show_first(league, kind[0])
		tab.refresh()
		for i in 3:
			await process_frame
	_check(tab._board.get_child_count() > 3, "every part of the page opens")
	SandboxTab.show_first(league, "teams", "", league.user_team)
	tab.refresh()
	for i in 3:
		await process_frame
	tab._board._put(_field(league, "teams", league.user_team, "First color"), Color("7b1fa2"))
	for i in 3:
		await process_frame
	_check(built[0] == 1 and HubScreen.next_tab == "Sandbox", "new colors for the user's team build the office anew, on the same page")
	HubScreen.next_tab = ""
	office.queue_free()
	await process_frame


func _field(league: League, kind: String, thing: Variant, name: String) -> Dictionary:
	for sheet: Array in Sandbox.sheets(league, kind, thing):
		for field: Dictionary in sheet[1]:
			if field["name"] == name:
				return field
	return {}


## Everything at once, and then a year.
func _test_season() -> void:
	var league := _sandbox(8)
	var dice := RandomNumberGenerator.new()
	dice.seed = 3
	for turn in 40:
		var a := league.teams[dice.randi() % league.teams.size()]
		var b := league.teams[dice.randi() % league.teams.size()]
		if a != b:
			SandboxMoves.quick(league, a.everyone().slice(0, dice.randi() % 6), a.id, b.everyone().slice(0, dice.randi() % 6), b.id)
	for team: Team in league.teams.slice(0, 6):
		for player: Player in team.roster.slice(0, 3):
			Sandbox.set_overall(league, player, 60 + dice.randi() % 39)
			player.salary = 200_000_000
			Sandbox.become(league, player, Personality.texts(league)["types"].keys()[0])
	league.rules["salary_cap"] = 50_000_000
	league.rules["injuries"] = 3.0
	_check(_all_well(league) == "", "after forty moves everybody can play " + _all_well(league))
	var year := league.year
	_play_until(league, year, League.SEASON)
	_play_until(league, year + 1, League.PRESEASON)
	_check(league.year == year + 1, "a whole season and the summer after it can be played")
	_play_until(league, year + 1, League.SEASON)
	# Letters that nobody wears are given out on the first day.
	league.sim_day()
	_check(league.sandbox and _all_well(league) == "", "and the next one starts with every team complete " + _all_well(league))
