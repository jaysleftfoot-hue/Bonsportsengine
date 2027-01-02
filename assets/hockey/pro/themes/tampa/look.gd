extends MenuLook
## For fans of Tampa Bay's team: deep blue and white, headings torn off by lightning, and a storm over the bay.
## The drawings are all made here. No club's crest, lettering or sweater is used.

const WHITE := Color.WHITE
const DEEP := Color("001a4d")
const ROYAL := Color("00308f")
const SPARK := Color("9fdcff")


func _init() -> void:
	slant = 0.3
	corner = 0


func dress(theme: Theme) -> void:
	reshape(theme, func(type: String, state: String, color: Color) -> StyleBox:
		if state == "focus":
			return LookBox.make(LookBox.Shape.BOLT if type in ["MainButton", "GoButton"] else LookBox.Shape.SQUARE, Color.TRANSPARENT, 10.0, SPARK, 2.5)
		if type in ["Segment", "NavButton", "NavTight"]:
			if state in ["pressed", "hover_pressed"]:
				return LookBox.make(LookBox.Shape.BOLT, WHITE, 9.0 if type == "Segment" else 4.0)
			return LookBox.make(LookBox.Shape.BOLT, UiKit.RAISED if state == "hover" else (Color(UiKit.PANEL, 0.85) if type == "Segment" else Color.TRANSPARENT), 9.0)
		if type == "QuietButton":
			return null
		if type in ["MainButton", "GoButton"]:
			var fill := WHITE if state == "normal" else (SPARK if state == "hover" else color)
			if state == "disabled":
				fill = UiKit.STRIPE
			return LookBox.make(LookBox.Shape.BOLT, fill, 10.0)
		if type == "BarButton":
			return LookBox.make(LookBox.Shape.SQUARE, color, 0.0, Color(WHITE, 0.45))
		var box := LookBox.make(LookBox.Shape.SQUARE, {"normal": Color("1748a8"), "hover": Color("2a63cf"), "disabled": UiKit.STRIPE}.get(state, DEEP), 0.0)
		box.lip = WHITE if state != "disabled" else UiKit.LINE
		box.lip_height = 2.0
		return box)
	for type: String in ["Segment", "NavButton", "NavTight", "MainButton", "GoButton"]:
		for state: String in ["font_pressed_color", "font_hover_pressed_color", "icon_pressed_color"] + (["font_color", "font_hover_color", "font_focus_color", "icon_normal_color", "icon_hover_color", "icon_focus_color"] if type in ["MainButton", "GoButton"] else []):
			theme.set_color(state, type, ROYAL)
	var slot := LookBox.make(LookBox.Shape.SQUARE, DEEP, 0.0, Color(WHITE, 0.5))
	swap(theme, "normal", "LineEdit", slot)
	swap(theme, "focus", "LineEdit", LookBox.make(LookBox.Shape.SQUARE, Color.TRANSPARENT, 0.0, SPARK, 2.0))
	swap(theme, "panel", "PopupMenu", LookBox.make(LookBox.Shape.SQUARE, UiKit.PANEL, 0.0, WHITE, 2.0))


func sheet(canvas: RID, area: Rect2, box: Sheet) -> bool:
	var a := area.position
	var b := area.end
	var c := minf(20.0, minf(area.size.x, area.size.y) * 0.3)
	# The lower right corner is torn off in a zigzag.
	var points := PackedVector2Array([a, Vector2(b.x, a.y), Vector2(b.x, b.y - c), Vector2(b.x - c * 0.55, b.y - c * 0.72), Vector2(b.x - c * 0.35, b.y - c * 0.38), Vector2(b.x - c * 1.2, b.y), Vector2(a.x, b.y)])
	var colors := PackedColorArray()
	for point in points:
		colors.append(Color(UiKit.PANEL.lightened(0.07), 0.98).lerp(Color(UiKit.PANEL.darkened(0.2), 0.98), (point.y - a.y) / maxf(area.size.y, 1.0)))
	RenderingServer.canvas_item_add_polygon(canvas, points, colors)
	RenderingServer.canvas_item_add_polyline(canvas, points.slice(1, 6), PackedColorArray([Color(SPARK, 0.75)]), 1.5, true)
	if box.accent.a > 0.0:
		RenderingServer.canvas_item_add_rect(canvas, Rect2(a, Vector2(area.size.x, 2)), WHITE)
	RenderingServer.canvas_item_add_rect(canvas, Rect2(a, Vector2(3 if box.edge.a > 0.0 else 1, area.size.y)), box.edge if box.edge.a > 0.0 else Color(WHITE, 0.35))
	return true


