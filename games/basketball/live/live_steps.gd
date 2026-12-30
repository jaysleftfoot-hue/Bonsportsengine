class_name LiveSteps
extends RefCounted
## The two feet of a man who has the ball or is about to get it: where they are, which one is his pivot and what he may still do
## with them. The engine keeps this itself, so that a travel is a travel whether anybody watches or not, and LiveFigure puts the
## shoes exactly here.
## The college rule: the first foot on the floor with the ball in his hands is the pivot, either one if both come down together.
## It may come up for a pass or a shot but not down again before the ball is gone, and not up before a dribble.

class Foot:
	var at := Vector2.ZERO
	var from := Vector2.ZERO
	var yaw := 0.0
	var from_yaw := 0.0
	var is_down := true
	## In the air: how far it is, from 0 to 1, and how long the whole way takes.
	var share := 0.0
	var takes := 0.24


## How far his hips get from a foot that stays where it is, for a man of 1.95 m, and how hard legs can stop him over it.
const REACH := 0.62
const BRAKES := 9.5
const HARDEST := 17.0
## A foot is on the floor this long before he jumps off it.
const PUSHES := 0.14
## Mistakes: how often somebody average makes one, for each kind of footwork.
const SLIPS := {"dribble": 0.0019, "stop": 0.007, "gather": 0.018, "stands": 0.0025}

var game: LiveGame
var man: LiveMan
var feet: Array[Foot] = [Foot.new(), Foot.new()]
## The engine keeps his feet now.
var on := false
## The way his hips point, and how far he is in a double step (it starts as the left foot lands).
var hips := 0.0
var phase := 0.0

## The rule counts now: he has the ball and isn't dribbling.
var holds := false
## The pivot, 0 for the left foot, or -1 while there is none. either: both feet are down and he may choose.
var pivot := -1
var either := false
var lifted := false
## How often a foot came down since he has the ball.
var steps := 0
var held := 0.0
## The mistake he is about to make, or nothing.
var slip := ""
## The foot he jumps off for a layup, -1 for both, and when that is.
var jumps_off := 0

var _was_up := false
var _gait := false
var _floats := 0.0
var _settled := false
var _stand := 0.5
var _rolled := false
var _came_up := 0.0


func _init(of_game: LiveGame, of_man: LiveMan) -> void:
	game = of_game
	man = of_man


func _reach() -> float:
	return REACH * man.tall / 1.95


static func yaw_of(way: Vector2) -> float:
	return atan2(way.x, way.y)


## The place beside him where a foot belongs.
func _home(foot: int, wide: float, ahead := 0.0) -> Vector2:
	var forward := Vector2(sin(hips), cos(hips))
	var left := Vector2(forward.y, -forward.x)
	return man.at + left * wide * (1.0 if foot == 0 else -1.0) + forward * ahead


## The engine starts to keep his feet. Nobody knows yet where they were, so they are where they belong.
func start() -> void:
	on = true
	hips = _hips_to()
	holds = false
	_gait = false
	_floats = 0.0
	_was_up = man.is_up()
	for i in 2:
		feet[i].at = _home(i, 0.15)
		feet[i].yaw = hips
		feet[i].is_down = not _was_up


func stop() -> void:
	on = false
	holds = false


## The rule counts from the catch or the pick-up until the ball has left his hands: on a dribble that is the first push.
func _has_it() -> bool:
	return game.holder == man and game.phase == LiveGame.Phase.LIVE and man != game.inbound and not (game.dribbling and (game.bouncing or game.dribbles > 0))


func _hips_to() -> float:
	var to := yaw_of(man.face)
	var fast := man.speed.length()
	if fast > 1.6:
		var off := angle_difference(to, yaw_of(man.speed))
		if absf(off) < 2.0:
			to += clampf(off, -1.05, 1.05) * smoothstep(1.6, 3.6, fast)
	return to


## He is on his way somewhere, one step after the other, and not standing.
func walks() -> bool:
	return _gait


# --- What his feet let him do ---

