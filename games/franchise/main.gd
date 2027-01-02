extends Control
## Five franchises in one window: baseball and football, pro and college, and pro basketball. Games are simmed.
## Start options after "--": edition=baseball_pro|baseball_college|football_pro|football_college|basketball_pro team=<id> page=<name>.
## game=<edition> opens the first screen with only that game on it. The engine's menu uses it.

const EDITIONS: Array = [["baseball", false, "Pro baseball"], ["baseball", true, "College baseball"], ["football", false, "Pro football"], ["football", true, "College football"], ["basketball", false, "Pro basketball"]]

var world: World
## The one game the first screen shows, as "football_college". Empty means all of them.
var only := ""
var look: Look
## [name, picture, [page, page...]] with a page as [name, what builds it].
var sections: Array = []
var section := 0
var page := 0
var trail: Array = []
var here: Canvas
var _back: ColorRect
var _frame: Canvas
var _toast: Canvas
var _shown: Callable
var _shown_name := ""
## Where this franchise is saved. Empty means it isn't (only in tests).
var path := ""
var _worn := ""
var _from_gallery := false
## What is being played right now: how far, and where it started.
var _playing := {}
## The game on screen, if one is being watched.
var _watch: Node3D
## The draft on its stage or the depth chart on its field, over the pages.
var _stage: Node3D
var _sharp := []
## How far time may move in one picture, in thousandths of a second.
const BUDGET := 14


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_back = ColorRect.new()
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_back)
	_back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var options := {}
	for word in OS.get_cmdline_user_args():
		if "=" in word:
			options[word.get_slice("=", 0)] = word.get_slice("=", 1)
	get_tree().auto_accept_quit = false
	_from_gallery = "gallery" in OS.get_cmdline_user_args()
	only = options.get("game", "baseball_pro")
	# Started without a game: the gallery is where one is chosen. Tests have a script of their own and stay here.
	if options.is_empty() and get_tree().get_script() == null and gallery() != "":
		to_gallery.call_deferred()
		return
	if options.has("edition"):
		var wanted: String = options["edition"]
		show_world(World.make(wanted.get_slice("_", 0), wanted.ends_with("college"), options.get("team", "")))
		if options.has("page"):
			visit(options["page"])
	else:
		title()


## The first screen.
func title() -> void:
	keep()
	world = null
	path = ""
	trail.clear()
	_worn = ""
	wear(only)
	_open(Office.title)


## The look of a game before a team is chosen.
func wear(edition: String) -> void:
	if look and world == null and _worn == edition:
		return
	_worn = edition
	look = Look.make(edition.get_slice("_", 0), edition.ends_with("college"), _nobody())
	_paper()


func _nobody() -> Club:
	var club := Club.new()
	club.id = "BON"
	club.city = "Bon"
	club.primary = Color("1d3b63")
	club.secondary = Color("d9a441")
	return club


func show_world(new_world: World) -> void:
	world = new_world
	# Leaving it leads to the main menu of its own game.
	only = world.edition()
	dress()
	sections = _sections()
	section = 0
	page = 0
	trail.clear()
	_open(sections[0][2][0][1])


func begin(sport: String, college: bool, team: String, pack := "", rosters := {}) -> void:
	var free: bool = get_meta("sandbox", false)
	set_meta("sandbox", false)
	show_world(World.make(sport, college, team, randi(), pack, rosters))
	world.rng.randomize()
	if free:
		world.sandbox = true
		sections = _sections()
		go(0)
	path = Keeper.new_path(world)
	keep()
	say("Welcome to %s. Your franchise saves itself." % world.user.city)


## Another team is the user's from now on.
func redress() -> void:
	dress()
	sections = _sections()
	visit("Sandbox")


func open_file(from: String) -> void:
	var found := Keeper.load(from)
	if found == null and FileAccess.file_exists(from + ".bak"):
		found = Keeper.load(from + ".bak")
	if found == null:
		say("This franchise can't be opened.")
		return
	path = from
	show_world(found)


func keep() -> void:
	if _watch:
		_watched(false)
	if world and path != "" and not Keeper.save(world, path):
		say("Saving didn't work. Is the disk full?")


func quit() -> void:
	keep()
	get_tree().quit()


## The folder of the launcher with the gallery of all games, or nothing if this game is on the computer without it.
func gallery() -> String:
	var folder := ProjectSettings.globalize_path("res://").path_join("../../launcher").simplify_path()
	return folder if FileAccess.file_exists(folder.path_join("project.godot")) else ""


## Back to the gallery. If this game was started from there, it is still open behind this window.
func to_gallery() -> void:
	if not _from_gallery and OS.create_process(OS.get_executable_path(), ["--path", gallery()]) < 0:
		say("The game gallery could not be started.")
		return
	quit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit()


