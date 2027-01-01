class_name Crowd
extends Node3D
## The people in the seats. They cost nearly nothing: everybody is the same few triangles, and crowd.gdshader makes them sit, clap and
## get up. cheer() is all that the game tells them.

const SHADER := preload("res://court/crowd.gdshader")
const SHIRT := 0.0
const LEGS := 0.25
const SKIN := 0.5
const HAIR := 0.75
const SHOES := 1.0
## Every joint of a person: where it is when he sits, stands, and stands with his arms up.
const PELVIS := [Vector3(0, 0.47, -0.08), Vector3(0, 0.88, 0.12), Vector3(0, 0.88, 0.12)]
const WAIST := [Vector3(0, 0.66, -0.11), Vector3(0, 1.08, 0.13), Vector3(0, 1.08, 0.13)]
const CHEST := [Vector3(0, 0.90, -0.09), Vector3(0, 1.32, 0.12), Vector3(0, 1.32, 0.12)]
const NECK := [Vector3(0, 1.045, -0.07), Vector3(0, 1.465, 0.11), Vector3(0, 1.465, 0.12)]
const CHIN := [Vector3(0, 1.12, -0.05), Vector3(0, 1.54, 0.12), Vector3(0, 1.54, 0.13)]
const HEAD := [Vector3(0, 1.225, -0.03), Vector3(0, 1.645, 0.14), Vector3(0, 1.65, 0.13)]
const HIP := [Vector3(0.085, 0.50, -0.06), Vector3(0.085, 0.90, 0.12), Vector3(0.085, 0.90, 0.12)]
const KNEE := [Vector3(0.12, 0.53, 0.35), Vector3(0.10, 0.49, 0.15), Vector3(0.10, 0.49, 0.15)]
const ANKLE := [Vector3(0.12, 0.09, 0.37), Vector3(0.11, 0.09, 0.11), Vector3(0.11, 0.09, 0.11)]
const TOE := [Vector3(0.14, 0.04, 0.52), Vector3(0.13, 0.04, 0.27), Vector3(0.13, 0.04, 0.27)]
const SHOULDER := [Vector3(0.175, 0.99, -0.08), Vector3(0.175, 1.41, 0.12), Vector3(0.18, 1.44, 0.12)]
const ELBOW := [Vector3(0.245, 0.74, 0.02), Vector3(0.24, 1.14, 0.09), Vector3(0.28, 1.66, 0.19)]
const HAND := [Vector3(0.10, 0.62, 0.22), Vector3(0.17, 0.98, 0.26), Vector3(0.22, 1.93, 0.21)]

var people := 0
var _look := ShaderMaterial.new()
var _joy := Vector2.ZERO
var _loud := Vector2.ZERO
var _holds := Vector2.ZERO
var _now := 0.0

static var _shapes := {}


## Fills these seats. share is how many of them are taken. The same seed always seats the same people.
static func make(seats: Array[Transform3D], colors: Array[Color], share: float, seed_number: int) -> Crowd:
	var made := Crowd.new()
	made._look.shader = SHADER
	var luck := RandomNumberGenerator.new()
	luck.seed = seed_number
	# In blocks, so that what the camera doesn't see isn't drawn.
	var blocks := {}
	for seat in seats:
		if luck.randf() > share:
			continue
		var at := seat.origin
		var kind := 0
		if at.x > 7.0 and at.z < -9.0 and at.y > 1.2:
			kind = 1
		elif at.x < -19.0 and at.y < 2.6:
			kind = 2
		elif luck.randf() < 0.03:
			kind = 1
		var shirt := made._shirt(kind, colors, luck)
		var near := at.y < 2.1
		var key := "%d/%d/%s" % [roundi(at.x / 11.0), signi(roundi(at.z / 11.0)), near]
		if not blocks.has(key):
			blocks[key] = PackedFloat32Array()
		var size := luck.randf_range(0.90, 1.07)
		var broad := size * luck.randf_range(0.92, 1.16)
		var turn := seat.basis.rotated(Vector3.UP, luck.randf_range(-0.10, 0.10))
		var x := turn.x * broad
		var y := turn.y * size
		var z := turn.z * size
		var list: PackedFloat32Array = blocks[key]
		list.append_array([x.x, y.x, z.x, at.x + luck.randf_range(-0.03, 0.03), x.y, y.y, z.y, at.y, x.z, y.z, z.z, at.z, shirt.r, shirt.g, shirt.b, luck.randf_range(0.001, 0.999) + kind])
		blocks[key] = list
	for key: String in blocks:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_custom_data = true
		many.mesh = person(key.ends_with("true"))
		many.instance_count = (blocks[key] as PackedFloat32Array).size() / 16
		many.buffer = blocks[key]
		made.people += many.instance_count
		var shown := MultiMeshInstance3D.new()
		shown.multimesh = many
		shown.material_override = made._look
		shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shown.extra_cull_margin = 0.8
		made.add_child(shown)
	return made


