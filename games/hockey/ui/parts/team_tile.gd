class_name TeamTile
extends Button
## A team to choose on the start screen: its crest, name and overall. The chosen one is filled with its color.

var team: Team
var is_chosen := false:
	set(on):
		is_chosen = on
		queue_redraw()


static func make(parent: Node, new_team: Team, action: Callable) -> TeamTile:
	var tile := TeamTile.new()
	tile.team = new_team
	tile.custom_minimum_size = Vector2(150, 62)
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tile.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tile.accessibility_name = "%s, %d overall" % [new_team.full_name(), new_team.overall()]
	tile.tooltip_text = new_team.full_name()
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		tile.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	tile.pressed.connect(action)
	parent.add_child(tile)
	parent.remove_meta("name_sizes")
	return tile


func _draw() -> void:
	var color := Palette.deep_color(team.primary, team.secondary)
	var far := UiKit.NIGHT.lerp(color, 0.75 if is_chosen else (0.35 if is_hovered() else 0.08))
	var near := color if is_chosen else UiKit.NIGHT.lerp(color, 0.7 if is_hovered() else 0.42)
	draw_primitive(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]), PackedColorArray([Color(near, 0.95), Color(far, 0.92), Color(far, 0.92), Color(near, 0.95)]), PackedVector2Array())
	draw_rect(Rect2(0, 0, size.x, 1), Color(1, 1, 1, 0.2))
	# A smaller crest and number on narrow tiles, so the names keep their room.
	var narrow := size.x < 210.0
	var across := minf(size.y - 14, 36.0 if narrow else 64.0)
	draw_texture_rect(UiKit.team_picture(team, int(across)), Rect2(10, (size.y - across) / 2, across, across), false)
	var left := across + 18
	var room := name_room()
	var middle := size.y / 2
	var quiet := 0.8 if UiKit.look.id == MenuLook.DEFAULT else 0.95
	if team.level != "":
		middle -= 9
		var level_colors := {"contender": UiKit.on_night(UiKit.GOOD), "middle": Color(1, 1, 1, quiet), "needs_help": UiKit.on_night(UiKit.WARNING), "dumpster_fire": UiKit.on_night(UiKit.BAD)}
		draw_string(UiKit.label_font, Vector2(left, middle + 32), _fitted(level_text(), UiKit.label_font, _small(level_text(), room + 30), room + 30), HORIZONTAL_ALIGNMENT_LEFT, -1, _small(level_text(), room + 30), level_colors[team.level])
	draw_string(UiKit.label_font, Vector2(left, middle - 6), _fitted(team.city.to_upper(), UiKit.label_font, _small(team.city.to_upper(), room), room), HORIZONTAL_ALIGNMENT_LEFT, -1, _small(team.city.to_upper(), room), Color(1, 1, 1, quiet))
	var letters := _name_size(room)
	draw_string(UiKit.head_font, Vector2(left, middle + 16), _fitted(shown_name(), UiKit.head_font, letters, room), HORIZONTAL_ALIGNMENT_LEFT, -1, letters, Color.WHITE)
	var overall := team.overall()
	var digits := UiKit.figure_fit(UiKit.HEADING - 3 if narrow else UiKit.HEADING - 1)
	UiKit.draw_figure(self, Vector2(size.x - 10 - UiKit.figure_font.get_string_size(str(overall), HORIZONTAL_ALIGNMENT_LEFT, -1, digits).x, middle + 8), str(overall), digits, UiKit.on_night(UiKit.rating_color(overall)), true)
	UiKit.look.frame(self, Rect2(Vector2.ZERO, size), "tile")
	if is_chosen:
		draw_rect(Rect2(Vector2(1, 1), size - Vector2(2, 2)), Color.WHITE if UiKit.is_light else UiKit.TEXT, false, 2.0)


## The team's name as the tile writes it: in capitals, like the names in the tables.
func shown_name() -> String:
	return team.name.to_upper()


func level_text() -> String:
	return str(TeamLevels.TITLES[team.level]).to_upper() if team.level != "" else ""


## The room for the name, between the crest and the overall.
func name_room() -> float:
	var narrow := size.x < 210.0
	return size.x - (minf(size.y - 14, 36.0 if narrow else 64.0) + 18) - (42 if narrow else 58)


## The biggest letters in which the names of all the tiles beside this one fit, so that they are all the same size.
## Worked out once for each width.
func _name_size(room: float) -> int:
	var sizes: Dictionary = get_parent().get_meta("name_sizes", {})
	if not sizes.has(room):
		var letters := UiKit.HEADING
		for tile in get_parent().get_children():
			while tile is TeamTile and letters > (UiKit.SMALL if UiKit.look.id == MenuLook.DEFAULT else UiKit.TINY - 1) and UiKit.head_font.get_string_size((tile as TeamTile).shown_name(), HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x > room:
				letters -= 1
		sizes[room] = letters
		get_parent().set_meta("name_sizes", sizes)
	return sizes[room]


## The size for a small line. A theme with wider letters may take it a little down, so that the words stay whole.
static func _small(text: String, room: float) -> int:
	var letters := UiKit.TINY
	while UiKit.look.id != MenuLook.DEFAULT and letters > UiKit.TINY - 2 and UiKit.label_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x > room:
		letters -= 1
	return letters


## The text, or as much of it as fits with dots at the end.
static func _fitted(text: String, font: Font, letters: int, room: float) -> String:
	if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x <= room:
		return text
	while text.length() > 1 and font.get_string_size(text + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x > room:
		text = text.left(-1)
	return text.strip_edges() + "…"
