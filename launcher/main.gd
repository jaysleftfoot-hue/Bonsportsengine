extends Control
## Starts both games and the engine's own tools. Each game runs as a program of its own: both have classes with the same
## names, so they can't be open in one.

const INK := Color(0.93, 0.95, 0.98)
const DIM := Color(0.62, 0.69, 0.78)
const BACK := Color(0.05, 0.07, 0.11)
const HOCKEY := Color(0.20, 0.52, 0.86)
const BASKETBALL := Color(0.90, 0.46, 0.16)
const STAGE := "res://bse_sport/stage.tscn"
const KEPT := "user://settings.cfg"
const SIZES: Array[String] = ["1280x720", "1920x1080", "2560x1440"]

var full := false
var size_wanted := "1280x720"
var facts := false
var _page: VBoxContainer
var _note: Label
var _open := {}
var _shot := ""


func _ready() -> void:
	var kept := ConfigFile.new()
	if kept.load(KEPT) == OK:
		full = kept.get_value("video", "full", full)
		size_wanted = kept.get_value("video", "size", size_wanted)
		facts = kept.get_value("engine", "facts", facts)
	theme = _look()
	var back := ColorRect.new()
	back.color = BACK
	back.set_anchors_preset(PRESET_FULL_RECT)
	add_child(back)
	var strip := ColorRect.new()
	strip.color = HOCKEY
	strip.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE)
	strip.offset_right = 10
	add_child(strip)
	var other := ColorRect.new()
	other.color = BASKETBALL
	other.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE)
	other.anchor_top = 0.5
	other.offset_right = 10
	add_child(other)
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	column.offset_left = 72
	column.offset_right = -72
	column.offset_top = 48
	column.offset_bottom = -32
	column.add_theme_constant_override("separation", 6)
	add_child(column)
	_words(column, "BON SPORTS", 52, INK)
	_words(column, Bse.POWERED, 18, DIM)
	_page = VBoxContainer.new()
	_page.size_flags_vertical = SIZE_EXPAND_FILL
	_page.add_theme_constant_override("separation", 10)
	column.add_child(_page)
	_note = _words(column, "", 16, DIM)
	_words(column, "%s %s" % [Bse.NAME, Bse.VERSION], 14, DIM)
	var page := "main"
	var press := -1
	for text in OS.get_cmdline_user_args():
		if text.begins_with("page="):
			page = text.trim_prefix("page=")
		elif text.begins_with("shot="):
			_shot = text.trim_prefix("shot=")
		elif text.begins_with("press="):
			press = int(text.trim_prefix("press="))
	call("_" + page)
	if press >= 0:
		_try_button(press)
		return
	if _shot != "":
		await get_tree().create_timer(0.5).timeout
		get_viewport().get_texture().get_image().save_png(_shot)
		get_tree().quit()


func _process(_delta: float) -> void:
	for id: int in _open.keys():
		if not OS.is_process_running(id):
			var code := OS.get_process_exit_code(id)
			_note.text = "%s was closed." % _open[id] if code == 0 else "%s stopped with an error (code %d)." % [_open[id], code]
			_open.erase(id)


# --- The pages ---

func _main() -> void:
	_clear()
	_game_row("PRO HOCKEY MANAGER", "hockey", HOCKEY, "2 on 2 exhibition")
	_game_row("COLLEGE BASKETBALL", "basketball", BASKETBALL, "3 on 3 exhibition")
	var row := _row()
	_button(row, "Simulation Lab", _lab)
	_button(row, "Engine Diagnostics", _diagnostics)
	_button(row, "Settings", _settings)
	_button(row, "Exit", func() -> void: get_tree().quit())


func _lab() -> void:
	_clear()
	_words(_page, "Simulation Lab", 30, INK)
	_words(_page, "Real players from each league, as copies, in measured trials. One rating at a time is changed to see what it does.", 17, DIM)
	for entry: Array in [["hockey", "Hockey", ["Three players, one sprint", "Only speed differs", "Only acceleration differs", "Light and heavy collide"]], ["basketball", "Basketball", ["Three players, one sprint", "Only speed differs", "Only agility differs", "Only strength differs"]]]:
		_words(_page, entry[1], 22, HOCKEY if entry[0] == "hockey" else BASKETBALL)
		var row := _row()
		for i in (entry[2] as Array).size():
			_button(row, entry[2][i], _start.bind(entry[0], "%s lab" % entry[1], ["lab", "trial=%d" % (i + 1)]))
	_back()


func _diagnostics() -> void:
	_clear()
	_words(_page, "Engine Diagnostics", 30, INK)
	var lines: Array[String] = ["%s %s, from one folder shared by both games" % [Bse.NAME, Bse.VERSION]]
	for game: String in ["hockey", "basketball"]:
		var here := _folder(game).path_join("bse/bse.gd")
		var same := FileAccess.file_exists(here) and FileAccess.get_md5(here) == FileAccess.get_md5("res://bse/bse.gd")
		lines.append("%s: %s" % [game.capitalize(), "loads the shared engine" if same else "has no link to the shared engine. Run tools/link.sh"])
	lines.append("%s   %s" % [RenderingServer.get_video_adapter_name(), OS.get_processor_name()])
	lines.append("Godot %s" % Engine.get_version_info()["string"])
	lines.append("In a game: F3 shows the diagnostics, full stop goes one step while paused, R plays the same game again, T another one.")
	for line in lines:
		_words(_page, line, 17, DIM)
	var row := _row()
	_button(row, "Hockey with diagnostics", _start.bind("hockey", "Hockey exhibition", ["exhibition", "facts"]))
	_button(row, "Basketball with diagnostics", _start.bind("basketball", "Basketball exhibition", ["exhibition", "facts"]))
	_back()


