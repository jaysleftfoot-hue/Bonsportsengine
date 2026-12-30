class_name HubScreen
extends Control
## The office: the team's bar at the top with the Continue button, the strip of screens under it,
## the open screen, and the scores along the bottom. The screens are in ui/tabs, plus the player and game pages. Each one is
## made when it is first opened and refreshes whenever it is shown.

signal save_pressed
signal menu_pressed
signal settings_pressed
signal gym_pressed
## The user wants to watch this game. It is played today.
signal watch_pressed(fixture: Fixture)
## The user now manages another team.
signal team_changed

## How long to sim before drawing a frame, so that the window keeps responding.
const SIM_BUDGET_MSEC := 40
const BAR_HEIGHT := 62
const NAV_HEIGHT := 36

## Every screen in the strip under the bar: { group: { title: [script, icon] } }. To add a screen, make a
## HubTab for it and add a line here.
static var SCREENS := {
	"": {"Home": [HomeTab, "home"]},
	"Team": {"Roster": [RosterTab, "roster"], "Lineup": [LineupTab, "lines"], "Tactics": [TacticsTab, "tactics"], "Uniforms": [UniformsTab, "jersey"]},
	"Program": {"Recruiting": [RecruitingTab, "signing"], "Portal": [PortalTab, "trades"]},
	"League": {
		"Schedule": [ScheduleTab, "schedule"], "Standings": [StandingsTab, "standings"], "Rankings": [RankingsTab, "leaders"], "Bracket": [BracketTab, "playoffs"],
		"Leaders": [LeadersTab, "leaders"], "History": [HistoryTab, "history"],
	},
}
## Pages that are opened from other screens, always about one player or game.
static var PAGES := {"Player": PlayerPage, "Game": GamePage}

var league: League
## The tab to open first.
var first_tab := "Home"

var _record: Label
var _date: Label
var _next: Label
var _go: Button
var _watch: Button
var _go_title: Label
var _go_hint: Label
var _more: MenuButton
var _back: Button
var _forward: Button
var _search: SearchBox
var _content: MarginContainer
var _backdrop: Backdrop
var _ticker: Ticker
var _form: FormStrip
var _nav := {}
## The buttons of the groups, and the strips with the screens of each, by group.
var _groups := {}
var _strips := {}
var _tabs := {}
## Where the user has been: { title, about }.
var _visited: Array[Dictionary] = []
var _place := -1
var _simming := false
var _stop_simming := false


func _ready() -> void:
	_backdrop = Backdrop.new(league.user_team)
	add_child(_backdrop)
	var whole := UiKit.column(self, 0)
	whole.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_bar(whole)
	_build_nav(whole)
	_content = UiKit.margin(whole, UiKit.EDGE, UiKit.SPACE)
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_ticker = Ticker.new()
	_ticker.league = league
	_ticker.game_chosen.connect(open_game)
	whole.add_child(_ticker)
	refresh()
	open_tab(first_tab)
	if league.is_fired:
		_offer_new_job()


## Shows a line at the bottom of the screen for a while.
func show_message(text: String) -> void:
	_ticker.say(text)


func open_tab(title: String) -> void:
	go_to(title)


func open_player(player: Player) -> void:
	go_to("Player", player)


func open_team(team: Team) -> void:
	go_to("Roster", team)


func open_game(fixture: Fixture) -> void:
	go_to("Game", fixture)


## Opens a screen, about a player, team or game if it needs one, and remembers it for the back button.
func go_to(title: String, about: Variant = null) -> void:
	var place := {"title": title, "about": about}
	if _place >= 0 and _visited[_place]["title"] == title and is_same(_visited[_place]["about"], about):
		_refresh_tab()
		return
	_visited = _visited.slice(maxi(_place - 40, 0), _place + 1)
	_visited.append(place)
	_place = _visited.size() - 1
	_show_place()


func go_back(steps := -1) -> void:
	if _place + steps >= 0 and _place + steps < _visited.size():
		_place += steps
		_show_place()


func refresh() -> void:
	var team := league.user_team
	_record.text = "%s, %s in the %s" % [team.record_text(), TeamForm.ordinal(TeamForm.place(league, team)), str(league.conference(team.conference)["short"]).trim_prefix("The ")] if team.games() > 0 else league.season_text() + " season"
	_form.show_results(team.results)
	_ticker.refresh()
	_refresh_date()
	_refresh_go()
	_refresh_tab()


