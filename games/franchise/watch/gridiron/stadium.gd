class_name Stadium
extends Node3D
## A whole football stadium built from code: field, goal posts, walls, stands with fans, video board, lights and the city.

const NAVY := Color(0.030, 0.052, 0.115)
const CONCRETE := Color(0.40, 0.385, 0.36)
const STEEL := Color(0.10, 0.11, 0.13)
const BRICK := Color(0.26, 0.20, 0.16)
const PAD := 0.5
const GLOW := 0.25
const RAIL := 1.25
const ADS := [["DECENT BUY", "1238a8", "ffe21a"], ["LUCKY GUY", "8f0f35", "ffffff"], ["PITY CITY", "c2187a", "ffffff"], ["TACO KNELL", "4b1b78", "ffffff"], ["SAMESONG", "10204f", "8fc4ff"], ["NINEBUCKS", "0b4a35", "f3dfb0"], ["SWERVE TRUCKS", "8c1515", "ffd9a0"], ["STATE BARN", "f6efe0", "a01818"], ["DUD LIGHT", "0a4fa3", "ffffff"], ["STALLFLIX", "141414", "ff5a5f"]]
const LOW_ROWS := 30
const HIGH_ROWS := 22
## How far the roof reaches in over the upper deck, in metres.
const ROOF := 15.0

var sun := DirectionalLight3D.new()
var fans_in := 0
var _surface: SurfaceTool
var _structure := ShaderMaterial.new()
var _seats := ShaderMaterial.new()
var _fan_material := ShaderMaterial.new()
var _rng := RandomNumberGenerator.new()
var _people := {}


func _init() -> void:
	_rng.seed = 2026
	FootballPlan.make()
	_structure.shader = preload("res://watch/field/structure.gdshader")
	_structure.set_shader_parameter("grain", PlayerLooks.grain())
	_seats.shader = preload("res://watch/field/seats.gdshader")
	_seats.set_shader_parameter("grain", PlayerLooks.grain())
	_seats.set_shader_parameter("color", Color(0.05, 0.10, 0.24))
	_fan_material.shader = preload("res://watch/field/fans.gdshader")
	_light()
	_ground()
	_begin()
	_stands()
	_board()
	_towers()
	_sidelines()
	_end()
	_posts()
	_show_fans()
	_signs()
	_outside()


func _near(x: float, y: float) -> int:
	return FootballPlan.nearest(Vector2(x, y) * FootballPlan.FOOT)


func _ground() -> void:
	var look := ShaderMaterial.new()
	look.shader = preload("res://watch/gridiron/turf.gdshader")
	look.set_shader_parameter("grain", PlayerLooks.grain())
	look.set_shader_parameter("half_wall", FootballPlan.HALF)
	look.set_shader_parameter("corner", FootballPlan.CORNER)
	var image := (load("res://watch/gridiron/paint.png") as Texture2D).get_image()
	image.generate_mipmaps()
	look.set_shader_parameter("paint", ImageTexture.create_from_image(image))
	var flat := PlaneMesh.new()
	flat.size = FootballPlan.HALF * 2.0 * FootballPlan.FOOT + Vector2(2, 2)
	Build.mesh(self, flat, Vector3.ZERO, look)


## Yellow goal posts on one foot behind the end line, and the orange pylons of both end zones.
func _posts() -> void:
	var yellow := Build.paint(Color(0.86, 0.66, 0.03), 0.35)
	var orange := Build.paint(Color(0.95, 0.24, 0.02), 0.6)
	var pad := Build.paint(NAVY * 1.6, 0.6)
	var foot := FootballPlan.FOOT
	for side: float in [-1.0, 1.0]:
		var x := side * 180.0 * foot
		var back := x + side * 6.5 * foot
		var bar := 10.0 * foot
		Build.bar(self, Vector3(back, 0, 0), Vector3(back, bar - 0.95, 0), 0.085, yellow)
		Build.bar(self, Vector3(back, 0, 0), Vector3(back, 1.85, 0), 0.24, pad)
		var last := Vector3(back, bar - 0.95, 0)
		for k in 8:
			var turn := (k + 1) / 8.0 * PI / 2.0
			var next := Vector3(back - side * 0.95 * (1.0 - cos(turn)), bar - 0.95 + 0.95 * sin(turn), 0)
			Build.bar(self, last, next, 0.085, yellow)
			last = next
		Build.bar(self, last, Vector3(x, bar, 0), 0.085, yellow)
		var half := 9.25 * foot
		Build.bar(self, Vector3(x, bar, -half), Vector3(x, bar, half), 0.075, yellow)
		for way: float in [-1.0, 1.0]:
			Build.bar(self, Vector3(x, bar, way * half), Vector3(x, bar + 35.0 * foot, way * half), 0.050, yellow)
			Build.box(self, Vector3(0.02, 0.10, 0.75), Vector3(x, bar + 35.0 * foot + 0.05, way * half + 0.35), orange)
			for at: float in [150.0, 180.0]:
				Build.box(self, Vector3(0.10, 0.46, 0.10), Vector3(side * at * foot, 0.23, way * 80.2 * foot), orange)


