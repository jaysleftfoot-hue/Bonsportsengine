extends Look
## Pro football: a franchise menu of around 2010. A television studio behind it, silver bars, black glass in thin white
## frames, team shields, and one orange that says where you are.

const ORANGE := Color("f7a11b")
const ORANGE_DARK := Color("c96f06")
const SILVER := Color("f3f4f6")
const SILVER_DARK := Color("a9adb4")
const DARK_INK := Color("14171c")
const LINE := Color(1, 1, 1, 0.20)


func dress() -> void:
	fronts = true
	comes_from = Vector2(0, 14)
	head = _wide(820, 104, 0.0, "Saira")
	head_tilted = _wide(860, 100, 0.0, "SairaItalic")
	label = _wide(560, 92, 0.0, "Saira")
	body = _wide(500, 96, 0.0, "Saira")
	strong = _wide(700, 96, 0.0, "Saira")
	box = Color(0.040, 0.046, 0.058, 0.93)
	box_top = Color(0.010, 0.012, 0.018, 0.97)
	stripe = Color(1, 1, 1, 0.055)
	quiet = Color("b3bac4")
	idle = Color("3a404a")
	foot = 58.0


func wear(first: Color, other: Color) -> void:
	super(first, other)
	mark = ORANGE
	chosen = ORANGE
	chosen_ink = DARK_INK


func backdrop() -> Array:
	var first := main if shine(main) > 0.012 else main.lerp(Color("5a6472"), 0.6)
	return [preload("res://ui/backdrop.gdshader"), 2, first, second]


func behind(_on: Node, _world: World) -> Texture2D:
	return load("res://assets/football/pro/studio.webp")


func frame(on: Canvas) -> void:
	Football.frame(on)


func home(on: Canvas) -> void:
	Football.home(on)


## A silver bar, lighter on its upper half as if it were polished.
func silver(on: CanvasItem, place: Rect2, top := SILVER, low := SILVER_DARK) -> void:
	var half := Vector2(place.size.x, place.size.y * 0.5)
	shade(on, Rect2(place.position, half), top, top.lerp(low, 0.35))
	shade(on, Rect2(place.position + Vector2(0, half.y), half), top.lerp(low, 0.65), low)
	on.draw_rect(Rect2(place.position, Vector2(place.size.x, 1)), Color(1, 1, 1, 0.9))
	on.draw_rect(Rect2(place.position + Vector2(0, place.size.y - 1), Vector2(place.size.x, 1)), Color(0, 0, 0, 0.45))


## A leaning silver or orange plate.
func leaning(on: CanvasItem, place: Rect2, top: Color, low: Color, lean := 0.36) -> void:
	var over := place.size.y * lean
	on.draw_polygon(PackedVector2Array([place.position, place.position + Vector2(place.size.x - over, 0), place.end, place.position + Vector2(over, place.size.y)]), PackedColorArray([top, top, low, low]))


## The white frame around the big windows.
func window(on: CanvasItem, place: Rect2, thick := 2.5) -> void:
	on.draw_rect(place.grow(1.5), Color(0, 0, 0, 0.7), false, thick + 3.0)
	on.draw_rect(place, SILVER, false, thick)


func panel(on: CanvasItem, place: Rect2, title := "", extra := "") -> Rect2:
	box_strip(on, place)
	if title == "":
		return place.grow(-14)
	shade(on, Rect2(place.position, Vector2(place.size.x, 34)), Color("353a43"), Color("15181e"))
	on.draw_rect(Rect2(place.position, Vector2(place.size.x, 1)), Color(1, 1, 1, 0.35))
	# The line under a title steps down on its way, as on the boxes of those years.
	var bend := place.position.x + minf(width_of(title, strong, 17) + 40.0, place.size.x * 0.7)
	var y := place.position.y + 30.0
	on.draw_polyline(PackedVector2Array([Vector2(place.position.x + 14, y), Vector2(bend, y), Vector2(bend + 6, y + 6), Vector2(place.end.x - 12, y + 6)]), Color(1, 1, 1, 0.38), 1.2, true)
	say(on, Rect2(place.position + Vector2(14, 2), Vector2(place.size.x - 28, 28)), title, strong, 17, Color.WHITE)
	if extra != "":
		say(on, Rect2(place.position + Vector2(14, 3), Vector2(place.size.x - 28, 28)), extra, label, 14, quiet, HORIZONTAL_ALIGNMENT_RIGHT)
	return Rect2(place.position + Vector2(14, 42), place.size - Vector2(28, 54))


