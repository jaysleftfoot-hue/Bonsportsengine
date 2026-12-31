class_name Press
extends Button
## Every button of the menus. What it looks like is up to the look (Look.button). kind: plain, main, tile, tab, line, round, bare.

var kind := "plain"
var title := ""
var under := ""
var icon_name := ""
var lit := false
## For big tiles: a color by its name, a school whose letters fill it, the school whose color it has, and a yellow ribbon.
var shade := ""
var crest: Club
var own: Club
var ribbon := ""
## What a tile shows is cut off at its edges, so it is drawn on a sheet of its own.
var cut: Control
## Whether something else shows that the mouse is on it.
var quiet_box := false
## How far the light has run across a main button, 0 to 1.
var gleam := -1.0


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
	if how == "tile" and Look.worn().has_menus:
		press.cut = Control.new()
		press.cut.clip_contents = true
		press.cut.mouse_filter = Control.MOUSE_FILTER_IGNORE
		press.add_child(press.cut)
		press.cut.size = place.size
		press.cut.draw.connect(func() -> void: Look.worn().tile(press, press.cut, press.is_hot()))
	press.position = place.position
	press.size = place.size
	for change: Signal in [press.mouse_entered, press.mouse_exited, press.focus_entered, press.focus_exited, press.button_down, press.button_up]:
		change.connect(press.again)
	if how == "main" and not Motion.still:
		var run := press.create_tween().set_loops()
		run.tween_interval(4.5)
		run.tween_method(press._gleams, 0.0, 1.0, 0.8)
		run.tween_callback(press._gleams.bind(-1.0))
	return press


func _gleams(much: float) -> void:
	gleam = much
	queue_redraw()


func again() -> void:
	queue_redraw()
	if cut:
		cut.queue_redraw()


func is_hot() -> bool:
	return (is_hovered() or has_focus()) and not disabled


func _draw() -> void:
	if quiet_box:
		return
	Look.worn().button(self, Rect2(Vector2.ZERO, size), is_hot())
	if gleam >= 0.0 and not disabled:
		var x := lerpf(10.0, size.x - 44.0, gleam)
		draw_colored_polygon(PackedVector2Array([Vector2(x + 14, 3), Vector2(x + 34, 3), Vector2(x + 20, size.y - 3), Vector2(x, size.y - 3)]), Color(1, 1, 1, 0.40 * sin(gleam * PI)))