## Benches, coolers and the down markers.
func _sidelines() -> void:
	var foot := FootballPlan.FOOT
	for way: float in [-1.0, 1.0]:
		var z := way * 110.0 * foot
		for k in 7:
			var x := (k - 3) * 6.2
			_box(Vector3(x, 0.46, z), Vector3(5.4, 0.06, 0.42), Basis.IDENTITY, Color(0.62, 0.63, 0.65))
			_box(Vector3(x, 0.80, z + way * 0.24), Vector3(5.4, 0.34, 0.05), Basis.IDENTITY, Color(NAVY, 1.0) if way > 0.0 else Color(0.36, 0.03, 0.02))
			for leg: float in [-2.4, 0.0, 2.4]:
				_box(Vector3(x + leg, 0.22, z), Vector3(0.08, 0.44, 0.40), Basis.IDENTITY, Color(STEEL))
		for k: int in [-1, 1]:
			_box(Vector3(k * 23.5, 0.40, z), Vector3(1.9, 0.80, 0.75), Basis.IDENTITY, Color(0.62, 0.63, 0.65))
			for cooler in 3:
				_box(Vector3(k * 23.5 + (cooler - 1) * 0.55, 1.07, z), Vector3(0.42, 0.54, 0.42), Basis.IDENTITY, Color(0.80, 0.23, 0.01))