## Before he moves: nobody runs away from a foot that has to stay. The legs brake him over it.
func guide() -> void:
	if not holds or not _has_it() or man.is_up() or (_finishes() and man.plan.get("running", true)):
		return
	var rests := pivot
	if rests >= 0 and lifted and not feet[rests].is_down:
		# He has only the other foot left to stop on.
		rests = 1 - rests
	if rests < 0 or not feet[rests].is_down:
		if feet[0].is_down or feet[1].is_down:
			return
		# Both feet in the air for a moment: he can't push.
		man.want = man.speed
		return
	var off := man.at - feet[rests].at
	var far := off.length()
	if man.speed.length() < 1.0 and man.act == LiveMan.Do.NOTHING and not game.dribbling and feet[1 - rests].is_down:
		# He turns about the pivot: his body goes round it and not the foot under him.
		var over := feet[rests].at + (man.at - _home(rests, 0.17))
		var gap := over - man.at
		if gap.length() > 0.18:
			man.want = (gap * 3.0).limit_length(0.8)
	if far < 0.05:
		return
	var out := off / far
	var most := sqrt(2.0 * BRAKES * maxf(_reach() - far, 0.0))
	var goes := man.want.dot(out)
	if goes > most:
		man.want -= out * (goes - most)
	var fast := man.speed.dot(out)
	if fast > most:
		man.speed -= out * minf(fast - most, HARDEST * LiveGame.STEP)


func _finishes() -> bool:
	return man.act in [LiveMan.Do.LAYUP, LiveMan.Do.DUNK]


## Whether he may still start a dribble: not once the pivot has come up.
func may_start() -> bool:
	return not holds or (not lifted and (feet[0].is_down or feet[1].is_down))


## Whether he can still take the steps of a layup: from a dribble, or when he has just caught the ball on the run.
func may_go() -> bool:
	return not holds or (not lifted and steps == 0 and feet[0].is_down != feet[1].is_down)


# --- Every step ---

func step() -> void:
	var had := holds
	holds = _has_it()
	hips = lerp_angle(hips, _hips_to(), 0.42)
	if holds and not had:
		_begin()
	elif had and not holds:
		_gait = false
	if man.is_up():
		_was_up = true
		_gait = false
		if holds and pivot >= 0:
			lifted = true
		for foot in feet:
			foot.is_down = false
			foot.share = 0.0
		for i in 2:
			feet[i].at = _home(i, 0.15)
			feet[i].yaw = hips
		return
	if _was_up:
		# Down on both feet.
		_was_up = false
		for i in 2:
			feet[i].at = _home(i, 0.17)
			feet[i].yaw = hips
			feet[i].is_down = true
		if holds:
			if steps > 0 or pivot >= 0 or either:
				_travels("comes down with the ball")
				return
			steps = 1
			either = true
		return
	if holds:
		held += LiveGame.STEP
		_with_ball()
		return
	var fast := man.speed.length()
	if _floats_in(fast):
		return
	var across := absf(man.speed.dot(Vector2(-man.face.y, man.face.x))) / maxf(fast, 0.1)
	if fast < 0.45 or (game.holder == man and game.dribbling and fast < lerpf(1.1, 1.9, across)):
		_gait = false
		_shuffle()
	else:
		_run(fast)


## Lifts a foot. It takes so long to its next place.
func _lift(i: int, takes: float) -> void:
	var foot := feet[i]
	foot.is_down = false
	foot.from = foot.at
	foot.from_yaw = foot.yaw
	foot.share = 0.0
	foot.takes = takes


## Moves a foot in the air on. True as it comes down.
func _swing(i: int, to: Vector2, yaw: float) -> bool:
	var foot := feet[i]
	foot.share = minf(foot.share + LiveGame.STEP / maxf(foot.takes, 0.03), 1.0)
	var u := foot.share
	foot.at = foot.from.lerp(to, u * u * (3.0 - 2.0 * u))
	foot.yaw = lerp_angle(foot.from_yaw, yaw, minf(u * 1.3, 1.0))
	if u >= 1.0:
		foot.is_down = true
		return true
	return false


# --- Without the rule: on a dribble, or on his way to the ball ---

