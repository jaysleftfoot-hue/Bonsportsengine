extends SceneTree
## Plays a stretch of a game for real through the director and compares it with what the odds had said. After "--": seed= plays= [college=1]

func _initialize() -> void:
	var said := {"seed": "1", "plays": "16", "college": "0", "plants": "1"}
	for text in OS.get_cmdline_user_args():
		var two := text.split("=")
		if two.size() == 2: said[two[0]] = two[1]
	GridPlay.plants = said["plants"] == "1"
	var w := World.make(Sport.FOOTBALL, said["college"] == "1", "", int(said["seed"]))
	var on := GridGame.new(w, w.games[int(said["seed"])], true)
	var director := GridDirector.new(on)
	var odds_of: Array[Dictionary] = []
	director.wanted = func(its: Dictionary, odds: Dictionary) -> bool:
		if its["what"] == "play":
			odds_of.append(odds.duplicate())
		return true
	var seen := 0
	while seen < int(said["plays"]) and not on.over:
		director.go_on()
		var told := director.take()
		if told.is_empty():
			OS.delay_msec(5)
		elif told["now"]["what"] == "flag":
			var early: GridPlay = told["play"]
			print("EARLY %s with %d men, over after %.1f s" % [early.result, early.crowd.men.size(), early.over])
		elif told["now"]["what"] == "play":
			var end: Dictionary = told["end"]
			var odds := odds_of[seen]
			seen += 1
			if not odds.has("gain") or not end.has("gain") or end["how"] == "flag":
				print("FLAG ", end["how"])
				continue
			print("PLAY %s | %s %d %d | %s %d %d" % ["run" if told["now"]["run"] else "pass", odds["how"], odds["gain"], int(odds["lost"]), end["how"], end["gain"], int(end["lost"])])
	director._stop = true
	OS.kill(OS.get_process_id())
