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
## The covers of all games: assets/<sport>/<level>/cover holds the cover and two pictures from the game itself.
const COVERS := "../assets/%s/%s/cover/%s.webp"
const GOLD := Color(1.0, 0.80, 0.10)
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
var _back_of: ColorRect
var _gallery: Gallery
## The games in the order of the boxes, and the one that is opened, if any.
var _games: Array[Dictionary] = []
var _inside := false
## What is redone when another box is chosen.
var _name_of: Label
var _dots: Control
var _heavy: FontVariation
var _plain: FontVariation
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
	# Clicks that no button takes go on to the boxes.
	mouse_filter = MOUSE_FILTER_IGNORE
	_heavy = _font(820, 118)
	_plain = _font(520, 100)
	_fill_gallery()
	var back := ColorRect.new()
	_back_of = back
	back.color = Color(BACK, 0.88)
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
	_shelf.mouse_filter = MOUSE_FILTER_IGNORE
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
	if page.begins_with("game"):
		_gallery.go_to(int(page.trim_prefix("game")))
		_game()
	else:
		call("_" + page)
	if press >= 0:
		_try_button(press)
		return
	if _shot != "":
		await get_tree().create_timer(2.5).timeout
		get_viewport().get_texture().get_image().save_png(_shot)
		get_tree().quit()


func _process(_delta: float) -> void:
	for id: int in _open.keys():
		if not OS.is_process_running(id):
			var code := OS.get_process_exit_code(id)
			_note.text = "%s was closed." % _open[id] if code == 0 else "%s stopped with an error (code %d)." % [_open[id], code]
			_open.erase(id)


# --- The pages ---

## Step one: all games as boxes. Left and right choose, Enter, A or a click opens one.
func _main() -> void:
	_clear()
	_show_boxes(false)
	var sheet := _sheet()
	_mark(sheet, "GAME GALLERY", 816, 340)
	_name_of = _big(sheet, "", 42, Rect2(290, 516, 700, 54), HORIZONTAL_ALIGNMENT_CENTER)
	_dots = Control.new()
	_dots.mouse_filter = MOUSE_FILTER_IGNORE
	sheet.add_child(_dots)
	_at(_dots, Rect2(0, 500, 1280, 110))
	_dots.draw.connect(_draw_dots)
	var bar := _bar(sheet, 150, 980, 622)
	_choice(bar, "A", "GAME DETAILS", _game)
	_choice(bar, "Y", "SIMULATION LAB", _lab)
	_choice(bar, "≡", "SETTINGS", _settings)
	_choice(bar, "X", "EXIT", func() -> void: get_tree().quit())
	_say_chosen(_gallery.at)


