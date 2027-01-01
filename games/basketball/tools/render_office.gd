extends SceneTree
## Made the picture of the office behind the menus, ui/backdrops/office.webp. Run it with a window; it writes office.png.
var room := Node3D.new()

func _init() -> void:
	_run.call_deferred()

func mat(color: Color, rough := 0.7, metal := 0.0, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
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

func box(at: Vector3, size: Vector3, m: Material, turn := Vector3.ZERO) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return put(b, at, m, turn)

func tube(at: Vector3, low: float, top: float, tall: float, m: Material, turn := Vector3.ZERO) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.bottom_radius = low
	c.top_radius = top
	c.height = tall
	c.radial_segments = 40
	return put(c, at, m, turn)

func ball(at: Vector3, r: float, m: Material) -> void:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2
	put(s, at, m)
	for turn: Vector3 in [Vector3(0, 0, 0), Vector3(90, 0, 0), Vector3(90, 90, 0)]:
		var t := TorusMesh.new()
		t.inner_radius = r * 0.985
		t.outer_radius = r * 1.012
		put(t, at, mat(Color(0.02, 0.02, 0.02)), turn + Vector3(12, 25, 8))

func trophy(at: Vector3, s: float) -> void:
	var gold := mat(Color(0.95, 0.75, 0.35), 0.22, 1.0)
	box(at + Vector3(0, 0.05 * s, 0), Vector3(0.16, 0.1, 0.16) * s, mat(Color(0.12, 0.06, 0.03), 0.3))
	tube(at + Vector3(0, 0.17 * s, 0), 0.05 * s, 0.018 * s, 0.14 * s, gold)
	tube(at + Vector3(0, 0.33 * s, 0), 0.03 * s, 0.1 * s, 0.2 * s, gold)
	var b := SphereMesh.new()
	b.radius = 0.075 * s
	b.height = 0.15 * s
	put(b, at + Vector3(0, 0.48 * s, 0), gold)

func light(at: Vector3, energy: float, reach: float, color := Color.WHITE, size := 0.1) -> void:
	var l := OmniLight3D.new()
	l.light_energy = energy
	l.omni_range = reach
	l.light_color = color
	l.light_size = size
	l.shadow_enabled = true
	room.add_child(l)
	l.position = at

func pennant(at: Vector3, tall: float, wide: float, m: Material) -> void:
	var p := PrismMesh.new()
	p.size = Vector3(wide, tall, 0.01)
	put(p, at, m, Vector3(0, 0, 180))

func _run() -> void:
	root.size = Vector2i(1920, 1080)
	root.add_child(room)
	var wood := mat(Color(0.32, 0.17, 0.09), 0.35)
	var dark := mat(Color(0.10, 0.09, 0.09), 0.45)
	var wall := mat(Color(0.42, 0.42, 0.44), 0.9)
	var steel := mat(Color(0.7, 0.72, 0.75), 0.3, 1.0)
	var paper := mat(Color(0.92, 0.91, 0.88), 0.9)
	box(Vector3(0, 1.6, -3), Vector3(9, 3.4, 0.1), wall)
	box(Vector3(-4.4, 1.6, 0), Vector3(0.1, 3.4, 7), wall)
	box(Vector3(4.4, 1.6, 0), Vector3(0.1, 3.4, 7), wall)
	box(Vector3(0, -0.05, 0), Vector3(9, 0.1, 7), mat(Color(0.16, 0.15, 0.16), 0.9))
	box(Vector3(0, 3.3, 0), Vector3(9, 0.1, 7), wall)
	box(Vector3(0, 0.5, -2.93), Vector3(9, 1.0, 0.05), wood)
	box(Vector3(0, 1.03, -2.9), Vector3(9, 0.05, 0.1), wood)
	# The shelves with the trophies.
	box(Vector3(-2.2, 1.2, -2.7), Vector3(2.2, 0.04, 0.4), wood)
	for y: float in [0.45, 1.2, 1.95, 2.65]:
		box(Vector3(-2.2, y, -2.7), Vector3(2.2, 0.05, 0.42), wood)
	for x: float in [-3.3, -1.1]:
		box(Vector3(x, 1.4, -2.7), Vector3(0.06, 2.8, 0.42), wood)
	trophy(Vector3(-3.0, 1.98, -2.7), 1.0)
	trophy(Vector3(-2.6, 1.98, -2.7), 0.75)
	trophy(Vector3(-1.45, 1.98, -2.7), 1.05)
	trophy(Vector3(-1.4, 1.22, -2.7), 0.85)
	ball(Vector3(-2.05, 2.1, -2.7), 0.12, mat(Color(0.75, 0.33, 0.12), 0.6))
	var books := RandomNumberGenerator.new()
	books.seed = 4
	for row: float in [0.48, 1.23]:
		var x := -3.2
		while x < -1.75:
			var wide := books.randf_range(0.03, 0.07)
			var tall := books.randf_range(0.26, 0.4)
			box(Vector3(x, row + tall / 2, -2.68), Vector3(wide, tall, 0.24), mat(Color.from_hsv(books.randf(), 0.5, books.randf_range(0.2, 0.7)), 0.7), Vector3(0, 0, 0 if books.randf() > 0.12 else 7))
			x += wide + 0.006
	# Framed pictures, a framed jersey and pennants.
	for frame: Array in [[0.0, 2.15, 1.05, 1.25], [1.0, 2.35, 0.6, 0.45], [1.0, 1.75, 0.6, 0.5]]:
		box(Vector3(frame[0], frame[1], -2.92), Vector3(frame[2], frame[3], 0.05), dark)
		box(Vector3(frame[0], frame[1], -2.89), Vector3(frame[2] - 0.1, frame[3] - 0.1, 0.03), paper if frame[0] > 0 else mat(Color(0.2, 0.2, 0.22), 0.4))
	box(Vector3(0, 2.1, -2.865), Vector3(0.5, 0.8, 0.02), mat(Color(0.85, 0.85, 0.9), 0.9))
	for x: float in [-0.2, 0.2]:
		box(Vector3(x, 2.52, -2.865), Vector3(0.09, 0.2, 0.02), mat(Color(0.85, 0.85, 0.9), 0.9))
	box(Vector3(-0.08, 2.15, -2.85), Vector3(0.05, 0.35, 0.01), dark)
	box(Vector3(0.08, 2.15, -2.85), Vector3(0.05, 0.35, 0.01), dark)
	for i in 5:
		pennant(Vector3(-0.6 + i * 0.62, 3.02, -2.9), 0.42, 0.34, mat(Color(0.75, 0.75, 0.8) if i % 2 == 0 else Color(0.35, 0.35, 0.4), 0.9))
	# The window with its blinds, and the night outside.
	box(Vector3(2.9, 1.95, -2.94), Vector3(1.7, 1.6, 0.03), mat(Color(0.5, 0.6, 0.85), 1.0, 0.0, 2.2))
	for i in 22:
		box(Vector3(2.9, 1.2 + i * 0.072, -2.85), Vector3(1.7, 0.045, 0.012), mat(Color(0.75, 0.75, 0.78), 0.6), Vector3(38, 0, 0))
	for x: float in [2.02, 3.78]:
		box(Vector3(x, 1.95, -2.88), Vector3(0.09, 1.75, 0.1), wood)
	for y: float in [1.1, 2.8]:
		box(Vector3(2.9, y, -2.88), Vector3(1.85, 0.09, 0.1), wood)
	# The desk.
	box(Vector3(0.7, 0.78, -0.6), Vector3(3.4, 0.07, 1.3), wood)
	box(Vector3(-0.8, 0.38, -0.6), Vector3(0.5, 0.76, 1.15), wood)
	box(Vector3(2.2, 0.38, -0.6), Vector3(0.5, 0.76, 1.15), wood)
	box(Vector3(0.7, 0.5, -1.15), Vector3(2.6, 0.5, 0.04), wood)
	# An old television with a game on it, on a cart.
	box(Vector3(-3.2, 0.45, -0.9), Vector3(0.9, 0.06, 0.7), steel)
	box(Vector3(-3.2, 0.85, -0.9), Vector3(0.82, 0.68, 0.6), dark, Vector3(0, 38, 0))
	var glow := box(Vector3(-3.01, 0.87, -0.655), Vector3(0.6, 0.46, 0.02), mat(Color(0.55, 0.7, 1.0), 0.4, 0.0, 1.6), Vector3(0, 38, 0))
	glow.name = "tv"
	# The computer, the lamp, the mug, paper and a clipboard.
	box(Vector3(1.55, 1.12, -0.75), Vector3(0.62, 0.42, 0.04), dark, Vector3(-6, -24, 0))
	box(Vector3(1.54, 1.12, -0.722), Vector3(0.57, 0.37, 0.01), mat(Color(0.45, 0.6, 0.95), 0.4, 0.0, 1.1), Vector3(-6, -24, 0))
	box(Vector3(1.55, 0.88, -0.78), Vector3(0.08, 0.16, 0.05), dark)
	box(Vector3(1.55, 0.825, -0.76), Vector3(0.3, 0.02, 0.2), dark, Vector3(0, -24, 0))
	box(Vector3(1.4, 0.83, -0.38), Vector3(0.46, 0.02, 0.16), mat(Color(0.2, 0.2, 0.22), 0.5), Vector3(0, -24, 0))
	tube(Vector3(-0.35, 0.83, -0.75), 0.12, 0.12, 0.03, steel)
	tube(Vector3(-0.35, 1.04, -0.75), 0.012, 0.012, 0.42, steel)
	tube(Vector3(-0.27, 1.28, -0.7), 0.15, 0.06, 0.17, mat(Color(0.5, 0.52, 0.55), 0.35, 0.5), Vector3(0, 0, 18))
	tube(Vector3(0.62, 0.87, -0.35), 0.042, 0.045, 0.11, paper)
	var handle := TorusMesh.new()
	handle.inner_radius = 0.02
	handle.outer_radius = 0.034
	put(handle, Vector3(0.67, 0.875, -0.35), paper, Vector3(90, 0, 0))
	for i in 5:
		box(Vector3(0.12 + i * 0.03, 0.82 + i * 0.004, -0.42 - i * 0.02), Vector3(0.22, 0.003, 0.3), paper, Vector3(0, -12 + i * 9, 0))
	box(Vector3(0.95, 0.825, -0.4), Vector3(0.25, 0.012, 0.36), mat(Color(0.4, 0.25, 0.14), 0.6), Vector3(0, 17, 0))
	box(Vector3(0.95, 0.834, -0.39), Vector3(0.21, 0.004, 0.3), paper, Vector3(0, 17, 0))
	ball(Vector3(2.1, 0.94, -0.5), 0.12, mat(Color(0.75, 0.33, 0.12), 0.6))
	# The chair behind the desk.
	var leather := mat(Color(0.12, 0.09, 0.08), 0.35)
	var back := CapsuleMesh.new()
	back.radius = 0.3
	back.height = 1.0
	put(back, Vector3(0.6, 1.15, -1.75), leather, Vector3(-6, 0, 0), Vector3(1.0, 1.0, 0.35))
	for x: float in [0.22, 0.98]:
		box(Vector3(x, 0.88, -1.5), Vector3(0.08, 0.06, 0.4), leather)
	light(Vector3(-0.22, 1.2, -0.66), 1.5, 4.0, Color(1.0, 0.95, 0.85), 0.05)
	light(Vector3(2.6, 2.0, -2.3), 1.6, 5.0, Color(0.7, 0.8, 1.0), 0.4)
	light(Vector3(-2.6, 0.9, -0.2), 0.7, 3.0, Color(0.7, 0.8, 1.0), 0.2)
	light(Vector3(-2.2, 2.9, -1.9), 1.1, 2.6, Color(1, 0.95, 0.9), 0.1)
	light(Vector3(0.0, 3.1, -2.1), 0.8, 2.6, Color(1, 0.95, 0.9), 0.1)
	var world := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.6, 0.7, 1.0)
	e.ambient_light_energy = 0.10
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.ssao_enabled = true
	e.ssil_enabled = true
	e.glow_enabled = true
	e.ssr_enabled = true
	world.environment = e
	root.add_child(world)
	var cam := Camera3D.new()
	cam.fov = 58
	root.add_child(cam)
	cam.look_at_from_position(Vector3(-0.35, 1.45, 2.3), Vector3(0.05, 1.32, -2.0))
	var dof := CameraAttributesPractical.new()
	dof.dof_blur_far_enabled = false
	cam.attributes = dof
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	var shot := root.get_texture().get_image()
	shot.save_png("office.png")
	quit()
