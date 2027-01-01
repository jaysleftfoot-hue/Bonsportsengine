extends SceneTree
## Films fouls: each play as it is shown, and then the referee. Run with --write-movie --fixed-fps 30. After "--": pro|college foul,foul...

func _initialize() -> void:
	var o := OS.get_cmdline_user_args()
	var college := o[0] == "college"
	var keys: Array = Array(o[1].split(","))
	var w := World.make(Sport.FOOTBALL, college, "", 11)
	Look.make(Sport.FOOTBALL, college, w.user)
	root.msaa_3d = Viewport.MSAA_4X
	root.mesh_lod_threshold = 2.0
	var watch := GridWatch.make(w, w.games[3])
	root.add_child(watch)
	while not watch.ready_to_show:
		await process_frame
	watch.paused = true
	var game := watch.play
	watch.set_process(false)
	print("FROM ", Engine.get_process_frames())
	var n := 0
	for key: String in keys:
		if key == "": continue
		if GridFlags.FOULS[key]["when"] != "before": game.rng.seed = 5
		var now := {"what": "flag", "side": game.side, "spot": 40, "down": 2, "need": 7, "quarter": 1, "clock": 2400.0, "extra": 0, "score": [7, 3], "behind": 4, "used": 5.0}
		now["card"] = Playbook.call_play(game.rng, game.books[game.side], game._decks[game.side], 1.0, 2, 7, 0.0, 0.0)
		for tries in 60:
			if not "missed" in GridFlags.FOULS[key].get("on", []) or "run" in GridFlags.FOULS[key].get("on", []) or not now["card"]["kind"] in Playbook.RUNS: break
			now["card"] = Playbook.call_play(game.rng, game.books[game.side], game._decks[game.side], 1.0, 2, 7, 0.0, 0.0)
		now["run"] = now["card"]["kind"] in Playbook.RUNS
		var foul: Dictionary = GridFlags.FOULS[key]
		var flag := game.flags._made(key, game.side if foul["side"] == "off" else 1 - game.side, {})
		var early: bool = foul["when"] == "before"
		var call := GridPlay.plan(now, game, null, game.rng)
		var end := {"how": "flag", "gain": 0, "lost": false}
		if early:
			call["early"] = game.flags.rule(now, end, flag)
		var shown := GridPlay.new(n + 5, call, 40)
		shown.crowd.spreads = false
		var began := Time.get_ticks_msec()
		shown.play_out()
		if not early:
			now["what"] = "play"
			end = shown.ending()
			end["on"] = shown.people
			end["did"] = shown.did()
			if shown.thrown: end["air"] = shown.air()
			if foul["when"] == "punt": flag["when"] = "after"
			flag["man"] = game.flags._guilty(foul, flag["by"], end)
			shown.flag = game.flags.rule(now, end, flag)
		shown.throw_flag(game.rng)
		shown.go_on(GridPlay.SIGNALS_AT + GridSignals.LONG + 0.3)
		print("%s: %s %s | %s | film %.1f s in %d ms" % [key, shown.flag["signal"], shown.flag["ruling"], GridFlags.says(shown.flag, now), shown.film.size() / 60.0, Time.get_ticks_msec() - began])
		var told := {"now": now, "end": end, "play": shown, "flag": shown.flag, "points": 0, "after": -1, "safety": false, "first": false, "score": [7, 3], "clock": 2390.0, "sums": {}, "flags": [[3, 25], [2, 15]], "pens": [["1", "FLAG"], ["5", "YARDS"], ["71", "DISCIPLINE"]], "yards": [0, 0]}
		watch._next.clear()
		watch._plan(told)
		for scene: Dictionary in watch._next.duplicate():
			if scene["kind"] == "card" or scene["kind"] != "referee" and scene["kind"] != "play": continue
			watch.now = scene
			scene["pre"] = 0.0
			watch._begin()
			while scene["at"] < scene["ends"]:
				scene["at"] += 1.0 / 30.0
				watch._show(1.0 / 30.0)
				await process_frame
		n += 1
	print("TO ", Engine.get_process_frames())
	quit()
