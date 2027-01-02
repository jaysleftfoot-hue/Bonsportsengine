extends "res://tests/test_base.gd"
## Pictures of a watched game for the front page, and one of the empty arena. It isn't a test.
## godot --path . --script res://tests/photo_game.gd -- <folder> [pictures] [seconds between them]

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var said := OS.get_cmdline_user_args()
	root.size = Vector2i(1600, 900)
	root.msaa_3d = Viewport.MSAA_4X
	var league := _new_league(4)
	var luck := RandomNumberGenerator.new()
	luck.seed = 11
	var view := LiveMatch3D.new()
	view.on_tv = LiveTv.plan_for(league, league.teams[2])
	view.setup(league.teams[2], league.teams[7], league.rules, luck, Sponsors.for_arena(league.sponsors, league.teams[2], league.teams))
	root.add_child(view)
	while view._settles > 0 or view._cover:
		await process_frame
	var many := int(said[1]) if said.size() > 1 else 16
	var wait := float(said[2]) if said.size() > 2 else 2.0
	for i in many:
		await create_timer(wait).timeout
		root.get_texture().get_image().save_png("%s/%02d.png" % [said[0], i])
	view.set_process(false)
	for figure: Node3D in view._crew.along_with(view._figures).values():
		figure.hide()
	for child in view.find_children("*", "CanvasLayer", true, false):
		child.hide()
	var lens := Camera3D.new()
	lens.fov = 52.0
	view.add_child(lens)
	lens.look_at_from_position(Vector3(-4, 2.2, 9), Vector3(10, 4.6, -14))
	lens.current = true
	for i in 12:
		await process_frame
	root.get_texture().get_image().save_png("%s/arena.png" % said[0])
	quit()
