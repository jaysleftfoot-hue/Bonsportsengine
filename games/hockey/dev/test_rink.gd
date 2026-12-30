class_name TestRink
extends Node3D
## The test rink: one situation set up exactly, as often as needed, seen from anywhere and at any speed. Only in dev mode, see DevMode.
##   godot --path . res://dev/test_rink.tscn -- dev kind=check by.weight=104 angle=180          in the window
##   godot --headless --path . res://dev/test_rink.tscn -- dev kind=check times=200             only the numbers
##   ... --fixed-fps 60 --write-movie <file.avi> ... film=side:1,close:0.2 stills=<folder>      a film, each part a view and a speed
##   godot --headless --path . res://dev/test_rink.tscn -- dev minutes=5                        other men and speeds every minute
## All the words of a setup are in TestSetup. "Copy setup" on the rink gives them for what is on screen.

signal left

const SPEEDS: Array[float] = [1.0, 0.5, 0.25, 0.1]
## Where from: round him, up from the ice (both in degrees), and how far away.
const VIEWS := {"side": Vector3(0, 14, 9), "close": Vector3(35, 10, 4.5), "behind": Vector3(90, 14, 6), "front": Vector3(-90, 12, 6), "top": Vector3(0, 85, 12), "wide": Vector3(0, 30, 22), "row": Vector3(90, 22, 17), "men": Vector3(90, 16, 11), "yard": Vector3(55, 26, 17)}
## A film shows this much of it, in seconds of the game, unless "long=6" says otherwise.
const FILMS := 2.8

var what := TestSetup.new()

var _league: League
var _home: Team
var _away: Team
var _view: LiveMatch3D
var _camera := Camera3D.new()
var _speed := 1.0
var _paused := false
var _angle := VIEWS["side"]
var _middle := Vector3.INF
var _hud: CanvasLayer
var _says: Label
var _many: Label
var _title: Label
var _sliders := {}
var _hold: Button
var _signs: Array[Label3D] = []

## For every joint that went past what a body can do: in how many pictures and how far, in degrees. See _watch().
var broken := {}
var pictures := 0
var _watched := {}
var long := 0.0


func _ready() -> void:
	var given := OS.get_cmdline_user_args()
	what.read(given)
	_league = LeagueLoader.new().load_pack(LeagueLoader.DEFAULT_PACK, 9)
	_home = _league.teams[0]
	_away = _league.teams[1]
	var asked := {}
	for word in given:
		asked[word.get_slice("=", 0)] = word.get_slice("=", 1)
	if asked.has("minutes"):
		_soak(int(asked["minutes"]), int(asked.get("share", "60")))
		get_tree().quit()
		return
	if asked.has("times"):
		print(what.words())
		print(what.many(_home, _away, _league.rules, int(asked["times"])))
		get_tree().quit()
		return
	_camera.fov = 36
	add_child(_camera)
	_view = LiveMatch3D.new()
	_view.is_test = true
	_view._home = _home
	_view._away = _away
	_view._sponsors = Sponsors.complete(_league.sponsors)
	_view.sim = TestDirector.make(_home, _away, _league.rules, what)
	add_child(_view)
	_view.set_process(false)
	_view._tv.process_mode = Node.PROCESS_MODE_DISABLED
	for layer: CanvasLayer in _view.find_children("*", "CanvasLayer", true, false):
		layer.hide()
	_build()
	restart()
	long = float(asked.get("long", "0"))
	if asked.has("film"):
		_film.call_deferred(str(asked["film"]), str(asked.get("stills", "")), str(asked.get("title", "")))