## Step two: the box turns and moves to the left, and the page beside it tells about the game.
func _game() -> void:
	_clear()
	_show_boxes(true)
	var one := _games[_gallery.at]
	var sheet := _sheet()
	var title := _big(sheet, str(one["title"]).to_upper(), 52, Rect2(566, 28, 690, 62))
	title.clip_text = false
	_draw_on(sheet, func(on: Control) -> void:
		on.draw_colored_polygon(PackedVector2Array([Vector2(546, 34), Vector2(556, 34), Vector2(538, 90), Vector2(528, 90)]), GOLD))
	# The lamps of the arena must not shine through the text.
	_draw_on(sheet, func(on: Control) -> void:
		var shade := StyleBoxFlat.new()
		shade.bg_color = Color(0.02, 0.03, 0.08, 0.62)
		shade.set_corner_radius_all(8)
		shade.shadow_color = Color(0.02, 0.03, 0.08, 0.4)
		shade.shadow_size = 12
		on.draw_style_box(shade, Rect2(520, 100, 736, 326)))
	var about := _words(sheet, one["about"], 16, INK)
	about.add_theme_font_override("font", _plain)
	about.name = "About"
	about.add_theme_constant_override("line_spacing", -5)
	about.add_theme_constant_override("paragraph_spacing", 9)
	_at(about, Rect2(532, 104, 712, 322))
	for i in 2:
		var frame := Panel.new()
		var line := StyleBoxFlat.new()
		line.bg_color = Color(0.03, 0.05, 0.10)
		line.border_color = Color(0.86, 0.90, 0.97)
		line.set_border_width_all(2)
		line.set_corner_radius_all(6)
		line.shadow_color = Color(0, 0, 0, 0.5)
		line.shadow_size = 10
		frame.add_theme_stylebox_override("panel", line)
		sheet.add_child(frame)
		_at(frame, Rect2(618 + i * 276, 437, 262, 149))
		var texture := _picture(one["cover"], "picture_%d" % (i + 1))
		if texture:
			var picture := TextureRect.new()
			picture.texture = texture
			picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			frame.add_child(picture)
			_at(picture, Rect2(3, 3, 256, 143))
	var play := Button.new()
	play.text = "PLAY GAME"
	play.focus_mode = FOCUS_NONE
	play.add_theme_font_override("font", _heavy)
	play.add_theme_font_size_override("font_size", 32)
	for state: Array in [["normal", GOLD], ["hover", Color(1.0, 0.88, 0.32)], ["pressed", Color(0.92, 0.68, 0.04)]]:
		var box := StyleBoxFlat.new()
		box.bg_color = state[1]
		box.skew = Vector2(0.24, 0)
		box.set_corner_radius_all(7)
		box.border_color = Color(1.0, 0.93, 0.55)
		box.set_border_width_all(2)
		box.shadow_color = Color(1.0, 0.75, 0.1, 0.32)
		box.shadow_size = 14
		box.content_margin_left = 62
		play.add_theme_stylebox_override(state[0], box)
		play.add_theme_color_override("font_%scolor" % ("" if state[0] == "normal" else str(state[0]) + "_"), Color(0.03, 0.05, 0.13))
	play.pressed.connect(one["does"])
	sheet.add_child(play)
	_at(play, Rect2(672, 604, 430, 66))
	_draw_on(play, func(on: Control) -> void:
		on.draw_colored_polygon(PackedVector2Array([Vector2(70, 17), Vector2(102, 33), Vector2(70, 49)]), Color(0.03, 0.05, 0.13)))
	_choice(_bar(sheet, 40, 300, 636), "B", "BACK TO GALLERY", _main)


func _lab() -> void:
	_clear()
	_words(_page, "Simulation Lab", 30, INK)
	_words(_page, "Real players from each league, as copies, in measured trials. One rating at a time is changed to see what it does.", 17, DIM)
	var try_it := _row()
	for row: Dictionary in _rows:
		for button: Dictionary in row["buttons"]:
			if button["place"] > 10:
				_button(try_it, button["title"], button["does"])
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
	_button(_row(), "Engine Diagnostics", _diagnostics)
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
			_rows[at]["buttons"].append({"place": one["place"], "text": one["button"], "title": title, "order": one["order"], "cover": one.get("cover", ""), "about": one.get("about", ""), "sport": (one["sport"] as String).to_lower(), "does": _start.bind(sport["folder"], title, [], one.get("words", []))})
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
		args.append("gallery")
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
	_back_of.show()
	_gallery.awake = false
	_column.show()
	var gap := Control.new()
	gap.custom_minimum_size.y = 18
	_page.add_child(gap)


# --- The gallery ---

func _fill_gallery() -> void:
	# College on the left and pro on the right, so that the first pro game is in the middle.
	for row in _rows:
		for button: Dictionary in row["buttons"]:
			if button["place"] <= 10:
				_games.append(button)
	_games.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return b["place"] * 100 - b["order"] < a["place"] * 100 - a["order"])
	var boxes: Array[Dictionary] = []
	for one in _games:
		boxes.append({"title": one["title"], "kind": one["sport"], "cover": _picture(one["cover"])})
	var first := maxi(_games.find_custom(func(one: Dictionary) -> bool: return one["place"] == 1), 0)
	_gallery = Gallery.new()
	add_child(_gallery)
	_gallery.build(boxes, _heavy, first)
	_gallery.chosen.connect(_say_chosen)


