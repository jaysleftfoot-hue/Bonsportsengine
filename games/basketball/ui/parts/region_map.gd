class_name RegionMap
extends Control
## The country in a rounded white frame. For recruiting, a state is brighter where the school has a better name, and the ball
## in it is bigger where there is more talent. For a conference, the states of its schools are in its color.

signal chosen(state: String)

const LAND := Color("5b7687")
const EDGE := Color("0a121b")

var trail: BseRecruiting
var state := ""
## State -> color, for a map without recruiting.
var marked := {}
var _talent := {}
var _most := 1.0
var _hover := ""


static func make(parent: Node, least := Vector2(420, 280)) -> RegionMap:
	var map := RegionMap.new()
	map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map.custom_minimum_size = least
	parent.add_child(map)
	map.mouse_exited.connect(func() -> void:
		map._hover = ""
		map.queue_redraw())
	return map


func show_trail(new_trail: BseRecruiting, picked: String) -> void:
	trail = new_trail
	state = picked
	_talent.clear()
	_most = 1.0
	for one in trail.races:
		_talent[one.region] = float(_talent.get(one.region, 0.0)) + pow(one.stars, 2.0)
	for key: String in _talent:
		_most = maxf(_most, _talent[key])
	queue_redraw()


func _area() -> Rect2:
	return BseStateMap.fit(Rect2(Vector2.ZERO, size).grow(-10))


func _color(key: String) -> Color:
	var color := LAND
	if trail:
		color = Color("26343f").lerp(Color("4f8df0"), clampf(trail.road(trail.host.user(), key) * 0.0125, 0.0, 1.0))
	elif marked.has(key):
		color = marked[key]
	return color.lightened(0.15) if key == _hover else color


func _draw() -> void:
	draw_colored_polygon(Gloss.outline(Rect2(Vector2.ONE, size - Vector2(2, 2)), 0.0, 16.0), Color("151f2b"))
	var area := _area()
	BseStateMap.draw(self, area, _color, EDGE)
	if trail:
		_draw_names(area)
	var frame := Gloss.outline(Rect2(Vector2.ONE, size - Vector2(2, 2)), 0.0, 16.0)
	frame.append(frame[0])
	draw_polyline(frame, Color("e9edf2"), 2.4, true)


func _draw_names(area: Rect2) -> void:
	var font := UiKit.bold_font
	for key: String in trail.regions + [state]:
		for piece: PackedVector2Array in BseStateMap.pieces(key):
			var line := PackedVector2Array()
			for point in piece:
				line.append(area.position + point * area.size.x)
			line.append(line[0])
			draw_polyline(line, Color.WHITE if key == state else UiKit.VALUE, 2.6, true)
	for key: String in BseStates.ALL:
		var at := area.position + BseStateMap.letters(key) * area.size.x
		var beside := BseStateMap.BESIDE.has(key)
		var letters := 12 if beside else 13
		var wide := 1.5 + 6.5 * sqrt(float(_talent.get(key, 0.0)) / _most)
		if _talent.has(key):
			draw_circle(at + (Vector2(-20, 0) if beside else Vector2(0, 11)), wide + 1.0, Color.BLACK, true, -1, true)
			draw_circle(at + (Vector2(-20, 0) if beside else Vector2(0, 11)), wide, Color("f07a24"), true, -1, true)
		draw_string_outline(font, at + Vector2(-16, 4), key, HORIZONTAL_ALIGNMENT_CENTER, 32, letters, 4, Color(0, 0, 0, 0.8))
		draw_string(font, at + Vector2(-16, 4), key, HORIZONTAL_ALIGNMENT_CENTER, 32, letters, UiKit.VALUE if key in trail.regions else Color.WHITE)


func _get_tooltip(at: Vector2) -> String:
	var key := BseStateMap.find((at - _area().position) / _area().size.x)
	return "%s: %s" % [BseStates.full(key), BseRecruiting.road_name(trail.road(trail.host.user(), key))] if key != "" and trail else ""


func _gui_input(event: InputEvent) -> void:
	if trail == null or not event is InputEventMouse:
		return
	var key := BseStateMap.find((event.position - _area().position) / _area().size.x)
	if key != _hover:
		_hover = key
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if key != "" else Control.CURSOR_ARROW
		queue_redraw()
	if key != "" and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		chosen.emit(key)
		accept_event()
