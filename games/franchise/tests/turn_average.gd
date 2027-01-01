extends SceneTree
## How long a receiver who catches it running across or back needs to turn upfield. The same passes with and without planting his foot.
## After "--": many=N threads=N seed=N

var _rows: Array = []
var _lock := Mutex.new()
## Plays told step by step instead: trace=6,14
var _traced: Array = []


func _initialize() -> void:
	var o := {"many": "24", "threads": "4", "seed": "1", "trace": "", "old": "1", "tell": "1"}
	for word in OS.get_cmdline_user_args():
		o[word.get_slice("=", 0)] = word.get_slice("=", 1)
	var w := World.make(Sport.FOOTBALL, false, "", 11)
	var game := GridGame.new(w, w.games[3], true)
	game.rng.seed = int(o["seed"])
	var calls := []
	while calls.size() < int(o["many"]):
		var now := {"what": "play", "side": game.side, "spot": 40, "down": 2, "need": 7, "quarter": 1, "clock": 2400.0, "extra": 0, "score": [7, 3], "behind": 4, "used": 5.0}
		now["card"] = Playbook.call_play(game.rng, game.books[game.side], game._decks[game.side], 1.0, 2, 7, 0.0, 0.0)
		now["run"] = now["card"]["kind"] in Playbook.RUNS
		if not now["run"]:
			calls.append(GridPlay.plan(now, game, null, game.rng))
	if o["trace"] != "":
		_traced = Array(o["trace"].split(","))
	for plants: bool in ([false, true] if _traced.is_empty() and o["old"] == "1" else [true]):
		GridPlay.plants = plants
		_rows.clear()
		var all: Array[Thread] = []
		for k in int(o["threads"]):
			var one := Thread.new()
			one.start(_some.bind(k, int(o["threads"]), calls, int(o["seed"])))
			all.append(one)
		for one in all:
			one.wait_to_finish()
		_rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		print("PLANTS " if plants else "BEFORE ", _rows.size(), " catches")
		for row: Array in _rows:
			if o["tell"] == "1":
				print("  play %2d: %4.0f degrees off at %.1f m/s, upfield after %.2f s, %4.1f yards in 2 s%s, worst bone %.2f knee %.2f" % row)
		for kind: Array in [["across, 45 to 110 degrees", 45.0, 110.0], ["back, more than 110 degrees", 110.0, 181.0]]:
			var times: Array = _rows.filter(func(row: Array) -> bool: return row[1] >= kind[1] and row[1] < kind[2] and row[2] > 3.0 and (row[5] == "" or row[3] < 2.0)).map(func(row: Array) -> float: return row[3])
			times.sort()
			if not times.is_empty():
				print("  %s: %d catches, middle %.2f s, quickest %.2f, slowest %.2f" % [kind[0], times.size(), times[times.size() / 2], times[0], times[-1]])
		print("  fell without a hit: %d, worst bone %.3f, knee %.3f" % [_rows.filter(func(row: Array) -> bool: return (row[5] as String).begins_with(", down")).size(), _rows.reduce(func(most: float, row: Array) -> float: return maxf(most, row[6]), 0.0), _rows.reduce(func(most: float, row: Array) -> float: return maxf(most, row[7]), 0.0)])
	quit()



func _some(k: int, of: int, calls: Array, first: int) -> void:
	for i in range(k, calls.size() if _traced.is_empty() else _traced.size(), of):
		var told := ""
		if not _traced.is_empty():
			i = int(_traced[i])
		var play := GridPlay.new(first + i * 7, calls[i], 40)
		play.crowd.spreads = false
		var at := -1.0
		var off := 0.0
		var pace := 0.0
		var x := 0.0
		var done := 2.0
		var fell := ""
		while play.over < 0.0 and play.time < 9.0 and (at < 0.0 or play.time < at + done):
			play.step()
			if play.result == "caught" and play.ball.holder:
				var man: GridBody = play.ball.holder
				var goes := Vector2(man.speed.x, man.speed.z)
				var now := rad_to_deg(absf(goes.angle())) if goes.length() > 1.0 else 180.0
				if at < 0.0:
					at = play.time
					off = now
					pace = goes.length()
					x = man.middle.x
				elif now < 30.0 and done == 2.0:
					done = play.time - at
				if not _traced.is_empty() and play.tick % 3 == 0 and play.time < at + 0.8:
					told += "   %.2f: at %5.1f %5.1f  speed %4.1f %4.1f  wants %4.1f %4.1f  lane %4.0f  body %4.0f  tilt %.2f  held %d cuts %.1f brakes %.1f wish %4.1f %4.1f on %s fly %.1f legs %s pose %s plant %d%d off %.2f %.2f hip %.2f %s%s\n" % [play.time - at, man.middle.x, man.middle.z, man.speed.x, man.speed.z, man.want.x, man.want.z, rad_to_deg(play._lane), rad_to_deg(PI / 2.0 - man._yaw), man.facing.y.angle_to(Vector3.UP), play.crowd.held(man), man.cuts, man.brakes, man.wishes.x, man.wishes.z, int(man.on_feet), man.flies, int(man.clip_legs), man.pose, int(man.plant[0].is_finite()), int(man.plant[1].is_finite()), (man.x[13].x + man.x[14].x) * 0.5 - man.middle.x, (man.x[13].z + man.x[14].z) * 0.5 - man.middle.z, man.hips().y, man.tied, " dazed" if man.dazed > 0.0 else ""]
				if fell == "" and not man.limp and (play.crowd.held(man) > 0 or man.dazed > 0.0):
					fell = ", hit after %.1f" % (play.time - at)
				if man.limp and fell == "":
					fell = ", down after %.1f%s" % [play.time - at, " held" if play.crowd.held(man) > 0 else ""]
		if told != "":
			print("TRACE %d\n%s" % [i, told])
		if at >= 0.0 and off > 40.0:
			_lock.lock()
			_rows.append([i, off, pace, done, (play.crowd.men.reduce(func(best: GridBody, man: GridBody) -> GridBody: return man if man == play.carrier else best)).middle.x / 0.9144 - x / 0.9144, fell, play.worst["bone"], play.worst["knee"]])
			_lock.unlock()
