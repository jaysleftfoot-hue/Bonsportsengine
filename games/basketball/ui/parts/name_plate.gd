class_name NamePlate
extends Control
## The strip with a name at the top of a card: grey, fading in from the left and cut off on a slant, with something after the cut.

const TALL := 30.0

var text := ""
## What stands after the cut: gold stars, or words.
var stars := -1
var after := ""
var note := ""
var note_color := Color("a01713")


static func make(parent: Node, title: String) -> NamePlate:
	var plate := NamePlate.new()
	plate.text = title
	plate.custom_minimum_size.y = TALL
	plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(plate)
	return plate


func with_stars(many: int) -> NamePlate:
	stars = many
	queue_redraw()
	return self


## Such as "31" and "RANK" on a plate in the conference's color.
func with_note(value: String, title: String, color: Color) -> NamePlate:
	after = value
	note = title
	note_color = color
	queue_redraw()
	return self


func _draw() -> void:
	var right := 132.0 if stars >= 0 else (152.0 if note != "" else 0.0)
	var end := size.x - right
	var lean := size.y * 0.5
	var clear := Color(0.42, 0.45, 0.50, 0.0)
	var full := Color(0.36, 0.39, 0.44, 0.92)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(end, 0), Vector2(end - lean, size.y), Vector2(0, size.y)]), PackedColorArray([clear, full, full.darkened(0.45), clear]))
	var font := UiKit.head_font
	var letters := 21
	while letters > 13 and font.get_string_size(text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x > end - lean - 20:
		letters -= 1
	var line := (size.y + font.get_ascent(letters) - font.get_descent(letters)) / 2
	draw_string(font, Vector2(12, line), text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, letters, Color.WHITE)
	if stars >= 0:
		for i in 5:
			star(self, Vector2(end + 14 + i * 23, size.y / 2), 11.0, Color("ffe645") if i < stars else Color(0.35, 0.34, 0.2, 0.6))
	elif note != "":
		draw_string(font, Vector2(end - lean, line), after, HORIZONTAL_ALIGNMENT_CENTER, 72, 21, Color.WHITE)
		draw_colored_polygon(PackedVector2Array([Vector2(size.x - 78, 0), Vector2(size.x, 0), Vector2(size.x, size.y), Vector2(size.x - 78 - lean, size.y)]), note_color)
		draw_string(font, Vector2(size.x - 78, line), note, HORIZONTAL_ALIGNMENT_CENTER, 72, 19, Color.WHITE)


static func star(on: CanvasItem, middle: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 10:
		points.append(middle + Vector2.from_angle(-PI / 2 + i * PI / 5) * (radius if i % 2 == 0 else radius * 0.42))
	on.draw_colored_polygon(points, color)
