class_name DraftShow
extends Node3D
## The draft on a stage, like on television: Commissioner Bon reads the pick at his desk, next to the BonsterCup, and the player
## walks out in his new jersey and greets the fans. Bon and the walk were recorded in the franchise games (stage/bon.scn and
## stage/walk.res), so that he is the same man in every sport.

signal over

const SPEAKS := 1.1 ## When Commissioner Bon looks up from his card,
const NAMED := 3.5 ## says the name,
const ENTERS := 3.8 ## and the player starts to walk. All as it was recorded.
const BON := Vector3(2.5, 0, -0.27)
const CUP := Vector3(-2.75, 0.74, -3.35)
const SCREEN := Vector2i(1152, 576)
const DARK := Color("0b0d12")
const SETTINGS := "user://settings.cfg"
const HOST := preload("res://stage/bon.scn")

var league: League
## The user's own picks that were just made, shown first. Like Draft.chosen.
var own: Array[Dictionary] = []
## The colors and fonts of the menus, for the buttons.
var theme: Theme
## For films and pictures: nobody has to press anything.
var hands_free := false
var ready_to_show := false
## [pick, team, player]
var row: Array = []
var clock := 0.0

var _camera := Camera3D.new()
var _sheet := Control.new()
var _wall := SubViewport.new()
var _paper := Control.new()
var _prints := JerseyPrints.new()
var _guest: DraftGuest
var _bon: Node3D
var _moves: AnimationPlayer
var _jacket: ShaderMaterial
## His picture on the big screen.
var _portrait: Texture2D
var _shown := false
var _arrives := DraftGuest.arrives()
var _rims: Array[SpotLight3D] = []
var _strips: Array[StandardMaterial3D] = []
var _busy := false
var _cover := 1.0
var _shuts := false
var _place := ""
var _more: Button
var _skip: Button


## Whether the draft can be watched in 3D. The user's choice, for a settings screen: read is_on() and call set_on().
static func is_on() -> bool:
	var file := ConfigFile.new()
	return file.load(SETTINGS) != OK or bool(file.get_value("draft", "in_3d", true))


static func set_on(on: bool) -> void:
	var file := ConfigFile.new()
	# Keeps any other settings stored in the same file.
	file.load(SETTINGS)
	file.set_value("draft", "in_3d", on)
	file.save(SETTINGS)


static func make(from: League, picks: Array[Dictionary] = []) -> DraftShow:
	var made := DraftShow.new()
	made.league = from
	made.own = picks.duplicate()
	return made


func _ready() -> void:
	add_child(_prints)
	_build()
	_bon = HOST.instantiate()
	add_child(_bon)
	_bon.position = BON
	_moves = _bon.get_node("Moves")
	_moves.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_moves.play("show")
	var cloth := _bon.get_node("Skeleton/Jacket") as MeshInstance3D
	for surface in cloth.get_surface_override_material_count():
		var found := cloth.get_surface_override_material(surface) as ShaderMaterial
		if found and found.get_shader_parameter("tie") != null:
			_jacket = found
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_sheet.theme = theme
	_sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.draw.connect(_words)
	layer.add_child(_sheet)
	var top := _bar(Control.PRESET_TOP_RIGHT)
	UiKit.button(top, "Back to the draft", leave)
	var low := _bar(Control.PRESET_BOTTOM_RIGHT)
	_skip = UiKit.button(low, "My next pick", _skip_on)
	_more = UiKit.main_button(low, "Next pick", go_on)
	go_on()


## A row of buttons in a corner.
func _bar(corner: Control.LayoutPreset) -> HBoxContainer:
	var made := UiKit.row(_sheet, 8)
	made.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	made.grow_vertical = Control.GROW_DIRECTION_BEGIN if corner == Control.PRESET_BOTTOM_RIGHT else Control.GROW_DIRECTION_END
	made.set_anchors_and_offsets_preset(corner, Control.PRESET_MODE_MINSIZE, 20)
	return made


