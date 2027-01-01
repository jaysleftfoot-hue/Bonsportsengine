extends SceneTree
## Films one whole drive of a football game: run with --write-movie --fixed-fps 30. game= luck= plays=5 most=240 [college=1] [view=0] [any=1]
## Goes on until a drive of at least so many plays has ended with a touchdown (any=1: with anything) and says which frames it was.

func _initialize() -> void:
	var o := {"game": "3", "luck": "1", "plays": "5", "most": "240", "college": "0", "view": "0", "any": "0"}
	for word in OS.get_cmdline_user_args():
		o[word.get_slice("=", 0)] = word.get_slice("=", 1)
	root.msaa_3d = Viewport.MSAA_4X
	root.mesh_lod_threshold = 2.0
	var w := World.make(Sport.FOOTBALL, o["college"] == "1", "", 11)
	Look.make(Sport.FOOTBALL, o["college"] == "1", w.user)
	var watch := GridWatch.make(w, w.games[int(o["game"])])
	watch.view = int(o["view"])
	root.add_child(watch)
	while watch.director == null:
		await process_frame
	watch.director.luck.seed = int(o["luck"])
	while not watch.ready_to_show:
		await process_frame
	var side := -1
	var from := 0
	var plays := 0
	var score := false
	var last := {}
	for i in int(o["most"]) * 30:
		if not is_same(watch.now, last):
			last = watch.now
			var its: Dictionary = last["told"]["now"]
			if last["kind"] == "play":
				if int(its["side"]) != side or score:
					print("DRIVE frames %d to %d: side %d, %d plays, touchdown %s" % [from, Engine.get_process_frames(), side, plays, score])
					if plays >= int(o["plays"]) and (score or o["any"] == "1"):
						break
					side = its["side"]
					from = Engine.get_process_frames()
					plays = 0
					score = false
				plays += 1
				var end: Dictionary = last["told"]["end"]
				score = last["told"]["points"] >= 6
				print("  frame %d: down %d, %d to go at %d, %s %s %d yards, moves %s" % [Engine.get_process_frames(), its["down"], its["need"], its["spot"], "run" if its["run"] else "pass", end["how"], end["gain"], last["told"]["play"].rush.tried.map(func(t: Dictionary) -> String: return "%s%s" % [t["move"], "!" if t["won"] else ""])])
		while watch.now["at"] > watch.now["ends"] - 0.1 and watch._next.is_empty() and (watch.director.ready.is_empty() or watch.director.ready[0].has("thread") and watch.director.ready[0]["thread"].is_alive()) and not watch.play.over:
			watch.director.go_on()
			OS.delay_msec(10)
		await process_frame
	watch.queue_free()
	await process_frame
	quit()
