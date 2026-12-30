class_name Gloss
extends StyleBox
## A shiny plate like the menus of 2000s console games: lighter on top with a hard edge across the middle, in a steel frame.

var color := Color.BLACK
## Sideways lean per unit of height, or 0 for a plate that stands straight with round corners.
var slant := 0.0
var radius := 5.0
## How thick the steel frame is, or 0 for none.
var steel := 1.5
## How strong the shine is.
var shine := 0.30
## Steel caps at both ends, for the big menu bars.
var caps := 0.0


static func make(new_color: Color, side: float, top := side, new_slant := 0.0, new_steel := 1.5) -> Gloss:
	var result := Gloss.new()
	result.color = new_color
	result.slant = new_slant
	result.steel = new_steel
	result.content_margin_left = side
	result.content_margin_right = side
	result.content_margin_top = top
	result.content_margin_bottom = top
	return result


func _draw(canvas: RID, area: Rect2) -> void:
	paint(canvas, area, color, slant, radius, steel, shine, caps)


static func paint(canvas: RID, area: Rect2, fill: Color, lean: float, round_by: float, frame: float, shining := 0.30, ends := 0.0) -> void:
	if area.size.x < 4.0 or area.size.y < 4.0:
		return
	var whole := area
	if frame > 0.0:
		_metal(canvas, outline(area, lean, round_by), area)
		whole = area.grow(-frame)
	if ends > 0.0:
		whole = whole.grow_individual(-ends, 0, -ends, 0)
	var points := outline(whole, lean, maxf(round_by - frame, 0.0))
	_shade(canvas, points, whole, fill.lightened(0.10), fill.darkened(0.35))
	if shining > 0.0:
		var half := Rect2(whole.position, Vector2(whole.size.x, whole.size.y * 0.46))
		for part in Geometry2D.intersect_polygons(points, PackedVector2Array([half.position, Vector2(half.end.x, half.position.y), half.end, Vector2(half.position.x, half.end.y)])):
			_shade(canvas, part, half, Color(1, 1, 1, shining * fill.a), Color(1, 1, 1, shining * 0.35 * fill.a))


## The shape of a plate, clockwise from the top left.
static func outline(area: Rect2, lean: float, round_by: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	if lean != 0.0:
		var shift := minf(area.size.y * lean, area.size.x * 0.5)
		return PackedVector2Array([area.position + Vector2(shift, 0), Vector2(area.end.x, area.position.y), area.end - Vector2(shift, 0), Vector2(area.position.x, area.end.y)])
	var bend := minf(round_by, minf(area.size.x, area.size.y) / 2)
	if bend < 0.5:
		return PackedVector2Array([area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)])
	var middles: Array[Vector2] = [area.position + Vector2(bend, bend), Vector2(area.end.x - bend, area.position.y + bend), area.end - Vector2(bend, bend), Vector2(area.position.x + bend, area.end.y - bend)]
	for corner in 4:
		for step in 5:
			points.append(middles[corner] + Vector2.from_angle(PI + PI / 2 * (corner + step / 4.0)) * bend)
	return points


static func _shade(canvas: RID, points: PackedVector2Array, area: Rect2, top: Color, bottom: Color) -> void:
	var colors := PackedColorArray()
	for point in points:
		colors.append(top.lerp(bottom, clampf((point.y - area.position.y) / maxf(area.size.y, 1.0), 0.0, 1.0)))
	RenderingServer.canvas_item_add_polygon(canvas, points, colors)


## Bevelled steel: bright on top, dark in the middle and a little light again at the bottom.
static func _metal(canvas: RID, points: PackedVector2Array, area: Rect2) -> void:
	_shade(canvas, points, area, Color("d9dee5"), Color("4a515b"))
	var closed := points.duplicate()
	closed.append(points[0])
	var colors := PackedColorArray()
	for point in closed:
		colors.append(Color("c3c9d1").lerp(Color("5c636e"), (point.y - area.position.y) / maxf(area.size.y, 1.0)))
	RenderingServer.canvas_item_add_polyline(canvas, closed, colors, 1.0, true)


## A slanted strip of brushed steel, for the ends of bands.
static func swoosh(on: CanvasItem, area: Rect2, lean := UiKit.SLANT) -> void:
	var canvas := on.get_canvas_item()
	var points := outline(area, lean, 0.0)
	_shade(canvas, points, area, Color("f3f5f8"), Color("767e89"))
	var low := Rect2(area.position + Vector2(0, area.size.y * 0.5), Vector2(area.size.x, area.size.y * 0.5))
	for part in Geometry2D.intersect_polygons(points, PackedVector2Array([low.position, Vector2(low.end.x, low.position.y), low.end, Vector2(low.position.x, low.end.y)])):
		_shade(canvas, part, low, Color("6b727d"), Color("b9c0c9"))