# Moving time on

## how: "game", "week", "month" or "end". In the summer it does the next thing.
func play(how := "game") -> void:
	if not _playing.is_empty():
		return
	if world.phase in ["season", "playoffs"] and not world.drafting:
		var wrong := Season.trouble(world, world.user)
		if wrong != "":
			visit("Roster")
			say(wrong)
			return
		_playing = {"how": how, "since": world.today, "played": world.user_played(), "phase": world.phase, "all": maxi(world.games.size() - world.cursor, 1), "from": world.cursor}
		if how != "game":
			_wait()
		return
	# Nobody should lose a player because he didn't see the page.
	var waiting := world.unhappy().filter(func(man: Man) -> bool: return not man.id in world.said_no) if world.phase == "signing" else []
	if not waiting.is_empty() and world.talks_left > 0 and int(get_meta("asked", 0)) != world.year:
		set_meta("asked", world.year)
		visit("Home")
		say("%s to leave. Talk to them first, or press again to open the portal." % ("A player wants" if waiting.size() == 1 else "%d players want" % waiting.size()))
		return
	var answer := Season.next(world)
	keep()
	visit("Roster" if "assistant" in answer else "Home")
	if answer != "":
		say(answer)


## Watches the club's next game. Days without one pass first.
func watch() -> void:
	if world.phase not in ["season", "playoffs"] or world.drafting:
		return
	if world.sport == Sport.BASKETBALL and HoopGuest.folder() == "":
		say("The 3D games need BonSports College Basketball GM. Put its folder beside this one.")
		return
	if world.sport in [Sport.BASEBALL, Sport.FOOTBALL, Sport.BASKETBALL]:
		play("eve")


func _start_watching(game: Dictionary) -> void:
	world.live = world.open_play(game, world.phase == "season")
	match world.sport:
		Sport.BASEBALL: _watch = BallWatch.make(world, game)
		Sport.FOOTBALL: _watch = GridWatch.make(world, game)
		_: _watch = HoopWatch.make(world, game)
	_sharp = [get_viewport().msaa_3d, get_viewport().mesh_lod_threshold]
	get_viewport().msaa_3d = Viewport.MSAA_4X
	get_viewport().mesh_lod_threshold = 2.0
	visible = false
	_watch.over.connect(func() -> void: _watched(true))
	add_child(_watch)


## The rest of a watched game is simmed, and the day goes on around it.
func _watched(shows: bool) -> void:
	var seen := _watch
	_watch = null
	seen.finish_game()
	seen.queue_free()
	visible = true
	get_viewport().msaa_3d = _sharp[0]
	get_viewport().mesh_lod_threshold = _sharp[1]
	world.live["watched"] = true
	Season.step(world)
	if shows:
		keep()
		go(0)
		var game := world.last_game
		dive(func(on: Canvas) -> void: Office.box(on, game), "Box score")


## The draft on its stage. gives tells who comes next, more whether others can follow. names and skips: see DraftStage.
func show_stage(gives: Callable, more: bool, names := Callable(), skips := Callable()) -> DraftStage:
	if _stage:
		return _stage
	var made := DraftStage.make(self, gives, more)
	made.names = names
	made.skips = skips
	_set_up(made)
	return made


## The depth chart on a field.
func show_chart() -> FieldChart:
	if _stage or DisplayServer.get_name() == "headless":
		return _stage as FieldChart
	_set_up(FieldChart.make(self))
	return _stage


func _set_up(made: Node3D) -> void:
	_stage = made
	_sharp = [get_viewport().msaa_3d, get_viewport().mesh_lod_threshold]
	get_viewport().msaa_3d = Viewport.MSAA_4X
	get_viewport().mesh_lod_threshold = 2.0
	visible = false
	_stage.over.connect(_off_stage)
	add_child(_stage)


func _off_stage() -> void:
	if _stage == null:
		return
	_stage.queue_free()
	_stage = null
	visible = true
	get_viewport().msaa_3d = _sharp[0]
	get_viewport().mesh_lod_threshold = _sharp[1]
	keep()
	again()