func box_strip(on: CanvasItem, place: Rect2) -> void:
	shade(on, place, Color(0.105, 0.118, 0.142, 0.95), Color(0.026, 0.030, 0.040, 0.95))
	on.draw_rect(place, LINE, false, 1.0)


func headings(on: CanvasItem, place: Rect2) -> void:
	shade(on, place, Color("2b3038"), Color("171a20"))


func row(on: CanvasItem, whole: Rect2, how: Dictionary) -> Color:
	if how["at"]:
		shade(on, whole.grow_individual(0, 0, 0, -1), Color("ffc04d"), ORANGE)
		return chosen_ink
	if how["over"]:
		on.draw_rect(whole, Color(1, 1, 1, 0.14))
	elif not how["odd"]:
		on.draw_rect(whole, stripe)
	if how["lit"]:
		on.draw_rect(whole, Color(ORANGE, 0.15))
		on.draw_rect(Rect2(whole.position, Vector2(4, whole.size.y)), ORANGE)
	return ink


func overall(on: CanvasItem, place: Rect2, value: int, size := 18) -> void:
	var color := rating_color(value)
	shade(on, place, color.lightened(0.18), color.darkened(0.12))
	say(on, place, str(value), strong, size, Color("0a0d12"), HORIZONTAL_ALIGNMENT_CENTER)


