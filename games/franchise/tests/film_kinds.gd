extends SceneTree
## Films a run, a short, a medium and a long pass and a sack out of one football game: run with --write-movie --fixed-fps 30.
## game= luck= most=seconds [college=1] [view=0] [only=sack]. Every play prints the frames it was on, its kind, and how it ended. Each kind is shown until it is there
## as it should be: a run of 4 to 25 yards, caught passes of the three depths, a sack.

const KINDS: Array[String] = ["run", "short", "medium", "long", "sack"]
var _had := {}


func _initialize() -> void:
	var o := {"game": "3", "luck": "1", "most": "240", "college": "0", "view": "0", "only": ""}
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
	watch.director.wanted = func(its: Dictionary, odds: Dictionary) -> bool:
		var kind := _kind(its, odds)
		return kind == o["only"] if o["only"] != "" else not _had.has(kind) and kind != ""
	while not watch.ready_to_show:
		await process_frame
	print("field: ", GridPlay.field_of(watch.game["home"]))
	var last := {}
	var from := 0
	for i in int(o["most"]) * 30:
		if not is_same(watch.now, last):
			if not last.is_empty() and last["kind"] == "play":
				print("PLAY frames %d to %d: %s" % [from, Engine.get_process_frames(), _words(last["told"])])
			last = watch.now
			from = Engine.get_process_frames()
			if last["kind"] == "play":
				var kind := _kind(last["told"]["now"], last["told"]["end"])
				if kind != "":
					_had[kind] = true
			elif _had.size() == KINDS.size():
				break
		if watch.now["kind"] != "play":
			watch.now["at"] = watch.now["ends"]
		while watch.now["at"] > watch.now["ends"] - 0.1 and watch._next.is_empty() and (watch.director.ready.is_empty() or watch.director.ready[0].has("thread") and watch.director.ready[0]["thread"].is_alive()) and not watch.play.over:
			watch.director.go_on()
			OS.delay_msec(10)
		await process_frame
	watch.queue_free()
	await process_frame
	quit()


static func _kind(its: Dictionary, end: Dictionary) -> String:
	if its["what"] != "play" or end.get("lost", false):
		return ""
	match str(end["how"]):
		"run": return "run" if end["gain"] >= 4 and end["gain"] <= 25 else ""
		"sack": return "sack"
		"caught": return "long" if end["gain"] >= 20 and str(its["card"]["kind"]) in ["deep", "action"] else "medium" if end["gain"] >= 10 and end["gain"] <= 19 else "short" if end["gain"] >= 4 and end["gain"] <= 9 and str(its["card"]["kind"]) == "quick" else ""
	return ""


static func _words(told: Dictionary) -> String:
	var its: Dictionary = told["now"]
	return "%s | %s %s %d yards, %s, at %d" % [_kind(its, told["end"]), its["card"]["kind"], told["end"]["how"], told["end"]["gain"], (told["play"] as GridPlay).result, its["spot"]]