func _stands() -> void:
	var n := FootballPlan.wall.size()
	_run(0, n, 0.0, -0.1, 0.0, RAIL, Color(NAVY, PAD))
	_run(0, n, 0.0, RAIL, 0.3, RAIL, Color(0.55, 0.40, 0.03))
	_run(0, n, 0.3, RAIL, 1.5, RAIL + 0.1, Color(CONCRETE * 0.8, 1.0))
	for row in LOW_ROWS:
		_row(0, n, 1.5 + row * 0.86, RAIL + 0.1 + row * 0.37, 0.37, 0.86, 0.96 - row * 0.004, "low")
	var top := RAIL + 0.1 + LOW_ROWS * 0.37
	var back := 1.5 + LOW_ROWS * 0.86
	_run(0, n, back, top - 0.37, back + 5.0, top - 0.37, Color(CONCRETE * 0.6, 1.0))
	# Two floors of suites behind glass, lit from inside.
	var suites := top + 0.3
	_run(0, n, back + 1.4, top - 0.4, back + 1.4, top + 6.6, Color(0.035, 0.045, 0.06))
	for floor_ in 2:
		var high := suites + 0.7 + floor_ * 2.9
		_run(0, n, back + 1.35, high + 1.35, back + 1.35, high + 1.55, Color(1.0, 0.80, 0.52, GLOW))
		_run(0, n, back + 0.2, high - 0.5, back + 0.2, high + 0.15, Color(CONCRETE * 1.1, 1.0))
		_run(0, n, back + 0.2, high - 0.5, back + 1.4, high - 0.5, Color(CONCRETE * 0.6, 1.0))
		_run(0, n, back + 0.2, high + 0.15, back + 1.4, high + 0.15, Color(CONCRETE * 0.6, 1.0))
	for i in range(0, n, 5):
		_between(_spot(i, back + 0.7, top - 0.4), _spot(i, back + 0.7, top + 6.6), 0.35, Color(CONCRETE))
	var under := top + 6.4
	var front := back - 1.5
	_run(0, n, front, under, back + 9.0, under + 0.4, Color(CONCRETE * 0.55, 1.0))
	_run(0, n, front - 0.05, under - 0.2, front - 0.05, under + 1.45, Color(NAVY, 1.0))
	_run(0, n, front - 0.10, under + 0.20, front - 0.10, under + 1.10, Color(0.02, 0.05, 0.16, GLOW))
	_run(0, n, front - 0.05, under + 1.45, front + 0.3, under + 1.45, Color(CONCRETE))
	# The upper deck is a horseshoe: open at the end with the video board.
	var first := _near(150, 124)
	var last := _near(150, -124)
	_run(0, first, front + 0.3, under + 0.4, back + 9.0, under + 0.4, Color(CONCRETE))
	_run(last, n, front + 0.3, under + 0.4, back + 9.0, under + 0.4, Color(CONCRETE))
	for row in HIGH_ROWS:
		_row(first, last, front + 0.9 + row * 0.82, under + 0.85 + row * 0.54, 0.54, 0.82, 0.93 - row * 0.012, "high")
	var peak := under + 0.85 + HIGH_ROWS * 0.54
	var end := front + 0.9 + HIGH_ROWS * 0.82
	_run(first, last, end, peak - 0.5, end, peak + 2.2, Color(NAVY, 1.0))
	_run(first, last, end + 0.4, peak + 2.2, end + 0.4, -2.0, Color(BRICK, 0.75))
	_run(first, last, end, peak + 2.2, end + 0.4, peak + 2.2, Color(CONCRETE))
	_roof(first, last, end, peak + 2.2)
	for part: Vector2i in [Vector2i(0, first), Vector2i(last, n)]:
		_run(part.x, part.y, back + 9.0, under + 1.6, back + 9.0, -2.0, Color(BRICK, 0.75))
	for i in range(first, last + 1, 6):
		_between(_spot(i, end + 0.8, -2.0), _spot(i, end + 0.8, peak + 2.6), 0.9, Color(CONCRETE))
	for i: int in [first, last]:
		_quad(_surface, _spot(i, front, under), _spot(i, end + 0.4, under), _spot(i, end + 0.4, peak + 2.2), _spot(i, front, under + 1.45), Color(CONCRETE))
		_quad(_surface, _spot(i, back + 5.0, -2.0), _spot(i, end + 0.4, -2.0), _spot(i, end + 0.4, under), _spot(i, back + 5.0, under), Color(BRICK, 0.75))


## A roof over the back of the upper deck, on columns. It is what throws the long shadow over the field in the afternoon.
func _roof(first: int, last: int, end: float, peak: float) -> void:
	var back := peak + 6.0
	var front := back + 2.6
	var inner := end - ROOF
	_run(first, last, end + 1.2, back, inner, front, Color(0.50, 0.51, 0.53, 1.0))
	_run(first, last, end + 1.2, back - 0.5, inner, front - 0.5, Color(0.30, 0.31, 0.33, 1.0))
	_run(first, last, inner, front - 0.5, inner, front, Color(NAVY, 1.0))
	_run(first, last, end + 1.2, back - 0.5, end + 1.2, back, Color(NAVY, 1.0))
	for i in range(first, last + 1, 6):
		_between(_spot(i, end + 0.2, peak), _spot(i, end + 0.2, back - 0.3), 0.45, Color(STEEL))
		_between(_spot(i, end + 0.2, peak), _spot(i, end - ROOF * 0.55, lerpf(back, front, 0.55) - 0.5), 0.30, Color(STEEL))


## Where the middle of the video board is.
func _board_at() -> Vector3:
	return _spot(0, 1.5 + LOW_ROWS * 0.86 + 6.0, 31.0)


func _board() -> void:
	var middle := _board_at()
	_box(middle, Vector3(1.6, 15.5, 46), Basis.IDENTITY, Color(NAVY, 1.0))
	_box(middle + Vector3(0, 9.2, 0), Vector3(1.3, 2.9, 32), Basis.IDENTITY, Color(NAVY, 1.0))
	for z: float in [-17.0, -6.0, 6.0, 17.0]:
		_between(Vector3(middle.x + 1.4, -2, z), Vector3(middle.x + 1.4, middle.y + 7.0, z), 0.9, Color(STEEL))


