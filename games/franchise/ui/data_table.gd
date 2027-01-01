class_name DataTable
extends Control
## A list with a few worded columns. Click a heading to sort. Rows are chosen with the mouse, the arrow keys or a pad.
## A column is [heading, width, kind, what to show, what to sort by (or null)]. Both get the row's thing.
## Kinds: text, strong, num, overall, grade, stars, club, man, place, share, badge.

signal chosen(thing: Variant)
signal opened(thing: Variant)

const HEAD := 28.0

var columns: Array = []
var things: Array = []
var row_height := 34.0
var at := 0
## Rows with something special: the user's own team.
var lit := Callable()
var _top := 0.0
var _hover := -1
var _sorted := -1
var _down := true
var _faces := {}
var _clip: Control


static func make(parent: Node, place: Rect2, new_columns: Array, new_things: Array, high := 34.0) -> DataTable:
	var table := DataTable.new()
	table.columns = new_columns
	table.things = new_things
	table.row_height = high
	table.clip_contents = true
	table.focus_mode = Control.FOCUS_ALL
	parent.add_child(table)
	table.position = place.position
	table.size = place.size
	table.focus_entered.connect(table.queue_redraw)
	table.focus_exited.connect(table.queue_redraw)
	table.mouse_exited.connect(func() -> void:
		table._hover = -1
		table.queue_redraw())
	return table


func fill(new_things: Array, new_columns: Array = []) -> void:
	things = new_things
	if not new_columns.is_empty():
		columns = new_columns
	at = 0
	_top = 0.0
	_sorted = -1
	queue_redraw()
	if not things.is_empty():
		chosen.emit(things[0])


func pick(row: int) -> void:
	if things.is_empty():
		return
	at = clampi(row, 0, things.size() - 1)
	var room := size.y - HEAD
	_top = clampf(_top, (at + 1) * row_height - room, at * row_height)
	_keep()
	queue_redraw()
	chosen.emit(things[at])


func _keep() -> void:
	_top = clampf(_top, 0, maxf(0, things.size() * row_height - (size.y - HEAD)))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var row := int((event.position.y - HEAD + _top) / row_height) if event.position.y > HEAD else -1
		if row != _hover:
			_hover = row
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP]:
			_top += row_height * (2 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -2)
			_keep()
			queue_redraw()
			accept_event()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			grab_focus()
			if event.position.y < HEAD:
				_sort_at(event.position.x)
			else:
				var row := int((event.position.y - HEAD + _top) / row_height)
				if row < things.size():
					pick(row)
					if event.double_click:
						opened.emit(things[row])
			accept_event()
	elif event.is_action_pressed("ui_down", true) and at < things.size() - 1:
		pick(at + 1)
		accept_event()
	elif event.is_action_pressed("ui_up", true) and at > 0:
		pick(at - 1)
		accept_event()
	elif event.is_action_pressed("ui_accept") and not things.is_empty():
		opened.emit(things[at])
		accept_event()


func _spans() -> Array[Rect2]:
	var sum := 0.0
	for column: Array in columns:
		sum += column[1]
	var spans: Array[Rect2] = []
	var x := 0.0
	var room := size.x - 8
	for column: Array in columns:
		var wide := room * float(column[1]) / sum
		spans.append(Rect2(x, 0, wide, row_height))
		x += wide
	return spans


func _sort_at(x: float) -> void:
	var spans := _spans()
	for i in columns.size():
		if x >= spans[i].position.x and x < spans[i].end.x and columns[i].size() > 4 and columns[i][4] is Callable:
			_down = not _down if _sorted == i else true
			_sorted = i
			var by: Callable = columns[i][4]
			var kept := things.duplicate()
			kept.sort_custom(func(a: Variant, b: Variant) -> bool: return by.call(a) > by.call(b) if _down else by.call(a) < by.call(b))
			things = kept
			pick(0)
			return


func _draw() -> void:
	var look := Look.worn()
	var baseball := look.narrow
	var spans := _spans()
	var first := int(_top / row_height)
	var seen := {}
	for row in range(first, mini(things.size(), first + int(size.y / row_height) + 2)):
		var thing: Variant = things[row]
		var y := HEAD + row * row_height - _top
		var whole := Rect2(0, y, size.x - 8, row_height)
		var is_at := row == at
		var color := look.row(self, whole, {"at": is_at, "focus": has_focus(), "over": row == _hover, "odd": row % 2 == 1, "lit": lit.is_valid() and bool(lit.call(thing))})
		for i in columns.size():
			_cell(look, columns[i], Rect2(spans[i].position + Vector2(8, y), spans[i].size - Vector2(12, 0)), thing, color, is_at, row, seen)
	for key: Variant in _faces.keys():
		if not seen.has(key):
			(_faces[key] as Node).queue_free()
			_faces.erase(key)
	look.headings(self, Rect2(0, 0, size.x, HEAD))
	for i in columns.size():
		var word: String = columns[i][0]
		if i == _sorted:
			word += " ▾" if _down else " ▴"
		look.say(self, Rect2(spans[i].position + Vector2(8, 0), Vector2(spans[i].size.x - 10, HEAD)), word, look.label, 16 if baseball else 13, look.mark if i == _sorted else look.quiet, _side(columns[i][2]))
	var room := size.y - HEAD
	var full := things.size() * row_height
	if full > room + 1:
		var tall := maxf(room * room / full, 24)
		draw_rect(Rect2(size.x - 5, HEAD + (room - tall) * _top / (full - room), 4, tall), look.veil(0.4))


