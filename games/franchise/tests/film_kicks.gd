extends SceneTree
## Films kicks one after the other: run with --write-movie --fixed-fps 30. After "--": [college=1] [seed=N]
## Each shot: what, from where, seed, view (a number, "replay", or "near" and the camera's turn), from and to (seconds of the play, k = the
## kick), speed.
const SHOTS := [
	["goal", 75, 0, "0", -0.9, 4.2, 1.0],
	["goal", 75, 0, "near95", 0.1, 2.6, 0.5],
	["goal", 75, 0, "near60", 0.2, 2.0, 0.5],
	["goal", 75, 0, "replay", 1.0, 4.2, 0.8],
	["punt", 30, 0, "0", -0.9, 11.0, 1.0],
	["extra", 85, 7, "0", -0.9, 4.0, 1.0],
]

func _initialize() -> void:
	var o := {"college": "0", "seed": "100"}
	for word in OS.get_cmdline_user_args():
		o[word.get_slice("=", 0)] = word.get_slice("=", 1)
	root.msaa_3d = Viewport.MSAA_4X
	root.mesh_lod_threshold = 2.0
	var w := World.make(Sport.FOOTBALL, o["college"] == "1", "", 11)
	Look.make(Sport.FOOTBALL, o["college"] == "1", w.user)
	var watch := GridWatch.make(w, w.games[3])
	root.add_child(watch)
	while not watch.ready_to_show:
		await process_frame
	watch.set_process(false)
	var made := {}
	var side: int = watch.now["told"]["now"]["side"]
	for shot: Array in SHOTS:
		var key := "%s%d" % [shot[0], shot[2]]
		if made.has(key):
			continue
		var its: Dictionary = watch.now["told"]["now"].duplicate()
		its.merge({"what": shot[0], "spot": shot[1], "down": -1 if shot[0] == "extra" else 4, "need": 7, "far": 117 - int(shot[1]), "foot": watch.play.men[side]["P"][0] if shot[0] == "punt" else watch.play.kicker(side)}, true)
		var kick := GridKick.new(int(o["seed"]) + int(shot[2]), GridKick.order(its, watch.play, 0.95), int(shot[1]))
		kick.play_out()
		kick.go_on(3.0)
		print(key, " ", "void " if kick.void_ else "", kick.ending())
		made[key] = [its, kick, kick.over + 1.0]
	print("FROM ", Engine.get_process_frames())
	for shot: Array in SHOTS:
		var its: Dictionary = made["%s%d" % [shot[0], shot[2]]][0]
		var kick: GridKick = made["%s%d" % [shot[0], shot[2]]][1]
		var view: String = shot[3]
		var near := view.begins_with("near")
		var told := {"now": its, "play": kick, "end": kick.ending(), "points": 0, "after": -1, "safety": false, "first": false, "score": its["score"], "clock": its["clock"], "sums": {}}
		watch.view = int(view) if view.is_valid_int() else 0
		watch.now = {"told": told, "film": kick, "its": its, "kind": "replay" if view == "replay" else "play", "at": float(shot[4]) + 1.0, "pre": 0.0, "ends": 99.0, "whistle": made["%s%d" % [shot[0], shot[2]]][2], "slow": 1.0, "side": 1.0}
		watch._begin()
		for k in 20:
			watch._show(0.05)
		var spot := Vector3(-GridKick.SPOT * GridKick.YARD, 0.55, 0.30)
		watch.now["at"] = float(shot[4]) + 1.0
		while float(watch.now["at"]) < minf(float(shot[5]) + 1.0, kick.film.size() / 60.0 - 0.1):
			watch.now["at"] += float(shot[6]) / 30.0
			watch._show(float(shot[6]) / 30.0)
			watch.bug.visible = not near
			if near:
				watch.camera.fov = 30.0
				watch.camera.position = spot + Vector3(2.0, 0.55, 3.5).rotated(Vector3.UP, float(view.substr(4)) * PI / 180.0)
				watch.camera.look_at(spot)
			await process_frame
	print("TO ", Engine.get_process_frames())
	watch.queue_free()
	await process_frame
	quit()