## Steps a second, how much of one a foot is down and how far ahead it lands. The numbers are those of the recordings (LiveMotion).
func _pace(fast: float) -> float:
	var runs := smoothstep(1.7, 3.5, fast)
	_stand = lerpf(0.53, 0.35, runs)
	return lerpf(0.96 * clampf(sqrt(fast / 1.3), 0.65, 1.45), 1.58 * clampf(sqrt(fast / 3.9), 0.65, 1.45), runs) / sqrt(man.tall / 1.95)


func _run(fast: float) -> void:
	var pace := _pace(fast)
	var reach := _reach()
	_stand = minf(_stand, reach * 1.5 * pace / fast)
	if not _gait:
		_gait = true
		if feet[0].is_down == feet[1].is_down:
			# The foot that is further behind goes first.
			var behind := 0 if feet[0].at.dot(man.speed) < feet[1].at.dot(man.speed) else 1
			phase = fposmod(_stand * 0.97 + 0.5 * behind, 1.0)
		else:
			var i := 0 if not feet[0].is_down else 1
			phase = fposmod(_stand + feet[i].share * (1.0 - _stand) + 0.5 * i, 1.0)
	phase = fposmod(phase + pace * LiveGame.STEP, 1.0)
	var wide := 0.10 + 0.06 * man.low
	for i in 2:
		var foot := feet[i]
		var q := fposmod(phase - 0.5 * i, 1.0)
		if q < _stand:
			foot.is_down = true
			var gap := foot.at - _home(i, wide)
			if gap.length() > reach + 0.06:
				foot.at = _home(i, wide) + gap.limit_length(reach + 0.06)
			continue
		if foot.is_down:
			_lift(i, (1.0 - _stand) / pace)
		foot.share = (q - _stand) / (1.0 - _stand)
		foot.takes = (1.0 - _stand) / pace
		var u := foot.share
		var left := (1.0 - u) * foot.takes
		var to := _home(i, wide) + man.speed * (left + _stand / pace * lerpf(0.38, 0.22, smoothstep(1.7, 3.5, fast)))
		foot.at = foot.from.lerp(to, u * u * (3.0 - 2.0 * u))
		foot.at = _home(i, wide) + (foot.at - _home(i, wide)).limit_length(reach + 0.10)
		foot.yaw = lerp_angle(foot.from_yaw, hips, minf(u * 1.4, 1.0))


## Standing with a dribble or without the ball: a foot only moves when it is no longer where it belongs, one at a time.
func _shuffle() -> void:
	var dribbles := game.holder == man and game.dribbling
	for i in 2:
		var foot := feet[i]
		var home := _home(i, lerpf(0.13, 0.27, man.low))
		var takes := 0.24
		if dribbles:
			var front := i != game.handle.from_hand
			var out := 0.21 + 0.06 * man.low
			var ahead := 0.13 if front else -0.13
			match man.trick:
				LiveDribble.Move.BETWEEN:
					out = 0.18
					ahead = 0.36 if front else -0.32
				LiveDribble.Move.CROSS:
					out = 0.31
					ahead = 0.05 if front else -0.05
				LiveDribble.Move.BEHIND:
					out = 0.26
					ahead = 0.02
			home = _home(i, out, ahead) + man.speed * 0.10
			takes = 0.155
		var yaw := hips + (0.17 if i == 0 else -0.17) * (1.0 + man.low)
		if foot.is_down:
			var other := feet[1 - i]
			var off := foot.at.distance_to(home) > 0.13 or absf(angle_difference(foot.yaw, yaw)) > 0.55
			if not off or not (other.is_down or (dribbles and other.share > 0.55)):
				continue
			_lift(i, takes)
		foot.takes = takes
		_swing(i, home, yaw)


