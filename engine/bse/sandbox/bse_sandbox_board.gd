class_name BseSandboxBoard
extends Control
## The page of sandbox mode: who or what on the left, everything that can be changed about it on the right (see BseSandbox).
## The game says what there is, and how it draws words, boxes, buttons and faces, so that it looks like that game.

## Something was changed. The words are for the user and can be empty.
signal changed(words: String)

const LEFT := 300.0
const ROW := 38.0

## What can be edited: [[id, words, whether it goes by team], ...].
var kinds: Array = []
## [[id, words], ...] for a kind, with groups that are no team, like free agents.
var teams: Callable
## (kind, team) -> [[thing, words, words on the right], ...]
var things: Callable
## (kind, thing) -> [title, words under it]
var title: Callable
## (kind, thing) -> [[name of the tab, [field, ...]], ...]
var sheets: Callable
## For quick moves, a kind with the id "move": (men of the left, left team, men of the right, right team) -> words for the user
var moves: Callable
## Takes the last quick move back and returns words for the user.
var undo: Callable
## (team) -> a line under its list, such as how many players it has
var about: Callable
## Where the user was: kind, team, thing, tab, search. The game keeps it.
var at := {}

# What the game brings.
## (on, place, words, how: "head" | "strong" | "label", size, color, alignment)
var say: Callable
## (on, place)
var panel: Callable
## (parent, place, words, does, main: bool) -> BaseButton
var press: Callable
## (parent, kind, thing, place), if there is a face
var face: Callable
var font: Font
var ink := Color.WHITE
var quiet := Color.GRAY
var mark := Color.GOLD
var good := Color.GREEN
## The ground of a field to type in.
var hole := Color(0, 0, 0, 0.35)
var small := 15

var _list: ItemList
var _rows: Array = []
var _shows: Array[Callable] = []
var _sheet: Control
var _sure := ""


func open() -> void:
	theme = _theme()
	draw.connect(_paint)
	build()


func build() -> void:
	for child in get_children():
		child.queue_free()
		remove_child(child)
	_shows.clear()
	if not kinds.any(func(one: Array) -> bool: return one[0] == at.get("kind")):
		at["kind"] = kinds[0][0]
	# Two by two: their names have to be read whole.
	var wide := (LEFT - 26) / 2
	var moving: bool = at["kind"] == "move"
	for i in kinds.size():
		var place := Rect2(10 + i % 2 * (wide + 6), 10 + i / 2 * 38, wide, 34)
		if moving:
			place = Rect2(10 + i * ((size.x - 14) / kinds.size()), 10, (size.x - 14) / kinds.size() - 6, 34)
		elif i == kinds.size() - 1 and i % 2 == 0:
			place.size.x = LEFT - 20
		press.call(self, place, kinds[i][1], func() -> void:
			at["kind"] = kinds[i][0]
			at.erase("thing")
			at["tab"] = 0
			at["search"] = ""
			build(), kinds[i][0] == at["kind"])
	if moving:
		var sides := BseSandboxMoves.new()
		sides.board = self
		add_child(sides)
		sides.position = Vector2(10, 56)
		sides.size = size - Vector2(20, 64)
		sides.open()
		queue_redraw()
		return
	var y := 14.0 + ceili(kinds.size() / 2.0) * 38.0
	if _by_team():
		var all: Array = teams.call(at["kind"])
		var box := OptionButton.new()
		add_child(box)
		box.position = Vector2(10, y)
		box.size = Vector2(LEFT - 20, 34)
		box.fit_to_longest_item = false
		box.clip_text = true
		var chosen := 0
		for i in all.size():
			box.add_item(all[i][1], i)
			if all[i][0] == at.get("team"):
				chosen = i
		at["team"] = all[chosen][0]
		box.select(chosen)
		box.item_selected.connect(func(which: int) -> void:
			at["team"] = all[which][0]
			at.erase("thing")
			build())
		y += 42
	var find := LineEdit.new()
	add_child(find)
	find.position = Vector2(10, y)
	find.size = Vector2(LEFT - 20, 34)
	find.placeholder_text = "Search"
	find.text = at.get("search", "")
	find.text_changed.connect(func(words: String) -> void:
		at["search"] = words
		_fill())
	y += 42
	_list = ItemList.new()
	add_child(_list)
	_list.position = Vector2(10, y)
	_list.size = Vector2(LEFT - 20, size.y - y - 10)
	_list.item_selected.connect(func(which: int) -> void:
		at["thing"] = _list.get_item_metadata(which)
		_show())
	_fill()
	_show()
	queue_redraw()


