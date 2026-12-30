class_name Jumbotron
extends Node3D
## The scoreboard over the middle of the court: a live picture on the long sides, all the numbers on the short ones, ribbons that
## run around the top and the bottom, and small screens underneath for the benches. Give it new numbers with `show_data`.

## Half the length and width of the body, and how much its corners are cut off.
const HALF := Vector2(3.95, 2.75)
const CUT := 0.95
const HIGH := 3.5
const VIDEO := Vector2i(1280, 640)
const STATS := Vector2i(1000, 860)

## What the live picture follows, or null for a slow look around the court.
var follow: Node3D
var data := {}
var _boards: Array[ScoreBoard] = []
var _views: Array[SubViewport] = []
var _live: SubViewport
var _camera: Camera3D
var _time := 0.0
var _frame := 0


static func make(school: String, color: Color, second: Color, sponsors: Array) -> Jumbotron:
	var made := Jumbotron.new()
	made._build(school, color, second, sponsors)
	return made


## Numbers for before a game, in the form that ScoreBoard draws.
static func empty_data(home: String, home_color: Color, home_ink: Color, away := "Guest", away_color := Color(0.25, 0.27, 0.32), away_ink := Color.WHITE) -> Dictionary:
	var made := {"clock": "20:00", "period": "1st half", "ball": 0}
	for side: Array in [["home", home, home_color, home_ink], ["away", away, away_color, away_ink]]:
		made[side[0]] = {"name": side[1], "color": "#" + (side[2] as Color).to_html(false), "ink": "#" + (side[3] as Color).to_html(false), "points": 0, "fouls": 0, "timeouts": 4, "players": []}
	return made


func show_data(new_data: Dictionary) -> void:
	data = new_data
	for board in _boards:
		board.data = data
		board.queue_redraw()
	for view in _views:
		view.render_target_update_mode = SubViewport.UPDATE_ONCE


func _build(school: String, color: Color, second: Color, sponsors: Array) -> void:
	var ink := CourtPrints.ink_on(color, second)
	data = empty_data(school, color, ink)
	var dark := Build.paint(Color(0.035, 0.038, 0.045), 0.5, 0.2)
	var trim := Build.paint(Color(0.42, 0.44, 0.48), 0.35, 0.5)
	var glow := Build.paint(color.lerp(Color.WHITE, 0.25), 0.4, 0.0, 1.4)
	_prism(HALF, HIGH, 0.0, dark)

	# The live picture, taken by a camera of its own at half the usual rate.
	_live = SubViewport.new()
	_live.size = Vector2i(1024, 390)
	_live.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_live.msaa_3d = Viewport.MSAA_2X
	_camera = Camera3D.new()
	_camera.fov = 26.0
	_live.add_child(_camera)
	add_child(_live)
	var video := _screen(ScoreBoard.Kind.VIDEO, VIDEO)
	var picture := TextureRect.new()
	picture.texture = _live.get_texture()
	picture.size = Vector2(VIDEO.x, VIDEO.y * 0.76)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.show_behind_parent = true
	_boards[0].add_child(picture)
	var numbers := _screen(ScoreBoard.Kind.STATS, STATS)
	var small := _screen(ScoreBoard.Kind.SMALL, Vector2i(900, 200))

	var long := (HALF.x - CUT) * 2.0
	var short := (HALF.y - CUT) * 2.0
	for turn in 4:
		var face := Node3D.new()
		face.rotation.y = turn * PI / 2.0
		add_child(face)
		var is_long := turn % 2 == 0
		var out := HALF.y if is_long else HALF.x
		var size := Vector2(long, HIGH - 0.3) if is_long else Vector2(short, HIGH - 0.3)
		# The screens lean a little towards the floor, with a frame around them.
		var panel := Node3D.new()
		panel.position = Vector3(0, 0, out + 0.17)
		panel.rotation.x = deg_to_rad(4.0)
		face.add_child(panel)
		Build.box(panel, Vector3(size.x + 0.16, size.y + 0.16, 0.16), Vector3(0, 0, -0.085), dark)
		_quad(panel, size, Vector3.ZERO, _led(video if is_long else numbers, Vector2(VIDEO if is_long else STATS) * 0.6, 1.45))
		for edge: float in [-1.0, 1.0]:
			Build.box(panel, Vector3(0.035, size.y + 0.16, 0.05), Vector3(edge * (size.x / 2.0 + 0.09), 0, 0.0), trim)
		# Underneath, for the players on the benches.
		var under := Node3D.new()
		under.position = Vector3(0, -HIGH / 2.0 - 1.16, out - 0.08)
		under.rotation.x = deg_to_rad(48.0)
		face.add_child(under)
		var under_size := Vector2(3.6 if is_long else 2.6, 0.8 if is_long else 0.578)
		Build.box(under, Vector3(under_size.x + 0.1, under_size.y + 0.1, 0.1), Vector3(0, 0, -0.055), dark)
		_quad(under, under_size, Vector3.ZERO, _led(small, Vector2(540, 120), 1.3))
		# The cut corners carry loudspeakers.
		var corner := Node3D.new()
		var way := Vector3(HALF.x - CUT / 2.0, 0, HALF.y - CUT / 2.0) * (Vector3(1, 1, 1) if turn == 0 else (Vector3(1, 1, -1) if turn == 1 else (Vector3(-1, 1, -1) if turn == 2 else Vector3(-1, 1, 1))))
		corner.position = way
		corner.rotation.y = atan2(signf(way.x), signf(way.z))
		add_child(corner)
		for i in 7:
			var box := Build.box(corner, Vector3(0.95, 0.37, 0.4), Vector3(0, 1.26 - i * 0.42, 0.12 - i * i * 0.008), dark)
			box.rotation.x = deg_to_rad(i * 3.2)
			Build.box(box, Vector3(0.86, 0.27, 0.02), Vector3(0, 0, 0.2), Build.paint(Color(0.10, 0.105, 0.12), 0.95))
			Build.box(box, Vector3(0.95, 0.018, 0.02), Vector3(0, -0.16, 0.205), glow)

	# The ribbons.
	var names: Array = []
	for i in 4:
		var sponsor: Dictionary = sponsors[i % sponsors.size()] if not sponsors.is_empty() else {"name": school}
		names.append([sponsor["name"], sponsor.get("color", "#16181d"), sponsor.get("ink", "#ffffff")])
	var words := [[school, color.to_html(false), ink.to_html(false)], ["Defense!", ink.to_html(false), color.to_html(false)], [school, color.to_html(false), ink.to_html(false)], ["Get loud!", ink.to_html(false), color.to_html(false)]]
	_ribbon(words, HALF + Vector2(0.62, 0.62), 0.92, HIGH / 2.0 + 0.62, 0.02, dark, trim)
	_ribbon(names, HALF + Vector2(0.42, 0.42), 0.62, -HIGH / 2.0 - 0.45, -0.025, dark, trim)
	_prism(HALF + Vector2(0.3, 0.3), 0.07, HIGH / 2.0 + 0.1, glow)
	_prism(HALF - Vector2(0.75, 0.75), 0.7, -HIGH / 2.0 - 1.1, dark)
	_rig(dark, trim)


