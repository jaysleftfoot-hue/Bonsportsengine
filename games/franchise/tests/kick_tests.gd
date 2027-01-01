extends SceneTree
## Kicks by the live bodies: whether as many go in as the odds say, how far punts go, and that nothing falls apart.
## After "--": what=goal|punt spot=N many=N chance=N threads=N [college=1] [tell=1]

var _rows: Array = []
var _lock := Mutex.new()


func _initialize() -> void:
	var o := {"what": "goal", "spot": "75", "many": "12", "chance": "0", "threads": "3", "college": "0", "tell": "0", "seed": "100"}
	for word in OS.get_cmdline_user_args():
		o[word.get_slice("=", 0)] = word.get_slice("=", 1)
	var w := World.make(Sport.FOOTBALL, o["college"] == "1", "", 23)
	while Season.todays_game(w).is_empty():
		Season.step(w)
	var game := GridGame.new(w, Season.todays_game(w), true)
	var spot := int(o["spot"])
	var now := {"what": o["what"], "side": 0, "spot": spot, "far": 117 - spot, "foot": game.kicker(0) if o["what"] == "goal" else game.men[0]["P"][0]}
	var chance := float(o["chance"]) if float(o["chance"]) > 0.0 else (GridGame.chance(now) if o["what"] == "goal" else 1.0)
	var call := GridKick.order(now, game, chance)
	BseClip.from_file("res://watch/gridiron/clips/kick.json")
	BseClip.from_file("res://watch/gridiron/clips/punt.json")
	var all: Array[Thread] = []
	for k in int(o["threads"]):
		var one := Thread.new()
		one.start(_some.bind(k, int(o["threads"]), int(o["many"]), call, spot, o["tell"] == "1", int(o["seed"])))
		all.append(one)
	for one in all:
		one.wait_to_finish()
	var good := 0
	var bad := 0
	var sums := {}
	var ends := {}
	for row: Dictionary in _rows:
		if row["void"]:
			bad += 1
			continue
		good += int(row["good"])
		ends[row["ends"]] = int(ends.get(row["ends"], 0)) + 1
		for key: String in ["ms", "kicked", "off", "net", "gross", "back", "hang"]:
			sums[key] = sums.get(key, []) + [row[key]]
	print("%s from %d, %d tried, %d void, chance %.3f, good %.3f" % [o["what"], spot, _rows.size(), bad, chance, float(good) / maxi(_rows.size() - bad, 1)])
	for key: String in sums:
		var list: Array = sums[key]
		list.sort()
		var mean := 0.0
		for x: float in list:
			mean += x / list.size()
		print("  %-7s mean %8.3f  least %8.3f  middle %8.3f  most %8.3f" % [key, mean, list[0], list[list.size() / 2], list[-1]])
	print("  ", ends)
	quit()


func _some(k: int, of: int, many: int, call: Dictionary, spot: int, tell: bool, first: int) -> void:
	for i in range(k, many, of):
		var began := Time.get_ticks_msec()
		var play := GridKick.new(first + i * 7, call, spot)
		play.crowd.spreads = false
		play.play_out()
		var end := play.ending()
		_lock.lock()
		_rows.append({"void": play.void_, "good": play.good, "ms": Time.get_ticks_msec() - began, "kicked": play.kicked, "off": play.missed_by, "ends": ("post " if play.hit_post else "") + play.result, "net": 100.0 - spot - end["to"], "gross": float(end.get("gross", 0)), "back": float(end.get("back", 0)), "hang": play._comes_down})
		if tell or play.void_:
			print("--- ", first + i * 7, " void" if play.void_ else "")
			for line: Variant in play.log:
				print("   ", line)
		_lock.unlock()
