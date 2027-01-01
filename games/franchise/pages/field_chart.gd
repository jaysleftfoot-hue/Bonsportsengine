class_name FieldChart
extends Node3D
## The depth chart as a small field: everybody stands at his position in his uniform, with the next man up below his name.
## Click a man to see who else can play there, and put somebody else in.

signal over

## Where everybody stands. The players are as tall as in real life, the field is not as big.
const SPOTS := {"SP": Vector3(0, 0, 0.7), "C": Vector3(0, 0, 7.5), "1B": Vector3(5.3, 0, -0.1), "2B": Vector3(2.9, 0, -3.9), "SS": Vector3(-2.9, 0, -3.9), "3B": Vector3(-5.3, 0, -0.1), "LF": Vector3(-7.4, 0, -8.0), "CF": Vector3(0, 0, -10.2), "RF": Vector3(7.4, 0, -8.0), "DH": Vector3(4.7, 0, 7.9), "RP": Vector3(-4.7, 0, 7.9)}
const STANDS := {"SP": "set", "C": "easy", "1B": "field", "2B": "knees", "SS": "field", "3B": "knees", "LF": "deep", "CF": "deep", "RF": "deep", "DH": "bat", "RP": "easy"}
const HOME := Vector3(0, 0, 4.6)
const SIDE := 4.5 ## Half the way across from third to first.
const FENCE := 19.5
const WIDE := 56.0 ## The painted ground, metres on a side.
const DARK := Color("0b0d12")
## The middle of the picture that the list on the right leaves free.
const MIDDLE := 440.0

var app: Control
var world: World
var club: Club
var place := "SS"
var ready_to_show := false
var clock := 0.0
## Everybody standing there, by position: [actor, man].
var men := {}

var _camera := Camera3D.new()
var _sheet: Canvas
var _side: Canvas
var _look: Look
var _team := Team.new()
var _ring: MeshInstance3D
var _spot := SpotLight3D.new()
var _paper := Control.new()
var _paint: StandardMaterial3D
var _plates := {}
var _pressed := {}
var _cover := 1.0
var _busy := true


static func make(from: Control) -> FieldChart:
	var made := FieldChart.new()
	made.app = from
	made.world = from.world
	made.club = from.world.user
	return made


func _ready() -> void:
	_look = app.look
	_team.id = club.id
	_team.school = club.city
	_team.name = club.name
	_team.primary = club.primary
	_team.secondary = club.secondary
	_team.uniform = {"home": {"design": "classic", "base": "#f3f3f0", "shorts": "#f3f3f0", "word": club.name if club.name.length() <= 11 else club.city, "lines": 1}}
	_build()
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_sheet = Canvas.new()
	_sheet.app = app
	_sheet.world = world
	_sheet.club = club
	_sheet.look = _look
	_sheet.size = Vector2(1280, 720)
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_sheet)
	_sheet.paint(_words)
	# Behind the curtain: one man after another gets dressed.
	await get_tree().process_frame
	for spot: String in SPOTS:
		_stand(spot, _who(spot))
		await get_tree().process_frame
	await _paint_ground()
	for spot: String in SPOTS:
		var under := _camera.unproject_position(SPOTS[spot]) * 720.0 / get_viewport().get_visible_rect().size.y
		var over_him := _camera.unproject_position(SPOTS[spot] + Vector3(0, 1.95, 0)) * 720.0 / get_viewport().get_visible_rect().size.y
		_plates[spot] = Rect2(under.x - 76, under.y + 7, 152, 46)
		var him := Rect2(under.x - 46, over_him.y, 92, under.y - over_him.y + 53)
		_pressed[spot] = Press.make(_sheet, him.merge(_plates[spot]), Sport.long_name(world.sport, spot), choose.bind(spot), "bare")
		_pressed[spot].quiet_box = true
	_side = _sheet.sheet(Rect2(876, 72, 380, 628))
	Press.make(_sheet, Rect2(1070, 20, 186, 40), "Back to the lineup", leave, "plain")
	choose(place)
	for i in 3:
		await get_tree().process_frame
	_busy = false
	ready_to_show = true


