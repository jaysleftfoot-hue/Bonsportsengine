class_name Emblem
extends RefCounted
## Every club's badge: its letters on one of a few shapes, in its two colors. Drawn, so it is sharp at every size.


static func letters(club: Club) -> String:
	var words := club.city.replace("Saint ", "St ").split(" ")
	if club.city.begins_with("Saint") or words.size() == 1:
		return words[-1].left(1)
	return words[0].left(1) + words[1].left(1)


static func draw(on: CanvasItem, club: Club, place: Rect2, sport := Look.worn().sport) -> void:
	if club == null:
		return
	var size := minf(place.size.x, place.size.y)
	var own := Mods.logo(club)
	if own:
		var fits := own.get_size() * size / maxf(own.get_width(), own.get_height())
		on.draw_texture_rect(own, Rect2(place.get_center() - fits / 2.0, fits), false)
		return
	var middle := place.get_center()
	var main := club.primary
	var second := club.secondary
	var shapes := _shape(club.badge, sport)
	var edge := Color("f4f3ee") if Look.contrast(main, Color("15171b")) < 2.2 or second.get_luminance() < 0.2 else second
	for layer: Array in [[1.0, edge], [0.90, main if edge == second else second], [0.82, main]]:
		var points := PackedVector2Array()
		for p in shapes:
			points.append(middle + p * size * 0.5 * float(layer[0]))
		on.draw_colored_polygon(points, layer[1])
		points.append(points[0])
		on.draw_polyline(points, layer[1], maxf(size * 0.01, 0.6), true)
	if sport == Sport.BASEBALL and club.badge in [0, 3]:
		# Stitches, as on a ball.
		for side: float in [-1.0, 1.0]:
			on.draw_arc(middle + Vector2(side * size * 0.52, 0), size * 0.255, (PI if side > 0 else 0.0) - 0.85, (PI if side > 0 else 0.0) + 0.85, 14, Color(edge, 0.85), size * 0.02, true)
	elif sport == Sport.BASKETBALL and club.badge in [0, 3]:
		# The seams of a ball.
		for side: float in [-1.0, 1.0]:
			on.draw_arc(middle + Vector2(side * size * 0.52, 0), size * 0.30, PI / 2.0 + (0.0 if side > 0 else PI) + 0.42, PI / 2.0 + (0.0 if side > 0 else PI) + PI - 0.42, 16, Color(edge, 0.5), size * 0.018, true)
		on.draw_line(middle - Vector2(size * 0.40, 0), middle + Vector2(size * 0.40, 0), Color(edge, 0.5), size * 0.018, true)
	var words := letters(club)
	var font: Font = Look.worn().crest if Look.worn().crest else Look.worn().head_tilted if club.badge % 2 == 0 else Look.worn().head
	var tall := size * (0.62 if words.length() == 1 else 0.44) * (1.12 if sport == Sport.BASEBALL else 0.86)
	var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(tall)).x
	var at := middle + Vector2(-wide / 2.0 - size * 0.005, tall * 0.35)
	var paper := second if Look.contrast(second, main) > 2.6 else Color("f4f3ee")
	on.draw_string_outline(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(tall), maxi(1, roundi(size * 0.07)), main.darkened(0.55) if Look.contrast(paper, main.darkened(0.55)) > 2.0 else Color.WHITE)
	on.draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(tall), paper)


## Corners from -1 to 1.
static func _shape(kind: int, sport: String) -> PackedVector2Array:
	var points := PackedVector2Array()
	match kind:
		0:
			for i in 40:
				points.append(Vector2.RIGHT.rotated(i * TAU / 40.0) * (Vector2(1, 1) if sport != Sport.FOOTBALL else Vector2(1.0, 0.74)))
		1:
			points = [Vector2(0, -1), Vector2(0.92, -0.74), Vector2(0.86, 0.22), Vector2(0.5, 0.72), Vector2(0, 1), Vector2(-0.5, 0.72), Vector2(-0.86, 0.22), Vector2(-0.92, -0.74)]
		2:
			points = [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)] if sport == Sport.BASEBALL else [Vector2(-0.70, -0.82), Vector2(1.0, -0.82), Vector2(0.70, 0.82), Vector2(-1.0, 0.82)]
		3:
			for i in 8:
				points.append(Vector2.RIGHT.rotated((i + 0.5) * TAU / 8.0))
		4:
			points = [Vector2(-0.88, -0.86), Vector2(0.88, -0.86), Vector2(0.88, 0.25), Vector2(0, 0.98), Vector2(-0.88, 0.25)]
		_:
			for i in 6:
				points.append(Vector2.UP.rotated(i * TAU / 6.0))
	return points
