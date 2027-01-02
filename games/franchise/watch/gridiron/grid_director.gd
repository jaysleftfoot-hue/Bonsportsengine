class_name GridDirector
extends RefCounted
## Plays a football game on, one snap ahead of what is shown, and works the plays out on threads of their own.
##
## The odds say first how a snap should end, as in every game of the league. Then the bodies play it several times over, each time a
## little differently, and the one that comes closest is the one that happened: that one is shown, and only that one goes into the
## books. So a watched game has the averages of the league and still nothing in it is made up.

## How many times a snap is played, each on its own thread.
const TRIES := 3
## How many plays are ready before the one on the screen ends.
const AHEAD := 2
const AFTER := 3.2
## What goes wrong on a play that the odds say fails, in points of single ratings.
const OFF_DAY := {
	"caught": {"Short accuracy": 20.0, "Deep accuracy": 20.0, "Catching": 20.0, "Man coverage": -12.0, "Pass block": 12.0},
	"missed": {"Short accuracy": -45.0, "Deep accuracy": -45.0, "Catching": -40.0, "Man coverage": 12.0},
	"sack": {"Pass block": -45.0, "Footwork": -40.0, "Hand use": -40.0, "Reading defenses": -45.0, "Power moves": 15.0, "Finesse moves": 15.0, "First step": 12.0, "Man coverage": 20.0},
	"stolen": {"Reading defenses": -45.0, "Ball skills": 30.0, "Man coverage": 20.0}}

var game: GridGame
## What is ready to be shown, in order: what GridGame.settle() told, with "play" if there is a picture and "sums" as they were then.
var ready: Array[Dictionary] = []
var _moves := [{}, {}]
## Which plays get a picture: (now, odds) -> bool. Everything else is settled by the odds.
var wanted := Callable()
## Plays of this side are settled by the odds until the ball changes hands. -1 is nobody.
var skips := -1
## What the plays shown so far fell short of the odds by, for each side: yards on the ground, yards through the air, catches. The next choice makes up for it.
var owed: Array = [[0.0, 0.0, 0.0], [0.0, 0.0, 0.0]]
var luck := RandomNumberGenerator.new()
var _threads: Array[Thread] = []
var _tries: Array[GridPlay] = []
var _now := {}
var _odds := {}
## A touchdown that waits for its extra point: how it ended, its play, and what there is to say about the kick.
var _held := {}
var _found := false
var _stop := false
var _lock := Mutex.new()


func _init(its_game: GridGame) -> void:
	game = its_game
	luck.randomize()


func busy() -> bool:
	return not _threads.is_empty()


## Once per picture. Everything that touches the books happens here, on the main thread.
func go_on() -> void:
	if busy():
		for one in _threads:
			if one.is_alive():
				return
		_collect()
	var rolled := 0
	while not busy() and not game.over and ready.size() < AHEAD and rolled < 40:
		rolled += 1
		_now = game.call_it()
		_odds = game.roll(_now)
		if skips >= 0 and skips != int(_now["side"]):
			skips = -1
		if skips < 0 and (not wanted.is_valid() or wanted.call(_now, _odds)):
			_start()
		else:
			_settle(_odds, null)


func _start() -> void:
	_found = false
	_stop = false
	_tries.clear()
	if _now["what"] == "flag":
		var early := GridPlay.plan(_now, game, null, luck)
		# What comes of it is clear: nobody can turn that down.
		early["early"] = game.flags.judge(_now, _odds)
		_tries.append(null)
		var alone := Thread.new()
		alone.start(_false_start.bind(luck.randi(), early, int(_now["spot"])))
		_threads.append(alone)
		return
	if _now["what"] != "play":
		_boot(_now, GridGame.chance(_now) if _now["what"] == "goal" else 1.0)
		return
	var call := GridPlay.plan(_now, game, _odds.get("target"), luck)
	# What his blockers have seen of the other side's rushers today.
	call["moves_seen"] = _moves[int(_now["side"])]
	var forms := lean(_now, _odds)
	for k in TRIES:
		_tries.append(null)
		var one := Thread.new()
		one.start(_work.bind(k, luck.randi(), call, int(_now["spot"]), forms, _odds, k))
		_threads.append(one)


