class_name DevMode
extends RefCounted
## Tools for whoever builds the game. Nothing of them shows until dev mode is on: Ctrl+Shift+D on the start screen turns it on and off, and it
## stays that way. Started with "-- dev" it is on for that time only.

const PATH := "user://dev.cfg"


static func is_on() -> bool:
	if "dev" in OS.get_cmdline_user_args():
		return true
	var file := ConfigFile.new()
	return file.load(PATH) == OK and bool(file.get_value("dev", "on", false))


static func turn() -> void:
	var file := ConfigFile.new()
	file.set_value("dev", "on", not is_on())
	file.save(PATH)


static func is_key(event: InputEvent) -> bool:
	var key := event as InputEventKey
	return key != null and key.pressed and not key.is_echo() and key.keycode == KEY_D and key.ctrl_pressed and key.shift_pressed


## The way in, in the corner of the start screen.
static func offer(screen: Control, open: Callable) -> void:
	if not is_on():
		return
	var button := UiKit.button(screen, "DEV: TEST RINK", open)
	button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 10)