## The next one to show, [pick, team, player], or nothing when it is over or the user's turn.
func _next() -> Array:
	var draft := league.draft
	if own.is_empty():
		var before := draft.chosen.size()
		draft.run(league, false, 1)
		if draft.chosen.size() == before:
			return []
		own.append(draft.chosen[-1])
	var found: Dictionary = own.pop_front()
	return [int(found["number"]), league.team_by_id(found["team"]), league.player_by_id(int(found["player_id"]))]


## Whether the user has another turn in this draft.
static func has_pick_left(from: League) -> bool:
	return from.draft.order.slice(from.draft.current).any(func(pick: DraftPick) -> bool: return pick.owner == from.user_team)


func _build() -> void:
	var air := WorldEnvironment.new()
	var made := Environment.new()
	made.background_mode = Environment.BG_COLOR
	made.background_color = Color("05060a")
	made.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	made.ambient_light_color = Color("8b97ad")
	made.ambient_light_energy = 0.5
	made.tonemap_mode = Environment.TONE_MAPPER_AGX
	made.glow_enabled = true
	made.glow_intensity = 0.25
	made.glow_bloom = 0.0
	made.glow_hdr_threshold = 1.25
	made.ssr_enabled = true
	made.ssr_max_steps = 40
	air.environment = made
	add_child(air)
	_camera.near = 0.1
	_camera.far = 80.0
	add_child(_camera)
	_camera.current = true

	var floor_paint := _coat(Color("1a1e27"), 0.22)
	var black := _coat(DARK, 0.75)
	var metal := _coat(Color("353b47"), 0.35, 0.7)
	_box(Vector3(22, 0.6, 9), Vector3(0, -0.3, -0.6), floor_paint)
	_box(Vector3(60, 0.2, 30), Vector3(0, -1.1, 12), black)
	_box(Vector3(40, 12, 0.3), Vector3(0, 5, -5.4), black)
	# The edge of the stage glows in the color of the team.
	_glow(Vector3(22, 0.07, 0.03), Vector3(0, -0.06, 3.92))

	# The big screen in its frame, and a slim one on either side.
	_wall.size = SCREEN
	_wall.disable_3d = true
	_wall.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_wall)
	_paper.size = SCREEN
	_wall.add_child(_paper)
	_paper.draw.connect(_poster)
	_box(Vector3(8.3, 4.3, 0.2), Vector3(0.9, 2.75, -4.3), metal)
	var shows := StandardMaterial3D.new()
	shows.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shows.albedo_texture = _wall.get_texture()
	var big := QuadMesh.new()
	big.size = Vector2(8.0, 4.0)
	_mesh(big, Vector3(0.9, 2.75, -4.19), shows)
	for x: float in [-4.3, 6.1]:
		_box(Vector3(0.9, 4.3, 0.2), Vector3(x, 2.75, -4.3), metal)
		_glow(Vector3(0.10, 3.9, 0.04), Vector3(x - 0.22, 2.75, -4.19))
		_glow(Vector3(0.10, 3.9, 0.04), Vector3(x + 0.22, 2.75, -4.19))
	# The wall he waits behind, and its twin.
	for side: float in [-1.0, 1.0]:
		_box(Vector3(3.6, 5.4, 0.25), Vector3(side * 8.1, 2.4, -0.6), black)
		_glow(Vector3(0.06, 5.2, 0.05), Vector3(side * 6.32, 2.4, -0.45))
		_box(Vector3(3.2, 4.6, 0.04), Vector3(side * 8.1, 2.5, -0.45), _coat(Color("151922"), 0.5))

	# The desk with the microphone, out of his way.
	var wood := _coat(Color("20242e"), 0.35)
	_box(Vector3(0.95, 1.05, 0.5), Vector3(2.5, 0.525, 0.3), wood)
	_box(Vector3(1.10, 0.05, 0.62), Vector3(2.5, 1.07, 0.3), metal)
	_glow(Vector3(0.95, 0.03, 0.02), Vector3(2.5, 0.16, 0.56))
	_letters("%d DRAFT" % league.draft.year, 0.17, Vector3(2.5, 0.68, 0.556), Color(0.92, 0.94, 0.97))
	_letters("BON SPORTS", 0.10, Vector3(2.5, 0.46, 0.556), Color(0.70, 0.75, 0.83))
	_rod(Vector3(2.5, 1.09, 0.2), Vector3(2.5, 1.36, 0.06), 0.008, metal)
	_rod(Vector3(2.5, 1.35, 0.065), Vector3(2.5, 1.43, 0.02), 0.02, black)

	# A faceoff circle in the floor, so that nobody takes this for another sport.
	var ring := TorusMesh.new()
	ring.inner_radius = 1.46
	ring.outer_radius = 1.52
	ring.rings = 72
	_mesh(ring, Vector3(0, -0.026, 1.1), _coat(Color("a3202b"), 0.3))
	for x: float in [-3.3, 4.9]:
		_box(Vector3(0.16, 0.01, 8.0), Vector3(x, 0.001, -0.1), _coat(Color("1d4f9e"), 0.3))
	# The BonsterCup on its pedestal.
	_box(Vector3(0.62, 0.72, 0.62), CUP - Vector3(0, 0.36, 0), black)
	_box(Vector3(0.68, 0.03, 0.68), CUP - Vector3(0, 0.015, 0), metal)
	_glow(Vector3(0.64, 0.025, 0.02), CUP + Vector3(0, -0.62, 0.315))
	var cup := BonCup.make(2, {"title": CupDesk.cup_name(league)})
	add_child(cup)
	cup.position = CUP
	cup.rotation.y = PI
	_lamp(CUP + Vector3(-1.2, 3.4, 4.0), CUP + Vector3(0, 0.45, 0), Color("fff6e8"), 2.6, 14.0, false)

	# Heads and shoulders of the fans in front, only as shadows.
	var fan := SurfaceTool.new()
	var head := SphereMesh.new()
	head.radius = 0.105
	head.height = 0.26
	head.radial_segments = 14
	head.rings = 8
	var body := CapsuleMesh.new()
	body.radius = 0.16
	body.height = 0.56
	body.radial_segments = 12
	body.rings = 5
	fan.append_from(head, 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.34, 0)))
	fan.append_from(body, 0, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0, 0.02, 0)))
	var fans := MultiMesh.new()
	fans.transform_format = MultiMesh.TRANSFORM_3D
	fans.mesh = fan.commit()
	var luck := RandomNumberGenerator.new()
	luck.seed = 5
	var seats: Array[Transform3D] = []
	for line in 4:
		for i in 26:
			if luck.randf() < 0.93:
				seats.append(Transform3D(Basis(Vector3.UP, luck.randf_range(-0.3, 0.3)).scaled(Vector3.ONE * luck.randf_range(0.93, 1.07)), Vector3((i - 12.5) * 0.66 + (line % 2) * 0.33 + luck.randf_range(-0.06, 0.06), 0.06 + line * 0.07 + luck.randf_range(-0.05, 0.05), 6.0 + line * 0.95)))
	fans.instance_count = seats.size()
	for i in seats.size():
		fans.set_instance_transform(i, seats[i])
	var crowd := MultiMeshInstance3D.new()
	crowd.multimesh = fans
	crowd.material_override = _coat(Color("0c0e14"), 0.9)
	add_child(crowd)

	# A warm light from the front, a soft one from the other side, and two behind him in the color of the team.
	_lamp(Vector3(-3.2, 5.2, 7.5), Vector3(0, 1.1, 0.6), Color("fff1de"), 3.6, 34.0, true)
	_lamp(Vector3(4.2, 3.6, 7.0), Vector3(0, 1.2, 0.8), Color("cfdcff"), 1.5, 34.0, false)
	_lamp(Vector3(-4.0, 5.6, 2.8), Vector3(-3.4, 0.9, -2.0), Color("fff1de"), 4.0, 40.0, false)
	# One for the man at the desk.
	_lamp(Vector3(0.6, 4.2, 5.4), Vector3(2.5, 1.35, -0.2), Color("fff1de"), 3.0, 17.0, true)
	for x: float in [-3.4, 3.4]:
		_rims.append(_lamp(Vector3(x, 4.6, -3.4), Vector3(0, 1.2, 1.1), Color.WHITE, 2.6, 30.0, false))
	# And the wall behind the screen in that color.
	for x: float in [-6.6, 0.9, 8.4]:
		_rims.append(_lamp(Vector3(x, 6.4, -2.2), Vector3(x, 2.2, -5.3), Color.WHITE, 5.0, 46.0, false))


