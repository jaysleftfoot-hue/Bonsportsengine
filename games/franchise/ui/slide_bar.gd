class_name SlideBar
extends HSlider
## A thick slider in the colors of the game's own look. moves gets every value on the way; done is called once it is let go,
## or after every step with the keyboard.


static func make(parent: Canvas, place: Rect2, words: String, least: float, most: float, by: float, now: float, moves: Callable, done: Callable) -> SlideBar:
	var bar := SlideBar.new()
	bar.min_value = least
	bar.max_value = most
	bar.step = by
	bar.value = now
	bar.scrollable = false
	bar.accessibility_name = words
	bar.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var look := parent.look
	for part: Array in [["slider", look.quiet.lerp(look.deep, 0.6)], ["grabber_area", look.mark], ["grabber_area_highlight", look.mark.lightened(0.2)]]:
		var box := StyleBoxFlat.new()
		box.bg_color = part[1]
		box.set_corner_radius_all(6)
		box.content_margin_top = 6
		box.content_margin_bottom = 6
		bar.add_theme_stylebox_override(part[0], box)
	parent.add_child(bar)
	bar.position = place.position
	bar.size = place.size
	var held := [false]
	bar.drag_started.connect(func() -> void: held[0] = true)
	bar.drag_ended.connect(func(changed: bool) -> void:
		held[0] = false
		if changed:
			done.call())
	bar.value_changed.connect(func(value: float) -> void:
		moves.call(value)
		if not held[0]:
			done.call())
	return bar