func _settings() -> void:
	_clear()
	_words(_page, "Settings", 30, INK)
	_words(_page, "For what the launcher starts. Each game keeps its own settings in its own menus.", 17, DIM)
	var row := _row()
	var group := ButtonGroup.new()
	for one in SIZES:
		var button := _button(row, one, func() -> void:
			size_wanted = one
			_keep())
		button.toggle_mode = true
		button.button_group = group
		button.set_pressed_no_signal(one == size_wanted)
	for entry: Array in [["Full screen", "full"], ["Always show diagnostics", "facts"]]:
		var check := CheckButton.new()
		check.text = entry[0]
		check.button_pressed = get(entry[1])
		check.add_theme_font_size_override("font_size", 18)
		check.size_flags_horizontal = SIZE_SHRINK_BEGIN
		check.custom_minimum_size.y = 46
		check.toggled.connect(func(on: bool) -> void:
			set(entry[1], on)
			_keep())
		_page.add_child(check)
	_back()


# --- Starting ---

func _folder(game: String) -> String:
	return ProjectSettings.globalize_path("res://").path_join("../games/%s" % game).simplify_path()


## `more` is empty for the game itself, with its menus.
func _start(game: String, title: String, more: Array) -> void:
	var folder := _folder(game)
	if not FileAccess.file_exists(folder.path_join("bse/bse.gd")):
		_note.text = "The shared engine isn't linked into this game yet. Run tools/link.sh once."
		return
	var args := PackedStringArray(["--path", folder, "--resolution", size_wanted])
	if full:
		args.append("--fullscreen")
	if not more.is_empty():
		args.append(STAGE)
		args.append("--")
		args.append_array(PackedStringArray(more))
		if facts and not "facts" in more:
			args.append("facts")
		if more[0] == "exhibition":
			args.append("seed=%d" % randi_range(1, 9999))
	var id := OS.create_process(OS.get_executable_path(), args)
	if id < 0:
		_note.text = "%s could not be started." % title
		return
	_open[id] = title
	_note.text = "%s is starting..." % title


func _keep() -> void:
	var kept := ConfigFile.new()
	kept.set_value("video", "full", full)
	kept.set_value("video", "size", size_wanted)
	kept.set_value("engine", "facts", facts)
	kept.save(KEPT)


## For checks: presses a button of the page as a click would, sees whether what it starts is still running after a while,
## and closes it again.
func _try_button(number: int) -> void:
	var button: Button = _page.find_children("*", "Button", true, false)[number]
	button.pressed.emit()
	await get_tree().create_timer(14.0).timeout
	print("BSE LAUNCHER ", button.text, ": ", _note.text, " running: ", not _open.is_empty())
	for id: int in _open:
		OS.kill(id)
	get_tree().quit()


# --- Parts ---

func _look() -> Theme:
	var made := Theme.new()
	for state: Array in [["normal", Color(0.13, 0.17, 0.24)], ["hover", Color(0.19, 0.26, 0.37)], ["pressed", HOCKEY.darkened(0.25)], ["hover_pressed", HOCKEY.darkened(0.15)], ["focus", Color.TRANSPARENT]]:
		var box := StyleBoxFlat.new()
		box.bg_color = state[1]
		box.set_corner_radius_all(4)
		box.content_margin_left = 18
		box.content_margin_right = 18
		if state[0] == "focus":
			box.draw_center = false
			box.set_border_width_all(2)
			box.border_color = INK
		made.set_stylebox(state[0], "Button", box)
	return made


func _clear() -> void:
	for child in _page.get_children():
		_page.remove_child(child)
		child.queue_free()
	var gap := Control.new()
	gap.custom_minimum_size.y = 18
	_page.add_child(gap)


func _game_row(title: String, game: String, color: Color, small: String) -> void:
	_words(_page, "BON SPORTS", 15, color)
	_words(_page, title, 34, INK)
	var row := _row()
	_button(row, "Play", _start.bind(game, title.capitalize(), []))
	_button(row, small, _start.bind(game, small, ["exhibition"]))
	var gap := Control.new()
	gap.custom_minimum_size.y = 14
	_page.add_child(gap)


func _back() -> void:
	var gap := Control.new()
	gap.size_flags_vertical = SIZE_EXPAND_FILL
	_page.add_child(gap)
	_button(_row(), "Back", _main)


func _row() -> HBoxContainer:
	var made := HBoxContainer.new()
	made.add_theme_constant_override("separation", 10)
	_page.add_child(made)
	return made


func _button(where: Node, text: String, does: Callable) -> Button:
	var made := Button.new()
	made.text = text
	made.custom_minimum_size = Vector2(170, 46)
	made.add_theme_font_size_override("font_size", 18)
	made.pressed.connect(does)
	where.add_child(made)
	return made


func _words(where: Node, text: String, size_of: int, color: Color) -> Label:
	var made := Label.new()
	made.text = text
	made.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	made.add_theme_font_size_override("font_size", size_of)
	made.add_theme_color_override("font_color", color)
	where.add_child(made)
	return made
