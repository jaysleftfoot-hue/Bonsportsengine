extends MenuLook
## An old game program: cream paper with the corners bitten out like a ticket, printed rules, red ink, bars that
## are hatched by hand and a stopwatch round the ratings.

const RED := Color("a8201a")
const INK := Color("2a1a12")
const PAPER := Color("fbf2dc")

static var _hatch: Texture2D


func _init() -> void:
	slant = 0.0
	corner = 0


func dress(theme: Theme) -> void:
	reshape(theme, func(type: String, state: String, color: Color) -> StyleBox:
		if state == "focus":
			return LookBox.make(LookBox.Shape.TICKET, Color.TRANSPARENT, 5.0, RED, 2.0)
		if type in ["Segment", "NavButton", "NavTight"]:
			if state in ["pressed", "hover_pressed"]:
				return LookBox.make(LookBox.Shape.TICKET, INK, 5.0)
			return LookBox.make(LookBox.Shape.TICKET, UiKit.RAISED if state == "hover" else (Color(UiKit.PANEL, 0.92) if type == "Segment" else Color.TRANSPARENT), 5.0)
		if type == "QuietButton":
			return null
		if type in ["MainButton", "GoButton", "BarButton"]:
			var strong := LookBox.make(LookBox.Shape.TICKET, color, 6.0, Color(Palette.ink_on(color), 0.0 if state == "disabled" else 0.75))
			strong.edge_width = 0.0
			strong.inner = 3.5
			return strong
		var box := LookBox.make(LookBox.Shape.TICKET, PAPER if state != "hover" else UiKit.RAISED, 5.0, INK if state != "disabled" else UiKit.LINE, 1.5)
		if state in ["pressed", "hover_pressed"]:
			box.fill = UiKit.RAISED.darkened(0.08)
		return box)
	for type: String in ["Segment", "NavButton", "NavTight"]:
		for state: String in ["font_pressed_color", "font_hover_pressed_color", "icon_pressed_color"]:
			theme.set_color(state, type, PAPER)
	swap(theme, "normal", "LineEdit", LookBox.make(LookBox.Shape.SQUARE, PAPER, 0.0, INK, 1.5))
	swap(theme, "focus", "LineEdit", LookBox.make(LookBox.Shape.SQUARE, Color.TRANSPARENT, 0.0, RED, 2.0))
	var list := LookBox.make(LookBox.Shape.SQUARE, PAPER, 0.0, INK, 1.5)
	list.inner = 4.0
	swap(theme, "panel", "PopupMenu", list)


func sheet(canvas: RID, area: Rect2, box: Sheet) -> bool:
	var bite := minf(11.0, minf(area.size.x, area.size.y) * 0.3)
	var paper := LookBox.make(LookBox.Shape.TICKET, UiKit.PANEL.lightened(0.25), bite, INK, 1.5)
	paper.fill_low = UiKit.PANEL
	paper.shadow = Color(INK, 0.28)
	paper.inner = 4.0 if box.accent.a > 0.0 else 0.0
	paper.draw(canvas, area)
	if box.edge.a > 0.0:
		RenderingServer.canvas_item_add_rect(canvas, Rect2(area.position + Vector2(0, bite), Vector2(4, area.size.y - bite * 2)), box.edge)
	return true


func plate(on: CanvasItem, area: Rect2, color: Color, kind: String) -> bool:
	match kind:
		"row":
			on.draw_rect(area, color)
			_dots(on, area.position.x + 14, area.end.x - 10, area.end.y - 1, UiKit.LINE)
			return true
		"lit", "game", "arrow", "track":
			var points := LookBox.outline(LookBox.Shape.TICKET, area, 6.0)
			on.draw_colored_polygon(points, PAPER if kind in ["arrow", "track"] else color)
			points.append(points[0])
			on.draw_polyline(points, INK if kind != "game" else Color(INK, 0.55), 1.5 if kind != "game" else 1.0, true)
			return true
		"header":
			var rule := Color(Palette.ink_on(color), 0.45)
			on.draw_rect(area, color)
			on.draw_rect(Rect2(area.position + Vector2(0, 2), Vector2(area.size.x, 1)), rule)
			on.draw_rect(Rect2(area.position.x, area.end.y - 3, area.size.x, 1), rule)
			return true
		"strip":
			on.draw_rect(area, INK)
			on.draw_rect(Rect2(area.position + Vector2(0, 2), Vector2(area.size.x, 1)), Color(PAPER, 0.5))
			return false
	return false


static func _dots(on: CanvasItem, from: float, to: float, y: float, color: Color) -> void:
	if to - from > 8:
		on.draw_dashed_line(Vector2(from, y), Vector2(to, y), color, 1.0, 3.0)


func frame(on: CanvasItem, area: Rect2, kind: String) -> void:
	if kind == "table":
		return
	# The white edge of an old photograph.
	on.draw_rect(area.grow(-2), PAPER, false, 4.0)
	on.draw_rect(area.grow(-0.5), INK, false, 1.0)
	if kind == "hero":
		on.draw_rect(area.grow(-7), Color(PAPER, 0.5), false, 1.0)
		# Paper corners hold it in the album.
		var a := area.position
		var b := area.end
		for spot: Array in [[a, 1, 1], [Vector2(b.x, a.y), -1, 1], [b, -1, -1], [Vector2(a.x, b.y), 1, -1]]:
			var at: Vector2 = spot[0]
			on.draw_colored_polygon(PackedVector2Array([at, at + Vector2(24 * spot[1], 0), at + Vector2(0, 24 * spot[2])]), INK)


