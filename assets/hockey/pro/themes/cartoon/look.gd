extends MenuLook
## A Saturday morning cartoon: thick ink round everything, hard shadows, round corners and things that bounce.

const INK := Color("14213d")
const SUN := Color("ffcc00")
const PINK := Color("ff5fa2")

static var _boxes := {}


func _init() -> void:
	slant = 0.0
	corner = 8
	_boxes.clear()


func dress(theme: Theme) -> void:
	reshape(theme, func(type: String, state: String, color: Color) -> StyleBox:
		if state == "focus":
			var ring := rounded(Color.TRANSPARENT, 12, UiKit.ACCENT, 4)
			ring.draw_center = false
			return ring
		if type in ["Segment", "NavButton", "NavTight"]:
			if state in ["pressed", "hover_pressed"]:
				return rounded(SUN, 11, INK, 3)
			return rounded(UiKit.RAISED if state == "hover" else (Color(UiKit.PANEL, 0.92) if type == "Segment" else Color.TRANSPARENT), 11)
		if type == "QuietButton":
			return null
		var box := rounded(color, 12, INK if state != "disabled" else UiKit.LINE, 3)
		if not type in ["MainButton", "GoButton", "BarButton"]:
			box.bg_color = {"normal": Color.WHITE, "hover": SUN, "pressed": SUN.darkened(0.12), "hover_pressed": SUN.darkened(0.12)}.get(state, UiKit.STRIPE)
		if state in ["normal", "hover"]:
			# It stands on a thick edge, and goes down when it is pressed.
			box.border_width_bottom = 6
		return box)
	for type: String in ["Segment", "NavButton", "NavTight"]:
		for state: String in ["font_pressed_color", "font_hover_pressed_color", "icon_pressed_color"]:
			theme.set_color(state, type, INK)
	swap(theme, "normal", "LineEdit", rounded(Color.WHITE, 14, INK, 3))
	swap(theme, "focus", "LineEdit", rounded(Color.TRANSPARENT, 14, UiKit.ACCENT, 3))
	swap(theme, "panel", "PopupMenu", rounded(UiKit.PANEL, 12, INK, 3))
	swap(theme, "panel", "TooltipPanel", rounded(Color.WHITE, 10, INK, 3))


## One box for each color and shape, drawn at once.
static func _box(color: Color, corners: int, width := 3) -> StyleBoxFlat:
	var key := "%s %d %d" % [color.to_html(), corners, width]
	if not _boxes.has(key):
		if _boxes.size() > 300:
			_boxes.clear()
		_boxes[key] = rounded(color, corners, INK, width)
	return _boxes[key]


static func _flat(color: Color, corners: int) -> StyleBoxFlat:
	return _box(color, corners, 0)


func sheet(canvas: RID, area: Rect2, box: Sheet) -> bool:
	_flat(INK, 16).draw(canvas, Rect2(area.position + Vector2(0, 5), area.size))
	_box(UiKit.PANEL, 14).draw(canvas, area)
	if box.edge.a > 0.0:
		RenderingServer.canvas_item_add_rect(canvas, Rect2(area.position + Vector2(3, 14), Vector2(5, area.size.y - 28)), box.edge)
	return true


func plate(on: CanvasItem, area: Rect2, color: Color, kind: String) -> bool:
	match kind:
		"row":
			on.draw_style_box(_flat(color, 10), area.grow_individual(0, -1, 0, -1))
		"lit":
			on.draw_style_box(_box(color, 10), area)
		"game", "arrow":
			on.draw_style_box(_box(Color.WHITE if kind == "arrow" else color, 9, 2), area)
		"track", "knob":
			on.draw_style_box(_box(Color.WHITE if kind == "track" else color, 13), area)
		"header":
			var top := _flat(color, 11).duplicate() as StyleBoxFlat
			top.corner_radius_bottom_left = 0
			top.corner_radius_bottom_right = 0
			on.draw_style_box(top, area)
		_:
			return false
	return true


func frame(on: CanvasItem, area: Rect2, kind: String) -> void:
	# The ink goes over the corners of the picture.
	var ring := _box(Color.TRANSPARENT, 14 if kind != "tile" else 9, 4 if kind != "tile" else 2)
	ring.draw_center = false
	on.draw_style_box(ring, area)
	if kind in ["hero", "card"]:
		var a := area.position
		var b := area.end
		var behind := UiKit.BACKGROUND
		for spot: Array in [[a, 1, 1], [Vector2(b.x, a.y), -1, 1], [b, -1, -1], [Vector2(a.x, b.y), 1, -1]]:
			var points := PackedVector2Array([spot[0]])
			for i in 6:
				var turn := PI / 2 * i / 5.0
				points.append((spot[0] as Vector2) + Vector2((14 - 14 * sin(turn)) * spot[1], (14 - 14 * cos(turn)) * spot[2]))
			on.draw_colored_polygon(points, behind)
		on.draw_style_box(ring, area)


