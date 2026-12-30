class_name MenuPlate
extends Button
## One big line of the main menu: a plate that leans forward with an icon and heavy letters. The one under the pointer
## or the keyboard is filled with the team's color and moves out a little. With `under` it is a tall one with a second line.

const TALL := 54.0
const TALLER := 92.0
const OUT := 16.0

var title := ""
var under := ""
var icon_name := ""
## Shown instead of the icon, such as a team's logo.
var crest: Texture2D
## The one to press most of the time: in the color of the buttons that go on.
var is_main := false
var _out := 0.0
var _moving: Tween


static func make(parent: Node, new_title: String, new_icon: String, action: Callable, new_under := "") -> MenuPlate:
	var plate := MenuPlate.new()
	plate.title = new_title
	plate.under = new_under
	plate.icon_name = new_icon
	plate.accessibility_name = new_title if new_under == "" else "%s: %s" % [new_title, new_under]
	plate.custom_minimum_size = Vector2(280, TALLER if new_under != "" else TALL)
	plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	plate.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		plate.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	plate.pressed.connect(action)
	# The pointer and the keyboard light the same line, so that never two are lit.
	plate.mouse_entered.connect(plate.grab_focus)
	plate.focus_entered.connect(plate._slide.bind(1.0))
	plate.focus_exited.connect(plate._slide.bind(0.0))
	parent.add_child(plate)
	return plate


func _slide(to: float) -> void:
	if _moving:
		_moving.kill()
	if UiKit.motion and is_visible_in_tree():
		_moving = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		_moving.tween_method(_move, _out, to, UiKit.QUICK)
	else:
		_move(to)


func _move(now: float) -> void:
	_out = now
	queue_redraw()


func _draw() -> void:
	var lit := has_focus()
	var lean := size.y * UiKit.SLANT
	var left := OUT * _out
	var right := size.x - OUT * (1.0 - _out)
	var face := UiKit.GO if is_main else UiKit.TEAM_FILL
	if not lit:
		face = Color(UiKit.GO.lerp(UiKit.BACKGROUND, 0.12), 1.0) if is_main else Color(UiKit.PANEL.lerp(UiKit.RAISED, 0.35), 0.93)
	elif button_pressed or is_pressed():
		face = face.darkened(0.15)
	var ink := Palette.ink_on(face) if lit or is_main else UiKit.TEXT
	var themed := UiKit.look.id != MenuLook.DEFAULT
	var points := PackedVector2Array([Vector2(left + lean, 0), Vector2(right, 0), Vector2(right - lean, size.y), Vector2(left, size.y)])
	if themed:
		# The same shape and colors as the buttons of the theme.
		var kind := "GoButton" if is_main else ("MainButton" if lit else "Button")
		# Asked of the column it stands in, because this button itself has empty boxes.
		var among := get_parent() as Control
		draw_style_box(among.get_theme_stylebox("hover" if lit and is_main else "normal", kind), Rect2(left, 0, right - left, size.y))
		ink = among.get_theme_color("font_color", kind)
		lean = 6.0
	else:
		draw_colored_polygon(points, face)
	# A stripe in the team's second color down the leading edge.
	var stripe := UiKit.TEAM_SECOND if not is_main else Color.WHITE
	if not themed:
		draw_colored_polygon(PackedVector2Array([Vector2(left + lean, 0), Vector2(left + lean + 7, 0), Vector2(left + 7, size.y), Vector2(left, size.y)]), stripe)
	points.append(points[0])
	if not themed:
		draw_polyline(points, Color.WHITE if lit else Color(1, 1, 1, 0.14), 2.0 if lit else 1.0, true)
	var across := size.y * 0.72 if crest else 26.0
	var at := left + lean + 18.0
	if crest:
		draw_texture_rect(crest, Rect2(at, (size.y - across) / 2, across, across), false)
	else:
		draw_texture_rect(Icons.of(icon_name, 26), Rect2(at, (size.y - across) / 2, across, across), false, ink)
	at += across + 16.0
	var room := right - lean - 14.0 - at
	var letters := 32 if under != "" else 28
	var font := UiKit.title_font
	while letters > UiKit.TITLE and font.get_string_size(title.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x > room:
		letters -= 1
	var high := font.get_ascent(letters) - font.get_descent(letters)
	var base := (size.y + high) / 2 if under == "" else size.y / 2 - 4.0
	draw_string(font, Vector2(at, base), title.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, letters, ink)
	var next := base + 21.0
	for line in under.split("\n", false):
		var small := UiKit.TITLE - 1 if next < base + 30.0 else UiKit.BODY
		draw_string(UiKit.label_font, Vector2(at, next), TeamTile._fitted(line, UiKit.label_font, small, room), HORIZONTAL_ALIGNMENT_LEFT, -1, small, ink)
		next += 18.0
