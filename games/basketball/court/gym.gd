class_name Gym
extends Node3D
## The building around a court: seats on four sides, lights, banners, a scoreboard and the tables and chairs along the side.

## Rows of seats, and whether the big scoreboard hangs over the court, for a small gym, a mid-sized one and an arena.
const ROWS_BY_SIZE: Array[int] = [5, 9, 15]
const RISE := 0.36
const DEEP := 0.82
## Where the first row starts, from the middle.
const SIDE := 11.4
const END := 20.2
const ROOF := 17.0

var court: Court
var primary: Color
var secondary: Color
## The big one in an arena, or null.
var scoreboard: Jumbotron
var walls: Array[WallBoard] = []
var rows := 15
## Every place to sit, and the people there once fill() was called.
var seats: Array[Transform3D] = []
var crowd: Crowd


static func make(school: String, nickname: String, color: Color, second: Color, sponsors: Array = [], banners: Array = [], size := 2, rules: GameRules = null) -> Gym:
	var made := Gym.new()
	made.primary = color
	made.rows = ROWS_BY_SIZE[clampi(size, 0, 2)]
	made.secondary = second
	made.court = Court.make(school, nickname, color, second, str(sponsors[0]["name"]) if not sponsors.is_empty() else "", rules)
	made.add_child(made.court)
	made._light()
	made._walls()
	made._seats()
	made._sideline(sponsors)
	made._hang_scoreboard(nickname, sponsors, size)
	made._banners(banners)
	return made


## Lets the people in. The colors are the two of the home team and the two of the visitors.
func fill(colors: Array[Color], seed_number := 0) -> void:
	crowd = Crowd.make(seats, colors, [0.82, 0.88, 0.93][ROWS_BY_SIZE.find(rows)], seed_number)
	add_child(crowd)


## New numbers on whatever scoreboard this place has. See Jumbotron.empty_data.
func show_data(data: Dictionary) -> void:
	if scoreboard:
		scoreboard.show_data(data)
	for wall in walls:
		wall.show_data(data)


## What the live picture of the big scoreboard follows.
func follow(what: Node3D) -> void:
	if scoreboard:
		scoreboard.follow = what


## Only big programs have a jumbotron. A mid-sized place hangs a plain box with four sides, and a small gym has a board on each end wall.
func _hang_scoreboard(nickname: String, sponsors: Array, size: int) -> void:
	if size >= 2:
		scoreboard = Jumbotron.make(nickname, primary, secondary, sponsors)
		scoreboard.position.y = 10.7
		add_child(scoreboard)
		return
	var data := Jumbotron.empty_data(nickname, primary, CourtPrints.ink_on(primary, secondary))
	var steel := Build.paint(Color(0.3, 0.31, 0.34), 0.5, 0.5)
	for turn in 4 if size == 1 else 2:
		var board := WallBoard.make(data, primary, Vector2(4.4, 2.2) if size == 1 else Vector2(5.2, 2.6))
		var way := Vector3.BACK.rotated(Vector3.UP, turn * PI / 2.0 if size == 1 else PI / 2.0 + turn * PI)
		board.position = way * (2.25 if size == 1 else END + rows * DEEP * 0.62 + 1.7) + Vector3(0, 9.6 if size == 1 else 8.1, 0)
		# The box over the court faces out, the boards on the walls face the court.
		board.rotation.y = atan2(way.x, way.z) + (0.0 if size == 1 else PI)
		add_child(board)
		walls.append(board)
	if size == 1:
		for x: float in [-1.9, 1.9]:
			for z: float in [-1.9, 1.9]:
				Build.bar(self, Vector3(x, 10.7, z), Vector3(x, ROOF - 0.3, z), 0.025, steel)
		Build.box(self, Vector3(4.4, 0.12, 4.4), Vector3(0, 10.72, 0), Build.paint(Color(0.05, 0.055, 0.065), 0.5))