func _refresh_date() -> void:
	var dated := league.phase in [League.SEASON, League.CONFERENCE_WEEK, League.PLAYOFFS]
	_date.text = "%s   %s" % [UiKit.date(league, league.day, true) if dated else league.season_text(), league.playoffs_nickname() if league.phase == League.PLAYOFFS else League.PHASE_TITLES[league.phase]]
	var fixture := league.next_game() if dated else null
	if fixture:
		_next.text = "Next: %s, %s" % [_against(fixture, true), UiKit.date(league, fixture.day)]
	else:
		_next.text = "Goal: %s" % Director.goal_text(league) if not dated else "No games on the schedule"
	_next.tooltip_text = _next.text


## Such as "at #4 Harbor Mills".
func _against(fixture: Fixture, short := false) -> String:
	var other := fixture.other(league.user_team)
	return "%s %s" % ["vs" if fixture.neutral or fixture.home == league.user_team else "at", other.id if short and other.ranked_name().length() > 16 else other.ranked_name()]


func _current() -> HubTab:
	return _tabs.get(_visited[_place]["title"]) if _place >= 0 else null


func _refresh_tab() -> void:
	if _current():
		_current().refresh()


func _show_place() -> void:
	var title: String = _visited[_place]["title"]
	for other: String in _tabs:
		(_tabs[other] as Control).visible = other == title
	if not _tabs.has(title):
		_tabs[title] = _make_tab(title)
	for other: String in _nav:
		(_nav[other] as Button).set_pressed_no_signal(other == title)
	_show_group(title)
	_back.disabled = _place == 0
	_forward.disabled = _place == _visited.size() - 1
	var tab: HubTab = _tabs[title]
	UiKit.is_opening = true
	tab.open(_visited[_place]["about"])
	tab.refresh()
	UiKit.is_opening = false
	_backdrop.look_from(_nav.keys().find(title) / float(_nav.size()) if _nav.has(title) else 1.0)
	UiKit.enter(tab)
	if UiKit.motion:
		var place := Vector2(UiKit.EDGE, UiKit.SPACE)
		tab.create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC).tween_property(tab, "position", place, UiKit.QUICK).from(place + Vector2(0, 12))


func _make_tab(title: String) -> HubTab:
	var script: GDScript = PAGES.get(title)
	for group: String in SCREENS:
		if SCREENS[group].has(title):
			script = SCREENS[group][title][0]
	var tab: HubTab = script.new()
	tab.name = title
	tab.league = league
	tab.office = self
	tab.changed.connect(func(text: String) -> void:
		show_message(text)
		refresh())
	tab.player_opened.connect(open_player)
	tab.team_opened.connect(open_team)
	tab.game_opened.connect(open_game)
	tab.tab_wanted.connect(open_tab)
	_content.add_child(tab)
	return tab


func _build_bar(parent: Node) -> void:
	var bar := Control.new()
	bar.custom_minimum_size.y = BAR_HEIGHT
	parent.add_child(bar)
	var row := UiKit.row(bar, 12)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 10
	row.offset_right = -12
	var arrows := UiKit.row(row, 2)
	arrows.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_back = UiKit.icon_button(arrows, "back", "Back (Alt+Left)", go_back, "BarButton")
	_forward = UiKit.icon_button(arrows, "forward", "Forward (Alt+Right)", go_back.bind(1), "BarButton")
	UiKit.picture(row, UiKit.team_picture(league.user_team, 50), 50)
	var names := _build_team_name(row)
	_build_search(row)
	_build_go(row)
	bar.draw.connect(func() -> void: _draw_bar(bar, names.global_position.x - bar.global_position.x + names.size.x + 52))
	names.item_rect_changed.connect(bar.queue_redraw)
	# On a small screen the search box makes room for the buttons.
	var fit := func() -> void: _search.custom_minimum_size.x = 236.0 if bar.size.x > 1700.0 else (150.0 if bar.size.x > 1400.0 else 110.0)
	bar.resized.connect(fit)


