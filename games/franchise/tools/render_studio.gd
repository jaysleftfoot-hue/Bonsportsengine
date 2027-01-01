extends SceneTree
## Makes the television studio behind the pro football menus, art/football/studio.webp. Run it with a window:
## godot --path . --resolution 1920x1080 --script res://tools/render_studio.gd -- <file.webp>
## The picture has two layers: its colors are the studio itself, and what is missing in alpha is how much light of the
## team's color falls on a spot. The backdrop shader puts the team's color there.
var room := Node3D.new()
var plain: Array = []
var team: Array = []


func _init() -> void:
	_run.call_deferred()


func mat(color: Color, rough := 0.7, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	return m


## Something that shines by itself: for the studio, or in the team's color.
func glow(color: Color, power: float, for_team := false) -> StandardMaterial3D:
	var m := mat(Color.BLACK, 0.5)
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = power
	(team if for_team else plain).append([m, power])
	return m


func put(mesh: Mesh, at: Vector3, m: Material, turn := Vector3.ZERO, zoom := Vector3.ONE) -> MeshInstance3D:
	var one := MeshInstance3D.new()
	one.mesh = mesh
	one.material_override = m
	room.add_child(one)
	one.position = at
	one.rotation_degrees = turn
	one.scale = zoom
	return one


func box(at: Vector3, size: Vector3, m: Material, turn := Vector3.ZERO) -> void:
	var b := BoxMesh.new()
	b.size = size
	put(b, at, m, turn)


func ring(at: Vector3, inner: float, outer: float, m: Material, turn := Vector3.ZERO, zoom := Vector3.ONE) -> void:
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	t.rings = 160
	t.ring_segments = 12
	put(t, at, m, turn, zoom)


func words(text: String, at: Vector3, size: float, m: Material, turn := Vector3.ZERO) -> void:
	var t := TextMesh.new()
	var font := FontVariation.new()
	font.base_font = load("res://assets/shared/fonts/SairaItalic.ttf")
	font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 850}
	t.font = font
	t.text = text
	t.font_size = 64
	t.pixel_size = size / 64.0
	t.depth = 0.03
	put(t, at, m, turn)


func light(at: Vector3, power: float, reach: float, color: Color, for_team := false) -> void:
	var one := OmniLight3D.new()
	one.position = at
	one.light_energy = power
	one.omni_range = reach
	one.light_color = color
	one.shadow_enabled = true
	room.add_child(one)
	(team if for_team else plain).append([one, power])


func layer(on: Array, much: float) -> void:
	for one: Array in on:
		if one[0] is StandardMaterial3D:
			one[0].emission_energy_multiplier = one[1] * much
		else:
			one[0].light_energy = one[1] * much


## A screen in a steel frame, with a football on the team's color.
func screen(at: Vector3, size: Vector2, turn: float, text := "") -> void:
	var facing := Basis(Vector3.UP, deg_to_rad(turn))
	var rot := Vector3(0, turn, 0)
	box(at, Vector3(size.x + 0.14, size.y + 0.14, 0.10), mat(Color(0.35, 0.37, 0.40), 0.25, 0.9), rot)
	box(at + facing * Vector3(0, 0, 0.055), Vector3(size.x, size.y, 0.02), glow(Color.WHITE, 0.55, true), rot)
	var bright := glow(Color(0.95, 0.97, 1.0), 0.8)
	if text != "":
		var lines := text.split("/")
		for i in lines.size():
			words(lines[i], at + facing * Vector3(0, size.y * (0.20 - 0.40 * i) if lines.size() > 1 else 0.0, 0.08), size.y * (0.30 if lines.size() > 1 else 0.40), bright, rot)
	else:
		var ball := SphereMesh.new()
		ball.radius = size.y * 0.22
		ball.height = size.y * 0.44
		put(ball, at + facing * Vector3(0, 0, 0.07), bright, Vector3(0, turn, 28), Vector3(1.65, 1.0, 0.1))
		laces(at + facing * Vector3(0, 0, 0.11), size.y * 0.22, turn)


