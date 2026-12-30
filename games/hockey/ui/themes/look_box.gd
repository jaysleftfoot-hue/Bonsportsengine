class_name LookBox
extends StyleBox
## A box in a shape that the engine's own box can't have, for the menu themes: corners cut off, bites out of
## the corners like a ticket, or an end like a lightning bolt.

enum Shape { SQUARE, CHAMFER, TICKET, BOLT }

var shape := Shape.SQUARE
var fill := Color.BLACK
## The color at the bottom. The same as `fill` unless it is set.
var fill_low := Color.TRANSPARENT
var edge := Color.TRANSPARENT
var edge_width := 1.0
## A second, thinner line this far inside the first, or 0 for none.
var inner := 0.0
## How big the cut corners, the bites or the teeth of the bolt are.
var cut := 8.0
## A solid strip along the bottom, and one down the left side.
var lip := Color.TRANSPARENT
var lip_height := 2.0
var side := Color.TRANSPARENT
var side_width := 4.0
## A solid shadow that falls this far down and to the right.
var shadow := Color.TRANSPARENT
var shadow_by := Vector2(3, 3)


static func make(new_shape: Shape, color: Color, size := 8.0, line := Color.TRANSPARENT, width := 1.0) -> LookBox:
	var box := LookBox.new()
	box.shape = new_shape
	box.fill = color
	box.cut = size
	box.edge = line
	box.edge_width = width
	return box


func margins(across: float, down: float) -> LookBox:
	content_margin_left = across
	content_margin_right = across
	content_margin_top = down
	content_margin_bottom = down
	return self


## The corners of the shape, clockwise.
static func outline(kind: Shape, area: Rect2, size: float) -> PackedVector2Array:
	var a := area.position
	var b := area.end
	var c := minf(size, minf(area.size.x, area.size.y) * 0.5)
	if minf(area.size.x, area.size.y) < 8.0:
		# Too small for a shape.
		return PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)])
	match kind:
		Shape.CHAMFER:
			return PackedVector2Array([a, Vector2(b.x - c, a.y), Vector2(b.x, a.y + c), b, Vector2(a.x + c, b.y), Vector2(a.x, b.y - c)])
		Shape.TICKET:
			var points := PackedVector2Array()
			for corner: Array in [[a, 0.5], [Vector2(b.x, a.y), 1.0], [b, 1.5], [Vector2(a.x, b.y), 0.0]]:
				for step in 5:
					points.append(corner[0] + Vector2.from_angle(PI * (corner[1] - step * 0.125)) * c)
			return points
		Shape.BOLT:
			var middle := a.y + area.size.y * 0.5
			return PackedVector2Array([Vector2(a.x + c * 0.7, a.y), Vector2(b.x, a.y), Vector2(b.x - c * 0.7, middle - 1), Vector2(b.x - c * 0.1, middle - 1),
				Vector2(b.x - c * 1.2, b.y), Vector2(a.x, b.y), Vector2(a.x + c * 0.7, middle + 1), Vector2(a.x + c * 0.1, middle + 1)])
	return PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)])


func _draw(canvas: RID, area: Rect2) -> void:
	if area.size.x < 2.0 or area.size.y < 2.0:
		return
	var points := outline(shape, area, cut)
	if shadow.a > 0.0:
		var under := PackedVector2Array()
		for point in points:
			under.append(point + shadow_by)
		RenderingServer.canvas_item_add_polygon(canvas, under, PackedColorArray([shadow]))
	if fill.a > 0.0:
		var colors := PackedColorArray([fill])
		if fill_low.a > 0.0:
			colors.clear()
			for point in points:
				colors.append(fill.lerp(fill_low, (point.y - area.position.y) / area.size.y))
		RenderingServer.canvas_item_add_polygon(canvas, points, colors)
	var c := minf(cut, minf(area.size.x, area.size.y) * 0.5) if shape != Shape.SQUARE else 0.0
	if lip.a > 0.0:
		RenderingServer.canvas_item_add_rect(canvas, Rect2(area.position.x + c, area.end.y - lip_height, area.size.x - c * (1.0 if shape == Shape.CHAMFER else 2.0), lip_height), lip)
	if side.a > 0.0:
		RenderingServer.canvas_item_add_rect(canvas, Rect2(area.position.x, area.position.y + (c if shape == Shape.TICKET else 0.0), side_width, area.size.y - c * (2.0 if shape == Shape.TICKET else 1.0)), side)
	if edge.a > 0.0:
		_line(canvas, outline(shape, area.grow(-edge_width / 2), cut), edge_width)
		if inner > 0.0:
			_line(canvas, outline(shape, area.grow(-inner), cut), 1.0)


func _line(canvas: RID, points: PackedVector2Array, width: float) -> void:
	points.append(points[0])
	RenderingServer.canvas_item_add_polyline(canvas, points, PackedColorArray([edge]), width, true)
