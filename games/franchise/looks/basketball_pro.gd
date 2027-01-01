extends Look
## Pro basketball: a dark hall over a court, round corners and leaning capitals.

const KIND := 4


func dress() -> void:
	fronts = true
	head = _wide(800, 92, 0.0, "Saira")
	head_tilted = _wide(850, 88, 0.0, "SairaItalic")
	label = _wide(550, 88, 0.0, "Saira")
	body = _wide(500, 94, 0.0, "Saira")
	strong = _wide(700, 92, 0.0, "Saira")
	box = Color(0.040, 0.041, 0.050, 0.93)
	box_top = Color(0.016, 0.016, 0.020, 1)
	stripe = Color(1, 1, 1, 0.05)


func backdrop() -> Array:
	var first := main
	if shine(first) < 0.012:
		first = first.lerp(Color("39424f"), 0.6)
	return [preload("res://ui/backdrop.gdshader"), KIND, deep if deep.get_luminance() > 0.03 else first, second]


func frame(on: Canvas) -> void:
	Basketball.frame(on)


func home(on: Canvas) -> void:
	Basketball.home(on)


func panel(on: CanvasItem, place: Rect2, title := "", extra := "") -> Rect2:
	fill(on, place, box)
	if title == "":
		return place.grow(-14)
	slab(on, Rect2(place.position + Vector2(10, 12), Vector2(11, 17)), mark, 0.3)
	var used := say(on, Rect2(place.position + Vector2(28, 6), Vector2(place.size.x - 40, 29)), title.to_upper(), head_tilted, 18, ink)
	if extra != "":
		say(on, Rect2(place.position + Vector2(40 + used, 6), Vector2(place.size.x - 54 - used, 29)), extra, label, 14, quiet, HORIZONTAL_ALIGNMENT_RIGHT)
	return Rect2(place.position + Vector2(14, 42), place.size - Vector2(28, 54))


func box_strip(on: CanvasItem, place: Rect2) -> void:
	fill(on, place, box)


func overall(on: CanvasItem, place: Rect2, value: int, size := 18) -> void:
	fill(on, place, rating_color(value), 4)
	say(on, place, str(value), strong, size, Color("0a0d12"), HORIZONTAL_ALIGNMENT_CENTER)


## The page you are on has a line in the team's color under it.
func button(on: Press, all: Rect2, hot: bool) -> void:
	match on.kind:
		"main":
			var color := mark.lightened(0.16) if hot else mark
			fill(on, all, color, 5)
			say(on, all.grow_individual(-12, 0, -12, 0), on.title.to_upper(), head_tilted, 18 if all.size.y < 50 else 21, ink_on(color), HORIZONTAL_ALIGNMENT_CENTER)
		"tab":
			if on.lit or hot:
				fill(on, all, Color(mark, 0.20) if on.lit else Color(1, 1, 1, 0.10), 4)
			elif all.size.y < 50:
				fill(on, all, Color(0.05, 0.05, 0.06, 0.85), 4)
			if on.lit:
				on.draw_rect(Rect2(0, all.size.y - 3, all.size.x, 3), mark)
			say(on, all.grow_individual(-6, 0, -6, 0), on.title, head_tilted if all.size.y >= 50 else strong, 18 if all.size.y >= 50 else 15, Color.WHITE if on.lit or hot else Color("b9bec7"), HORIZONTAL_ALIGNMENT_CENTER)
		"plain", "line":
			fill(on, all, Color("41464f") if hot else Color("2a2d34"), 5)
			say(on, all.grow_individual(-8, 0, -8, 0), on.title, strong, 15, Color("7c838d") if on.disabled else Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		_:
			super(on, all, hot)
			return
	if on.has_focus():
		on.draw_rect(all.grow(-1), Color.WHITE, false, 2)


## A dark plate with the team's light coming from one side.
func poster(on: CanvasItem, size: Vector2, color: Color, hot: bool) -> void:
	shade(on, Rect2(Vector2.ZERO, size), Color("0b0b10"), color.lightened(0.22 if hot else 0.10), true)
	band(on, size, size.x * 0.40, size.x * 0.22, Color(light_enough(color, 2.4), 0.16), -0.34)
	band(on, size, size.x * 0.72, size.x * 0.03, Color(light_enough(color, 2.4), 0.35), -0.34)


func poster_words(on: CanvasItem, size: Vector2, title: String, words: String, big: bool, hot: bool) -> void:
	shade(on, Rect2(0, size.y - (170 if big else 96), size.x, 170 if big else 96), Color(0, 0, 0, 0), Color(0, 0, 0, 0.94))
	_poster_lines(on, size, title, words, big, Color.WHITE)
	on.draw_rect(Rect2(0, size.y - 4, size.x if hot else size.x * 0.22, 4), mark)
	if hot:
		on.draw_rect(Rect2(Vector2.ZERO, size).grow(-1), mark, false, 2.0)
