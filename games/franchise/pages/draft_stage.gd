class_name DraftStage
extends Node3D
## The draft on a stage, like on television: Commissioner Bon reads the pick at his desk. In baseball the player then walks out
## in his new jersey and cap and greets the fans; in the other sports he is shown on the big screen.

signal over

## Where he waits behind the side wall, where the way bends, and his mark.
const WAY: Array[Vector3] = [Vector3(-8.4, 0, -1.9), Vector3(-2.6, 0, -2.1), Vector3(-0.35, 0, -1.5), Vector3(0, 0, 1.1)]
const STEP := 1.45 ## How fast he walks, metres a second.
const SPEAKS := 1.1 ## When Commissioner Bon looks up from his card,
const NAMED := 3.5 ## says the name,
const ENTERS := 3.8 ## and the player starts to walk.
const BON := Vector3(2.5, 0, -0.27)
const SCREEN := Vector2i(1152, 576)
const DARK := Color("0b0d12")
const OPTIONS := "user://options.cfg"

var app: Control
var world: World
## Gives the next one to show, [pick, club, man], or nothing when it is over.
var next := Callable()
## Whether more picks can follow this one.
var many := false
## Gives the words on the two buttons, [go on, skip], where "" is no button, and skips what comes before the user's next pick.
var names := Callable()
var skips := Callable()
## For films and pictures: nobody has to press anything.
var hands_free := false
var ready_to_show := false
var row: Array = []
var clock := 0.0

var _camera := Camera3D.new()
var _sheet: Canvas
var _wall := SubViewport.new()
var _paper := Control.new()
var _figure: BallActor
var _bon: Commissioner
## His portrait on the big screen, and the words over it.
var _portrait: Person
var _print := Control.new()
var _shown := false
var _pose := PackedFloat32Array()
var _goal := PackedFloat32Array()
var _bake: PackedVector3Array = []
var _far: PackedFloat32Array = []
var _gone := 0.0
var _runs := 0.0
var _arrives := 0.0
var _rims: Array[SpotLight3D] = []
var _strips: Array[StandardMaterial3D] = []
var _busy := false
var _cover := 1.0
var _shuts := false
var _look: Look
var _place := ""
var _more: Press
var _skip: Press


## Whether the draft is shown in 3D. The user's choice, kept for every franchise.
static func is_on() -> bool:
	var file := ConfigFile.new()
	return DisplayServer.get_name() != "headless" and (file.load(OPTIONS) != OK or bool(file.get_value("draft", "in_3d", true)))


static func set_on(on: bool) -> void:
	var file := ConfigFile.new()
	file.load(OPTIONS)
	file.set_value("draft", "in_3d", on)
	file.save(OPTIONS)


static func make(from: Control, gives: Callable, more: bool) -> DraftStage:
	var made := DraftStage.new()
	made.app = from
	made.world = from.world
	made.next = gives
	made.many = more
	return made


func _ready() -> void:
	_look = app.look
	_path()
	_build()
	_bon = Commissioner.new()
	add_child(_bon)
	_bon.suit_up()
	_bon.position = BON
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_sheet = Canvas.new()
	_sheet.app = app
	_sheet.world = world
	_sheet.club = world.user
	_sheet.look = _look
	_sheet.size = Vector2(1280, 720)
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_sheet)
	_sheet.paint(_words)
	Press.make(_sheet, Rect2(1094, 20, 166, 40), "Back to the draft", leave, "plain")
	_more = Press.make(_sheet, Rect2(1094, 660, 166, 42), "Next pick" if many else "Continue", go_on, "main")
	_skip = Press.make(_sheet, Rect2(920, 660, 166, 42), "My next pick", _skip_on, "plain")
	_skip.visible = false
	go_on()


## The way he walks, cut into small steps of equal length.
func _path() -> void:
	var curve := Curve3D.new()
	curve.add_point(WAY[0], Vector3.ZERO, Vector3(2.5, 0, 0))
	curve.add_point(WAY[1], Vector3(-2.0, 0, 0), Vector3(1.5, 0, 0))
	curve.add_point(WAY[3], Vector3(0, 0, -2.5), Vector3.ZERO)
	_bake = curve.get_baked_points()
	_far = [0.0]
	for i in range(1, _bake.size()):
		_far.append(_far[-1] + _bake[i].distance_to(_bake[i - 1]))
	_arrives = ENTERS + _far[-1] / STEP + 0.45 if walks() else NAMED + 1.3


