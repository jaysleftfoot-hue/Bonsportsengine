extends Look
## College baseball: a console sports menu of the mid 2000s, made sharp. Big stars drifting over deep blue, black curved
## bars above and below, dark red title strips, glassy blue boxes, orange for what is chosen, small capitals everywhere and
## a ticker with the day's scores.

const RED := Color("8c1420")
const RED_DARK := Color("3d0509")
const BLUE := Color("23479c")
const BLUE_DARK := Color("0b1a4c")
const ORANGE := Color("ffa63d")
const ORANGE_DARK := Color("d9660f")
const GOLD := Color("ffdc5e")
const SILVER := Color("d5deea")


func dress() -> void:
	fronts = true
	narrow = true
	down = 40.0
	lift = 2.0
	capitals = 0.64
	grown = 1.09
	head = load("res://assets/shared/fonts/Rajdhani-Bold.ttf")
	head_tilted = head
	label = load("res://assets/shared/fonts/Rajdhani-SemiBold.ttf")
	body = label
	strong = head
	ink = Color("f6f9ff")
	quiet = Color("b3c5ea")
	box = Color("12266a")
	box_top = Color("0a1746")
	stripe = Color("193079")
	good = Color("7bf08f")
	bad = Color("ff9a8c")
	warn = GOLD


func wear(first: Color, other: Color) -> void:
	super(first, other)
	mark = GOLD
	mine = Color("2f59b8")
	chosen = ORANGE
	chosen_ink = Color("241002")


func backdrop() -> Array:
	return [preload("res://looks/stars.gdshader"), 0, deep, second]


func frame(on: Canvas) -> void:
	Dynasty.frame(on)


func home(on: Canvas) -> void:
	Dynasty.home(on)


# Letters

## Small capitals with a shadow, except in running text (`tell`).
func say(on: CanvasItem, place: Rect2, words: String, font: Font, size: int, color: Color, side := HORIZONTAL_ALIGNMENT_LEFT) -> float:
	size = roundi(size * grown)
	var least := maxi(roundi(size * 0.72), 12)
	var wide := _long(words, font, size)
	while wide > place.size.x and size > least:
		size -= 1
		wide = _long(words, font, size)
	if wide > place.size.x:
		while words.length() > 1 and _long(words + "…", font, size) > place.size.x:
			words = words.left(-1)
		words = words.strip_edges() + "…"
		wide = _long(words, font, size)
	var x := place.position.x
	if side == HORIZONTAL_ALIGNMENT_CENTER:
		x += (place.size.x - wide) / 2.0
	elif side == HORIZONTAL_ALIGNMENT_RIGHT:
		x += place.size.x - wide
	var y := place.position.y + (place.size.y + size * capitals) / 2.0
	var dark := color.get_luminance() < 0.35
	for part: Array in _parts(words, size):
		if not dark:
			on.draw_string(font, Vector2(x + 1, y + 1.5), part[0], HORIZONTAL_ALIGNMENT_LEFT, -1, part[1], Color(0, 0, 0.04, 0.6 * color.a))
		on.draw_string(font, Vector2(x, y), part[0], HORIZONTAL_ALIGNMENT_LEFT, -1, part[1], color)
		x += font.get_string_size(part[0], HORIZONTAL_ALIGNMENT_LEFT, -1, part[1]).x
	return wide


func width_of(words: String, font: Font, size: int) -> float:
	return _long(words, font, roundi(size * grown))


## Words cut into pieces of one size: [letters, size].
static func _parts(words: String, size: int) -> Array:
	var made: Array = []
	var small := roundi(size * 0.82)
	for letter in words:
		var high := letter.to_upper()
		var big := size if high == letter else small
		if not made.is_empty() and (made[-1][1] == big or letter == " "):
			made[-1][0] += high
		else:
			made.append([high, big])
	return made


static func _long(words: String, font: Font, size: int) -> float:
	var sum := 0.0
	for part: Array in _parts(words, size):
		sum += font.get_string_size(part[0], HORIZONTAL_ALIGNMENT_LEFT, -1, part[1]).x
	return sum


# Shapes

## A box with round corners whose color runs from the top to the bottom, or from left to right.
static func glass(on: CanvasItem, place: Rect2, from: Color, to: Color, round_by := 7.0, across := false, only := "") -> void:
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var middles := [place.position + Vector2(round_by, round_by), Vector2(place.end.x - round_by, place.position.y + round_by), place.end - Vector2(round_by, round_by), Vector2(place.position.x + round_by, place.end.y - round_by)]
	for corner in 4:
		if (only == "top" and corner >= 2) or (only == "bottom" and corner < 2):
			points.append([place.position, Vector2(place.end.x, place.position.y), place.end, Vector2(place.position.x, place.end.y)][corner])
			continue
		for i in 7:
			points.append(middles[corner] + Vector2.from_angle(PI + corner * PI / 2.0 + i * PI / 12.0) * round_by)
	for point in points:
		colors.append(from.lerp(to, clampf((point.x - place.position.x) / place.size.x if across else (point.y - place.position.y) / place.size.y, 0, 1)))
	on.draw_polygon(points, colors)


