class_name Gallery
extends Node3D
## The collection on the first page: every game is a box that stands on a shining floor in front of its own arena. The
## chosen box comes forward. Opened, it turns and moves to the left, and the page beside it tells about the game.

signal chosen(number: int)
signal pressed(number: int)

const BOX := Vector3(1.60, 2.0, 0.34)
const GOLD := Color(1.0, 0.80, 0.10)
const SPINE := Color(0.022, 0.032, 0.075)
## How fast a box goes to its place: this share of the way is left after a second.
const LEFT_OVER := 0.0009
## What each floor shines like: its color, and how much of the boxes can be seen in it.
const FLOORS := {"hockey": [Color(0.16, 0.24, 0.42), 0.46], "baseball": [Color(0.05, 0.15, 0.07), 0.26], "football": [Color(0.04, 0.13, 0.06), 0.26], "basketball": [Color(0.30, 0.16, 0.06), 0.40]}

var at := 0
var open := false
## The boxes may be pressed. Off while another page covers them.
var awake := true

var _font: Font
var _boxes: Array[Node3D] = []
var _twins: Array[Node3D] = []
var _glows: Array[MeshInstance3D] = []
var _kinds: Array[String] = []
var _halo: MeshInstance3D
var _camera: Camera3D
var _wall: ShaderMaterial
var _floor: ShaderMaterial
var _pictures := {}
var _mix := 1.0
var _time := 0.0
var _tint := Color(0.16, 0.24, 0.42)
var _shine := 0.46


## `games` are { title, kind, cover }: kind is the sport its arena is from, cover a Texture2D or null.
func build(games: Array[Dictionary], font: Font, first: int) -> void:
	_font = font
	at = first
	_surroundings()
	for i in games.size():
		_kinds.append(games[i]["kind"])
		var box := _box(games[i], false)
		var twin := _box(games[i], true)
		var glow := MeshInstance3D.new()
		var shell := BoxMesh.new()
		shell.size = BOX + Vector3.ONE * 0.045
		glow.mesh = shell
		var gold := StandardMaterial3D.new()
		gold.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		gold.albedo_color = Color(1.9, 1.35, 0.16)
		# Only its far sides are drawn, so that it is a line around the box.
		gold.cull_mode = BaseMaterial3D.CULL_FRONT
		glow.material_override = gold
		box.add_child(glow)
		_glows.append(glow)
		add_child(box)
		# What the floor shows: the same box upside down below it.
		add_child(twin)
		_boxes.append(box)
		_twins.append(twin)
	_paint_wall(_kinds[at])
	_mix = 1.0
	_place(1.0)


func go_to(number: int) -> void:
	number = clampi(number, 0, _boxes.size() - 1)
	if number == at:
		return
	at = number
	_paint_wall(_kinds[at])
	chosen.emit(at)


## The box under this place of the picture, or -1.
func under(spot: Vector2) -> int:
	var from := _camera.project_ray_origin(spot)
	var way := _camera.project_ray_normal(spot)
	var best := -1
	var nearest := INF
	for i in _boxes.size():
		var back := _boxes[i].global_transform.affine_inverse()
		var hit: Variant = AABB(-BOX / 2.0, BOX).intersects_ray(back * from, back.basis * way)
		if hit != null and _boxes[i].visible:
			var far := from.distance_to(_boxes[i].global_transform * (hit as Vector3))
			if far < nearest:
				nearest = far
				best = i
	return best


func _process(delta: float) -> void:
	_time += delta
	_place(1.0 - pow(LEFT_OVER, minf(delta, 0.1)))
	_mix = minf(_mix + delta * 1.8, 1.0)
	_wall.set_shader_parameter("mixed", smoothstep(0.0, 1.0, _mix))
	_wall.set_shader_parameter("time", _time)


