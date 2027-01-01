class_name Sheet
extends StyleBox
## The black, slightly see-through panel with a thin white line round it that everything lies on.

var top := Color.BLACK
var bottom := Color.BLACK
## A thick line along the left edge, such as in a team's color, or see-through for none.
var edge := Color.TRANSPARENT
var radius := 8.0
var rim := Color("e9edf2")


func _draw(canvas: RID, area: Rect2) -> void:
	var inside := area.grow(-1.0)
	var points := Gloss.outline(inside, 0.0, radius)
	Gloss._shade(canvas, points, inside, top, bottom)
	if edge.a > 0.0:
		RenderingServer.canvas_item_add_rect(canvas, Rect2(inside.position + Vector2(0, 7), Vector2(4, maxf(inside.size.y - 14, 0))), edge)
	points.append(points[0])
	RenderingServer.canvas_item_add_polyline(canvas, points, PackedColorArray([rim]), 1.6, true)