## A thin silver rim, brighter at the top.
static func rim(on: CanvasItem, place: Rect2, round_by := 7.0, color := SILVER, thick := 1.5) -> void:
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var middles := [place.position + Vector2(round_by, round_by), Vector2(place.end.x - round_by, place.position.y + round_by), place.end - Vector2(round_by, round_by), Vector2(place.position.x + round_by, place.end.y - round_by)]
	for corner in 4:
		for i in 7:
			points.append(middles[corner] + Vector2.from_angle(PI + corner * PI / 2.0 + i * PI / 12.0) * round_by)
	points.append(points[0])
	for point in points:
		colors.append(Color(color, lerpf(1.0, 0.45, (point.y - place.position.y) / place.size.y)))
	on.draw_polyline_colors(points, colors, thick, true)


static func star(on: CanvasItem, middle: Vector2, size: float, color: Color) -> void:
	var points := PackedVector2Array()
	for k in 10:
		points.append(middle + Vector2(0, -1).rotated(k * PI / 5.0) * size * (1.0 if k % 2 == 0 else 0.42))
	on.draw_colored_polygon(points, color)


## The dark red strip with a star that names a box.
func strip(on: CanvasItem, place: Rect2, title: String, extra := "", only := "top") -> void:
	glass(on, place, RED, RED_DARK, 7.0, false, only)
	on.draw_rect(Rect2(place.position + Vector2(6, 1), Vector2(place.size.x - 12, 1)), Color(1, 1, 1, 0.28))
	star(on, place.position + Vector2(18, place.size.y / 2), 7.5, Color.WHITE)
	var used := say(on, Rect2(place.position + Vector2(33, 0), Vector2(place.size.x - 46, place.size.y)), title, head, 21, Color.WHITE)
	if extra != "":
		say(on, Rect2(place.position + Vector2(50 + used, 0), Vector2(place.size.x - 64 - used, place.size.y)), extra, label, 18, GOLD, HORIZONTAL_ALIGNMENT_RIGHT)


func panel(on: CanvasItem, place: Rect2, title := "", extra := "") -> Rect2:
	box_strip(on, place)
	if title == "":
		return place.grow(-12)
	strip(on, Rect2(place.position, Vector2(place.size.x, 32)), title, extra)
	on.draw_rect(Rect2(place.position + Vector2(1, 32), Vector2(place.size.x - 2, 1.5)), SILVER)
	rim(on, place)
	return Rect2(place.position + Vector2(12, 42), place.size - Vector2(24, 52))


func box_strip(on: CanvasItem, place: Rect2) -> void:
	glass(on, Rect2(place.position + Vector2(3, 5), place.size), Color(0, 0, 0.03, 0.38), Color(0, 0, 0.03, 0.38))
	glass(on, place, Color(BLUE, 0.96), Color(BLUE_DARK, 0.96))
	rim(on, place)


func overall(on: CanvasItem, place: Rect2, value: int, size := 18) -> void:
	fill(on, place, Color("060d2e"), 4)
	say(on, place, str(value), strong, size, rating_raw(value), HORIZONTAL_ALIGNMENT_CENTER)


func row(on: CanvasItem, whole: Rect2, how: Dictionary) -> Color:
	var bar := whole.grow_individual(0, 0, 0, -1)
	if how["at"]:
		glass(on, bar, ORANGE, ORANGE_DARK, 3.0)
		on.draw_rect(Rect2(bar.position + Vector2(3, 1), Vector2(bar.size.x - 6, 1)), Color(1, 1, 1, 0.55))
		if how["focus"]:
			rim(on, bar.grow(-1), 3.0, Color.WHITE, 2.0)
		return chosen_ink
	if how["lit"]:
		on.draw_rect(bar, mine)
	elif how["over"]:
		on.draw_rect(bar, Color(ORANGE, 0.25))
	elif not how["odd"]:
		on.draw_rect(bar, Color(1, 1, 1, 0.05))
	on.draw_rect(Rect2(whole.position + Vector2(0, whole.size.y - 1), Vector2(whole.size.x, 1)), Color(SILVER, 0.13))
	return ink


func headings(on: CanvasItem, place: Rect2) -> void:
	glass(on, place, RED, RED_DARK, 4.0, false, "top")
	on.draw_rect(Rect2(place.position + Vector2(0, place.size.y - 1.5), Vector2(place.size.x, 1.5)), SILVER)


