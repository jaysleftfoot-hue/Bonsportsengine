extends Control
## The app's root: holds the current league and switches between screens.

var _league: League
## The file of the league being played. It is chosen when a new league is first saved.
var _save_path := ""
var _screen: Node
## The size the 3D match was laid out for, from the project settings.
var _match_size := Vector2i.ZERO


func _ready() -> void:
	_match_size = get_window().content_scale_size
	get_window().min_size = Vector2i(960, 540)
	UiKit.load_options()
	get_window().title = ": ".join(MainMenu.GAME).to_upper()
	get_window().size_changed.connect(_fit)
	add_child(Portraits.new())
	show_menu()


## The main menu, in the colors of the team of the league saved last.
func show_menu() -> void:
	_league = null
	_save_path = ""
	var menu := MainMenu.new()
	menu.card = Saves.latest()
	if menu.card.is_empty():
		menu.guest = LeagueLoader.new().example_team(LeagueLoader.DEFAULT_PACK)
	theme = UiKit.make_theme(menu.team())
	menu.continue_pressed.connect(_load.bind(menu))
	menu.new_pressed.connect(func() -> void: show_start())
	menu.load_pressed.connect(show_load)
	menu.mods_pressed.connect(func() -> void: show_mods(LeagueLoader.DEFAULT_PACK, show_menu))
	menu.settings_pressed.connect(func() -> void: show_settings(LeagueLoader.DEFAULT_PACK, show_menu))
	menu.quit_pressed.connect(get_tree().quit)
	_show(menu)


func show_load() -> void:
	var list := LoadScreen.new()
	list.closed.connect(show_menu)
	list.chosen.connect(_load.bind(list))
	_show(list)


## Opens a save. `screen` is the one it was chosen on, which says so when the file can't be read.
func _load(path: String, screen: Node) -> void:
	screen.show_message("Loading...")
	# So that the words are on the screen while the game is busy.
	await get_tree().process_frame
	await get_tree().process_frame
	if screen != _screen:
		return
	var loaded := League.load_save(path)
	if loaded == null:
		screen.show_message("That save could not be read.")
		return
	_save_path = Saves.path_for(path)
	_league = loaded
	show_hub("This is a backup. Saving keeps it as a league of its own." if Saves.is_backup(path) else "")


## A new league. `new_league` is one that is ready except for choosing a team, or null, and `pack` the one to start with.
func show_start(new_league: League = null, pack := "") -> void:
	_league = null
	_save_path = ""
	theme = UiKit.make_theme()
	var start := StartScreen.new()
	start.ready_league = new_league
	start.pack = pack
	start.league_ready.connect(_on_league_ready)
	start.back_pressed.connect(show_menu)
	start.mods_pressed.connect(func(chosen: String) -> void: show_mods(chosen, func() -> void: show_start(null, chosen)))
	_show(start)
	DevMode.offer(start, show_test_rink)


## Only in dev mode.
func show_test_rink() -> void:
	var rink := TestRink.new()
	rink.left.connect(show_start)
	_show(rink)


func _unhandled_key_input(event: InputEvent) -> void:
	if _screen is StartScreen and DevMode.is_key(event):
		DevMode.turn()
		show_start()


func show_hub(message := "") -> void:
	Portraits.odds = _league.odds
	theme = UiKit.make_theme(_league.user_team)
	var hub := HubScreen.new()
	hub.league = _league
	hub.watch_pressed.connect(show_match)
	hub.test_game_pressed.connect(show_test_game)
	hub.draft_show_pressed.connect(show_draft)
	hub.save_pressed.connect(func() -> void:
		if _save_path == "":
			_save_path = Saves.new_path()
		var error := Saves.save(_league, _save_path)
		hub.show_message("Saved." if error == OK else "Could not save: " + error_string(error)))
	hub.menu_pressed.connect(show_menu)
	hub.settings_pressed.connect(func() -> void: show_settings(_league.pack, show_hub))
	hub.team_changed.connect(show_hub)
	_show(hub)
	hub.show_message(message)


## Bringing in other leagues, players and pictures, without a league being played.
func show_mods(pack: String, back: Callable) -> void:
	show_settings(pack, back, true)


## `pack` is the league pack that a new league would use, and `back` shows the screen it was opened from.
func show_settings(pack: String, back: Callable, only_mods := false) -> void:
	var settings := SettingsScreen.new()
	settings.league = _league
	settings.pack = pack if pack != "" else LeagueLoader.DEFAULT_PACK
	settings.only_mods = only_mods
	settings.closed.connect(func() -> void:
		# Team pictures may have changed.
		Portraits.forget()
		back.call())
	settings.look_changed.connect(func() -> void:
		theme = UiKit.make_theme(_league.user_team if _league else null)
		_fit()
		show_settings(settings.pack, back, only_mods))
	settings.league_built.connect(func(built: League) -> void: show_start(built))
	settings.backup_loaded.connect(func(loaded: League) -> void:
		# Loaded from the main menu it becomes a league of its own. In the office it replaces the one being played.
		_league = loaded
		show_hub("The backup is loaded. Save to keep it."))
	_show(settings)


## A game of the schedule, played while it is watched. How it ends is what counts.
func show_match(fixture: Fixture) -> void:
	Portraits.rest()
	_dress_for_tv()
	var luck := RandomNumberGenerator.new()
	luck.seed = _league.luck.randi()
	var view := LiveMatch3D.new()
	view.opening = Opening.plan(_league, fixture)
	view.on_tv = Networks.plan(_league, fixture)
	view.setup(fixture.home, fixture.away, _league.live_rules(fixture), luck, Sponsors.for_arena(_league.sponsors, fixture.home, _league.teams))
	view.finished.connect(func(result: GameResult) -> void:
		_league.keep(fixture, result)
		_league.sim_day()
		PaperTab.waiting = fixture
		show_hub())
	_show(view)


## The draft on its stage, until it's the user's turn or he has seen enough.
func show_draft(own: Array[Dictionary]) -> void:
	var stage := DraftShow.make(_league, own)
	stage.theme = theme
	stage.over.connect(func() -> void:
		show_hub()
		(_screen as HubScreen).open_tab("Draft"))
	_show(stage)


## A friendly between the same two teams: it has its own luck and nothing in the league is touched.
func show_test_game(home: Team, away: Team) -> void:
	Portraits.rest()
	_dress_for_tv()
	var luck := RandomNumberGenerator.new()
	luck.randomize()
	var view := LiveMatch3D.new()
	view.is_test = true
	view.on_tv = LiveTv.plan_for(_league, home)
	view.setup(home, away, _league.rules, luck, Sponsors.for_arena(_league.sponsors, home, _league.teams))
	view.left.connect(func() -> void: show_hub())
	_show(view)


## A match on TV has the graphics of the network, so it never takes the theme of the menus.
func _dress_for_tv() -> void:
	theme = UiKit.make_theme(_league.user_team, MenuLook.DEFAULT)


func _on_league_ready(league: League) -> void:
	_league = league
	show_hub()


## The menus choose their own size. The match keeps the one from the project settings.
func _fit() -> void:
	if _screen is LiveMatch3D or _screen is TestRink or _screen is DraftShow:
		get_window().content_scale_size = _match_size
	else:
		UiKit.fit_window(get_window())


func _show(screen: Node) -> void:
	if _screen:
		_screen.queue_free()
	_screen = screen
	_fit()
	add_child(screen)
	if screen is Control:
		(screen as Control).set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)