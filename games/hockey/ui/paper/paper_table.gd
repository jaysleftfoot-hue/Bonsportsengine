class_name PaperTable
extends Control
## A table in the small type of a box score: rows of short texts in columns, drawn in one go.
## The first column takes the room that is left. `bold` rows are set heavier, `ruled` rows have a line under them.

var rows: Array = []
## Width of every column after the first, in pixels.
var widths: Array[float] = []
var bold := {}
var ruled := {}
var letters := 14
var line := 18.0


static func make(parent: Node, new_rows: Array, new_widths: Array[float], new_letters := 14) -> PaperTable:
	var table := PaperTable.new()
	table.rows = new_rows
	table.widths = new_widths
	table.letters = new_letters
	table.line = new_letters + 4.0
	table.custom_minimum_size.y = table.line * new_rows.size()
	table.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	table.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(table)
	return table


func _draw() -> void:
	var font := PaperLook.font("agate")
	var rest := 0.0
	for width in widths:
		rest += width
	var first := maxf(size.x - rest, 20.0)
	for index in rows.size():
		var row: Array = rows[index]
		var base := index * line + letters
		var color := PaperLook.INK
		var left := 0.0
		for cell in row.size():
			var width := first if cell == 0 else widths[cell - 1]
			var text := str(row[cell])
			draw_string(font, Vector2(left, base), text, HORIZONTAL_ALIGNMENT_LEFT if cell == 0 else HORIZONTAL_ALIGNMENT_RIGHT, width - (6.0 if cell == 0 else 0.0), letters, color)
			if bold.has(index):
				draw_string(font, Vector2(left + 0.6, base), text, HORIZONTAL_ALIGNMENT_LEFT if cell == 0 else HORIZONTAL_ALIGNMENT_RIGHT, width - (6.0 if cell == 0 else 0.0), letters, color)
			left += width
		if ruled.has(index):
			draw_rect(Rect2(0, (index + 1) * line - 1, size.x, 1), Color(PaperLook.INK, 0.6))