## A 2D picture of a kind. The first one of each kind is shared by all screens that show it.
func _screen(kind: ScoreBoard.Kind, size: Vector2i, strip: Array = []) -> SubViewport:
	var view := SubViewport.new()
	view.size = size
	view.disable_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	var board := ScoreBoard.new()
	board.kind = kind
	board.size = size
	board.data = data
	board.strip = strip
	view.add_child(board)
	add_child(view)
	if kind != ScoreBoard.Kind.RIBBON:
		_boards.append(board)
		_views.append(view)
	return view


func _led(view: SubViewport, lights: Vector2, power: float, runs := 0.0) -> ShaderMaterial:
	var look := ShaderMaterial.new()
	look.shader = load("res://court/led.gdshader")
	look.set_shader_parameter("picture", view.get_texture())
	look.set_shader_parameter("lights", lights)
	look.set_shader_parameter("power", power)
	look.set_shader_parameter("runs", runs)
	return look


func _quad(parent: Node, size: Vector2, at: Vector3, look: Material) -> void:
	var quad := QuadMesh.new()
	quad.size = size
	Build.mesh(parent, quad, at, look).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The corners of the eight-sided outline, going around.
static func _outline(half: Vector2) -> PackedVector2Array:
	var x := half.x
	var z := half.y
	var c := CUT
	return PackedVector2Array([Vector2(-x + c, z), Vector2(x - c, z), Vector2(x, z - c), Vector2(x, -z + c), Vector2(x - c, -z), Vector2(-x + c, -z), Vector2(-x, -z + c), Vector2(-x, z - c)])