## A plate in the team's color as far as its name goes, and the dark rest of the bar.
func _draw_bar(bar: Control, end: float) -> void:
	bar.draw_rect(Rect2(Vector2.ZERO, bar.size), Color(UiKit.BACKGROUND, 0.9))
	var lean := bar.size.y * 0.5
	var canvas := bar.get_canvas_item()
	Gloss.paint(canvas, Rect2(Vector2.ZERO, bar.size), Color(0.05, 0.055, 0.065), 0.0, 0.0, 0.0, 0.12)
	Gloss.paint(canvas, Rect2(-40, 0, end + 26, bar.size.y), UiKit.TEAM_BAR, 0.5, 0.0, 0.0, 0.26)
	Gloss.swoosh(bar, Rect2(end - lean - 14, 0, lean + 12, bar.size.y), 0.5)
	Slashes.stroke(bar, Rect2(end - lean + 2, 0, lean + 6, bar.size.y), UiKit.TEAM_LINE, 0.5)
	bar.draw_rect(Rect2(0, bar.size.y - 1, bar.size.x, 1), Color("8b929c"))


func _build_search(parent: Node) -> void:
	_search = SearchBox.new()
	_search.league = league
	_search.layer = self
	for group: String in SCREENS:
		_search.screens.append_array(SCREENS[group].keys())
	_search.custom_minimum_size.x = 236
	_search.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_search.player_chosen.connect(open_player)
	_search.team_chosen.connect(open_team)
	_search.screen_chosen.connect(open_tab)
	parent.add_child(_search)


func _build_team_name(parent: Node) -> Control:
	var names := UiKit.column(parent, -4)
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	var text := league.user_team.full_name().to_upper()
	if UiKit.title_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.BODY).x > 300:
		text = league.user_team.school.to_upper()
	var wide := UiKit.title_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.HEADING).x
	# As wide as the name, within reason, so the plate behind it ends where the name does.
	names.custom_minimum_size.x = clampf(wide + 6, 200, 300)
	names.size_flags_horizontal = Control.SIZE_FILL
	var title := UiKit.link(names, text, func() -> void: open_team(league.user_team), UiKit.HEADING)
	title.tooltip_text = league.user_team.full_name()
	title.add_theme_font_override("font", UiKit.title_font)
	var letters := UiKit.HEADING
	while letters > UiKit.TINY and UiKit.title_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x > names.custom_minimum_size.x:
		letters -= 1
	title.add_theme_font_size_override("font_size", letters)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		title.add_theme_color_override(state, UiKit.ON_TEAM)
	var under := UiKit.row(names, 8)
	_record = UiKit.short_label(under, "", UiKit.SMALL, UiKit.ON_TEAM_MUTED)
	UiKit.as_tag(_record, UiKit.BODY)
	# The rest of the bar, with the team's form right after the plate.
	var rest := UiKit.margin(parent, 0)
	rest.add_theme_constant_override("margin_left", 54)
	rest.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rest.clip_contents = true
	_form = FormStrip.make(rest, [], 5)
	return names


func _build_go(parent: Node) -> void:
	var row := UiKit.row(parent, 14)
	var when := UiKit.column(row, -1)
	when.alignment = BoxContainer.ALIGNMENT_CENTER
	when.custom_minimum_size.x = 232
	_date = UiKit.short_label(when, "", UiKit.BODY + 1)
	_date.add_theme_font_override("font", UiKit.label_font)
	_date.uppercase = true
	_next = UiKit.short_label(when, "", UiKit.SMALL, UiKit.MUTED)
	_next.uppercase = true
	var buttons := UiKit.row(row, 4)
	buttons.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_watch = UiKit.main_button(buttons, "WATCH", watch_next)
	_watch.custom_minimum_size = Vector2(96, 50)
	_watch.tooltip_text = "Watch your next game in 3D"
	_go = Button.new()
	_go.theme_type_variation = "GoButton"
	_go.custom_minimum_size = Vector2(190, 50)
	_go.pressed.connect(_on_go)
	buttons.add_child(_go)
	var words := UiKit.column(_go, -10)
	words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	words.offset_left = 20
	words.offset_right = -32
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var ink := Palette.ink_on(UiKit.GO)
	_go_title = UiKit.headline(words, "", UiKit.TITLE + 3, ink)
	_go_title.uppercase = true
	_go_hint = UiKit.label(words, "", UiKit.TINY, ink)
	UiKit.as_tag(_go_hint, UiKit.TINY)
	for text: Label in [_go_title, _go_hint]:
		text.clip_text = true
		text.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var arrow := UiKit.picture(_go, Icons.of("open", 20), 20)
	arrow.modulate = ink
	arrow.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	arrow.offset_left = -32
	arrow.offset_right = -12
	_more = MenuButton.new()
	_more.theme_type_variation = "GoButton"
	_more.icon = Icons.of("more", 16)
	_more.flat = false
	_more.focus_mode = Control.FOCUS_ALL
	_more.tooltip_text = "Other ways to go on"
	_more.accessibility_name = "Other ways to go on"
	_more.get_popup().index_pressed.connect(func(index: int) -> void: (_more.get_popup().get_item_metadata(index) as Callable).call())
	buttons.add_child(_more)