func plate(on: CanvasItem, area: Rect2, color: Color, kind: String) -> bool:
	match kind:
		"lit", "knob", "arrow":
			on.draw_colored_polygon(LookBox.outline(LookBox.Shape.BOLT, area, 9.0), color if kind != "arrow" else DEEP)
			return true
		"header":
			on.draw_rect(area, WHITE)
			on.draw_rect(area.grow_individual(0, 0, 0, -3), ROYAL)
			return true
		"strip":
			on.draw_rect(area, DEEP)
			on.draw_rect(Rect2(area.position, Vector2(area.size.x, 2)), WHITE)
			return true
	return false


## A zigzag from the top to the bottom, as wide as `reach`.
static func bolt(top: Vector2, tall: float, reach: float) -> PackedVector2Array:
	return PackedVector2Array([top + Vector2(reach * 0.75, 0), top + Vector2(reach * 0.2, tall * 0.46), top + Vector2(reach * 0.62, tall * 0.42), top + Vector2(0, tall)])


func frame(on: CanvasItem, area: Rect2, kind: String) -> void:
	if kind == "table":
		return
	if kind == "hero" and area.size.y > 80.0:
		# Two forks of lightning at the far end. A slim one has words there.
		var tall := area.size.y
		for fork: Array in [[area.end.x - 70, 46.0, 3.0, 1.0], [area.end.x - 118, 34.0, 1.5, 0.6]]:
			var line := bolt(Vector2(fork[0], area.position.y), tall, fork[1])
			on.draw_polyline(line, Color(SPARK, 0.22 * fork[3]), fork[2] * 5, true)
			on.draw_polyline(line, Color(WHITE, 0.9 * fork[3]), fork[2], true)
			on.draw_polyline(PackedVector2Array([line[2], line[2] + Vector2(26, tall * 0.2), line[2] + Vector2(18, tall * 0.24), line[2] + Vector2(40, tall * 0.42)]), Color(WHITE, 0.5 * fork[3]), 1.2, true)
	on.draw_rect(Rect2(area.position, Vector2(area.size.x, 2)), WHITE)
	on.draw_rect(Rect2(area.position.x, area.end.y - 2, area.size.x, 2), WHITE)


## A small zigzag in the blue of the band behind it.
func mark(on: CanvasItem, tall: float) -> bool:
	var t := tall
	on.draw_colored_polygon(PackedVector2Array([Vector2(t * 0.55, 0), Vector2(t * 0.95, 0), Vector2(t * 0.68, t * 0.38), Vector2(t * 0.95, t * 0.38), Vector2(t * 0.2, t), Vector2(t * 0.42, t * 0.54), Vector2(t * 0.12, t * 0.54)]), ROYAL if tall < 20.0 else SPARK)
	return true