## As much of a club's name as fits without being cut off.
static func _club_words(look: Look, club: Club, room: float, size_of: int) -> String:
	var tries: Array = [club.id]
	if room > 92:
		tries.push_front(club.name)
	if room > 190:
		tries.push_front(club.full())
	for words: String in tries:
		if look.width_of(words, look.strong, size_of) * 0.8 <= room - 42:
			return words
	return club.id


static func _side(kind: String) -> HorizontalAlignment:
	return HORIZONTAL_ALIGNMENT_LEFT if kind in ["text", "strong", "club", "man", "stars", "share", "bold"] else HORIZONTAL_ALIGNMENT_CENTER


func _cell(look: Look, column: Array, place: Rect2, thing: Variant, color: Color, is_at: bool, row: int, seen: Dictionary) -> void:
	var baseball := look.narrow
	var value: Variant = (column[3] as Callable).call(thing)
	var size_of := 19 if baseball else 15
	match column[2] as String:
		"overall":
			if int(value) > 0:
				look.overall(self, Rect2(place.get_center() - Vector2(minf(look.overall_wide, place.size.x) / 2.0, 12), Vector2(minf(look.overall_wide, place.size.x), 24)), int(value), 19 if baseball else 15)
		"grade":
			var good := str(value).left(1)
			look.say(self, place, str(value), look.head if baseball else look.strong, 20 if baseball else 16, color if is_at else {"A": Look.GOOD, "D": Look.WARN, "F": Look.BAD}.get(good, color), HORIZONTAL_ALIGNMENT_CENTER)
		"stars":
			look.star_row(self, place.position + Vector2(0, place.size.y / 2), int(value), 13, Color("d8930f") if look.light and not is_at else (Color("ffcf4a") if not is_at or baseball else Color("a86a00")))
		"club":
			var club: Club = value
			if club:
				Emblem.draw(self, club, Rect2(place.position + Vector2(0, 3), Vector2.ONE * (place.size.y - 6)))
				look.say(self, Rect2(place.position + Vector2(place.size.y + 2, 0), place.size - Vector2(place.size.y + 2, 0)), _club_words(look, club, place.size.x, 16 if baseball else 14), look.strong, 16 if baseball else 14, color)
		"man":
			var man: Man = value
			var left := 0.0
			if row_height >= 40:
				var side := place.size.y - 2
				var spot := Rect2(place.position + Vector2(0, 2), Vector2(side * 0.92, side - 1))
				if spot.position.y >= HEAD - side:
					if not _faces.has(man):
						_faces[man] = Person.face(self, man, spot)
						(_faces[man] as Person).show_behind_parent = false
					(_faces[man] as Person).position = spot.position
					(_faces[man] as Person).visible = spot.position.y > HEAD - 4
					seen[man] = true
				left = side + 6
			look.say(self, Rect2(place.position + Vector2(left, 0), place.size - Vector2(left, 0)), man.full(), look.strong, 17 if baseball else 15, color)
			if man.hurt != "":
				var wide := look.strong.get_string_size(man.full(), HORIZONTAL_ALIGNMENT_LEFT, -1, 17 if baseball else 15).x
				if left + wide + 20 < place.size.x:
					Look.icon(self, "hurt", Rect2(place.position + Vector2(left + wide + 6, place.size.y / 2 - 7), Vector2(14, 14)), Look.BAD if not is_at else (Color("d3302a") if not look.light else color))
		"share":
			var share := float(value)
			Look.bar(self, Rect2(place.position + Vector2(0, place.size.y / 2 - 4), Vector2(place.size.x - 46, 8)), share / 100.0, look.mark if not is_at else color, Color(color, 0.16))
			look.say(self, place, "%d%%" % roundi(share), look.label, 16 if baseball else 13, color, HORIZONTAL_ALIGNMENT_RIGHT)
		"badge":
			if str(value) != "":
				Look.icon(self, str(value), Rect2(place.get_center() - Vector2(9, 9), Vector2(18, 18)), {"gem": Color("6fe08c") if not look.light else Look.GOOD, "bust": Look.BAD, "check": Look.GOOD}.get(value, color) if not is_at else color)
		"text":
			look.say(self, place, str(value), look.body, size_of - 3 if baseball else 14, color if is_at else color.lerp(look.quiet, 0.35))
		"strong", "bold":
			look.say(self, place, str(value), look.strong, 17 if baseball else 15, color)
		"plus":
			if value != null:
				look.say(self, place, "%+d" % int(value), look.label, size_of, color if is_at else (Look.GOOD if int(value) > 0 else (Look.BAD if int(value) < 0 else color)), HORIZONTAL_ALIGNMENT_CENTER)
		_:
			look.say(self, place, str(value), look.label, size_of, color, HORIZONTAL_ALIGNMENT_CENTER)
