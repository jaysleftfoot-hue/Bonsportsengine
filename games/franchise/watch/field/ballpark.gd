class_name Ballpark
extends Node3D
## A whole ballpark built from code: field, walls, dugouts, stands with fans, scoreboard, lights and what is behind them.

const NAVY := Color(0.030, 0.052, 0.115)
const GREEN := Color(0.018, 0.075, 0.048)
const CONCRETE := Color(0.40, 0.385, 0.36)
const STEEL := Color(0.055, 0.10, 0.085)
const BRICK := Color(0.30, 0.105, 0.065)
const PAD := 0.5
const GLOW := 0.25
const FENCE := 2.6
const RAIL := 1.05
const ADS := [["DECENT BUY", "1238a8", "ffe21a"], ["LUCKY GUY", "8f0f35", "ffffff"], ["PITY CITY", "c2187a", "ffffff"], ["TACO KNELL", "4b1b78", "ffffff"], ["SAMESONG", "10204f", "8fc4ff"], ["NINEBUCKS", "0b4a35", "f3dfb0"], ["SWERVE TRUCKS", "8c1515", "ffd9a0"], ["STATE BARN", "f6efe0", "a01818"], ["DUD LIGHT", "0a4fa3", "ffffff"], ["STALLFLIX", "141414", "ff5a5f"]]

var sun := DirectionalLight3D.new()
var fans_in := 0
## The shirts of the home fans. Set before it is made.
static var wears: Array[Color] = [Color(0.035, 0.06, 0.17), Color(0.62, 0.23, 0.02)]
## The words of the big scoreboard, by what they say.
var board := {}
var _surface: SurfaceTool
var _structure := ShaderMaterial.new()
var _seats := ShaderMaterial.new()
var _fan_material := ShaderMaterial.new()
var _rng := RandomNumberGenerator.new()
var _people := {}


func _init() -> void:
	_rng.seed = 2026
	FieldPlan.make()
	_structure.shader = preload("res://watch/field/structure.gdshader")
	_structure.set_shader_parameter("grain", PlayerLooks.grain())
	_seats.shader = preload("res://watch/field/seats.gdshader")
	_seats.set_shader_parameter("grain", PlayerLooks.grain())
	_fan_material.shader = preload("res://watch/field/fans.gdshader")
	_light()
	_ground()
	_bases()
	_begin()
	_walls()
	_stands()
	_center()
	_poles()
	_end()
	# The lights stand too near for what they would throw on the field.
	_begin()
	_towers()
	_end(false)
	_show_fans()
	_signs()
	_outside()


# --- Building with strips ---

func _begin() -> void:
	_surface = SurfaceTool.new()
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)


func _end(shades := true) -> void:
	var made := MeshInstance3D.new()
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shades else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	made.mesh = _surface.commit()
	made.material_override = _structure
	add_child(made)


func _quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, uv := Rect2(0, 0, 1, 1)) -> void:
	var normal := (d - a).cross(b - a).normalized()
	var uvs: Array[Vector2] = [uv.position, uv.position + Vector2(uv.size.x, 0), uv.end, uv.position + Vector2(0, uv.size.y)]
	var corners: Array[Vector3] = [a, b, c, d]
	for i: int in [0, 1, 2, 0, 2, 3]:
		surface.set_normal(normal)
		surface.set_color(color)
		surface.set_uv(uvs[i])
		surface.add_vertex(corners[i])


func _spot(i: int, off: float, high: float) -> Vector3:
	var n := FieldPlan.wall.size()
	var p := FieldPlan.wall[posmod(i, n)] + FieldPlan.out[posmod(i, n)] * off
	return Vector3(p.x, high, p.y)


## A strip along the wall from one point to another (going round clockwise), between two heights and distances outwards.
func _run(from: int, to: int, off_a: float, high_a: float, off_b: float, high_b: float, color: Color, surface: SurfaceTool = null) -> void:
	var on := surface if surface else _surface
	var along := 0.0
	var tall := Vector2(off_a, high_a).distance_to(Vector2(off_b, high_b))
	for i in range(from, to):
		var a := _spot(i, off_a, high_a)
		var b := _spot(i + 1, off_a, high_a)
		var long := a.distance_to(b)
		_quad(on, a, b, _spot(i + 1, off_b, high_b), _spot(i, off_b, high_b), color, Rect2(along, 0, long, tall))
		along += long


## Closes the end of a stand with a wall of this outline (distance outwards and height).
func _box(middle: Vector3, size: Vector3, turn: Basis, color: Color) -> void:
	var h := size * 0.5
	for axis in 3:
		for way: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = way
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = h[(axis + 1) % 3]
			var v := Vector3.ZERO
			v[(axis + 2) % 3] = h[(axis + 2) % 3] * way
			var c := n * h[axis]
			_quad(_surface, middle + turn * (c - u - v), middle + turn * (c - u + v), middle + turn * (c + u + v), middle + turn * (c + u - v), color, Rect2(0, 0, 2.0 * u.length(), 2.0 * v.length()))


