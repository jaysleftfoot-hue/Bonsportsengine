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
## The covers of all games, one picture for each.
const COVERS := "franchise/art/covers"
const COVER := Vector2(227, 283)
const SIZES: Array[String] = ["1280x720", "1920x1080", "2560x1440"]

var full := false
var size_wanted := "1280x720"
var facts := false
## { folder, order, name, title, color, exhibition, trials } of each game. A game that is only simmed has no exhibition.
var _sports: Array[Dictionary] = []
## { name, order, color, buttons } of each row of the first page, one for each sport, whichever programs its games are in.
var _rows: Array[Dictionary] = []
var _page: VBoxContainer
## Everything of the pages with words, and the first page with the covers.
var _column: VBoxContainer
var _shelf: CenterContainer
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
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	column.offset_left = 72
	column.offset_right = -72
	column.offset_top = 48
	column.offset_bottom = -58
	column.add_theme_constant_override("separation", 6)
	add_child(column)
	_column = column
	_shelf = CenterContainer.new()
	_shelf.set_anchors_preset(PRESET_FULL_RECT)
	add_child(_shelf)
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
	_note = _words(self, "", 16, INK)
	_note.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	_note.offset_left = 40
	_note.offset_right = -40
	_note.offset_top = -46
	_note.offset_bottom = -18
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
	_column.hide()
	_shelf.show()
	var sheet := Control.new()
	sheet.custom_minimum_size = Vector2(1280, 720)
	_shelf.add_child(sheet)
	_at(_words(sheet, "BON\nSPORTS", 56, INK), Rect2(40, 28, 250, 150))
	_at(_words(sheet, "Pick a game", 20, DIM), Rect2(40, 188, 240, 30))
	var y := 246.0
	for entry: Array in [["Simulation Lab", _lab], ["Engine Diagnostics", _diagnostics], ["Settings", _settings], ["Exit", func() -> void: get_tree().quit()]]:
		_at(_button(sheet, entry[0], entry[1]), Rect2(40, y, 226, 48))
		y += 58
	_at(_words(sheet, "%s %s" % [Bse.NAME, Bse.VERSION], 14, DIM), Rect2(40, 604, 240, 24))
	# Pro games first, then college. What is left of the last row says something about the chosen one.
	var games: Array[Dictionary] = []
	var more: Array[Dictionary] = []
	for row in _rows:
		for button: Dictionary in row["buttons"]:
			(more if button["place"] > 10 else games).append(button)
	games.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["place"] * 100 + a["order"] < b["place"] * 100 + b["order"])
	var chosen := Label.new()
	for i in games.size():
		_cover(sheet, games[i], _spot(i), chosen)
	var free := Rect2(_spot(games.size()), COVER)
	chosen.add_theme_font_size_override("font_size", 28)
	chosen.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sheet.add_child(chosen)
	_at(chosen, Rect2(free.position + Vector2(6, 4), Vector2(COVER.x - 6, 120)))
	y = free.end.y - more.size() * 56.0 + 8
	if not more.is_empty():
		_at(_words(sheet, "Try the engine", 16, DIM), Rect2(free.position.x + 6, y - 32, 220, 24))
	for one in more:
		_at(_button(sheet, one["title"], one["does"]), Rect2(free.position.x, y, COVER.x, 48))
		y += 56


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
			var title := "%s %s" % [one["button"], one["sport"]]
			_rows[at]["buttons"].append({"place": one["place"], "text": one["button"], "title": title, "order": one["order"], "cover": one.get("cover", ""), "does": _start.bind(sport["folder"], title, [], one.get("words", []))})
			if sport["exhibition"] != "":
				_rows[at]["buttons"].append({"place": one["place"] + 10, "text": sport["exhibition"], "title": "%s %s" % [one["sport"], (sport["exhibition"] as String).trim_suffix(" exhibition")], "order": one["order"], "does": _start.bind(sport["folder"], sport["exhibition"], ["exhibition"])})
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
	var button: Button = (_shelf if _shelf.visible else _page).find_children("*", "Button", true, false)[number]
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
	for old in _page.get_children() + _shelf.get_children():
		old.get_parent().remove_child(old)
		old.queue_free()
	_shelf.hide()
	_column.show()
	var gap := Control.new()
	gap.custom_minimum_size.y = 18
	_page.add_child(gap)


## Where cover number `i` stands: four in a row.
func _spot(i: int) -> Vector2:
	return Vector2(290 + (i % 4) * (COVER.x + 14), 36 + i / 4 * (COVER.y + 14))


## A game as its cover. Under the mouse or the arrow keys it comes nearer and lights up; a click or Enter starts it.
func _cover(sheet: Control, one: Dictionary, spot: Vector2, chosen: Label) -> void:
	var press := Button.new()
	press.pressed.connect(one["does"])
	press.pivot_offset = COVER / 2.0
	press.clip_contents = false
	sheet.add_child(press)
	_at(press, Rect2(spot, COVER))
	var file := _folder("").path_join(COVERS).path_join("%s.webp" % one["cover"])
	if one["cover"] != "" and FileAccess.file_exists(file):
		var image := Image.load_from_file(file)
		image.generate_mipmaps()
		var picture := TextureRect.new()
		picture.texture = ImageTexture.create_from_image(image)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		picture.mouse_filter = MOUSE_FILTER_IGNORE
		press.add_child(picture)
		_at(picture, Rect2(Vector2.ZERO, COVER))
	else:
		press.text = one["title"]
	var frame := Panel.new()
	var line := StyleBoxFlat.new()
	line.draw_center = false
	line.set_border_width_all(4)
	line.border_color = INK
	line.set_expand_margin_all(4)
	line.set_corner_radius_all(3)
	frame.add_theme_stylebox_override("panel", line)
	frame.mouse_filter = MOUSE_FILTER_IGNORE
	frame.hide()
	press.add_child(frame)
	_at(frame, Rect2(Vector2.ZERO, COVER))
	press.focus_entered.connect(func() -> void:
		chosen.text = "%s\nEnter to play" % one["title"]
		press.z_index = 1
		frame.show()
		press.create_tween().tween_property(press, "scale", Vector2.ONE * 1.04, 0.12))
	press.focus_exited.connect(func() -> void:
		press.z_index = 0
		frame.hide()
		press.create_tween().tween_property(press, "scale", Vector2.ONE, 0.12))
	press.mouse_entered.connect(press.grab_focus)
	if spot == _spot(0):
		press.grab_focus.call_deferred()


func _at(what: Control, place: Rect2) -> void:
	what.position = place.position
	what.size = place.size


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
