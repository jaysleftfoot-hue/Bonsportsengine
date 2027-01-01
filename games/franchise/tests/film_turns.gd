extends SceneTree
## Films catches and the turn upfield, each one without and with planting a foot. Run with --write-movie --fixed-fps 30.
## After "--": the plays as tests/turn_average.gd numbers them (seed 5), like 6,21,2

var _spots := {}


func _initialize() -> void:
	var o := OS.get_cmdline_user_args()
	var which: Array = Array(o[0].split(",")).map(func(word: String) -> int: return int(word))
	var w := World.make(Sport.FOOTBALL, false, "", 11)
	Look.make(Sport.FOOTBALL, false, w.user)
	root.msaa_3d = Viewport.MSAA_4X
	root.mesh_lod_threshold = 2.0
	var game := GridGame.new(w, w.games[3], true)
	game.rng.seed = 5
	var calls := []
	var nows := []
	while calls.size() <= which.max():
		var now := {"what": "play", "side": game.side, "spot": 40, "down": 2, "need": 7, "quarter": 1, "clock": 2400.0, "extra": 0, "score": [7, 3], "behind": 4, "used": 5.0}
		now["card"] = Playbook.call_play(game.rng, game.books[game.side], game._decks[game.side], 1.0, 2, 7, 0.0, 0.0)
		now["run"] = now["card"]["kind"] in Playbook.RUNS
		if not now["run"]:
			calls.append(GridPlay.plan(now, game, null, game.rng))
			nows.append(now)
	var watch := GridWatch.make(w, w.games[3])
	root.add_child(watch)
	while not watch.ready_to_show:
		await process_frame
	watch.paused = true
	watch.set_process(false)
	var words := Label.new()
	words.add_theme_font_size_override("font_size", 44)
	words.add_theme_constant_override("outline_size", 12)
	words.add_theme_color_override("font_outline_color", Color.BLACK)
	words.position = Vector2(40, 30)
	root.add_child(words)
	print("FROM ", Engine.get_process_frames())
	for i: int in which:
		for plants: bool in [false, true]:
			GridPlay.plants = plants
			var shown := GridPlay.new(5 + i * 7, calls[i], 40)
			shown.crowd.spreads = false
			var caught := -1.0
			var man: GridBody
			while shown.over < 0.0:
				shown.step()
				shown.film.append(shown._still())
				if caught < 0.0 and shown.result == "caught":
					caught = shown.time
					man = shown.carrier
				for k in 22:
					_spots.get_or_add(k, PackedVector3Array()).append(shown.crowd.men[k].middle)
			var way: PackedVector3Array = _spots[shown.crowd.men.find(man)]
			_spots = {}
			shown.go_on(2.0)
			var told := {"now": nows[i], "end": {"how": "pass", "gain": 0, "lost": false}, "play": shown, "flag": {}, "points": 0, "after": -1, "safety": false, "first": false, "score": [7, 3], "clock": 2390.0, "sums": {}, "pens": [], "yards": [0, 0]}
			print("play %d %s: caught at %.2f, over at %.2f" % [i, plants, caught, shown.over])
			words.text = "NOW" if plants else "BEFORE"
			watch.now = {"told": told, "kind": "play", "pre": 0.0, "at": maxf(caught + 0.75, 0.3), "ends": minf(caught + 3.0, shown.over + 1.0), "whistle": shown.over + 1.0}
			var look := Vector3.INF
			var side := 1.0 if way[-1].z < 0.0 else -1.0
			watch._begin()
			watch._look = watch.crew.ball.position
			watch._near = 1.0
			while watch.now["at"] < watch.now["ends"]:
				watch.now["at"] += 1.0 / 30.0
				watch._show(1.0 / 30.0)
				var spot := way[clampi(roundi(watch.now["at"] * 60.0), 0, way.size() - 1)]
				look = look.lerp(spot, 0.25) if look.is_finite() else spot
				watch.camera.fov = 34.0
				watch.camera.position = Vector3(look.x - 5.5, 2.6, look.z + 5.5 * side)
				watch.camera.look_at(Vector3(look.x, 0.95, look.z))
				await process_frame
	print("TO ", Engine.get_process_frames())
	quit()