## The strip of screens, with the groups apart from each other. It scrolls when a mod adds more than fit.
func _build_nav(parent: Node) -> void:
	var strip := PanelContainer.new()
	var look := UiKit.box(Color(UiKit.PANEL, 0.9), 8, 0, 0)
	look.border_color = UiKit.LINE
	look.border_width_bottom = 1
	strip.add_theme_stylebox_override("panel", look)
	strip.custom_minimum_size.y = NAV_HEIGHT
	parent.add_child(strip)
	var row := UiKit.row(strip, 8)
	var area := ScrollContainer.new()
	area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	area.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	area.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	area.follow_focus = true
	row.add_child(area)
	var list := UiKit.row(area, 0)
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for group: String in SCREENS:
		var opens: String = SCREENS[group].keys()[0]
		var head := UiKit.button(list, group.to_upper() if group != "" else opens.to_upper(), open_tab.bind(opens))
		head.theme_type_variation = "GroupButton"
		head.toggle_mode = true
		head.tooltip_text = ", ".join(SCREENS[group].keys())
		head.toggled.connect(func(_on: bool) -> void: _show_group(_visited[_place]["title"]))
		_groups[group] = head
	var gym := UiKit.button(list, "GYM", func() -> void: gym_pressed.emit())
	gym.theme_type_variation = "GroupButton"
	gym.tooltip_text = "Walk around your home court and take some shots"
	var gap := Control.new()
	gap.custom_minimum_size.x = 34
	gap.draw.connect(func() -> void: Gloss.swoosh(gap, Rect2(6, 0, 24, gap.size.y), 0.5))
	list.add_child(gap)
	for group: String in SCREENS:
		var strip_row := UiKit.row(list, 2)
		_strips[group] = strip_row
		if group == "":
			continue
		for title: String in SCREENS[group]:
			var button := UiKit.button(strip_row, title.to_upper(), open_tab.bind(title))
			button.theme_type_variation = "NavButton"
			button.tooltip_text = "%s: %s" % [group, title]
			button.toggle_mode = true
			# A second click on the open screen must not switch the mark off.
			button.toggled.connect(func(_on: bool) -> void: button.set_pressed_no_signal(_place >= 0 and _visited[_place]["title"] == title))
			_nav[title] = button
	for tool: Array in [["save", "Save the league (Ctrl+S)", func() -> void: save_pressed.emit()], ["settings", "Settings", func() -> void: settings_pressed.emit()], ["leave", "Main menu", _on_menu]]:
		UiKit.icon_button(row, tool[0], tool[1], tool[2], "QuietButton").size_flags_vertical = Control.SIZE_SHRINK_CENTER


## Marks the group of the open screen and shows its screens. The player and game pages keep the group that was open.
func _show_group(title: String) -> void:
	for group: String in SCREENS:
		if SCREENS[group].has(title):
			for other: String in _groups:
				(_groups[other] as Button).set_pressed_no_signal(other == group)
				(_strips[other] as Control).visible = other == group


## Space goes on, Alt and the arrows go back and forward, like in a browser.
func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	if key.keycode == KEY_SPACE and not _go.disabled:
		_on_go()
	elif key.alt_pressed and key.keycode == KEY_LEFT or key.keycode == KEY_ESCAPE and _visited[_place]["title"] in PAGES:
		go_back()
	elif key.alt_pressed and key.keycode == KEY_RIGHT:
		go_back(1)
	elif key.ctrl_pressed and key.keycode == KEY_F:
		_search.grab_focus()
	elif key.ctrl_pressed and key.keycode == KEY_S:
		save_pressed.emit()
	else:
		return
	get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_XBUTTON1, MOUSE_BUTTON_XBUTTON2]:
		go_back(-1 if event.button_index == MOUSE_BUTTON_XBUTTON1 else 1)
		get_viewport().set_input_as_handled()


