extends SceneTree
## Contact sheets of the moves: out=<png> move=<name> [left] [from=] [to=], or stills=a,b,c, or run=speed.
func _initialize() -> void:
	var o := {}
	for word in OS.get_cmdline_user_args():
		o[word.get_slice("=", 0)] = word.get_slice("=", 1)
	root.size = Vector2i(1800, 1000)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.msaa_3d = Viewport.MSAA_4X
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.60, 0.62)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.9, 0.93, 1.0)
	env.environment.ambient_light_energy = 0.6
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.shadow_enabled = true
	root.add_child(sun)
	var floor_look := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(80, 80)
	floor_look.mesh = plane
	floor_look.material_override = Build.paint(Color(0.33, 0.42, 0.28), 1.0)
	root.add_child(floor_look)
	var movers: Array[BodyMover] = []
	var move: String = o.get("move", "")
	var stills: PackedStringArray = o.get("stills", "").split(",", false)
	var many := stills.size() if not stills.is_empty() else 12
	var club := Team.new()
	club.id = "TST"
	club.school = "Tampa"
	club.name = "Tides"
	club.primary = Color("123a72")
	club.secondary = Color("f0a020")
	club.uniform = {"home": {"design": "classic", "base": "#f4f4f2", "word": "TAMPA", "lines": 1}}
	var role: String = o.get("role", "field")
	for i in many:
		var who := Player.new()
		who.id = 7
		who.first_name = "Joe"
		who.last_name = "Sample"
		who.number = 12
		who.height = 74
		who.wingspan = 75
		who.weight = 200
		who.hand = "L" if o.has("left") else "R"
		var man := BallFigure.new()
		root.add_child(man)
		man.dress(who, club, "home", role)
		var name := move if move != "" else (stills[i] if not stills.is_empty() else "run")
		var at_bat := name in ["swing", "take", "bunt", "bat", "carry"]
		man.job("bat" if at_bat else "field")
		var moment := 0.0
		if move != "":
			moment = lerpf(float(o.get("from", BallMoves.starts(move))), float(o.get("to", BallMoves.ends(move))), i / float(many - 1))
			BallMoves.sample(move, o.has("left"), moment, man.mover.pose)
		elif not stills.is_empty():
			man.mover.pose = BallMoves.still(name, o.has("left")).duplicate()
		else:
			man.mover.runs = 1.0
			man.mover.arms_run = 1.0
			man.mover.going = Vector3(0, 0, 0.0001).normalized() * float(o["run"])
			man.mover.phase = i / 12.0
			moment = man.mover.phase
		var row := i / 6
		movers.append(man.mover)
		man.position = Vector3((i % 6 - 2.5) * 1.75, 0, -row * 5.0)
		man.rotation.y = float(o.get("turn", "0.9"))
		Build.words(root, ("%.2f" % moment) if stills.is_empty() else name, 0.15, man.position + Vector3(0.0, 2.25, 0), Color.BLACK)
	await process_frame
	for mover in movers:
		mover.advance(0.0)
		mover.advance(0.0)
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.fov = 25
	camera.look_at_from_position(Vector3(0, 9.5, 14.0), Vector3(0, 0.75, -1.9))
	if o.has("close"):
		# One man's hands: close=<which> and from which side.
		for i in 3:
			await process_frame
		var man: BallFigure = root.find_children("*", "BallFigure", true, false)[int(o["close"])]
		var hand := man.skeleton.global_transform * man.skeleton.get_bone_global_pose(man.skeleton.find_bone(o.get("bone", "hand_L"))).origin
		camera.fov = 30
		camera.look_at_from_position(hand + Vector3(sin(float(o.get("side", "0"))), 0.25, cos(float(o.get("side", "0")))) * float(o.get("far", "1.0")), hand)
	camera.current = true
	for i in 6:
		await process_frame
	root.get_texture().get_image().save_png(o["out"])
	print("mover costs ", movers.map(func(m: BodyMover) -> int: return m.costs))
	quit()