## New men, speeds and directions every minute, tried over and over until the next. "share" is how long a minute is, in seconds.
func _soak(minutes: int, share: int) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = what.seed_number
	what.kind = "lanes"
	what.vary = "random"
	var all := 0
	for minute in minutes:
		what.shuffle(dice)
		what.seed_number += 100000
		var lines := what.tally(_home, _away, _league.rules, 0, share * 1000)
		all += what.tries
		print("\nMINUTE %d: from %d degrees, %s, %d tries" % [minute + 1, int(what.angle), "he sees it" if what.sees == "yes" else "he doesn't see it", what.tries])
		print(what.in_words(lines, what.tries))
		print("ODD: ", what.odd if not what.odd.is_empty() else "nothing")
	print("\nALL: %d rounds of %d hits" % [all, what.lanes])


## From the start again, with whatever is set now.
func restart() -> void:
	_view.sim = TestDirector.make(_home, _away, _league.rules, what)
	# Whoever was dressed the last time and isn't now must not be left standing on the ice.
	for figure: SkaterFigure in _view._figures.values():
		figure.hide()
	_view._time = 0.0
	for side in 2:
		for player: Player in _view.sim.dressed[side]:
			if not _view._figures.has(player.id):
				# Somebody else is dressed with this seed.
				var figure := SkaterFigure.new()
				figure.side = side
				figure.setup(_home if side == 0 else _away, side == 0, player.position == "G", _view._prints)
				_view.add_child(figure)
				_view._figures[player.id] = figure
				figure.become(player)
	for one in _game().turners:
		(_view._figures[one["man"].player.id] as SkaterFigure).become(one["man"].player)
		_watch(_view._figures[one["man"].player.id], str(one["man"].player.number))
	for pair in _game().pairs:
		for man: LiveGame.Man in pair:
			(_view._figures[man.player.id] as SkaterFigure).become(man.player)
			_watch(_view._figures[man.player.id], str(man.player.number))
	_view._replays.jump()
	_view._crew.place(_view.sim)
	_middle = Vector3.INF
	for side in 2:
		for player: Player in _view.sim.dressed[side]:
			(_view._figures[player.id] as SkaterFigure).show()
	_view._draw_state(0.0)
	_write_signs()


## Writes down how far any joint of his ever goes past what a body can do. See TrueJoints.
func _watch(figure: SkaterFigure, who: String) -> void:
	if _watched.has(figure):
		return
	_watched[figure] = who
	figure.posed.connect(func() -> void:
		var past := TrueJoints.broken(figure._skeleton)
		if not figure.has_no_stick():
			var deep := TrueJoints.stick_in(figure._skeleton, figure._footing)
			for part: String in deep:
				past["own stick in " + part + (" down, cm" if figure._footing.is_down else " up, cm")] = deep[part] * 100.0
		pictures += 1
		for joint: String in past:
			if past[joint] > 3.0:
				var worst: Array = broken.get_or_add(joint, [0, 0.0])
				worst[0] += 1
				worst[1] = maxf(worst[1], past[joint]))


func _game() -> TestGame:
	return _view.sim.live as TestGame


func _process(delta: float) -> void:
	if _view == null:
		return
	if not _paused:
		_run(minf(delta, 0.05) * _speed)
	_look(delta)
	_turn_signs()
	if _says and _hud.visible:
		_tell()


func _run(seconds: float) -> void:
	# No replays here: whoever wants to see it again starts it again.
	_view._replays._starts_in = -1.0
	_view._process(seconds)


## The camera stays with the one who is hit, or with the puck.
func _look(delta: float) -> void:
	var game := _game()
	var at := Vector3(game.puck.pos.x, 0, game.puck.pos.z)
	if not game.turners.is_empty():
		at = Vector3.ZERO
		for one in game.turners:
			at += (_view._figures[one["man"].player.id] as Node3D).position / game.turners.size()
	if not game.pairs.is_empty():
		at = Vector3.ZERO
		for pair in game.pairs:
			at += ((_view._figures[pair[1].player.id] as Node3D).position * 0.65 + (_view._figures[pair[0].player.id] as Node3D).position * 0.35) / game.pairs.size()
	at.y = 0.85
	_middle = at if _middle == Vector3.INF else _middle.lerp(at, 1.0 - exp(-8.0 * delta * maxf(_speed, 0.2)))
	var turned := Basis(Vector3.UP, deg_to_rad(_angle.x)) * Basis(Vector3.RIGHT, -deg_to_rad(_angle.y))
	_camera.look_at_from_position(_middle + turned * Vector3(0, 0, _angle.z), _middle, Vector3.UP if _angle.y < 84.0 else turned * Vector3.UP)
	_camera.make_current()


