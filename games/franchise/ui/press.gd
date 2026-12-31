class_name Press
extends Button
## Every button of the menus. kind: plain, main, tile, tab, chip, round, bare.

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
	var look := Look.now
	var all := Rect2(Vector2.ZERO, size)
	var hot := (is_hovered() or has_focus()) and not disabled
	var baseball := look.sport == Sport.BASEBALL
	if look.sport == Sport.BASKETBALL and kind in ["main", "tab", "plain", "line"]:
		_hoop(look, all, hot)
		return
	match kind:
		"main":
			var color := (look.deep if baseball else look.mark)
			if hot:
				color = color.lightened(0.16)
			if baseball:
				draw_rect(all, color)
				draw_rect(Rect2(0, size.y - 4, size.x, 4), Look.light_enough(look.second, 4.0))
			else:
				Look.slab(self, all, color, 0.18)
			look.say(self, all.grow_individual(-14, 0, -14, 0), title.to_upper(), look.head, 21 if baseball else 17, Look.ink_on(color), HORIZONTAL_ALIGNMENT_CENTER)
		"tile":
			var back := look.deep if lit else (Color("2c3037") if hot else Color("15171b"))
			draw_rect(all, back)
			draw_rect(Rect2(0, 0, size.x, 4), (Look.light_enough(look.second, 4.0) if lit else Color(1, 1, 1, 0.14)))
			Look.icon(self, icon_name, Rect2(size.x / 2 - 13, 13, 26, 26), Color.WHITE if lit or hot else look.quiet)
			look.say(self, Rect2(4, 41, size.x - 8, 22), title.to_upper(), look.head, 18, Color.WHITE if lit or hot else Color("d5d9df"), HORIZONTAL_ALIGNMENT_CENTER)
		"tab":
			if lit:
				if baseball:
					draw_rect(all, look.deep)
				else:
					draw_rect(all, Color("eef1f4"))
			elif hot:
				draw_rect(all, Color(1, 1, 1, 0.14) if not baseball else Color("33383f"))
			elif baseball:
				draw_rect(all, Color("15171b"))
			look.say(self, all.grow_individual(-8, 0, -8, 0), title.to_upper() if baseball else title, look.head if baseball else look.strong, 18 if baseball else 16, (Color.WHITE if baseball else Color("0a0d12")) if lit else (Color.WHITE if hot else Color("c9ced6")), HORIZONTAL_ALIGNMENT_CENTER)
		"line":
			# A line of the left-hand list in football.
			if hot or lit:
				Look.slab(self, all, Color("eef1f4") if hot else Color(1, 1, 1, 0.10), 0.0)
				draw_rect(Rect2(0, 0, 4, size.y), look.mark)
			look.say(self, Rect2(16, 0, size.x - 24, size.y), title, look.strong, 17, Color("0a0d12") if hot else look.ink)
			if under != "":
				look.say(self, Rect2(16, 0, size.x - 28, size.y), under, look.label, 14, Color("394150") if hot else look.quiet, HORIZONTAL_ALIGNMENT_RIGHT)
		"round":
			draw_circle(size / 2, size.x / 2, look.deep if hot else Color("2a2e35"), true, -1, true)
			Look.icon(self, icon_name, Rect2(size / 2 - Vector2(10, 10), Vector2(20, 20)), Color.WHITE)
		"bare":
			if hot:
				draw_rect(all, Color(1, 1, 1, 0.12))
		_:
			draw_rect(all, Color("3a4049") if hot else Color("2a2f37"))
			look.say(self, all.grow_individual(-10, 0, -10, 0), title.to_upper() if baseball else title, look.head if baseball else look.strong, 18 if baseball else 15, Color("7c838d") if disabled else Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	if has_focus() and kind != "line":
		draw_rect(all.grow(-1), Color.WHITE, false, 2)


## Basketball: round corners and leaning capitals. The page you are on has a line in the team's color under it.
func _hoop(look: Look, all: Rect2, hot: bool) -> void:
	match kind:
		"main":
			var color := look.mark.lightened(0.16) if hot else look.mark
			Look.fill(self, all, color, 5)
			look.say(self, all.grow_individual(-12, 0, -12, 0), title.to_upper(), look.head_tilted, 18 if size.y < 50 else 21, Look.ink_on(color), HORIZONTAL_ALIGNMENT_CENTER)
		"tab":
			if lit or hot:
				Look.fill(self, all, Color(look.mark, 0.20) if lit else Color(1, 1, 1, 0.10), 4)
			elif size.y < 50:
				Look.fill(self, all, Color(0.05, 0.05, 0.06, 0.85), 4)
			if lit:
				draw_rect(Rect2(0, size.y - 3, size.x, 3), look.mark)
			look.say(self, all.grow_individual(-6, 0, -6, 0), title, look.head_tilted if size.y >= 50 else look.strong, 18 if size.y >= 50 else 15, Color.WHITE if lit or hot else Color("b9bec7"), HORIZONTAL_ALIGNMENT_CENTER)
		_:
			Look.fill(self, all, Color("41464f") if hot else Color("2a2d34"), 5)
			look.say(self, all.grow_individual(-8, 0, -8, 0), title, look.strong, 15, Color("7c838d") if disabled else Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	if has_focus():
		draw_rect(all.grow(-1), Color.WHITE, false, 2)
