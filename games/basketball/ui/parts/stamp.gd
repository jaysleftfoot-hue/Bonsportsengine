class_name Stamp
extends Control
## A rubber stamp across a card, such as UNSIGNED: red ink, crooked and worn.

var text := ""
var ink := Color("d8352c")


static func make(parent: Node, words: String, color := Color("d8352c")) -> Stamp:
	var stamp := Stamp.new()
	stamp.text = words.to_upper()
	stamp.ink = color
	stamp.custom_minimum_size = Vector2(150, 96)
	stamp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(stamp)
	return stamp


func _ready() -> void:
	if UiKit.motion:
		# It comes down on the page.
		pivot_offset = size / 2 if size.x > 0 else custom_minimum_size / 2
		var tween := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.tween_property(self, "scale", Vector2.ONE, 0.16).from(Vector2(1.7, 1.7)).set_delay(0.12)
		tween.tween_property(self, "modulate:a", 1.0, 0.12).from(0.0).set_delay(0.12)


func _draw() -> void:
	var font := UiKit.head_font
	var letters := 27
	while letters > 12 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x > 124:
		letters -= 1
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x
	draw_set_transform(size / 2, 0.42, Vector2.ONE)
	var half := wide / 2 + 6
	for side: float in [-1.0, 1.0]:
		var y := side * (letters * 0.5 + 13)
		# A bracket drawn with a brush: thick in the middle, with a hook at each end.
		var brush := PackedVector2Array()
		for i in 13:
			brush.append(Vector2(lerpf(-half, half, i / 12.0), y + sin(i * 2.1) * 0.8))
		draw_polyline(brush, ink, 5.0, true)
		for end: float in [-half, half]:
			draw_line(Vector2(end, y - side * 1.0), Vector2(end + signf(end) * 1.5, y - side * 11.0), ink, 4.6, true)
	draw_string_outline(font, Vector2(-wide / 2, letters * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, 2, ink)
	draw_string(font, Vector2(-wide / 2, letters * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, ink)
	# Where the ink didn't take.
	var chance := RandomNumberGenerator.new()
	chance.seed = hash(text)
	for i in 34:
		draw_circle(Vector2(chance.randf_range(-half, half), chance.randf_range(-letters, letters)), chance.randf_range(0.5, 1.5), Color(0.01, 0.015, 0.03, 0.75))
	draw_set_transform(Vector2.ZERO)
