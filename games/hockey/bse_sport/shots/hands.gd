extends SceneTree
# hands.gd -- <kind> <out.png> [at=seconds from asked,...]: both hands from four sides, at moments of a shot
var view: ShotView
var cam: Camera3D
func _initialize(): go.call_deferred()
func go():
	var a := OS.get_cmdline_user_args()
	seed(5)
	var league := LeagueLoader.new().load_pack(LeagueLoader.DEFAULT_PACK, 1)
	var rng := RandomNumberGenerator.new(); rng.seed = 5
	view = ShotView.new()
	view.shoots(league.teams[2], league.teams[9], league.rules, rng)
	root.add_child(view); view.set_process(false); view._crew.hide()
	var game := view.range_game()
	var fig: SkaterFigure = view._figures[game.man.player.id]
	for i in 20:
		view._process(1.0/60.0); await process_frame
	for each in view.find_children("*", "CanvasLayer", true, false): (each as CanvasLayer).hide()
	cam = Camera3D.new(); cam.fov = 24; cam.near = 0.02; root.add_child(cam)
	view.begin(a[0])
	var times := [-0.3, 0.12, 0.38, 0.6]
	var rows: Array[Image] = []
	var t0 := -1.0
	var n := 0
	var first := game.clock
	while n < times.size() and game.clock < first + 6.0:
		view._process(1.0/60.0); await process_frame
		if t0 < 0 and game.asked: t0 = game.clock
		var due: bool = (n == 0 and game.clock > first + 0.6) or (n > 0 and t0 >= 0 and game.clock - t0 >= times[n])
		if not due: continue
		n += 1
		var sk := fig.skeleton()
		var row := Image.create(330*8, 330, false, Image.FORMAT_RGB8)
		var k := 0
		for bone in ["hand_R", "hand_L"]:
			var pose := sk.global_transform * sk.get_bone_global_pose(sk.find_bone(bone))
			var at := pose * Vector3(0, 0.09, 0)
			for way: Vector3 in [pose.basis.x, -pose.basis.x, pose.basis.y, pose.basis.z]:
				var up := pose.basis.z if absf(way.normalized().dot(pose.basis.z.normalized())) < 0.9 else pose.basis.y
				cam.look_at_from_position(at + way.normalized()*0.95, at, up); cam.make_current()
				await process_frame; await RenderingServer.frame_post_draw
				var im := root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8)
				var s := im.get_height(); im = im.get_region(Rect2i((im.get_width()-s)/2, 0, s, s)); im.resize(330,330)
				row.blit_rect(im, Rect2i(0,0,330,330), Vector2i(330*k, 0)); k += 1
		rows.append(row)
	var all := Image.create(330*8, 330*rows.size(), false, Image.FORMAT_RGB8)
	for i in rows.size(): all.blit_rect(rows[i], Rect2i(0,0,330*8,330), Vector2i(0,330*i))
	all.save_png(a[1]); quit()