func _build() -> void:
	var air := WorldEnvironment.new()
	var made := Environment.new()
	made.background_mode = Environment.BG_COLOR
	made.background_color = Color("07090d")
	made.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	made.ambient_light_color = Color("b4c4dc")
	made.ambient_light_energy = 0.55
	made.tonemap_mode = Environment.TONE_MAPPER_AGX
	made.ssao_enabled = true
	made.ssao_radius = 0.6
	# The ground runs out into the dark.
	made.fog_enabled = true
	made.fog_mode = Environment.FOG_MODE_DEPTH
	made.fog_light_color = made.background_color
	made.fog_density = 1.0
	made.fog_depth_begin = 51.0
	made.fog_depth_end = 57.0
	made.fog_sky_affect = 0.0
	air.environment = made
	add_child(air)
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.look_at_from_position(Vector3(-7, 13, 12), Vector3.ZERO)
	sun.light_color = Color("fff0da")
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.shadow_blur = 1.2
	sun.directional_shadow_max_distance = 60.0

	# The picture's middle moves to the left, so that nobody stands behind the list.
	add_child(_camera)
	_camera.look_at_from_position(Vector3(0, 13.5, 31.0), Vector3(0, 0.25, -1.4))
	var near := 0.5
	var high := 2.0 * near * tan(deg_to_rad(12.6))
	_camera.set_frustum(high, Vector2(high * (640.0 - MIDDLE) / 720.0, 0), near, 120.0)
	_camera.current = true

	_paint = Build.paint(Color.WHITE, 0.95)
	var ground := PlaneMesh.new()
	ground.size = Vector2.ONE * WIDE
	Build.mesh(self, ground, Vector3(0, 0, -4), _paint)
	# The fence, in the color of the team with a bright edge.
	var wall := SurfaceTool.new()
	var edge := SurfaceTool.new()
	var board := BoxMesh.new()
	board.size = Vector3(FENCE * PI / 2.0 / 40.0 + 0.03, 1.25, 0.12)
	var top := BoxMesh.new()
	top.size = Vector3(board.size.x, 0.07, 0.16)
	for i in 40:
		var turn := (i + 0.5 - 20.0) / 40.0 * PI / 2.0
		var at := HOME + Vector3(sin(turn), 0, -cos(turn)) * FENCE
		wall.append_from(board, 0, Transform3D(Basis(Vector3.UP, -turn), at + Vector3(0, 0.62, 0)))
		edge.append_from(top, 0, Transform3D(Basis(Vector3.UP, -turn), at + Vector3(0, 1.27, 0)))
	Build.mesh(self, wall.commit(), Vector3.ZERO, Build.paint(Look.dark_enough(club.primary, 5.0), 0.6))
	Build.mesh(self, edge.commit(), Vector3.ZERO, Build.paint(DraftStage.bright(club), 0.5))
	var white := Build.paint(Color(0.95, 0.95, 0.93), 0.5)
	for x: float in [-1.0, 1.0]:
		Build.box(self, Vector3(0.42, 0.07, 0.42), HOME + Vector3(x * SIDE, 0.035, -SIDE), white)
		Build.bar(self, HOME + Vector3(x * FENCE * 0.7071, 0, -FENCE * 0.7071), HOME + Vector3(x * FENCE * 0.7071, 3.6, -FENCE * 0.7071), 0.05, Build.paint(Color("e9c53b"), 0.5))
	Build.box(self, Vector3(0.42, 0.07, 0.42), HOME + Vector3(0, 0.035, -SIDE * 2), white)

	# The ring and the light of the chosen one.
	var round := TorusMesh.new()
	round.inner_radius = 0.70
	round.outer_radius = 0.79
	round.rings = 48
	round.ring_segments = 6
	_ring = Build.mesh(self, round, Vector3.ZERO, Build.paint(DraftStage.bright(club), 0.5, 0.0, 0.8))
	_ring.scale.y = 0.25
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_spot)
	_spot.light_energy = 2.4
	_spot.spot_range = 9.0
	_spot.spot_angle = 17.0
	_spot.spot_attenuation = 0.5


