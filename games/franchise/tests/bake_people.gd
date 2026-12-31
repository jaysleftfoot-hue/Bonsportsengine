extends SceneTree
## Makes the four baseball players of the menus from the figures of the watched game, each with its tint picture:
## out=<folder> [only=0]. Colors are rendered three times, black, main white and second white, and the differences are the tint.
const SIZE := Vector2i(1100, 1500)
## Pose, whether it is a move, moment, role, id, height, and where the camera is: turn, height it looks at, distance.
const PEOPLE: Array = [
	["bat", false, 0.0, "field", 19, 75, 58.0, 1.30, 3.0, 0.02],
	["set", false, 0.0, "pitcher", 11, 76, -62.0, 1.28, 3.0, 0.0],
	["field", false, 0.0, "field", 23, 73, 18.0, 0.92, 3.1, 0.05],
	["bat_ready", false, 0.0, "field", 30, 74, -24.0, 1.26, 3.05, -0.12]]

func _initialize() -> void:
	var o := {}
	for word in OS.get_cmdline_user_args():
		o[word.get_slice("=", 0)] = word.get_slice("=", 1)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.80, 0.95)
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var view := SubViewport.new()
	view.size = SIZE
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_8X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	for light: Array in [[Vector3(-42, 38, 0), 0.95, Color(1.0, 0.97, 0.92), true], [Vector3(-20, 200, 0), 0.55, Color(0.80, 0.88, 1.0), false]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = light[0]
		sun.light_energy = light[1]
		sun.light_color = light[2]
		sun.shadow_enabled = light[3]
		sun.shadow_blur = 1.6
		sun.directional_shadow_max_distance = 8.0
		view.add_child(sun)
	var cam := Camera3D.new()
	cam.environment = env
	cam.fov = 27.0
	view.add_child(cam)
	for k in PEOPLE.size():
		if o.has("only") and int(o["only"]) != k:
			continue
		var p: Array = PEOPLE[k]
		var seen: Array[Image] = []
		for way in 3:
			var club := Team.new()
			club.id = "MENU%d" % way
			club.school = " "
			club.name = " "
			club.primary = Color.WHITE if way == 1 else Color.BLACK
			club.secondary = Color.WHITE if way == 2 else Color.BLACK
			club.uniform = {"home": {"design": "classic", "base": "#ececea", "shorts": "#ececea", "word": " ", "lines": 1}}
			var who := Player.new()
			who.id = p[4]
			who.first_name = "Joe"
			who.last_name = "Sample"
			who.number = 0
			who.height = p[5]
			who.wingspan = p[5] + 1
			who.weight = 208
			who.hand = "R"
			var man := BallFigure.new()
			view.add_child(man)
			man.dress(who, club, "home", p[3])
			# Always the same parts in the team's colors, whatever the kit would choose for contrast.
			for part: ShaderMaterial in [man._jersey, man._shorts]:
				part.set_shader_parameter("trim", club.primary)
				part.set_shader_parameter("accent", club.primary)
				part.set_shader_parameter("base", Color("ececea"))
			man._under.albedo_color = club.primary
			man._socks.albedo_color = club.primary
			man._shorts.set_shader_parameter("piped", true)
			man._jersey.set_shader_parameter("piped", true)
			man._jersey.set_shader_parameter("word", null)
			man._jersey.set_shader_parameter("number", null)
			for name: String in ["glove_color", "glove_trim", "glove_palm"]:
				man._skin_material.set_shader_parameter(name, {"glove_color": Color(0.93, 0.93, 0.92), "glove_trim": club.primary, "glove_palm": Color(0.10, 0.10, 0.105)}[name])
			man.job("bat" if String(p[0]).begins_with("bat") else "field")
			man.mover.pose = BodyPose.make({"body": true, "pelvis": Vector3(0.15, 0, 0), "trunk": Vector3(0.10, 0.02, 0), "head": Vector2(-0.45, 0.05), "fl": Vector3(0.18, 0, 0.05), "fr": Vector3(-0.18, 0, -0.03), "hl": Vector3(-0.02, 1.14, 0.36), "bat": Vector3(-0.66, 0.72, 0.04), "el": Vector3(0.9, -0.6, -0.2), "er": Vector3(-1, -0.5, -0.2), "grip": Vector2(1.35, 1.35)}) if p[0] == "bat_ready" else BallMoves.still(p[0], false).duplicate()
			await process_frame
			for i in 2:
				man.mover.advance(0.0)
			var at := Vector3(p[9], p[7], 0)
			cam.position = at + Basis(Vector3.UP, deg_to_rad(p[6])) * Vector3(0, 0.02, 1).normalized() * float(p[8])
			cam.look_at(at)
			for i in 14:
				await process_frame
			await RenderingServer.frame_post_draw
			seen.append(view.get_texture().get_image())
			man.free()
		var plain := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
		var tint := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
		for y in SIZE.y:
			for x in SIZE.x:
				var a := seen[0].get_pixel(x, y)
				if a.a < 0.004:
					continue
				var l := a.srgb_to_linear()
				var b := seen[1].get_pixel(x, y).srgb_to_linear()
				var c := seen[2].get_pixel(x, y).srgb_to_linear()
				plain.set_pixel(x, y, Color(minf(l.r / a.a, 1.0), minf(l.g / a.a, 1.0), minf(l.b / a.a, 1.0), a.a).linear_to_srgb())
				var r := maxf(b.g - l.g, 0.0)
				var g := maxf(c.g - l.g, 0.0)
				tint.set_pixel(x, y, Color(r if r > 0.004 else 0.0, g if g > 0.004 else 0.0, 0.0, 1.0).linear_to_srgb())
		plain.fix_alpha_edges()
		plain.save_webp("%s/star_%d.webp" % [o["out"], k], true, 0.92)
		tint.save_webp("%s/star_%d_tint.webp" % [o["out"], k], true, 0.92)
		# How it looks on a page, in a team's colors.
		var test := Image.create_empty(SIZE.x / 2, SIZE.y / 2, false, Image.FORMAT_RGBA8)
		for y in SIZE.y / 2:
			for x in SIZE.x / 2:
				var q := plain.get_pixel(x * 2, y * 2)
				var t := tint.get_pixel(x * 2, y * 2).srgb_to_linear()
				var l := q.srgb_to_linear()
				var sum := l + (Color("123a72").srgb_to_linear() * t.r + Color("f0a020").srgb_to_linear() * t.g) / maxf(q.a, 0.3)
				sum.a = 1.0
				test.set_pixel(x, y, Color(0.42, 0.50, 0.56).lerp(sum.clamp().linear_to_srgb(), q.a))
		test.save_png("%s/test_%d.png" % [o["out"], k])
	quit()
