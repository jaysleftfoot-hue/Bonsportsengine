extends "res://tests/test_base.gd"
## Sandbox mode: it is chosen for a new league and stays on for good, every field does what it says in every part of the year, quick moves can be
## taken back exactly, and the league still runs after all of it.

const MainScene := preload("res://main.tscn")

var _tried := 0
## Microseconds and name of the field that took longest.
var _slowest: Array = [0, ""]


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	await _start_screen()
	var league := _new_league(5)
	league.take_over(league.teams[40])
	_check(not league.sandbox, "a league is a normal one unless somebody asks for it")
	league.sandbox = true
	league.sandbox = false
	_check(league.sandbox, "once it is on it can't be turned off")
	_everywhere(league, "preseason", 150)
	_overall(league)
	_players(league)
	_teams(league)
	_coaches(league)
	_quick(league, "preseason")
	_saves(league)
	league.start_season()
	while league.day < 40:
		league.advance()
	_everywhere(league, "season", 60)
	_quick(league, "season")
	_recruits(league)
	_later(league)
	await _page(league, "season")
	while league.phase < League.LEAVING:
		league.advance()
	_check(league.phase == League.LEAVING, "the season is played to the end")
	_everywhere(league, "leaving", 60)
	_quick(league, "leaving")
	_wants_out(league)
	league.open_portal()
	_everywhere(league, "portal", 60)
	_quick(league, "portal")
	_recruits(league)
	await _page(league, "portal")
	var year := league.year
	while league.year == year:
		league.advance()
	_check(_wrong(league).is_empty(), "a new year starts %s" % str(_wrong(league)).left(300))
	_everywhere(league, "next year", 20)
	league.start_season()
	while league.day < 20:
		league.advance()
	_check(_wrong(league).is_empty() and league.user_team.games() > 0, "and its games are played: %d, %s" % [league.user_team.games(), str(_wrong(league)).left(300)])
	_finish()


## What can never be, except that a team may have more players here than it has scholarships. The order of the teams that were changed has everybody
## in it who can play. The others get theirs before their next game.
func _wrong(league: League, changed: Array = []) -> Array:
	var wrong: Array = _broken_rules(league).filter(func(words: String) -> bool: return not words.ends_with("players"))
	for team in league.teams:
		# Once the portal is open, teams are short until the new players come.
		var fewest := 5 if league.phase == League.PORTAL and not team in changed else Sandbox.FEWEST
		if team.roster.size() < fewest or team.roster.size() > Sandbox.MOST:
			wrong.append("%s has %d players" % [team.id, team.roster.size()])
		if Sandbox.ready_count(team) < 5:
			wrong.append("%s can't play" % team.id)
		if team.order.any(func(id: int) -> bool: return team.find(id) == null) or team in changed and team.roster.any(func(player: Player) -> bool: return player.can_play() and not player.id in team.order):
			wrong.append("%s has an order that does not fit" % team.id)
		for player in team.roster:
			if player.potential < player.overall():
				wrong.append("%s has a potential below his overall" % player.full_name())
	return wrong


# Making a league

func _start_screen() -> void:
	for on: bool in [false, true]:
		var main := MainScene.instantiate()
		root.add_child(main)
		await process_frame
		var start: StartScreen = main._screen
		start._show(true)
		_check(start._sandbox.text == "Sandbox mode: off", "the switch starts at off")
		if on:
			start._sandbox.button_pressed = true
			_check(start._sandbox.text == "Sandbox mode: on", "and can be turned on")
			start._load_pack(start._pack_select.selected)
			start._surprise()
		start._on_start()
		await process_frame
		var hub: HubScreen = main._screen
		_check(main._league.sandbox == on, "a league made with the switch %s" % ("on" if on else "off"))
		var shown := 0
		for words: Variant in _words(hub):
			shown += int(words is String and "sandbox" in words.to_lower())
		_check(shown > 0 if on else shown == 0, "the office %s" % ("has the editor" if on else "shows no trace of the editor"))
		main.free()


func _words(node: Node) -> Array:
	var found: Array = []
	for key: String in ["text", "tooltip_text"]:
		if key in node and node.get(key) is String:
			found.append(node.get(key))
	if node is SearchBox:
		found.append_array(node.screens)
	for child in node.get_children():
		found.append_array(_words(child))
	return found


