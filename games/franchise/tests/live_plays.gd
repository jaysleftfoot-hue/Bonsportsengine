extends SceneTree
## Live plays without a window as GridDirector picks them: how they end next to what the odds say, and how long they take.
## After "--": from=1 to=24 [threads=4]

func _initialize() -> void:
	var said := {"from": 1, "to": 24, "threads": 4, "college": 0, "rare": 0}
	for text in OS.get_cmdline_user_args():
		var two := text.split("=")
		if two.size() == 2: said[two[0]] = int(two[1])
	var w := World.make(Sport.FOOTBALL, said["college"] == 1, "", 11)
	var jobs: Array = []
	var dice := RandomNumberGenerator.new()
	dice.seed = said["from"]
	w.rng.seed = said["from"] * 31
	while jobs.size() < (said["to"] - said["from"] + 1) * GridDirector.TRIES:
		var game := GridGame.new(w, w.games[dice.randi() % 200], true)
		for k in (9 + dice.randi() % 9) * (1 + 9 * said["rare"]):
			if jobs.size() >= (said["to"] - said["from"] + 1) * GridDirector.TRIES: break
			var now := game.call_it()
			var odds := game.roll(now)
			if now["what"] == "play" and (k > 5 and said["rare"] == 0 or odds["how"] in ["sack", "stolen"] or odds["lost"]):
				var call := GridPlay.plan(now, game, odds.get("target"), dice)
				var seeds := dice.randi()
				for t in GridDirector.TRIES:
					jobs.append([now, call, odds, seeds + t * 7919, GridDirector.lean(now, odds), t])
			game.settle(now, odds)
	var made: Array = []
	made.resize(jobs.size())
	var work := func(from: int) -> void:
		for i in range(from, jobs.size(), said["threads"]):
			var t := Time.get_ticks_usec()
			var play := GridDirector.attempt(jobs[i][3], jobs[i][1], jobs[i][0]["spot"], jobs[i][4], jobs[i][2], jobs[i][5])
			var fine := play != null
			if not fine:
				made[i] = [false, {"how": "void", "gain": 0, "lost": false}, (Time.get_ticks_usec() - t) / 1000.0, 0, []]
				continue
			made[i] = [fine, play.ending(), (Time.get_ticks_usec() - t) / 1000.0, play.film.size(), play.log.map(func(e: Dictionary) -> String: return "%.1f %s" % [e["time"], e["what"]])]
			play.film.clear()
	var threads: Array[Thread] = []
	for k in said["threads"]:
		var one := Thread.new()
		one.start(work.bind(k))
		threads.append(one)
	for one in threads: one.wait_to_finish()
	for i in range(0, jobs.size() - GridDirector.TRIES + 1, GridDirector.TRIES):
		var odds: Dictionary = jobs[i][2]
		var best := -1
		var line := ""
		var slow := 0.0
		for t in GridDirector.TRIES:
			var one: Array = made[i + t]
			slow = maxf(slow, one[2])
			line += " %s%s %d%s" % ["VOID " if not one[0] else "", one[1]["how"], one[1]["gain"], "L" if one[1]["lost"] else ""] + ","
			if not one[0]: print("VOID ", one[4])
			print("TRY %s %s %d" % ["run" if jobs[i][0]["run"] else "pass", one[1]["how"], one[1]["gain"]])
			if one[0] and (best < 0 or GridDirector.off_by(one[1], odds) < GridDirector.off_by(made[best][1], odds)): best = i + t
		var end: Dictionary = made[best][1] if best >= 0 else odds
		if odds["lost"]: print("LOG ", made[i][4], made[i + 1][4], made[i + 2][4])
		print("PICK %s %s odds %s %d%s live %s %d%s |%s | %.0f ms" % ["run" if jobs[i][0]["run"] else "pass", jobs[i][0]["card"]["kind"], odds["how"], odds["gain"], "L" if odds["lost"] else "", end["how"], end["gain"], "L" if end["lost"] else "", line, slow])
	quit()
