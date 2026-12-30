class_name LabTasks
extends RefCounted
## The trials in which somebody does something with the puck or to somebody else, many times over: a shot from one spot, a
## pass to a man who skates by, and a check on the man with the puck. The shot, the pass, the check, the fall and everything
## that moves are those of LiveGame. This only puts the men in their places, tells them when, and reads off what came of it.

const STEP := LiveGame.STEP
## Before he is told to, so that the puck lies still on his blade, in seconds.
const SETTLES := 0.6
## A try that takes longer than this has come to nothing, in seconds.
const LASTS := 5.0
const STARTS := 100.0
## From where he shoots, in metres from the middle of the goal line, and where the goalie who isn't there would stand. That
## leaves him one side to shoot at, and nobody stops the puck on its way.
const SHOT_FROM := Vector2(-10.0, 2.0)
const LEAVES_OPEN := Vector2(-1.2, 0.35)
const PASS_FROM := Vector2(-6.0, -5.0)
const PASS_TO := Vector2(7.0, -7.0)
const SKATES_BY := 5.0
## The check: how far apart they begin, how fast the one comes and the other glides, and how far beside the middle of him
## the first one's line can be, in metres and metres a second.
const COMES_FROM := 5.0
const COMES := 6.5
const GLIDES := 1.5
const BESIDE := 0.25

var game: LabGame
var series: BseSeries
## This try.
var him: LiveGame.Man
var other: LiveGame.Man
var began := 0.0
var asked := -1.0
var sent := -1.0
var found := {}
var _track := Vector2.ZERO
var _seen := 0
var _waits := true


func _init(of: LabGame, its_series: BseSeries) -> void:
	game = of
	series = its_series
	clear()


## Nobody is there for one step, so that a view sees them start somewhere new instead of sliding there.
func clear() -> void:
	game.men.clear()
	for side in game.sides:
		side.on.clear()
	_waits = true


func place() -> void:
	_waits = false
	him = game.fresh(series.athletes[series.turn()].id)
	other = game.fresh(series.helpers[0]) if not series.helpers.is_empty() else null
	# Every try begins at the same moment with the same dice, so that nothing depends on what was tried before.
	game._rng.seed = series.dice()
	game.clock = STARTS
	game.sticks = LiveSticks.new()
	game.phase = LiveGame.Phase.PLAY
	game.owner = null
	game._shot = {}
	game._passer = null
	game._target = null
	game._last = null
	game._stripped_by = null
	game._free_for = 0.0
	began = game.clock
	asked = -1.0
	sent = -1.0
	found = {}
	_seen = game.events.size()
	match series.task:
		"shot":
			var net := game.net_of(1)
			_stand(him, net + SHOT_FROM, -SHOT_FROM, 0.0)
			game.sides[1].goalie.pos = net + LEAVES_OPEN
			_give_puck(him)
		"pass":
			_stand(him, PASS_FROM, PASS_TO - PASS_FROM, 0.0)
			_stand(other, PASS_TO, Vector2(0, 1), SKATES_BY)
			_give_puck(him)
		"check":
			# He comes from in front, a little to one side.
			var luck := RandomNumberGenerator.new()
			luck.seed = series.dice()
			_stand(him, Vector2.ZERO, Vector2(1, 0), GLIDES)
			_stand(other, Vector2(COMES_FROM, luck.randf_range(-BESIDE, BESIDE)), Vector2(-1, 0), COMES)
			_track = other.vel
			_give_puck(him)


## What the camera has to show besides the men.
func sights() -> Array[Vector2]:
	var all: Array[Vector2] = []
	if series.task == "shot":
		all.append(game.net_of(1))
	return all


func _stand(man: LiveGame.Man, spot: Vector2, way: Vector2, pace: float) -> void:
	game.settle(man, spot, way.normalized(), pace)
	game.men.append(man)
	game.sides[man.side].on.append(man)


func _give_puck(man: LiveGame.Man) -> void:
	game.puck.launch(Vector3(man.stick.x, 0, man.stick.y), Vector3(man.vel.x, 0, man.vel.y))
	game.puck.begin()
	game._take(man)


func step() -> void:
	game.clock += STEP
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
		"check":
			_check_step()
	if game.clock > began + LASTS and not _waits:
		_over({"done": 0.0})


func _over(numbers: Dictionary) -> void:
	series.keep(numbers)
	clear()


func _bodies() -> void:
	game._move_men()
	game._move_sticks()
	game.sticks.step(game)


# --- A shot ---

