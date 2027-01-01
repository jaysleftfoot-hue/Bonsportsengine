extends Look
## Pro baseball: a console baseball game of around 2010. A dark blue night with lines of light, glossy steel with cut corners,
## chrome titles, bright blue lists, red bars for the overall and yellow columns for the ratings. The shapes are in Steel.

const ORDER: Array[String] = ["F", "D", "C-", "C", "C+", "B-", "B", "B+", "A-", "A", "A+"]

## Wide leaning letters for the titles.
var title: Font


func dress() -> void:
	fronts = true
	narrow = true
	capitals = 0.70
	overall_wide = 78.0
	head = load("res://assets/shared/fonts/BarlowCondensed-Bold.ttf")
	head_tilted = load("res://assets/shared/fonts/BarlowCondensed-BoldItalic.ttf")
	label = load("res://assets/shared/fonts/BarlowCondensed-SemiBold.ttf")
	body = load("res://assets/shared/fonts/Barlow-Medium.ttf")
	strong = load("res://assets/shared/fonts/Barlow-Bold.ttf")
	title = _wide(800, 112, 0.0, "SairaItalic")
	ink = Color("f4f7fb")
	quiet = Color("a9b8cc")
	box = Color("0a1120")
	box_top = Color("050912")
	stripe = Color("16213a")
	warn = Color("ffc14d")


func wear(first: Color, other: Color) -> void:
	super(first, other)
	mark = Steel.GOLD
	mine = Color("12408f")
	chosen = Steel.BLUE
	chosen_ink = Color.WHITE


func backdrop() -> Array:
	return [preload("res://looks/steel.gdshader"), 0, deep, second]


func frame(on: Canvas) -> void:
	ProBaseball.frame(on)


func home(on: Canvas) -> void:
	ProBaseball.home(on)


func menu(on: Canvas) -> void:
	ProBaseball.menu(on)


func section_title(on: CanvasItem, place: Rect2, words: String) -> void:
	Steel.chrome(on, place, words.to_upper(), title, 27)


func panel(on: CanvasItem, place: Rect2, words := "", extra := "") -> Rect2:
	Steel.glass(on, place, Vector4(0, 14, 0, 14))
	if words == "":
		return place.grow(-12)
	Steel.plate(on, Rect2(place.position, Vector2(place.size.x, 32)), Color("4a5463"), Color("141923"), Vector4(0, 14, 0, 0), Color(1, 1, 1, 0.20))
	Steel.beam(on, place.position + Vector2(1, 33), place.position + Vector2(place.size.x - 1, 33), Steel.GLOW, 1.3)
	var room := Rect2(place.position + Vector2(14, 0), Vector2(place.size.x - 34, 32))
	var wide := Steel.chrome(on, room, words.to_upper(), head_tilted, 23, HORIZONTAL_ALIGNMENT_LEFT, Steel.GOLD)
	if extra != "":
		say(on, room.grow_individual(-wide - 12, 0, 0, 0), extra, label, 17, Color("dbe3ee"), HORIZONTAL_ALIGNMENT_RIGHT)
	return Rect2(place.position + Vector2(12, 42), place.size - Vector2(24, 52))


func box_strip(on: CanvasItem, place: Rect2) -> void:
	Steel.glass(on, place, Vector4(0, 14, 0, 14))


func plate(on: CanvasItem, place: Rect2, color := deep) -> void:
	Steel.plate(on, place, color.lightened(0.16), color.darkened(0.45))
	Steel.beam(on, Vector2(place.position.x, place.end.y - 1), Vector2(place.end.x, place.end.y - 1), Steel.GLOW, 1.2)


## He stands in blue light, with his team's emblem far behind him.
func portrait(on: CanvasItem, place: Rect2, club: Club) -> void:
	shade(on, place, Color("2f86f0"), Color("06173d"))
	var middle := place.position + place.size * Vector2(0.5, 0.45)
	for i in 14:
		var turn := TAU * i / 14.0 + 0.12
		var points := PackedVector2Array([middle])
		for side: float in [0.0, 0.2]:
			var way := Vector2.from_angle(turn + side)
			var far := minf((place.size.x / 2.0) / maxf(absf(way.x), 0.001), (place.size.y * (0.55 if way.y > 0.0 else 0.45)) / maxf(absf(way.y), 0.001))
			points.append(middle + way * far)
		on.draw_polygon(points, PackedColorArray([Color(0.6, 0.85, 1.0, 0.30), Color(0.6, 0.85, 1.0, 0.03), Color(0.6, 0.85, 1.0, 0.03)]))
	if club:
		var side := minf(place.size.x, place.size.y) * 0.84
		Emblem.draw(on, club, Rect2(middle - Vector2.ONE * side / 2.0, Vector2.ONE * side))
		on.draw_rect(place, Color(0.02, 0.10, 0.30, 0.45))
	on.draw_rect(place.grow(-0.5), Color(0.62, 0.78, 0.96, 0.7), false, 1.5)


