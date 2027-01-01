class_name Gauge
extends Control
## How interested somebody is: a bar from red to orange in a silver frame, with the figure in the middle.

var share := 0.0
var words := ""


static func make(parent: Node, value: float, text: String, wide := 120.0) -> Gauge:
	var gauge := Gauge.new()
	gauge.share = clampf(value, 0.0, 1.0)
	gauge.words = text
	gauge.custom_minimum_size = Vector2(wide, 24)
	gauge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	gauge.mouse_filter = Control.MOUSE_FILTER_PASS
	parent.add_child(gauge)
	return gauge


func _ready() -> void:
	if UiKit.motion:
		create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC).tween_method(func(to: float) -> void:
			share = to
			queue_redraw(), 0.0, share, 0.4)


func _draw() -> void:
	paint(self, Rect2(Vector2.ZERO, size), share, words)


static func paint(on: CanvasItem, area: Rect2, filled: float, text: String) -> void:
	on.draw_rect(area, Color("c4c8ce"))
	on.draw_rect(area.grow(-2), Color("6d737c"))
	var inside := area.grow(-3)
	on.draw_rect(inside, Color.BLACK)
	inside = inside.grow(-2)
	var wide := inside.size.x * clampf(filled, 0.0, 1.0)
	if wide > 1.0:
		var hot := Color("d5241b").lerp(Color("e8a02a"), clampf(filled, 0.0, 1.0))
		on.draw_polygon(PackedVector2Array([inside.position, inside.position + Vector2(wide, 0), inside.position + Vector2(wide, inside.size.y), inside.position + Vector2(0, inside.size.y)]), PackedColorArray([Color("d5241b"), hot, hot.darkened(0.25), Color("9c1710")]))
	var font := UiKit.figure_font
	var letters := 16
	while letters > 10 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x > area.size.x - 8:
		letters -= 1
	var at := Vector2(area.position.x + (area.size.x - font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x) / 2, area.position.y + (area.size.y + font.get_ascent(letters) - font.get_descent(letters)) / 2)
	on.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, 4, Color(0, 0, 0, 0.85))
	on.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, Color.WHITE)