func _glow(size: Vector3, at: Vector3) -> void:
	var paint := _coat(Color.WHITE, 0.5, 0.0, 1.6)
	_strips.append(paint)
	_box(size, at, paint)


func _lamp(at: Vector3, to: Vector3, color: Color, strong: float, wide: float, shadow: bool) -> SpotLight3D:
	var made := SpotLight3D.new()
	add_child(made)
	made.look_at_from_position(at, to)
	made.light_color = color
	made.light_energy = strong
	made.spot_range = 20.0
	made.spot_angle = wide
	made.spot_attenuation = 0.6
	made.shadow_enabled = shadow
	made.shadow_blur = 1.5
	return made


static func _coat(color: Color, rough := 0.6, metal := 0.0, glow := 0.0) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.albedo_color = color
	made.roughness = rough
	made.metallic = metal
	if glow > 0.0:
		made.emission_enabled = true
		made.emission = color
		made.emission_energy_multiplier = glow
	return made


func _mesh(shape: Mesh, at: Vector3, material: Material) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.mesh = shape
	made.position = at
	made.material_override = material
	add_child(made)
	return made


func _box(size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	return _mesh(shape, at, material)


## A round bar between two points.
func _rod(from: Vector3, to: Vector3, radius: float, material: Material) -> void:
	var shape := CylinderMesh.new()
	shape.top_radius = radius
	shape.bottom_radius = radius
	shape.height = from.distance_to(to)
	shape.radial_segments = 16
	shape.rings = 1
	_mesh(shape, (from + to) / 2.0, material).basis = Basis(Quaternion(Vector3.UP, (to - from).normalized()))


func _letters(text: String, high: float, at: Vector3, color: Color) -> void:
	var made := Label3D.new()
	made.text = text
	made.font = UiKit.head_font
	made.font_size = 128
	made.outline_size = 0
	made.pixel_size = high / 128.0
	made.position = at
	made.modulate = color
	made.shaded = true
	made.double_sided = false
	made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	add_child(made)


## The next pick, or the end.
func go_on() -> void:
	if _busy:
		return
	_busy = true
	var found := _next()
	if found.is_empty():
		leave()
		return
	_name_buttons()
	# Behind the curtain: he gets dressed, and everything is drawn once before anybody looks.
	_shuts = true
	_portrait = null
	while _cover < 1.0:
		_cover = move_toward(_cover, 1.0, get_process_delta_time() * 3.2)
		_sheet.queue_redraw()
		await get_tree().process_frame
	_shuts = false
	row = found
	clock = 0.0
	_sheet.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	if _guest:
		_guest.queue_free()
	_guest = DraftGuest.new()
	add_child(_guest)
	_guest.come(row[2], row[1], _prints)
	_portrait = Portraits.ask(row[2], row[1], Portraits.Kind.HALF, _got_portrait)
	_tie(row[1])
	var shine := Steel.bright(row[1])
	for paint in _strips:
		paint.albedo_color = shine
		paint.emission = shine
	for lamp in _rims:
		lamp.light_color = shine.lerp(Color.WHITE, 0.35)
	_place = Positions.words(row[2])
	_show(false)
	# At his mark and at the start, so that nothing has to be made ready later.
	for time: float in [_arrives, 0.0]:
		_guest.show_at(time)
		_moves.seek(time, true)
		_camera.fov = 30.0
		_camera.look_at_from_position(Vector3(0.6, 1.5, 6.2), Vector3(0, 1.2, 1.1))
		for i in 3:
			await get_tree().process_frame
	_film()
	ready_to_show = true
	_busy = false


## His tie is in the color of the team, as long as it can be told from the shirt.
func _tie(team: Team) -> void:
	if _jacket == null:
		return
	var main := team.primary
	var line := team.secondary
	if main.get_luminance() > 0.5:
		main = team.secondary if team.secondary.get_luminance() < 0.5 else main.darkened(0.55)
		line = team.primary
	_jacket.set_shader_parameter("tie", main)
	_jacket.set_shader_parameter("tie_stripe", line)


func _got_portrait(picture: Texture2D) -> void:
	_portrait = picture
	if _shown:
		_show(true)


func _name_buttons() -> void:
	var draft := league.draft
	var mine := draft.on_the_clock() != null and draft.on_the_clock().owner == league.user_team
	_more.text = "Continue" if draft.is_done() else ("Make your pick" if mine else "Next pick")
	_skip.text = "My next pick" if has_pick_left(league) else "Sim the rest"
	_skip.visible = not draft.is_done() and not mine


## Nobody has to watch the others pick.
func _skip_on() -> void:
	if _busy:
		return
	league.draft.run(league)
	leave()


func _process(delta: float) -> void:
	if row.is_empty() or _busy:
		return
	var step := minf(delta, 0.05)
	clock += step
	_cover = move_toward(_cover, 0.0, step * 1.9)
	if clock > NAMED and not _shown:
		_show(true)
	_guest.show_at(clock)
	_moves.seek(DraftGuest.folded(clock), true)
	_film()
	_sheet.queue_redraw()
	if hands_free and clock > _arrives + 5.2:
		go_on()


## Four cameras: the commissioner, the whole stage, along with the player as he walks, and close on his mark.
func _film() -> void:
	if clock < NAMED + 0.25:
		var near := smoothstep(0.0, NAMED, clock)
		_camera.fov = 29.0 - 3.0 * near
		_camera.look_at_from_position(Vector3(1.30, 1.55, 3.2), Vector3(2.30, 1.30, -0.25))
		return
	var tall: float = float((row[2] as Player).looks["height"]) / 100.0
	if clock < ENTERS + 1.5:
		_camera.fov = 36.0
		_camera.look_at_from_position(Vector3(-0.6, 1.9, 11.4 - (clock - NAMED) * 0.22), Vector3(-0.2, 1.75, -2.0))
	elif clock < _arrives - 0.5:
		var at := _guest.spot(clock)
		_camera.fov = 27.0
		_camera.look_at_from_position(Vector3(at.x * 0.55 + 1.3, 1.45, 5.0), at + Vector3(0.12, tall * 0.42, 0))
	else:
		var since := clock - _arrives + 0.5
		_camera.fov = 23.5 - 3.0 * smoothstep(0.0, 6.0, since)
		_camera.look_at_from_position(Vector3(0.55, 1.50, 5.0), Vector3(-0.22, tall * 0.74, 1.1))


## The big screen: first only who picks, then also whom.
func _show(named: bool) -> void:
	_shown = named
	_paper.queue_redraw()
	_wall.render_target_update_mode = SubViewport.UPDATE_ONCE


func _poster() -> void:
	if row.is_empty():
		return
	var team: Team = row[1]
	var player: Player = row[2]
	var size := Vector2(SCREEN)
	var color := Steel.dark_enough(team.primary, 5.0)
	var shine := Steel.bright(team)
	Steel.fade(_paper, Rect2(Vector2.ZERO, size), color.lightened(0.12), color.darkened(0.72))
	# Rays from behind the emblem.
	var from := Vector2(256, 300) if _shown else size / 2.0
	for i in 18:
		var turn := TAU * i / 18.0 + 0.1
		_paper.draw_polygon(PackedVector2Array([from, from + Vector2.from_angle(turn) * 1100.0, from + Vector2.from_angle(turn + 0.17) * 1100.0]), PackedColorArray([Color(shine, 0.34), Color(shine, 0.0), Color(shine, 0.0)]))
	for i in 4:
		var x := size.x * (0.66 + i * 0.10)
		_paper.draw_colored_polygon(PackedVector2Array([Vector2(x + 259, 0), Vector2(x + 284, 0), Vector2(x + 25, size.y), Vector2(x, size.y)]), Color(shine, 0.10 + i * 0.05))
	if _shown and _portrait:
		var wide := 440.0
		_paper.draw_texture_rect(_portrait, Rect2(36, 502 - wide * _portrait.get_height() / _portrait.get_width() + 90, wide, wide * _portrait.get_height() / _portrait.get_width()), false)
	Steel.fade(_paper, Rect2(0, 0, size.x, 70), Color("3c4451"), Color("0d1016"))
	Steel.fade(_paper, Rect2(0, 506, size.x, 70), Color("232933"), Color("07090d"))
	_paper.draw_rect(Rect2(0, 70, size.x, 4), shine)
	_paper.draw_rect(Rect2(0, 502, size.x, 4), shine)
	var font := UiKit.title_font
	Steel.chrome(_paper, Rect2(36, 0, 700, 70), "THE %d BON SPORTS DRAFT" % league.draft.year, font, 46)
	Steel.chrome(_paper, Rect2(736, 0, 380, 70), "PICK %d" % row[0], font, 56, HORIZONTAL_ALIGNMENT_RIGHT, Steel.GOLD)
	if not _shown:
		Steel.emblem(_paper, team, Rect2(size.x / 2.0 - 200, 88, 400, 400))
		Steel.chrome(_paper, Rect2(36, 506, size.x - 72, 70), team.full_name().to_upper(), font, 56, HORIZONTAL_ALIGNMENT_CENTER)
		return
	Steel.chrome(_paper, Rect2(500, 150, 600, 60), player.first_name.to_upper(), font, 58)
	Steel.chrome(_paper, Rect2(500, 206, 600, 110), player.last_name.to_upper(), font, 112)
	Steel.say(_paper, Rect2(500, 322, 600, 44), _place.to_upper(), UiKit.head_font, 38, Steel.GOLD)
	Steel.emblem(_paper, team, Rect2(500, 378, 116, 116))
	Steel.chrome(_paper, Rect2(500, 506, size.x - 536, 70), team.full_name().to_upper(), font, 52)


## The words over the picture. They are laid out for 1280 x 720 and grow with the window.
func _words() -> void:
	var size := _sheet.size
	if row.is_empty():
		_sheet.draw_rect(Rect2(Vector2.ZERO, size), DARK)
		return
	_sheet.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * size.y / 720.0)
	_lower_third(_sheet, row[1], row[2])
	_profile(_sheet, row[1], row[2])
	if _cover > 0.0:
		_sheet.draw_set_transform(Vector2.ZERO, 0.0, size / Vector2(1280, 720))
		_curtain(_sheet, row[1])