func _between(from: Vector3, to: Vector3, wide: float, color: Color) -> void:
	_box((from + to) / 2.0, Vector3(wide, from.distance_to(to), wide), Build.along(to - from), color)


# --- The field ---

func _light() -> void:
	sun.rotation_degrees = Vector3(-37, -62, 0)
	sun.light_color = Color(1.0, 0.925, 0.80)
	sun.light_energy = 2.1
	sun.light_angular_distance = 0.0
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 260.0
	sun.directional_shadow_split_1 = 0.05
	sun.directional_shadow_split_2 = 0.15
	sun.directional_shadow_split_3 = 0.42
	sun.shadow_normal_bias = 1.6
	sun.shadow_blur = 1.0
	add_child(sun)
	var air := WorldEnvironment.new()
	var made := Environment.new()
	var sky := ShaderMaterial.new()
	sky.shader = preload("res://watch/field/sky.gdshader")
	var toward := sun.basis.z
	for part: Array in [["grain", PlayerLooks.grain()], ["sun_direction", toward], ["cover", 0.42], ["top_color", Vector3(0.055, 0.19, 0.50)], ["low_color", Vector3(0.42, 0.60, 0.82)], ["glow_color", Vector3(0.55, 0.42, 0.25)], ["cloud_light", Vector3(1.0, 0.98, 0.95)], ["cloud_dark", Vector3(0.55, 0.60, 0.68)]]:
		sky.set_shader_parameter(part[0], part[1])
	made.background_mode = Environment.BG_SKY
	made.sky = Sky.new()
	made.sky.sky_material = sky
	made.sky.radiance_size = Sky.RADIANCE_SIZE_128
	made.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	made.ambient_light_energy = 0.75
	made.tonemap_mode = Environment.TONE_MAPPER_AGX
	made.tonemap_exposure = 0.92
	made.ssao_enabled = true
	made.ssao_radius = 1.6
	made.ssao_intensity = 1.6
	made.glow_enabled = true
	made.glow_intensity = 0.35
	made.glow_bloom = 0.02
	made.fog_enabled = true
	made.fog_light_color = Color(0.60, 0.70, 0.82)
	made.fog_density = 0.00035
	made.fog_sky_affect = 0.0
	made.adjustment_enabled = true
	made.adjustment_saturation = 1.10
	made.adjustment_contrast = 1.16
	air.environment = made
	add_child(air)


func _ground() -> void:
	var middle := Vector2(0, -50)
	var size := 170.0
	var field := ShaderMaterial.new()
	field.shader = preload("res://watch/field/ground.gdshader")
	field.set_shader_parameter("grain", PlayerLooks.grain())
	field.set_shader_parameter("wall", FieldPlan.distances(middle, size, 340))
	field.set_shader_parameter("wall_middle", middle)
	field.set_shader_parameter("wall_size", size)
	var flat := PlaneMesh.new()
	flat.size = Vector2(size, size)
	Build.mesh(self, flat, Vector3(middle.x, 0, middle.y), field)
	# The mound is its own piece, on top of the flat ground.
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 14
	var sides := 48
	for ring in rings:
		for side in sides:
			var corners: Array[Vector3] = []
			for k: Vector2i in [Vector2i(ring, side), Vector2i(ring + 1, side), Vector2i(ring + 1, side + 1), Vector2i(ring, side), Vector2i(ring + 1, side + 1), Vector2i(ring, side + 1)]:
				var far := FieldPlan.MOUND_RADIUS * k.x / rings
				var turn := k.y * TAU / sides
				var p := Vector2(0, FieldPlan.MOUND_MIDDLE) + Vector2(cos(turn), sin(turn)) * far
				corners.append(FieldPlan.at(p, FieldPlan.mound(p) * FieldPlan.FOOT + 0.006 * (1.0 - float(k.x) / rings) + 0.002))
			for corner in corners:
				made.add_vertex(corner)
	made.index()
	made.generate_normals()
	var mound_look := field.duplicate() as ShaderMaterial
	mound_look.set_shader_parameter("is_mound", true)
	var piece := Build.mesh(self, made.commit(), Vector3.ZERO, mound_look)
	piece.name = "Mound"