## Moves every box this share of the way to where it belongs.
func _place(share: float) -> void:
	for i in _boxes.size():
		var away := i - at
		var side := signf(away)
		var to := Vector3(side * (0.36 + 1.33 * absf(away)), 0.0, -1.3)
		# On both sides the spines face outward, and the chosen box shows its own on the left.
		var turned := -side * 0.58 - atan(to.x / 10.9)
		var big := 0.92
		if away == 0:
			to = Vector3(0, 0.0, 0.35)
			turned = 0.36
			big = 1.13
		if open:
			if away == 0:
				to = Vector3(-1.52, 0.0, 0.95)
				turned = 0.66 + sin(_time * 0.7) * 0.06
				big = 1.0
			else:
				to += Vector3(side * 7.5 - 1.0, 0, -1.5)
		var box := _boxes[i]
		box.position = box.position.lerp(to, share)
		box.rotation.y = lerp_angle(box.rotation.y, turned, share)
		var size_now := lerpf(box.scale.x, big, share)
		box.scale = Vector3.ONE * size_now
		box.position.y = BOX.y / 2.0 * size_now + 0.02
		var twin := _twins[i]
		twin.position = box.position * Vector3(1, -1, 1)
		twin.rotation.y = box.rotation.y
		twin.scale = Vector3.ONE * size_now
		_glows[i].visible = away == 0 and not open
		# The spine of a box on the right is on its right.
		for one: Node3D in [box, twin]:
			(one.get_node("Left") as Node3D).visible = box.rotation.y > -0.02
			(one.get_node("Right") as Node3D).visible = box.rotation.y <= -0.02
	var front := _boxes[at]
	_halo.visible = not open
	_halo.position = front.position + Vector3(0, 0, -0.45)
	_halo.scale = Vector3.ONE * front.scale.x
	var to_see := Vector3(0, 1.58, 7.0) if open else Vector3(0, 1.55, 9.6)
	_camera.position = _camera.position.lerp(to_see, share)
	var wanted: Array = FLOORS.get(_kinds[at], FLOORS["hockey"])
	_tint = _tint.lerp(wanted[0], share)
	_shine = lerpf(_shine, wanted[1], share)
	_floor.set_shader_parameter("tint", _tint)
	_floor.set_shader_parameter("shine", _shine)


# --- Making it ---

func _box(game: Dictionary, upside_down: bool) -> Node3D:
	var box := Node3D.new()
	var turn := -1.0 if upside_down else 1.0
	var inside := Node3D.new()
	inside.scale.y = turn
	box.add_child(inside)
	var body := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = BOX
	body.mesh = mesh
	var card := StandardMaterial3D.new()
	card.albedo_color = SPINE
	card.roughness = 0.42
	card.metallic_specular = 0.6
	card.cull_mode = BaseMaterial3D.CULL_DISABLED
	if upside_down:
		card.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	body.material_override = card
	inside.add_child(body)
	# A light edge all around, like worn cardboard.
	for x: float in [-0.5, 0.5]:
		for z: float in [-0.5, 0.5]:
			_edge(inside, Vector3(0.008, BOX.y, 0.008), Vector3(BOX.x * x, 0, BOX.z * z))
	for y: float in [-0.5, 0.5]:
		_edge(inside, Vector3(BOX.x, 0.008, 0.008), Vector3(0, BOX.y * y, BOX.z / 2.0))
		for x: float in [-0.5, 0.5]:
			_edge(inside, Vector3(0.008, 0.008, BOX.z), Vector3(BOX.x * x, BOX.y * y, 0))
	var front := MeshInstance3D.new()
	var sheet := QuadMesh.new()
	sheet.size = Vector2(BOX.x, BOX.y)
	front.mesh = sheet
	front.position.z = BOX.z / 2.0 + 0.003
	var print_of := StandardMaterial3D.new()
	print_of.albedo_texture = game["cover"]
	print_of.albedo_color = Color.WHITE if game["cover"] else SPINE
	print_of.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	print_of.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	print_of.cull_mode = BaseMaterial3D.CULL_DISABLED
	front.material_override = print_of
	inside.add_child(front)
	for side: float in [-1.0, 1.0]:
		var spine := Node3D.new()
		spine.name = "Left" if side < 0.0 else "Right"
		spine.position.x = side * (BOX.x / 2.0 + 0.004)
		spine.rotation.y = side * PI / 2.0
		inside.add_child(spine)
		_write(spine, "BON\nSPORTS", 30, Vector3(0, BOX.y * 0.415, 0), 0.0)
		_write(spine, str(game["title"]).to_upper(), 64, Vector3(0, -BOX.y * 0.09, 0), -PI / 2.0)
	if upside_down:
		# Nodes are looked up by name from the box itself.
		pass
	for name_of: String in ["Left", "Right"]:
		var spine := inside.get_node(name_of)
		inside.remove_child(spine)
		var holder := Node3D.new()
		holder.name = name_of
		holder.scale.y = turn
		box.add_child(holder)
		holder.add_child(spine)
	return box


