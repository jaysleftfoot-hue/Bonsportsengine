class_name BseNewsTable
extends Control
## A table in a newspaper, drawn in one go. Lines with a thing can be clicked.
## A column is [heading, width, side]; a width of 0 takes the room that is left. Without any heading there is no top line.
## A row is { cells, thing, marked }; a cell is text or { text, icon, bold, soft }.

signal chosen(thing: Variant)

const TOP := 22.0

var press: BseNewsprint
var columns: Array = []
var rows: Array = []
var line := 25.0
var _head := 0.0
var _over := -1


static func make(parent: Node, new_press: BseNewsprint, new_columns: Array, new_rows: Array, tall := 25.0) -> BseNewsTable:
	var table := BseNewsTable.new()
	table.press = new_press
	table.columns = new_columns
	table.rows = new_rows
	table.line = tall
	table._head = TOP if new_columns.any(func(one: Array) -> bool: return str(one[0]) != "") else 0.0
	table.custom_minimum_size.y = table._head + tall * new_rows.size() + 1.0
	table.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	table.mouse_filter = Control.MOUSE_FILTER_PASS
	table.mouse_exited.connect(table._point.bind(-1))
	parent.add_child(table)
	return table


func _point(row: int) -> void:
	if row != _over:
		_over = row
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if row >= 0 else Control.CURSOR_ARROW
		queue_redraw()


func _row_at(y: float) -> int:
	var row := floori((y - _head) / line)
	return row if row >= 0 and row < rows.size() and rows[row].get("thing") != null else -1


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_point(_row_at(event.position.y))
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var row := _row_at(event.position.y)
		if row >= 0:
			accept_event()
			chosen.emit(rows[row]["thing"])


func _draw() -> void:
	var small := press.font("small")
	var bold := press.font("bold")
	var letters := mini(16, roundi(line * 0.64))
	var rest := size.x
	for column: Array in columns:
		rest -= float(column[1])
	for number in rows.size():
		var top := _head + number * line
		if rows[number].get("marked", false):
			draw_rect(Rect2(-5, top, size.x + 10, line), Color(press.spot, 0.16))
		if number == _over:
			draw_rect(Rect2(-5, top, size.x + 10, line), Color(press.ink, 0.10))
		if number > 0 or _head > 0.0:
			draw_rect(Rect2(0, top, size.x, 1), Color(press.ink, 0.85 if number == 0 else 0.16))
	var left := 0.0
	for index in columns.size():
		var wide: float = columns[index][1] if columns[index][1] > 0 else rest
		var side: HorizontalAlignment = columns[index][2]
		if _head > 0.0:
			draw_string(small, Vector2(left, 15), str(columns[index][0]), side, wide - 8, 14, press.soft)
		for number in rows.size():
			var cell: Variant = rows[number]["cells"][index]
			var part: Dictionary = cell if cell is Dictionary else {}
			var at := left
			var room := wide - 8
			if part.get("icon"):
				draw_texture_rect(part["icon"], Rect2(left, _head + number * line + (line - 20) / 2.0, 20, 20), false)
				at += 26
				room -= 26
			var text := TextLine.new()
			text.add_string(str(part.get("text", "")) if cell is Dictionary else ("" if cell == null else str(cell)), bold if part.get("bold", false) else small, letters)
			text.width = room
			text.alignment = side
			text.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			text.draw(get_canvas_item(), Vector2(at, _head + number * line + (line - text.get_size().y) / 2.0), press.soft if part.get("soft", false) else press.ink)
		left += wide