func _bases() -> void:
	var white := Build.paint(Color(0.88, 0.87, 0.84), 0.55)
	var foot := FieldPlan.FOOT
	for q: Vector2 in [Vector2(89.25, 0.75), Vector2(90, 90), Vector2(0.75, 89.25)]:
		var p := Vector2(q.x - q.y, q.x + q.y) * sqrt(0.5)
		var base := Build.box(self, Vector3(1.5, 0.21, 1.5) * foot, FieldPlan.at(p, 0.035), white)
		base.rotation.y = PI / 4.0
	Build.box(self, Vector3(2.0, 0.09, 0.5) * foot, FieldPlan.at(Vector2(0, FieldPlan.RUBBER + 0.25), FieldPlan.MOUND_HIGH * foot + 0.016), white)
	var plate := SurfaceTool.new()
	plate.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := 8.5 / 12.0
	var points: Array[Vector2] = [Vector2(0, 0), Vector2(-w, w), Vector2(-w, 17.0 / 12.0), Vector2(w, 17.0 / 12.0), Vector2(w, w)]
	for i in range(1, 4):
		for p: Vector2 in [points[0], points[i], points[i + 1]]:
			plate.set_normal(Vector3.UP)
			plate.add_vertex(FieldPlan.at(p, 0.018))
	Build.mesh(self, plate.commit(), Vector3.ZERO, white)


# --- Walls and stands ---

func _mark(name: String) -> int:
	return FieldPlan.marks[name]


## The point of the wall closest to a place in feet.
func _near(x: float, y: float) -> int:
	return FieldPlan.nearest(Vector2(x, -y) * FieldPlan.FOOT)


func _walls() -> void:
	var n := FieldPlan.wall.size()
	var right := _mark("right pole")
	var left := _mark("left pole")
	var pad := Color(GREEN, PAD)
	# The fence of the outfield, from the left pole over center to the right one.
	for part: Vector2i in [Vector2i(left, n), Vector2i(0, right)]:
		_run(part.x, part.y, 0.0, -0.1, 0.0, FENCE, pad)
		_run(part.x, part.y, 0.0, FENCE, 0.35, FENCE, Color(0.62, 0.50, 0.03))
		_run(part.x, part.y, 0.35, FENCE, 0.35, 0.0, Color(CONCRETE))
	var dug := _dugouts()
	for part: Vector2i in [Vector2i(right, dug[0].x), Vector2i(dug[0].y, dug[1].x), Vector2i(dug[1].y, left)]:
		var back := part.x == dug[0].y
		_run(part.x, part.y, 0.0, -0.1, 0.0, RAIL, Color(BRICK, 0.75) if back else pad)
		_run(part.x, part.y, 0.0, RAIL, 0.3, RAIL, Color(CONCRETE) if back else pad)
		_run(part.x, part.y, 0.3, RAIL, 0.3, 0.6, Color(CONCRETE))


## From where to where each dugout goes, first base first.
func _dugouts() -> Array[Vector2i]:
	return [Vector2i(_near(113, 55), _near(68, -5)), Vector2i(_near(-68, -5), _near(-113, 55))]


func _dugout(from: int, to: int) -> void:
	var deep := 3.6
	var low := -0.75
	var roof := 1.75
	_run(from, to, 0.0, 0.0, 0.0, low, Color(CONCRETE))
	_run(from, to, 0.0, low, deep, low, Color(CONCRETE * 0.55, 1.0))
	_run(from, to, deep, low, deep, roof, Color(NAVY, 1.0))
	_run(from, to, -0.05, roof, deep + 0.4, roof, Color(CONCRETE * 0.5, 1.0))
	_run(from, to, -0.05, roof + 0.32, deep + 0.4, roof + 0.36, Color(NAVY, 1.0))
	_run(from, to, -0.05, roof, -0.05, roof + 0.32, Color(NAVY, 1.0))
	# Bench, bat rack and the rail in front.
	_run(from + 1, to - 1, deep - 0.9, low + 0.45, deep - 0.4, low + 0.45, Color(0.30, 0.19, 0.10))
	_run(from + 1, to - 1, deep - 0.9, low + 0.45, deep - 0.9, low + 0.36, Color(0.22, 0.13, 0.07))
	_run(from + 1, to - 1, deep - 0.35, low + 0.55, deep - 0.3, low + 0.95, Color(0.30, 0.19, 0.10))
	for high: float in [0.45, 0.78, 1.1]:
		for i in range(from + 2, to - 2):
			_between(_spot(i, 0.06, high), _spot(i + 1, 0.06, high), 0.05, Color(STEEL))
	for i in range(from, to + 1, 2):
		if i > from + 1 and i < to - 1:
			_between(_spot(i, 0.06, 0.0), _spot(i, 0.06, 1.1), 0.06, Color(STEEL))
	for i in range(from, to + 1, 5):
		_between(_spot(i, 0.35, low), _spot(i, 0.35, roof), 0.14, Color(CONCRETE))
	for i: int in [from, to]:
		_quad(_surface, _spot(i, -0.05, low), _spot(i, deep + 0.4, low), _spot(i, deep + 0.4, roof + 0.34), _spot(i, -0.05, roof + 0.34), Color(NAVY, 1.0))


