extends SceneTree
## Audit: plays the snaps of a game as GridDirector does (one try each) and writes every man of every step to a file for tools in node.
## After "--": out=<folder/name> many=N threads=N seed=N college=0/1 only=i,j (just these) kicks=1 (punts and goals only)
const F := 27
var o := {"many": "60", "threads": "4", "seed": "1", "college": "0", "out": "", "only": "", "kicks": "0", "game": "3", "all": "1"}
var jobs: Array = []
var rows := {}
var lock := Mutex.new()

func _initialize() -> void:
	for word in OS.get_cmdline_user_args():
		o[word.get_slice("=", 0)] = word.get_slice("=", 1)
	GridPlay.all_plant = o["all"] == "1"
	_jobs(World.make(Sport.FOOTBALL, o["college"] == "1", "", 11))
	_run()

func _jobs(w: World) -> void:
	var game := GridGame.new(w, w.games[int(o["game"])], true)
	game.rng.seed = int(o["seed"])
	var dice := RandomNumberGenerator.new()
	dice.seed = int(o["seed"]) * 1000 + 7
	var guard := 0
	while jobs.size() < int(o["many"]) and guard < 3000:
		guard += 1
		if game.over:
			game = GridGame.new(w, w.games[int(o["game"]) + 1 + guard % 9], true)
			game.rng.seed = int(o["seed"]) + guard
		var now := game.call_it()
		var odds := game.roll(now)
		var seed_used := dice.randi()
		if o["kicks"] == "1":
			if now["what"] in ["punt", "goal"]:
				jobs.append({"kick": now["what"], "call": GridKick.order(now, game, GridGame.chance(now) if now["what"] == "goal" else 1.0), "spot": int(now["spot"]), "seed": seed_used})
		elif now["what"] == "play":
			jobs.append({"kick": "", "call": GridPlay.plan(now, game, odds.get("target"), dice), "spot": int(now["spot"]), "seed": seed_used, "forms": GridDirector.lean(now, odds), "odds": odds, "card": now["card"]["kind"]})
		if not jobs.is_empty() and not jobs[-1].has("now"):
			jobs[-1]["now"] = now
		game.settle(now, odds)

func _run() -> void:
	var which := range(jobs.size()) if o["only"] == "" else Array(o["only"].split(",")).map(func(t: String) -> int: return int(t))
	var all: Array[Thread] = []
	var began := Time.get_ticks_msec()
	for k in int(o["threads"]):
		var one := Thread.new()
		one.start(_some.bind(k, int(o["threads"]), which))
		all.append(one)
	for one in all:
		one.wait_to_finish()
	var bin := FileAccess.open(o["out"] + ".bin", FileAccess.WRITE)
	var meta := []
	var keys := rows.keys()
	keys.sort()
	for i: int in keys:
		rows[i][0]["from"] = bin.get_position() / 4
		bin.store_buffer(rows[i][1].to_byte_array())
		meta.append(rows[i][0])
	FileAccess.open(o["out"] + ".json", FileAccess.WRITE).store_string(JSON.stringify(meta))
	print("DONE ", meta.size(), " plays in ", (Time.get_ticks_msec() - began) / 1000.0, " s")
	quit()

static func make(job: Dictionary) -> GridPlay:
	var play: GridPlay
	if job["kick"] != "":
		play = GridKick.new(job["seed"], job["call"], job["spot"])
	else:
		var call: Dictionary = job["call"].duplicate()
		var odds: Dictionary = job["odds"]
		var more: Dictionary = GridDirector.OFF_DAY.get(odds["how"], {}).duplicate()
		match odds["how"]:
			"sack": call["waits"] = 5.0
			"stolen": call["blind"] = true
		if odds["lost"] and odds["how"] in ["run", "caught"]: call["strips"] = true
		play = GridPlay.new(job["seed"], call, job["spot"], job["forms"], more)
	play.crowd.spreads = false
	return play

func _some(k: int, of: int, which: Array) -> void:
	for n in range(k, which.size(), of):
		var i: int = which[n]
		var play := make(jobs[i])
		var data := PackedFloat32Array()
		var ticks := 0
		while (play.over < 0.0 or play.time < play.over + 3.2) and play.time < 16.0:
			play.step()
			ticks += 1
			data.append_array([play.time, float(play.ball.holder.id) if play.ball.holder else -1.0, play.ball.at.x, play.ball.at.y, play.ball.at.z, float(play.thrown), play.over, float(play.target.id) if play.target else -1.0, float(play.carrier.id) if play.carrier else -1.0, play.aims.x, play.aims.z, play.arrives])
			for man: GridBody in play.crowd.men:
				var held := 0
				for hold in play.crowd.holds:
					held += int(hold.on == man)
				data.append_array([man.middle.x, man.middle.z, man.speed.x, man.speed.z, man.want.x, man.want.z, man._yaw, man.face, float(man.limp), float(man.on_feet), float(["run", "ready", "carry", "block", "set", "loose", "hips", "wait", "split", "gun", "three", "four"].find(man.pose)), man.x[13].x, man.x[13].y, man.x[13].z, man.x[14].x, man.x[14].y, man.x[14].z, float(man.plant[0].is_finite()) + 2.0 * float(man.plant[1].is_finite()), man.hips().y, atan2(man.facing.z.x, man.facing.z.z), man.facing.y.angle_to(Vector3.UP), man.flies, man.dazed, float(held), man.low, atan2(man.x[2].x - man.x[1].x, man.x[2].z - man.x[1].z), man.middle.y])
		var people := []
		for man: GridBody in play.crowd.men:
			people.append({"place": man.place, "team": man.team, "ratings": man.ratings, "lb": man.pounds(), "top": man.top, "tau": man.tau, "cuts": man.cuts, "brakes": man.brakes, "size": man.size})
		var end := play.ending()
		var meta := {"i": i, "seed": jobs[i]["seed"], "spot": jobs[i]["spot"], "kind": jobs[i]["kick"] if jobs[i]["kick"] != "" else play.kind, "card": jobs[i].get("card", ""), "ticks": ticks, "over": play.over, "result": play.result, "log": play.log, "gain": end.get("gain", 0), "how": end.get("how", ""), "void": play.void_, "gap": play._gap, "handoff": play._hand_off, "threw": play._threw, "faked": play._faked, "routes": play._routes, "broke": play._broke, "first": play._first, "depth": play._depth, "people": people, "formation": play.formation}
		lock.lock()
		rows[i] = [meta, data]
		lock.unlock()