func _saves(league: League) -> void:
	var star := league.teams[7].roster[0]
	Sandbox.set_overall(league, star, 93)
	star.last_name = "Sandboxer"
	star.personality["drive"] = 90
	league.trail.word[league.teams[7].id] = 12.0
	var copy := _copy(league)
	var him := copy.find_player(star.id)
	_check(copy.sandbox and him.last_name == "Sandboxer" and him.overall() == star.overall() and int(him.personality["drive"]) == 90, "saved and loaded with the mode still on and the changes in it")
	_check(_state(copy) == _state(league), "and nothing else has changed %s" % _difference(_state(copy), _state(league)))
	copy.sandbox = false
	_check(copy.sandbox, "a loaded league can't turn it off either")
	var old: Dictionary = JSON.parse_string(JSON.stringify(league.to_dict(), "", true, true))
	old.erase("sandbox")
	var loaded := League.from_dict(old)
	_check(loaded != null and not loaded.sandbox, "a save from before sandbox mode loads as a normal league")


# Every field

## Everything in every list can be opened. Every field takes its lowest, its highest and its old value, and holds it or says why not.
func _everywhere(league: League, when: String, most: int) -> void:
	var wrong := {}
	_tried = 0
	var men := 0
	for kind: Array in Sandbox.KINDS.filter(func(one: Array) -> bool: return one[0] != "move"):
		var groups: Array = Sandbox.groups(league, kind[0]) if kind[2] else [["", ""]]
		for at in mini(groups.size(), 30 if kind[0] == "players" else 3):
			var all := Sandbox.things(league, kind[0], groups[at][0])
			for k in range(0, all.size(), maxi(all.size() / (3 if when == "next year" else 8), 1)):
				var thing: Variant = all[k][0]
				if kind[0] == "players":
					men += 1
					if men > most:
						break
				var title := Sandbox.title(league, kind[0], thing)
				if title.size() != 2 or str(title[0]) == "":
					wrong["title of " + kind[0]] = title
				for sheet: Array in SandboxSheets.of(league, kind[0], thing):
					for field: Dictionary in sheet[1]:
						_field(field, sheet[0], wrong)
	_check(_tried > 1000 and wrong.is_empty(), "%s: %d changes, every one of them holds %s" % [when, _tried, str(wrong).left(900)])
	print("  slowest change: %.0f ms, %s" % [_slowest[0] / 1000.0, _slowest[1]])
	_slowest = [0, ""]
	var broken := _wrong(league)
	_check(broken.is_empty(), "%s: and the league is sound afterwards %s" % [when, str(broken.slice(0, 5))])


func _field(field: Dictionary, sheet: String, wrong: Dictionary) -> void:
	var name: String = "%s, %s" % [sheet, field["name"]]
	if field["kind"] in ["heading", "action"] or field["name"] in ["Team"]:
		return
	var was: Variant = field["now"].call()
	var to: Array = []
	match field["kind"]:
		"number":
			# What was set to the highest before can have grown since, in games.
			if was < field["least"] - 0.001 or was > field["most"] + 0.001 and not sheet in ["This season", "Record"]:
				wrong[name + " was"] = was
			to = [field["least"], field["most"], was]
		"words":
			if field["put"].call("   ") == "":
				wrong[name + " empty"] = true
			to = ["Test", was]
		"choice":
			if not (field["options"] as Array).any(func(option: Array) -> bool: return typeof(option[0]) == typeof(was) and option[0] == was):
				wrong[name + " shows nothing"] = was
			to = (field["options"] as Array).map(func(option: Array) -> Variant: return option[0]).slice(0, 12) + [was]
		"color":
			to = [Color.RED, was]
	for value: Variant in to:
		var clock := Time.get_ticks_usec()
		var said: String = field["put"].call(value)
		if Time.get_ticks_usec() - clock > _slowest[0]:
			_slowest = [Time.get_ticks_usec() - clock, name]
		_tried += 1
		var now: Variant = field["now"].call()
		var holds: bool = absf(now - value) < 0.01 if field["kind"] == "number" else now == value
		if not holds and said == "":
			wrong[name] = [value, now]