func _show_boxes(opened: bool) -> void:
	_column.hide()
	_back_of.hide()
	_shelf.show()
	_inside = opened
	_gallery.open = opened
	_gallery.awake = true


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	var pad := event as InputEventJoypadButton
	var knob := pad.button_index if pad and pad.pressed else JOY_BUTTON_INVALID
	if not _gallery.awake:
		if event.is_action_pressed("ui_cancel") or knob == JOY_BUTTON_B:
			_main()
		return
	var mouse := event as InputEventMouseButton
	var code := key.keycode if key and key.pressed and not key.echo else KEY_NONE
	if event.is_action_pressed("ui_cancel") or code in [KEY_B, KEY_BACKSPACE] or knob == JOY_BUTTON_B:
		if _inside:
			_main()
	elif event.is_action_pressed("ui_accept") or code == KEY_A or knob == JOY_BUTTON_A:
		if _inside:
			(_games[_gallery.at]["does"] as Callable).call()
		else:
			_game()
	elif code == KEY_Y or knob == JOY_BUTTON_Y:
		_lab()
	elif code == KEY_M or knob == JOY_BUTTON_START:
		_settings()
	elif (code == KEY_X or knob == JOY_BUTTON_X) and not _inside:
		get_tree().quit()
	elif _inside:
		return
	elif event.is_action_pressed("ui_left", true):
		_gallery.go_to(_gallery.at - 1)
	elif event.is_action_pressed("ui_right", true):
		_gallery.go_to(_gallery.at + 1)
	elif mouse and mouse.pressed:
		if mouse.button_index == MOUSE_BUTTON_WHEEL_UP:
			_gallery.go_to(_gallery.at - 1)
		elif mouse.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_gallery.go_to(_gallery.at + 1)
		elif mouse.button_index == MOUSE_BUTTON_LEFT:
			var number := _gallery.under(mouse.position)
			if number == _gallery.at:
				_game()
			elif number >= 0:
				_gallery.go_to(number)


func _say_chosen(number: int) -> void:
	if _name_of and is_instance_valid(_name_of):
		_name_of.text = str(_games[number]["title"]).to_upper()
		_dots.queue_redraw()


## The lines beside the name, and a dot for every game.
func _draw_dots() -> void:
	var half := _heavy.get_string_size(_name_of.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 42).x / 2.0 + 24.0
	for side: float in [-1.0, 1.0]:
		var near := 640.0 + side * half
		_dots.draw_polyline_colors(PackedVector2Array([Vector2(near, 43), Vector2(near + side * 65, 43), Vector2(near + side * 135, 43)]), PackedColorArray([GOLD, GOLD, Color(GOLD, 0.0)]), 3.0, true)
	for i in _games.size():
		var spot := Vector2(640 + (i - (_games.size() - 1) / 2.0) * 32, 92)
		if i == _gallery.at:
			_dots.draw_circle(spot, 11, Color(GOLD, 0.25), true, -1, true)
		_dots.draw_circle(spot, 7.5 if i == _gallery.at else 6.5, GOLD if i == _gallery.at else Color(0.78, 0.82, 0.90), true, -1, true)


func _sheet() -> Control:
	var sheet := Control.new()
	sheet.custom_minimum_size = Vector2(1280, 720)
	sheet.mouse_filter = MOUSE_FILTER_IGNORE
	_shelf.add_child(sheet)
	_mark(sheet, "BON SPORTS", 48, 330)
	return sheet


## A heading that climbs a little, with a stroke of gold below it.
func _mark(sheet: Control, text: String, x: float, wide: float) -> void:
	var size_of := 46 if text.length() < 11 else 40
	var label := _big(sheet, text, size_of, Rect2(x, 26, wide + 60, 60))
	label.rotation = -0.03
	var long := _heavy.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_of).x
	_draw_on(sheet, func(on: Control) -> void:
		var above := PackedVector2Array()
		var below := PackedVector2Array()
		for i in 25:
			var t := i / 24.0
			var spot := Vector2(x + 20 + t * long, 92 - 16 * sin(t * PI * 0.62))
			above.append(spot)
			below.append(spot + Vector2(0, 7.0 * (1.0 - t) * smoothstep(0.0, 0.10, t) + 0.6))
		below.reverse()
		on.draw_colored_polygon(above + below, GOLD))