## He hops into the catch: with the ball a tenth of a second away no foot comes down before he has it, so that he has both
## steps left to stop with.
func _floats_in(fast: float) -> bool:
	var gap := game.ball.at - (man.hands[0] + man.hands[1]) / 2.0
	if game.holder != null or fast < 1.2 or man.goes[0] == null or gap.length() > 1.6:
		_floats = 0.0
		return false
	if _floats > 0.28:
		# It went by: he runs on.
		return false
	var closing := -(game.ball.speed - Vector3(man.speed.x, 0, man.speed.y)).dot(gap.normalized())
	if _floats == 0.0 and (closing < 1.0 or (gap.length() - 0.15) / closing > 0.09):
		return false
	_floats += LiveGame.STEP
	_gait = false
	for i in 2:
		if feet[i].is_down:
			_lift(i, 0.26)
		var foot := feet[i]
		foot.share = minf(foot.share + LiveGame.STEP / foot.takes, 0.80)
		var to := _home(i, 0.15) + man.speed * 0.12
		foot.at = foot.at.lerp(to, 0.35)
		foot.yaw = lerp_angle(foot.yaw, hips, 0.3)
	return true


# --- With the ball in his hands ---

func _begin() -> void:
	held = 0.0
	steps = 0
	pivot = -1
	either = false
	lifted = false
	slip = ""
	_settled = false
	_rolled = false
	_floats = 0.0
	if man.is_up() or _was_up:
		return
	var fast := man.speed.length()
	var down := [feet[0].is_down, feet[1].is_down]
	if down[0] and down[1]:
		either = true
	elif down[0] or down[1]:
		pivot = 0 if down[0] else 1
		_time(1 - pivot, _left(1 - pivot))
	elif not _finishes():
		# Slowly he comes down on both feet at once, on the run one after the other.
		var first := 0 if feet[0].share > feet[1].share or (feet[0].share == feet[1].share and man.ball_hand == 0) else 1
		var soon := clampf(_left(first), 0.04, 0.10)
		_time(first, soon)
		_time(1 - first, soon if fast < 2.2 else soon + 0.20)
	if fast > 2.0 and not _finishes() and _slips("stop"):
		slip = "stop"


func _left(i: int) -> float:
	return (1.0 - feet[i].share) * feet[i].takes


## The foot in the air comes down after this time, from where it is now.
func _time(i: int, soon: float) -> void:
	feet[i].from = feet[i].at
	feet[i].from_yaw = feet[i].yaw
	feet[i].share = 0.0
	feet[i].takes = maxf(soon, LiveGame.STEP)


## Rolls the dice once for a piece of footwork: hands, head, legs and a man in his face.
func _slips(kind: String) -> bool:
	var player := man.player
	var chance: float = SLIPS[kind]
	chance *= exp(-0.022 * (player.rating("ball_handle") - 55) - 0.018 * (player.rating("offensive_iq") - 60))
	chance *= 1.0 + 1.6 * (1.0 - man.line.energy)
	var foe := game.mind.nearest_foe(man)
	if foe:
		chance *= 0.7 + 0.9 * clampf((2.4 - foe.at.distance_to(man.at)) / 1.4, 0.0, 1.0)
	game.count("steps " + kind)
	return game.rng.randf() < minf(chance, 0.2)


