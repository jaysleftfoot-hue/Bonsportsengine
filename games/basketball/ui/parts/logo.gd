class_name Logo
extends RefCounted
## The game's own mark: white letters stacked on a slant, with a ball and red letters under them.


## About 150 wide and 88 tall at a zoom of 1.
static func draw(on: CanvasItem, at: Vector2, zoom := 1.0) -> void:
	on.draw_set_transform_matrix(Transform2D(Vector2(zoom, 0), Vector2(-0.20 * zoom, zoom), at + Vector2(17 * zoom, 0)))
	var parts := [["BONSPORTS", Vector2(8, 13), 14, Color("f0322c"), 6], ["COLLEGE", Vector2(2, 34), 28, Color("ffffff"), 9], ["HOOPS", Vector2(2, 59), 33, Color("ffffff"), 9], ["GM", Vector2(48, 86), 34, Color("e4231d"), 11]]
	for step in 2:
		if step == 1:
			_ball(on, Vector2(30, 73), 12.5)
		else:
			on.draw_circle(Vector2(30, 73), 16.5, Color.BLACK, true, -1, true)
		for part: Array in parts:
			var letters: int = part[2]
			if step == 0:
				on.draw_string_outline(UiKit.title_font, part[1], part[0], HORIZONTAL_ALIGNMENT_LEFT, -1, letters, part[4], Color("05070b"))
			else:
				on.draw_string(UiKit.title_font, part[1], part[0], HORIZONTAL_ALIGNMENT_LEFT, -1, letters, part[3])
	on.draw_set_transform_matrix(Transform2D.IDENTITY)


static func _ball(on: CanvasItem, at: Vector2, radius: float) -> void:
	on.draw_circle(at, radius, Color("f07a24"), true, -1, true)
	on.draw_circle(at + Vector2(-0.25, -0.3) * radius, radius * 0.55, Color(1, 0.75, 0.45, 0.35), true, -1, true)
	var ink := Color("2a1206")
	on.draw_line(at - Vector2(radius, 0), at + Vector2(radius, 0), ink, 1.6, true)
	on.draw_line(at - Vector2(0, radius), at + Vector2(0, radius), ink, 1.6, true)
	for side: float in [-1.0, 1.0]:
		on.draw_arc(at + Vector2(side * radius * 1.35, 0), radius * 0.95, PI / 2 + side * PI / 2 - 0.82, PI / 2 + side * PI / 2 + 0.82, 14, ink, 1.6, true)