func name_plate(on: CanvasItem, place: Rect2) -> void:
	Steel.plate(on, place, Color("39424f"), Color("0b0f17"), Vector4.ZERO, Color(0.62, 0.78, 0.96, 0.6))
	Steel.beam(on, place.position, Vector2(place.end.x, place.position.y), Steel.GLOW, 1.6)


## A red bar with the number beside it, or a red plate where there is no room for a bar.
func overall(on: CanvasItem, place: Rect2, value: int, size := 18) -> void:
	if place.size.x > place.size.y * 2.2:
		var number := size * 1.35
		var high := minf(place.size.y * 0.5, 13.0)
		Steel.bar(on, Rect2(place.position + Vector2(0, (place.size.y - high) / 2.0), Vector2(place.size.x - number - 4, high)), (value - 25.0) / 74.0, "red")
		say(on, place, str(value), head, size + 2, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
		return
	shade(on, place, Steel.RED, Steel.DARK_RED)
	shade(on, Rect2(place.position, place.size * Vector2(1, 0.45)), Color(1, 1, 1, 0.34), Color(1, 1, 1, 0.08))
	on.draw_rect(place.grow(-0.5), Color(1, 1, 1, 0.35), false, 1.0)
	say(on, place, str(value), head, size, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)


func row(on: CanvasItem, whole: Rect2, how: Dictionary) -> Color:
	var band_ := whole.grow_individual(0, 0, 0, -1)
	if how["at"]:
		shade(on, band_, Color("3f9cff") if how["focus"] else Color("2c74cf"), Color("0b3a9c"))
		shade(on, Rect2(band_.position, band_.size * Vector2(1, 0.45)), Color(1, 1, 1, 0.30), Color(1, 1, 1, 0.05))
		for y: float in [band_.position.y, band_.end.y]:
			on.draw_line(Vector2(band_.position.x, y), Vector2(band_.end.x, y), Color("9fe3ff"), 1.5)
		return Color.WHITE
	on.draw_rect(band_, Color(0.60, 0.72, 0.92, 0.055 if how["odd"] else 0.13))
	if how["over"]:
		on.draw_rect(band_, Color(Steel.GLOW, 0.22))
	if how["lit"]:
		on.draw_rect(band_, Color(Steel.GOLD, 0.20))
		on.draw_rect(Rect2(band_.position, Vector2(4, band_.size.y)), Steel.GOLD)
	return ink


func headings(on: CanvasItem, place: Rect2) -> void:
	shade(on, place, Color("46505f"), Color("1a202b"))
	on.draw_line(Vector2(place.position.x, place.end.y), place.end, Color(Steel.GLOW, 0.8), 1.2)


func poster(on: CanvasItem, size: Vector2, color: Color, hot: bool) -> void:
	shade(on, Rect2(Vector2.ZERO, size), color.lightened(0.24 if hot else 0.12), color.darkened(0.62))
	for i in 4:
		band(on, size, size.x * (0.34 + i * 0.17), size.x * 0.05, Color(0.62, 0.85, 1.0, 0.05 + i * 0.02), 0.42)
	shade(on, Rect2(0, 0, size.x, size.y * 0.4), Color(1, 1, 1, 0.14), Color(1, 1, 1, 0.0))


func poster_words(on: CanvasItem, size: Vector2, name: String, words: String, big: bool, hot: bool) -> void:
	var high := 104.0 if big else 62.0
	shade(on, Rect2(0, size.y - high - 40, size.x, 40), Color(0, 0, 0, 0), Color(0, 0, 0, 0.55))
	Steel.plate(on, Rect2(0, size.y - high, size.x, high), Color("2c74cf") if hot else Color("3a4350"), Color("0a2a72") if hot else Color("0b0f17"), Vector4.ZERO, Color(1, 1, 1, 0.0))
	Steel.beam(on, Vector2(0, size.y - high), Vector2(size.x, size.y - high), Steel.GLOW, 1.6)
	_poster_lines(on, size, name, words, big, Color.WHITE)
	on.draw_rect(Rect2(Vector2.ZERO, size).grow(-1.0), Color.WHITE if hot else Color(0.62, 0.78, 0.96, 0.45), false, 2.0 if hot else 1.3)


## How much the other club likes the offer: a blue meter in a steel frame.
func interest(on: CanvasItem, place: Rect2, share: float, words: String) -> void:
	var tab := Rect2(place.position, Vector2(place.size.x, 26))
	Steel.plate(on, tab, Steel.SILVER, Steel.DARK_SILVER, Vector4(10, 10, 0, 0), Color(0, 0, 0, 0.4))
	say(on, tab, "INTEREST LEVEL", head, 19, Color("10141b"), HORIZONTAL_ALIGNMENT_CENTER)
	var frame_ := Rect2(place.position + Vector2(0, 26), Vector2(place.size.x, place.size.y - 26))
	shade(on, frame_, Color("0d4a63"), Color("041a28"))
	on.draw_rect(frame_.grow(-0.5), Color("4fc4e8"), false, 1.5)
	var track := Rect2(frame_.position + Vector2(10, 10), Vector2(frame_.size.x - 20, 18))
	Steel.bar(on, track, share, "green" if share >= 0.51 else "blue")
	on.draw_rect(Rect2(track.get_center().x - 1, track.position.y - 4, 3, track.size.y + 8), Color.WHITE)
	say(on, Rect2(frame_.position + Vector2(8, 32), Vector2(frame_.size.x - 16, frame_.size.y - 34)), words, strong, 16, Steel.YELLOW, HORIZONTAL_ALIGNMENT_CENTER)


## The word is under the number where it fits, and beside a small ring.
func _in_ring(on: CanvasItem, at: Vector2, ring: float, value: String, word: String) -> void:
	if ring >= 38.0:
		say(on, Rect2(at - Vector2(ring, ring * 0.72), Vector2(ring * 2, ring * 1.1)), value, head, int(ring * 1.02), ink, HORIZONTAL_ALIGNMENT_CENTER)
		say(on, Rect2(at + Vector2(-ring, ring * 0.30), Vector2(ring * 2, 16)), word, label, 13, quiet, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		say(on, Rect2(at - Vector2.ONE * ring, Vector2.ONE * ring * 2), value, head, int(ring * 1.12), ink, HORIZONTAL_ALIGNMENT_CENTER)
		say(on, Rect2(at + Vector2(ring * 1.55, -12), Vector2(110, 24)), word, label, 18, quiet)


## A team among all teams: on steel, with its name on a darker strip.
func team_tile(on: CanvasItem, place: Rect2, club: Club, city: bool, lit := false) -> void:
	Steel.plate(on, place, Color("3f93f5") if lit else Color("3c4657"), Color("0a2f86") if lit else Color("0d121b"), Vector4(0, 12, 0, 12), Color("c4ecff") if lit else Color(0.62, 0.78, 0.96, 0.34))
	var foot := 46.0 if city else 28.0
	var side := minf(place.size.y - foot - 6, 88)
	on.draw_circle(place.position + Vector2(place.size.x / 2, 4 + side / 2), side * 0.62, Color(club.primary.lightened(0.25), 0.22), true, -1, true)
	Emblem.draw(on, club, Rect2(place.position + Vector2((place.size.x - side) / 2, 4), Vector2(side, side)))
	on.draw_rect(Rect2(place.position + Vector2(1, place.size.y - foot), Vector2(place.size.x - 13, foot - 1)), Color(0, 0, 0, 0.42))
	if city:
		say(on, Rect2(place.position + Vector2(4, place.size.y - 45), Vector2(place.size.x - 8, 20)), club.city, label, 16, Color("c6d2e2"), HORIZONTAL_ALIGNMENT_CENTER)
	say(on, Rect2(place.position + Vector2(4, place.size.y - 26), Vector2(place.size.x - 8, 23)), club.name.to_upper(), head, 19, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)


## The top of a page that comes before a franchise is open.
func top(on: CanvasItem, words: String) -> void:
	shade(on, Rect2(0, 0, 1280, 66), Color("3b4450"), Color("0c1017"))
	shade(on, Rect2(0, 0, 1280, 30), Color(1, 1, 1, 0.16), Color(1, 1, 1, 0.03))
	Steel.beam(on, Vector2(0, 67), Vector2(1280, 67), Steel.GLOW, 1.8)
	Steel.chrome(on, Rect2(176, 4, 900, 58), words.to_upper(), title, 36, HORIZONTAL_ALIGNMENT_LEFT, Steel.GOLD)


## The overall in a thick ring, and the ratings as yellow columns under it.
func wheel(on: CanvasItem, middle: Vector2, radius: float, man: Man, hidden := false) -> void:
	var room := Rect2(middle - Vector2(radius * 2.6, radius * 1.86), Vector2(radius * 5.2, radius * 3.72))
	var ring := radius * 0.50
	var at := Vector2(middle.x, room.position.y + ring * 1.18)
	var thick := ring * 0.34
	on.draw_circle(at, ring + thick * 0.72, Color(0.62, 0.78, 0.96, 0.45), true, -1, true)
	on.draw_circle(at, ring + thick * 0.62, Color("05080f"), true, -1, true)
	on.draw_arc(at, ring, 0, TAU, 96, Color(1, 1, 1, 0.10), thick, true)
	if hidden:
		_in_ring(on, at, ring, man.potential, "POTENTIAL")
	else:
		var end := -PI / 2.0 + TAU * man.overall / 99.0
		on.draw_arc(at, ring, -PI / 2.0, end, 96, Steel.RED, thick * 0.84, true)
		on.draw_arc(at, ring + thick * 0.18, -PI / 2.0, end, 96, Color(1, 1, 1, 0.30), thick * 0.22, true)
		_in_ring(on, at, ring, str(man.overall), "OVERALL")
	# A boy from abroad is measured against others of his age, and only a letter is known: the column stands as high as the letter.
	var young := man.boy() if hidden else 0
	var rows: Array = []
	for one: Array in Ballplayer.wheel(man):
		if hidden:
			var letter := Man.grade(one[1] + young)
			rows.append([one[0], 40.0 + ORDER.find(letter) * 5.5, letter])
		else:
			rows.append([one[0], float(one[1]), one[1]])
	Steel.columns(on, Rect2(room.position + Vector2(0, ring * 2.62), room.size - Vector2(0, ring * 2.62)), rows)


func button(on: Press, all: Rect2, hot: bool) -> void:
	match on.kind:
		"main":
			Steel.plate(on, all, Color("7cc4ff") if hot else Color("3f93f5"), Color("1250c4") if hot else Color("0a2f86"), Vector4(0, 9, 0, 9), Color.WHITE if hot else Color("8fd2ff"))
			Steel.chrome(on, all.grow_individual(-12, 0, -12, 0), on.title.to_upper(), head_tilted, 24 if all.size.y > 36 else 20, HORIZONTAL_ALIGNMENT_CENTER, Color.WHITE)
		"tile":
			var color := Color("3f93f5") if on.lit else (Color("5d6b7e") if hot else Color("3a4350"))
			Steel.plate(on, all, color, Color("0a2f86") if on.lit else Color("0d1119"), Vector4(0, 12, 0, 12), Color("9fe3ff") if on.lit or hot else Color(1, 1, 1, 0.24))
			var plate_ := Rect2(all.size.x / 2 - 18, 6, 36, 34)
			Steel.shade(on, Steel.outline(plate_, Vector4(9, 9, 9, 9)), Color("0a1c46") if on.lit else Color("05080f"), Color("04102c") if on.lit else Color("10151f"))
			Steel.line(on, Steel.outline(plate_, Vector4(9, 9, 9, 9)), Steel.GOLD if on.lit else Color(0.62, 0.78, 0.96, 0.6), 1.5)
			icon(on, on.icon_name, Rect2(all.size.x / 2 - 11, 12, 22, 22), Steel.GOLD if on.lit else Color.WHITE)
			say(on, Rect2(4, 43, all.size.x - 8, 22), on.title.to_upper(), head, 18, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		"tab":
			if on.lit:
				Steel.plate(on, all, Color("58abff"), Color("0c3ea6"), Vector4(0, 7, 0, 7), Color("c4ecff"))
			else:
				Steel.plate(on, all, Color.WHITE if hot else Steel.SILVER.darkened(0.06), Color("b9c4d2") if hot else Color("8d98a6"), Vector4(0, 7, 0, 7), Color(0, 0, 0, 0.45))
			say(on, all.grow_individual(-8, 0, -8, 0), on.title.to_upper(), head, 18, Color.WHITE if on.lit else Color("10141b"), HORIZONTAL_ALIGNMENT_CENTER)
		"round":
			var cut := all.size.x * 0.27
			Steel.plate(on, all, Color("58abff") if hot else Color("59626f"), Color("0c3ea6") if hot else Color("171b22"), Vector4(cut, cut, cut, cut), Color("c4ecff") if hot else Color(1, 1, 1, 0.4))
			icon(on, on.icon_name, Rect2(all.size / 2 - Vector2(10, 10), Vector2(20, 20)), Color.WHITE)
		"bare":
			if hot:
				shade(on, all, Color(Steel.GLOW, 0.34), Color(Steel.BLUE, 0.16))
				on.draw_line(Vector2(0, all.size.y - 1), Vector2(all.size.x, all.size.y - 1), Color("9fe3ff"), 1.3)
		"line":
			super(on, all, hot)
		_:
			Steel.plate(on, all, Color("6d7b8e") if hot else Color("4a5463"), Color("1b2230") if hot else Color("12161e"), Vector4(0, 8, 0, 8), Color("9fe3ff") if hot else Color(1, 1, 1, 0.26))
			say(on, all.grow_individual(-10, 0, -10, 0), on.title.to_upper(), head, 18, Color("7c8694") if on.disabled else Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	if on.has_focus() and on.kind in ["plain", "tab", "bare", "round"]:
		on.draw_rect(all.grow(-1), Color("9fe3ff"), false, 2)
