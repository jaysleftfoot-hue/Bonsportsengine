extends Look
## Pro baseball: pale plaster, brush strokes, dark boxes and rows in the team's color, tiles along the bottom.


func dress() -> void:
	narrow = true
	capitals = 0.70
	head = load("res://fonts/BarlowCondensed-Bold.ttf")
	head_tilted = load("res://fonts/BarlowCondensed-BoldItalic.ttf")
	label = load("res://fonts/BarlowCondensed-SemiBold.ttf")
	body = load("res://fonts/Barlow-Medium.ttf")
	strong = load("res://fonts/Barlow-Bold.ttf")


func backdrop() -> Array:
	var first := main
	if shine(first) < 0.012:
		first = first.lerp(Color("39424f"), 0.6)
	return [preload("res://ui/backdrop.gdshader"), 0, first, second]


func frame(on: Canvas) -> void:
	Baseball.frame(on)


func home(on: Canvas) -> void:
	Baseball.home(on)


func panel(on: CanvasItem, place: Rect2, title := "", extra := "") -> Rect2:
	on.draw_rect(place, box)
	if title == "":
		return place.grow(-12)
	on.draw_rect(Rect2(place.position, Vector2(place.size.x, 32)), box_top)
	on.draw_rect(Rect2(place.position, Vector2(6, 32)), deep)
	say(on, Rect2(place.position + Vector2(18, 0), Vector2(place.size.x - 32, 32)), title.to_upper(), head, 21, ink)
	if extra != "":
		say(on, Rect2(place.position + Vector2(18, 0), Vector2(place.size.x - 32, 32)), extra, label, 17, quiet, HORIZONTAL_ALIGNMENT_RIGHT)
	return Rect2(place.position + Vector2(12, 40), place.size - Vector2(24, 50))


func overall(on: CanvasItem, place: Rect2, value: int, size := 18) -> void:
	on.draw_rect(place, rating_color(value))
	say(on, place, str(value), head, size, Color("0a0d12"), HORIZONTAL_ALIGNMENT_CENTER)


func row(on: CanvasItem, whole: Rect2, how: Dictionary) -> Color:
	if how["at"]:
		on.draw_rect(whole.grow_individual(0, 0, 0, -1), chosen)
		if how["focus"]:
			on.draw_rect(whole.grow_individual(-1, -1, -1, -2), Color.WHITE, false, 2)
		return chosen_ink
	return super(on, whole, how)


func headings(on: CanvasItem, place: Rect2) -> void:
	on.draw_rect(place, box_top.lerp(Color.BLACK, 0.2))