## The laces of a football, dark on its bright side.
func laces(at: Vector3, size: float, turn: float) -> void:
	var rot := Vector3(0, turn, 28)
	var tilt := Basis.from_euler(Vector3(0, deg_to_rad(turn), deg_to_rad(28)))
	var black := mat(Color(0.01, 0.01, 0.012), 1.0)
	box(at + tilt * Vector3(0, size * 0.18, 0), Vector3(size * 1.1, size * 0.09, 0.02), black, rot)
	for i in 4:
		box(at + tilt * Vector3((i - 1.5) * size * 0.28, size * 0.18, 0), Vector3(size * 0.08, size * 0.38, 0.02), black, rot)
	for x: float in [-1.0, 1.0]:
		box(at + tilt * Vector3(x * size * 1.12, 0, 0), Vector3(size * 0.12, size * 1.7, 0.02), black, rot)


func _run() -> void:
	root.add_child(room)
	root.msaa_3d = Viewport.MSAA_8X
	var dark := mat(Color(0.030, 0.033, 0.040), 0.18, 0.4)
	var steel := mat(Color(0.32, 0.34, 0.37), 0.28, 0.9)
	# The floor: shiny black, with a strip of field running through the middle.
	box(Vector3(0, -0.05, -6), Vector3(40, 0.1, 40), dark)
	for i in 16:
		box(Vector3(0, 0.012, 3.0 - i * 1.5), Vector3(5.6, 0.02, 1.5), mat(Color(0.055, 0.20, 0.035) if i % 2 == 0 else Color(0.085, 0.28, 0.05), 0.95))
		box(Vector3(0, 0.026, 3.0 - i * 1.5 + 0.75), Vector3(5.6, 0.006, 0.07), mat(Color(0.85, 0.87, 0.85), 0.9))
		for x: float in [-0.7, 0.7]:
			box(Vector3(x, 0.026, 3.0 - i * 1.5), Vector3(0.05, 0.006, 0.4), mat(Color(0.85, 0.87, 0.85), 0.9))
	for x: float in [-2.86, 2.86]:
		box(Vector3(x, 0.03, -8), Vector3(0.09, 0.05, 24), glow(Color(0.85, 0.93, 1.0), 2.4))
	# The rings of light under the roof.
	ring(Vector3(0, 5.0, -5), 8.2, 8.5, glow(Color(0.10, 0.42, 1.0), 3.0), Vector3(6, 0, 0), Vector3(1, 0.7, 1))
	ring(Vector3(0, 5.7, -5), 6.6, 6.75, glow(Color(0.45, 0.95, 0.12), 2.0), Vector3(3, 0, 5), Vector3(1, 0.7, 1))
	ring(Vector3(0, 6.2, -6), 4.4, 4.9, glow(Color.WHITE, 0.35, true), Vector3(0, 0, -4), Vector3(1, 0.5, 1))
	ring(Vector3(0, 4.55, -5), 8.0, 8.9, dark, Vector3(6, 0, 0), Vector3(1, 0.5, 1))
	box(Vector3(0, 7.6, -6), Vector3(40, 0.1, 40), mat(Color(0.03, 0.03, 0.035), 0.9))
	for i in 9:
		for k in 5:
			var spot := Vector3(-8 + i * 2.0, 6.9, -13 + k * 2.6)
			var cap := CylinderMesh.new()
			cap.top_radius = 0.13
			cap.bottom_radius = 0.17
			cap.height = 0.35
			put(cap, spot, steel)
			var bulb := SphereMesh.new()
			bulb.radius = 0.11
			bulb.height = 0.12
			put(bulb, spot - Vector3(0, 0.2, 0), glow(Color(1, 0.96, 0.9), 7.0))
	for k in 5:
		for y: float in [7.0, 7.35]:
			box(Vector3(0, y, -13 + k * 2.6), Vector3(24, 0.06, 0.06), steel)
	# The wall at the back, with a big screen of the show.
	box(Vector3(0, 3.5, -16), Vector3(30, 9, 0.2), dark)
	for i in 13:
		box(Vector3(-12 + i * 2.0, 3.2, -15.8), Vector3(0.10, 6.4, 0.1), glow(Color(0.25, 0.5, 1.0), 0.8 if i % 2 == 0 else 0.25))
	screen(Vector3(0, 3.0, -15.4), Vector2(7.2, 3.4), 0, "BON SPORTS/FOOTBALL")
	# Screens on the left, one over the other.
	for one: Array in [[Vector3(-5.6, 2.95, -4.2), Vector2(2.3, 1.45), 42.0, ""], [Vector3(-5.6, 1.15, -4.2), Vector2(2.3, 1.45), 42.0, "FOURTH/& BON"], [Vector3(-3.95, 2.55, -6.6), Vector2(1.0, 0.7), 34.0, ""], [Vector3(-3.95, 1.55, -6.6), Vector2(1.0, 0.7), 34.0, ""], [Vector3(-7.4, 4.5, -5.6), Vector2(3.4, 1.0), 40.0, "BON SPORTS"]]:
		screen(one[0], one[1], one[2], one[3])
	# Tall frames of light on the right.
	for i in 4:
		var at := Vector3(5.4 - i * 0.55, 2.0, -3.6 - i * 2.3)
		var turn := -44.0 + i * 6.0
		var facing := Basis(Vector3.UP, deg_to_rad(turn))
		var white := glow(Color(0.92, 0.96, 1.0), 3.4)
		for x: float in [-0.75, 0.75]:
			box(at + facing * Vector3(x, 0, 0), Vector3(0.07, 3.8, 0.12), white, Vector3(0, turn, 0))
		for y: float in [-1.9, 1.9]:
			box(at + Vector3(0, y, 0), Vector3(1.57, 0.07, 0.12), white, Vector3(0, turn, 0))
		box(at - facing * Vector3(0, 0, 0.05), Vector3(1.45, 3.75, 0.04), glow(Color.WHITE, 0.32, true), Vector3(0, turn, 0))
		var ball := SphereMesh.new()
		ball.radius = 0.30
		ball.height = 0.60
		put(ball, at + facing * Vector3(0, 0.5, 0.02), glow(Color(0.95, 0.97, 1.0), 1.0), Vector3(0, turn, 28), Vector3(1.5, 0.95, 0.1))
		laces(at + facing * Vector3(0, 0.5, 0.06), 0.28, turn)
		words("BON", at + facing * Vector3(0, -0.45, 0.03), 0.55, glow(Color(0.95, 0.97, 1.0), 1.0), Vector3(0, turn, 0))
		light(at + facing * Vector3(0, 0, 1.0), 0.8, 5.0, Color(0.85, 0.92, 1.0))
		light(at + facing * Vector3(0, 0, 1.0), 1.2, 6.0, Color.WHITE, true)
	light(Vector3(0, 5.5, -3), 1.8, 12.0, Color(0.9, 0.95, 1.0))
	light(Vector3(0, 4.5, -10), 1.6, 12.0, Color(0.6, 0.75, 1.0))
	light(Vector3(-4.4, 2.4, -3.2), 1.6, 7.0, Color.WHITE, true)
	light(Vector3(0, 3.0, -13), 2.0, 9.0, Color.WHITE, true)
	var world := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color.BLACK
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.5, 0.65, 1.0)
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.ssao_enabled = true
	e.glow_enabled = true
	e.glow_intensity = 0.45
	e.ssr_enabled = true
	e.ssr_max_steps = 256
	world.environment = e
	root.add_child(world)
	var cam := Camera3D.new()
	cam.fov = 62
	root.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.75, 3.6), Vector3(0, 2.35, -4))
	var layers: Array[Image] = []
	for i in 2:
		layer(plain, 1.0 - i)
		layer(team, i)
		e.ambient_light_energy = 0.30 if i == 0 else 0.0
		for wait in 40:
			await process_frame
		await RenderingServer.frame_post_draw
		var shot := root.get_texture().get_image()
		shot.convert(Image.FORMAT_RGBA8)
		layers.append(shot)
	var made := layers[0]
	for y in made.get_height():
		for x in made.get_width():
			var color := made.get_pixel(x, y)
			color.a = 1.0 - layers[1].get_pixel(x, y).get_luminance() * 0.9
			made.set_pixel(x, y, color)
	var path := OS.get_cmdline_user_args()[0]
	made.save_webp(path, true, 0.9)
	layers[0].convert(Image.FORMAT_RGB8)
	layers[0].save_png(path + "_a.png")
	layers[1].save_png(path + "_b.png")
	quit()
