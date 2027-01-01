class_name Steel
extends RefCounted
## Shapes in the style of the console games of around 2010: glossy steel plates with cut corners, lines that glow, chrome
## letters and yellow columns for ratings. Used by the draft show of every game and by the menus of pro baseball.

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
	var look := Look.worn()
	while size > 11 and look.width_of(words, font, size) > place.size.x:
		size -= 1
	var away := maxf(size * 0.045, 1.0)
	look.say(on, Rect2(place.position + Vector2(away, away * 1.6), place.size), words, font, size, Color(0, 0, 0, color.a * 0.85), side)
	look.say(on, Rect2(place.position + Vector2(0, away * 0.7), place.size), words, font, size, Color(color.darkened(0.42), color.a), side)
	return look.say(on, place, words, font, size, color, side)


## A level bar with a shine. kind "red" is for the overall, "yellow" for ratings, "blue" for everything else.
static func bar(on: CanvasItem, place: Rect2, share: float, kind := "yellow") -> void:
	on.draw_rect(place.grow(1.0), Color(0.55, 0.62, 0.72, 0.35))
	on.draw_rect(place, Color(0.02, 0.025, 0.035))
	var ends := _ends(kind)
	var full := Rect2(place.position, Vector2(place.size.x * clampf(share, 0.0, 1.0), place.size.y))
	if full.size.x < 1.0:
		return
	Look.shade(on, full, ends[0], ends[1])
	Look.shade(on, Rect2(full.position, Vector2(full.size.x, place.size.y * 0.42)), Color(1, 1, 1, 0.42), Color(1, 1, 1, 0.10))


static func _ends(kind: String) -> Array:
	return {"red": [RED, DARK_RED], "blue": [Color("5cc8ff"), Color("0c55c8")], "green": [Color("7df08e"), Color("138a35")]}.get(kind, [YELLOW, AMBER])


const SHORT := {"Contact": "Con", "Power": "Pow", "Vision": "Vis", "Discipline": "Disc", "Fielding": "Field", "Velocity": "Velo", "Control": "Ctrl", "Stamina": "Stam"}


## Ratings as columns of light, like the levels of a stereo. rows: [name, 0 to 99, what is written there]. much: 0 to 1, how
## far they have risen.
static func columns(on: CanvasItem, place: Rect2, rows: Array, much := 1.0, words := 15, number := 24) -> void:
	var look := Look.worn()
	var step := place.size.x / rows.size()
	var wide := minf(step * 0.52, 34.0)
	var tall := place.size.y - words - number - 14.0
	# Where one name is too long for its column, all of them are written short.
	var names: Array = rows.map(func(one: Array) -> String: return one[0])
	if names.any(func(one: String) -> bool: return look.label.get_string_size(one, HORIZONTAL_ALIGNMENT_LEFT, -1, words).x > step - 2):
		names = names.map(func(one: String) -> String: return SHORT.get(one, one))
	for i in rows.size():
		var x := place.position.x + step * i
		var track := Rect2(x + (step - wide) / 2.0, place.position.y, wide, tall)
		on.draw_rect(track.grow(2.0), Color(0.55, 0.62, 0.72, 0.30))
		on.draw_rect(track.grow(1.0), Color(0.015, 0.02, 0.03))
		var value: float = rows[i][1]
		var rises := clampf(much * 1.5 - i * 0.5 / rows.size(), 0.0, 1.0)
		var lit := clampf((value - 20.0) / 79.0, 0.04, 1.0) * rises
		var cells := maxi(int(tall / 7.0), 4)
		var high := tall / cells
		for k in cells:
			var share := (k + 0.5) / cells
			var cell := Rect2(track.position.x + 1, track.end.y - (k + 1) * high + 1, wide - 2, high - 2)
			if share <= lit:
				var color := AMBER.lerp(YELLOW, clampf(share * 1.3, 0.0, 1.0))
				on.draw_rect(cell, color)
				on.draw_rect(Rect2(cell.position, Vector2(cell.size.x * 0.42, cell.size.y)), Color(1, 1, 1, 0.28))
			else:
				on.draw_rect(cell, Color(1, 1, 1, 0.055))
		look.say(on, Rect2(x - 4, track.end.y + 4, step + 8, number + 2), str(rows[i][2]), look.head, number, _tone(value) if rises > 0.0 else look.quiet, HORIZONTAL_ALIGNMENT_CENTER)
		look.say(on, Rect2(x + 1, track.end.y + number + 7, step - 2, words + 3), names[i], look.label, words, Color("c3ccd8"), HORIZONTAL_ALIGNMENT_CENTER)


static func _tone(value: float) -> Color:
	return Look.GOOD if value >= 85.0 else (Look.BAD if value < 58.0 else Color.WHITE)


## An emblem in a steel frame with cut corners, on glass in the colors of the team.
static func crest(on: CanvasItem, club: Club, place: Rect2, sport := Look.worn().sport) -> void:
	var cut := place.size.y * 0.16
	var cuts := Vector4(cut, cut * 0.5, cut, cut * 0.5)
	on.draw_colored_polygon(outline(Rect2(place.position + Vector2(2, 4), place.size), cuts), Color(0, 0, 0, 0.5))
	shade(on, outline(place, cuts), SILVER, Color("5d6673"))
	line(on, outline(place, cuts), Color(0, 0, 0, 0.6), 1.5)
	var inner := place.grow(-place.size.y * 0.065)
	var color := Look.dark_enough(club.primary, 3.4)
	shade(on, outline(inner, cuts * 0.8), color.lightened(0.24), color.darkened(0.35))
	shade(on, outline(Rect2(inner.position, Vector2(inner.size.x, inner.size.y * 0.46)), Vector4(cut * 0.8, cut * 0.4, 0, 0)), Color(1, 1, 1, 0.30), Color(1, 1, 1, 0.06))
	line(on, outline(inner, cuts * 0.8), Color(0, 0, 0, 0.5), 1.2)
	var side := minf(inner.size.x, inner.size.y) * 0.94
	Emblem.draw(on, club, Rect2(inner.get_center() - Vector2.ONE * side / 2.0, Vector2.ONE * side), sport)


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


## A key as a small button, with what it does. Returns how wide both are.
static func key(on: CanvasItem, at: Vector2, name: String, does := "") -> float:
	var look := Look.worn()
	var wide := maxf(look.width_of(name, look.label, 14) + 12.0, 20.0)
	plate(on, Rect2(at, Vector2(wide, 18)), SILVER, DARK_SILVER, Vector4(3, 3, 3, 3), Color(0, 0, 0, 0.5))
	look.say(on, Rect2(at, Vector2(wide, 18)), name, look.label, 14, Color("10141b"), HORIZONTAL_ALIGNMENT_CENTER)
	if does == "":
		return wide
	return wide + 7.0 + look.say(on, Rect2(at + Vector2(wide + 6, -1), Vector2(200, 20)), does, look.label, 16, Color("d5dce6")) + 18.0