func _tell() -> void:
	var game := _game()
	var words := "Seed %d   %.2f s   %.1f ms a frame" % [what.seed_number, game.played, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0]
	if game.in_lanes:
		for lane in game.pairs.size():
			words += "\n\n%d. %s" % [lane + 1, _sign_of(lane)]
		_says.text = words
		return
	if not game.pairs.is_empty():
		words += "\n%.1f m apart" % game.pairs[0][0].pos.distance_to(game.pairs[0][1].pos)
	var came := TestSetup.outcome(game)
	if not came.is_empty():
		words += "\n\nHIT: %s\nForce %.1f m/s\nMet at %.1f m/s\nCaught %d%% of him\nInjury %.1f of usual, seriousness %d%%\n%s%s" % [
			str(came["kind"]).to_upper(), came["force"], came["speed"], roundi(came["contact"] * 100.0), came["hurts"], roundi(came["severity"] * 100.0),
			"Knocked down" if _is_down() else "Stays up", "" if came["foul"] == "" else "\nFoul: " + came["foul"]]
	_says.text = words


func _is_down() -> bool:
	return _game().pairs.any(func(pair: Array) -> bool: return pair[1].falls > 0)


## What is tried in a lane, and what came of it.
func _sign_of(lane: int) -> String:
	var pair: Array = _game().pairs[lane]
	var words := "" if what.vary == "" else "%d kg on %d kg, %.1f m/s" % [what.drawn[lane]["by"]["weight"], what.drawn[lane]["on"]["weight"], what.drawn[lane]["by_speed"]] if what.vary == "random" else "%s %s" % [TestSetup.VARIES[what.vary], str(snappedf(what.value_in(lane), 0.1))]
	var came := TestSetup.outcome(_game(), pair[0])
	if not came.is_empty():
		words += "\n%s, force %.1f\n%s" % [str(came["kind"]).capitalize(), came["force"], "Down" if pair[1].falls > 0 else "Stays up"]
	return words


## A sign over each of the men who are hit.
func _write_signs() -> void:
	for sign in _signs:
		sign.queue_free()
	_signs.clear()
	if not _game().in_lanes:
		return
	for lane in maxi(_game().pairs.size(), _game().turners.size()):
		var sign := Label3D.new()
		sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sign.no_depth_test = true
		sign.pixel_size = 0.0045
		sign.font_size = 48
		sign.outline_size = 14
		sign.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		if not _game().pairs.is_empty():
			sign.position = Vector3(_game().pairs[lane][1].pos.x, 2.15, _game().pairs[lane][1].pos.y)
		add_child(sign)
		_signs.append(sign)
	_turn_signs()


func _turn_signs() -> void:
	for lane in _signs.size():
		if not _game().turners.is_empty():
			var one: Dictionary = _game().turners[lane]
			_signs[lane].position = (_view._figures[one["man"].player.id] as Node3D).position + Vector3(0, 2.1, 0)
			_signs[lane].text = "Agility %d" % roundi(what.value_in(lane))
			for i in one["took"].size():
				_signs[lane].text += "\n%s in %.2f s" % ["Round" if i == 0 else "Quarter", one["took"][i]]
			continue
		_signs[lane].text = _sign_of(lane)


# --- What is on screen ---

