extends MenuLook
## For fans of Chicago's team: black, red and white slabs, theater lights and the city at night in the snow.
## The drawings are all made here. No club's crest, lettering or sweater is used.

const RED := Color("c8102e")
const WHITE := Color("f7f2ea")
const BLACK := Color("0b0a0a")
const BULB := Color("ffe2a6")

static var _bulbs: Texture2D


func _init() -> void:
	slant = 0.0
	corner = 0


func dress(theme: Theme) -> void:
	reshape(theme, func(type: String, state: String, color: Color) -> StyleBox:
		if state == "focus":
			return LookBox.make(LookBox.Shape.SQUARE, Color.TRANSPARENT, 0.0, WHITE, 3.0)
		if type in ["Segment", "NavButton", "NavTight"]:
			if state in ["pressed", "hover_pressed"]:
				var open := LookBox.make(LookBox.Shape.SQUARE, RED)
				open.lip = WHITE
				open.lip_height = 4.0
				return open
			return LookBox.make(LookBox.Shape.SQUARE, UiKit.RAISED if state == "hover" else (Color(UiKit.PANEL, 0.9) if type == "Segment" else Color.TRANSPARENT))
		if type == "QuietButton":
			return null
		if type in ["MainButton", "GoButton"]:
			var strong := LookBox.make(LookBox.Shape.SQUARE, {"normal": RED, "hover": Color("dd1a3a"), "disabled": UiKit.STRIPE}.get(state, RED.darkened(0.25)), 0.0, WHITE if state != "disabled" else UiKit.LINE, 2.0)
			return strong
		if type == "BarButton":
			return LookBox.make(LookBox.Shape.SQUARE, color)
		var box := LookBox.make(LookBox.Shape.SQUARE, {"normal": Color("2e2725"), "hover": RED, "disabled": UiKit.STRIPE}.get(state, BLACK), 0.0, UiKit.LINE)
		box.side = RED if state != "hover" else WHITE
		box.side_width = 5.0
		return box)
	for type: String in ["MainButton", "GoButton", "Segment", "NavButton", "NavTight"]:
		for state: String in ["font_pressed_color", "font_hover_pressed_color", "icon_pressed_color"] + (["font_color", "font_hover_color", "font_focus_color", "icon_normal_color", "icon_hover_color", "icon_focus_color"] if type in ["MainButton", "GoButton"] else []):
			theme.set_color(state, type, Color.WHITE)
	theme.set_color("font_hover_color", "DangerButton", Color.WHITE)
	swap(theme, "normal", "LineEdit", LookBox.make(LookBox.Shape.SQUARE, BLACK, 0.0, UiKit.MUTED))
	swap(theme, "focus", "LineEdit", LookBox.make(LookBox.Shape.SQUARE, Color.TRANSPARENT, 0.0, RED, 3.0))
	swap(theme, "panel", "PopupMenu", LookBox.make(LookBox.Shape.SQUARE, UiKit.PANEL, 0.0, RED, 3.0))


func sheet(canvas: RID, area: Rect2, box: Sheet) -> bool:
	RenderingServer.canvas_item_add_rect(canvas, area, Color(UiKit.PANEL, 0.985))
	var points := PackedVector2Array([area.position + Vector2(0.5, 0.5), Vector2(area.end.x - 0.5, area.position.y + 0.5), area.end - Vector2(0.5, 0.5), Vector2(area.position.x + 0.5, area.end.y - 0.5), area.position + Vector2(0.5, 0.5)])
	RenderingServer.canvas_item_add_polyline(canvas, points, PackedColorArray([UiKit.LINE]), 1.0)
	if box.accent.a > 0.0:
		# A heavy red foot, with a line of white over it.
		RenderingServer.canvas_item_add_rect(canvas, Rect2(area.position.x, area.end.y - 4, area.size.x, 4), RED)
		RenderingServer.canvas_item_add_rect(canvas, Rect2(area.position.x, area.end.y - 6, area.size.x, 1), Color(WHITE, 0.8))
	if box.edge.a > 0.0:
		RenderingServer.canvas_item_add_rect(canvas, Rect2(area.position, Vector2(4, area.size.y)), box.edge)
	return true


func plate(on: CanvasItem, area: Rect2, color: Color, kind: String) -> bool:
	match kind:
		"header":
			on.draw_rect(area, BLACK)
			on.draw_rect(Rect2(area.position, Vector2(area.size.x, 2)), RED)
			on.draw_rect(Rect2(area.position.x, area.end.y - 2, area.size.x, 2), RED)
			return true
		"strip":
			on.draw_rect(area, BLACK)
			on.draw_rect(Rect2(area.position, Vector2(area.size.x, 3)), RED)
			return true
		"lit":
			on.draw_rect(area, color)
			on.draw_rect(area.grow(-1), Color(WHITE, 0.6), false, 1.0)
			return true
	return false


## Light bulbs in a row, as wide and tall as wanted.
static func bulbs() -> Texture2D:
	if _bulbs == null:
		var image := Image.create(12, 12, false, Image.FORMAT_RGBA8)
		for y in 12:
			for x in 12:
				var far := Vector2(x - 5.5, y - 5.5).length()
				image.set_pixel(x, y, Color(BULB.lerp(Color.WHITE, clampf(1.6 - far * 0.6, 0, 1)), clampf(3.4 - far, 0, 1) + clampf(1.0 - far / 6.0, 0, 1) * 0.35))
		_bulbs = ImageTexture.create_from_image(image)
	return _bulbs


