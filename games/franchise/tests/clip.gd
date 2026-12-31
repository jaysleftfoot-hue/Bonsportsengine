extends SceneTree
## Films a watched game: run with --write-movie. seconds= skip= seed=
func _initialize() -> void:
	var o := {}
	for word in OS.get_cmdline_user_args():
		o[word.get_slice("=", 0)] = word.get_slice("=", 1)
	root.msaa_3d = Viewport.MSAA_4X
	root.mesh_lod_threshold = 2.0
	seed(int(o.get("seed", "5")))
	var w := World.make(Sport.BASEBALL, o.has("college"))
	Look.make(Sport.BASEBALL, o.has("college"), w.user)
	var watch := BallWatch.make(w, w.next_game(w.user))
	root.add_child(watch)
	while not watch.ready_to_show:
		await process_frame
	for i in int(o.get("seconds", "20")) * 60:
		await process_frame
	quit()