func _on_menu() -> void:
	UiKit.confirm(self, "Main menu", "Leave this league? Anything since your last save is lost.", "Leave", func() -> void: menu_pressed.emit())


func _on_go() -> void:
	if _simming:
		_stop_simming = true
		return
	(steps()[0]["action"] as Callable).call()


func _refresh_go() -> void:
	var ways := steps()
	_watch.visible = can_watch()
	_go_title.text = ways[0]["text"]
	_go_hint.text = ways[0].get("hint", "")
	_go_hint.visible = _go_hint.text != ""
	_go.tooltip_text = "%s (Space)" % ". ".join([_go_title.text, _go_hint.text].filter(func(text: String) -> bool: return text != ""))
	_go.accessibility_name = _go.tooltip_text
	var popup := _more.get_popup()
	popup.clear()
	for i in range(1, ways.size()):
		popup.add_item(ways[i]["text"])
		popup.set_item_metadata(-1, ways[i]["action"])
	_more.disabled = ways.size() < 2


## What the GM can do now, as { text, hint, action }. The first is always the way forward and is what
## the Continue button does.
func steps() -> Array[Dictionary]:
	if league.is_fired:
		return [_way("Find a new school", "The athletic director let you go", _offer_new_job)]
	match league.phase:
		League.PRESEASON:
			return [_way("Start the season", "Opening day is %s" % UiKit.date(league, 0), _on_start_season),
				_way("Let the staff set the recruiting board", "", _let_staff)]
		League.LEAVING:
			var waiting := league.unhappy().size()
			return [_way("Open the portal", "%s to leave" % (UiKit.plural(waiting, "player") + (" wants" if waiting == 1 else " want")) if waiting > 0 else "Nobody else is leaving", _on_open_portal)]
		League.PORTAL:
			var weeks := int(league.rules.get("portal_weeks", 4))
			return [_way("End the week", "Portal, week %d of %d" % [league.recruiting_week + 1, weeks], _advance),
				_way("Let the staff set the recruiting board", "", _let_staff),
				_way("Skip to next season", "", _on_skip_portal)]
	return _game_steps()


static func _way(text: String, hint: String, action: Callable) -> Dictionary:
	return {"text": text, "hint": hint, "action": action}


func _game_steps() -> Array[Dictionary]:
	var ways: Array[Dictionary] = []
	var fixture := league.next_game()
	if fixture:
		ways.append(_way("Sim next game", fixture.event if fixture.event != "" else _against(fixture), _sim_to_game.bind(fixture)))
	ways.append(_way("Sim day", UiKit.date(league, league.day) if fixture == null else "", func() -> void: _sim_to(league.day + 1)))
	ways.append(_way("Sim week", "", func() -> void: _sim_to(league.day + 7)))
	if league.phase == League.SEASON:
		ways.append(_way("Sim to the conference tournaments", "", _sim_to.bind(100_000, League.CONFERENCE_WEEK)))
	if league.phase in [League.SEASON, League.CONFERENCE_WEEK]:
		ways.append(_way("Sim to %s" % league.playoffs_nickname(), "", _sim_to.bind(100_000, League.PLAYOFFS)))
	ways.append(_way("Sim to the end of the season", "", _sim_to.bind(100_000, League.LEAVING)))
	return ways


func _let_staff() -> void:
	Recruiting.fill_board(league)
	open_tab("Recruiting")
	show_message("Your staff filled the board and shared out the points. Have a look.")
	refresh()


func _advance() -> void:
	show_message("")
	var before := league.phase
	league.advance()
	refresh()
	if league.phase != before:
		_phase_changed()


## Shows the screen that matters now.
func _phase_changed() -> void:
	open_tab({League.CONFERENCE_WEEK: "Bracket", League.PLAYOFFS: "Bracket", League.LEAVING: "Portal", League.PORTAL: "Recruiting"}.get(league.phase, "Home"))
	if not league.news.is_empty():
		show_message(str(league.news[-1]["text"]))
	if league.is_fired:
		_offer_new_job()