## A snap that never comes.
func _false_start(seed_used: int, call: Dictionary, spot: int) -> void:
	var play := GridPlay.new(seed_used, call, spot)
	play.crowd.spreads = false
	if play.play_out(func() -> bool: return _stop):
		_lock.lock()
		_tries[0] = play
		_lock.unlock()


## A kick is played once, and what comes of it counts: how straight he kicks already has the odds in it.
func _boot(its: Dictionary, chance: float) -> void:
	_tries.assign([null])
	var one := Thread.new()
	one.start(_kicks.bind([luck.randi(), luck.randi(), luck.randi()], GridKick.order(its, game, chance), int(its["spot"])))
	_threads.append(one)


func _kicks(seeds: Array, call: Dictionary, spot: int) -> void:
	# Again only when it became something the game doesn't know.
	for seed_used: int in seeds:
		var play := GridKick.new(seed_used, call, spot)
		play.crowd.spreads = false
		if play.play_out(func() -> bool: return _stop):
			_lock.lock()
			_tries[0] = play
			_lock.unlock()
			return
		if _stop:
			return


## The kick after a touchdown, or nothing when there is none to show.
func _extra_point(end: Dictionary) -> Dictionary:
	var who: int = _now["side"]
	if end.get("six", false):
		who = 1 - who
	elif end["lost"] or end["gain"] < 100 - int(_now["spot"]) or int(_now["behind"]) - 6 == 2 and float(_now["clock"]) < 700:
		return {}
	if game.men[who]["K"].is_empty():
		return {}
	var its := _now.duplicate()
	its.erase("card")
	its["score"] = (_now["score"] as Array).duplicate()
	its["score"][who] += 6
	# From the fifteen in the professional league and from the three in college.
	var at := 97 if game.w.college else 85
	its.merge({"what": "extra", "side": who, "spot": at, "down": -1, "need": 100 - at, "far": 100 - at + 17, "foot": game.men[who]["K"][0], "behind": its["score"][1 - who] - its["score"][who]}, true)
	return its if not wanted.is_valid() or wanted.call(its, {}) else {}


func _work(k: int, seed_used: int, call: Dictionary, spot: int, forms: Vector2, odds: Dictionary, which: int) -> void:
	var play := attempt(seed_used, call, spot, forms, odds, which, func() -> bool: return _stop or _found)
	if play == null:
		return
	if off_by(play.ending(), odds) <= 1.0:
		# As good as it gets: the others needn't go on.
		_lock.lock()
		_found = true
		_lock.unlock()
	_lock.lock()
	_tries[k] = play
	_lock.unlock()


## Plays a snap out. Null when it became nothing the game knows, or was stopped.
static func attempt(seed_used: int, call: Dictionary, spot: int, forms: Vector2, odds: Dictionary, which: int, stop := Callable()) -> GridPlay:
	var much: float = [1.0, 0.5, 1.5][which % 3]
	var more := {}
	for name: String in OFF_DAY.get(odds["how"], {}):
		more[name] = OFF_DAY[odds["how"]][name] * [1.0, 0.7, 1.3][which % 3]
	call = call.duplicate()
	match odds["how"]:
		"sack": call["waits"] = 5.0
		"stolen": call["blind"] = true
	if odds["lost"] and odds["how"] in ["run", "caught"]:
		call["strips"] = true
	var play := GridPlay.new(seed_used, call, spot, forms * much, more)
	play.crowd.spreads = false
	return play if play.play_out(stop) else null


