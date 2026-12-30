extends SceneTree
## How skaters in a live game hold their sticks, from in front, outside, above and behind:
## godot --path . --resolution 700x700 -s res://bse_sport/shots/hold.gd -- <out.png> [over_costs] [seed]

func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 1:
		SkaterFigure.Arm.over_costs = float(args[1])
	var league := LeagueLoader.new().load_pack(LeagueLoader.DEFAULT_PACK, 9)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(args[2]) if args.size() > 2 else 3
	var view := LiveMatch3D.new()
	view.setup(league.teams[2], league.teams[11], league.rules, rng, league.sponsors)
	root.add_child(view)
	view.set_process(false)
	await process_frame
	for i in 400:
		view.sim.step()
	for each: Node in view.find_children("*", "CanvasLayer", true, false):
		(each as CanvasLayer).hide()
	var cam := Camera3D.new()
	cam.fov = 30.0
	cam.near = 0.05
	root.add_child(cam)
	const SIZE := 360
	var rows: Array[Image] = []
	for shot in 5:
		for i in 45:
			view._process(1.0 / 30.0)
			await process_frame
		var held: Array[SkaterFigure] = []
		for figure: SkaterFigure in view._figures.values():
			if figure.visible and not figure.is_goalie() and not figure.is_resting() and figure._footing._apart >= 1.0 and figure._footing.let_go <= 0.0:
				held.append(figure)
		if held.is_empty():
			continue
		var man := held[shot * 2 % held.size()]
		var skeleton := man.skeleton()
		var foot := man._footing
		var bone := func(at: int) -> Transform3D: return skeleton.global_transform * skeleton.get_bone_global_pose(at)
		var top: Transform3D = bone.call(foot._top_arm[2])
		var elbow: Vector3 = (bone.call(foot._top_arm[1]) as Transform3D).origin
		var front: Vector3 = skeleton.global_transform.basis * foot._front(skeleton)
		front.y = 0.0
		front = front.normalized()
		var out := front.cross(Vector3.UP)
		out *= signf(out.dot((bone.call(foot._top_arm[0]) as Transform3D).origin - (bone.call(foot._chest) as Transform3D).origin))
		var hand := top.basis.orthonormalized()
		var told := func(way: Vector3) -> String: return "(%.2f, %.2f, %.2f)" % [way.dot(out), way.y, way.dot(front)]
		print("HOLD %d (out, up, front): forearm %s fingers %s shaft %s back %s" % [shot, told.call((top.origin - elbow).normalized()), told.call(hand.y), told.call(hand.z), told.call(hand.y.cross(hand.z) * signf(front.cross(Vector3.UP).dot(out)))])
		var middle := top.origin.lerp((bone.call(foot._arm[2]) as Transform3D).origin, 0.4) + Vector3.UP * 0.12
		var row := Image.create(SIZE * 5, SIZE, false, Image.FORMAT_RGB8)
		var k := 0
		for way: Vector3 in [front + Vector3.UP * 0.25, front + out + Vector3.UP * 0.3, out + Vector3.UP * 0.2, Vector3.UP + front * 0.35, front + Vector3.UP * 0.1]:
			var near := k == 4
			var at := top.origin if near else middle
			cam.look_at_from_position(at + way.normalized() * (0.9 if near else 2.1), at)
			cam.make_current()
			await process_frame
			await RenderingServer.frame_post_draw
			var picture := root.get_texture().get_image()
			picture.convert(Image.FORMAT_RGB8)
			picture.resize(SIZE, SIZE)
			row.blit_rect(picture, Rect2i(0, 0, SIZE, SIZE), Vector2i(SIZE * k, 0))
			k += 1
		rows.append(row)
	var all := Image.create(SIZE * 5, SIZE * rows.size(), false, Image.FORMAT_RGB8)
	for i in rows.size():
		all.blit_rect(rows[i], Rect2i(0, 0, SIZE * 5, SIZE), Vector2i(0, SIZE * i))
	all.save_png(args[0])
	quit()