func _light() -> void:
	var world := WorldEnvironment.new()
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color(0.012, 0.014, 0.02)
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color(0.86, 0.9, 1.0)
	air.ambient_light_energy = 0.75
	air.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	air.tonemap_white = 5.0
	air.ssao_enabled = true
	air.ssao_radius = 0.7
	air.ssao_intensity = 1.6
	air.ssr_enabled = true
	air.ssr_max_steps = 48
	air.ssr_fade_in = 0.1
	air.ssr_fade_out = 1.5
	air.glow_enabled = true
	air.glow_intensity = 0.35
	air.glow_hdr_threshold = 1.8
	world.environment = air
	add_child(world)
	for x: float in [-10.5, 0.0, 10.5]:
		for z: float in [-9.0, 9.0]:
			var lamp := SpotLight3D.new()
			lamp.position = Vector3(x, ROOF - 2.2, z)
			lamp.spot_range = 34.0
			lamp.spot_angle = 50.0
			lamp.spot_angle_attenuation = 0.7
			lamp.spot_attenuation = 0.6
			lamp.light_energy = 3.5
			lamp.light_specular = 0.09
			lamp.light_color = Color(1.0, 0.97, 0.92)
			lamp.light_size = 0.5
			lamp.shadow_enabled = true
			lamp.shadow_blur = 1.6
			# Without this, cloth that lies on the skin gets grey blotches.
			lamp.shadow_normal_bias = 3.0
			add_child(lamp)
			lamp.look_at_from_position(lamp.position, Vector3(x * 0.82, 0, z * 0.12), Vector3.RIGHT)
	# Softer light on the seats.
	for at: Vector3 in [Vector3(-9, 11, 15), Vector3(9, 11, 15), Vector3(-9, 11, -15), Vector3(9, 11, -15), Vector3(-21, 10, 0), Vector3(21, 10, 0)]:
		var fill := OmniLight3D.new()
		fill.position = at
		fill.omni_range = 19.0
		fill.omni_attenuation = 0.8
		fill.light_energy = 3.2
		fill.light_specular = 0.1
		fill.light_color = Color(0.93, 0.95, 1.0)
		add_child(fill)
	var probe := ReflectionProbe.new()
	probe.position = Vector3(0, 6, 0)
	probe.size = Vector3(66, 30, 52)
	probe.box_projection = true
	probe.interior = true
	probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	probe.intensity = 0.75
	add_child(probe)


func _walls() -> void:
	var wall := Build.paint(Color(0.30, 0.31, 0.34), 0.9)
	var stripe := Build.paint(primary.lightened(0.06), 0.8)
	var roof := Build.paint(Color(0.05, 0.058, 0.075), 0.95)
	var concrete := Build.paint(Color(0.17, 0.175, 0.19), 0.85)
	var wide := SIDE + rows * DEEP + 2.0
	var long := END + rows * DEEP * 0.62 + 2.0
	for way: float in [-1.0, 1.0]:
		Build.box(self, Vector3(long * 2.0, ROOF, 0.4), Vector3(0, ROOF / 2.0, way * wide), wall)
		Build.box(self, Vector3(long * 2.0, 1.1, 0.06), Vector3(0, 9.4, way * (wide - 0.24)), stripe)
		Build.box(self, Vector3(0.4, ROOF, wide * 2.0), Vector3(way * long, ROOF / 2.0, 0), wall)
		Build.box(self, Vector3(0.06, 1.1, wide * 2.0), Vector3(way * (long - 0.24), 9.4, 0), stripe)
	Build.box(self, Vector3(long * 2.0, 0.4, wide * 2.0), Vector3(0, ROOF + 0.2, 0), roof)
	Build.box(self, Vector3(long * 2.0, 0.1, wide * 2.0), Vector3(0, -0.06, 0), concrete)
	var steel := Build.paint(Color(0.13, 0.14, 0.16), 0.7, 0.3)
	for i in 9:
		var x := (-1.0 + i / 4.0) * minf(26.0, long - 0.6)
		Build.box(self, Vector3(0.16, 0.16, wide * 2.0), Vector3(x, ROOF - 0.3, 0), steel)
		Build.box(self, Vector3(0.16, 0.16, wide * 2.0), Vector3(x, ROOF - 1.7, 0), steel)
		for j in 16:
			var z := -wide + wide * 2.0 * j / 16.0
			var up := j % 2 == 0
			Build.beam(self, Vector3(x, ROOF - (1.7 if up else 0.3), z), Vector3(x, ROOF - (0.3 if up else 1.7), z + wide / 8.0), 0.07, 0.07, steel)
	# The lamps themselves.
	var glow := Build.paint(Color(1.0, 0.97, 0.9), 0.5, 0.0, 5.0)
	for x: float in [-13.0, -6.5, 0.0, 6.5, 13.0]:
		for z: float in [-9.0, -5.0, 5.0, 9.0]:
			Build.box(self, Vector3(1.5, 0.12, 0.6), Vector3(x, ROOF - 1.95, z), glow)