func _wait() -> void:
	var sheet := _canvas(Rect2(0, 0, 1280, 720))
	sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	_playing["sheet"] = sheet
	sheet.paint(func(on: Canvas) -> void:
		on.draw_rect(Rect2(0, 0, 1280, 720), Color(0, 0, 0, 0.72))
		look.say(on, Rect2(0, 270, 1280, 60), world.date_text(world.today, true), look.head, 40, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		look.say(on, Rect2(0, 330, 1280, 40), "%s   %s" % [world.user.full(), world.user.record()], look.strong, 22, look.mark, HORIZONTAL_ALIGNMENT_CENTER)
		Look.bar(on, Rect2(440, 390, 400, 12), (world.cursor - _playing.get("from", 0)) / float(_playing.get("all", 1)) if world.phase == "season" else 1.0, look.mark))
	Press.make(sheet, Rect2(540, 430, 200, 44), "Stop here", func() -> void: _stop(), "main")


func _process(_time: float) -> void:
	if _playing.is_empty():
		return
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < BUDGET:
		if Season.done(world, _playing["how"], _playing["since"], _playing["played"], _playing["phase"]):
			_stop()
			return
		Season.step(world)
	if _playing.has("sheet"):
		(_playing["sheet"] as Canvas).queue_redraw()


func _stop() -> void:
	var was := _playing
	_playing = {}
	if was.has("sheet"):
		(was["sheet"] as Canvas).queue_free()
	keep()
	go(0)
	if was["how"] == "eve":
		var game := Season.todays_game(world)
		if not game.is_empty():
			_start_watching(game)
	elif was["how"] == "game" and world.user_played() > was["played"] and not world.last_game.is_empty():
		var game := world.last_game
		dive(func(on: Canvas) -> void: Office.box(on, game), "Box score")
	elif was["phase"] == "season" and world.phase == "playoffs":
		say("The season is over. The playoffs start now.")
	elif world.drafting:
		say("It's draft day. Pick your players, then the season goes on.")


func dress() -> void:
	_worn = ""
	look = Look.make(world.sport, world.college, world.user)
	_paper()


func _paper() -> void:
	var paint := ShaderMaterial.new()
	var behind := look.backdrop()
	paint.shader = behind[0]
	paint.set_shader_parameter("kind", behind[1])
	paint.set_shader_parameter("main", behind[2])
	paint.set_shader_parameter("second", behind[3])
	for old in _back.get_children():
		old.queue_free()
	var made := look.behind(_back, world)
	paint.set_shader_parameter("photo", made if made else Person.picture("backdrop"))
	paint.set_shader_parameter("moving", 0.0 if DisplayServer.get_name() == "headless" else 1.0)
	_back.material = paint


func _sections() -> Array:
	var ball := world.sport == Sport.BASEBALL
	var team: Array = [["Roster", Shared.roster]]
	if ball:
		team.append_array([["Lineup", Baseball.lineup], ["Pitchers", Baseball.pitchers]])
	elif world.sport == Sport.BASKETBALL:
		team.append_array([["Rotation", Basketball.rotation], ["Game plan", Basketball.plan]])
	else:
		team.append_array([["Depth chart", Football.depth], ["Playbook", BookPages.book], ["Defense", DefensePages.book], ["Game plan", Football.plan]])
	team.append(["Coaches", StaffPage.page])
	var moves: Array = []
	var league: Array = []
	if world.college:
		moves = [["My board", RecruitPages.board], ["Find recruits", RecruitPages.find], ["Battles", RecruitPages.battles], ["Pipelines", RecruitPages.states], ["Classes", RecruitPages.classes], ["Transfers", RecruitPages.transfers], ["Sponsor money", Shared.money]]
		league = [["Conferences", Shared.standings], ["Top 25", Shared.rankings], ["Postseason" if ball else "Playoff", Shared.road], ["Leaders", Shared.leaders], ["Draft class", ClassPages.leaving]]
	else:
		moves = [["Trades", Shared.trades], ["Free agents", Shared.free_agents], ["Draft board" if ball else "Scouting", Shared.draft], ["Budget" if ball else "Salary cap", Shared.money]]
		league = [["Standings", Shared.standings], ["Playoff picture", Shared.road], ["Leaders", Shared.leaders]]
	if Farm.on(world):
		moves.insert(2, ["Contracts", PayPages.page])
		moves.insert(4, ["The draft", DraftPages.year])
	if world.sport == Sport.BASKETBALL:
		league.insert(1, ["Bon Cup", Basketball.cup])
	if ball:
		for i in league.size():
			if league[i][0] == "Leaders":
				league.insert(i + 1, ["Advanced stats", Numbers.page])
				break
	league.append(["Awards", AwardPages.awards])
	league.append_array([["Newspaper", PaperPages.open], ["History", Office.history], ["Rosters and mods", ModPages.running]])
	var made: Array = [["Home", "home", [["Home", look.home]]], ["Team", "team", team], ["Recruiting" if world.college else "Moves", "recruit" if world.college else "moves", moves], ["League", "league", league], ["Schedule", "calendar", [["Schedule", Shared.schedule], ["Last game", func(on: Canvas) -> void:
		if world.last_game.is_empty():
			on.paint(func(to: Canvas) -> void: look.say(to, Shared._space(on), "You haven't played yet.", look.strong, 20, look.quiet, HORIZONTAL_ALIGNMENT_CENTER))
		else:
			Office.box(on, world.last_game)]]]]
	if world.sandbox:
		made.append(["Sandbox", "star", [["Sandbox", SandboxPage.page]]])
	if Farm.on(world):
		made.insert(2, ["Farm", "farm", FarmPages.sections()])
	return made


## Goes to a page by its name.
func visit(wanted: String) -> void:
	for i in sections.size():
		for k in (sections[i][2] as Array).size():
			if (sections[i][2][k][0] as String).to_lower() == wanted.to_lower() or (sections[i][0] as String).to_lower() == wanted.to_lower():
				go(i, k)
				return
	if wanted == "player":
		card(world.user.best())
	elif wanted == "teams":
		choose_team()
	elif wanted == "books":
		dive(BookPages.hire.bind(1), "Offensive coordinators")
	elif wanted == "ahead":
		dive(Office.ahead, "Sim ahead")


func go(new_section: int, new_page := 0) -> void:
	section = new_section
	page = new_page
	trail.clear()
	_open(sections[section][2][page][1])


func _has_front(of: int) -> bool:
	return of != 0 and (sections[of][2] as Array).size() >= (2 if look.has_menus else (3 if look.fronts else 100))


## Opens a section: its menu where the look has one, or its first page.
func enter(new_section: int) -> void:
	if not _has_front(new_section):
		go(new_section)
		return
	section = new_section
	page = -1
	trail.clear()
	_open(look.menu)


## A page on top of this one, with a way back.
func dive(builds: Callable, called := "Player card") -> void:
	trail.append([_shown, _shown_name])
	_shown_name = called
	_open(builds)


func back() -> void:
	if not _playing.is_empty():
		_stop()
	elif not trail.is_empty():
		var last: Array = trail.pop_back()
		_shown_name = last[1]
		_open(last[0])
	elif world and section != 0:
		if page >= 0 and _has_front(section):
			enter(section)
		else:
			go(0)


func top_name() -> String:
	return _shown_name


func card(man: Man) -> void:
	# Somebody who can still be recruited has a page of his own.
	if world.college and world.race_of(man) and (man in world.recruits or man in world.portal):
		dive(func(on: Canvas) -> void: RecruitPages.one_man(on, man), "Recruit")
	else:
		dive(func(on: Canvas) -> void: Shared.player(on, man))


func again() -> void:
	_open(_shown, false)


func _canvas(place: Rect2) -> Canvas:
	var made := Canvas.new()
	made.app = self
	made.world = world
	made.club = world.user if world else _nobody()
	made.look = look
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(made)
	made.position = place.position
	made.size = place.size
	return made


func _open(builds: Callable, moves := true) -> void:
	_shown = builds
	for old: Canvas in [here, _frame, _toast]:
		if is_instance_valid(old):
			old.queue_free()
			remove_child(old)
	_toast = null
	here = _canvas(Rect2(0, 0, 1280, 720))
	_frame = _canvas(Rect2(0, 0, 1280, 720))
	if world:
		here.position.y = look.down
		look.frame(_frame)
	builds.call(here)
	# A wall of pictures comes up tile by tile, every other page slides in whole.
	if moves and not (world and page < 0 and trail.is_empty()):
		Motion.enter(here, look.comes_from)


func names() -> Array:
	return (sections[section][2] as Array).map(func(one: Array) -> String: return one[0])


func say(words: String) -> void:
	if is_instance_valid(_toast):
		_toast.queue_free()
	_toast = _canvas(Rect2(340, 330, 600, 64))
	var mine := _toast
	mine.paint(func(on: Canvas) -> void:
		on.draw_rect(Rect2(0, 0, 600, 64), Color("0b0d11"))
		on.draw_rect(Rect2(0, 0, 6, 64), look.mark)
		look.say(on, Rect2(24, 0, 560, 64), words, look.strong, 17, Color.WHITE))
	# The clock belongs to the message, so it stops when the message goes.
	var clock := mine.create_tween()
	clock.tween_interval(3.2)
	clock.tween_callback(mine.queue_free)


func choose_team() -> void:
	dive(func(on: Canvas) -> void: Shared.teams(on), "Teams")


func _unhandled_input(event: InputEvent) -> void:
	if _watch or _stage:
		pass
	elif event.is_action_pressed("ui_cancel"):
		back()
	elif world == null or not _playing.is_empty():
		pass
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_Q, KEY_E]:
			var pages: int = (sections[section][2] as Array).size()
			go(section, posmod(page + (1 if event.keycode == KEY_E else -1), pages))
		elif event.keycode in [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6] and event.keycode - KEY_1 < sections.size():
			enter(event.keycode - KEY_1)
		elif event.keycode == KEY_SPACE:
			play()
	if event is InputEventKey and event.pressed and event.keycode == KEY_F11:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
