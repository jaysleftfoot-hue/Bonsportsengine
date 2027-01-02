extends MenuLook
## A sports broadcast from the future: black glass with cut corners, brackets and volt light, and bars made of cells.

const VOLT := Color("d0ff3c")


func _init() -> void:
	slant = 0.42
	corner = 0


func dress(theme: Theme) -> void:
	reshape(theme, func(type: String, state: String, color: Color) -> StyleBox:
		if type in ["Segment", "NavButton", "NavTight"]:
			if state in ["pressed", "hover_pressed"]:
				var open := LookBox.make(LookBox.Shape.CHAMFER, VOLT, 9.0)
				return open
			return LookBox.make(LookBox.Shape.CHAMFER, Color(color, 0.0 if type != "Segment" else 0.95), 9.0) if state != "focus" else LookBox.make(LookBox.Shape.CHAMFER, Color.TRANSPARENT, 9.0, VOLT, 2.0)
		if state == "focus":
			return LookBox.make(LookBox.Shape.CHAMFER, Color.TRANSPARENT, 9.0, UiKit.TEXT, 2.0)
		if type == "QuietButton":
			return null
		if type in ["MainButton", "GoButton", "BarButton"]:
			return LookBox.make(LookBox.Shape.CHAMFER, color, 10.0)
		# Glass with a thin bright edge, which fills with light under the pointer.
		var box := LookBox.make(LookBox.Shape.CHAMFER, Color(UiKit.RAISED, 0.55 if state == "disabled" else 1.0) if state != "hover" else UiKit.RAISED.lerp(VOLT, 0.18), 8.0,
				VOLT if state in ["hover", "pressed", "hover_pressed"] else Color(UiKit.TEXT, 0.12 if state == "disabled" else 0.38))
		box.side = VOLT if state != "disabled" else UiKit.LINE
		box.side_width = 3.0
		return box)
	for type: String in ["Segment", "NavButton", "NavTight"]:
		for state: String in ["font_pressed_color", "font_hover_pressed_color", "icon_pressed_color"]:
			theme.set_color(state, type, Palette.ink_on(VOLT))
	swap(theme, "normal", "LineEdit", LookBox.make(LookBox.Shape.CHAMFER, Color(UiKit.BACKGROUND, 0.9), 8.0, Color(UiKit.TEXT, 0.3)))
	swap(theme, "focus", "LineEdit", LookBox.make(LookBox.Shape.CHAMFER, Color.TRANSPARENT, 8.0, VOLT, 2.0))
	swap(theme, "panel", "PopupMenu", LookBox.make(LookBox.Shape.CHAMFER, UiKit.PANEL, 12.0, Color(VOLT, 0.7)))


func sheet(canvas: RID, area: Rect2, box: Sheet) -> bool:
	var cut := minf(16.0, minf(area.size.x, area.size.y) * 0.4)
	var points := LookBox.outline(LookBox.Shape.CHAMFER, area, cut)
	var colors := PackedColorArray()
	for point in points:
		colors.append(Color(UiKit.PANEL.lightened(0.06), 0.98).lerp(Color(UiKit.PANEL.darkened(0.25), 0.97), (point.y - area.position.y) / maxf(area.size.y, 1.0)))
	RenderingServer.canvas_item_add_polygon(canvas, points, colors)
	points.append(points[0])
	RenderingServer.canvas_item_add_polyline(canvas, points, PackedColorArray([Color(UiKit.TEXT, 0.2)]), 1.0, true)
	if box.accent.a > 0.0:
		_brackets(canvas, area, cut)
	if box.edge.a > 0.0:
		RenderingServer.canvas_item_add_rect(canvas, Rect2(area.position, Vector2(3, area.size.y - cut)), box.edge)
	return true