func on_box(color: Color) -> Color:
	var found := color
	while contrast(found, box) < 2.6 and found.get_luminance() < 0.98:
		found = found.lerp(Color.WHITE, 0.08)
	return found


## Blue, or orange when it is chosen or under the mouse.
func pill(on: CanvasItem, all: Rect2, lit: bool, hot: bool, round_by: float) -> void:
	if lit:
		glass(on, all, ORANGE, ORANGE_DARK, round_by)
	elif hot:
		glass(on, all, Color("4a78dc"), Color("234796"), round_by)
	else:
		glass(on, all, Color("2b52ad"), Color("10235f"), round_by)
	on.draw_rect(Rect2(all.position + Vector2(round_by, 1.5), Vector2(all.size.x - round_by * 2, 1)), Color(1, 1, 1, 0.35))
	rim(on, all.grow(-0.75), round_by, SILVER if not hot else Color.WHITE, 1.5)


func button(on: Press, all: Rect2, hot: bool) -> void:
	match on.kind:
		"main":
			glass(on, all, ORANGE.lightened(0.25) if hot else ORANGE, ORANGE_DARK.lightened(0.15) if hot else ORANGE_DARK, 9.0)
			rim(on, all.grow(-1), 9.0, Color.WHITE, 2.0)
			say(on, all.grow_individual(-10, 0, -10, 0), on.title, head, 22, chosen_ink, HORIZONTAL_ALIGNMENT_CENTER)
		"tab":
			pill(on, all, on.lit, hot, 7.0)
			say(on, all.grow_individual(-6, 0, -6, 0), on.title, head, 20 if all.size.y >= 34 else 18, chosen_ink if on.lit else ink, HORIZONTAL_ALIGNMENT_CENTER)
		"line":
			# A line of the big menu: solid at its left end, clear at the right.
			glass(on, all, ORANGE if hot else Color("2b52ad"), Color(ORANGE_DARK, 0.75) if hot else Color("10235f", 0.45), all.size.y / 2.0, true)
			rim(on, all.grow(-0.75), all.size.y / 2.0, Color.WHITE if hot else Color(SILVER, 0.75), 1.5)
			say(on, all.grow_individual(-20, 0, -14, 0), on.title, head, 24, chosen_ink if hot else ink)
			if on.under != "":
				say(on, all.grow_individual(-20, 0, -18, 0), on.under, label, 17, chosen_ink if hot else GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
		"round":
			glass(on, all, Color("4a78dc") if hot else Color("2b52ad"), Color("10235f"), all.size.x / 2.0 - 0.01)
			rim(on, all.grow(-1), all.size.x / 2.0 - 1, SILVER, 1.5)
			icon(on, on.icon_name, Rect2(all.size / 2 - Vector2(10, 10), Vector2(20, 20)), Color.WHITE)
		"bare":
			if hot:
				glass(on, all, Color(ORANGE, 0.30), Color(ORANGE, 0.12), 5.0)
				rim(on, all.grow(-1), 5.0, ORANGE, 1.5)
		_:
			pill(on, all, false, hot, 7.0)
			say(on, all.grow_individual(-8, 0, -8, 0), on.title, head, 19, Color(ink, 0.4) if on.disabled else ink, HORIZONTAL_ALIGNMENT_CENTER)
	if on.has_focus() and on.kind != "bare":
		rim(on, all.grow(-1), 7.0 if on.kind != "line" else all.size.y / 2.0 - 1, Color.WHITE, 2.5)


## Blue glass full of stars, with a red foot that turns orange.
func poster(on: CanvasItem, size: Vector2, color: Color, hot: bool) -> void:
	shade(on, Rect2(Vector2.ZERO, size), color.lerp(BLUE, 0.35).lightened(0.16 if hot else 0.05), BLUE_DARK)
	star(on, Vector2(size.x * 0.30, size.y * 0.36), minf(size.y * 0.34, 130), Color(1, 1, 1, 0.09))
	star(on, Vector2(size.x * 0.62, size.y * 0.16), minf(size.y * 0.18, 60), Color(1, 1, 1, 0.07))


func poster_words(on: CanvasItem, size: Vector2, title: String, words: String, big: bool, hot: bool) -> void:
	var high := 98.0 if big else 60.0
	shade(on, Rect2(0, size.y - high - 40, size.x, 40), Color(0, 0, 0.03, 0), Color(0, 0, 0.03, 0.6))
	shade(on, Rect2(0, size.y - high, size.x, high), ORANGE if hot else RED, ORANGE_DARK if hot else RED_DARK)
	on.draw_rect(Rect2(0, size.y - high, size.x, 1.5), SILVER)
	_poster_lines(on, size, title, words, big, chosen_ink if hot else Color.WHITE)
	on.draw_rect(Rect2(Vector2.ZERO, size).grow(-0.75), Color.WHITE if hot else SILVER, false, 2.5 if hot else 1.5)
