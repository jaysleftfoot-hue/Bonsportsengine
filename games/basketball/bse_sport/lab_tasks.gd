class_name LabTasks
extends RefCounted
## The trials in which somebody does the same thing many times over: a jump shot from one spot, a pass to a man on the move,
## and a jump straight up. The shot, the pass, the catch, the jump and the ball are those of LiveGame and LiveMind. This only
## puts the men in their places, tells them when, and reads off what came of it.

const STEP := LiveGame.STEP
const SETTLES := 0.6
## A try that takes longer than this has come to nothing, in seconds.
const LASTS := 6.0
const STARTS := 100.0
## In metres out from the hoop and across.
const SHOT_FROM := Vector2(7.2, 0.0)
const PASS_FROM := Vector2(8.0, -4.5)
const PASS_TO := Vector2(6.5, 2.0)
const RUNS_BY := Vector2(-3.0, 2.0)

var game: LabGame
var series: BseSeries
## This try.
var him: LiveMan
var other: LiveMan
var began := 0.0
var asked := -1.0
var sent := -1.0
var found := {}
var _waits := true


func _init(of: LabGame, its_series: BseSeries) -> void:
	game = of
	series = its_series
	clear()


## Nobody is there for one step, so that a view sees them start somewhere new instead of sliding there.
func clear() -> void:
	game.men.clear()
	game.holder = null
	_waits = true


func place() -> void:
	_waits = false
	# Every try begins at the same moment with the same dice, so that nothing depends on what was tried before.
	game.rng.seed = series.dice()
	game.time = STARTS
	game.phase = LiveGame.Phase.DEAD
	game.holder = null
	game.passer = null
	game.dribbling = false
	game.bouncing = false
	game.flight = {}
	game.attack = 0
	began = game.time
	asked = -1.0
	sent = -1.0
	found = {}
	him = game.fresh(series.athletes[series.turn()].id)
	other = game.fresh(series.helpers[0]) if not series.helpers.is_empty() else null
	match series.task:
		"shot":
			_stand(him, game.spot(0, SHOT_FROM.x, SHOT_FROM.y), game.hoop(0))
			_give_ball(him)
		"pass":
			_stand(him, game.spot(0, PASS_FROM.x, PASS_FROM.y), game.spot(0, PASS_TO.x, PASS_TO.y))
			_stand(other, game.spot(0, PASS_TO.x, PASS_TO.y), him.at)
			_give_ball(him)
		"jump":
			_stand(him, game.spot(0, 2.0, 0.0), game.hoop(0))
			game.ball.at = Vector3(0, BallFlight.R, -LiveGame.HALF_WIDE + 0.6)
			game.ball.speed = Vector3.ZERO


## What the camera has to show besides the men.
func sights() -> Array[Vector2]:
	var all: Array[Vector2] = []
	if series.task != "pass":
		all.append(game.hoop(0))
	return all


func _stand(man: LiveMan, at: Vector2, looks_at: Vector2) -> void:
	game.settle(man, at, (looks_at - at).normalized())
	game.men.append(man)


func _give_ball(man: LiveMan) -> void:
	game.ball.at = man.from_him(0.36, 0.0, man.tall * 0.6)
	game.ball.speed = Vector3.ZERO
	game.ball.spin = Vector3.ZERO
	game.take(man)


func step() -> void:
	game.time += STEP
	if _waits and series.is_over():
		return
	if _waits:
		place()
		return
	match series.task:
		"shot":
			_shot_step()
		"pass":
			_pass_step()
		"jump":
			_jump_step()
	if game.time > began + LASTS and not _waits:
		_over({"done": 0.0})


func _over(numbers: Dictionary) -> void:
	series.keep(numbers)
	clear()


## What a step of the game does with the men and the ball, without anybody thinking.
func _bodies() -> void:
	for man in game.men:
		game._act(man)
	for man in game.men:
		if man.called > game.time and man != game.holder:
			man.turn_to(game.ball.at)
			if man.act == LiveMan.Do.NOTHING and man.goes[0] == null and man.want.length() < 2.5:
				game.mind.ready_hands(man)
		man.move(STEP, false)
		man.watch(game.ball.at, STEP)
	game._bodies_meet()
	game._move_ball()