func _stands() -> void:
	var n := FieldPlan.wall.size()
	var right := _mark("right pole")
	var left := _mark("left pole")
	var dug := _dugouts()
	for d in dug:
		_dugout(d.x, d.y)
	# The lower deck goes from pole to pole, and starts behind the dugouts where they are.
	var rows := 26
	for row in rows:
		var off := 1.6 + row * 0.86
		var high := 0.65 + row * 0.34
		var parts: Array[Vector2i] = [Vector2i(right, left)]
		if off < 4.4:
			parts = [Vector2i(right, dug[0].x), Vector2i(dug[0].y, dug[1].x), Vector2i(dug[1].y, left)]
		for part in parts:
			_row(part.x, part.y, off, high, 0.34 if off >= 4.4 and off < 5.3 else 0.34, 0.86, 0.90 - row * 0.008, "low")
		if off >= 4.4 and off < 5.26:
			for d in dug:
				_run(d.x, d.y, 4.0, 2.0, 4.0, high, Color(CONCRETE))
	_run(right, left, 0.3, 0.6, 1.6, 0.65, Color(CONCRETE * 0.8, 1.0))
	var top := 0.65 + rows * 0.34
	var back := 1.6 + rows * 0.86
	# Concourse behind it, dark with a row of lights, and the upper deck hanging over the last rows.
	_run(right, left, back, top - 0.34, back + 5.0, top - 0.34, Color(CONCRETE * 0.6, 1.0))
	_run(right, left, back + 5.0, top - 0.4, back + 5.0, top + 4.2, Color(BRICK, 0.75))
	_run(right + 2, left - 2, back + 4.9, top + 2.6, back + 4.9, top + 2.8, Color(1.0, 0.82, 0.55, GLOW))
	var under := top + 3.6
	var front := back - 4.5
	var first := right + 14
	var last := left - 14
	_run(first, last, front, under, back + 14.0, under + 1.2, Color(CONCRETE * 0.55, 1.0))
	_run(first, last, front - 0.05, under - 0.2, front - 0.05, under + 1.35, Color(NAVY, 1.0))
	_run(first, last, front - 0.10, under + 0.25, front - 0.10, under + 0.95, Color(0.02, 0.05, 0.16, GLOW))
	_run(first, last, front - 0.05, under + 1.35, front + 0.25, under + 1.35, Color(CONCRETE))
	var high_rows := 18
	for row in high_rows:
		_row(first, last, front + 0.9 + row * 0.82, under + 0.75 + row * 0.50, 0.50, 0.82, 0.80 - row * 0.025, "high")
	var peak := under + 0.75 + high_rows * 0.50
	var end := front + 0.9 + high_rows * 0.82
	_run(first, last, end, peak - 0.5, end, peak + 3.4, Color(BRICK, 0.75))
	_run(first, last, end + 0.3, peak + 3.4, end + 0.3, -2.0, Color(BRICK, 0.75))
	# A roof over the last rows, on steel.
	_run(first, last, end + 0.6, peak + 3.4, end - 8.5, peak + 4.6, Color(STEEL))
	_run(first, last, end - 8.5, peak + 4.6, end - 8.5, peak + 5.2, Color(0.75, 0.75, 0.72))
	_run(first, last, end + 0.6, peak + 3.7, end - 8.5, peak + 5.2, Color(STEEL))
	for i in range(first, last + 1, 8):
		_between(_spot(i, end - 5.0, peak - 3.4), _spot(i, end - 5.0, peak + 4.1), 0.28, Color(STEEL))
		_between(_spot(i, end - 5.0, peak + 2.0), _spot(i, end - 8.0, peak + 4.5), 0.16, Color(STEEL))
		_between(_spot(i, back + 0.4, top - 0.4), _spot(i, back + 0.4, under + 0.4), 0.5, Color(CONCRETE))
	for i: int in [first, last]:
		_quad(_surface, _spot(i, front, under), _spot(i, end, under + 1.0), _spot(i, end, peak), _spot(i, front, under + 1.35), Color(CONCRETE))
		_quad(_surface, _spot(i, back + 5.0, -2.0), _spot(i, end + 0.3, -2.0), _spot(i, end + 0.3, peak + 3.4), _spot(i, back + 5.0, under), Color(BRICK, 0.75))
	# The press box behind home plate, between the decks.
	var plate := _mark("back")
	_run(plate - 11, plate + 11, front + 0.4, under - 2.9, front + 0.4, under - 0.2, Color(0.05, 0.07, 0.09))
	_run(plate - 11, plate + 11, front + 0.35, under - 1.0, front + 0.35, under - 0.8, Color(1.0, 0.86, 0.62, GLOW))
	_run(plate - 11, plate + 11, front + 0.3, under - 3.3, front + 0.3, under - 2.4, Color(NAVY, 1.0))
	# Bleachers in left and right field.
	for part: Vector2i in [Vector2i(left + 5, _near(-92, 393)), Vector2i(_near(96, 389), right - 5)]:
		var deep := 18
		for row in deep:
			_row(part.x, part.y, 1.6 + row * 0.84, FENCE - 0.1 + row * 0.42, 0.42, 0.84, 0.88 - row * 0.012, "far")
		var tall := FENCE - 0.1 + deep * 0.42
		var far := 1.6 + deep * 0.84
		_run(part.x, part.y, 0.35, FENCE - 0.35, 1.6, FENCE - 0.1, Color(CONCRETE * 0.8, 1.0))
		_run(part.x, part.y, far, tall - 0.4, far, tall + 1.2, Color(NAVY, 1.0))
		_run(part.x, part.y, far + 0.2, tall + 1.2, far + 0.2, -2.0, Color(BRICK, 0.75))
		for i: int in [part.x, part.y]:
			_quad(_surface, _spot(i, 0.35, 0.0), _spot(i, far + 0.2, 0.0), _spot(i, far + 0.2, tall), _spot(i, 0.35, FENCE), Color(BRICK, 0.75))