func _build() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 20
	add_child(_hud)
	var whole := MarginContainer.new()
	whole.theme = UiKit.make_theme()
	whole.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	whole.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for edge in ["left", "right", "top", "bottom"]:
		whole.add_theme_constant_override("margin_" + edge, 8)
	_hud.add_child(whole)
	var row := UiKit.row(whole, 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var area := ScrollContainer.new()
	area.custom_minimum_size.x = 300
	area.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(area)
	var side := UiKit.column(area, 6)
	var first := UiKit.panel(side, "Test")
	var kinds: Array = TestSetup.KINDS.values()
	var pick := UiKit.option(first, kinds, func(index: int) -> void:
		what.kind = TestSetup.KINDS.keys()[index]
		restart())
	pick.select(TestSetup.KINDS.keys().find(what.kind))
	var differ := UiKit.option(first, TestSetup.VARIES.values(), func(index: int) -> void:
		what.vary = TestSetup.VARIES.keys()[index]
		# From least to most of whatever it is.
		var about: Array = TestSetup.ABOUT[what.vary.get_slice(".", 1)] if what.vary.contains(".") else TestSetup.MEETING.get(what.vary, ["", 0.0, 0.0])
		what.least = about[1]
		what.most = about[2]
		restart())
	differ.select(TestSetup.VARIES.keys().find(what.vary))
	differ.tooltip_text = "Side by side: what is different from lane to lane"
	for key: String in TestSetup.MEETING:
		_slider(first, TestSetup.MEETING[key], what.get(key), 0.1 if key != "angle" else 5.0, func(value: float) -> void: what.set(key, value))
	var sees := UiKit.option(first, ["Doesn't see it", "Sees it coming", "His own sense"], func(index: int) -> void:
		what.sees = ["no", "yes", ""][index]
		restart())
	sees.select(["no", "yes", ""].find(what.sees))
	for who: Array in [["Hitter", what.by], ["Man with the puck", what.on]]:
		var box := UiKit.panel(side, who[0])
		for key: String in TestSetup.ABOUT:
			_slider(box, TestSetup.ABOUT[key], who[1][key], 1.0, func(value: float) -> void: who[1][key] = int(value))
	var middle := UiKit.column(row, 4)
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.spacer(middle)
	var bar := UiKit.row(middle, 4)
	UiKit.button(bar, "Again", restart).tooltip_text = "The same once more (R)"
	UiKit.button(bar, "Next seed", _next).tooltip_text = "The same setup with other luck (N)"
	_hold = UiKit.button(bar, "Pause", _pause)
	_hold.tooltip_text = "Space"
	UiKit.button(bar, "Step", _one).tooltip_text = "One sixtieth of a second (.)"
	for speed in SPEEDS:
		UiKit.button(bar, "%s×" % str(speed), func() -> void: _speed = speed)
	var views := UiKit.row(middle, 4)
	for view: String in VIEWS:
		UiKit.button(views, view.capitalize(), func() -> void: _angle = VIEWS[view])
	var tools := UiKit.row(middle, 4)
	UiKit.button(tools, "Try 100 times", _try)
	UiKit.button(tools, "Copy setup", func() -> void: DisplayServer.clipboard_set(what.words()))
	UiKit.button(tools, "Picture", _picture).tooltip_text = "Saved in the game's own folder, under dev"
	UiKit.button(tools, "Labels", _view._turn_heads)
	UiKit.button(tools, "Hide (H)", func() -> void: _hud.hide())
	UiKit.button(tools, "Leave", func() -> void: left.emit())
	var right := UiKit.column(row, 6)
	right.custom_minimum_size.x = 250
	right.size_flags_horizontal = Control.SIZE_SHRINK_END
	_says = UiKit.label(UiKit.panel(right, "What happened"), "", UiKit.SMALL)
	_many = UiKit.label(UiKit.panel(right, "Many tries"), "Not tried yet", UiKit.SMALL)
	for text: Label in [_says, _many]:
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _slider(parent: Node, about: Array, value: float, step: float, change: Callable) -> void:
	var row := UiKit.row(parent, 6)
	var title := UiKit.label(row, "", UiKit.SMALL)
	title.custom_minimum_size.x = 150
	var slider := HSlider.new()
	slider.min_value = about[1]
	slider.max_value = about[2]
	slider.step = step
	slider.value = value
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(slider)
	var write := func(now: float) -> void: title.text = "%s: %s" % [about[0], str(snappedf(now, step))]
	write.call(value)
	slider.value_changed.connect(func(now: float) -> void:
		write.call(now)
		change.call(now))
	slider.drag_ended.connect(func(changed: bool) -> void:
		if changed:
			restart())


func _next() -> void:
	what.seed_number += 1
	what.drawn.clear()
	restart()


func _pause() -> void:
	_paused = not _paused
	_hold.text = "Play" if _paused else "Pause"


func _one() -> void:
	if not _paused:
		_pause()
	_run(1.0 / 60.0)


func _try() -> void:
	_many.text = "Trying..."
	await get_tree().process_frame
	await get_tree().process_frame
	_many.text = what.many(_home, _away, _league.rules, 100)
	restart()


func _picture() -> void:
	var was := _hud.visible
	_hud.hide()
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://dev")
	get_viewport().get_texture().get_image().save_png("user://dev/rink_%d.png" % Time.get_ticks_msec())
	_hud.visible = was


func _unhandled_input(event: InputEvent) -> void:
	if _hud == null:
		return
	if event is InputEventMouseMotion and (event as InputEventMouseMotion).button_mask != 0:
		_angle.x -= (event as InputEventMouseMotion).relative.x * 0.4
		_angle.y = clampf(_angle.y + (event as InputEventMouseMotion).relative.y * 0.3, 1.0, 89.0)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_angle.z = maxf(_angle.z * 0.9, 1.5)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_angle.z = minf(_angle.z * 1.1, 40.0)
	elif event is InputEventKey and event.pressed and not event.is_echo():
		match (event as InputEventKey).keycode:
			KEY_SPACE:
				_pause()
			KEY_PERIOD:
				_one()
			KEY_R:
				restart()
			KEY_N:
				_next()
			KEY_H:
				_hud.visible = not _hud.visible
			KEY_ESCAPE:
				left.emit()
			_:
				return
		get_viewport().set_input_as_handled()


# --- Films ---

## "side:1,close:0.2" shows it from the side at full speed, then close up at a fifth of it, and closes the game.
func _film(parts: String, stills: String, title: String) -> void:
	_hud.hide()
	set_process(false)
	var layer := CanvasLayer.new()
	add_child(layer)
	_title = UiKit.label(layer, title, 30, Color.WHITE)
	_title.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 34)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_constant_override("outline_size", 10)
	_title.add_theme_color_override("font_outline_color", Color.BLACK)
	var shown := 0
	for part in parts.split(","):
		_angle = VIEWS[part.get_slice(":", 0)]
		_speed = float(part.get_slice(":", 1))
		restart()
		var gone := 0.0
		if _speed < 0.6:
			# In slow motion only from just before they meet.
			while gone < 0.7:
				_run(1.0 / 60.0)
				gone += 1.0 / 60.0
		while gone < (long if long > 0.0 else FILMS * (1.0 if _speed > 0.6 else 0.8)):
			var step := _speed / 60.0
			gone += step
			_run(step)
			_look(1.0 / 60.0)
			_turn_signs()
			await get_tree().process_frame
			shown += 1
			if stills != "" and shown % (6 if _speed > 0.6 else 15) == 0:
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(stills.path_join("%s_%03d.png" % [part.replace(":", "_"), shown]))
		for one in _game().turners:
			print("turner: ", one["took"], " spin at most ", one.get("most", 0.0))
		print("%s: %s, down %s" % [part, str(TestSetup.outcome(_game())), str(_is_down())])
	print("past what a body can do, of %d: %s" % [pictures, str(broken)])
	get_tree().quit()
