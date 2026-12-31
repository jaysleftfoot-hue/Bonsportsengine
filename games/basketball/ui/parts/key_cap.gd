class_name KeyCap
extends Button
## A small key of the keyboard beside the tabs: pressing it does what the key does.


static func make(parent: Node, letter: String, tip: String, action: Callable) -> KeyCap:
	var cap := KeyCap.new()
	cap.text = letter
	cap.tooltip_text = tip
	cap.focus_mode = Control.FOCUS_NONE
	cap.custom_minimum_size = Vector2(24, 20)
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cap.add_theme_font_override("font", UiKit.bold_font)
	cap.add_theme_font_size_override("font_size", 13)
	for state: String in ["normal", "hover", "pressed"]:
		var plate := Gloss.make(Color("2c3441") if state == "normal" else Color("4a5668"), 6, 0, 0.0, 1.0)
		plate.radius = 4.0
		cap.add_theme_stylebox_override(state, plate)
	cap.pressed.connect(action)
	parent.add_child(cap)
	return cap