## Steps of concrete with folding seats in the school's color.
func _seats() -> void:
	var concrete := Build.paint(Color(0.21, 0.215, 0.23), 0.9)
	var front := Build.paint(primary.lightened(0.04), 0.6)
	var spots: Array[Transform3D] = []
	for way: float in [-1.0, 1.0]:
		for row in rows:
			var y := 0.55 + row * RISE
			var out := SIDE + row * DEEP
			Build.box(self, Vector3(33.0, y, DEEP), Vector3(0, y / 2.0, way * (out + DEEP / 2.0)), concrete)
			_row(spots, Vector3(0, y, way * (out + 0.5)), Vector3.RIGHT, 33.0, 0.0 if way < 0.0 else PI)
			if row < mini(rows, 9):
				var far := END + row * DEEP
				Build.box(self, Vector3(DEEP, y, 19.0), Vector3(way * (far + DEEP / 2.0), y / 2.0, 0), concrete)
				_row(spots, Vector3(way * (far + 0.5), y, 0), Vector3.BACK, 19.0, PI / 2.0 if way < 0.0 else -PI / 2.0)
		Build.box(self, Vector3(33.0, 1.0, 0.08), Vector3(0, 0.5, way * (SIDE - 0.04)), front)
		Build.box(self, Vector3(0.08, 1.0, 19.0), Vector3(way * (END - 0.04), 0.5, 0), front)
	seats = spots
	var seat := SurfaceTool.new()
	for part: Array in [[Vector3(0.44, 0.06, 0.4), Vector3(0, 0.42, 0.02)], [Vector3(0.44, 0.44, 0.05), Vector3(0, 0.66, -0.2)], [Vector3(0.05, 0.42, 0.28), Vector3(0.25, 0.3, -0.06)]]:
		var shape := BoxMesh.new()
		shape.size = part[0]
		seat.append_from(shape, 0, Transform3D(Basis(), part[1]))
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = seat.commit()
	many.instance_count = spots.size()
	for i in spots.size():
		many.set_instance_transform(i, spots[i])
		many.set_instance_color(i, Color.WHITE * (0.86 + 0.14 * absf(sin(i * 12.9898))))
	var all := MultiMeshInstance3D.new()
	all.multimesh = many
	var look := Build.paint(primary.lightened(0.14) if primary.get_luminance() < 0.12 else primary, 0.5)
	look.vertex_color_use_as_albedo = true
	all.material_override = look
	all.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(all)


func _row(spots: Array[Transform3D], at: Vector3, along: Vector3, long: float, turn: float) -> void:
	var count := int(long / 0.56)
	for i in count:
		# Aisles.
		if i % 15 in [0, 14]:
			continue
		spots.append(Transform3D(Basis(Vector3.UP, turn), at + along * ((i + 0.5) * 0.56 - count * 0.28)))


## The scorer's table with its sign in the middle, and a row of chairs for each team.
func _sideline(sponsors: Array) -> void:
	var dark := Build.paint(Color(0.05, 0.055, 0.065), 0.5)
	var z := -(Court.WIDE / 2.0 + 1.55)
	Build.box(self, Vector3(8.4, 0.05, 0.62), Vector3(0, 0.78, z), dark)
	Build.box(self, Vector3(8.4, 0.76, 0.08), Vector3(0, 0.39, z + 0.28), dark)
	for i in 3:
		var sponsor: Dictionary = sponsors[i % sponsors.size()] if not sponsors.is_empty() else {"name": "BONSPORTS", "color": "#16181d", "ink": "#ffffff"}
		var x := (i - 1) * 2.78
		Build.box(self, Vector3(2.7, 0.64, 0.02), Vector3(x, 0.41, z + 0.335), Build.paint(Color(str(sponsor["color"])), 0.4, 0.0, 0.55))
		var words := Build.words(self, str(sponsor["name"]), 0.4, Vector3(x, 0.4, z + 0.35), Color(str(sponsor["ink"])), true)
		words.pixel_size *= minf(1.0, 11.0 / maxf(str(sponsor["name"]).length(), 1.0))
	var pad := Build.paint(primary, 0.55)
	var leg := Build.paint(Color(0.6, 0.62, 0.65), 0.3, 0.8)
	for way: float in [-1.0, 1.0]:
		for i in 14:
			var x := way * (5.4 + i * 0.56)
			Build.box(self, Vector3(0.46, 0.07, 0.44), Vector3(x, 0.45, z - 0.1), pad)
			Build.box(self, Vector3(0.46, 0.42, 0.05), Vector3(x, 0.74, z - 0.33), pad)
			for side: float in [-0.2, 0.2]:
				Build.box(self, Vector3(0.025, 0.44, 0.4), Vector3(x + side, 0.22, z - 0.1), leg)


## Cloth from the roof for what the school has won.
func _banners(texts: Array) -> void:
	for i in texts.size():
		var x := (i - (texts.size() - 1) / 2.0) * 2.3
		var cloth := Build.paint(primary if i % 2 == 0 else secondary, 0.9)
		var ink := Color.WHITE if cloth.albedo_color.get_luminance() < 0.5 else Color(0.08, 0.08, 0.1)
		Build.box(self, Vector3(1.8, 2.7, 0.03), Vector3(x * 1.0 + signf(x + 0.01) * 3.4, 11.9, -minf(20.5, SIDE + rows * DEEP + 1.5)), cloth)
		var words := Build.words(self, str(texts[i]).to_upper().replace(" ", "\n"), 0.31, Vector3(x * 1.0 + signf(x + 0.01) * 3.4, 11.9, -minf(20.47, SIDE + rows * DEEP + 1.47)), ink)
		words.line_spacing = -20