func _find(league: League, kind: String, thing: Variant, name: String) -> Dictionary:
	for sheet: Array in SandboxSheets.of(league, kind, thing):
		for field: Dictionary in sheet[1]:
			if field["name"] == name:
				return field
	return {}


# Players

func _overall(league: League) -> void:
	var far := 0
	for k in 60:
		var player: Player = league.teams[k * 3].roster[k % 8]
		var want: int = [45, 60, 72, 88, 95, 99][k % 6]
		var before := player.ratings.duplicate()
		Sandbox.set_overall(league, player, want)
		far += int(player.overall() != want)
		if player.ratings.values().any(func(value: float) -> bool: return value < 25 or value > 99):
			far += 100
		player.ratings = before
		Sandbox.again(league, player)
	_check(far == 0, "60 players made exactly as good as wanted (%d are not)" % far)


func _players(league: League) -> void:
	var team := league.teams[3]
	var player := team.roster[1]
	var about := Personality.texts(league)
	var types: Array = (about["types"] as Dictionary).keys() + [about["plain_type"]]
	var held := 0
	for type: String in types:
		held += int(_find(league, "players", player, "What he is like")["put"].call(type) == "" and Personality.type_of(league, player.personality) == type)
	_check(held == types.size(), "he can be any of the %d kinds of people (%d work)" % [types.size(), held])
	_find(league, "players", player, "Loyalty")["put"].call(1)
	_check(player.personality["loyalty"] == 90, "a trait can be added")
	_find(league, "players", player, "All of his traits")["put"].call()
	_check(Personality.TRAITS.all(func(key: String) -> bool: return player.personality[key] == 50), "and all of them taken away")
	_find(league, "players", player, "Special body")["put"].call(Freaks.KINDS.keys()[0])
	_check(player.freak == Freaks.KINDS.keys()[0], "a special body can be given")
	_find(league, "players", player, "Special body")["put"].call("")
	# Everything the game keeps about a player is on a sheet, except what he looks like and his past.
	var sheets := SandboxSheets.of(league, "players", player)
	_check(sheets.map(func(sheet: Array) -> String: return sheet[0]) == ["Player", "Ratings", "Hidden", "Pay and team", "This season"], "five sheets for a player")
	_check(Player.RATINGS.all(func(key: String) -> bool: return not _find(league, "players", player, Player.TITLES[key]).is_empty()), "every rating can be changed")
	# The bench is hurt until only seven are left.
	for other in team.roster.duplicate():
		_find(league, "players", other, "Days he is out")["put"].call(20.0)
	_check(Sandbox.ready_count(team) == Sandbox.FEWEST_READY, "a team always keeps seven who can play")
	Sandbox.heal(league, [team])
	_check(Sandbox.ready_count(team) == team.roster.filter(func(one: Player) -> bool: return not one.redshirting).size(), "and is healed at once")
	# Moved, deleted, added.
	var to := league.teams[200]
	var size := to.roster.size()
	_check(_find(league, "players", player, "Team")["put"].call(to.id) == "" and league.team_of(player) == to and not player in team.roster and to.roster.size() == size + 1, "he goes to another team")
	Sandbox.remove(league, player)
	_check(league.find_player(player.id) == null and _wrong(league).is_empty(), "and out of the league")
	for one in team.roster.duplicate():
		Sandbox.remove(league, one)
	_check(team.roster.size() == Sandbox.FEWEST and _wrong(league).is_empty(), "a team that loses everybody gets new ones")
	while Sandbox.add(league, team, "C") != null:
		pass
	_check(team.roster.size() == Sandbox.MOST and _wrong(league).is_empty(), "a team can be filled up to %d" % Sandbox.MOST)
	_check(Sandbox.move(league, to.roster[0], team) != "", "and not further")
	while team.roster.size() > 13:
		Sandbox.remove(league, team.roster[-1])


# Teams and coaches