func _bar(sheet: Control, x: float, wide: float, y: float) -> HBoxContainer:
	_draw_on(sheet, func(on: Control) -> void:
		for line: float in [y, y + 58]:
			var ends := PackedVector2Array([Vector2(x - 40, line), Vector2(x + wide / 2.0, line), Vector2(x + wide + 40, line)])
			on.draw_polyline_colors(ends, PackedColorArray([Color(0.6, 0.7, 0.95, 0.0), Color(0.6, 0.7, 0.95, 0.65), Color(0.6, 0.7, 0.95, 0.0)]), 1.5, true))
	var bar := HBoxContainer.new()
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation", 20)
	sheet.add_child(bar)
	_at(bar, Rect2(x, y + 4, wide, 50))
	return bar


## A letter in a golden ring and what it does. It can be clicked too.
func _choice(bar: HBoxContainer, letter: String, text: String, does: Callable) -> void:
	if bar.get_child_count() > 0:
		var line := ColorRect.new()
		line.color = Color(0.6, 0.7, 0.95, 0.5)
		line.custom_minimum_size = Vector2(1.5, 30)
		line.size_flags_vertical = SIZE_SHRINK_CENTER
		bar.add_child(line)
	var press := Button.new()
	press.text = text
	press.focus_mode = FOCUS_NONE
	press.add_theme_font_override("font", _heavy)
	press.add_theme_font_size_override("font_size", 20)
	press.add_theme_color_override("font_color", INK)
	press.add_theme_color_override("font_hover_color", GOLD)
	press.add_theme_color_override("font_pressed_color", GOLD)
	for state: String in ["normal", "hover", "pressed"]:
		var none := StyleBoxEmpty.new()
		none.content_margin_left = 56
		none.content_margin_right = 8
		press.add_theme_stylebox_override(state, none)
	press.pressed.connect(does)
	bar.add_child(press)
	_draw_on(press, func(on: Control) -> void:
		var middle := Vector2(28, press.size.y / 2.0)
		on.draw_circle(middle, 18, Color(0.03, 0.05, 0.11, 0.85), true, -1, true)
		on.draw_arc(middle, 18, 0, TAU, 48, GOLD, 2.5, true)
		if letter == "≡":
			for i: float in [-6.0, 0.0, 6.0]:
				on.draw_line(middle + Vector2(-8, i), middle + Vector2(8, i), GOLD, 2.6)
		else:
			var wide := _heavy.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x
			on.draw_string(_heavy, middle + Vector2(-wide / 2.0 - 0.5, 7.5), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, GOLD))


## Something drawn by hand, on top of what is there.
func _draw_on(where: Control, how: Callable) -> void:
	var on := Control.new()
	on.mouse_filter = MOUSE_FILTER_IGNORE
	where.add_child(on)
	on.set_anchors_preset(PRESET_FULL_RECT)
	on.draw.connect(how.bind(on))


func _big(where: Node, text: String, size_of: int, place: Rect2, side := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = side
	label.add_theme_font_override("font", _heavy)
	label.add_theme_font_size_override("font_size", size_of)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 3)
	label.mouse_filter = MOUSE_FILTER_IGNORE
	where.add_child(label)
	_at(label, place)
	return label


func _font(weight: int, width: int) -> FontVariation:
	var made := FontVariation.new()
	made.base_font = preload("res://fonts/SairaItalic.ttf")
	made.variation_opentype = {"weight": weight, "width": width}
	return made


## `of` is the game as its sport.cfg names it, such as football_college or hockey.
func _picture(of: String, which := "cover") -> Texture2D:
	var level := "college" if of.ends_with("_college") else "pro"
	var file := ProjectSettings.globalize_path("res://").path_join(COVERS % [of.get_slice("_", 0), level, which]).simplify_path()
	if of == "" or not FileAccess.file_exists(file):
		return null
	var image := Image.load_from_file(file)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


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