func _on_start_season() -> void:
	if league.board.is_empty() and not league.staff_recruits:
		UiKit.confirm(self, "No recruits on your board", "Nobody will be recruited for you while the season runs. Your staff can fill the board now, and you can change it whenever you like.", "Let the staff fill it", func() -> void:
			Recruiting.fill_board(league)
			_advance())
		return
	_advance()


func _on_open_portal() -> void:
	var waiting := league.unhappy()
	if waiting.is_empty() or league.talks_left <= 0:
		_advance()
		return
	UiKit.confirm(self, "Open the transfer portal", "%s to leave, and you still have time for %s. They are gone once the portal opens." % [UiKit.plural(waiting.size(), "player") + (" wants" if waiting.size() == 1 else " want"), UiKit.plural(league.talks_left, "talk")], "Open the portal", _advance)


func _on_skip_portal() -> void:
	UiKit.confirm(self, "Skip to next season", "The remaining weeks go by with the points as they are now.", "Skip", func() -> void:
		while league.phase == League.PORTAL:
			league.advance()
		refresh()
		_phase_changed())


## Plays the user's next game and shows it.
func can_watch() -> bool:
	return not league.is_fired and league.phase in [League.SEASON, League.CONFERENCE_WEEK, League.PLAYOFFS] and league.next_game() != null


## Sims up to the day of the user's next game and shows it.
func watch_next() -> void:
	if _simming or not can_watch():
		return
	var fixture := league.next_game()
	await _sim_to(fixture.day)
	if league.day == fixture.day and fixture.result == null:
		watch_pressed.emit(fixture)


func _sim_to_game(fixture: Fixture) -> void:
	await _sim_to(fixture.day + 1)
	game_watched(fixture)


## Tells how the user's game ended and opens its page.
func game_watched(fixture: Fixture) -> void:
	if fixture.result:
		show_message("You %s, %s against %s." % ["won" if fixture.winner() == league.user_team else "lost", TeamForm.score(fixture, league.user_team), fixture.other(league.user_team).school])
		if league.phase in [League.SEASON, League.CONFERENCE_WEEK, League.PLAYOFFS]:
			open_game(fixture)


## Sims a few days at a time so the window keeps responding. The Continue button stops it.
func _sim_to(day: int, until := -1) -> void:
	if _simming:
		return
	_simming = true
	_stop_simming = false
	show_message("")
	var before := league.phase
	var running := func() -> bool: return league.phase in [League.SEASON, League.CONFERENCE_WEEK, League.PLAYOFFS] and league.day < day and league.phase != until
	while running.call() and not _stop_simming:
		var stop := Time.get_ticks_msec() + SIM_BUDGET_MSEC
		while Time.get_ticks_msec() < stop and running.call():
			league.advance()
		if running.call():
			_go_title.text = "Stop here"
			_go_hint.text = "Simming, %s" % UiKit.date(league, league.day)
			_go_hint.visible = true
			_more.disabled = true
			_refresh_date()
			await get_tree().process_frame
			if not is_inside_tree():
				return
	_simming = false
	refresh()
	if league.phase != before:
		_phase_changed()


## After being let go, the user picks one of the schools that would still hire him.
func _offer_new_job() -> void:
	var dialog := AcceptDialog.new()
	dialog.title = "You've been let go"
	dialog.ok_button_text = "Take the job"
	dialog.get_ok_button().theme_type_variation = "MainButton"
	var box := UiKit.column(dialog)
	UiKit.paragraph(box, "The athletic director of %s has lost patience. These schools would like to have you:" % league.user_team.school).custom_minimum_size.x = 528
	var list := ItemList.new()
	list.custom_minimum_size.y = 190
	box.add_child(list)
	var openings := Director.offers(league)
	for team in openings:
		list.add_item("%s   %s, %d overall, %s" % [team.full_name(), team.record_text(), team.overall(), league.conference(team.conference)["short"]], UiKit.team_picture(team, 20))
	list.select(0)
	dialog.confirmed.connect(func() -> void:
		league.take_over(openings[list.get_selected_items()[0]])
		team_changed.emit())
	add_child(dialog)
	dialog.popup_centered(Vector2i(600, 340))