func _by_team() -> bool:
	return kinds.any(func(one: Array) -> bool: return one[0] == at["kind"] and one[2])


## The list on the left, with what was typed into the search.
func _fill() -> void:
	_rows = things.call(at["kind"], at.get("team"))
	var words: String = (at.get("search", "") as String).to_lower()
	var there := false
	_list.clear()
	for row: Array in _rows:
		if words != "" and not words in (row[1] as String).to_lower():
			continue
		var which := _list.add_item(row[1] if str(row[2]) == "" else "%s   %s" % [row[2], row[1]])
		_list.set_item_metadata(which, row[0])
		if at.has("thing") and is_same(at["thing"], row[0]):
			_list.select(which)
			there = true
	if not there and not at.has("thing") and _list.item_count > 0:
		_list.select(0)
		at["thing"] = _list.get_item_metadata(0)
	if _list.is_anything_selected():
		_list.ensure_current_is_visible()


## Everything about the chosen one.
func _show() -> void:
	# build() has already taken it away with everything else.
	if is_instance_valid(_sheet) and _sheet.get_parent() == self:
		_sheet.queue_free()
		remove_child(_sheet)
	_shows.clear()
	_sure = ""
	_sheet = Control.new()
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sheet)
	_sheet.position = Vector2(LEFT + 10, 0)
	_sheet.size = size - Vector2(LEFT + 10, 0)
	var thing: Variant = at.get("thing")
	if thing == null:
		return
	var left := 16.0
	if face.is_valid() and face.call(_sheet, at["kind"], thing, Rect2(12, 10, 64, 64)):
		left = 90.0
	var head := Control.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.add_child(head)
	head.size = Vector2(_sheet.size.x, 80)
	head.draw.connect(func() -> void:
		var words: Array = title.call(at["kind"], thing)
		say.call(head, Rect2(left, 8, head.size.x - left - 12, 38), words[0], "head", 28, ink, HORIZONTAL_ALIGNMENT_LEFT)
		say.call(head, Rect2(left, 46, head.size.x - left - 12, 26), words[1], "strong", small, mark, HORIZONTAL_ALIGNMENT_LEFT))
	_shows.append(head.queue_redraw)
	var tabs: Array = sheets.call(at["kind"], thing)
	var tab := clampi(int(at.get("tab", 0)), 0, tabs.size() - 1)
	var top := 84.0
	if tabs.size() > 1:
		var wide := (_sheet.size.x - 24 - 6 * (tabs.size() - 1)) / tabs.size()
		for i in tabs.size():
			press.call(_sheet, Rect2(12 + i * (wide + 6), top, wide, 32), tabs[i][0], func() -> void:
				at["tab"] = i
				_show(), i == tab)
		top += 40
	var scroll := ScrollContainer.new()
	_sheet.add_child(scroll)
	scroll.position = Vector2(12, top)
	scroll.size = _sheet.size - Vector2(20, top + 10)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var page := Control.new()
	scroll.add_child(page)
	var half := (scroll.size.x - 30) / 2
	var x := 0
	var y := 0.0
	for field: Dictionary in tabs[tab][1]:
		if field["kind"] == "heading":
			y += ROW if x == 1 else 0.0
			x = 0
			_label(page, Rect2(4, y + 4, half * 2, ROW - 4), field["name"], mark)
			y += ROW
			continue
		_field(page, Rect2(x * (half + 16), y, half, ROW - 4), field)
		y += ROW if x == 1 else 0.0
		x = 1 - x
	page.custom_minimum_size = Vector2(half * 2 + 16, y + (ROW if x == 1 else 0.0))