## Only baseball has players who can walk out.
func walks() -> bool:
	return world.sport == Sport.BASEBALL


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

	var floor_paint := Build.paint(Color("1a1e27"), 0.22)
	var black := Build.paint(DARK, 0.75)
	var metal := Build.paint(Color("353b47"), 0.35, 0.7)
	Build.box(self, Vector3(22, 0.6, 9), Vector3(0, -0.3, -0.6), floor_paint)
	Build.box(self, Vector3(60, 0.2, 30), Vector3(0, -1.1, 12), black)
	Build.box(self, Vector3(40, 12, 0.3), Vector3(0, 5, -5.4), black)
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
	_print.size = SCREEN
	_print.draw.connect(_poster_words)
	_paper.add_child(_print)
	Build.box(self, Vector3(8.3, 4.3, 0.2), Vector3(0.9, 2.75, -4.3), metal)
	var shows := StandardMaterial3D.new()
	shows.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shows.albedo_texture = _wall.get_texture()
	var big := QuadMesh.new()
	big.size = Vector2(8.0, 4.0)
	Build.mesh(self, big, Vector3(0.9, 2.75, -4.19), shows)
	for x: float in [-4.3, 6.1]:
		Build.box(self, Vector3(0.9, 4.3, 0.2), Vector3(x, 2.75, -4.3), metal)
		_glow(Vector3(0.10, 3.9, 0.04), Vector3(x - 0.22, 2.75, -4.19))
		_glow(Vector3(0.10, 3.9, 0.04), Vector3(x + 0.22, 2.75, -4.19))
	# The wall he waits behind, and its twin.
	for side: float in [-1.0, 1.0]:
		Build.box(self, Vector3(3.6, 5.4, 0.25), Vector3(side * 8.1, 2.4, -0.6), black)
		_glow(Vector3(0.06, 5.2, 0.05), Vector3(side * 6.32, 2.4, -0.45))
		Build.box(self, Vector3(3.2, 4.6, 0.04), Vector3(side * 8.1, 2.5, -0.45), Build.paint(Color("151922"), 0.5))

	# The desk with the microphone, out of his way.
	var wood := Build.paint(Color("20242e"), 0.35)
	Build.box(self, Vector3(0.95, 1.05, 0.5), Vector3(2.5, 0.525, 0.3), wood)
	Build.box(self, Vector3(1.10, 0.05, 0.62), Vector3(2.5, 1.07, 0.3), metal)
	_glow(Vector3(0.95, 0.03, 0.02), Vector3(2.5, 0.16, 0.56))
	Build.words(self, "%d DRAFT" % world.year, 0.17, Vector3(2.5, 0.68, 0.556), Color(0.92, 0.94, 0.97))
	Build.words(self, "BON SPORTS", 0.10, Vector3(2.5, 0.46, 0.556), Color(0.70, 0.75, 0.83))
	Build.bar(self, Vector3(2.5, 1.09, 0.2), Vector3(2.5, 1.36, 0.06), 0.008, metal)
	Build.bar(self, Vector3(2.5, 1.35, 0.065), Vector3(2.5, 1.43, 0.02), 0.02, black)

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
	crowd.material_override = Build.paint(Color("0c0e14"), 0.9)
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
	var paint := Build.paint(Color.WHITE, 0.5, 0.0, 1.6)
	_strips.append(paint)
	Build.box(self, size, at, paint)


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


## A color that still shines when the team's own is nearly black.
static func bright(club: Club) -> Color:
	var found := club.primary if club.primary.v > 0.45 and club.primary.s > 0.25 or club.secondary.get_luminance() > 0.75 else club.secondary
	return Color.from_hsv(found.h, found.s, maxf(found.v, 0.72))