# --- A shot ---

func _shot_step() -> void:
	if sent < 0.0:
		him.want = Vector2.ZERO
		him.look = game.hoop(0) - him.at
		if asked < 0.0 and game.time > began + SETTLES:
			asked = game.time
			game.mind._try_shot(him, 0.0)
	_bodies()
	if sent < 0.0:
		if game.flight.get("kind", "") == "shot":
			sent = game.time
			# He lets go before the ball moves on in the same step, so where it left him is a step back.
			var speed := game.ball.speed + Vector3(0, BallFlight.PULL * STEP, 0)
			var from := game.ball.at - (speed + game.ball.speed) * 0.5 * STEP
			found = {"done": 1.0, "release": sent - asked, "speed": speed.length(), "from": from.y, "goal": 0.0}
			found.merge(_comes_down(from, speed))
		return
	if game.ball.through >= 0:
		found["goal"] = 1.0
		_over(found)
	elif "floor" in game.ball.touched or game.time > sent + 4.0:
		_over(found)


## Where this throw comes down through the height of the rim if it touches nothing: how far past the middle of it, and how
## far to the side, in metres.
func _comes_down(from: Vector3, speed: Vector3) -> Dictionary:
	var up := speed.y * speed.y - 2.0 * BallFlight.PULL * (Basket.HEIGHT - from.y)
	if up < 0.0:
		return {}
	var time := (speed.y + sqrt(up)) / BallFlight.PULL
	var there := Vector2(from.x + speed.x * time, from.z + speed.z * time) - game.hoop(0)
	var line := (game.hoop(0) - Vector2(from.x, from.z)).normalized()
	return {"long": there.dot(line), "aside": there.dot(line.orthogonal())}


# --- A pass ---

func _pass_step() -> void:
	if sent < 0.0:
		him.want = Vector2.ZERO
		him.look = other.at - him.at
		other.goal = game.spot(0, PASS_TO.x + RUNS_BY.x, PASS_TO.y + RUNS_BY.y)
		other.job = "cut"
		other.turn_to(game.ball.at)
		if asked >= 0.0:
			other.head_for(other.goal, 0.7, false)
		elif game.time > began + SETTLES:
			asked = game.time
			game.mind._give(him, other)
	elif game.flight.get("kind", "") == "pass":
		# He goes for it as he would in a game.
		game.mind._on_pass(other)
	else:
		game.mind.hands_out(other)
	# Only a ball in play can be dropped.
	game.phase = LiveGame.Phase.LIVE
	_bodies()
	game.phase = LiveGame.Phase.DEAD
	if sent < 0.0:
		if game.flight.get("kind", "") == "pass":
			sent = game.time
			var speed := game.ball.speed + Vector3(0, BallFlight.PULL * STEP, 0)
			var from := game.ball.at - (speed + game.ball.speed) * 0.5 * STEP
			var takes: float = float(game.flight["lands"]) - sent
			# How far beside the place he meant it for it comes by.
			var gap: Vector2 = (game.flight["where"] as Vector2) - Vector2(from.x, from.z)
			var line := Vector2(speed.x, speed.z).normalized()
			found = {"done": 1.0, "release": sent - asked, "speed": speed.length(), "takes": takes, "off": absf(gap.cross(line)), "there": 0.0}
		return
	if game.holder == other:
		found["there"] = 1.0
		_over(found)
	elif game.time > sent + 2.0 or "floor" in game.ball.touched:
		_over(found)


# --- A jump ---

func _jump_step() -> void:
	him.want = Vector2.ZERO
	if asked < 0.0:
		if game.time > began + SETTLES:
			asked = game.time
			him.jump()
			found = {"done": 1.0, "high": 0.0, "top": 0.0, "air": 0.0}
	else:
		for i in 2:
			him.goes[i] = him.from_him(0.1, 0.2 if i == 1 else -0.2, him.tall * 2.0)
	_bodies()
	if asked < 0.0:
		return
	found["high"] = maxf(found["high"], him.high)
	found["top"] = maxf(found["top"], maxf(him.hands[0].y, him.hands[1].y))
	if him.is_up():
		found["air"] += STEP
	else:
		found["over"] = float(found["top"] > Basket.HEIGHT)
		_over(found)