## Draws the grass, the dirt and the lines once, and lays them on the ground.
func _paint_ground() -> void:
	var sheet := SubViewport.new()
	sheet.size = Vector2i(2048, 2048)
	sheet.disable_3d = true
	sheet.msaa_2d = Viewport.MSAA_4X
	sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(sheet)
	_paper.size = Vector2(2048, 2048)
	sheet.add_child(_paper)
	_paper.draw.connect(_ground)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var picture := sheet.get_texture().get_image()
	picture.generate_mipmaps()
	_paint.albedo_texture = ImageTexture.create_from_image(picture)
	_paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	sheet.queue_free()


func _ground() -> void:
	var metre := 2048.0 / WIDE
	var at := func(x: float, z: float) -> Vector2: return Vector2(x + WIDE / 2.0, z + 4.0 + WIDE / 2.0) * metre
	var fan := func(far: float, from := -1.0, to := 1.0) -> PackedVector2Array:
		var found := PackedVector2Array([at.call(HOME.x, HOME.z)])
		for i in 49:
			var turn := lerpf(from, to, i / 48.0) * PI / 4.0
			found.append(at.call(HOME.x + sin(turn) * far, HOME.z - cos(turn) * far))
		return found
	var grass := Color("3c7a3f")
	var other := Color("458847")
	var dirt := Color("a06f47")
	_paper.draw_rect(Rect2(0, 0, 2048, 2048), Color("12161d"))
	# Foul ground, the track in front of the fence, and the grass mown in rings.
	_paper.draw_circle(at.call(0, HOME.z - 0.4), 8.6 * metre, grass, true, -1, true)
	_paper.draw_colored_polygon(fan.call(FENCE + 0.1, -1.09, 1.09), dirt.darkened(0.12))
	for i in 9:
		_paper.draw_colored_polygon(fan.call(FENCE - 1.3 - i * 1.25, -1.05, 1.05), grass if i % 2 else other)
	# The infield: dirt, its grass, the mound, home.
	_paper.draw_colored_polygon(fan.call(11.2, -1.07, 1.07), dirt)
	var middle := Vector2(0, HOME.z - SIDE)
	var square := PackedVector2Array()
	for p: Vector2 in [Vector2(0, 1), Vector2(1, 0), Vector2(0, -1), Vector2(-1, 0)]:
		var q := middle + p * SIDE * 0.84
		square.append(at.call(q.x, q.y))
	_paper.draw_colored_polygon(square, other)
	_paper.draw_circle(at.call(0, SPOTS["SP"].z), 1.15 * metre, dirt.lightened(0.05), true, -1, true)
	_paper.draw_circle(at.call(0, HOME.z + 0.35), 1.75 * metre, dirt, true, -1, true)
	_paper.draw_rect(Rect2(at.call(-0.30, SPOTS["SP"].z - 0.08), Vector2(0.60, 0.14) * metre), Color.WHITE)
	for x: float in [-1.0, 1.0]:
		_paper.draw_line(at.call(x * 0.3, HOME.z - 0.3), at.call(x * FENCE * 0.7071, HOME.z - FENCE * 0.7071), Color(1, 1, 1, 0.92), 0.10 * metre, true)
	var plate := PackedVector2Array()
	for p: Vector2 in [Vector2(-0.24, -0.24), Vector2(0.24, -0.24), Vector2(0.24, 0.02), Vector2(0, 0.26), Vector2(-0.24, 0.02)]:
		plate.append(at.call(p.x, HOME.z + p.y))
	_paper.draw_colored_polygon(plate, Color.WHITE)


# ---------------------------------------------------------------- who plays

func _arm(spot: String) -> bool:
	return spot in ["SP", "RP"]


func _who(spot: String) -> Man:
	if _arm(spot):
		var all := club.depth(spot)
		return all[0] if not all.is_empty() else null
	for row: Array in club.lineup():
		if row[1] == spot:
			return row[0]
	return null


## How good he is there.
func _worth(man: Man, spot: String) -> int:
	return man.overall if _arm(spot) else roundi(Ballplayer.overall_at(man, spot))


## Where he plays now, or "" from the bench.
func _plays_now(man: Man) -> String:
	for row: Array in club.lineup():
		if row[0] == man:
			return row[1]
	return ""