## The next pick, or the end.
func go_on() -> void:
	if _busy:
		return
	_busy = true
	var found: Array = next.call()
	if found.is_empty():
		leave()
		return
	_name_buttons()
	# Behind the curtain: he gets dressed, and everything is drawn once before anybody looks.
	_shuts = true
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
	if walks():
		_dress()
	var club: Club = row[1]
	_bon.tie(club.primary, club.secondary)
	var shine := bright(row[1])
	for paint in _strips:
		paint.albedo_color = shine
		paint.emission = shine
	for lamp in _rims:
		lamp.light_color = shine.lerp(Color.WHITE, 0.35)
	_place = Sport.long_name(world.sport, (row[2] as Man).place)
	if (row[2] as Man).also != "":
		_place += ", also " + (row[2] as Man).also.replace(", ", " and ")
	_show(false)
	_gone = _far[-1]
	if walks():
		_move(0.0, 0.0)
	_bon.go(0.0, 0.0, "read", false, Vector3(0.5, 1.5, 8.0))
	_camera.fov = 30.0
	_camera.look_at_from_position(Vector3(0.6, 1.5, 6.2), Vector3(0, 1.2, 1.1))
	for i in 3:
		await get_tree().process_frame
	_gone = 0.0
	_runs = 0.0
	if walks():
		BodyPose.mix(_pose, BallMoves.still("easy"), 1.0)
		_move(0.0, 0.0)
	_film()
	ready_to_show = true
	_busy = false


func _name_buttons() -> void:
	if not names.is_valid():
		return
	var words: Array = names.call()
	_more.title = words[0]
	_more.accessibility_name = words[0]
	_more.queue_redraw()
	_skip.title = words[1]
	_skip.accessibility_name = words[1]
	_skip.visible = words[1] != ""
	_skip.queue_redraw()


## Nobody has to watch the others pick.
func _skip_on() -> void:
	if _busy:
		return
	skips.call()
	leave()


## The number from which the 3D player gets his looks: the first one that fits his portrait.
static func _like_portrait(man: Man) -> int:
	var wanted := Person.tones(man)
	for i in 200:
		var who := Player.new()
		who.id = man.id + i * 1009
		who.first_name = man.first
		who.last_name = man.last
		PlayerRandomizer.fill(who, "ball %d %s" % [who.id, man.last])
		if int(who.looks["skin"]) >= wanted[0] and int(who.looks["skin"]) <= wanted[1]:
			return who.id
	return man.id


func _dress() -> void:
	if _figure:
		_figure.queue_free()
	var club: Club = row[1]
	var man: Man = row[2]
	var team := Team.new()
	team.id = club.id
	team.school = club.city
	team.name = club.name
	team.primary = club.primary
	team.secondary = club.secondary
	var word := club.name if club.name.length() <= 11 else club.city
	team.uniform = {"home": {"design": "classic", "base": "#f3f3f0", "shorts": "#f3f3f0", "word": word, "lines": 1}}
	# Everybody drafted holds up, or wears, number one. And he looks like his portrait on the big screen.
	var number := man.number
	var id := man.id
	man.number = 1
	man.id = _like_portrait(man)
	_figure = BallActor.make(man, team, "home", "outfield")
	add_child(_figure)
	_figure.dress()
	man.number = number
	man.id = id
	_figure.figure.job("field")
	_figure.figure.glove.visible = false
	_pose = BallMoves.still("easy").duplicate()
	_goal = _pose.duplicate()


func _process(delta: float) -> void:
	if row.is_empty() or _busy:
		return
	var step := minf(delta, 0.05)
	clock += step
	_cover = move_toward(_cover, 0.0, step * 1.9)
	if clock > NAMED and not _shown:
		_show(true)
	_host(step)
	var before := _gone
	if clock > ENTERS and walks():
		# He gets going in half a second and slows down before his mark.
		var since := clock - ENTERS
		var left := _far[-1] - _gone
		_gone = minf(_gone + STEP * step * smoothstep(-0.1, 0.5, since) * clampf(left / 0.55, 0.16, 1.0), _far[-1])
	if walks():
		_move(step, (_gone - before) / maxf(step, 0.0001))
	_film()
	_sheet.queue_redraw()
	if hands_free and clock > _arrives + 5.2:
		go_on()