## Bright corners at the top left and along the two cuts.
func _brackets(canvas: RID, area: Rect2, cut: float) -> void:
	var a := area.position
	var b := area.end
	var long := minf(26.0, area.size.x * 0.2)
	for line: PackedVector2Array in [
			PackedVector2Array([a + Vector2(0, minf(18.0, area.size.y * 0.3)), a, a + Vector2(long, 0)]),
			PackedVector2Array([Vector2(b.x - cut - long, a.y), Vector2(b.x - cut, a.y), Vector2(b.x, a.y + cut)]),
			PackedVector2Array([Vector2(a.x, b.y - cut), Vector2(a.x + cut, b.y), Vector2(a.x + cut + long * 0.6, b.y)])]:
		RenderingServer.canvas_item_add_polyline(canvas, line, PackedColorArray([VOLT]), 2.0, true)


func plate(on: CanvasItem, area: Rect2, color: Color, kind: String) -> bool:
	match kind:
		"row", "lit", "arrow", "game", "knob":
			var points := LookBox.outline(LookBox.Shape.CHAMFER, area, 9.0)
			on.draw_colored_polygon(points, VOLT if kind == "knob" and color == UiKit.GOOD else color)
			if kind == "arrow" or kind == "lit":
				points.append(points[0])
				on.draw_polyline(points, Color(VOLT, 0.8) if kind == "lit" else Color(UiKit.TEXT, 0.25), 1.0, true)
			return true
		"header":
			on.draw_rect(area, color)
			# Thin scan lines at the right end.
			for i in 6:
				Slashes.stroke(on, Rect2(area.end.x - 78 + i * 12, area.position.y, 14, area.size.y), Color(1, 1, 1, 0.03 + i * 0.015))
			return true
	return false


func frame(on: CanvasItem, area: Rect2, kind: String) -> void:
	if kind == "table":
		return
	var line := Color(VOLT, 0.95 if kind == "hero" else 0.6)
	var long := 34.0 if kind == "hero" else 10.0
	var a := area.position + Vector2.ONE
	var b := area.end - Vector2.ONE
	for corner_lines: PackedVector2Array in [PackedVector2Array([a + Vector2(0, long * 0.6), a, a + Vector2(long, 0)]), PackedVector2Array([b - Vector2(0, long * 0.6), b, b - Vector2(long, 0)])]:
		on.draw_polyline(corner_lines, line, 2.0)
	if kind == "hero":
		on.draw_multiline(PackedVector2Array([Vector2(b.x - long, a.y), Vector2(b.x, a.y), Vector2(a.x, b.y), Vector2(a.x + long, b.y)]), Color(1, 1, 1, 0.5), 1.0)


## Three chevrons, like the lights that show the way.
func mark(on: CanvasItem, tall: float) -> bool:
	for i in 3:
		var left := i * tall * 0.32
		on.draw_polyline(PackedVector2Array([Vector2(left, 1), Vector2(left + tall * 0.34, tall / 2), Vector2(left, tall - 1)]), Color(VOLT, 0.35 + i * 0.325), maxf(tall * 0.14, 2.0), true)
	return true


## A thin line runs from the words to the end of the panel.
func title(bar: HBoxContainer, words: Label) -> void:
	behind(bar, words, func() -> void:
		var end := band(bar, words).end.x + words.get_theme_font_size("font_size") * 0.7
		var middle := bar.size.y / 2 + 1
		var last := words.position.x + words.size.x - 4
		if last - end > 24.0:
			bar.draw_line(Vector2(end, middle), Vector2(last, middle), Color(UiKit.TEXT, 0.22), 1.0)
			bar.draw_rect(Rect2(end, middle - 2, 10, 4), VOLT))