## Everybody who can stand there: the man there now, then the bench and men who can trade places with him, the best first.
func can_play(spot: String) -> Array:
	var now := _who(spot)
	if now == null:
		return []
	if _arm(spot):
		return club.depth(spot)
	var found := club.for_spot(spot, now)
	for row: Array in club.lineup():
		var man: Man = row[0]
		if man != now and (spot == "DH" or man.plays(spot)) and (row[1] == "DH" or now.plays(row[1])):
			found.append(man)
	found.erase(now)
	found.sort_custom(func(a: Man, b: Man) -> bool: return Ballplayer.overall_at(a, spot) > Ballplayer.overall_at(b, spot))
	found.push_front(now)
	return found


## The first one from the bench.
func _next_up(spot: String) -> Man:
	for man: Man in can_play(spot).slice(1):
		if man.weeks_out <= 0 and (_arm(spot) or _plays_now(man) == ""):
			return man
	return null


## Puts a man in. Somebody who plays elsewhere trades places.
func put(man: Man, spot: String) -> void:
	var now := _who(spot)
	if _busy or man == null or man == now:
		return
	if _arm(spot):
		var all := club.depth(spot)
		all[all.find(man)] = now
		all[0] = man
	else:
		for row: Array in club.lineup():
			if row[0] == man:
				row[0] = now
			elif row[0] == now:
				row[0] = man
	_busy = true
	for other: String in SPOTS:
		if men.has(other) and men[other][1] != _who(other):
			_stand(other, _who(other))
	_busy = false
	choose(spot)


func _stand(spot: String, man: Man) -> void:
	if men.has(spot):
		men[spot][0].queue_free()
		men.erase(spot)
	if man == null:
		return
	var actor := BallActor.make(man, _team, "home", {"C": "catcher", "1B": "first", "2B": "field", "SS": "field", "3B": "field", "SP": "pitcher", "RP": "pitcher"}.get(spot, "outfield"))
	add_child(actor)
	actor.dress()
	actor.bats_left = man.bats == "L"
	actor.wear("bat" if spot == "DH" else "field")
	actor.mover.bats_left = actor.bats_left
	actor.position = SPOTS[spot]
	men[spot] = [actor, man]
	for i in 3:
		_pose(spot, 0.0)


func choose(spot: String) -> void:
	place = spot
	_ring.position = SPOTS[spot] + Vector3(0, 0.02, 0)
	_spot.look_at_from_position(SPOTS[spot] + Vector3(0.6, 6.0, 3.4), SPOTS[spot] + Vector3(0, 0.9, 0))
	_list()
	_sheet.queue_redraw()


# ---------------------------------------------------------------- the picture

func _process(delta: float) -> void:
	if _busy:
		return
	var step := minf(delta, 0.05)
	clock += step
	for spot: String in men:
		_pose(spot, step)
	if _cover > 0.0:
		_cover = move_toward(_cover, 0.0, step * 2.6)
		_sheet.queue_redraw()


## He stands ready, breathes, and looks around a little. Everybody in his own time.
func _pose(spot: String, step: float) -> void:
	var actor: BallActor = men[spot][0]
	var man: Man = men[spot][1]
	var left := actor.bats_left if spot == "DH" else actor.lefty
	var own := clock + (man.id % 97) * 0.61
	var mover := actor.mover
	BodyPose.mix(mover.pose, BallMoves.still(STANDS[spot], left), 1.0)
	mover.pose[BodyPose.HIPS] += sin(own * 0.8) * 0.010
	mover.pose[BodyPose.HIPS + 1] += sin(own * 1.6) * 0.005
	mover.pose[BodyPose.TRUNK + 1] += sin(own * 1.6 + 0.6) * 0.014
	mover.runs = 0.0
	mover.arms_run = 0.0
	mover.going = Vector3.ZERO
	mover.looks_at = HOME + Vector3(sin(own * 0.35) * 3.0, 1.5, 9.0)
	mover.look = 0.0 if spot in ["SP", "DH"] else 0.6
	mover.advance(step)