## One row: a riser, a step, the seats on it and the fans. Aisles leave out both.
func _row(from: int, to: int, off: float, high: float, rise: float, deep: float, full: float, group: String) -> void:
	_run(from, to, off, high - rise, off, high, Color(CONCRETE * 0.85, 1.0))
	_run(from, to, off, high, off + deep, high, Color(CONCRETE))
	if not _people.has("seats"):
		_people["seats"] = SurfaceTool.new()
		(_people["seats"] as SurfaceTool).begin(Mesh.PRIMITIVE_TRIANGLES)
	var seats: SurfaceTool = _people["seats"]
	for i in range(from, to):
		if posmod(i, 7) == 0:
			continue
		var a := _spot(i, off + 0.62, high + 0.42)
		var b := _spot(i + 1, off + 0.62, high + 0.42)
		var long := a.distance_to(b)
		var start := fmod(i * 1.5, 520.0)
		_quad(seats, a, b, _spot(i + 1, off + 0.70, high + 0.84), _spot(i, off + 0.70, high + 0.84), Color.WHITE, Rect2(start, 0, long, 1))
		_quad(seats, _spot(i, off + 0.28, high + 0.42), _spot(i + 1, off + 0.28, high + 0.42), b, a, Color.WHITE, Rect2(start, 0.6, long, 0.4))
		var key := "%s/%d" % [group, posmod(i, FieldPlan.wall.size()) / 24]
		if not _people.has(key):
			_people[key] = PackedFloat32Array()
		var list: PackedFloat32Array = _people[key]
		var count := int(long / 0.52 + 0.35)
		for k in count:
			if _rng.randf() > full:
				continue
			var p := a.lerp(b, (k + 0.5) / count)
			var inward := FieldPlan.out[posmod(i, FieldPlan.wall.size())] * -1.0
			var z := Vector3(inward.x, 0, inward.y)
			var x := Vector3.UP.cross(z)
			var size := _rng.randf_range(0.90, 1.06)
			var shirt := _shirt()
			var up := 0.32 if _rng.randf() < 0.05 else 0.0
			list.append_array([x.x * size, 0.0, z.x * size, p.x + z.x * 0.12, 0.0, size, 0.0, high + up, x.z * size, 0.0, z.z * size, p.z + z.z * 0.12, shirt.r, shirt.g, shirt.b, _rng.randf()])
		_people[key] = list


func _shirt() -> Color:
	var roll := _rng.randf()
	if roll < 0.30:
		return Color(0.74, 0.74, 0.72)
	if roll < 0.52:
		return wears[0]
	if roll < 0.66:
		return wears[1]
	return [Color(0.03, 0.03, 0.04), Color(0.20, 0.21, 0.24), Color(0.45, 0.05, 0.05), Color(0.12, 0.24, 0.45), Color(0.10, 0.28, 0.14), Color(0.55, 0.45, 0.30), Color(0.55, 0.30, 0.38), Color(0.60, 0.52, 0.10)][_rng.randi() % 8]


func _show_fans() -> void:
	var seats: SurfaceTool = _people["seats"]
	Build.mesh(self, seats.commit(), Vector3.ZERO, _seats)
	var near := _fan(6, 4)
	var far := _fan(4, 3)
	for key: String in _people:
		if key == "seats" or (_people[key] as PackedFloat32Array).is_empty():
			continue
		var crowd := MultiMesh.new()
		crowd.transform_format = MultiMesh.TRANSFORM_3D
		crowd.use_custom_data = true
		crowd.mesh = near if key.begins_with("low") else far
		crowd.instance_count = (_people[key] as PackedFloat32Array).size() / 16
		crowd.buffer = _people[key]
		fans_in += crowd.instance_count
		var made := MultiMeshInstance3D.new()
		made.multimesh = crowd
		made.material_override = _fan_material
		made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		made.extra_cull_margin = 1.0
		add_child(made)
	_people.clear()