func _move(step: float, fast: float) -> void:
	var at := _on_way(_gone)
	var ahead := _on_way(minf(_gone + 0.25, _far[-1]))
	var behind := _on_way(maxf(_gone - 0.25, 0.0))
	var way := ahead - behind
	_figure.position = at
	_figure.rotation.y = atan2(way.x, way.z)
	_runs = lerpf(_runs, smoothstep(0.1, 0.8, fast), 1.0 - exp(-10.0 * step))
	# He waves, and then stands there and enjoys it.
	var wave := clock - _arrives - 0.9
	if wave > BallMoves.starts("homer") and wave < BallMoves.ends("homer"):
		BallMoves.sample("homer", _figure.man.hand == "L", wave, _goal)
		# With an open hand.
		_goal[BodyPose.GRIP] = minf(_goal[BodyPose.GRIP], 0.12)
		_goal[BodyPose.GRIP + 1] = minf(_goal[BodyPose.GRIP + 1], 0.12)
	else:
		BodyPose.mix(_goal, BallMoves.still("easy"), 1.0)
		# He breathes and shifts his weight a little.
		_goal[BodyPose.HIPS] += sin(clock * 0.9) * 0.008
		_goal[BodyPose.TRUNK + 1] += sin(clock * 1.7) * 0.012
	BodyPose.mix(_pose, _goal, 1.0 - exp(-9.0 * step))
	var mover := _figure.mover
	BodyPose.mix(mover.pose, _pose, 1.0)
	mover.runs = _runs
	mover.arms_run = _runs
	mover.going = Vector3(0, 0, fast)
	mover.looks_at = Vector3(0.5 + sin(clock * 0.55) * 1.3, 1.45, 8.0)
	mover.look = smoothstep(_far[-1] - 2.2, _far[-1] - 0.6, _gone) * 0.8
	mover.advance(step)


func _on_way(far: float) -> Vector3:
	var i := clampi(_far.bsearch(far), 1, _far.size() - 1)
	return _bake[i - 1].lerp(_bake[i], clampf((far - _far[i - 1]) / maxf(_far[i] - _far[i - 1], 0.0001), 0.0, 1.0))


## Commissioner Bon reads his card, looks up and announces the pick, and claps when the player comes.
func _host(step: float) -> void:
	var does := "read" if clock < SPEAKS else ("desk" if clock < NAMED + 0.5 or clock > _arrives + 2.2 else "clap")
	var sees := Vector3(0.9 + sin(clock * 0.9) * 1.2, 1.5, 8.0)
	if clock > ENTERS + 0.4 and walks():
		sees = _on_way(_gone) + Vector3(0, 1.55, 0)
	_bon.go(step, clock, does, clock > SPEAKS + 0.15 and clock < NAMED + 0.75, sees)


## Four cameras: the commissioner, the whole stage, along with the player as he walks, and close on his mark. Where nobody
## walks out, the last one shows the big screen.
func _film() -> void:
	if clock < NAMED + 0.25:
		var near := smoothstep(0.0, NAMED, clock)
		_camera.fov = 29.0 - 3.0 * near
		_camera.look_at_from_position(Vector3(1.30, 1.55, 3.2), Vector3(2.30, 1.30, -0.25))
		return
	if not walks():
		var since := clock - NAMED
		_camera.fov = 37.0 - 2.5 * smoothstep(0.0, 7.0, since)
		_camera.look_at_from_position(Vector3(2.2, 1.75, 5.3), Vector3(-1.05, 2.15, -4.19))
		return
	var tall: float = _figure.man.height * 0.0254
	if clock < ENTERS + 1.5:
		_camera.fov = 36.0
		_camera.look_at_from_position(Vector3(-0.6, 1.9, 11.4 - (clock - NAMED) * 0.22), Vector3(-0.2, 1.75, -2.0))
	elif clock < _arrives - 0.5:
		var at := _on_way(_gone)
		_camera.fov = 27.0
		_camera.look_at_from_position(Vector3(at.x * 0.55 + 1.3, 1.45, 5.0), at + Vector3(0.12, tall * 0.42, 0))
	else:
		var since := clock - _arrives + 0.5
		_camera.fov = 23.5 - 3.0 * smoothstep(0.0, 6.0, since)
		_camera.look_at_from_position(Vector3(0.55, 1.50, 5.0), Vector3(-0.22, tall * 0.74, 1.1))


## The big screen: first only who picks, then also whom.
func _show(named: bool) -> void:
	_shown = named
	if _portrait:
		_portrait.queue_free()
		_portrait = null
	if named:
		_portrait = Person.face(_paper, row[2], Rect2(36, 74, 440, 502), row[1])
		_paper.move_child(_portrait, 0)
	_paper.queue_redraw()
	_print.queue_redraw()
	_wall.render_target_update_mode = SubViewport.UPDATE_ONCE


