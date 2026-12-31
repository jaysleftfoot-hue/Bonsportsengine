class_name Press
extends Button
## Every button of the menus. What it looks like is up to the look (Look.button). kind: plain, main, tile, tab, line, round, bare.

var kind := "plain"
var title := ""
var under := ""
var icon_name := ""
var lit := false


static func make(parent: Node, place: Rect2, words: String, does: Callable, how := "plain", picture := "") -> Press:
	var press := Press.new()
	press.title = words
	press.kind = how
	press.icon_name = picture
	for state: String in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		press.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	if does.is_valid():
		press.pressed.connect(does)
	press.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	press.accessibility_name = words
	parent.add_child(press)
	press.position = place.position
	press.size = place.size
	for change: Signal in [press.mouse_entered, press.mouse_exited, press.focus_entered, press.focus_exited, press.button_down, press.button_up]:
		change.connect(press.queue_redraw)
	return press


func _draw() -> void:
	Look.worn().button(self, Rect2(Vector2.ZERO, size), (is_hovered() or has_focus()) and not disabled)