## A seated fan who faces +z.
func _fan(sides: int, rings: int) -> ArrayMesh:
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part: Array in [[Vector3(0, 0.68, 0), Vector3(0.22, 0.34, 0.15), 0.0], [Vector3(0, 0.38, 0.20), Vector3(0.19, 0.10, 0.27), 0.0], [Vector3(-0.23, 0.68, 0.07), Vector3(0.065, 0.23, 0.10), 0.0], [Vector3(0.23, 0.68, 0.07), Vector3(0.065, 0.23, 0.10), 0.0], [Vector3(0, 1.10, 0.02), Vector3(0.095, 0.135, 0.115), 1.0]]:
		for ring in rings:
			for side in sides:
				for k: Vector2i in [Vector2i(ring, side), Vector2i(ring + 1, side), Vector2i(ring + 1, side + 1), Vector2i(ring, side), Vector2i(ring + 1, side + 1), Vector2i(ring, side + 1)]:
					var up := float(k.x) / rings * PI - PI / 2.0
					var turn := float(k.y) / sides * TAU
					var n := Vector3(cos(up) * cos(turn), sin(up), cos(up) * sin(turn))
					made.set_color(Color(part[2], 0, 0))
					made.set_normal((n / (part[1] as Vector3)).normalized())
					made.add_vertex((part[0] as Vector3) + n * (part[1] as Vector3))
	made.index()
	return made.commit()


# --- Center field, poles and lights ---

func _center() -> void:
	# The batter's eye: a plain dark wall, so that a hitter sees the ball.
	var turn := Basis.IDENTITY
	_box(FieldPlan.at(Vector2(0, 424), 5.0), Vector3(30, 12, 0.6), turn, Color(0.010, 0.030, 0.020))
	# The scoreboard above it.
	var board := FieldPlan.at(Vector2(0, 432), 19.0)
	_box(board, Vector3(44, 15, 1.2), turn, Color(NAVY, 1.0))
	_box(board + Vector3(0, 8.6, 0), Vector3(30, 2.4, 1.0), turn, Color(NAVY, 1.0))
	for x: float in [-18.0, -9.0, 9.0, 18.0]:
		_between(Vector3(x, -2, board.z - 1.2), Vector3(x, 26, board.z - 1.2), 0.7, Color(STEEL))


func _poles() -> void:
	for name: String in ["right pole", "left pole"]:
		var foot := _spot(_mark(name), 0.05, 0.0)
		var yellow := Color(0.85, 0.62, 0.02)
		_between(foot, foot + Vector3.UP * 16.0, 0.16, yellow)
		# The wing of the pole is on the fair side.
		var fair := (_spot(_mark(name) + (-3 if name == "right pole" else 3), 0.05, 0.0) - foot).normalized()
		for k in 4:
			_between(foot + Vector3.UP * FENCE + fair * (0.18 + k * 0.18), foot + Vector3.UP * 15.8 + fair * (0.18 + k * 0.18), 0.03, yellow)
		for k in 14:
			_between(foot + Vector3.UP * (FENCE + 0.2 + k), foot + Vector3.UP * (FENCE + 0.2 + k) + fair * 0.75, 0.03, yellow)


func _towers() -> void:
	var places: Array[Array] = [[_near(200, 160), 34.0], [_near(120, 65), 41.0], [_near(-120, 65), 41.0], [_near(-200, 160), 34.0], [_near(130, 365), 24.0], [_near(-130, 365), 24.0]]
	for place in places:
		var foot := _spot(place[0], place[1], -2.0)
		var high := 46.0
		var turn := Basis.looking_at(-(Vector3(0, foot.y, -35) - foot).normalized(), Vector3.UP)
		for side: float in [-1.0, 1.0]:
			_between(foot + turn.x * side * 1.4, foot + turn.x * side * 1.0 + Vector3.UP * high, 0.42, Color(0.42, 0.43, 0.44))
		for k in 9:
			_between(foot + turn.x * 1.3 + Vector3.UP * k * 5.0, foot - turn.x * 1.3 + Vector3.UP * (k * 5.0 + 5.0), 0.16, Color(0.42, 0.43, 0.44))
		var tilt := turn * Basis(Vector3.RIGHT, 0.30)
		for line in 5:
			for lamp in 9:
				var at := foot + Vector3.UP * (high + 1.0 + line * 1.45) + turn.x * (lamp - 4) * 1.35
				_box(at, Vector3(1.05, 1.05, 0.5), tilt, Color(0.20, 0.20, 0.21))
				_box(at + tilt.z * 0.27, Vector3(0.9, 0.9, 0.04), tilt, Color(1.0, 0.97, 0.88, GLOW))
			_between(foot + Vector3.UP * (high + 1.0 + line * 1.45) - turn.x * 6.2 - turn.z * 0.4, foot + Vector3.UP * (high + 1.0 + line * 1.45) + turn.x * 6.2 - turn.z * 0.4, 0.18, Color(0.35, 0.36, 0.37))