## A white band behind the words, torn off by lightning.
func title(bar: HBoxContainer, words: Label) -> void:
	words.add_theme_color_override("font_color", ROYAL)
	behind(bar, words, func() -> void:
		var under := band(bar, words, 12.0)
		var a := under.position
		var b := under.end + Vector2(0, 2)
		var tall := b.y - a.y
		if a.x == 0.0:
			a.x = -5.0
		bar.draw_colored_polygon(PackedVector2Array([a, Vector2(b.x + tall * 0.75, a.y), Vector2(b.x + tall * 0.3, a.y + tall * 0.44), Vector2(b.x + tall * 0.62, a.y + tall * 0.44), Vector2(b.x, b.y), Vector2(a.x, b.y)]), WHITE)
		bar.draw_polyline(PackedVector2Array([Vector2(b.x + tall * 0.95, a.y), Vector2(b.x + tall * 0.55, a.y + tall * 0.38), Vector2(b.x + tall * 0.87, a.y + tall * 0.38), Vector2(b.x + tall * 0.2, b.y)]), SPARK, 1.5, true))


## The end of the bar is a zigzag.
func bar(on: CanvasItem, area: Rect2, share: float, tint: Color) -> bool:
	on.draw_rect(area, DEEP)
	on.draw_rect(Rect2(area.position.x, area.end.y - 1, area.size.x, 1), Color(WHITE, 0.3))
	if share > 0.0:
		var end := area.position.x + maxf(area.size.x * share, area.size.y)
		var a := area.position
		var tall := area.size.y
		on.draw_colored_polygon(PackedVector2Array([a, Vector2(end, a.y), Vector2(end - tall * 0.5, a.y + tall * 0.45), Vector2(end - tall * 0.15, a.y + tall * 0.45), Vector2(end - tall * 0.95, area.end.y), Vector2(a.x, area.end.y)]), tint)
	return true


func dial(on: CanvasItem, middle: Vector2, radius: float, share: float, color: Color) -> bool:
	on.draw_circle(middle, radius + 3, DEEP, true, -1, true)
	on.draw_arc(middle, radius + 2, 0, TAU, 56, WHITE, 1.5, true)
	# The ring is jagged, and the lit part of it is thicker.
	var count := 36
	var all := PackedVector2Array()
	for i in count + 1:
		all.append(middle + Vector2.from_angle(RatingDial.FROM + RatingDial.TURN * i / count) * (radius - (5.5 if i % 2 else 1.5)))
	on.draw_polyline(all, UiKit.RAISED, 2.0, true)
	var lit := all.slice(0, maxi(int(share * count) + 1, 2))
	on.draw_polyline(lit, color, 4.0, true)
	return true


func top_bar(on: Control, end: float) -> bool:
	var tall := on.size.y
	on.draw_rect(Rect2(Vector2.ZERO, on.size), DEEP)
	for step: Array in [[14.0, SPARK], [7.0, WHITE], [-8.0, UiKit.TEAM_BAR]]:
		var x: float = end + step[0]
		on.draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2(x + 8, 0), Vector2(x - 14, tall * 0.46), Vector2(x + 2, tall * 0.46), Vector2(x - 32, tall), Vector2(0, tall)]), step[1])
	on.draw_rect(Rect2(0, tall - 2, on.size.x, 2), WHITE)
	return true


func nav_strip() -> StyleBox:
	return LookBox.make(LookBox.Shape.SQUARE, ROYAL).margins(8, 0)


## Far away lightning: about twice a minute the clouds light up softly, never all at once.
func backdrop_code() -> String:
	return "float when = fract(TIME / 23.0) * 23.0;
	float glow = (smoothstep(0.0, 0.25, when) * smoothstep(1.6, 0.25, when)) * lively;
	color += color * vec3(0.7, 0.8, 0.9) * glow * smoothstep(0.55, 0.0, length((UV - vec2(0.74, 0.22)) * vec2(1.3, 1.6)));"


func hero_code() -> String:
	return "float storm = sin(UV.x * 7.0 + UV.y * 3.0) * sin(UV.x * 3.1 - UV.y * 5.0 + 1.7);
	COLOR.rgb = mix(COLOR.rgb, vec3(0.0, 0.13, 0.42), 0.35);
	COLOR.rgb += vec3(0.02, 0.05, 0.12) * storm * UV.x;"


func entrance() -> Dictionary:
	return {"from": Vector2(44, 0), "time": 0.18, "trans": Tween.TRANS_QUINT}
