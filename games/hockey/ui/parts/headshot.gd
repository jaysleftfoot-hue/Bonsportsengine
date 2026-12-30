class_name Headshot
extends Control
## A player's head and shoulders in a slanted frame in his team's colors, with his number and name on a plate
## under it, as on a broadcast. The frame is there at once; the picture comes in when it has been taken.

var player: Player
var team: Team
var _picture: Texture2D
var _shown := 1.0


static func make(parent: Node, new_player: Player, new_team: Team) -> Headshot:
	var shot := Headshot.new()
	shot.player = new_player
	shot.team = new_team
	shot.custom_minimum_size.x = 196
	shot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shot.size_flags_stretch_ratio = 0.62
	shot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shot.clip_contents = true
	parent.add_child(shot)
	if new_player:
		shot.tooltip_text = new_player.full_name()
		shot._picture = Portraits.ask(new_player, new_team, Portraits.Kind.BUST, shot._arrive)
	return shot


func has_picture() -> bool:
	return _picture != null


func _arrive(picture: Texture2D) -> void:
	_picture = picture
	_shown = 1.0
	if UiKit.motion and is_visible_in_tree():
		_shown = 0.0
		create_tween().tween_method(func(now: float) -> void:
			_shown = now
			queue_redraw(), 0.0, 1.0, 0.2)
	queue_redraw()


## The frame: as tall as there is room, never wider than a head and shoulders want.
func frame() -> Rect2:
	var tall := size.y - 20.0
	var wide := minf(size.x - 12.0, tall * 1.12)
	return Rect2((size.x - wide) / 2, 10.0, wide, tall)


func _draw() -> void:
	if player == null:
		return
	var area := frame()
	var plate := minf(30.0, area.size.y * 0.17)
	var face := Rect2(area.position, Vector2(area.size.x, area.size.y - plate))
	var color := Palette.deep_color(team.primary, team.secondary) if team else UiKit.RAISED
	var second := Color(team.secondary, 1.0) if team else UiKit.TEAM_SECOND
	if Palette.contrast(second, color) < 1.5:
		second = Palette.ink_on(color)
	# A shadow, the team's plate, and a stripe in its second color down the leading edge.
	draw_colored_polygon(_leaning(area.grow(3.0)), Color(0, 0, 0, 0.45))
	var back := _leaning(face)
	draw_polygon(back, PackedColorArray([color.lightened(0.16), color.lightened(0.16), color.darkened(0.35), color.darkened(0.35)]))
	Slashes.stroke(self, Rect2(face.position.x + face.size.x * 0.5, face.position.y, face.size.x * 0.22, face.size.y), Color(1, 1, 1, 0.06))
	if _picture:
		# The middle of the picture, as wide as the frame is for its height.
		var from := _picture.get_size()
		var part := minf(from.x, from.y * face.size.x / face.size.y)
		var uvs := PackedVector2Array()
		for point in back:
			uvs.append(Vector2(((from.x - part) / 2 + (point.x - face.position.x) / face.size.x * part) / from.x, (point.y - face.position.y) / face.size.y))
		draw_polygon(back, PackedColorArray([Color(1, 1, 1, _shown)]), uvs, _picture)
	else:
		var tall := face.size.y
		var middle := Vector2(face.get_center().x - tall * UiKit.SLANT * 0.1, face.position.y)
		draw_circle(middle + Vector2(0, tall * 0.42), tall * 0.2, Color(Color.WHITE if UiKit.is_light else UiKit.TEXT, 0.08), true, -1, true)
		draw_circle(middle + Vector2(0, tall * 1.05), tall * 0.42, Color(Color.WHITE if UiKit.is_light else UiKit.TEXT, 0.08), true, -1, true)
	# A captain's or an alternate's patch in the corner above the plate.
	var letter := Captains.letter(player, team)
	if letter != "":
		var across := clampf(roundf(face.size.y * 0.2), 18.0, 40.0)
		draw_texture_rect(Icons.patch(letter, team, int(across)), Rect2(roundf(face.end.x - face.size.y * UiKit.SLANT - across - 4), roundf(face.end.y - across - 6), across, across), false)
	# The plate with his number and name.
	var under := Rect2(area.position.x, face.end.y, area.size.x, plate)
	var lean := plate * UiKit.SLANT
	var shift := face.size.y * UiKit.SLANT
	var bar := PackedVector2Array([Vector2(under.position.x + lean, under.position.y), Vector2(under.end.x - shift, under.position.y), Vector2(under.end.x - shift - lean, under.end.y), Vector2(under.position.x, under.end.y)])
	draw_colored_polygon(bar, Color(UiKit.NIGHT if UiKit.is_light else UiKit.BACKGROUND, 0.92))
	draw_rect(Rect2(under.position.x + lean, under.position.y, under.size.x - shift - lean, 3), second)
	var letters := roundi(plate * 0.6)
	var number := "%d" % player.number
	var digits := UiKit.figure_fit(letters)
	var at := Vector2(under.position.x + lean + 8, under.position.y + 3 + (plate - 3 + UiKit.figure_font.get_ascent(letters) - UiKit.figure_font.get_descent(letters)) / 2)
	UiKit.draw_figure(self, at, number, digits, second if Palette.contrast(second, UiKit.NIGHT if UiKit.is_light else UiKit.BACKGROUND) >= 3.0 else Color.WHITE, true)
	var left := at.x + UiKit.figure_font.get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1, digits).x + 8
	var room := under.end.x - shift - lean - 8 - left
	var text := shown_name()
	# A theme with wider letters leaves out the initial before the name gets too small.
	if UiKit.look.id != MenuLook.DEFAULT and UiKit.head_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, mini(letters, 14)).x > room:
		text = player.last_name.to_upper()
	while letters > 11 and UiKit.head_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x > room:
		letters -= 1
	# A long name on a small plate: his number alone, not one letter and dots.
	if UiKit.look.id != MenuLook.DEFAULT and UiKit.head_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x > room * 1.3:
		return
	draw_string(UiKit.head_font, Vector2(left, at.y), TeamTile._fitted(text, UiKit.head_font, letters, room), HORIZONTAL_ALIGNMENT_LEFT, -1, letters, Color.WHITE)


## The name on the plate, in capitals like the names in the tables.
func shown_name() -> String:
	return ("%s. %s" % [player.first_name.left(1), player.last_name]).to_upper() if player else ""


## The area as a shape that leans forward like the plates and tabs.
static func _leaning(area: Rect2) -> PackedVector2Array:
	var lean := area.size.y * UiKit.SLANT
	return PackedVector2Array([Vector2(area.position.x + lean, area.position.y), Vector2(area.end.x, area.position.y), Vector2(area.end.x - lean, area.end.y), Vector2(area.position.x, area.end.y)])
