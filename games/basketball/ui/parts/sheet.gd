class_name Sheet
extends StyleBox
## The black, slightly see-through panel with a thin steel edge that everything lies on.

var top := Color.BLACK
var bottom := Color.BLACK
## A thick line along the left edge, such as in a team's color, or see-through for none.
var edge := Color.TRANSPARENT
var radius := 8.0


func _draw(canvas: RID, area: Rect2) -> void:
	Gloss._metal(canvas, Gloss.outline(area, 0.0, radius), area)
	var inside := area.grow(-2.0)
	var points := Gloss.outline(inside, 0.0, radius - 2.0)
	Gloss._shade(canvas, points, inside, Color(top, 1.0), Color(bottom, 1.0))
	# A dark line inside the steel, and a soft shine across the top.
	var ring := points.duplicate()
	ring.append(points[0])
	RenderingServer.canvas_item_add_polyline(canvas, ring, PackedColorArray([Color(0, 0, 0, 0.8)]), 1.0, true)
	var shine := Rect2(inside.position + Vector2(5, 1), Vector2(maxf(inside.size.x - 10, 0), minf(30.0, inside.size.y * 0.4)))
	RenderingServer.canvas_item_add_polygon(canvas, PackedVector2Array([shine.position, Vector2(shine.end.x, shine.position.y), shine.end, Vector2(shine.position.x, shine.end.y)]),
		PackedColorArray([Color(1, 1, 1, 0.11), Color(1, 1, 1, 0.11), Color(1, 1, 1, 0.02), Color(1, 1, 1, 0.02)]))
	if edge.a > 0.0:
		RenderingServer.canvas_item_add_rect(canvas, Rect2(inside.position + Vector2(0, 5), Vector2(4, inside.size.y - 10)), edge)
