class_name PaperBoard
extends Control
## A list on a newspaper page whose lines can be clicked: the big board and the mock draft. Drawn in one go.
## A column is [heading, width, side], a width of 0 takes the room that is left. Rows are { cells, thing, marked, ruled }; a cell
## is text or { text, icon, bold, soft }.

signal chosen(thing: Variant)

const HEAD := 24.0
const LINE := 27.0
const LETTERS := 16

var columns: Array = []
var rows: Array = []
var _over := -1


static func make(parent: Node, new_columns: Array, new_rows: Array) -> PaperBoard:
	var board := PaperBoard.new()
	board.columns = new_columns
	board.rows = new_rows
	board.custom_minimum_size.y = HEAD + LINE * new_rows.size()
	board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board.mouse_filter = Control.MOUSE_FILTER_PASS
	board.mouse_exited.connect(board._point.bind(-1))
	parent.add_child(board)
	return board


func _point(row: int) -> void:
	if row != _over:
		_over = row
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if row >= 0 else Control.CURSOR_ARROW
		queue_redraw()


func _row_at(y: float) -> int:
	var row := floori((y - HEAD) / LINE)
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
	var agate := PaperLook.font("agate")
	var strong := PaperLook.font("bold")
	var rest := size.x
	for column: Array in columns:
		rest -= float(column[1])
	var left := 0.0
	for index in columns.size():
		var wide: float = columns[index][1] if columns[index][1] > 0 else rest
		var side: HorizontalAlignment = columns[index][2]
		draw_string(agate, Vector2(left, 15), str(columns[index][0]).to_upper(), side, wide - 10, 13, PaperLook.SOFT)
		for number in rows.size():
			var row: Dictionary = rows[number]
			var top := HEAD + number * LINE
			if index == 0:
				if row.get("marked", false):
					draw_rect(Rect2(-6, top, size.x + 12, LINE), Color(PaperLook.INK, 0.11))
				if number == _over:
					draw_rect(Rect2(-6, top, size.x + 12, LINE), Color(PaperLook.INK, 0.08))
				draw_rect(Rect2(0, top, size.x, 1), Color(PaperLook.INK, 0.9 if number == 0 else 0.16))
			var cell: Variant = row["cells"][index]
			var text := str(cell["text"]) if cell is Dictionary else ("" if cell == null else str(cell))
			var at := left
			var room := wide - 10
			if cell is Dictionary and cell.get("icon"):
				draw_texture_rect(cell["icon"], Rect2(left, top + 3, 21, 21), false)
				at += 28
				room -= 28
			var bold: bool = cell is Dictionary and cell.get("bold", false)
			var line := TextLine.new()
			line.add_string(text, strong if bold else agate, LETTERS + 1 if bold else LETTERS)
			line.width = room
			line.alignment = side
			line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			line.draw(get_canvas_item(), Vector2(at, top + (LINE - line.get_size().y) / 2.0), PaperLook.SOFT if cell is Dictionary and cell.get("soft", false) else PaperLook.INK)
		left += wide
	draw_rect(Rect2(0, size.y - 1, size.x, 1), Color(PaperLook.INK, 0.9))