## What somebody wears, as the light sees it. colors are the home team's two and then the visitors'.
func _shirt(kind: int, colors: Array[Color], luck: RandomNumberGenerator) -> Color:
	var first: Color = colors[2 if kind == 1 else 0]
	var second: Color = colors[3 if kind == 1 else 1]
	var roll := luck.randf()
	var color: Color
	if kind == 2:
		color = first if roll < 0.72 else (second if roll < 0.86 else Color("d8d8d4"))
	elif roll < (0.60 if kind == 1 else 0.36):
		color = first
	elif roll < (0.75 if kind == 1 else 0.48):
		color = second
	elif roll < 0.62:
		color = Color("c9c9c4")
	else:
		color = [Color("202126"), Color("33363d"), Color("5b616b"), Color("1f2c44"), Color("4c3a30"), Color("6e2f2f"), Color("7d7466"), Color("38503f"), Color("7f93ab")][luck.randi() % 9]
	return color.srgb_to_linear() * luck.randf_range(0.62, 0.90)


## How glad the people of one side are, from 0 to 1, and for how many seconds. side 2 is everybody.
func cheer(side: int, much: float, seconds := 2.0) -> void:
	for i in 2:
		if (side == i or side == 2) and much >= _loud[i]:
			_loud[i] = much
			_holds[i] = seconds


## time is what went by. nerves are 1 in the last minutes of a close game.
func advance(time: float, nerves := 0.0) -> void:
	if time <= 0.0:
		return
	_now += minf(time, 0.1)
	for i in 2:
		_holds[i] = maxf(_holds[i] - time, 0.0)
		if _holds[i] <= 0.0:
			_loud[i] = move_toward(_loud[i], nerves * 0.32, time * 0.45)
		_joy[i] = move_toward(_joy[i], _loud[i], time * (3.0 if _loud[i] > _joy[i] else 0.6))
	_look.set_shader_parameter("joy", _joy)
	_look.set_shader_parameter("now", _now)
	_look.set_shader_parameter("tense", nerves)


# --- One person ---