func mark(on: CanvasItem, tall: float) -> bool:
	on.draw_colored_polygon(star(Vector2(tall * 0.5, tall * 0.54), tall * 0.62, 5, 0.42), RED)
	return true


static func star(middle: Vector2, radius: float, ends: int, waist: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in ends * 2:
		points.append(middle + Vector2.from_angle(PI * i / ends - PI / 2) * (radius if i % 2 == 0 else radius * waist))
	return points


## A thick and a thin rule under every heading.
func title(bar: HBoxContainer, words: Label) -> void:
	words.add_theme_color_override("font_color", UiKit.ACCENT)
	bar.draw.connect(func() -> void:
		bar.draw_rect(Rect2(0, bar.size.y, bar.size.x, 2), INK)
		bar.draw_rect(Rect2(0, bar.size.y + 3.5, bar.size.x, 1), Color(INK, 0.6)))


static func hatch() -> Texture2D:
	if _hatch == null:
		var image := Image.create(6, 6, false, Image.FORMAT_RGBA8)
		for y in 6:
			for x in 6:
				image.set_pixel(x, y, Color(1, 1, 1, [1.0, 0.75, 0.0, 0.0, 0.0, 0.5][posmod(x + y, 6)]))
		_hatch = ImageTexture.create_from_image(image)
	return _hatch


func bar(on: CanvasItem, area: Rect2, share: float, tint: Color) -> bool:
	on.draw_rect(area, PAPER)
	if share > 0.0:
		var full := Rect2(area.position, Vector2(maxf(area.size.x * share, 3.0), area.size.y))
		on.draw_rect(full, tint)
		on.draw_texture_rect(hatch(), full, true, Color(PAPER, 0.3))
	on.draw_rect(area.grow(-0.5), INK, false, 1.0)
	return true


## A stopwatch.
func dial(on: CanvasItem, middle: Vector2, radius: float, share: float, color: Color) -> bool:
	on.draw_rect(Rect2(middle.x - 4, middle.y - radius - 4, 8, 6), INK)
	on.draw_circle(middle, radius + 1, INK, true, -1, true)
	on.draw_circle(middle, radius - 1.5, PAPER, true, -1, true)
	on.draw_arc(middle, radius - 5, RatingDial.FROM, RatingDial.FROM + RatingDial.TURN * share, 40, color, 5.0, true)
	var ticks := PackedVector2Array()
	for i in 13:
		var way := Vector2.from_angle(RatingDial.FROM + RatingDial.TURN * i / 12.0)
		ticks.append_array([middle + way * (radius - (9 if i % 3 == 0 else 6)), middle + way * (radius - 2)])
	on.draw_multiline(ticks, INK, 1.0, true)
	return true


## A felt pennant with stitches along its edge.
func top_bar(on: Control, end: float) -> bool:
	var tall := on.size.y
	on.draw_rect(Rect2(Vector2.ZERO, on.size), UiKit.PANEL)
	on.draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2(end + 14, 0), Vector2(end - 16, tall / 2), Vector2(end + 14, tall), Vector2(0, tall)]), INK)
	on.draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2(end + 8, 0), Vector2(end - 21, tall / 2), Vector2(end + 8, tall), Vector2(0, tall)]), UiKit.TEAM_BAR)
	for pair: Array in [[Vector2(end - 4, 3.5), Vector2(4, 3.5)], [Vector2(4, tall - 4.5), Vector2(end - 4, tall - 4.5)]]:
		on.draw_dashed_line(pair[0], pair[1], Color(UiKit.ON_TEAM, 0.7), 1.5, 6.0)
	on.draw_rect(Rect2(0, tall - 2, on.size.x, 2), INK)
	return true


func nav_strip() -> StyleBox:
	var box := rounded(UiKit.STRIPE, 0, INK)
	box.border_width_bottom = 3
	return box


func hero_code() -> String:
	return "float grey = dot(COLOR.rgb, vec3(0.3, 0.59, 0.11));
	COLOR.rgb = mix(COLOR.rgb, mix(vec3(0.10, 0.05, 0.03), vec3(0.62, 0.46, 0.30), grey * 1.5), 0.45);
	mat2 turn = mat2(vec2(0.707, 0.707), vec2(-0.707, 0.707));
	vec2 dots = fract(turn * (UV * area) / 4.0) - 0.5;
	COLOR.rgb *= 0.80 + 0.28 * smoothstep(0.16, 0.34, length(dots) * (0.55 + seen.g));"


func backdrop_code() -> String:
	return "vec2 far = UV - vec2(0.5);
	color *= 1.0 - 0.22 * dot(far, far) * 1.6;"


func entrance() -> Dictionary:
	return {"from": Vector2(0, -14), "time": 0.22, "trans": Tween.TRANS_QUAD}
