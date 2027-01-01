class_name CameraChoice
extends RefCounted
## Which camera a game is watched from: the broadcast one high in the stands, from behind one end, or at ice level. The choice is kept
## for every game. See Broadcast.

const SETTINGS := "user://settings.cfg"
const CHOICES: Array[String] = ["broadcast", "end", "ice"]
const WORDS: Array[String] = ["Broadcast", "End view", "Ice level"]
const ABOUT: Array[String] = ["The TV camera high in the stands, from the side", "From high up behind one end, looking down the length of the ice", "From just inside the boards"]
const IN_USE := Color(1.0, 0.80, 0.25)

## The choice, or "" until it has been read from the settings.
static var _now := ""


static func choice() -> String:
	if _now == "":
		var file := ConfigFile.new()
		_now = str(file.get_value("match", "camera", "broadcast")) if file.load(SETTINGS) == OK else "broadcast"
		if not _now in CHOICES:
			_now = "broadcast"
	return _now


static func set_choice(chosen: String) -> void:
	_now = chosen
	var file := ConfigFile.new()
	# Keeps any other settings stored in the same file.
	file.load(SETTINGS)
	file.set_value("match", "camera", chosen)
	file.save(SETTINGS)


static func give(to: Broadcast, chosen: String) -> void:
	to.behind = chosen == "end"
	to.ice_level = chosen == "ice"


## A button for each, and the one in use stays pressed.
static func add_buttons(row: Container, to: Broadcast) -> void:
	var name := Label.new()
	name.text = "Camera:"
	name.add_theme_color_override("font_color", Color(0.72, 0.76, 0.82))
	row.add_child(name)
	var group := ButtonGroup.new()
	for i in CHOICES.size():
		var button := Button.new()
		button.text = WORDS[i]
		button.tooltip_text = ABOUT[i]
		button.toggle_mode = true
		for state: String in ["font_pressed_color", "font_hover_pressed_color"]:
			button.add_theme_color_override(state, IN_USE)
		button.button_group = group
		button.button_pressed = CHOICES[i] == choice()
		button.pressed.connect(func() -> void:
			set_choice(CHOICES[i])
			give(to, CHOICES[i]))
		row.add_child(button)
	give(to, choice())