func _fit(on: CanvasItem, at: Rect2, words: String, font: Font, size: int, color: Color, side := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	while size > 11 and _look.width_of(words, font, size) > at.size.x:
		size -= 1
	_look.say(on, at, words, font, size, color, side)


func _words(to: Canvas) -> void:
	var main := Look.dark_enough(club.primary, 5.0)
	if _cover < 1.0:
		to.draw_rect(Rect2(24, 20, 420, 46), Color(DARK, 0.88))
		to.draw_rect(Rect2(24, 20, 5, 46), DraftStage.bright(club))
		Emblem.draw(to, club, Rect2(38, 24, 38, 38))
		_look.say(to, Rect2(88, 20, 350, 46), "DEPTH CHART", _look.head, 28, Color.WHITE)
		_look.say(to, Rect2(88, 20, 340, 46), "Click a player", _look.label, 17, Color(1, 1, 1, 0.7), HORIZONTAL_ALIGNMENT_RIGHT)
		for spot: String in _plates:
			var man := _who(spot)
			if man == null:
				continue
			var at: Rect2 = _plates[spot]
			var hot: bool = _pressed[spot].is_hot()
			to.draw_rect(at.grow(1.5), DraftStage.bright(club) if spot == place else Color(1, 1, 1, 0.55 if hot else 0.22))
			to.draw_rect(at, Color(DARK, 0.95))
			to.draw_rect(Rect2(at.position, Vector2(34, 46)), main)
			_look.say(to, Rect2(at.position, Vector2(34, 46)), "CL" if spot == "RP" else spot, _look.head, 17, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
			_fit(to, Rect2(at.position + Vector2(41, 2), Vector2(76, 24)), man.last, _look.strong, 16, Color.WHITE if man.weeks_out <= 0 else Color("ff8a80"))
			_look.say(to, Rect2(at.position + Vector2(118, 2), Vector2(28, 24)), str(_worth(man, spot)), _look.head, 19, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
			var second := _next_up(spot)
			_fit(to, Rect2(at.position + Vector2(41, 24), Vector2(76, 20)), second.last if second else "Nobody", _look.label, 14, Color(1, 1, 1, 0.62))
			if second:
				_look.say(to, Rect2(at.position + Vector2(118, 24), Vector2(28, 20)), str(_worth(second, spot)), _look.label, 15, Color(1, 1, 1, 0.62), HORIZONTAL_ALIGNMENT_RIGHT)
	if _cover > 0.0:
		var shut := smoothstep(0.0, 1.0, _cover)
		to.draw_rect(Rect2(0, 0, 1280, 720), Color(main, shut))
		if shut > 0.15:
			Emblem.draw(to, club, Rect2(Vector2(640, 360) - Vector2.ONE * 130.0 * shut, Vector2.ONE * 260.0 * shut))


## The list on the right: who can play there.
func _list() -> void:
	_side.wipe()
	var spot := place
	var now := _who(spot)
	var picked := [now]
	var title := "Closer" if spot == "RP" else ("First starter" if spot == "SP" else Sport.long_name(world.sport, spot))
	_side.paint(func(to: Canvas) -> void: _look.panel(to, Rect2(0, 0, 380, 628), title))
	var where := func(man: Man) -> String:
		if man == _who(spot):
			return "Here"
		if man.weeks_out > 0:
			return "Hurt"
		if _arm(spot):
			return "No. %d" % (club.depth(spot).find(man) + 1)
		var at := _plays_now(man)
		return at if at != "" else "Bench"
	var table := DataTable.make(_side, Rect2(8, 38, 364, 484), [
		["Player", 3.0, "man", func(man: Man) -> Man: return man],
		["Now", 1.2, "num", where],
		["Overall", 1.3, "overall", func(man: Man) -> int: return _worth(man, spot)]], can_play(spot), 40.0)
	var puts := Press.make(_side, Rect2(8, 532, 364, 42), "He plays here now", func() -> void: put(picked[0], spot), "main")
	puts.disabled = true
	Press.make(_side, Rect2(8, 580, 364, 38), "Player card", func() -> void:
		var man: Man = picked[0]
		leave()
		app.card(man), "plain")
	table.chosen.connect(func(man: Man) -> void:
		picked[0] = man
		puts.disabled = man == _who(spot)
		puts.title = "He plays here now" if puts.disabled else "Put him here" if spot in ["SP", "RP"] or _plays_now(man) in ["", spot] else "Trade places"
		puts.queue_redraw())
	table.opened.connect(func(man: Man) -> void: put(man, spot))


func leave() -> void:
	set_process(false)
	over.emit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		leave()