func button(on: Press, all: Rect2, hot: bool) -> void:
	match on.kind:
		"main":
			shade(on, all, Color("2b3a66") if not hot else ORANGE, Color("0a1026") if not hot else ORANGE_DARK)
			on.draw_rect(all.grow(-1), SILVER, false, 2.0)
			var x := 16.0
			if all.size.x > 180:
				var middle := Vector2(22, all.size.y / 2)
				on.draw_circle(middle, 9.0, SILVER, true, -1, true)
				on.draw_colored_polygon(PackedVector2Array([middle + Vector2(-3, -5), middle + Vector2(5.5, 0), middle + Vector2(-3, 5)]), DARK_INK)
				x = 40.0
			say(on, Rect2(x, 0, all.size.x - x - 10, all.size.y), on.title.to_upper(), strong, 17 if all.size.y < 46 else 21, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT if x > 20 else HORIZONTAL_ALIGNMENT_CENTER)
		"head":
			# A silver bar of the menu on the home page.
			if on.lit:
				silver(on, all, Color.WHITE, Color("c9ccd2"))
			else:
				silver(on, all, Color("ffd27d") if hot else SILVER, ORANGE if hot else SILVER_DARK)
			say(on, Rect2(16, 0, all.size.x - 60, all.size.y), on.title.to_upper(), head, 19, DARK_INK)
			var middle := Vector2(all.size.x - 22, all.size.y / 2)
			var arrow := [Vector2(-6, -3), Vector2(6, -3), Vector2(0, 5)] if on.lit else [Vector2(-3, -6), Vector2(5, 0), Vector2(-3, 6)]
			on.draw_colored_polygon(PackedVector2Array(arrow.map(func(p: Vector2) -> Vector2: return middle + p)), Color("4a5058"))
		"line":
			if hot:
				shade(on, all, Color("ffc04d"), ORANGE_DARK, false)
			say(on, Rect2(40, 0, all.size.x - 60, all.size.y), on.title, strong, 18, DARK_INK if hot else ink)
			if on.under != "":
				say(on, Rect2(16, 0, all.size.x - 32, all.size.y), on.under, label, 14, DARK_INK if hot else quiet, HORIZONTAL_ALIGNMENT_RIGHT)
		"section":
			# One leaning part of the silver strip on top.
			if on.lit:
				leaning(on, all, Color("ffc650"), Color("ee8f0c"))
			elif hot:
				leaning(on, all, Color.WHITE, Color("dfe2e6"))
			else:
				leaning(on, all, SILVER, Color("c3c7cd"))
			say(on, all.grow_individual(-16, 0, -16, 0), on.title.to_upper(), strong, 17, Color.WHITE if on.lit else Color("3d434c"), HORIZONTAL_ALIGNMENT_CENTER)
		"tab":
			if on.lit:
				shade(on, all, Color("ffc04d"), ORANGE)
			else:
				shade(on, all, Color("4a505a") if hot else Color("2c313a"), Color("2c313a") if hot else Color("171a20"))
			on.draw_rect(all, LINE, false, 1.0)
			say(on, all.grow_individual(-8, 0, -8, 0), on.title, strong, 16, DARK_INK if on.lit else (Color.WHITE if hot else Color("d2d7de")), HORIZONTAL_ALIGNMENT_CENTER)
		"round":
			on.draw_circle(all.size / 2, all.size.x / 2, SILVER, true, -1, true)
			on.draw_circle(all.size / 2, all.size.x / 2 - 2, ORANGE_DARK if hot else Color("23272e"), true, -1, true)
			icon(on, on.icon_name, Rect2(all.size / 2 - Vector2(10, 10), Vector2(20, 20)), Color.WHITE)
		"bare":
			if hot:
				on.draw_rect(all, veil(0.10))
				on.draw_rect(all.grow(-1), ORANGE, false, 2.0)
		_:
			shade(on, all, Color("5a616c") if hot else Color("3a404a"), Color("30353e") if hot else Color("1b1f26"))
			on.draw_rect(all, Color(1, 1, 1, 0.55 if hot else 0.32), false, 1.0)
			say(on, all.grow_individual(-10, 0, -10, 0), on.title, strong, 15, Color("7c838d") if on.disabled else Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	if on.has_focus() and on.kind != "line":
		on.draw_rect(all.grow(-1), ORANGE, false, 2.5)


func section_title(on: CanvasItem, place: Rect2, words: String) -> void:
	say(on, Rect2(88, place.position.y, 700, place.size.y), words.to_upper(), head, 24, Color.WHITE)


## Black glass over the team's color, with fine stripes.
func poster(on: CanvasItem, size: Vector2, color: Color, hot: bool) -> void:
	shade(on, Rect2(Vector2.ZERO, size), color.lightened(0.18 if hot else 0.06), color.darkened(0.62))
	var x := -size.y
	while x < size.x:
		on.draw_line(Vector2(x + size.y, 0), Vector2(x, size.y), Color(1, 1, 1, 0.045), 1.5)
		x += 7.0
	shade(on, Rect2(0, 0, size.x, size.y * 0.42), Color(1, 1, 1, 0.13), Color(1, 1, 1, 0.02))


func poster_words(on: CanvasItem, size: Vector2, title: String, words: String, big: bool, hot: bool) -> void:
	var high := 132.0 if big else 78.0
	shade(on, Rect2(0, size.y - high - 40, size.x, 60), Color(0, 0, 0, 0), Color(0.02, 0.023, 0.03, 0.88))
	on.draw_rect(Rect2(0, size.y - high + 20, size.x, high - 20), Color(0.02, 0.023, 0.03, 0.88))
	var left := 20.0 if big else 13.0
	var line := size.y - (50.0 if big else 31.0)
	say(on, Rect2(left, line - (46 if big else 28), size.x - left * 2, 42 if big else 26), title.to_upper(), strong, 32 if big else 19, Color("ffe9c4") if hot else Color.WHITE)
	on.draw_rect(Rect2(left, line, size.x - left * 2, 1), Color(1, 1, 1, 0.45))
	say(on, Rect2(left, line + 5, size.x - left * 2, 30 if big else 22), words, label, 17 if big else 14, Color("d6dae0"))
	on.draw_rect(Rect2(Vector2.ZERO, size).grow(-1), ORANGE if hot else Color(1, 1, 1, 0.30), false, 4.0 if hot else 1.0)


## A team on a steel shield, with its name on a band and a point below.
func shield(on: CanvasItem, place: Rect2, club: Club) -> void:
	var to := func(p: Vector2) -> Vector2: return place.position + p * place.size
	var outline := [Vector2(0.03, 0.09), Vector2(0.26, 0.035), Vector2(0.5, 0.0), Vector2(0.74, 0.035), Vector2(0.97, 0.09), Vector2(0.955, 0.70), Vector2(0.75, 0.70), Vector2(0.64, 0.87), Vector2(0.5, 1.0), Vector2(0.36, 0.87), Vector2(0.25, 0.70), Vector2(0.045, 0.70)]
	var middle := Vector2(0.5, 0.44)
	var color: Color = dark_enough(club.primary if shine(club.primary) > 0.012 else club.primary.lerp(Color("39424f"), 0.6), 5.0)
	for layer: Array in [[1.035, Color(0, 0, 0, 0.55), Color(0, 0, 0, 0.55)], [1.0, Color.WHITE, Color("7d838c")], [0.955, Color("1a1d22"), Color.BLACK], [0.925, color.lightened(0.22), color.darkened(0.45)]]:
		var points := PackedVector2Array()
		var colors := PackedColorArray()
		for p: Vector2 in outline:
			points.append(to.call(middle + (p - middle) * float(layer[0])))
			colors.append((layer[1] as Color).lerp(layer[2], p.y))
		on.draw_polygon(points, colors)
	# The shine on the glass.
	on.draw_colored_polygon(PackedVector2Array([to.call(Vector2(0.08, 0.125)), to.call(Vector2(0.5, 0.045)), to.call(Vector2(0.92, 0.125)), to.call(Vector2(0.92, 0.25)), to.call(Vector2(0.08, 0.40))]), Color(1, 1, 1, 0.13))
	var side := place.size.y * 0.47
	Emblem.draw(on, club, Rect2(to.call(Vector2(0.5, 0.32)) - Vector2(side, side) / 2.0, Vector2(side, side)))
	var bar := Rect2(to.call(Vector2(0.01, 0.575)), place.size * Vector2(0.98, 0.17))
	on.draw_rect(bar.grow(1.5), Color(0, 0, 0, 0.6))
	silver(on, bar)
	shade(on, bar.grow(-3), Color("2c3037"), Color("0b0d11"))
	say(on, bar.grow_individual(-24, 0, -24, 0), club.name.to_upper(), strong, 19, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	for x: float in [bar.position.x + 15, bar.end.x - 15]:
		star_row(on, Vector2(x - 6, bar.get_center().y - 6), 1, 11.0, Color.WHITE, 1)


## The club's small shield in the corner of every page.
func badge(on: CanvasItem, place: Rect2, club: Club) -> void:
	var outline := [Vector2(0, 0.08), Vector2(0.5, 0), Vector2(1, 0.08), Vector2(0.97, 0.62), Vector2(0.80, 0.84), Vector2(0.5, 1), Vector2(0.20, 0.84), Vector2(0.03, 0.62)]
	for layer: Array in [[1.0, SILVER, SILVER_DARK], [0.92, Color("2a2e35"), Color("08090c")]]:
		var points := PackedVector2Array()
		var colors := PackedColorArray()
		for p: Vector2 in outline:
			points.append(place.position + (Vector2(0.5, 0.48) + (p - Vector2(0.5, 0.48)) * float(layer[0])) * place.size)
			colors.append((layer[1] as Color).lerp(layer[2], p.y))
		on.draw_polygon(points, colors)
	Emblem.draw(on, club, Rect2(place.position + place.size * Vector2(0.14, 0.12), Vector2.ONE * place.size.x * 0.72))


## A small dark cap with the name of a key.
func key_cap(on: CanvasItem, at: Vector2, key: String, does: String) -> float:
	var wide := maxf(width_of(key, strong, 12) + 12, 22)
	fill(on, Rect2(at, Vector2(wide, 19)), SILVER, 5)
	fill(on, Rect2(at + Vector2(1.5, 1.5), Vector2(wide - 3, 16)), Color("23272e"), 4)
	say(on, Rect2(at, Vector2(wide, 19)), key, strong, 12, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	var long := width_of(does, strong, 14)
	say(on, Rect2(at + Vector2(wide + 6, 0), Vector2(long + 4, 19)), does, strong, 14, Color("e3e6ea"))
	return wide + long + 24