func _signs() -> void:
	var middle := _board_at() + Vector3(-0.85, 0, 0)
	var turn := Basis.looking_at(Vector3.RIGHT, Vector3.UP)
	var say := func(words: String, high: float, up: float, along: float, color: Color, lit := true) -> void:
		Build.words(self, words, high, middle + Vector3(-0.12, up, along), color, lit).basis = turn
	Build.box(self, Vector3(0.1, 14.0, 44.0), middle, Build.paint(Color(0.010, 0.022, 0.045), 0.4, 0.0, 1.0))
	Build.box(self, Vector3(0.12, 5.2, 21.0), middle + Vector3(-0.03, 2.6, -10.9), Build.paint(Color("12294f"), 0.4, 0.0, 0.8))
	Build.box(self, Vector3(0.12, 5.2, 21.0), middle + Vector3(-0.03, 2.6, 10.9), Build.paint(Color("a8231c"), 0.4, 0.0, 0.8))
	var white := Color(0.95, 0.97, 1.0)
	var gold := Color(1.0, 0.78, 0.25)
	# Seen from the field, +z is to the right.
	say.call("BONSPORTS STADIUM", 2.3, 9.15, 0.0, Color(1.0, 0.98, 0.92), false)
	say.call("MADISON", 2.6, 2.6, -14.0, white)
	say.call("20", 4.0, 2.6, -4.2, gold)
	say.call("17", 4.0, 2.6, 4.2, white)
	say.call("TAMPA", 2.6, 2.6, 14.5, white)
	say.call("3RD  &  4", 2.4, -3.6, -13.0, gold)
	say.call("4TH   8:42", 2.4, -3.6, 1.5, white)
	say.call("BALL ON 43", 2.0, -3.6, 14.5, white)
	# Ads on the wall, and the ribbon above the suites.
	var backs := SurfaceTool.new()
	backs.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := FootballPlan.wall.size()
	var k := 0
	for i in range(6, n - 4, 13):
		var ad: Array = ADS[k % ADS.size()]
		_run(i - 3, i + 3, -0.02, 0.18, -0.02, RAIL - 0.12, Color(str(ad[1])).srgb_to_linear(), backs)
		_on_wall(i, ad[0], 0.72, 0.68, Color(str(ad[2])), -0.10)
		k += 1
	Build.mesh(self, backs.commit(), Vector3.ZERO, _structure)
	var front := 1.5 + LOW_ROWS * 0.86 - 1.5 - 0.45
	var high := RAIL + 0.1 + LOW_ROWS * 0.37 + 6.4 + 0.65
	k = 0
	for i in range(5, n, 14):
		_on_wall(i, "GO CURDS" if k % 2 == 0 else str(ADS[(k * 3 / 2) % ADS.size()][0]), 0.85, high, Color(1.0, 0.85, 0.35), front)
		k += 1


func _begin() -> void:
	_surface = SurfaceTool.new()
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)


func _end() -> void:
	var made := MeshInstance3D.new()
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
	var n := FootballPlan.wall.size()
	var p := FootballPlan.wall[posmod(i, n)] + FootballPlan.out[posmod(i, n)] * off
	return Vector3(p.x, high, p.y)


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


## How high the sun stands, in degrees.
func _sun_up() -> float:
	return 36.0


func _light() -> void:
	sun.rotation_degrees = Vector3(-_sun_up(), 28, 0)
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
	made.tonemap_exposure = 0.95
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
		var key := "%s/%d" % [group if off > 9.0 or group != "low" else "front", posmod(i, FootballPlan.wall.size()) / 24]
		if not _people.has(key):
			_people[key] = PackedFloat32Array()
		var list: PackedFloat32Array = _people[key]
		var count := int(long / 0.52 + 0.35)
		for k in count:
			if _rng.randf() > full:
				continue
			var p := a.lerp(b, (k + 0.5) / count)
			var inward := FootballPlan.out[posmod(i, FootballPlan.wall.size())] * -1.0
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
		return Color(0.035, 0.06, 0.17)
	if roll < 0.66:
		return Color(0.62, 0.23, 0.02)
	return [Color(0.03, 0.03, 0.04), Color(0.20, 0.21, 0.24), Color(0.45, 0.05, 0.05), Color(0.12, 0.24, 0.45), Color(0.10, 0.28, 0.14), Color(0.55, 0.45, 0.30), Color(0.55, 0.30, 0.38), Color(0.60, 0.52, 0.10)][_rng.randi() % 8]