static func person(near: bool) -> ArrayMesh:
	if _shapes.has(near):
		return _shapes[near]
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	made.set_custom_format(0, SurfaceTool.CUSTOM_RGB_FLOAT)
	made.set_custom_format(1, SurfaceTool.CUSTOM_RGB_FLOAT)
	var many := 8 if near else 6
	_tube(made, [PELVIS, WAIST, CHEST, NECK], [Vector2(0.155, 0.12), Vector2(0.145, 0.105), Vector2(0.178, 0.115), Vector2(0.095, 0.075)], [SHIRT, SHIRT, SHIRT, SHIRT], [0, 0, 0, 0], 1.0, many)
	_tube(made, [NECK, CHIN], [Vector2(0.052, 0.055), Vector2(0.050, 0.055)], [SKIN, SKIN], [0, 0], 1.0, many - 2)
	for side: float in [-1.0, 1.0]:
		_tube(made, [HIP, KNEE, ANKLE], [Vector2(0.082, 0.082), Vector2(0.060, 0.062), Vector2(0.046, 0.046)], [LEGS, LEGS, LEGS], [0, 0, 0], side, many - 2)
		_tube(made, [ANKLE, TOE], [Vector2(0.046, 0.05), Vector2(0.042, 0.035)], [SHOES, SHOES], [0, 0], side, many - 3)
		_tube(made, [SHOULDER, ELBOW], [Vector2(0.056, 0.060), Vector2(0.044, 0.044)], [SHIRT, SHIRT], [0.0, 0.3], side, many - 2)
		_tube(made, [ELBOW, HAND], [Vector2(0.040, 0.040), Vector2(0.032, 0.032)], [SKIN, SKIN], [0.5, 0.8], side, many - 3)
		_ball(made, HAND, Vector3(0.040, 0.040, 0.048), Vector3.ZERO, SKIN, 1.0, side, many - 3, 3)
	_ball(made, HEAD, Vector3(0.076, 0.112, 0.092), Vector3.ZERO, SKIN, 0.0, 1.0, many, 6 if near else 4)
	_ball(made, HEAD, Vector3(0.083, 0.085, 0.092), Vector3(0, 0.042, -0.020), HAIR, 0.0, 1.0, many, 5 if near else 4)
	_shapes[near] = made.commit()
	return _shapes[near]


static func _put(made: SurfaceTool, places: Array, normal: Vector3, part: float, arm: float) -> void:
	made.set_color(Color(part, arm, 0))
	made.set_normal(normal.normalized())
	made.set_custom(0, Color(places[1].x, places[1].y, places[1].z))
	made.set_custom(1, Color(places[2].x, places[2].y, places[2].z))
	made.add_vertex(places[0])


## A limb from joint to joint. side -1 is the one on the other side.
static func _tube(made: SurfaceTool, joints: Array, thick: Array, parts: Array, arms: Array, side: float, sides: int) -> void:
	var over := Vector3(side, 1, 1)
	for j in joints.size() - 1:
		for s in sides:
			var corners: Array = []
			for k: Vector2i in [Vector2i(j, s), Vector2i(j + 1, s), Vector2i(j + 1, s + 1), Vector2i(j, s + 1)]:
				var places: Array = []
				var normal := Vector3.UP
				for p in 3:
					var from: Vector3 = joints[maxi(k.x - 1, 0)][p] * over
					var to: Vector3 = joints[mini(k.x + 1, joints.size() - 1)][p] * over
					var along := (to - from).normalized()
					var x := (Vector3.RIGHT - along * along.x).normalized()
					var z := x.cross(along)
					var a := TAU * k.y / sides
					var out := x * cos(a) * (thick[k.x] as Vector2).x + z * sin(a) * (thick[k.x] as Vector2).y
					places.append(joints[k.x][p] * over + out)
					if p == 0:
						normal = out
				corners.append([places, normal, parts[k.x], arms[k.x]])
			for c: int in [0, 1, 2, 0, 2, 3]:
				_put(made, corners[c][0], corners[c][1], corners[c][2], corners[c][3])


static func _ball(made: SurfaceTool, joint: Array, size: Vector3, off: Vector3, part: float, arm: float, side: float, sides: int, rings: int) -> void:
	for ring in rings:
		for s in sides:
			for k: Vector2i in [Vector2i(ring, s), Vector2i(ring + 1, s), Vector2i(ring + 1, s + 1), Vector2i(ring, s), Vector2i(ring + 1, s + 1), Vector2i(ring, s + 1)]:
				var up := float(k.x) / rings * PI - PI / 2.0
				var turn := float(k.y) / sides * TAU
				var way := Vector3(cos(up) * cos(turn), sin(up), cos(up) * sin(turn))
				var places: Array = []
				for p in 3:
					places.append((joint[p] as Vector3) * Vector3(side, 1, 1) + off + way * size)
				_put(made, places, way / size, part, arm)