func _edge(where: Node3D, size_of: Vector3, spot: Vector3) -> void:
	var line := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size_of
	line.mesh = mesh
	line.position = spot
	var light := StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.albedo_color = Color(0.50, 0.56, 0.68)
	light.cull_mode = BaseMaterial3D.CULL_DISABLED
	line.material_override = light
	where.add_child(line)


func _write(where: Node3D, text: String, size_of: int, spot: Vector3, turned: float) -> void:
	var label := Label3D.new()
	label.text = text
	label.font = _font
	label.font_size = size_of * 2
	label.outline_size = 0
	label.pixel_size = 0.00155
	label.line_spacing = -18
	label.position = spot
	label.rotation.z = turned
	label.modulate = Color(0.95, 0.96, 1.0)
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	# A long name is made to fit.
	var wide := _font.get_string_size(text.get_slice("\n", text.count("\n")), HORIZONTAL_ALIGNMENT_LEFT, -1, size_of * 2).x * label.pixel_size
	var room := BOX.y * 0.70 if turned != 0.0 else BOX.z * 0.80
	if wide > room:
		label.pixel_size *= room / wide
	where.add_child(label)


func _surroundings() -> void:
	get_viewport().msaa_3d = Viewport.MSAA_4X
	_halo = MeshInstance3D.new()
	var ring := QuadMesh.new()
	ring.size = Vector2(4, 4)
	_halo.mesh = ring
	var light := ShaderMaterial.new()
	light.shader = preload("res://looks/halo.gdshader")
	_halo.material_override = light
	add_child(_halo)
	_camera = Camera3D.new()
	_camera.fov = 30.0
	_camera.position = Vector3(0, 1.55, 9.6)
	_camera.v_offset = -0.52
	add_child(_camera)
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color(0.01, 0.015, 0.04)
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color(0.55, 0.65, 0.95)
	air.ambient_light_energy = 0.7
	air.glow_enabled = true
	air.glow_intensity = 0.55
	air.glow_bloom = 0.0
	air.glow_hdr_threshold = 1.15
	var world := WorldEnvironment.new()
	world.environment = air
	add_child(world)
	var lamp := DirectionalLight3D.new()
	lamp.rotation_degrees = Vector3(-35, 25, 0)
	lamp.light_energy = 1.3
	add_child(lamp)
	var wall := MeshInstance3D.new()
	var sheet := QuadMesh.new()
	sheet.size = Vector2(19.5, 7.6)
	wall.mesh = sheet
	wall.position = Vector3(0, 3.1, -9)
	_wall = ShaderMaterial.new()
	_wall.shader = preload("res://looks/wall.gdshader")
	wall.material_override = _wall
	add_child(wall)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(40, 24)
	ground.mesh = plane
	ground.position.z = 2.9
	_floor = ShaderMaterial.new()
	_floor.shader = preload("res://looks/floor.gdshader")
	# After the boxes below it, which are to be seen through it.
	_floor.render_priority = 1
	ground.material_override = _floor
	add_child(ground)


func _paint_wall(kind: String) -> void:
	var old: Variant = _wall.get_shader_parameter("after")
	if not _pictures.has(kind):
		var file := "res://looks/%s.webp" % kind
		_pictures[kind] = load(file) if ResourceLoader.exists(file) else null
	if old == _pictures[kind] and old != null:
		return
	_wall.set_shader_parameter("before", old if old else _pictures[kind])
	_wall.set_shader_parameter("after", _pictures[kind])
	_mix = 0.0