## A closed body with eight sides.
func _prism(half: Vector2, high: float, y: float, material: Material) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring := _outline(half)
	for i in ring.size():
		var a := ring[i]
		var b := ring[(i + 1) % ring.size()]
		var out := Vector3(b.y - a.y, 0, a.x - b.x).normalized() * -1.0
		_side(tool, a, b, y - high / 2.0, y + high / 2.0, out, 0.0, 1.0)
		for top: float in [1.0, -1.0]:
			tool.set_normal(Vector3(0, top, 0))
			var level := y + top * high / 2.0
			var points := [Vector3(0, level, 0), Vector3(b.x, level, b.y), Vector3(a.x, level, a.y)]
			if top > 0.0:
				points.reverse()
			for point: Vector3 in points:
				tool.add_vertex(point)
	var body := Build.mesh(self, tool.commit(), Vector3.ZERO, material)
	(body.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED


static func _side(tool: SurfaceTool, a: Vector2, b: Vector2, low: float, high: float, out: Vector3, from: float, to: float) -> void:
	tool.set_normal(out)
	for corner: Array in [[a, high, from, 0.0], [b, high, to, 0.0], [b, low, to, 1.0], [a, high, from, 0.0], [b, low, to, 1.0], [a, low, from, 1.0]]:
		tool.set_uv(Vector2(corner[2], corner[3]))
		tool.add_vertex(Vector3(corner[0].x, corner[1], corner[0].y))


## Words that run around all eight sides. The picture repeats a whole number of times, so it never jumps.
func _ribbon(strip: Array, half: Vector2, high: float, y: float, runs: float, dark: Material, trim: Material) -> void:
	_prism(half - Vector2(0.03, 0.03), high + 0.1, y, dark)
	_prism(half + Vector2(0.02, 0.02), 0.03, y + high / 2.0 + 0.04, trim)
	_prism(half + Vector2(0.02, 0.02), 0.03, y - high / 2.0 - 0.04, trim)
	var ring := _outline(half)
	var around := 0.0
	for i in ring.size():
		around += ring[i].distance_to(ring[(i + 1) % ring.size()])
	var view := _screen(ScoreBoard.Kind.RIBBON, Vector2i(2048, 96), strip)
	var times := maxf(roundf(around / (high * 2048.0 / 96.0)), 1.0)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var at := 0.0
	for i in ring.size():
		var a := ring[i]
		var b := ring[(i + 1) % ring.size()]
		var next := at + a.distance_to(b) / around * times
		_side(tool, a, b, y - high / 2.0, y + high / 2.0, Vector3(b.y - a.y, 0, a.x - b.x).normalized() * -1.0, at, next)
		at = next
	Build.mesh(self, tool.commit(), Vector3.ZERO, _led(view, Vector2(1024, 48), 1.25, runs)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The steel it hangs from: a square of trusses, chains and cables up to the roof.
func _rig(dark: Material, trim: Material) -> void:
	var y := HIGH / 2.0 + 1.75
	for side: float in [-1.0, 1.0]:
		for part: Array in [[Vector3(-3.2, y, side * 1.7), Vector3(3.2, y, side * 1.7)], [Vector3(side * 3.0, y, -1.9), Vector3(side * 3.0, y, 1.9)]]:
			var from: Vector3 = part[0]
			var to: Vector3 = part[1]
			var lift := Vector3(0, 0.36, 0)
			Build.bar(self, from, to, 0.03, trim)
			Build.bar(self, from + lift, to + lift, 0.03, trim)
			var count := int(from.distance_to(to) / 0.45)
			for i in count:
				var a := from.lerp(to, float(i) / count)
				var b := from.lerp(to, float(i + 1) / count)
				Build.bar(self, a + (lift if i % 2 == 0 else Vector3.ZERO), b + (Vector3.ZERO if i % 2 == 0 else lift), 0.016, trim)
		for x: float in [-3.0, 3.0]:
			Build.bar(self, Vector3(x, HIGH / 2.0 + 0.9, side * 1.7), Vector3(x, y + 0.2, side * 1.7), 0.025, trim)
			Build.box(self, Vector3(0.3, 0.42, 0.3), Vector3(x, y + 0.75, side * 1.7), dark)
			Build.bar(self, Vector3(x, y + 0.3, side * 1.7), Vector3(x, 6.6, side * 1.7), 0.018, trim)
	Build.bar(self, Vector3(0.5, HIGH / 2.0 + 1.0, 0), Vector3(0.5, 6.6, 0), 0.07, dark)


## Whether whoever watches can see any of it.
func _is_seen() -> bool:
	var watching := get_viewport().get_camera_3d()
	if watching == null:
		return false
	var half := Vector3(HALF.x + 0.4, HIGH / 2.0 + 0.3, HALF.y + 0.4)
	for side: Plane in watching.get_frustum():
		if side.distance_to(global_position) > half.dot(side.normal.abs()):
			return false
	return true


func _process(delta: float) -> void:
	_time += delta
	_frame += 1
	# The live picture draws the whole gym once more, so only while somebody sees it.
	if _frame > 4 and not _is_seen():
		return
	var goal := Vector3(sin(_time * 0.12) * 6.0, 1.2, 0)
	if is_instance_valid(follow):
		goal = follow.global_position
	var from := Vector3(goal.x * 0.75, 3.4, 13.5)
	_camera.look_at_from_position(from, goal)
	if _frame % 2 == 0:
		_live.render_target_update_mode = SubViewport.UPDATE_ONCE
		_views[0].render_target_update_mode = SubViewport.UPDATE_ONCE