## Cells that light up one after the other.
func bar(on: CanvasItem, area: Rect2, share: float, tint: Color) -> bool:
	on.draw_rect(area, Color(UiKit.RAISED, 0.75))
	if share > 0.0:
		var wide := maxf(area.size.x * share, 4.0)
		on.draw_rect(Rect2(area.position, Vector2(wide, area.size.y)), tint)
		on.draw_rect(Rect2(area.position, Vector2(wide, maxf(area.size.y * 0.3, 1.0))), Color(1, 1, 1, 0.28))
	var gaps := PackedVector2Array()
	var step := maxf(area.size.y * 0.8, 6.0)
	var x := area.position.x + step
	while x < area.end.x - 2:
		gaps.append(Vector2(x + area.size.y * 0.2, area.position.y))
		gaps.append(Vector2(x - area.size.y * 0.2, area.end.y))
		x += step
	if not gaps.is_empty():
		on.draw_multiline(gaps, UiKit.PANEL, 2.0)
	return true


## A ring of ticks, lit as far as the rating goes.
func dial(on: CanvasItem, middle: Vector2, radius: float, share: float, color: Color) -> bool:
	on.draw_circle(middle, radius + 3, Color(UiKit.BACKGROUND, 0.82), true, -1, true)
	on.draw_arc(middle, radius + 2, 0, TAU, 56, Color(UiKit.TEXT, 0.3), 1.0, true)
	var lit := PackedVector2Array()
	var dark := PackedVector2Array()
	var count := 30
	for i in count:
		var way := Vector2.from_angle(RatingDial.FROM + RatingDial.TURN * i / (count - 1.0))
		(lit if i <= share * (count - 1) else dark).append_array([middle + way * (radius - 6), middle + way * (radius + 0.5)])
	if not dark.is_empty():
		on.draw_multiline(dark, UiKit.RAISED, 2.5, true)
	if not lit.is_empty():
		on.draw_multiline(lit, color, 2.5, true)
	return true


func top_bar(on: Control, end: float) -> bool:
	var tall := on.size.y
	on.draw_rect(Rect2(Vector2.ZERO, on.size), Color(UiKit.BACKGROUND, 0.94))
	# The plate steps down at its end, and the step is lit.
	var step := PackedVector2Array([Vector2.ZERO, Vector2(end + 6, 0), Vector2(end - 12, tall * 0.55), Vector2(end - 34, tall * 0.55), Vector2(end - 48, tall), Vector2(0, tall)])
	on.draw_colored_polygon(step, UiKit.TEAM_BAR)
	on.draw_polyline(step.slice(1, 5), VOLT, 3.0, true)
	on.draw_line(Vector2(end - 48, tall - 1), Vector2(on.size.x, tall - 1), Color(VOLT, 0.55), 1.0)
	var ticks := PackedVector2Array()
	for i in 22:
		var x := end + 18 + i * 7.0
		ticks.append_array([Vector2(x, tall - 1), Vector2(x, tall - (9 if i % 5 == 0 else 5))])
	on.draw_multiline(ticks, Color(VOLT, 0.6), 1.0)
	return true


func nav_strip() -> StyleBox:
	return LookBox.make(LookBox.Shape.SQUARE, Color(UiKit.PANEL.darkened(0.2), 0.95)).margins(8, 0)


## A line of light goes slowly down the hall.
func backdrop_code() -> String:
	return "float scan = fract(TIME * 0.05) * 1.6 - 0.3;
	color += vec3(0.16, 0.2, 0.05) * lively * smoothstep(0.09, 0.0, abs(UV.y - scan)) * 0.35;"


func hero_code() -> String:
	return "float cell = area.y / 9.0;
	vec2 grid = vec2(x, UV.y * area.y);
	float lines = 1.0 - smoothstep(0.6, 1.6, min(mod(grid.x, cell * 2.0), 99.0)) ;
	COLOR.rgb += vec3(0.05) * lines * smoothstep(0.35, 1.0, UV.x);
	COLOR.rgb *= 0.93 + 0.07 * step(1.5, mod(UV.y * area.y, 3.0));"


func entrance() -> Dictionary:
	return {"from": Vector2(-36, 0), "time": 0.2, "trans": Tween.TRANS_EXPO}
