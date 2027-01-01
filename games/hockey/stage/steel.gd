class_name Steel
extends RefCounted
## Shapes in the style of the console games of around 2010: glossy steel plates with cut corners, lines that glow, chrome
## letters and level bars. Used by the draft show.

const NIGHT := Color("05080f")
const LIGHT := Color("59626f")
const DARK := Color("171b22")
const GLOW := Color("35b4ff")
const BLUE := Color("1f6fe0")
const DEEP_BLUE := Color("0a2a66")
const GOLD := Color("ffb02e")
const YELLOW := Color("ffe21f")
const AMBER := Color("f08a00")
const RED := Color("ff4a2e")
const DARK_RED := Color("a01208")
const SILVER := Color("f4f7fa")
const DARK_SILVER := Color("9aa4b1")


## The outline of a plate. cuts: how much is taken off the corners, from the upper left one clockwise.
static func outline(place: Rect2, cuts: Vector4) -> PackedVector2Array:
	var made := PackedVector2Array()
	var a := place.position
	var b := place.end
	if cuts.x > 0.0:
		made.append(a + Vector2(0, cuts.x))
	made.append(a + Vector2(cuts.x, 0))
	made.append(Vector2(b.x - cuts.y, a.y))
	if cuts.y > 0.0:
		made.append(Vector2(b.x, a.y + cuts.y))
	made.append(Vector2(b.x, b.y - cuts.z))
	if cuts.z > 0.0:
		made.append(Vector2(b.x - cuts.z, b.y))
	made.append(Vector2(a.x + cuts.w, b.y))
	if cuts.w > 0.0:
		made.append(Vector2(a.x, b.y - cuts.w))
	return made


## A shape whose color changes from its top to its bottom.
static func shade(on: CanvasItem, points: PackedVector2Array, top: Color, low: Color) -> void:
	var from := INF
	var to := -INF
	for p in points:
		from = minf(from, p.y)
		to = maxf(to, p.y)
	var colors := PackedColorArray()
	for p in points:
		colors.append(top.lerp(low, (p.y - from) / maxf(to - from, 0.001)))
	on.draw_polygon(points, colors)


static func line(on: CanvasItem, points: PackedVector2Array, color: Color, thick := 1.5) -> void:
	var closed := points.duplicate()
	closed.append(points[0])
	on.draw_polyline(closed, color, thick, true)


## A plate that shines on its upper half.
static func plate(on: CanvasItem, place: Rect2, top := LIGHT, low := DARK, cuts := Vector4.ZERO, rim := Color(1, 1, 1, 0.28)) -> void:
	var points := outline(place, cuts)
	shade(on, points, top, low)
	var half := Rect2(place.position + Vector2(1, 1), Vector2(place.size.x - 2, place.size.y * 0.46))
	shade(on, outline(half, Vector4(minf(cuts.x, half.size.y), minf(cuts.y, half.size.y), 0, 0)), Color(1, 1, 1, 0.20), Color(1, 1, 1, 0.05))
	if rim.a > 0.0:
		line(on, points, rim, 1.2)


## A plate that leans to the right.
static func lean(on: CanvasItem, place: Rect2, top: Color, low: Color, over := 0.35, gloss := true) -> void:
	var x := place.size.y * over
	shade(on, PackedVector2Array([place.position + Vector2(x, 0), Vector2(place.end.x, place.position.y), Vector2(place.end.x - x, place.end.y), Vector2(place.position.x, place.end.y)]), top, low)
	if gloss:
		var h := place.size.y * 0.46
		shade(on, PackedVector2Array([place.position + Vector2(x, 0), Vector2(place.end.x, place.position.y), Vector2(place.end.x - x * 0.46, place.position.y + h), place.position + Vector2(x * 0.54, h)]), Color(1, 1, 1, 0.24), Color(1, 1, 1, 0.06))


## A line of light.
static func beam(on: CanvasItem, from: Vector2, to: Vector2, color := GLOW, thick := 2.0) -> void:
	for step: Array in [[5.0, 0.10], [3.0, 0.18], [1.0, 1.0]]:
		on.draw_line(from, to, Color(color, color.a * float(step[1])), thick * float(step[0]))


## Dark glass in a steel rim, where things are written on.
static func glass(on: CanvasItem, place: Rect2, cuts := Vector4.ZERO, thick := 0.86) -> void:
	var points := outline(place, cuts)
	shade(on, points, Color(0.055, 0.075, 0.115, thick), Color(0.012, 0.018, 0.032, minf(thick + 0.06, 1.0)))
	line(on, points, Color(0.55, 0.64, 0.76, 0.50), 1.3)


## Letters of chrome with a dark edge.
static func chrome(on: CanvasItem, place: Rect2, words: String, font: Font, size: int, side := HORIZONTAL_ALIGNMENT_LEFT, color := SILVER) -> float:
	while size > 11 and width_of(words, font, size) > place.size.x:
		size -= 1
	var away := maxf(size * 0.045, 1.0)
	say(on, Rect2(place.position + Vector2(away, away * 1.6), place.size), words, font, size, Color(0, 0, 0, color.a * 0.85), side)
	say(on, Rect2(place.position + Vector2(0, away * 0.7), place.size), words, font, size, Color(color.darkened(0.42), color.a), side)
	return say(on, place, words, font, size, color, side)