func _poster() -> void:
	if row.is_empty():
		return
	var club: Club = row[1]
	var size := Vector2(SCREEN)
	var color := Look.dark_enough(club.primary, 5.0)
	var shine := bright(club)
	Look.shade(_paper, Rect2(Vector2.ZERO, size), color.lightened(0.12), color.darkened(0.72))
	# Rays from behind the emblem.
	var from := Vector2(256, 300) if _shown else size / 2.0
	for i in 18:
		var turn := TAU * i / 18.0 + 0.1
		_paper.draw_polygon(PackedVector2Array([from, from + Vector2.from_angle(turn) * 1100.0, from + Vector2.from_angle(turn + 0.17) * 1100.0]), PackedColorArray([Color(shine, 0.34), Color(shine, 0.0), Color(shine, 0.0)]))
	for i in 4:
		Look.band(_paper, size, size.x * (0.66 + i * 0.10), size.x * 0.022, Color(shine, 0.10 + i * 0.05))
	Look.shade(_paper, Rect2(0, 0, size.x, 70), Color("3c4451"), Color("0d1016"))
	Look.shade(_paper, Rect2(0, 506, size.x, 70), Color("232933"), Color("07090d"))
	_paper.draw_rect(Rect2(0, 70, size.x, 4), shine)
	_paper.draw_rect(Rect2(0, 502, size.x, 4), shine)


func _poster_words() -> void:
	if row.is_empty():
		return
	var club: Club = row[1]
	var man: Man = row[2]
	var font := _look.head_tilted
	Steel.chrome(_print, Rect2(36, 0, 700, 70), "THE %d BON SPORTS DRAFT" % world.year, font, 40)
	Steel.chrome(_print, Rect2(736, 0, 380, 70), "PICK %d" % row[0], font, 50, HORIZONTAL_ALIGNMENT_RIGHT, Steel.GOLD)
	if not _shown:
		Emblem.draw(_print, club, Rect2(SCREEN.x / 2.0 - 200, 88, 400, 400))
		Steel.chrome(_print, Rect2(36, 506, SCREEN.x - 72, 70), club.full().to_upper(), font, 50, HORIZONTAL_ALIGNMENT_CENTER)
		return
	Steel.chrome(_print, Rect2(500, 150, 420, 60), man.first.to_upper(), font, 50)
	Steel.chrome(_print, Rect2(500, 206, 420, 110), man.last.to_upper(), font, 96)
	_look.say(_print, Rect2(500, 320, 420, 44), _place.to_upper(), _look.head, 34, Steel.GOLD)
	Emblem.draw(_print, club, Rect2(500, 376, 116, 116))
	Steel.chrome(_print, Rect2(500, 506, SCREEN.x - 536, 70), club.full().to_upper(), font, 46)


## The words over the picture.
func _words(to: Canvas) -> void:
	if row.is_empty():
		to.draw_rect(Rect2(0, 0, 1280, 720), DARK)
		return
	_lower_third(to, row[1], row[2])
	_profile(to, row[1], row[2])
	if _cover > 0.0:
		_curtain(to, row[1])


static func _in(from: float, long: float, at: float) -> float:
	return 1.0 - pow(1.0 - clampf((at - from) / long, 0.0, 1.0), 3.0)


