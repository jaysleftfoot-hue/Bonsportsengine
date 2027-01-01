class_name ConferenceMark
extends Control
## The mark of a conference: its letters on a shield in its color, or the picture a mod brings ("conference_<id>.png" with the logos).

var league: League
var id := ""


static func make(parent: Node, new_league: League, new_id: String, wide: float) -> ConferenceMark:
	var mark := ConferenceMark.new()
	mark.league = new_league
	mark.id = new_id
	mark.custom_minimum_size = Vector2(wide, wide * 0.72)
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(mark)
	return mark


## Its own color when the league file has one, or one that always belongs to these letters.
static func color_of(new_league: League, new_id: String) -> Color:
	var entry := new_league.conference(new_id)
	if entry.has("color"):
		return Color(str(entry["color"]))
	return Color.from_hsv((absi(hash(new_id + "mark")) % 24) / 24.0, 0.78, 0.72)


func _draw() -> void:
	paint(self, Rect2(Vector2.ZERO, size), league, id)


static func paint(on: CanvasItem, area: Rect2, new_league: League, new_id: String, much := 1.0) -> void:
	var own := BseMods.picture(LeagueLoader.in_use, "conference_" + new_id)
	if own:
		on.draw_texture_rect(own, area, false, Color(1, 1, 1, much))
		return
	var color := color_of(new_league, new_id)
	var kind := absi(hash(new_id)) % 3
	for step in 3:
		var inside := area.grow(-area.size.y * [0.0, 0.035, 0.075][step])
		on.draw_colored_polygon(_shape(inside, kind), Color([Color.WHITE, color.darkened(0.55), color][step], much))
	var top := area.grow(-area.size.y * 0.075)
	for part in Geometry2D.intersect_polygons(_shape(top, kind), PackedVector2Array([top.position, Vector2(top.end.x, top.position.y), Vector2(top.end.x, top.position.y + top.size.y * 0.42), Vector2(top.position.x, top.position.y + top.size.y * 0.52)])):
		on.draw_colored_polygon(part, Color(1, 1, 1, 0.16 * much))
	var font := UiKit.title_font
	var letters := int(area.size.y * 0.5)
	while letters > 8 and font.get_string_size(new_id, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x > area.size.x * 0.74:
		letters -= 1
	var line := area.position.y + area.size.y * (0.5 if kind != 1 else 0.44) + letters * 0.34
	on.draw_string_outline(font, Vector2(area.position.x, line), new_id, HORIZONTAL_ALIGNMENT_CENTER, area.size.x, letters, maxi(int(letters * 0.2), 2), Color(color.darkened(0.7), much))
	on.draw_string(font, Vector2(area.position.x, line), new_id, HORIZONTAL_ALIGNMENT_CENTER, area.size.x, letters, Color(1, 1, 1, much))


static func _shape(area: Rect2, kind: int) -> PackedVector2Array:
	var points := PackedVector2Array()
	match kind:
		0:
			for i in 40:
				points.append(area.get_center() + Vector2.from_angle(TAU * i / 40) * area.size / 2)
		1:
			for corner: Vector2 in [Vector2(0.06, 0.04), Vector2(0.5, 0.12), Vector2(0.94, 0.04), Vector2(0.97, 0.5), Vector2(0.8, 0.8), Vector2(0.5, 1.0), Vector2(0.2, 0.8), Vector2(0.03, 0.5)]:
				points.append(area.position + corner * area.size)
		_:
			for corner: Vector2 in [Vector2(0.18, 0.1), Vector2(1.0, 0.1), Vector2(0.82, 0.9), Vector2(0.0, 0.9)]:
				points.append(area.position + corner * area.size)
	return points