func _shot_step() -> void:
	var net := game.net_of(1)
	him.want = Vector2.ZERO
	him.look = net - him.pos
	if sent < 0.0:
		if asked < 0.0 and game.owner == him and game.clock > began + SETTLES:
			asked = game.clock
			game._set_to(him, "shoot", null, 0.0)
			# The same kind of shot from everybody, taken as soon as his release lets him.
			him.back_move = false
			him.once = false
			him.kind = "wrist"
			him.lead = clampf(float(ShotChoice.TAKES["wrist"]) - (him.player.rating("quick_release") - 70.0) * ShotChoice.RELEASE, 0.18, 0.5) * him.body.swing
			him.do_at = him.swing_at + him.lead
		if him.doing != "":
			game._carry(him)
			him.want = Vector2.ZERO
			if not game._shot.is_empty():
				sent = game.clock
				found = {"done": 1.0, "release": sent - asked, "speed": game.puck.vel.length()}
	_bodies()
	if sent < 0.0:
		game._move_puck()
		OneHand.update(him, game.clock)
		return
	# Nobody is in its way, so only the puck itself moves.
	game.puck.begin()
	game.puck.may_score = true
	game.puck.run(PuckMotion.PARTS)
	var trail := game.puck.trail
	for i in range(1, trail.size()):
		if trail[i - 1].x < net.x and trail[i].x >= net.x:
			var there := trail[i - 1].lerp(trail[i], inverse_lerp(trail[i - 1].x, trail[i].x, net.x))
			found["across"] = there.z
			found["height"] = there.y
			found["goal"] = float(game.puck.in_net)
			_over(found)
			return
	if game.puck.strikes.any(func(strike: Dictionary) -> bool: return strike["what"] == "post"):
		found["goal"] = 0.0
		_over(found)


# --- A pass ---

func _pass_step() -> void:
	him.want = Vector2.ZERO
	him.look = other.pos - him.pos
	other.want = Vector2(0, SKATES_BY)
	other.look = other.want
	if sent < 0.0:
		if asked < 0.0 and game.owner == him and game.clock > began + SETTLES:
			asked = game.clock
			game._set_to(him, "pass", other, 0.3)
			him.back_move = false
		if him.doing != "":
			game._carry(him)
			him.want = Vector2.ZERO
			if game._passer == him:
				sent = game.clock
				var speed := game.puck_speed()
				# How near the puck comes to where he would have his blade if both just went on like this.
				var gap := game._blade(other) - game.puck_at()
				var over := other.vel - speed
				var when := maxf(-gap.dot(over) / over.length_squared(), 0.0)
				found = {"done": 1.0, "release": sent - asked, "speed": speed.length(), "off": (gap + over * when).length(), "takes": when, "there": 0.0}
	elif game.owner == null and game._target == other:
		# He goes for it as he would in a game.
		game._chase(other)
	_bodies()
	game._move_puck()
	for man in game.men:
		OneHand.update(man, game.clock)
	if sent < 0.0:
		return
	if game.owner == other:
		found["there"] = 1.0
		_over(found)
	elif game.owner != null or game._target == null or game.clock > sent + 2.5:
		_over(found)


# --- A check, and the fall after it ---

func _check_step() -> void:
	him.want = Vector2(GLIDES, 0) if sent < 0.0 else Vector2.ZERO
	him.look = Vector2(1, 0)
	if sent < 0.0:
		# He comes on until he has hit him, and means to. The other doesn't see him: that is another rating's business.
		other.vel = _track
		other.want = _track
		other.look = _track
		other.commits = true
		other.commits_until = game.clock + 1.0
		other.poke_at = game.clock + 1.0
		him.checker = other
		him.checker_at = game.clock
		him.sees_check = false
	else:
		other.want = Vector2.ZERO
		other.look = other.facing
	_bodies()
	game._move_puck()
	if sent < 0.0:
		game._check()
		for event in game.events.slice(_seen):
			if event["what"] == "hit":
				sent = game.clock
				found = {"done": 1.0, "force": event["force"], "contact": event["contact"], "falls": float(him.down > 0.0), "staggers": him.stagger, "thrown": (him.vel - him.vel_in).length(), "x": him.pos.x, "z": him.pos.y}
				if him.down > 0.0:
					found["down"] = him.down
		return
	if him.down <= 0.0 and game.clock > sent + 0.5:
		if found["falls"] > 0.0:
			found["slides"] = Vector2(found["x"], found["z"]).distance_to(him.pos)
		found["up_after"] = game.clock - sent
		_over(found)