func _with_ball() -> void:
	var finishes := _finishes() and man.plan.has("lands")
	var fast := man.speed.length()
	var ahead := man.speed / fast if fast > 0.3 else Vector2.ZERO
	var landed: Array[int] = []
	for i in 2:
		var foot := feet[i]
		if foot.is_down:
			continue
		var to: Vector2
		var yaw := hips + (0.14 if i == 0 else -0.14)
		if finishes:
			if not (man.plan["lands"] as Array).any(func(one: Array) -> bool: return one[0] == i):
				# The other knee is on its way up.
				foot.share = minf(foot.share + 0.08, 0.6)
				foot.at = foot.at.lerp(_home(i, 0.13, -0.05), 0.35)
				continue
			to = _home(i, 0.10 if jumps_off >= 0 else 0.18) + man.speed * (_left(i) + PUSHES * 0.6)
		else:
			if i == pivot and lifted and slip == "" and held - _came_up < 1.4:
				# The pivot came up for a pass. It stays off the floor until the ball is gone.
				foot.share = minf(foot.share + 0.1, 0.5)
				foot.at = foot.at.lerp(_home(i, 0.13, -0.32), 0.25)
				foot.yaw = lerp_angle(foot.yaw, hips, 0.2)
				continue
			if man.act == LiveMan.Do.SHOOT:
				# It has to be down before he goes up.
				foot.takes = minf(foot.takes, maxf(foot.share * foot.takes + 0.10, 0.17))
			to = _place(i) + man.speed * _left(i) + ahead * minf(fast * 0.13, 0.42)
		# Nobody does the splits.
		var other := feet[1 - i]
		if other.is_down:
			to = other.at + (to - other.at).limit_length(_reach() * 1.75)
		if _swing(i, to, yaw):
			landed.append(i)
	for i in landed:
		if finishes:
			(man.plan["lands"] as Array).pop_front()
	if not landed.is_empty():
		steps += 1
		if lifted and pivot in landed and not (landed.size() == 2 and steps == 1):
			_travels("takes an extra step")
			return
		if pivot < 0:
			if landed.size() == 2:
				either = true
			else:
				pivot = landed[0]
	if finishes:
		_gathers()
		return
	if man.act == LiveMan.Do.PASS and pivot >= 0 and feet[pivot].is_down and feet[1 - pivot].is_down and (man.at - feet[pivot].at).length() > _reach() + 0.04 and fast > 0.8:
		# He passes on the move: the foot behind him comes up.
		_lift(pivot, 0.4)
		lifted = true
		_came_up = held
		return
	if not feet[0].is_down or not feet[1].is_down or man.act == LiveMan.Do.SHOOT and man.plan.get("jumped", false):
		return
	if not _settled:
		_settled = true
		if slip == "stop":
			# One step too many.
			_slip_with(pivot if pivot >= 0 else 0)
			return
	if game.dribbling:
		if not _rolled:
			_rolled = true
			if _slips("dribble"):
				# The wrong foot goes first, before the ball is on the floor.
				if pivot < 0:
					pivot = 0 if feet[0].at.dot(man.want) < feet[1].at.dot(man.want) else 1
				_lift(pivot, 0.2)
				lifted = true
				_travels("lifts his pivot foot")
				return
	elif man.act == LiveMan.Do.NOTHING and held > 0.5 and int(held / LiveGame.STEP) % 30 == 0 and _slips("stands"):
		_slip_with(pivot if pivot >= 0 else 0)
		return
	_square_up()


func _slip_with(i: int) -> void:
	pivot = i
	either = false
	lifted = true
	_lift(i, 0.20)


## Where a foot belongs while he stands with the ball.
func _place(i: int) -> Vector2:
	if man.act == LiveMan.Do.SHOOT and man.plan.get("form") != null:
		var form: LiveShot.Form = man.plan["form"]
		return _home(i, form.stance, form.lead if i == man.strong_hand else -form.lead)
	var place := _home(i, 0.17 + 0.05 * man.low, 0.04 if i != man.ball_hand else -0.05)
	if game.dribbling:
		# The first step goes with him.
		place += man.speed * 0.16
	return place


## Both feet are down: the free foot steps to where it belongs, the pivot stays and only turns.
func _square_up() -> void:
	var off := [feet[0].at.distance_to(_place(0)), feet[1].at.distance_to(_place(1))]
	var free := 1 - pivot if pivot >= 0 else (0 if off[0] > off[1] else 1)
	var shoots := man.act == LiveMan.Do.SHOOT
	var yaw := hips + (0.14 if free == 0 else -0.14)
	var turned := absf(angle_difference(feet[free].yaw, yaw))
	# A shooter has no time for a step just before he goes up.
	var late := shoots and float(man.plan["up"]) * 0.9 - man.since < 0.18
	if not late and (off[free] > (0.12 if shoots else 0.28) or turned > (0.5 if shoots else 0.8)):
		_lift(free, 0.16 if shoots or game.dribbling else 0.24)
		if pivot < 0:
			pivot = 1 - free
			either = false
	for i in 2:
		if feet[i].is_down:
			feet[i].yaw = rotate_toward(feet[i].yaw, hips + (0.14 if i == 0 else -0.14), 7.0 * LiveGame.STEP) if i == pivot else feet[i].yaw


