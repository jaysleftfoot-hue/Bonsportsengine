extends Control
## Starts the games and the engine's own tools. Each game runs as a program of its own: they have classes with the same
## names, so they can't be open in one.

const INK := Color(0.93, 0.95, 0.98)
const DIM := Color(0.62, 0.69, 0.78)
const BACK := Color(0.05, 0.07, 0.11)
const PRESSED := Color(0.15, 0.39, 0.65)
## What a game says about itself. Every folder in games/ that has one is shown.
const CARD := "bse_sport/sport.cfg"
const STAGE := "res://bse_sport/stage.tscn"
const KEPT := "user://settings.cfg"
const SIZES: Array[String] = ["1280x720", "1920x1080", "2560x1440"]

var full := false
var size_wanted := "1280x720"
var facts := false
## { folder, order, name, title, color, exhibition, trials } of each game. A game that is only simmed has no exhibition.
var _sports: Array[Dictionary] = []
## { name, order, color, buttons } of each row of the first page, one for each sport, whichever programs its games are in.
var _rows: Array[Dictionary] = []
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
	_find_sports()
	var back := ColorRect.new()
	back.color = BACK
	back.set_anchors_preset(PRESET_FULL_RECT)
	add_child(back)
	for i in _rows.size():
		var strip := ColorRect.new()
		strip.color = _rows[i]["color"]
		strip.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE)
		strip.anchor_top = float(i) / _rows.size()
		strip.anchor_bottom = float(i + 1) / _rows.size()
		strip.offset_right = 10
		add_child(strip)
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
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	_page = VBoxContainer.new()
	_page.size_flags_vertical = SIZE_EXPAND_FILL
	_page.size_flags_horizontal = SIZE_EXPAND_FILL
	_page.add_theme_constant_override("separation", 10)
	scroll.add_child(_page)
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
	for one in _rows:
		_sport_row(one)
	var gap := Control.new()
	gap.custom_minimum_size.y = 14
	_page.add_child(gap)
	var row := _row()
	_button(row, "Simulation Lab", _lab)
	_button(row, "Engine Diagnostics", _diagnostics)
	_button(row, "Settings", _settings)
	_button(row, "Exit", func() -> void: get_tree().quit())


func _lab() -> void:
	_clear()
	_words(_page, "Simulation Lab", 30, INK)
	_words(_page, "Real players from each league, as copies, in measured trials. One rating at a time is changed to see what it does.", 17, DIM)
	for sport in _sports:
		if (sport["trials"] as Array).is_empty():
			continue
		_words(_page, sport["name"], 22, sport["color"])
		var row := HFlowContainer.new()
		row.add_theme_constant_override("h_separation", 10)
		row.add_theme_constant_override("v_separation", 10)
		_page.add_child(row)
		for i in (sport["trials"] as Array).size():
			_button(row, sport["trials"][i], _start.bind(sport["folder"], "%s lab" % sport["name"], ["lab", "trial=%d" % (i + 1)]))
	_back()


func _diagnostics() -> void:
	_clear()
	_words(_page, "Engine Diagnostics", 30, INK)
	var lines: Array[String] = ["%s %s, from one folder shared by all games" % [Bse.NAME, Bse.VERSION]]
	for sport in _sports:
		var game: String = sport["folder"]
		var here := _folder(game).path_join("bse/bse.gd")
		var same := FileAccess.file_exists(here) and FileAccess.get_md5(here) == FileAccess.get_md5("res://bse/bse.gd")
		lines.append("%s: %s" % [sport["name"], "loads the shared engine" if same else "has no link to the shared engine. Run tools/link.sh"])
	lines.append("%s   %s" % [RenderingServer.get_video_adapter_name(), OS.get_processor_name()])
	lines.append("Godot %s" % Engine.get_version_info()["string"])
	lines.append("In a game: F3 shows the diagnostics, full stop goes one step while paused, R plays the same game again, T another one.")
	for line in lines:
		_words(_page, line, 17, DIM)
	var row := _row()
	for sport in _sports:
		if sport["exhibition"] == "":
			continue
		_button(row, "%s with diagnostics" % sport["name"], _start.bind(sport["folder"], "%s exhibition" % sport["name"], ["exhibition", "facts"]))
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

