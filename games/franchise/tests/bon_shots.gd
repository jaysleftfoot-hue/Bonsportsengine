extends SceneTree
## Commissioner Bon up close: -- <folder>


func _initialize() -> void:
	var folder := OS.get_cmdline_user_args()[0]
	await process_frame
	var room := Node3D.new()
	root.add_child(room)
	var air := WorldEnvironment.new()
	var made := Environment.new()
	made.background_mode = Environment.BG_COLOR
	made.background_color = Color("3a404c")
	made.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	made.ambient_light_color = Color("aab2c4")
	made.ambient_light_energy = 0.6
	made.tonemap_mode = Environment.TONE_MAPPER_AGX
	air.environment = made
	room.add_child(air)
	for lamp: Array in [[Vector3(-35, -30, 0), 1.5], [Vector3(-20, 55, 0), 0.5]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = lamp[0]
		sun.light_energy = lamp[1]
		sun.shadow_enabled = lamp[1] > 1.0
		room.add_child(sun)
	var bon := Commissioner.new()
	room.add_child(bon)
	bon.suit_up()
	var camera := Camera3D.new()
	room.add_child(camera)
	camera.current = true
	for shot: Array in [["face", "desk", Vector3(0, 1.66, 1.5), Vector3(0, 1.66, 0), 17.0], ["side", "desk", Vector3(1.0, 1.68, 1.15), Vector3(0, 1.66, 0), 17.0], ["desk", "desk", Vector3(0.4, 1.45, 3.2), Vector3(0, 1.3, 0), 24.0], ["read", "read", Vector3(0.4, 1.45, 3.2), Vector3(0, 1.3, 0), 24.0], ["clap", "clap", Vector3(-0.6, 1.45, 3.2), Vector3(0, 1.3, 0), 24.0], ["whole", "desk", Vector3(1.0, 1.2, 5.2), Vector3(0, 0.95, 0), 24.0]]:
		camera.fov = shot[4]
		camera.look_at_from_position(shot[2], shot[3])
		for i in 60:
			bon.go(0.033, i * 0.033, shot[1], shot[0] == "side", Vector3(0, 1.6, 8))
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/bon_%s.png" % [folder, shot[0]])
	print("BON: pictures made")
	quit()