# --- Layups and dunks ---

## Looks for a way to go up from here within the rule. far is how far the rim is, fast how fast he goes there, hand the one he
## finishes with. Returns [seconds until he takes off, the foot or -1 for both, the landings as [foot, seconds]], or nothing.
func way_up(far: float, fast: float, hand: int, both: bool) -> Array:
	var down := [feet[0].is_down, feet[1].is_down]
	var natural := 0.5 / _pace(maxf(fast, 1.0))
	var ways: Array = []
	if both:
		# A jump stop: off whatever foot is down, and down on both at once.
		ways.append([-1, [[0, 0.24], [1, 0.24]], 0.8, 1.4])
	elif down[0] and down[1]:
		for i in 2:
			ways.append([i, [[i, natural]], 0.7, 1.5])
	elif down[0] or down[1]:
		var next := 1 if down[0] else 0
		ways.append([next, [[next, maxf(_left(next), 0.08)]], 0.8, 1.6])
	else:
		var next := 0 if _left(0) < _left(1) else 1
		var soon := maxf(_left(next), 0.05)
		ways.append([next, [[next, soon]], 0.9, 1.6])
		ways.append([1 - next, [[next, soon], [1 - next, soon + natural]], 0.75, 1.3])
	var best: Array = []
	var least := 9.0
	var wanted := 0.62 + 0.20 * fast
	for one: Array in ways:
		var last: float = one[1][-1][1]
		var up := clampf((far - wanted) / maxf(fast, 1.0), maxf(last * float(one[2]) + PUSHES, 0.20), maxf(last * float(one[3]) + PUSHES, 0.20))
		# Nobody carries the ball longer than this, however slow he is.
		up = minf(up, 0.60)
		var cost := absf(far - up * fast - wanted) + (0.45 if int(one[0]) == hand else 0.0)
		if cost < least:
			least = cost
			var slower := (up - PUSHES) / last
			best = [up, one[0], one[1].map(func(land: Array) -> Array: return [land[0], maxf(float(land[1]) * slower, LiveGame.STEP)]), cost]
	return best


## He has the ball in both hands and goes up this way.
func go_up(way: Array) -> void:
	var lands: Array = way[2]
	jumps_off = way[1]
	man.plan["lands"] = lands
	man.plan["off"] = jumps_off
	var slipped := _slips("gather")
	if slipped:
		# One step more than he has.
		var first: int = lands[0][0]
		var last: float = lands[-1][1]
		if lands.size() == 1:
			lands.append([1 - first, last + 0.24])
			last += 0.24
		lands.append([int(lands[-2][0]), last + 0.24])
		man.plan["up"] = last + 0.24 + PUSHES
	if not holds:
		holds = true
		_begin()
	if slipped:
		slip = "gather"
	for land: Array in lands:
		if feet[land[0]].is_down:
			if jumps_off < 0 or lands.size() > 1:
				# Down for now. It comes up in time for its step, see _gathers.
				continue
			_lift(land[0], land[1])
		else:
			_time(land[0], land[1])


## On his way up: a foot leaves the floor when he is past it or when its next step is due.
func _gathers() -> void:
	var lands: Array = man.plan["lands"]
	for i in 2:
		var foot := feet[i]
		if not foot.is_down:
			continue
		var due := -1.0
		for land: Array in lands:
			if land[0] == i:
				due = float(land[1]) - man.since
				break
		var past := (man.at - foot.at).dot(man.speed.normalized())
		var takes_off := lands.is_empty() and (jumps_off < 0 or i == jumps_off)
		if takes_off:
			continue
		if (due >= 0.0 and due < 0.22) or past > _reach() * 0.85:
			_lift(i, maxf(due, LiveGame.STEP) if due >= 0.0 else 0.4)
			if i == pivot or (either and pivot < 0):
				if pivot < 0:
					pivot = 1 - i
					either = false
				else:
					lifted = true


func _travels(how: String) -> void:
	game.travel(man, how)
