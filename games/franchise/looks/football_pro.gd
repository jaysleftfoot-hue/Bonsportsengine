extends Look
## Pro football: dark glass over a stadium, wide heavy letters and white chosen rows.

var KIND := 2


func dress() -> void:
	head = _wide(840, 118)
	head_tilted = _wide(860, 108, 0.16)
	label = _wide(660, 88)
	body = _wide(500, 92)
	strong = _wide(700, 100)
	box = Color(0.027, 0.037, 0.058, 0.86)
	box_top = Color(0.012, 0.016, 0.026, 0.95)
	stripe = Color(1, 1, 1, 0.045)


func wear(first: Color, other: Color) -> void:
	super(first, other)
	chosen = Color("eef1f4")
	chosen_ink = Color("0a0d12")


func backdrop() -> Array:
	var first := main
	if shine(first) < 0.012:
		first = first.lerp(Color("39424f"), 0.6)
	return [preload("res://ui/backdrop.gdshader"), KIND, deep if deep.get_luminance() > 0.03 else first, second]


func frame(on: Canvas) -> void:
	Football.frame(on)


func home(on: Canvas) -> void:
	Football.home(on)


func panel(on: CanvasItem, place: Rect2, title := "", extra := "") -> Rect2:
	on.draw_rect(place, box)
	on.draw_rect(Rect2(place.position, Vector2(place.size.x, 1)), Color(1, 1, 1, 0.16))
	if title == "":
		return place.grow(-14)
	on.draw_rect(Rect2(place.position + Vector2(14, 12), Vector2(4, 16)), mark)
	say(on, Rect2(place.position + Vector2(27, 6), Vector2(place.size.x - 40, 28)), title, strong, 17, ink)
	if extra != "":
		say(on, Rect2(place.position + Vector2(27, 6), Vector2(place.size.x - 41, 28)), extra, label, 14, quiet, HORIZONTAL_ALIGNMENT_RIGHT)
	return Rect2(place.position + Vector2(14, 42), place.size - Vector2(28, 54))


func box_strip(on: CanvasItem, place: Rect2) -> void:
	on.draw_rect(place, box)
	on.draw_rect(Rect2(place.position, Vector2(place.size.x, 1)), Color(1, 1, 1, 0.16))