static func _lights(on: CanvasItem, left: float, right: float, middle: float) -> void:
	var count := floorf((right - left) / 12.0)
	if count > 0:
		on.draw_texture_rect(bulbs(), Rect2(roundf(left + (right - left - count * 12) / 2), roundf(middle - 6), count * 12, 12), true)


func frame(on: CanvasItem, area: Rect2, kind: String) -> void:
	if kind == "table":
		return
	if kind == "hero":
		for y in [area.position.y, area.end.y - 9]:
			on.draw_rect(Rect2(area.position.x, y, area.size.x, 9), BLACK)
			_lights(on, area.position.x, area.end.x, y + 4.5)
		return
	on.draw_rect(Rect2(area.position.x, area.end.y - 3, area.size.x, 3), RED)


## The star with six sharp points that is on the city's flag.
func mark(on: CanvasItem, tall: float) -> bool:
	var points := PackedVector2Array()
	for i in 12:
		points.append(Vector2(tall * 0.5, tall * 0.5) + Vector2.from_angle(PI * i / 6 - PI / 2) * tall * (0.62 if i % 2 == 0 else 0.25))
	on.draw_colored_polygon(points, WHITE)
	return true


## White on a red slab that goes from edge to edge.
func title(bar: HBoxContainer, words: Label) -> void:
	words.add_theme_color_override("font_color", Color.WHITE)
	behind(bar, words, func() -> void:
		var under := band(bar, words, 14.0)
		if under.position.x == 0.0:
			under = under.grow_individual(6, 1, 0, 1)
		under.size.y += 3
		bar.draw_rect(under, RED)
		bar.draw_rect(Rect2(under.end.x + 3, under.position.y, 4, under.size.y), RED)
		bar.draw_rect(Rect2(under.end.x + 10, under.position.y, 2, under.size.y), Color(WHITE, 0.85)))


## Laid like bricks: solid, square, with a shadow along the bottom.
func bar(on: CanvasItem, area: Rect2, share: float, tint: Color) -> bool:
	on.draw_rect(area, Color("332b29"))
	if share > 0.0:
		var full := Rect2(area.position, Vector2(maxf(area.size.x * share, 4.0), area.size.y))
		on.draw_rect(full, tint)
		on.draw_rect(Rect2(full.position.x, full.end.y - area.size.y * 0.3, full.size.x, area.size.y * 0.3), Color(0, 0, 0, 0.28))
		on.draw_rect(Rect2(full.end.x - 3, area.position.y - 1, 3, area.size.y + 2), WHITE)
	return true


func dial(on: CanvasItem, middle: Vector2, radius: float, share: float, color: Color) -> bool:
	on.draw_circle(middle, radius + 3, BLACK, true, -1, true)
	on.draw_arc(middle, radius - 2, RatingDial.FROM, RatingDial.FROM + RatingDial.TURN, 48, UiKit.RAISED, 8.0, true)
	on.draw_arc(middle, radius - 2, RatingDial.FROM, RatingDial.FROM + RatingDial.TURN * share, 48, color, 8.0, true)
	var tip := Vector2.from_angle(RatingDial.FROM + RatingDial.TURN * share)
	on.draw_line(middle + tip * (radius - 8), middle + tip * (radius + 4), RED, 4.0, true)
	return true


## The sign over a theater door.
func top_bar(on: Control, end: float) -> bool:
	var tall := on.size.y
	on.draw_rect(Rect2(Vector2.ZERO, on.size), BLACK)
	on.draw_rect(Rect2(0, 0, end - 10, tall), UiKit.TEAM_BAR)
	on.draw_rect(Rect2(end - 10, 0, 5, tall), WHITE)
	on.draw_rect(Rect2(end - 5, 0, 5, tall), BLACK)
	on.draw_rect(Rect2(end, 0, 5, tall), WHITE)
	on.draw_rect(Rect2(end + 5, 0, 5, tall), RED)
	_lights(on, end + 16, on.size.x, tall - 6)
	return true


func nav_strip() -> StyleBox:
	var box := rounded(Color("1d1817"), 0, RED)
	box.border_width_bottom = 2
	return box.duplicate()


## A little snow over the city.
func backdrop_code() -> String:
	return "for (int i = 0; i < 2; i++) {
		float near = 1.0 + float(i);
		vec2 way = UV * vec2(1.78, 1.0) * (26.0 - near * 7.0);
		way += vec2(sin(TIME * 0.3 + near) * 0.6, -TIME * 0.55 * near) * lively;
		vec2 cell = floor(way);
		float luck = fract(sin(dot(cell, vec2(12.99, 78.23)) + near) * 43758.5);
		vec2 spot = fract(way) - vec2(0.25 + 0.5 * luck, 0.25 + 0.5 * fract(luck * 17.0));
		color += vec3(0.5, 0.48, 0.46) * step(0.6, luck) * smoothstep(0.07, 0.02, length(spot)) * 0.55;
	}"


func hero_code() -> String:
	return "float dark = dot(COLOR.rgb, vec3(0.3, 0.59, 0.11));
	COLOR.rgb = mix(COLOR.rgb, vec3(dark) * vec3(1.05, 0.98, 0.94), 0.3);
	vec2 brick = vec2(x + (mod(floor(UV.y * area.y / 14.0), 2.0)) * 17.0, UV.y * area.y);
	vec2 seam = min(mod(brick, vec2(34.0, 14.0)), vec2(34.0, 14.0) - mod(brick, vec2(34.0, 14.0)));
	COLOR.rgb *= 0.86 + 0.14 * smoothstep(0.0, 1.4, min(seam.x, seam.y));"


func entrance() -> Dictionary:
	return {"from": Vector2(0, 30), "time": 0.16, "trans": Tween.TRANS_QUART}
