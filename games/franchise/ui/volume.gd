class_name Volume
extends HSlider
## How loud a watched game is, from off to full, for the row of buttons above the picture. Kept for every franchise.


static func make(parent: Node, place: Rect2) -> Volume:
	var made := Volume.new()
	made.max_value = 1.0
	made.step = 0.05
	made.value = BseSounds.level()
	made.accessibility_name = "Sound"
	made.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for part: String in ["slider", "grabber_area", "grabber_area_highlight", "focus"]:
		made.add_theme_stylebox_override(part, StyleBoxEmpty.new())
	for part: String in ["grabber", "grabber_highlight", "grabber_disabled", "tick"]:
		made.add_theme_icon_override(part, ImageTexture.new())
	made.value_changed.connect(func(now: float) -> void:
		BseSounds.set_level(now)
		made.queue_redraw())
	for change: Signal in [made.mouse_entered, made.mouse_exited, made.focus_entered, made.focus_exited]:
		change.connect(made.queue_redraw)
	parent.add_child(made)
	made.position = place.position
	made.size = place.size
	return made


func _draw() -> void:
	var look := Look.now
	var box := Rect2(Vector2.ZERO, size)
	draw_rect(box, Color(0.04, 0.05, 0.08, 0.78))
	draw_rect(box, Color(1, 1, 1, 0.75 if has_focus() else 0.28), false, 1.0)
	look.say(self, Rect2(10, 0, 92, size.y), "Sound off" if value <= 0.0 else "Sound", look.strong, 14, Color.WHITE)
	var from := 84.0 if value <= 0.0 else 62.0
	var line := Rect2(from, size.y * 0.5 - 2.5, size.x - from - 14.0, 5.0)
	draw_rect(line, Color(1, 1, 1, 0.25))
	draw_rect(Rect2(line.position, Vector2(line.size.x * value, 5.0)), Color.WHITE)
	draw_circle(Vector2(line.position.x + line.size.x * value, size.y * 0.5), 6.5 if is_hovered_now() else 5.5, Color.WHITE, true, -1.0, true)


func is_hovered_now() -> bool:
	return has_focus() or Rect2(Vector2.ZERO, size).has_point(get_local_mouse_position())
