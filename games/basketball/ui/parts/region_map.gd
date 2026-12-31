class_name RegionMap
extends Control
## The states as bubbles about where they are: bigger for more talent, brighter where the school has a better name.

signal chosen(state: String)

## The small ones in the east make room for each other.
const MOVED := {"AK": Vector2(0.04, 0.93), "HI": Vector2(0.13, 0.97), "DC": Vector2(0.90, 0.60), "DE": Vector2(0.95, 0.53), "VA": Vector2(0.835, 0.535), "NC": Vector2(0.825, 0.645), "SC": Vector2(0.80, 0.735), "GA": Vector2(0.745, 0.755), "MD": Vector2(0.885, 0.505), "NJ": Vector2(0.93, 0.44), "CT": Vector2(0.93, 0.35), "RI": Vector2(0.985, 0.37), "MA": Vector2(0.96, 0.27), "NH": Vector2(0.945, 0.17), "VT": Vector2(0.885, 0.13), "ME": Vector2(0.985, 0.08), "NY": Vector2(0.87, 0.28), "PA": Vector2(0.85, 0.39)}

var trail: BseRecruiting
var state := ""
var _talent := {}
var _most := 1.0


static func make(parent: Node) -> RegionMap:
	var map := RegionMap.new()
	map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map.custom_minimum_size = Vector2(420, 280)
	parent.add_child(map)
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


func _spot(key: String) -> Vector2:
	var at: Vector2 = MOVED.get(key, Vector2.INF)
	if at == Vector2.INF:
		var row: Array = BseStates.ALL[key]
		at = Vector2((row[2] + 125.0) / 56.0, (49.5 - row[1]) / 23.5)
	return Vector2(26, 22) + at * (size - Vector2(52, 44))


func _draw() -> void:
	if trail == null:
		return
	var me := trail.host.user()
	var font := get_theme_default_font()
	for key: String in BseStates.ALL:
		var at := _spot(key)
		var wide := 10.0 + 15.0 * sqrt(float(_talent.get(key, 0.0)) / _most)
		if key == state:
			draw_circle(at, wide + 4.0, UiKit.TEXT, true, -1.0, true)
		elif key in trail.regions:
			draw_circle(at, wide + 3.0, UiKit.GOOD, true, -1.0, true)
		draw_circle(at, wide, UiKit.RAISED.lerp(UiKit.TEAM_MARK, clampf(trail.road(me, key) * 0.0115, 0.0, 1.0)), true, -1.0, true)
		draw_string_outline(font, at + Vector2(-16, 5), key, HORIZONTAL_ALIGNMENT_CENTER, 32, 13, 4, Color(0, 0, 0, 0.7))
		draw_string(font, at + Vector2(-16, 5), key, HORIZONTAL_ALIGNMENT_CENTER, 32, 13, Color.WHITE)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for key: String in BseStates.ALL:
			if _spot(key).distance_to(event.position) < 24.0:
				chosen.emit(key)
				accept_event()
				return
