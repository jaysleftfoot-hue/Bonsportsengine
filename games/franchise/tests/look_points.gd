extends SceneTree
## Pictures of the officials at a touchdown or a safety. After "--": folder touchdown|safety.

func _initialize() -> void:
	var o := OS.get_cmdline_user_args()
	var w := World.make(Sport.FOOTBALL, false, "", 11)
	Look.make(Sport.FOOTBALL, false, w.user)
	root.msaa_3d = Viewport.MSAA_4X
	root.mesh_lod_threshold = 2.0
	var watch := GridWatch.make(w, w.games[3])
	root.add_child(watch)
	while not watch.ready_to_show:
		await process_frame
	watch.paused = true
	var game := watch.play
	var safe := o[1] == "safety"
	var at := 1 if safe else 97
	for n in 40:
		var now := {"what": "play", "side": game.side, "spot": at, "down": 2, "need": 3, "quarter": 1, "clock": 2400.0, "extra": 0, "score": [7, 3], "behind": 4, "used": 5.0}
		now["card"] = Playbook.call_play(game.rng, game.books[game.side], game._decks[game.side], 1.0, 2, 3, 0.0, 0.0)
		now["run"] = now["card"]["kind"] in Playbook.RUNS
		var shown := GridPlay.new(n + 5, GridPlay.plan(now, game, null, game.rng), at)
		shown.play_out()
		if not (shown.safety if safe else shown.scored):
			continue
		shown.go_on(4.0)
		var told := {"now": now, "end": shown.ending(), "play": shown, "flag": {}, "points": 6, "after": -1, "safety": safe, "first": false, "score": [7, 3], "clock": 2390.0, "sums": {}, "flags": [[3, 25], [2, 15]], "pens": [], "yards": [0, 0]}
		watch._next.clear()
		watch._plan(told)
		watch.now = watch._next[0]
		watch.now["pre"] = 0.0
		watch._begin()
		watch.set_process(false)
		watch.bug.visible = false
		var k := 0
		for man: GridBody in shown.crowd.men:
			if man.team != 2 or man.place == "U":
				continue
			for share: float in [0.35, 1.6]:
				watch.now["at"] = shown.film.size() / 60.0 - 4.0 + share
				watch._show(1.0 / 30.0)
				await process_frame
				watch._show(0.5)
				var eye := watch.get_viewport().get_camera_3d()
				eye.fov = 30
				eye.global_position = man.x[2] + man.facing.z * 5.0 + Vector3(0, -0.2, 0)
				eye.look_at(man.x[2] - Vector3(0, 0.25, 0))
				await process_frame
				await process_frame
				root.get_texture().get_image().save_jpg("%s/%s_%d_%s.jpg" % [o[0], o[1], k, man.place], 0.9)
				k += 1
		break
	quit()