## A level bar with a shine. kind "red" is for the overall, "yellow" for ratings, "blue" for everything else.
static func bar(on: CanvasItem, place: Rect2, share: float, kind := "yellow") -> void:
	on.draw_rect(place.grow(1.0), Color(0.55, 0.62, 0.72, 0.35))
	on.draw_rect(place, Color(0.02, 0.025, 0.035))
	var ends := _ends(kind)
	var full := Rect2(place.position, Vector2(place.size.x * clampf(share, 0.0, 1.0), place.size.y))
	if full.size.x < 1.0:
		return
	fade(on, full, ends[0], ends[1])
	fade(on, Rect2(full.position, Vector2(full.size.x, place.size.y * 0.42)), Color(1, 1, 1, 0.42), Color(1, 1, 1, 0.10))


static func _ends(kind: String) -> Array:
	return {"red": [RED, DARK_RED], "blue": [Color("5cc8ff"), Color("0c55c8")], "green": [Color("7df08e"), Color("138a35")]}.get(kind, [YELLOW, AMBER])


static func _tone(value: float) -> Color:
	return UiKit.GOOD if value >= 85.0 else (UiKit.BAD if value < 58.0 else Color.WHITE)


## An emblem in a steel frame with cut corners, on glass in the colors of the team.
static func crest(on: CanvasItem, team: Team, place: Rect2) -> void:
	var cut := place.size.y * 0.16
	var cuts := Vector4(cut, cut * 0.5, cut, cut * 0.5)
	on.draw_colored_polygon(outline(Rect2(place.position + Vector2(2, 4), place.size), cuts), Color(0, 0, 0, 0.5))
	shade(on, outline(place, cuts), SILVER, Color("5d6673"))
	line(on, outline(place, cuts), Color(0, 0, 0, 0.6), 1.5)
	var inner := place.grow(-place.size.y * 0.065)
	var color := dark_enough(team.primary, 3.4)
	shade(on, outline(inner, cuts * 0.8), color.lightened(0.24), color.darkened(0.35))
	shade(on, outline(Rect2(inner.position, Vector2(inner.size.x, inner.size.y * 0.46)), Vector4(cut * 0.8, cut * 0.4, 0, 0)), Color(1, 1, 1, 0.30), Color(1, 1, 1, 0.06))
	line(on, outline(inner, cuts * 0.8), Color(0, 0, 0, 0.5), 1.2)
	var side := minf(inner.size.x, inner.size.y) * 0.94
	emblem(on, team, Rect2(inner.get_center() - Vector2.ONE * side / 2.0, Vector2.ONE * side))


## A light that runs over a plate once. at: 0 to 1.
static func sweep(on: CanvasItem, place: Rect2, at: float, strong := 0.35) -> void:
	if at <= 0.0 or at >= 1.0:
		return
	var h := place.size.y
	var x := lerpf(place.position.x - h, place.end.x + h * 0.2, at)
	for part: Array in [[0.0, 0.75, 0.5], [0.9, 0.18, 1.0]]:
		var left := x + h * float(part[0])
		var wide := h * float(part[1])
		var made := PackedVector2Array()
		for p: Vector2 in [Vector2(left + h * 0.35, place.position.y), Vector2(left + wide + h * 0.35, place.position.y), Vector2(left + wide, place.end.y), Vector2(left, place.end.y)]:
			made.append(Vector2(clampf(p.x, place.position.x, place.end.x), p.y))
		if made[1].x - made[0].x > 1.0 or made[2].x - made[3].x > 1.0:
			on.draw_primitive(made, PackedColorArray([Color(1, 1, 1, strong * part[2]), Color(1, 1, 1, strong * part[2]), Color(1, 1, 1, 0.02), Color(1, 1, 1, 0.02)]), PackedVector2Array())


## The team's logo, or the crest in its colors.
static func emblem(on: CanvasItem, team: Team, place: Rect2) -> void:
	var picture := UiKit.team_picture(team, 400)
	var size := picture.get_size()
	size *= minf(place.size.x / size.x, place.size.y / size.y)
	on.draw_texture_rect(picture, Rect2(place.get_center() - size / 2.0, size), false)


static func dark_enough(color: Color, wanted: float) -> Color:
	var found := color
	while Palette.contrast(Color.WHITE, found) < wanted:
		found = found.darkened(0.05)
	return found if found.get_luminance() > 0.012 else found.lerp(Color("4a5564"), 0.45)


## A color that still shines when the team's own is nearly black.
static func bright(team: Team) -> Color:
	var found := team.primary if team.primary.v > 0.45 and team.primary.s > 0.25 or team.secondary.get_luminance() > 0.75 else team.secondary
	return Color.from_hsv(found.h, found.s, maxf(found.v, 0.72))


static func fade(on: CanvasItem, place: Rect2, from: Color, to: Color) -> void:
	on.draw_polygon(PackedVector2Array([place.position, Vector2(place.end.x, place.position.y), place.end, Vector2(place.position.x, place.end.y)]), PackedColorArray([from, from, to, to]))


static func width_of(words: String, font: Font, size: int) -> float:
	return font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


## Words on one line, in the middle of their place by the height of their capitals, and smaller where they don't fit.
static func say(on: CanvasItem, place: Rect2, words: String, font: Font, size: int, color: Color, side := HORIZONTAL_ALIGNMENT_LEFT) -> float:
	while size > 11 and width_of(words, font, size) > place.size.x:
		size -= 1
	var wide := width_of(words, font, size)
	var x := place.position.x
	if side == HORIZONTAL_ALIGNMENT_CENTER:
		x += (place.size.x - wide) / 2.0
	elif side == HORIZONTAL_ALIGNMENT_RIGHT:
		x += place.size.x - wide
	on.draw_string(font, Vector2(x, place.position.y + (place.size.y + size * 0.70) / 2.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
	return wide
