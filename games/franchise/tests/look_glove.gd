extends SceneTree
## Pictures of the gloves from three sides.
func _initialize() -> void:
	root.size = Vector2i(1600, 1100)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.msaa_3d = Viewport.MSAA_4X
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.72, 0.74, 0.77)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.9, 0.93, 1.0)
	env.environment.ambient_light_energy = 0.55
	env.environment.ssao_enabled = true
	env.environment.ssao_radius = 0.05
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -30, 0)
	sun.light_energy = 1.5
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 6.0
	root.add_child(sun)
	var kinds: Array = Array(OS.get_cmdline_user_args()).slice(1)
	var words: Array = Array(OS.get_environment("GLOVES").split(",")) if OS.get_environment("GLOVES") != "" else ["G1000000", "G1010101", "G1401210", "G1620303"]
	for i in kinds.size():
		for turn in 3:
			var made := Leather.make(kinds[i], "L", words[i % words.size()], Color("a8281f"))
			made.position = Vector3(i * 0.36, -turn * 0.36, 0) if kinds.size() > 1 else Vector3(turn * 0.32 - 0.32, -0.23, 1.35)
			made.rotation.y = [0.1, 2.95, 0.95][turn]
			made.rotation.x = [0.0, 0.1, 0.25][turn]
			root.add_child(made)
			if turn == 2:
				var ball := MeshInstance3D.new()
				var shape := SphereMesh.new()
				shape.radius = 0.0366
				shape.height = 0.0732
				ball.mesh = shape
				ball.position = Leather.POCKETS[kinds[i]] * Vector3(-1, 1, 1)
				made.add_child(ball)
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.fov = 23.0 if kinds.size() > 2 else 22.0
	if kinds.size() == 1:
		camera.fov = 23.0 if kinds.size() > 2 else 22.0
	camera.position = Vector3((kinds.size() - 1) * 0.18, -0.20, 2.75)
	camera.current = true
	if kinds.size() == 1:
		camera.fov = 17.0
		camera.position.y = -0.10
	for i in 8:
		await process_frame
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	quit()
