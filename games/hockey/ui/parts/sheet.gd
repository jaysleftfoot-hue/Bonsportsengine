class_name Sheet
extends StyleBox
## The dark, slightly see-through sheet that panels and tables lie on: lit along the top edge, darker
## towards the bottom, with one corner cut off.

var top := Color.BLACK
var bottom := Color.BLACK
var light := Color.WHITE
var line := Color.TRANSPARENT
## The size of the cut corner at the bottom right.
var cut := 12.0
## A thick line along the left edge, such as in a team's color, or see-through for none.
var edge := Color.TRANSPARENT
## A short thick stripe at the top left, such as in a team's color, or see-through for none.
var accent := Color.TRANSPARENT
## A second, shorter one right after it.
var accent_end := Color.TRANSPARENT


func _draw(canvas: RID, area: Rect2) -> void:
	if UiKit.look.sheet(canvas, area, self):
		return
	var corner := minf(cut, minf(area.size.x, area.size.y))
	var points := PackedVector2Array([
		area.position, Vector2(area.end.x, area.position.y), Vector2(area.end.x, area.end.y - corner),
		Vector2(area.end.x - corner, area.end.y), Vector2(area.position.x, area.end.y)])
	var low := top.lerp(bottom, 1.0 - corner / maxf(area.size.y, 1.0))
	RenderingServer.canvas_item_add_polygon(canvas, points, PackedColorArray([top, top, low, bottom, bottom]))
	points.append(area.position)
	RenderingServer.canvas_item_add_polyline(canvas, points, PackedColorArray([line]), 1.0, true)
	RenderingServer.canvas_item_add_rect(canvas, Rect2(area.position, Vector2(area.size.x, 1)), light)
	if accent.a > 0.0:
		RenderingServer.canvas_item_add_rect(canvas, Rect2(area.position, Vector2(minf(46.0, area.size.x), 3)), accent)
		if accent_end.a > 0.0 and area.size.x > 72.0:
			RenderingServer.canvas_item_add_rect(canvas, Rect2(area.position + Vector2(50, 0), Vector2(18, 3)), accent_end)
	if edge.a > 0.0:
		RenderingServer.canvas_item_add_rect(canvas, Rect2(area.position, Vector2(3, area.size.y)), edge)