func _teams(league: League) -> void:
	var team := league.teams[60]
	_find(league, "teams", team, "Conference wins")["put"].call(9.0)
	_find(league, "teams", team, "Losses")["put"].call(4.0)
	_check(team.wins == 9 and team.losses == 4 and team.results.count("W") == 9 and team.results.count("L") == 4, "a record fits together")
	for key: String in ["wins", "losses", "conference_wins", "conference_losses", "home_wins", "home_losses"]:
		team.set(key, 0)
	team.results.clear()
	var before := league.user_team
	Sandbox.take_over(league, team)
	_check(league.user_team == team and before.auto_order and _wrong(league).is_empty(), "the user coaches another team")
	Sandbox.take_over(league, before)
	_check(league.user_team == before, "and goes back")


func _coaches(league: League) -> void:
	var team := league.user_team
	var coach: Dictionary = team.staff[0]
	_find(league, "coaches", coach, "Name")["put"].call("Pat Sandbox")
	_check(team.coach.name == "Pat Sandbox" and coach["name"] == "Pat Sandbox", "the head coach has one name")
	Sandbox.set_level(league, coach, 50)
	_check(BseCoachTree.level(coach) == 50 and Bench.tree(league).points(coach) >= 0, "a coach of level 50")
	var helper: Dictionary = league.teams[9].staff[1]
	Sandbox.set_level(league, helper, 1)
	_check(BseCoachTree.level(helper) == 1 and Bench.tree(league).points(helper) >= 0, "and one of level 1")
	var tree := Bench.tree(league)
	var kind: Dictionary = tree.kinds[1]
	var had := tree.points(helper)
	Sandbox.set_skill(league, helper, kind["id"], kind["skills"][2]["id"], BseCoachTree.STEPS)
	_check(BseCoachTree.step_of(helper, kind["skills"][2]["id"]) == BseCoachTree.STEPS and tree.points(helper) == had, "a skill is given for nothing")


# Recruits

func _recruits(league: League) -> void:
	for group: String in ["class", "portal"]:
		var men := Sandbox.things(league, "players", group)
		if men.is_empty():
			continue
		var player: Player = men[3][0]
		var one := league.recruit(player.id)
		var yes := _find(league, "players", player, "Says yes to")
		var said: String = yes["put"].call(league.user_team.id)
		_check(said == "" and one.committed == league.user_team.id and one in league.commits_of(league.user_team), "%s: he says yes to the user" % group)
		var other := league.teams[11] if league.teams[11].id != one.from else league.teams[12]
		yes["put"].call(other.id)
		_check(one.committed == other.id and one in league.commits_of(other) and not one in league.commits_of(league.user_team), "%s: changes to another school" % group)
		yes["put"].call("")
		_check(one.committed == "" and not one in league.commits_of(other), "%s: and is open again" % group)
		yes["put"].call(league.user_team.id)
		Sandbox.set_overall(league, player, 90)
		var race := one.race
		_find(league, "players", player, Team.TOPICS.values()[0])["put"].call(50.0)
		var sum := 0.0
		for topic: String in race.cares:
			sum += race.cares[topic]
		_check(absf(sum - 1.0) < 0.001 and absf(race.cares[Team.TOPICS.keys()[0]] - 0.5) < 0.001, "%s: what he cares about stays a whole" % group)
		_check(_state(_copy(league)) == _state(league), "%s: and it saves the same" % group)


func _wants_out(league: League) -> void:
	var player: Player = null
	for one in league.teams[20].roster:
		if one.years_left() > 0 and not league.leaving.any(func(entry: Array) -> bool: return entry[1] == one):
			player = one
	var out := _find(league, "players", player, "Wants to transfer")
	out["put"].call(true)
	_check(out["now"].call() and league.leaving.back()[1] == player, "a player can be made to leave")
	out["put"].call(false)
	_check(not out["now"].call(), "or to stay")


# Quick moves