func _collect() -> void:
	for one in _threads:
		one.wait_to_finish()
	_threads.clear()
	if _stop:
		return
	if not _held.is_empty():
		var was := _held
		_held = {}
		var kick := _tries[0] as GridKick
		_tries.clear()
		if kick:
			was["end"]["after"] = int(kick.good)
			was["end"]["post"] = kick.hit_post
		_settle(was["end"], was["play"], kick, was["its"])
		return
	if _now["what"] == "flag":
		var early := _tries[0]
		_tries.clear()
		if early:
			_odds["flag"] = early.flag
		_settle(_odds, early)
		return
	if _now["what"] != "play":
		var kick := _tries[0]
		_tries.clear()
		var its := kick.ending() if kick else _odds
		if kick:
			_judge(its, kick)
		_settle(its, kick)
		return
	var best: GridPlay
	var least := INF
	for play in _tries:
		if play:
			var off := off_by(play.ending(), _odds) + _leaves(play.ending())
			if off < least:
				least = off
				best = play
	_tries.clear()
	if best:
		_moves[int(_now["side"])] = best.rush.seen
		var end := best.ending()
		var flag := _judge(end, best)
		if not flag.get("voids", false):
			var mine: Array = owed[_now["side"]]
			mine[0 if _now["run"] else 1] += _odds["gain"] - end["gain"]
			mine[2] += float(_odds["how"] == "caught") - float(end["how"] == "caught")
		var its := _extra_point(end) if not flag.get("voids", false) else {}
		if not its.is_empty():
			_held = {"end": end, "play": best, "its": its}
			_boot(its, GridGame.EXTRA)
			return
		# The very ending the officials ruled on: a new one would be ruled on once more, and the referee would signal something else.
		_settle(end, best)
		return
	_settle(_odds, null)


## The officials saw it too. Who was out there and how far the pass went is known here.
func _judge(end: Dictionary, play: GridPlay) -> Dictionary:
	end["on"] = play.people
	end["did"] = play.did()
	if play.thrown:
		end["air"] = play.air()
	end["flag"] = game.flags.judge(_now, end)
	play.flag = end["flag"]
	return play.flag


## How far out of step with the odds this ending would leave the game so far.
func _leaves(end: Dictionary) -> float:
	var mine: Array = owed[_now["side"]]
	var yards: float = mine[0 if _now["run"] else 1] + _odds["gain"] - end["gain"]
	var catches: float = mine[2] + float(_odds["how"] == "caught") - float(end["how"] == "caught")
	return minf(absf(yards) * 0.3, 9.0) + (minf(absf(catches) * 3.0, 9.0) if not _now["run"] else 0.0)


func _settle(end: Dictionary, play: GridPlay, kick: GridKick = null, its := {}) -> void:
	var told := game.settle(_now, end)
	told["play"] = play
	if play:
		play.throw_flag(luck)
		# How they come down from it is worked out while the next one is already on its way.
		var on := Thread.new()
		on.start(_come_down.bind(play, kick))
		told["thread"] = on
	if kick:
		its["clock"] = told["clock"]
		told["kick"] = kick
		told["its"] = its
	told["sums"] = _sums(end, its.get("foot", _now.get("foot")))
	if told.has("flag"):
		var man: Man = told["flag"]["man"]
		told["flags"] = [0, 1].map(func(k: int) -> Array: return [game.total[k]["flags"], game.total[k]["flag_yards"]])
		if man:
			var was: Dictionary = begins.get(man, {})
			told["pens"] = [[str(int(man.raw.get("pen", 0)) - int(was.get("pen", 0))), "FLAG" if int(man.raw.get("pen", 0)) - int(was.get("pen", 0)) == 1 else "FLAGS"], [str(int(man.raw.get("peny", 0)) - int(was.get("peny", 0))), "YARDS"], [str(roundi(float(man.ratings.get("Discipline", man.overall)))), "DISCIPLINE"]]
	told["yards"] = [int(game.total[0]["pass"]) + int(game.total[0]["run"]), int(game.total[1]["pass"]) + int(game.total[1]["run"])]
	told["next"] = [game.side, game.spot, game.down, game.need]
	ready.append(told)


func _come_down(play: GridPlay, kick: GridKick) -> void:
	play.go_on(AFTER if play.flag.is_empty() else GridPlay.SIGNALS_AT + GridSignals.LONG + 0.3)
	if kick:
		kick.go_on(AFTER)


