extends SceneTree
## Takes pictures of the player models for looking at, not for checking. Needs a window (no --headless):
##   godot --path . --fixed-fps 60 --resolution 960x720 --script res://tests/rig_pictures.gd -- clips <folder>
##   godot --path . --fixed-fps 60 --resolution 960x720 --script res://tests/rig_pictures.gd -- impact <folder>
## "clips" shows the bare models in set moments of their clips. "impact" shows a dressed player taking blows (BodyImpact).

## Model, clip and the second in it.
const MOMENTS: Array = [
	["skater", "ready", 0.0], ["skater", "skate", 0.2], ["skater", "skate", 0.75], ["skater", "shoot", 0.2], ["skater", "shoot", 0.33], ["skater", "shoot", 0.55],
	["skater", "draw", 0.0], ["skater", "draw", 0.07], ["skater", "lined_up", 0.5], ["skater", "fall_back", 0.5], ["skater", "fall_front", 0.5], ["skater", "wrist", 0.3],
	["goalie", "ready", 0.0], ["goalie", "save", 0.3], ["goalie", "glove", 0.3], ["official", "ready", 0.0],
]
## What hits him, where and how hard (N·s, in the world: he faces -z, +x is his right), and the moments shown after it.
const BLOWS: Array = [
	["shoulder from the front", "upper_arm_L", Vector3(0, 0, 320)], ["chest from the front", "chest", Vector3(0, 0, 380)], ["from his left side, on the shoulder", "upper_arm_L", Vector3(340, 0, 0)],
	["from behind, between the shoulders", "chest", Vector3(0, 0, -340)], ["hip from the side", "pelvis", Vector3(-320, 0, 0)], ["head from the side", "head", Vector3(120, 0, 30)],
]
const SHOWN: Array[float] = [0.0, 0.07, 0.16, 0.30, 0.55, 1.1]


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var arguments := OS.get_cmdline_user_args()
	var folder: String = arguments[1]
	_stage()
	if arguments[0] == "clips":
		await _clips(folder)
	else:
		await _impact(folder)
	quit()


func _stage() -> void:
	var sky := WorldEnvironment.new()
	sky.environment = Environment.new()
	sky.environment.background_mode = Environment.BG_COLOR
	sky.environment.background_color = Color(0.34, 0.38, 0.44)
	sky.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_color = Color(0.75, 0.78, 0.85)
	sky.environment.ambient_light_energy = 0.7
	root.add_child(sky)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.shadow_enabled = true
	root.add_child(sun)
	var ice := MeshInstance3D.new()
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(30, 30)
	ice.mesh = sheet
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.86, 0.9, 0.94)
	ice.material_override = white
	root.add_child(ice)


func _camera(at: Vector3, towards: Vector3) -> void:
	var camera: Camera3D = root.get_node_or_null("Camera")
	if camera == null:
		camera = Camera3D.new()
		camera.name = "Camera"
		camera.fov = 32
		root.add_child(camera)
	camera.position = at
	camera.look_at(towards)
	camera.current = true


func _save(path: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)


func _clips(folder: String) -> void:
	var models := {}
	var n := 0
	for moment: Array in MOMENTS:
		if not models.has(moment[0]):
			var scene: Node3D = (load("res://assets/hockey/pro/players/%s.glb" % moment[0]) as PackedScene).instantiate()
			# The models face +z; turned a little so that both arms show.
			root.add_child(scene)
			models[moment[0]] = scene
		for model: String in models:
			(models[model] as Node3D).visible = model == moment[0]
		var player: AnimationPlayer = (models[moment[0]] as Node).find_children("*", "AnimationPlayer", true, false)[0]
		player.play(moment[1])
		player.seek(moment[2], true)
		player.pause()
		for view in 2:
			_camera(Vector3(3.2, 1.7, 4.6) if view == 0 else Vector3(-4.4, 1.5, -3.2), Vector3(0, 0.85, 0.2))
			await _save("%s/c%02d_%d.png" % [folder, n, view])
		n += 1


func _impact(folder: String) -> void:
	var league := LeagueLoader.new().load_pack(LeagueLoader.DEFAULT_PACK, 1)
	var team := league.teams[0]
	var prints := JerseyPrints.new()
	root.add_child(prints)
	var figure := SkaterFigure.new()
	figure.setup(team, true, false, prints)
	root.add_child(figure)
	figure.become(team.roster[0])
	figure._footing.grip = 1.0
	# Seen from his front right: he faces -z in the world.
	_camera(Vector3(3.4, 1.7, -4.4), Vector3(0, 0.85, 0))
	for i in 20:
		await process_frame
	var n := 0
	for blow: Array in BLOWS:
		figure.impact.still()
		var shown := 0
		var time := 0.0
		figure.impact.strike(blow[1], blow[2])
		while shown < SHOWN.size():
			if time >= SHOWN[shown] - 0.001:
				await _save("%s/i%02d_%d.png" % [folder, n, shown])
				shown += 1
			figure.impact.advance(1.0 / 60.0)
			figure._tree.advance(0.0)
			time += 1.0 / 60.0
			await process_frame
		n += 1
	# Losing his feet four ways.
	for way: Vector2 in [Vector2(0, 1), Vector2(0, -1), Vector2(1, 0), Vector2(-1, 0)]:
		figure.impact.still()
		await process_frame
		figure.impact.strike("chest", Vector3(way.x, 0, way.y) * 380.0)
		figure.impact.go_down(way)
		var shown := 0
		var time := 0.0
		while shown < SHOWN.size():
			if time >= SHOWN[shown] - 0.001:
				await _save("%s/i%02d_%d.png" % [folder, n, shown])
				shown += 1
			figure.impact.advance(1.0 / 60.0)
			figure._tree.advance(0.0)
			time += 1.0 / 60.0
			await process_frame
		n += 1
