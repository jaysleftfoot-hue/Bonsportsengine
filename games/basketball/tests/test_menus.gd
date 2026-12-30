extends "res://tests/test_base.gd"
## Opens every screen in every part of the year, and makes sure that no hidden number can be read anywhere.

const MainScene := preload("res://main.tscn")


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var main := MainScene.instantiate()
	root.add_child(main)
	await process_frame
	main.show_settings()
	await process_frame
	var league := _new_league()
	league.staff_recruits = false
	league.take_over(league.teams[0])
	Recruiting.fill_board(league)
	main._on_league_ready(league)
	await _everything(main, "preseason")
	_check(await _hides_numbers(main, league), "recruits and potential can't be read from any number")
	league.staff_recruits = true
	league.start_season()
	while league.day < 12:
		league.advance()
	await _everything(main, "season")
	_check(await _cuts_hair(main), "the New haircut button changes his hair")
	main.show_gym()
	for i in 3:
		await process_frame
	_check(main._screen is GymScreen, "the gym opens")
	main.show_hub()
	await process_frame
	while league.phase < League.CONFERENCE_WEEK or league.phase == League.CONFERENCE_WEEK:
		league.advance()
	await _everything(main, "playoffs")
	while league.phase == League.PLAYOFFS:
		league.advance()
	await _everything(main, "leaving")
	league.open_portal()
	await _everything(main, "portal")
	main.free()
	_finish()


func _titles() -> Array:
	var titles: Array = []
	for group: Dictionary in HubScreen.SCREENS.values():
		titles.append_array(group.keys())
	return titles


func _everything(main: Node, when: String) -> void:
	var hub: HubScreen = main._screen
	var league: League = main._league
	var opened := 0
	hub.refresh()
	for title: String in _titles():
		hub.go_to(title)
		await process_frame
		opened += int(_words(hub._current()).size() > 0)
	for player: Player in [league.user_team.roster[0], league.recruits[0].player if league.recruits else league.teams[9].roster[1]]:
		hub.go_to("Player", player)
		await process_frame
	for fixture in league.games_of(league.user_team).slice(-1):
		hub.go_to("Game", fixture)
		await process_frame
	_check(opened == _titles().size(), "%s: %d screens" % [when, opened])


## Presses the button a player would press.
func _cuts_hair(main: Node) -> bool:
	main._screen.go_to("Uniforms")
	await process_frame
	for button: Button in main._screen._current().find_children("*", "Button", true, false):
		if button.text == "New haircut":
			var player: Player = main._screen._current()._player
			var before := player.looks.duplicate(true)
			button.pressed.emit()
			await process_frame
			return player.looks != before
	return false


## Everything that can be read on a screen.
func _words(node: Node) -> Array:
	var found: Array = []
	for key: String in ["text", "tooltip_text"]:
		if key in node and node.get(key) is String and node.get(key) != "":
			found.append(node.get(key))
	if node is Range:
		found.append(node.value)
	for child in node.get_children():
		found.append_array(_words(child))
	return found


## Changes numbers in a way that leaves their grades alone. No screen may look any different.
func _hides_numbers(main: Node, league: League) -> bool:
	var hub: HubScreen = main._screen
	var one := league.recruit(league.board[0]).player
	var mine := league.user_team.roster[3]
	var before := await _seen(hub, one, mine)
	var changed := 0
	for player: Player in [one, mine]:
		var text := player.potential_text()
		for by in [1, -1]:
			player.potential += by
			if player.potential_text() == text:
				changed += 1
				break
			player.potential -= by
	for key in Player.RATINGS:
		for by in [1, -1]:
			var grades := _grades(one)
			one.ratings[key] = one.rating(key) + by
			one.forget()
			if grades == _grades(one):
				changed += 1
				break
			one.ratings[key] = one.rating(key) - by
			one.forget()
	var after := await _seen(hub, one, mine)
	if before != after:
		for i in mini(before.size(), after.size()):
			if before[i] != after[i]:
				print("      ", before[i], " became ", after[i])
	return changed > 10 and before == after


func _grades(player: Player) -> Array:
	return [ProspectGrade.of(player), player.style()] + Player.RATINGS.map(func(key: String) -> String: return ProspectGrade.of(player, key))


func _seen(hub: HubScreen, one: Player, mine: Player) -> Array:
	var words: Array = []
	for title in ["Home", "Recruiting", "Roster", "Lineup"]:
		hub.go_to(title)
		await process_frame
		words.append_array(_words(hub._current()))
	for player: Player in [one, mine]:
		hub.go_to("Player", player)
		await process_frame
		words.append_array(_words(hub._current()))
	return words