## A fat star with ink round it.
func mark(on: CanvasItem, tall: float) -> bool:
	var points := PackedVector2Array()
	for i in 10:
		points.append(Vector2(tall * 0.5, tall * 0.55) + Vector2.from_angle(PI * i / 5 - PI / 2 - 0.18) * tall * (0.72 if i % 2 == 0 else 0.4))
	on.draw_colored_polygon(points, SUN)
	points.append(points[0])
	points.append(points[1])
	on.draw_polyline(points, INK, 2.5, true)
	return true


## A sticker under the words.
func title(bar: HBoxContainer, words: Label) -> void:
	var paint := UiKit.TEAM_FILL
	words.add_theme_color_override("font_color", Palette.ink_on(paint))
	behind(bar, words, func() -> void:
		var under := band(bar, words, 12.0)
		var left := words.position.x - 9.0
		var place := Rect2(left, -1, under.end.x - left, bar.size.y + 1)
		bar.draw_style_box(_flat(INK, 10), Rect2(place.position + Vector2(0, 3), place.size))
		bar.draw_style_box(_box(paint, 9, 2), place))


func bar(on: CanvasItem, area: Rect2, share: float, tint: Color) -> bool:
	var tall := area.grow_individual(0, 1, 0, 1)
	var corners := int(tall.size.y / 2)
	on.draw_style_box(_box(Color.WHITE, corners, 2), tall)
	if share > 0.0:
		var full := Rect2(tall.position, Vector2(maxf(tall.size.x * share, tall.size.y), tall.size.y))
		on.draw_style_box(_box(tint, corners, 2), full)
		if full.size.x > 16:
			on.draw_rect(Rect2(full.position + Vector2(6, 3), Vector2(full.size.x - 12, 2)), Color(1, 1, 1, 0.45))
	return true


func dial(on: CanvasItem, middle: Vector2, radius: float, share: float, color: Color) -> bool:
	on.draw_circle(middle + Vector2(0, 3), radius + 1, INK, true, -1, true)
	on.draw_circle(middle, radius + 1, INK, true, -1, true)
	on.draw_circle(middle, radius - 2, Color.WHITE, true, -1, true)
	on.draw_arc(middle, radius - 5.5, RatingDial.FROM, RatingDial.FROM + RatingDial.TURN, 40, UiKit.LINE, 6.0, true)
	on.draw_arc(middle, radius - 5.5, RatingDial.FROM, RatingDial.FROM + RatingDial.TURN * share, 40, color, 6.0, true)
	return true


## Paint that runs down from the top, with a thick line of ink.
func top_bar(on: Control, end: float) -> bool:
	var tall := on.size.y
	on.draw_rect(Rect2(Vector2.ZERO, on.size), UiKit.PANEL)
	for ring in [[INK, 4.0], [UiKit.TEAM_BAR, 0.0]]:
		on.draw_rect(Rect2(0, 0, end - 20, tall), ring[0])
		for i in 3:
			on.draw_circle(Vector2(end - 20 + [2, 8, 0][i], tall * [0.12, 0.5, 0.9][i]), tall * [0.24, 0.27, 0.23][i] + ring[1], ring[0], true, -1, true)
	on.draw_rect(Rect2(0, tall - 4, on.size.x, 4), INK)
	return true


func nav_strip() -> StyleBox:
	var box := rounded(UiKit.PANEL, 0, INK)
	box.border_width_bottom = 4
	return box


## Rays of the sun turn slowly behind the clouds.
func backdrop_code() -> String:
	return "vec2 ray = (UV - vec2(0.5, 0.36)) * vec2(1.78, 1.0);
	float turn = atan(ray.y, ray.x) * 9.0 / PI + TIME * 0.12 * lively;
	float sky = step(0.62, color.b - color.r * 0.55) * step(UV.y, 0.7);
	color = mix(color, vec3(0.72, 0.92, 1.0), 0.45 * sky * smoothstep(0.48, 0.52, abs(fract(turn) - 0.5) * 2.0));"


## Two flat shades and dots like a comic book.
func hero_code() -> String:
	return "float step_light = dot(COLOR.rgb, vec3(0.3, 0.59, 0.11));
	COLOR.rgb = mix(COLOR.rgb, team * (step_light > 0.16 ? 0.92 : 0.7), 0.7);
	vec2 dots = fract(UV * area / 9.0) - 0.5;
	COLOR.rgb *= 1.0 - 0.16 * (1.0 - smoothstep(0.0, 0.08, length(dots) - 0.42 * smoothstep(0.35, 1.1, UV.y)));"


func entrance() -> Dictionary:
	return {"from": Vector2(0, 46), "time": 0.34, "trans": Tween.TRANS_BACK}