func _find_sports() -> void:
	var games := _folder("")
	for folder in DirAccess.get_directories_at(games):
		var card := ConfigFile.new()
		if card.load(games.path_join(folder).path_join(CARD)) != OK:
			continue
		_sports.append({"folder": folder, "order": card.get_value("sport", "order", 99), "name": card.get_value("sport", "name", folder.capitalize()),
			"title": card.get_value("sport", "title", folder.to_upper()), "color": card.get_value("sport", "color", DIM),
			"exhibition": "" if card.get_value("sport", "simmed", false) else card.get_value("sport", "exhibition", "Exhibition"), "trials": card.get_value("sport", "trials", []),
			"games": card.get_value("sport", "games", [{"sport": card.get_value("sport", "name", folder.capitalize()), "button": "Play", "place": 1, "order": card.get_value("sport", "order", 99), "color": card.get_value("sport", "color", DIM)}])})
	_sports.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["order"] < b["order"])
	for sport in _sports:
		for one: Dictionary in sport["games"]:
			var at := _rows.find_custom(func(row: Dictionary) -> bool: return row["name"] == one["sport"])
			if at < 0:
				at = _rows.size()
				_rows.append({"name": one["sport"], "order": one["order"], "color": one["color"], "buttons": []})
			_rows[at]["buttons"].append({"place": one["place"], "text": one["button"], "does": _start.bind(sport["folder"], "%s %s" % [one["button"], one["sport"]], [], one.get("words", []))})
			if sport["exhibition"] != "":
				_rows[at]["buttons"].append({"place": one["place"] + 10, "text": sport["exhibition"], "does": _start.bind(sport["folder"], sport["exhibition"], ["exhibition"])})
	_rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["order"] < b["order"])
	for row in _rows:
		(row["buttons"] as Array).sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["place"] < b["place"])


func _folder(game: String) -> String:
	return ProjectSettings.globalize_path("res://").path_join("../games/%s" % game).simplify_path()


## `more` is empty for the game itself, with its menus. `words` are what the game is told then.
func _start(game: String, title: String, more: Array, words := []) -> void:
	var folder := _folder(game)
	if not FileAccess.file_exists(folder.path_join("bse/bse.gd")):
		_note.text = "The shared engine isn't linked into this game yet. Run tools/link.sh once."
		return
	var args := PackedStringArray(["--path", folder, "--resolution", size_wanted])
	if full:
		args.append("--fullscreen")
	if more.is_empty() and not words.is_empty():
		args.append("--")
		args.append_array(PackedStringArray(words))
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
	for state: Array in [["normal", Color(0.13, 0.17, 0.24)], ["hover", Color(0.19, 0.26, 0.37)], ["pressed", PRESSED], ["hover_pressed", PRESSED.lightened(0.1)], ["focus", Color.TRANSPARENT]]:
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


func _sport_row(one: Dictionary) -> void:
	var row := _row()
	row.custom_minimum_size.y = 78
	var mark := ColorRect.new()
	mark.color = one["color"]
	mark.custom_minimum_size = Vector2(6, 46)
	mark.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(mark)
	var name_of := _words(row, (one["name"] as String).to_upper(), 34, INK)
	name_of.autowrap_mode = TextServer.AUTOWRAP_OFF
	name_of.custom_minimum_size.x = 300
	name_of.size_flags_vertical = SIZE_SHRINK_CENTER
	for button: Dictionary in one["buttons"]:
		_button(row, button["text"], button["does"]).size_flags_vertical = SIZE_SHRINK_CENTER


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