## What the men of this play have done so far, for the lower third: man -> [[value, word]...].
func _sums(end: Dictionary, foot: Man = null) -> Dictionary:
	var made := {}
	if foot:
		var was: Dictionary = begins.get(foot, {})
		made[foot] = [["%d/%d" % [int(foot.raw.get("fgm", 0)) - int(was.get("fgm", 0)), int(foot.raw.get("fga", 0)) - int(was.get("fga", 0))], "FG"], [str(int(foot.raw.get("xpm", 0)) - int(was.get("xpm", 0))), "XP"], [str(int(foot.raw.get("long", 0))), "LONG"]]
	for who: String in ["thrower", "carrier", "target", "tackler", "thief"]:
		var man: Man = end.get(who)
		if man == null:
			continue
		var was: Dictionary = begins.get(man, {})
		var did := func(what: String) -> int: return int(man.raw.get(what, 0)) - int(was.get(what, 0))
		match who:
			"thrower": made[man] = [["%d/%d" % [did.call("cmp"), did.call("att")], "CMP/ATT"], [str(did.call("yds")), "YDS"], [str(did.call("td")), "TD"]]
			"carrier": made[man] = [[str(did.call("car")), "CAR"], [str(did.call("ryds")), "YDS"], [str(did.call("rtd")), "TD"]]
			"target": made[man] = [[str(did.call("rec")), "REC"], [str(did.call("cyds")), "YDS"], [str(did.call("ctd")), "TD"]]
			_: made[man] = [[str(did.call("tkl")), "TKL"], [str(did.call("sack")), "SACKS"], [str(did.call("dint")), "INT"]]
	return made


## The books of every man before the game.
var begins := {}


## How well the play goes for offense and defense, in points of their ratings, so that the bodies come near what the odds say.
static func lean(now: Dictionary, odds: Dictionary) -> Vector2:
	var gain: int = odds["gain"]
	match odds["how"]:
		"run":
			var off := gain - 4.0
			return Vector2(clampf(off * 1.6, -14, 16), clampf(-off * 1.6, -16, 14))
		"sack": return Vector2(-24, 22)
		"stolen": return Vector2(-16, 20)
		"missed": return Vector2(-10, 10)
	var far: float = gain - {"quick": 6.0, "middle": 12.0, "deep": 24.0, "screen": 5.0, "action": 14.0}[now["card"]["kind"]]
	return Vector2(clampf(far * 0.8, -8, 14), clampf(-far * 0.8, -14, 8)) + Vector2(4, 0)


## How far an ending is from what the odds say, in yards.
static func off_by(end: Dictionary, odds: Dictionary) -> float:
	var off := absf(float(end["gain"]) - float(odds["gain"]))
	if end["how"] == "stolen" and odds["how"] == "stolen":
		# Where he is brought down afterwards is his own affair.
		return minf(off * 0.1, 6.0)
	if off > 12.0:
		off = 12.0 + (off - 12.0) * 0.4
	if end["how"] != odds["how"]:
		off += 9.0 if "stolen" in [end["how"], odds["how"]] else 5.0
	if end["lost"] != odds["lost"]:
		off += 12.0
	return off


## The next one to show, or nothing while it isn't ready.
func take() -> Dictionary:
	if ready.is_empty() or ready[0].has("thread") and ready[0]["thread"].is_alive():
		return {}
	var told: Dictionary = ready.pop_front()
	if told.has("thread"):
		told["thread"].wait_to_finish()
		told.erase("thread")
	return told


## Nobody watches any more: the rest is played by the odds.
func finish() -> void:
	_stop = true
	for one in _threads:
		one.wait_to_finish()
	if busy():
		_threads.clear()
		_tries.clear()
		# A touchdown that waited for its kick stays one.
		_settle(_held.get("end", _odds), null)
		_held = {}
	while not game.over:
		game.step()
	for told in ready:
		if told.has("thread"):
			told["thread"].wait_to_finish()
	ready.clear()