func _quick(league: League, when: String) -> void:
	var mine := league.user_team
	var other := league.teams[150]
	mine.auto_order = false
	mine.order.reverse()
	var before := _state(league)
	var left := mine.roster.slice(0, 3)
	var right := other.roster.slice(1, 3)
	var said := Sandbox.quick(league, left, mine.id, right, other.id)
	_check(left.all(func(player: Player) -> bool: return league.team_of(player) == other) and right.all(func(player: Player) -> bool: return league.team_of(player) == mine) and _wrong(league, [mine, other]).is_empty(), "%s: three players one way and two the other. %s %s" % [when, said, str(_wrong(league, [mine, other])).left(200)])
	Sandbox.take_back(league)
	_check(_state(league) == before, "%s: taken back, everything is as it was %s" % [when, _difference(before, _state(league))])
	# So many that the other team has to be filled up, and then a second move on top.
	var all := other.roster.slice(0, mini(other.roster.size(), Sandbox.MOST - mine.roster.size()))
	Sandbox.quick(league, [], mine.id, all, other.id)
	var middle := _state(league)
	Sandbox.quick(league, [mine.roster[0]], mine.id, [league.teams[151].roster[0]], league.teams[151].id)
	_check(_wrong(league, [mine, other]).is_empty(), "%s: nearly a whole team moves %s" % [when, str(_wrong(league, [mine, other])).left(200)])
	Sandbox.take_back(league)
	_check(_state(league) == middle, "%s: the second one is taken back %s" % [when, _difference(middle, _state(league))])
	Sandbox.take_back(league)
	_check(_state(league) == before, "%s: and the first one %s" % [when, _difference(before, _state(league))])
	_check(Sandbox.take_back(league).begins_with("There"), "%s: nothing more to take back" % when)
	mine.auto_order = true
	mine.set_order()


## Taken back when games have been played since.
func _later(league: League) -> void:
	var mine := league.user_team
	var other := league.teams[222]
	var man := mine.roster[0]
	Sandbox.quick(league, [man], mine.id, [], other.id)
	for i in 5:
		league.advance()
	Sandbox.take_back(league)
	_check(league.team_of(man) == mine and _wrong(league).is_empty(), "a quick move can be taken back days later %s" % str(_wrong(league)).left(300))


# The page

func _page(league: League, when: String) -> void:
	var main := MainScene.instantiate()
	root.add_child(main)
	await process_frame
	main._on_league_ready(league)
	var hub: HubScreen = main._screen
	hub.go_to("Sandbox")
	for i in 3:
		await process_frame
	var tab: SandboxTab = hub._current()
	var opened := 0
	for kind: Array in Sandbox.KINDS:
		for group: Array in Sandbox.groups(league, kind[0]).slice(0, 3) if kind[2] else [[league.user_team.id, ""]]:
			tab._at.erase("thing")
			tab._at["kind"] = kind[0]
			tab._at["team"] = group[0]
			for sheet in 5:
				tab._at["tab"] = sheet
				tab.refresh()
				await process_frame
				await process_frame
				opened += int(tab._place.get_child_count() == 1 and tab._place.get_child(0).get_child_count() > 3)
	_check(opened >= 35 and opened % 5 == 0, "%s: every sheet opens on the page (%d)" % [when, opened])
	# Somebody who is deleted on his own sheet.
	tab._at["kind"] = "players"
	tab._at["team"] = league.teams[77].id
	tab._at["thing"] = league.teams[77].roster[0]
	tab._at["tab"] = 3
	tab.refresh()
	await process_frame
	await process_frame
	var gone: Player = tab._at["thing"]
	for i in 2:
		for button: Button in tab.find_children("*", "Button", true, false):
			if button.text == "Delete player":
				button.pressed.emit()
				break
		_check((league.team_of(gone) == null) == (i == 1), "%s: %s" % [when, "the second press deletes him" if i == 1 else "one press deletes nobody"])
	await process_frame
	await process_frame
	_check(tab._at["thing"] != gone and tab._place.get_child_count() == 1, "%s: and somebody else is shown" % when)
	# Another team is taken over there.
	hub.go_to("Player", gone)
	await process_frame
	hub.go_to("Sandbox")
	for i in 2:
		await process_frame
	tab._at["kind"] = "teams"
	tab._at["thing"] = league.teams[55] if league.user_team != league.teams[55] else league.teams[56]
	tab._at["tab"] = 0
	tab.refresh()
	await process_frame
	await process_frame
	var mine := league.user_team
	for i in 2:
		for button: Button in tab.find_children("*", "Button", true, false):
			if button.text == "Take over":
				button.pressed.emit()
				break
	await process_frame
	await process_frame
	_check(league.user_team != mine and main._screen != hub and (main._screen as HubScreen).league == league, "%s: the office is dressed for the new team" % when)
	Sandbox.take_over(league, mine)
	main.free()