static func _in(from: float, long: float, at: float) -> float:
	return 1.0 - pow(1.0 - clampf((at - from) / long, 0.0, 1.0), 3.0)


## Who picks, then whom: a steel emblem, a glass plate with the name, and two leaning strips.
func _lower_third(to: Control, team: Team, player: Player) -> void:
	var shine := Steel.bright(team)
	var color := Steel.dark_enough(team.primary, 4.6)
	var named := clock > NAMED
	var font := UiKit.title_font
	# The glass runs out from behind the emblem.
	var wide := 760.0 * _in(0.55, 0.5, clock)
	if wide > 60.0:
		var glass := Rect2(150, 572, wide, 72)
		Steel.lean(to, glass, Color(0.07, 0.09, 0.14, 0.96), Color(0.01, 0.015, 0.03, 0.98), 0.35)
		Steel.beam(to, Vector2(160, 645), Vector2(150 + wide - 26, 645), shine, 2.0)
		var room := Rect2(206, 574, maxf(wide - 92.0, 1.0), 68)
		if wide > 700.0:
			if named:
				var come := _in(NAMED, 0.45, clock)
				Steel.chrome(to, Rect2(room.position + Vector2((1.0 - come) * 90.0, 0), room.size), player.full_name().to_upper(), font, 60, HORIZONTAL_ALIGNMENT_LEFT, Color(Steel.SILVER, come))
				Steel.sweep(to, glass.grow_individual(-26, 0, -26, 0), (clock - NAMED) / 0.9, 0.55)
				Steel.sweep(to, glass.grow_individual(-26, 0, -26, 0), fmod(maxf(clock - _arrives, 0.0), 5.0) / 1.1, 0.22)
			else:
				Steel.chrome(to, room, "THE %s SELECT..." % team.name.to_upper(), font, 48)
	# The strip above: when he is picked.
	var above := _in(0.95, 0.4, clock)
	if above > 0.0:
		var strip := Rect2(186, 538 + (1.0 - above) * 40.0, 330, 32)
		Steel.lean(to, strip, Color(Steel.SILVER, above), Color(Steel.DARK_SILVER, above))
		Steel.say(to, Rect2(strip.position + Vector2(22, 0), Vector2(286, 32)), "ROUND %d   PICK %d" % [int((player.drafted as Dictionary)["round"]), row[0]], UiKit.head_font, 21, Color(0.05, 0.07, 0.10, above), HORIZONTAL_ALIGNMENT_CENTER)
	# The strip below: what he plays and where he comes from, or who is talking.
	var below := _in(1.15 if not named else NAMED + 0.35, 0.45, clock)
	if below > 0.0:
		var strip := Rect2(138, 648 - (1.0 - below) * 30.0, 640, 32)
		Steel.lean(to, strip, Color(color.lightened(0.16), below), Color(color.darkened(0.30), below))
		Steel.say(to, Rect2(strip.position + Vector2(62, 0), Vector2(550, 32)), "%s   |   From %s" % [_place, _from(player)] if named else "Commissioner Bon", UiKit.label_font, 19, Color(1, 1, 1, below))
	# The emblem drops in first, in its steel frame.
	var drops := _in(0.25, 0.4, clock)
	if drops > 0.5:
		var size := Vector2(128, 128) * lerpf(1.7, 1.0, drops)
		Steel.crest(to, team, Rect2(Vector2(124, 608) - size / 2.0, size))