func _label(page: Control, place: Rect2, words: String, color: Color) -> void:
	var label := Label.new()
	page.add_child(label)
	label.text = words
	label.position = place.position
	label.size = place.size
	label.clip_text = true
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", color)


func _field(page: Control, place: Rect2, field: Dictionary) -> void:
	_label(page, Rect2(place.position + Vector2(4, 0), Vector2(place.size.x * 0.42, place.size.y)), field["name"], ink)
	var room := Rect2(place.position + Vector2(place.size.x * 0.44, 2), Vector2(place.size.x * 0.56, place.size.y - 4))
	match field["kind"]:
		"number":
			_number(page, room, field)
		"words":
			var line := LineEdit.new()
			page.add_child(line)
			line.position = room.position
			line.size = room.size
			line.max_length = field["longest"]
			var show := func() -> void: line.text = str(field["now"].call())
			show.call()
			_shows.append(show)
			line.text_submitted.connect(func(words: String) -> void: _put(field, words))
			line.focus_exited.connect(func() -> void:
				if line.text != str(field["now"].call()):
					_put(field, line.text))
		"choice":
			var box := OptionButton.new()
			page.add_child(box)
			box.position = room.position
			box.fit_to_longest_item = false
			box.clip_text = true
			box.size = room.size
			for option: Array in field["options"]:
				box.add_item(option[1])
			var show := func() -> void:
				box.select(-1)
				var now: Variant = field["now"].call()
				for i in (field["options"] as Array).size():
					if typeof(field["options"][i][0]) == typeof(now) and field["options"][i][0] == now:
						box.select(i)
			show.call()
			_shows.append(show)
			box.item_selected.connect(func(which: int) -> void: _put(field, field["options"][which][0]))
		"color":
			var box := ColorPickerButton.new()
			page.add_child(box)
			box.position = room.position
			box.size = room.size
			box.edit_alpha = false
			box.color = field["now"].call()
			box.popup_closed.connect(func() -> void: _put(field, box.color))
		"action":
			var does := func() -> void:
				if field["sure"] and _sure != field["name"]:
					_sure = field["name"]
					changed.emit("Press \"%s\" again if you are sure." % field["button"])
					return
				_sure = ""
				var said: String = field["put"].call()
				build()
				changed.emit(said)
			press.call(page, room, field["button"], does, false)


func _number(page: Control, room: Rect2, field: Dictionary) -> void:
	var line := LineEdit.new()
	page.add_child(line)
	line.alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.add_theme_constant_override("minimum_character_width", 0)
	var wide := 52.0 if field["bar"] else room.size.x - 76
	line.position = Vector2(room.end.x - 38 - wide, room.position.y)
	line.size = Vector2(wide, room.size.y)
	for way: int in [-1, 1]:
		var button := Button.new()
		page.add_child(button)
		button.text = "–" if way < 0 else "+"
		button.position = Vector2(line.position.x - 38 if way < 0 else line.position.x + wide + 4, room.position.y)
		button.size = Vector2(34, room.size.y)
		button.accessibility_name = "%s %s" % [field["name"], "less" if way < 0 else "more"]
		button.pressed.connect(func() -> void: _put(field, clampf(float(field["now"].call()) + way * float(field["step"]), field["least"], field["most"])))
	var bar: HSlider = null
	if field["bar"]:
		bar = HSlider.new()
		page.add_child(bar)
		bar.min_value = field["least"]
		bar.max_value = field["most"]
		bar.step = field["step"]
		bar.position = room.position + Vector2(0, 3)
		bar.size = Vector2(line.position.x - 46 - room.position.x, room.size.y - 6)
		bar.accessibility_name = field["name"]
	var show := func() -> void:
		var now := float(field["now"].call())
		line.text = str(roundi(now)) if float(field["step"]) >= 1.0 else str(snappedf(now, field["step"]))
		if bar:
			bar.set_value_no_signal(now)
	show.call()
	_shows.append(show)
	var typed := func() -> void:
		# Leaving the field as it is must not round what it stands for.
		var typed_in := line.text
		show.call()
		if line.text == typed_in or not typed_in.strip_edges().is_valid_float():
			return
		line.text = typed_in
		var value := clampf(float(line.text), field["least"], field["most"])
		if not is_equal_approx(value, float(field["now"].call())):
			_put(field, value)
		else:
			show.call()
	line.text_submitted.connect(func(_words: String) -> void: typed.call())
	line.focus_exited.connect(typed)
	if bar:
		bar.value_changed.connect(func(value: float) -> void: line.text = str(roundi(value)))
		bar.drag_ended.connect(func(moved: bool) -> void:
			if moved:
				_put(field, bar.value))


