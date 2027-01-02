extends Control
## The app's root: holds the current league and switches between screens.

const SAVE_PATH := "user://saves/league.json"

var _league: League
var _screen: Node


func _ready() -> void:
	get_window().min_size = Vector2i(960, 540)
	UiKit.load_options()
	add_child(Portraits.new())
	get_window().size_changed.connect(_fit)
	if GuestGame.asked() != "":
		_show_guest(GuestGame.read(GuestGame.asked()))
	else:
		show_start()


## A game from another program. When it is over, or the window is closed, this one ends too.
func _show_guest(guest: GuestGame) -> void:
	if guest == null:
		get_tree().quit(1)
		return
	if DisplayServer.get_name() == "headless":
		# A test of the other game: nobody looks.
		get_tree().quit(guest.write(guest.play(guest.data.get("by_odds", false))))
		return
	var window := get_window()
	window.title = "%s at %s" % [guest.fixture.away.full_name(), guest.fixture.home.full_name()]
	theme = UiKit.make_theme(guest.league.user_team)
	# The first picture of the arena takes a while, so this stays in front until it is there.
	var front := CanvasLayer.new()
	front.layer = 100
	add_child(front)
	var back := ColorRect.new()
	back.color = Color("0b0c10")
	front.add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.theme = theme
	var word := UiKit.headline(back, "%s\nLoading the arena..." % window.title, UiKit.TITLE)
	word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	word.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	word.grow_horizontal = Control.GROW_DIRECTION_BOTH
	for i in 3:
		await get_tree().process_frame
	var view := guest.view()
	var leave := func() -> void:
		get_tree().quit(guest.write(view.sim))
	view.finished.connect(func(_result: GameResult) -> void: leave.call())
	get_tree().auto_accept_quit = false
	window.close_requested.connect(leave)
	_show(view)
	var looks := Timer.new()
	looks.timeout.connect(func() -> void:
		if guest.is_stopped():
			leave.call())
	add_child(looks)
	looks.start(0.5)
	while view._settles > 0:
		await get_tree().process_frame
	front.queue_free()


func show_start(rosters := {}) -> void:
	_league = null
	theme = UiKit.make_theme()
	var start := StartScreen.new()
	start.rosters = rosters
	start.mods_pressed.connect(show_mods)
	start.can_continue = FileAccess.file_exists(SAVE_PATH)
	start.league_ready.connect(_on_league_ready)
	start.continue_pressed.connect(func() -> void:
		var loaded := League.load_save(SAVE_PATH)
		if loaded:
			_on_league_ready(loaded)
		else:
			start.show_error("That save could not be read."))
	start.settings_pressed.connect(show_settings)
	_show(start)


func show_hub(message := "", tab := "Home") -> void:
	theme = UiKit.make_theme(_league.user_team)
	var hub := HubScreen.new()
	hub.league = _league
	hub.first_tab = tab
	hub.save_pressed.connect(func() -> void:
		var error := _league.save(SAVE_PATH)
		hub.show_message("Saved." if error == OK else "Could not save: " + error_string(error)))
	hub.menu_pressed.connect(func() -> void: show_start())
	hub.settings_pressed.connect(show_settings)
	hub.gym_pressed.connect(show_gym)
	hub.watch_pressed.connect(show_live)
	hub.team_changed.connect(func() -> void: show_hub("Welcome to %s." % _league.user_team.school))
	hub.colors_changed.connect(func() -> void: show_hub("", "Sandbox"))
	_show(hub)
	if message != "":
		hub.show_message(message)


func show_settings() -> void:
	var settings := SettingsScreen.new()
	settings.league = _league
	settings.closed.connect(func() -> void:
		if _league:
			show_hub()
		else:
			show_start())
	settings.mods_pressed.connect(show_mods)
	settings.look_changed.connect(func() -> void:
		theme = UiKit.make_theme(_league.user_team if _league else null)
		_fit()
		show_settings())
	_show(settings)


## Leagues, players and logos that people bring themselves.
func show_mods() -> void:
	var mods := ModsScreen.new()
	mods.league = _league
	mods.save_path = SAVE_PATH
	mods.closed.connect(func() -> void:
		if _league:
			show_hub()
		else:
			show_start())
	mods.start_wanted.connect(func(rosters: Dictionary) -> void: show_start(rosters))
	mods.rosters_replaced.connect(func(text: String) -> void: show_hub(text, "Roster"))
	_show(mods)


## The home court in 3D, to walk around and shoot in.
func show_gym() -> void:
	var gym := GymScreen.new()
	gym.league = _league
	gym.left.connect(func() -> void: show_hub())
	_show(gym)


## A game played in 3D. Afterwards the day goes on with its result.
func show_live(fixture: Fixture) -> void:
	_league.get_ready(fixture)
	var view := LiveView.new()
	view.league = _league
	view.fixture = fixture
	view.game_seed = randi()
	view.finished.connect(func(result: GameResult) -> void:
		_league.watched[fixture] = result
		_league.advance()
		show_hub()
		(_screen as HubScreen).game_watched(fixture))
	_show(view)


func _on_league_ready(league: League) -> void:
	_league = league
	show_hub()


func _fit() -> void:
	UiKit.fit_window(get_window())


func _show(screen: Node) -> void:
	if _screen:
		_screen.queue_free()
	_screen = screen
	_fit()
	add_child(screen)
	if screen is Control:
		(screen as Control).set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
