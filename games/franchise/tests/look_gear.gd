extends SceneTree
## Every piece of gear on its own, from three sides: <png>
func _initialize() -> void:
	root.size = Vector2i(1800, 1000)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.msaa_3d = Viewport.MSAA_4X
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.72, 0.74, 0.77)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.9, 0.93, 1.0)
	env.environment.ambient_light_energy = 0.6
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -30, 0)
	sun.light_energy = 1.4
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 8.0
	root.add_child(sun)
	var names: Array[String] = ["catcher_helmet", "umpire_mask", "batting_helmet", "cap", "chest_protector", "leg_guard"]
	var kinds: Array[String] = []
	var only := OS.get_cmdline_user_args().slice(1)
	for name in names:
		if only.is_empty() or name in only:
			kinds.append(name)
	for i in kinds.size():
		for turn in 3:
			var made := Gear.make(kinds[i], Color("16264f"), Color("a5161f"), Color("c99a5a") if kinds[i] == "umpire_mask" else Color("a5161f"))
			var hold := Node3D.new()
			root.add_child(hold)
			hold.position = Vector3(i * 0.52, -turn * 0.54, 0)
			hold.add_child(made)
			if kinds[i] == "leg_guard":
				made.rotation.x = PI
				made.rotation.y = PI
				made.position.y = 0.17
			hold.rotation = Vector3([0.1, 0.0, 0.1][turn], [0.35, 1.5, 3.6][turn], 0)
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 1.72
	camera.position = Vector3((kinds.size() - 1) * 0.26, -0.55, 3)
	camera.current = true
	for i in 8:
		await process_frame
	root.size = Vector2i(1800, 1000)
	for i in 4:
		await process_frame
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	quit()
