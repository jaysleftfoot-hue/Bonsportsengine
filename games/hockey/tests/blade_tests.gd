extends "res://tests/test_base.gd"
## The puck and the blade it is on, as they are drawn: a puck that is passed or shot leaves off the side of the blade that
## faces where it goes, and never goes through the blade to get there. Watches real play.
##   godot --headless --fixed-fps 60 --path . --script res://tests/blade_tests.gd [-- seed]

## How many it watches, and how long after it is let go it minds the blade, in seconds.
const ENOUGH := 45
const MINDS := 0.25
## Half a blade, and how high it has to be to be over a puck and not in it.
const HALF_BLADE := 0.17
const OVER := 0.03

var _view: LiveMatch3D
## What was sent off which side: how many, how many through the blade, and how many off the wrong side of it.
var _sent := {"pass": [0, 0, 0], "shoot": [0, 0, 0]}
var _backhands := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var league := _new_league(1)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(args[0]) if not args.is_empty() else 60
	_view = LiveMatch3D.new()
	_view.is_test = true
	_view.setup(league.teams[10], league.teams[11], league.rules, rng)
	root.add_child(_view)
	await process_frame
	_view._speed = 1
	var live := _view.sim.live
	var had: LiveGame.Man
	var doing := ""
	var before: Array = []
	var watch := {}
	var sent := 0
	var aimed := Vector2.ZERO
	for i in 60 * 420:
		await process_frame
		var man := live.owner
		var sum: int = live.stats["passes"][0] + live.stats["passes"][1] + live.stats["attempts"][0] + live.stats["attempts"][1]
		var was_sent := sum > sent
		sent = sum
		if had and man == null and was_sent and doing in _sent and live.phase == LiveGame.Phase.PLAY and had.role != "G":
			var figure: SkaterFigure = _view._figures[had.player.id]
			watch = {"figure": figure, "man": had, "left": MINDS, "what": doing, "through": false, "side": 0.0, "way": aimed}
			for one: Array in before:
				_look(watch, one)
		if not watch.is_empty():
			_look(watch, _lies(watch["figure"]))
			if watch["side"] == 0.0:
				var figure: SkaterFigure = watch["figure"]
				var faces := figure.forehand().dot(watch["way"]) * (-1.0 if figure._footing.back > 0.5 else 1.0)
				watch["side"] = faces if faces != 0.0 else 0.001
				_backhands += 1 if figure._footing.back > 0.5 else 0
			watch["left"] -= _view.get_process_delta_time()
			if watch["left"] <= 0.0 or (man and man != watch["man"]):
				var tally: Array = _sent[watch["what"]]
				tally[0] += 1
				tally[1] += 1 if watch["through"] else 0
				tally[2] += 1 if float(watch["side"]) < -0.35 else 0
				watch = {}
		had = man
		if man:
			doing = man.doing
			aimed = _view.sim.sends_to()
			before.append(_lies(_view._figures[man.player.id]))
			if before.size() > 6:
				before.pop_front()
		else:
			before.clear()
		if _sent["pass"][0] + _sent["shoot"][0] >= ENOUGH and _sent["shoot"][0] >= 4:
			break
	var all: int = _sent["pass"][0] + _sent["shoot"][0]
	_check(all >= ENOUGH and _backhands > 0, "enough passes and shots to go by (%d passes, %d shots, %d of them off the backhand)" % [_sent["pass"][0], _sent["shoot"][0], _backhands])
	_check(_sent["pass"][1] + _sent["shoot"][1] <= all * 0.03, "the puck doesn't go through the blade (%d passes and %d shots did)" % [_sent["pass"][1], _sent["shoot"][1]])
	_check(_sent["pass"][2] + _sent["shoot"][2] <= all * 0.03, "it leaves off the side that faces where it goes (%d passes and %d shots didn't)" % [_sent["pass"][2], _sent["shoot"][2]])
	_finish()


## Where the drawn puck is from the middle of a drawn blade: out from its forehand and along it, how high both are, and whether
## he is hopping it over the puck to the other side.
func _lies(figure: SkaterFigure) -> Array:
	var foot := figure._footing
	var out := figure.forehand()
	var off := _view._puck.position - figure._skeleton.global_transform * foot.middle
	var flat := Vector2(off.x, off.z)
	return [flat.dot(out), flat.dot(out.orthogonal()), _view._puck.position.y, foot.blade_low, foot.back > 0.02 and foot.back < 0.98]


func _look(watch: Dictionary, now: Array) -> void:
	if watch.has("last"):
		var was: Array = watch["last"]
		var crossed: float = absf(was[0]) + absf(now[0])
		if signf(was[0]) != signf(now[0]) and crossed > 0.03 and now[2] < 0.15 and maxf(now[3], was[3]) < OVER and not now[4] and not was[4]:
			if absf(lerpf(was[1], now[1], absf(was[0]) / crossed)) < HALF_BLADE:
				watch["through"] = true
	watch["last"] = now