## Who picks, then whom: a steel emblem, a glass plate with the name, and two leaning strips.
func _lower_third(to: Canvas, club: Club, man: Man) -> void:
	var shine := bright(club)
	var color := Look.dark_enough(club.primary, 4.6)
	var named := clock > NAMED
	var font := _look.head_tilted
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
				Steel.chrome(to, Rect2(room.position + Vector2((1.0 - come) * 90.0, 0), room.size), man.full().to_upper(), font, 54, HORIZONTAL_ALIGNMENT_LEFT, Color(Steel.SILVER, come))
				Steel.sweep(to, glass.grow_individual(-26, 0, -26, 0), (clock - NAMED) / 0.9, 0.55)
				Steel.sweep(to, glass.grow_individual(-26, 0, -26, 0), fmod(maxf(clock - _arrives, 0.0), 5.0) / 1.1, 0.22)
			else:
				Steel.chrome(to, room, "THE %s SELECT..." % club.name.to_upper(), font, 42)
	# The strip above: when he is picked.
	var above := _in(0.95, 0.4, clock)
	if above > 0.0:
		var strip := Rect2(186, 538 + (1.0 - above) * 40.0, 330, 32)
		Steel.lean(to, strip, Color(Steel.SILVER, above), Color(Steel.DARK_SILVER, above))
		_look.say(to, Rect2(strip.position + Vector2(22, 0), Vector2(286, 32)), _when(), _look.head, 21 if _look.narrow else 17, Color(0.05, 0.07, 0.10, above), HORIZONTAL_ALIGNMENT_CENTER)
	# The strip below: what he plays and where he comes from, or who is talking.
	var below := _in(1.15 if not named else NAMED + 0.35, 0.45, clock)
	if below > 0.0:
		var strip := Rect2(138, 648 - (1.0 - below) * 30.0, 640, 32)
		Steel.lean(to, strip, Color(color.lightened(0.16), below), Color(color.darkened(0.30), below))
		_look.say(to, Rect2(strip.position + Vector2(62, 0), Vector2(550, 32)), "%s   |   From %s" % [_place, man.school if man.school != "" else man.from()] if named else "Commissioner Bon", _look.strong, 18 if _look.narrow else 16, Color(1, 1, 1, below))
	# The emblem drops in first, in its steel frame.
	var drops := _in(0.25, 0.4, clock)
	if drops > 0.0:
		var size := Vector2(128, 128) * lerpf(1.7, 1.0, drops)
		to.draw_set_transform(Vector2.ZERO)
		if drops > 0.5:
			Steel.crest(to, club, Rect2(Vector2(124, 608) - size / 2.0, size))


func _when() -> String:
	var clubs := world.clubs.size()
	if world.sport == Sport.BASEBALL and not world.slots.is_empty():
		return "%d DRAFT   PICK %d" % [world.year, row[0]]
	return "ROUND %d   PICK %d" % [(int(row[0]) - 1) / clubs + 1, row[0]]