func _put(field: Dictionary, value: Variant) -> void:
	_sure = ""
	var wrong: String = field["put"].call(value)
	for show in _shows:
		show.call()
	_fill()
	changed.emit(wrong)


func _paint() -> void:
	if at["kind"] == "move":
		panel.call(self, Rect2(Vector2.ZERO, size))
		return
	panel.call(self, Rect2(0, 0, LEFT, size.y))
	panel.call(self, Rect2(LEFT + 10, 0, size.x - LEFT - 10, size.y))


func _theme() -> Theme:
	var made := Theme.new()
	made.default_font = font
	made.default_font_size = small
	var flat := func(color: Color, round := 6, edge := Color.TRANSPARENT) -> StyleBoxFlat:
		var box := StyleBoxFlat.new()
		box.bg_color = color
		box.set_corner_radius_all(round)
		box.content_margin_left = 8
		box.content_margin_right = 8
		if edge.a > 0.0:
			box.set_border_width_all(2)
			box.border_color = edge
		return box
	var hot := Color(ink, 0.16)
	for what: String in ["OptionButton", "Button", "ColorPickerButton"]:
		for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
			made.set_stylebox(state, what, flat.call(hole if state == "normal" else (Color.TRANSPARENT if state == "focus" else hot), 6, mark if state == "focus" else Color.TRANSPARENT))
		for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			made.set_color(state, what, ink)
	made.set_stylebox("normal", "LineEdit", flat.call(hole))
	made.set_stylebox("focus", "LineEdit", flat.call(Color.TRANSPARENT, 6, mark))
	made.set_color("font_color", "LineEdit", ink)
	made.set_color("caret_color", "LineEdit", ink)
	made.set_color("font_placeholder_color", "LineEdit", quiet)
	made.set_stylebox("panel", "ItemList", flat.call(hole))
	for state: String in ["selected", "selected_focus", "hovered_selected", "hovered_selected_focus"]:
		made.set_stylebox(state, "ItemList", flat.call(Color(mark, 0.35), 4))
	made.set_stylebox("hovered", "ItemList", flat.call(hot, 4))
	made.set_stylebox("focus", "ItemList", StyleBoxEmpty.new())
	for state: String in ["font_color", "font_selected_color", "font_hovered_color", "font_hovered_selected_color"]:
		made.set_color(state, "ItemList", ink)
	made.set_constant("v_separation", "ItemList", 8)
	made.set_color("font_color", "Label", ink)
	# A thick round bar without a knob.
	var dot := ImageTexture.create_from_image(Image.create_empty(1, 1, false, Image.FORMAT_RGBA8))
	for state: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
		made.set_icon(state, "HSlider", dot)
	for pair: Array in [["slider", hole], ["grabber_area", good], ["grabber_area_highlight", good.lightened(0.15)]]:
		var bar: StyleBoxFlat = flat.call(pair[1], 7)
		bar.content_margin_top = 7
		bar.content_margin_bottom = 7
		bar.content_margin_left = 0
		bar.content_margin_right = 0
		made.set_stylebox(pair[0], "HSlider", bar)
	return made