## The net from dugout to dugout, on thin cables.
func _net() -> void:
	var dug := _dugouts()
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	_run(dug[0].y - 4, dug[1].x + 4, 0.15, RAIL, 0.15, 9.5, Color.WHITE, made)
	var look := ShaderMaterial.new()
	look.shader = preload("res://watch/field/net.gdshader")
	Build.mesh(self, made.commit(), Vector3.ZERO, look).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# --- Signs ---

func _on_wall(i: int, words: String, high: float, up: float, color: Color, off := -0.04) -> void:
	var label := Build.words(self, words, high, _spot(i, off, up), color)
	var inward := FieldPlan.out[posmod(i, FieldPlan.wall.size())] * -1.0
	label.basis = Basis.looking_at(-Vector3(inward.x, 0, inward.y), Vector3.UP)


func _signs() -> void:
	_net()
	for sign: Array in [[_near(-222, 246), "330"], [_near(-142, 346), "374"], [0, "405"], [_near(146, 352), "381"], [_near(219, 243), "325"]]:
		_on_wall(sign[0], sign[1], 1.25, 1.5, Color(0.95, 0.80, 0.10), -0.12)
	var spots: Array[int] = [_near(-206, 276), _near(-178, 312), _near(-100, 383), _near(-50, 402), _near(50, 404), _near(104, 384), _near(180, 310), _near(205, 270)]
	var backs := SurfaceTool.new()
	backs.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in spots.size():
		var ad: Array = ADS[k]
		_run(spots[k] - 3, spots[k] + 3, -0.02, 0.35, -0.02, FENCE - 0.25, Color(str(ad[1])).srgb_to_linear(), backs)
		_on_wall(spots[k], ad[0], 1.2, 1.35, Color(str(ad[2])), -0.22)
	Build.mesh(self, backs.commit(), Vector3.ZERO, _structure)
	# The ribbon along the upper deck.
	var front := 1.6 + 26 * 0.86 - 4.5 - 0.45
	var high := 0.65 + 26 * 0.34 + 3.6 + 0.6
	var from := _mark("right pole") + 20
	var to := _mark("left pole") - 18
	var k := 0
	for i in range(from, to, 12):
		var shown := Build.words(self, "BONSPORTS BALLPARK" if k % 2 == 0 else str(ADS[(k * 3 / 2) % ADS.size()][0]), 0.72, _spot(i, front, high), Color(1.0, 0.85, 0.35), true)
		var inward := FieldPlan.out[i] * -1.0
		shown.basis = Basis.looking_at(-Vector3(inward.x, 0, inward.y), Vector3.UP)
		k += 1
	_scoreboard()


func _scoreboard() -> void:
	var middle := FieldPlan.at(Vector2(0, 432), 19.0) + Vector3(0, 0, 0.65)
	Build.words(self, "BONSPORTS BALLPARK", 2.0, middle + Vector3(0, 8.55, 0), Color(1.0, 0.98, 0.92))
	var screen := Build.paint(Color(0.010, 0.022, 0.045), 0.4, 0.0, 1.0)
	Build.box(self, Vector3(42.5, 13.5, 0.1), middle, screen)
	var white := Color(0.95, 0.97, 1.0)
	var gold := Color(1.0, 0.78, 0.25)
	for column in 9:
		Build.words(self, str(column + 1), 1.5, middle + Vector3(-5.0 + column * 2.15, 5.0, 0.1), gold, true)
	for column in 3:
		Build.words(self, "RHE"[column], 1.5, middle + Vector3(15.2 + column * 2.3, 5.0, 0.1), gold, true)
	for line in 2:
		var high := 2.3 - line * 2.8
		var name := Build.words(self, "", 2.0, middle + Vector3(-20.4, high, 0.1), white, true)
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		board["name%d" % line] = name
		for column in 9:
			board["%d-%d" % [line, column]] = Build.words(self, "", 1.9, middle + Vector3(-5.0 + column * 2.15, high, 0.1), white, true)
		for column in 3:
			board["rhe%d-%d" % [line, column]] = Build.words(self, "", 1.9, middle + Vector3(15.2 + column * 2.3, high, 0.1), gold, true)
	board["count"] = Build.words(self, "", 1.6, middle + Vector3(-7.5, -4.2, 0.1), white, true)
	board["inning"] = Build.words(self, "", 1.6, middle + Vector3(14.0, -4.2, 0.1), gold, true)


