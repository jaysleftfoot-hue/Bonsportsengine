extends SceneTree
## The hands on the bat from close up: out=<png> [left] [still=bat] [move=swing at=0.1] [far] [skin=] [id=]
func _initialize() -> void:
	var o := {}
	for word in OS.get_cmdline_user_args():
		o[word.get_slice("=", 0)] = word.get_slice("=", 1)
	root.size = Vector2i(1800, 1200)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.45, 0.52, 0.58)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.9, 1.0)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var club := Team.new()
	club.id = "TST"
	club.school = "Tampa"
	club.name = "Tides"
	club.primary = Color("123a72")
	club.secondary = Color("f0a020")
	club.uniform = {"home": {"design": "classic", "base": "#f4f4f2", "word": "TAMPA", "lines": 1}}
	club.metal_bats = o.has("metal")
	var who := Player.new()
	who.id = int(o.get("id", "7"))
	who.first_name = "Joe"
	who.last_name = "Sample"
	who.number = 12
	who.height = 74
	who.wingspan = 75
	who.weight = 200
	who.hand = "L" if o.has("left") else "R"
	var man := BallFigure.new()
	root.add_child(man)
	var role: String = o.get("role", "")
	man.dress(who, club, "home", role if role else "field")
	if role == "":
		man.job("bat")
	man.mover.bats_left = o.has("left")
	if o.has("move"):
		BallMoves.sample(o["move"], o.has("left"), float(o.get("at", "0")), man.mover.pose)
	else:
		man.mover.pose = BallMoves.still(o.get("still", "bat"), o.has("left")).duplicate()
	await process_frame
	for i in 2:
		man.mover.advance(0.0)
	var middle := man.skeleton.global_transform * ((man.mover._fist(0) + man.mover._fist(1)) / 2.0)
	var far := o.has("far")
	if o.has("neck"):
		middle = man.skeleton.global_transform * man.mover._at[man.skeleton.find_bone("head")] + Vector3(0, -0.06, 0)
	if far:
		middle = Vector3(0, float(o.get("high", "1.05")), 0)
	var k := 0
	var views: Array[SubViewport] = []
	for turn: float in [0.0, 90.0, 180.0, 270.0, 35.0, 215.0]:
		var hold := SubViewportContainer.new()
		root.add_child(hold)
		var view := SubViewport.new()
		view.size = Vector2i(600, 600)
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		view.msaa_3d = Viewport.MSAA_4X
		view.world_3d = root.world_3d
		hold.add_child(view)
		var cam := Camera3D.new()
		cam.environment = env
		cam.fov = 30.0
		view.add_child(cam)
		var away := (float(o.get("away", "5.2")) if far else 0.85)
		cam.position = middle + Basis(Vector3.UP, deg_to_rad(turn)) * Vector3(0, 0.05 if far else (0.25 if k < 4 else (0.9 if k == 4 else -0.35)), 1).normalized() * away
		cam.look_at(middle)
		k += 1
		views.append(view)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 12.0
	root.add_child(sun)
	for i in 20:
		await process_frame
	var all := Image.create_empty(1800, 1200, false, Image.FORMAT_RGBA8)
	for i in 6:
		var one := views[i].get_texture().get_image()
		one.convert(Image.FORMAT_RGBA8)
		all.blit_rect(one, Rect2i(0, 0, 600, 600), Vector2i(i % 3 * 600, i / 3 * 600))
	all.save_png(o["out"])
	quit()