## His card: overall, size and age, and his ratings, which rise one after the other.
func _profile(to: Canvas, club: Club, man: Man) -> void:
	var come := _in(_arrives - 0.3, 0.5, clock)
	if come <= 0.0:
		return
	var rises := clampf((clock - _arrives) / 1.3, 0.0, 1.0)
	var ball := world.sport == Sport.BASEBALL
	var narrow := _look.narrow
	var card := Rect2(44 - (1.0 - come) * 540.0, 74, 448, 442)
	to.draw_colored_polygon(Steel.outline(Rect2(card.position + Vector2(5, 7), card.size), Vector4(0, 26, 0, 26)), Color(0, 0, 0, 0.45))
	Steel.glass(to, card, Vector4(0, 26, 0, 26), 0.93)
	Steel.plate(to, Rect2(card.position, Vector2(card.size.x, 42)), Color("59626f"), Color("14181f"), Vector4(0, 26, 0, 0))
	Steel.beam(to, card.position + Vector2(1, 43), card.position + Vector2(card.size.x - 1, 43), bright(club), 2.0)
	Steel.chrome(to, Rect2(card.position + Vector2(18, 0), Vector2(250, 42)), "PLAYER PROFILE", _look.head_tilted, 25 if narrow else 20, HORIZONTAL_ALIGNMENT_LEFT, Steel.GOLD)
	_look.say(to, Rect2(card.position + Vector2(190, 0), Vector2(226, 42)), "Potential %s" % man.potential, _look.strong, 18 if narrow else 15, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	# Overall, on a red bar that fills.
	var at := card.position + Vector2(18, 56)
	var much := 1.0 - pow(1.0 - rises, 2.0)
	_look.say(to, Rect2(at, Vector2(90, 40)), "OVERALL", _look.head, 24 if narrow else 17, Color.WHITE)
	Steel.bar(to, Rect2(at + Vector2(96, 8), Vector2(238, 24)), man.overall / 99.0 * much, "red")
	Steel.chrome(to, Rect2(at + Vector2(340, -4), Vector2(74, 46)), str(roundi(man.overall * much)), _look.head, 48 if narrow else 38, HORIZONTAL_ALIGNMENT_RIGHT)
	# What can be measured.
	var facts: Array = [["Age", str(man.age)], ["Height", "%d'%d\"" % [man.height / 12, man.height % 12]], ["Weight", "%d" % man.weight]]
	if ball:
		facts.append_array([["Bats", man.bats], ["Throws", man.hand]])
	var step := (card.size.x - 36.0) / facts.size()
	for i in facts.size():
		var cell := Rect2(at + Vector2(i * step, 50), Vector2(step - 5, 58))
		Steel.plate(to, cell, Color("2b323e"), Color("0d1118"), Vector4(0, 8, 0, 0), Color(1, 1, 1, 0.16))
		_look.say(to, Rect2(cell.position + Vector2(0, 4), Vector2(cell.size.x, 30)), facts[i][1], _look.head, 27 if narrow else 20, Steel.YELLOW, HORIZONTAL_ALIGNMENT_CENTER)
		_look.say(to, Rect2(cell.position + Vector2(0, 34), Vector2(cell.size.x, 18)), facts[i][0], _look.label, 16 if narrow else 13, Color("c3ccd8"), HORIZONTAL_ALIGNMENT_CENTER)
	var room := Rect2(at + Vector2(0, 124), Vector2(card.size.x - 36.0, card.size.y - 218.0))
	if ball:
		Steel.columns(to, room, Ballplayer.wheel(man).map(func(one: Array) -> Array: return [one[0], one[1], one[1]]), rises, 14, 23)
	else:
		var rows := levels(world, man)
		var tall := room.size.y / rows.size()
		for i in rows.size():
			var line := Rect2(room.position + Vector2(0, i * tall), Vector2(room.size.x, tall))
			var value: int = rows[i][1]
			_look.say(to, Rect2(line.position, Vector2(166, tall)), rows[i][0], _look.label, 15, Color("d5dce6"))
			Steel.bar(to, Rect2(line.position + Vector2(172, tall / 2.0 - 6), Vector2(190, 12)), value / 99.0 * clampf(rises * 1.5 - i * 0.07, 0.0, 1.0))
			_look.say(to, line, str(value), _look.head, 20, Steel._tone(value), HORIZONTAL_ALIGNMENT_RIGHT)
	var says := "\"%s\"" % man.note if man.note != "" and not man.note.ends_with("?") else man.from()
	_look.say(to, Rect2(card.position + Vector2(34, card.size.y - 36), Vector2(card.size.x - 52, 28)), says, _look.body, 15 if narrow else 13, Color("aeb9c8"), HORIZONTAL_ALIGNMENT_RIGHT)


## The seven ratings that say most about a player of football or basketball.
static func levels(world_: World, man: Man) -> Array:
	if world_.sport == Sport.BASKETBALL:
		return Hoops.groups(man)
	var found: Array = []
	for name: String in Gridder.main(man.place, 9):
		if man.ratings.has(name) and found.size() < 7:
			found.append([name, man.ratings[name]])
	return found


## The curtain between two picks: leaning sheets of steel in the color of the team run across the picture.
func _curtain(to: Canvas, club: Club) -> void:
	var color := Look.dark_enough(club.primary, 5.0)
	var open := smoothstep(0.0, 1.0, 1.0 - _cover)
	var far := 1280.0 + 720.0 * 0.35
	for layer: Array in [[0.0, Steel.DARK_SILVER, Color("4a5361")], [0.07, bright(club), bright(club).darkened(0.5)], [0.10, color.lightened(0.10), color.darkened(0.55)]]:
		var from := -260.0 + (far + 560.0) * (open - float(layer[0]) * (1.0 - open)) if not _shuts else -260.0
		var end := far + 260.0 if not _shuts else -260.0 + (far + 560.0) * (1.0 - open - float(layer[0]) * open)
		if end - from < 4.0 or from > far:
			continue
		var x := 720.0 * 0.35
		Steel.shade(to, PackedVector2Array([Vector2(from + x, 0), Vector2(end + x, 0), Vector2(end, 720), Vector2(from, 720)]), layer[1], layer[2])
	if open < 0.45:
		var size := 300.0 * (1.0 - open * 0.8)
		Steel.crest(to, club, Rect2(Vector2(640, 350) - Vector2.ONE * size / 2.0, Vector2.ONE * size))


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