func write(what: String, words: String) -> void:
	var spot: Label3D = board.get(what)
	if spot and spot.text != words:
		spot.text = words


# --- Behind it all ---

func _outside() -> void:
	var land := Build.paint(Color(0.10, 0.13, 0.06), 1.0)
	# Leaves a hole for the ballpark, whose floor is lower than the grass in some places.
	var ring := SurfaceTool.new()
	ring.begin(Mesh.PRIMITIVE_TRIANGLES)
	var saved := _surface
	_run(0, FieldPlan.wall.size(), 0.3, -1.2, 45.0, -1.2, Color(0.22, 0.22, 0.22), ring)
	_run(0, FieldPlan.wall.size(), 45.0, -1.2, 1500.0, -1.2, Color(0.07, 0.10, 0.04), ring)
	_surface = saved
	Build.mesh(self, ring.commit(), Vector3.ZERO, _structure)
	land = null
	var foliage := ShaderMaterial.new()
	foliage.shader = preload("res://watch/field/foliage.gdshader")
	foliage.set_shader_parameter("grain", PlayerLooks.grain())
	for kind: String in ["oak", "birch"]:
		var trees := MultiMesh.new()
		trees.transform_format = MultiMesh.TRANSFORM_3D
		trees.use_custom_data = true
		trees.mesh = TreeMesh.make(kind, false)
		trees.instance_count = 330
		for i in trees.instance_count:
			var place := _rng.randi_range(_mark("left pole") - 30, FieldPlan.wall.size() + _mark("right pole") + 30)
			var far := (30.0 if place > FieldPlan.wall.size() - 90 and place < FieldPlan.wall.size() + 90 else 58.0) + pow(_rng.randf(), 1.6) * 260.0
			var size := _rng.randf_range(1.1, 1.9)
			trees.set_instance_transform(i, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * size), _spot(place, far, -1.4)))
			trees.set_instance_custom_data(i, Color(_rng.randf_range(0.05, 0.11), _rng.randf_range(0.12, 0.19), _rng.randf_range(0.02, 0.05), _rng.randf()))
		var made := MultiMeshInstance3D.new()
		made.multimesh = trees
		made.material_override = foliage
		# They stand behind the park: nobody sees their shadows, and these are most of what a picture had to draw.
		made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(made)
	_city()


## The city behind center field: plain blocks with windows.
func _city() -> void:
	var look := ShaderMaterial.new()
	look.shader = Shader.new()
	look.shader.code = """shader_type spatial;
varying vec3 size; varying vec3 spot; varying vec3 paint; varying vec3 way;
void vertex() { size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz)); spot = VERTEX * size; paint = INSTANCE_CUSTOM.rgb; way = NORMAL; }
void fragment() {
	vec2 at = vec2(abs(way.x) > 0.5 ? spot.z : spot.x, spot.y) / vec2(3.2, 3.8);
	vec2 w = fwidth(at);
	vec2 f = abs(fract(at) - 0.5);
	float glass = (1.0 - smoothstep(0.30, 0.34 + w.x, f.x)) * (1.0 - smoothstep(0.28, 0.32 + w.y, f.y)) * step(abs(way.y), 0.5);
	ALBEDO = mix(paint, vec3(0.06, 0.09, 0.13), glass);
	ROUGHNESS = mix(0.8, 0.12, glass); METALLIC = glass * 0.5;
}"""
	var blocks := MultiMesh.new()
	blocks.transform_format = MultiMesh.TRANSFORM_3D
	blocks.use_custom_data = true
	blocks.mesh = BoxMesh.new()
	blocks.instance_count = 90
	for i in blocks.instance_count:
		var turn := _rng.randf_range(-1.15, 1.15)
		var far := _rng.randf_range(420.0, 900.0)
		var tall := _rng.randf_range(18.0, 46.0) + 125.0 * pow(_rng.randf(), 4.0) * exp(-pow((turn + 0.42) / 0.4, 2.0)) * 1.4
		var wide := _rng.randf_range(20.0, 42.0)
		blocks.set_instance_transform(i, Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.3, 0.3)) * Basis.from_scale(Vector3(wide, tall, _rng.randf_range(20.0, 36.0))), Vector3(sin(turn) * far, tall / 2.0 - 2.0, -cos(turn) * far)))
		var tone := _rng.randf_range(0.18, 0.45)
		blocks.set_instance_custom_data(i, Color(tone * _rng.randf_range(0.95, 1.25), tone, tone * _rng.randf_range(0.75, 1.0)))
	var made := MultiMeshInstance3D.new()
	made.multimesh = blocks
	made.material_override = look
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(made)
