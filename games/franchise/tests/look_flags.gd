extends SceneTree
## Pictures of fouls on the field. After "--": folder [pro|college] [foul,foul...] [play]. Without "play" only the referee.

func _initialize() -> void:
	var o := OS.get_cmdline_user_args()
	var college := o.size() > 1 and o[1] == "college"
	var keys: Array = Array(o[2].split(",")) if o.size() > 2 else GridFlags.FOULS.keys()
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
			if scene["kind"] == "card" or scene["kind"] != "referee" and not (o.size() > 3): continue
			watch.now = scene
			scene["pre"] = 0.0
			watch._begin()
			var shots: Array = [1.3, 1.7, 3.4] if scene["kind"] == "referee" else [0.75, 1.0, 1.25, 1.5, 1.9, 2.6, 3.4, 99.0]
			var from: float = scene["at"]
			var k := 0
			while k < shots.size():
				scene["at"] += 1.0 / 30.0
				watch._show(1.0 / 30.0)
				watch.bug._third.advance(1.0 / 30.0, 1.0)
				await process_frame
				var at: float = scene["at"] - (from if scene["kind"] == "referee" else 0.0)
				if at >= shots[k] or scene["at"] >= scene["ends"]:
					await process_frame
					if scene["kind"] == "referee" and OS.get_environment("SAYS"):
						var man := shown.official
						var w2: BseWearer = watch.crew.men[man.id].wearer
						var turn := Basis(Vector3.UP, atan2(man.facing.z.x, man.facing.z.z)).transposed()
						var under := Vector3(man.hips().x, 0, man.hips().z)
						var goal := GridSignals.hands(shown.flag["signal"], GridSignals.then_of(shown.flag), shown.time - shown.over - GridPlay.SIGNALS_AT)
						print("  %.2f size %.3f shut %s now %s" % [shown.time - shown.over - GridPlay.SIGNALS_AT, man.size, w2.shut, w2._shut_now])
						for i in 2:
							print("   wants ", goal[i], " has ", turn * (man.x[7 + i] - under) / man.size, " elbow ", turn * (man.x[5 + i] - under) / man.size, " shoulder ", turn * (man.x[3 + i] - under) / man.size, " head ", turn * (man.x[2] - under) / man.size)
					root.get_texture().get_image().save_jpg("%s/%02d_%s_%s_%d.jpg" % [o[0], n, key.replace(" ", "_"), scene["kind"], k], 0.9)
					k += 1
				if scene["at"] >= scene["ends"]: break
		n += 1
	quit()
