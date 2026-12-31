class_name TopFrame
extends Control
## The top of every page: a bar of brushed silver with the page's name in black, a steel pipe that swoops down from the logo,
## and the dark strip under it. `groups` lies on the dark end of the bar and `strip` is the row under it.

const TALL := 86.0
const BAR := Vector2(11, 49)
const STRIP := Vector2(49, 80)
## Where the pipe has come down to the strip.
const BEND := 236.0

var groups := HBoxContainer.new()
var strip := HBoxContainer.new()
var _title := Label.new()


func _init() -> void:
	custom_minimum_size.y = TALL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	groups.add_theme_constant_override("separation", 0)
	strip.add_theme_constant_override("separation", 10)
	for part: Control in [_title, groups, strip]:
		add_child(part)
		part.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_title.offset_top = BAR.x
	_title.offset_bottom = BAR.y
	_title.offset_right = -20
	_title.offset_left = BEND
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	groups.offset_top = BAR.x + 2
	groups.offset_bottom = BAR.y - 2
	groups.offset_left = 196
	strip.offset_top = STRIP.x + 1
	strip.offset_bottom = STRIP.y - 1
	strip.offset_left = BEND
	strip.offset_right = -10
	groups.mouse_filter = Control.MOUSE_FILTER_IGNORE


static func make(parent: Node, title: String) -> TopFrame:
	var frame := TopFrame.new()
	parent.add_child(frame)
	frame.name_page(title)
	return frame


## Writes the name of the page. It slides in from the right when it changes.
func name_page(title: String) -> void:
	var text := title.to_upper()
	if _title.text == text:
		return
	_title.text = text
	_title.add_theme_font_override("font", UiKit.title_font)
	_title.add_theme_font_size_override("font_size", 33)
	_title.add_theme_color_override("font_color", Color("090c11"))
	if UiKit.motion and is_inside_tree():
		var tween := create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tween.tween_property(_title, "offset_right", -20.0, 0.28).from(60.0)
		tween.tween_property(_title, "modulate:a", 1.0, 0.28).from(0.0)


func _draw() -> void:
	draw_rect(Rect2(0, 0, size.x, STRIP.y), Color(0.004, 0.008, 0.02, 0.92))
	_draw_silver()
	# The strip, and the white line under all of it.
	_fade(Rect2(BEND - 60, STRIP.x, size.x - BEND + 60, STRIP.y - STRIP.x), Color("18222f"), Color("070b12"))
	var down := _curve(STRIP.y, 42.0)
	draw_polyline(down, Color(0, 0, 0, 0.8), 7.0, true)
	_draw_pipe()
	draw_polyline(down, Color("f3f6f9"), 2.2, true)
	Logo.draw(self, Vector2(16, 3), 0.92)


func _draw_silver() -> void:
	var tall := BAR.y - BAR.x
	var left := 120.0
	var stops := [[0.0, Color("0a0f17")], [0.36, Color("28303c")], [0.55, Color("8b949f")], [0.70, Color("f1f3f5")], [0.86, Color("ffffff")], [1.0, Color("c9ced4")]]
	for i in stops.size() - 1:
		var from := left + (size.x - left) * float(stops[i][0])
		var to := left + (size.x - left) * float(stops[i + 1][0])
		var a: Color = stops[i][1]
		var b: Color = stops[i + 1][1]
		var area := Rect2(from, BAR.x, to - from, tall)
		draw_polygon(PackedVector2Array([area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)]), PackedColorArray([a, b, b.darkened(0.16), a.darkened(0.16)]))
	# Brushed lines, and the light along the top edge.
	for y in range(int(BAR.x) + 3, int(BAR.y), 3):
		draw_line(Vector2(left, y), Vector2(size.x, y), Color(0, 0, 0, 0.035), 1.0)
	draw_line(Vector2(left + 60, BAR.x), Vector2(size.x, BAR.x), Color(1, 1, 1, 0.55), 1.0)
	draw_line(Vector2(left, BAR.y), Vector2(size.x, BAR.y), Color(0, 0, 0, 0.75), 2.0)


func _fade(area: Rect2, top: Color, bottom: Color) -> void:
	draw_polygon(PackedVector2Array([area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)]), PackedColorArray([top, top, bottom, bottom]))


## A line from the left edge that swoops down and runs on to the right.
func _curve(low: float, drop: float) -> PackedVector2Array:
	var points := PackedVector2Array([Vector2(-20, low - drop)])
	for i in 25:
		var t := i / 24.0
		points.append(Vector2(lerpf(118, BEND, t), low - drop + drop * smoothstep(0.0, 1.0, t)))
	points.append(Vector2(size.x + 20, low))
	return points


func _draw_pipe() -> void:
	var middle := _curve(STRIP.x + 16, 30.0)
	middle.resize(middle.size() - 1)
	middle.append(Vector2(BEND + 70, STRIP.x + 16))
	for layer: Array in [[32.0, Color("060d16"), 0.0], [27.0, Color("16304a"), 0.0], [20.0, Color("28506f"), -2.0], [11.0, Color("4d82a6"), -4.0], [3.0, Color("bfe0f3"), -7.0]]:
		var points := PackedVector2Array()
		var colors := PackedColorArray()
		for point in middle:
			points.append(point + Vector2(0, layer[2]))
			# It fades into the strip.
			colors.append(Color(layer[1], 1.0 - smoothstep(BEND - 50, BEND + 60, point.x)))
		draw_polyline_colors(points, colors, layer[0], true)
	for x in range(0, int(BEND) - 40, 4):
		var t := clampf((x - 118.0) / (BEND - 118.0), 0.0, 1.0)
		var y := STRIP.x + 16 - 30 + 30 * smoothstep(0.0, 1.0, t)
		draw_line(Vector2(x, y - 12), Vector2(x, y + 12), Color(0, 0, 0, 0.13), 1.0)