func _from(player: Player) -> String:
	var land := league.world.people.country_name(player.nationality) if league.world else player.nationality
	return "%s, %s" % [player.hometown, land] if player.hometown != "" else land


## His card: overall, size and age, and his main ratings, which rise one after the other.
func _profile(to: Control, team: Team, player: Player) -> void:
	var come := _in(_arrives - 0.3, 0.5, clock)
	if come <= 0.0:
		return
	var rises := clampf((clock - _arrives) / 1.3, 0.0, 1.0)
	var card := Rect2(44 - (1.0 - come) * 540.0, 74, 448, 442)
	to.draw_colored_polygon(Steel.outline(Rect2(card.position + Vector2(5, 7), card.size), Vector4(0, 26, 0, 26)), Color(0, 0, 0, 0.45))
	Steel.glass(to, card, Vector4(0, 26, 0, 26), 0.93)
	Steel.plate(to, Rect2(card.position, Vector2(card.size.x, 42)), Color("59626f"), Color("14181f"), Vector4(0, 26, 0, 0))
	Steel.beam(to, card.position + Vector2(1, 43), card.position + Vector2(card.size.x - 1, 43), Steel.bright(team), 2.0)
	Steel.chrome(to, Rect2(card.position + Vector2(18, 0), Vector2(250, 42)), "PLAYER PROFILE", UiKit.title_font, 25, HORIZONTAL_ALIGNMENT_LEFT, Steel.GOLD)
	Steel.say(to, Rect2(card.position + Vector2(190, 0), Vector2(226, 42)), "Potential %s" % player.potential_text(), UiKit.label_font, 19, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	# Overall, as the thick ring of the menus.
	var much := 1.0 - pow(1.0 - rises, 2.0)
	var middle := card.position + Vector2(74, 108)
	to.draw_arc(middle, 42, 0, TAU, 64, Color(1, 1, 1, 0.13), 13, true)
	to.draw_arc(middle, 42, -PI / 2.0, -PI / 2.0 + TAU * player.overall() / 99.0 * much, 64, UiKit.rating_color(player.overall()), 13, true)
	Steel.say(to, Rect2(middle - Vector2(34, 26), Vector2(68, 44)), str(roundi(player.overall() * much)), UiKit.number_font, 38, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	Steel.say(to, Rect2(middle + Vector2(-34, 12), Vector2(68, 16)), "Overall", UiKit.label_font, 14, Color("c3ccd8"), HORIZONTAL_ALIGNMENT_CENTER)
	# What can be measured.
	var tall := roundi(float(player.looks["height"]) / 2.54)
	var facts: Array = [["Age", str(player.age)], ["Height", "%d'%d\"" % [tall / 12, tall % 12]], ["Weight", str(roundi(AgeCurve.weight(player) * 2.2046))], ["Catches" if player.is_goalie() else "Shoots", player.hand()]]
	var step := 292.0 / facts.size()
	for i in facts.size():
		var cell := Rect2(card.position + Vector2(140 + i * step, 72), Vector2(step - 5, 66))
		Steel.plate(to, cell, Color("2b323e"), Color("0d1118"), Vector4(0, 8, 0, 0), Color(1, 1, 1, 0.16))
		Steel.say(to, Rect2(cell.position + Vector2(0, 6), Vector2(cell.size.x, 32)), facts[i][1], UiKit.head_font, 27, Steel.YELLOW, HORIZONTAL_ALIGNMENT_CENTER)
		Steel.say(to, Rect2(cell.position + Vector2(0, 40), Vector2(cell.size.x, 18)), facts[i][0], UiKit.label_font, 16, Color("c3ccd8"), HORIZONTAL_ALIGNMENT_CENTER)
	var keys := Attributes.order(player).slice(0, 8)
	var room := Rect2(card.position + Vector2(18, 170), Vector2(card.size.x - 36.0, card.size.y - 214.0))
	var high := room.size.y / keys.size()
	for i in keys.size():
		var line := Rect2(room.position + Vector2(0, i * high), Vector2(room.size.x, high))
		var value := roundi(player.rating(keys[i]))
		Steel.say(to, Rect2(line.position, Vector2(140, high)), Player.rating_title(keys[i]), UiKit.label_font, 18, Color("d5dce6"))
		Steel.bar(to, Rect2(line.position + Vector2(146, high / 2.0 - 6), Vector2(216, 12)), value / 99.0 * clampf(rises * 1.5 - i * 0.07, 0.0, 1.0))
		Steel.say(to, line, str(value), UiKit.head_font, 22, Steel._tone(value), HORIZONTAL_ALIGNMENT_RIGHT)
	var club := ""
	var from := league.world.club_of(player) if league.world else null
	if from:
		club = from.full_name()
	Steel.say(to, Rect2(card.position + Vector2(34, card.size.y - 36), Vector2(card.size.x - 52, 28)), club if club != "" else _from(player), UiKit.label_font, 16, Color("aeb9c8"), HORIZONTAL_ALIGNMENT_RIGHT)


## The curtain between two picks: leaning sheets of steel in the color of the team run across the picture.
func _curtain(to: Control, team: Team) -> void:
	var color := Steel.dark_enough(team.primary, 5.0)
	var open := smoothstep(0.0, 1.0, 1.0 - _cover)
	var far := 1280.0 + 720.0 * 0.35
	for layer: Array in [[0.0, Steel.DARK_SILVER, Color("4a5361")], [0.07, Steel.bright(team), Steel.bright(team).darkened(0.5)], [0.10, color.lightened(0.10), color.darkened(0.55)]]:
		var from := -260.0 + (far + 560.0) * (open - float(layer[0]) * (1.0 - open)) if not _shuts else -260.0
		var end := far + 260.0 if not _shuts else -260.0 + (far + 560.0) * (1.0 - open - float(layer[0]) * open)
		if end - from < 4.0 or from > far:
			continue
		var x := 720.0 * 0.35
		Steel.shade(to, PackedVector2Array([Vector2(from + x, 0), Vector2(end + x, 0), Vector2(end, 720), Vector2(from, 720)]), layer[1], layer[2])
	if open < 0.45:
		var size := 300.0 * (1.0 - open * 0.8)
		Steel.crest(to, team, Rect2(Vector2(640, 350) - Vector2.ONE * size / 2.0, Vector2.ONE * size))


func leave() -> void:
	set_process(false)
	over.emit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		leave()
	elif event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		go_on()