func _show_fans() -> void:
	var seats: SurfaceTool = _people["seats"]
	Build.mesh(self, seats.commit(), Vector3.ZERO, _seats)
	var near := _fan(5, 3, 5)
	# Up there nobody sees more than a coat and a head.
	var far := _fan(4, 2, 2)
	for key: String in _people:
		if key == "seats" or (_people[key] as PackedFloat32Array).is_empty():
			continue
		var crowd := MultiMesh.new()
		crowd.transform_format = MultiMesh.TRANSFORM_3D
		crowd.use_custom_data = true
		crowd.mesh = near if key.begins_with("front") else far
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


func _fan(sides: int, rings: int, parts: int) -> ArrayMesh:
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Coat, head, legs, arms: the first ones matter most.
	var all := [[Vector3(0, 0.68, 0), Vector3(0.22, 0.34, 0.15), 0.0], [Vector3(0, 1.10, 0.02), Vector3(0.095, 0.135, 0.115), 1.0], [Vector3(0, 0.38, 0.20), Vector3(0.19, 0.10, 0.27), 0.0], [Vector3(-0.23, 0.68, 0.07), Vector3(0.065, 0.23, 0.10), 0.0], [Vector3(0.23, 0.68, 0.07), Vector3(0.065, 0.23, 0.10), 0.0]]
	for part: Array in all.slice(0, parts):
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


func _on_wall(i: int, words: String, high: float, up: float, color: Color, off := -0.04) -> void:
	var label := Build.words(self, words, high, _spot(i, off, up), color)
	var inward := FootballPlan.out[posmod(i, FootballPlan.wall.size())] * -1.0
	label.basis = Basis.looking_at(-Vector3(inward.x, 0, inward.y), Vector3.UP)


func _towers() -> void:
	var places: Array[Array] = [[_near(150, 118), 47.0], [_near(-150, 118), 47.0], [_near(-150, -118), 47.0], [_near(150, -118), 47.0]]
	for place in places:
		var foot := _spot(place[0], place[1], -2.0)
		var high := 46.0
		var turn := Basis.looking_at(-(Vector3(0, foot.y, 0) - foot).normalized(), Vector3.UP)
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


func _outside() -> void:
	var land := Build.paint(Color(0.10, 0.13, 0.06), 1.0)
	# Leaves a hole for the ballpark, whose floor is lower than the grass in some places.
	var ring := SurfaceTool.new()
	ring.begin(Mesh.PRIMITIVE_TRIANGLES)
	var saved := _surface
	_run(0, FootballPlan.wall.size(), 0.3, -1.2, 70.0, -1.2, Color(0.22, 0.22, 0.22), ring)
	_run(0, FootballPlan.wall.size(), 70.0, -1.2, 1500.0, -1.2, Color(0.07, 0.10, 0.04), ring)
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
			var place := _rng.randi_range(0, FootballPlan.wall.size())
			var far := 62.0 + pow(_rng.randf(), 1.6) * 260.0
			var size := _rng.randf_range(1.1, 1.9)
			trees.set_instance_transform(i, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * size), _spot(place, far, -1.4)))
			trees.set_instance_custom_data(i, Color(_rng.randf_range(0.05, 0.11), _rng.randf_range(0.12, 0.19), _rng.randf_range(0.02, 0.05), _rng.randf()))
		var made := MultiMeshInstance3D.new()
		made.multimesh = trees
		made.material_override = foliage
		add_child(made)
	_city()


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
		blocks.set_instance_transform(i, Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.3, 0.3)) * Basis.from_scale(Vector3(wide, tall, _rng.randf_range(20.0, 36.0))), Vector3(cos(turn) * far, tall / 2.0 - 2.0, sin(turn) * far)))
		var tone := _rng.randf_range(0.18, 0.45)
		blocks.set_instance_custom_data(i, Color(tone * _rng.randf_range(0.95, 1.25), tone, tone * _rng.randf_range(0.75, 1.0)))
	var made := MultiMeshInstance3D.new()
	made.multimesh = blocks
	made.material_override = look
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(made)
