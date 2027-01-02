class_name LiveMan
extends RefCounted
## One player on the floor of a live game, as a body: legs that can only push so hard, a weight, a jump, and two hands that
## have to get to the ball. His ratings say how strong, quick and exact all of that is, never what comes of it.

enum Do {NOTHING, SHOOT, LAYUP, DUNK, PASS, CONTEST, GRAB, POKE}

const LEAP: BseCurve = preload("res://bse_sport/curves/leap.tres")
const STRONG: BseCurve = preload("res://bse_sport/curves/strength.tres")
const TOP: BseCurve = preload("res://bse_sport/curves/top_speed.tres")
const PUSH: BseCurve = preload("res://bse_sport/curves/push.tres")
const TURN: BseCurve = preload("res://bse_sport/curves/turn.tres")
const READS: BseCurve = preload("res://bse_sport/curves/reads.tres")
const PULL := 9.81
## From the wrist side of the palm to the middle of the shoulder is this much less than half his wingspan, in metres.
const SHOULDER := 0.19
const PALM := 0.10
## How far to the side of his chest he still sees the ball, with his head turned as far as a neck goes, and how long he has to
## have seen it before his hands can do something about it.
const VIEW := 1.95
const NOTICES := 0.10
## How far a chest is from the middle of the body.
const THICK := 0.27
## The hardest two hands speed up a ball that they hold, in metres per second, per second.
const HAND_PUSH := 45.0
const HAND_PUSH_FREE := 80.0

var player: Player
var line: GameSim.Man
var side := 0
## His place in the five, 0 (PG) to 4 (C), and the man he guards.
var spot := 0
var mark: LiveMan

# The body.
var tall := 1.95
var mass := 90.0
var wide := 0.29
var arm := 0.9
## How high he reaches flat-footed.
var reach := 2.6
var leap := 0.75
var top := 7.0
var push := 7.0
var turn := 8.0
var strong := 1.0
var hand_speed := 6.0
## How long he needs to see what somebody else does, in seconds.
var reads := 0.25

# How he moves.
var at := Vector2.ZERO
var speed := Vector2.ZERO
var high := 0.0
var rise := 0.0
## How fast he left the floor, how high he got since then, and how many times he jumped.
var rose := 1.0
var topped := 0.0
var leapt := 0
## The kind of his last dunk.
var last_dunk := ""
var face := Vector2.RIGHT
var spin := 0.0
var want := Vector2.ZERO
var look := Vector2.RIGHT
var hands: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var hand_was: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
## Where each hand is going, or nothing when it just hangs.
var goes: Array = [null, null]
## The ball in both hands, as he sees it: ahead, to the right and up. What he does next begins where he has it.
var _has := Vector3.ZERO
var _has_off := Vector3.ZERO
var _has_act := Do.NOTHING
var _has_since := 9.0
var _has_for := 0.1
## How fast each hand moves, seen from his body. With a ball in both hands he speeds them up and slows them down like a real arm does.
var hand_pace: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var holds := false
## Knees bent for a jump, from 0 to 1, and low in a stance.
var crouch := 0.0
## How far up on his toes he is, from 0 to 1.
var toes := 0.0
var low := 0.0
## Bent over for a ball near the floor, from 0 to 1.
var stoop := 0.0
var stoop_to := 0.0
## Folded over at the hips above a dribble, from 0 to 1.
var hunch := 0.0
## Knocked off balance for this long, and what the last bumps did to his speed. The picture reads and clears the second.
var stagger := 0.0
var knock := Vector2.ZERO
var set_for := 0.0

## How fast the last bumps carry his body off his feet, in m/s, and for how long he has just landed. His feet have to catch up with
## it, and can only go so far (see holds_out).
var off := Vector2.ZERO
var lands := 0.0
## Off his feet: how far that is, 0 when he stands, up to 1 on his way down, up to 2 on the floor, up to 3 on his way up again.
## Which way he fell, onto his back or his hands and knees, and how hard, from 0 to 1.
var fall := 0.0
var fall_way := Vector2.RIGHT
var on_back := true
## 1 when he goes down on his left side, -1 on his right one, 0 onto his back or his hands.
var fall_side := 0
var fall_hard := 0.0
## Hanging on the rim: where each hand has it (nothing for a hand that hasn't), for how much longer, and how far and how fast his legs
## swing out from under his shoulders, in radians.
var grips: Array = [null, null]
var hangs := 0.0
var swing := Vector2.ZERO
var swing_speed := Vector2.ZERO

# What he does.
var act := Do.NOTHING
var since := 0.0
var plan := {}
var think_at := 0.0
## Where he means to be. It is changed by thinking and followed all the time.
var goal := Vector2.ZERO
var pace := 1.0
var job := ""
var job_until := 0.0
var poke_at := 0.0
var bumped_at := -9.0
## What he believes the man he guards does: it follows the truth a little late.
var seen := Vector2.ZERO
var seen_speed := Vector2.ZERO
## How wrong he is right now about his own shot, a teammate's and the way to the hoop, as shares of what a player can be off.
var moods: Array[float] = [0.0, 0.0, 0.0]
var mood_until := 0.0
## For how long he has had the ball in view, and until when a teammate is about to throw it to him.
var sight := 0.0
## The ball as he last saw it, how long ago that was, and how long he can still judge from that where it goes: his IQ.
var saw := BallFlight.new()
var since_saw := 9.0
var judges := 0.5
var called := -9.0
var strong_hand := 1
var ball_hand := 1
## His two feet while he has the ball or is about to get it.
var steps: LiveSteps
## The dribble move he is in, and how many he made so far.
var trick := LiveDribble.Move.POUND
var tricks := 0


func _init(from: Player, its_line: GameSim.Man, its_side: int) -> void:
	player = from
	line = its_line
	side = its_side
	tall = player.height * Build.INCH
	mass = player.weight * 0.4536 + 1.5
	arm = player.wingspan * Build.INCH / 2.0 - SHOULDER - PALM
	reach = tall * 0.825 + arm + 0.16
	wide = 0.285 + clampf((mass / tall - 46.0) * 0.004, -0.02, 0.06)
	# BSE: what each rating is worth is a curve that can be edited, in bse_sport/curves.
	leap = LEAP.at(player.rating("vertical"))
	strong = STRONG.at(player.rating("strength"))
	top = TOP.at(player.rating("speed"))
	push = PUSH.at(player.rating("agility"))
	turn = TURN.at(player.rating("agility"))
	hand_speed = 4.6 + (player.rating("agility") - 25) * 0.02 + (player.rating("steal") - 25) * 0.022
	reads = READS.at(player.rating("defensive_iq"))
	var iq := (player.rating("offensive_iq") + player.rating("defensive_iq")) * 0.5
	judges = clampf(0.15 + (iq - 25) * 0.0115, 0.15, 1.0)
	strong_hand = 1 if player.hand == "R" else 0
	ball_hand = strong_hand


func fresh() -> float:
	return 0.80 + 0.20 * line.energy


func place() -> Vector3:
	return Vector3(at.x, high, at.y)


## The middle of a shoulder: 0 is the left one.
func shoulder(hand: int) -> Vector3:
	var out := Vector2(face.y, -face.x) if hand == 0 else Vector2(-face.y, face.x)
	var y := tall * 0.835 * (1.0 - 0.10 * low - 0.12 * crouch - 0.55 * stoop - 0.11 * hunch) + high
	if act == Do.SHOOT and is_up():
		# Long legs with the toes down, and the shoulder blade up.
		y += 0.11
	elif act == Do.DUNK and is_up():
		y += 0.08
	return Vector3(at.x + out.x * SHOULDER + face.x * 0.20 * hunch, y, at.y + out.y * SHOULDER + face.y * 0.20 * hunch)


## A place seen from him: ahead, to his right and up from the floor under him.
func from_him(ahead: float, right: float, up: float) -> Vector3:
	return Vector3(at.x + face.x * ahead - face.y * right, up + high, at.y + face.y * ahead + face.x * right)


## The way to where he wants the ball next, from where he has it: no faster than arms that carry something, and never a jump. `fresh_from`
## is where the ball is when he only now has both hands on it.
func bring(where: Vector3, fresh_from: Vector3, time: float) -> Vector3:
	var gap := Vector2(where.x, where.z) - at
	var side := Vector2(-face.y, face.x)
	var wants := Vector3(gap.dot(face), gap.dot(side), where.y - high)
	var is_new := fresh_from != Vector3.INF
	var was := _has + _has_off * (1.0 - smoothstep(0.0, _has_for, _has_since))
	if is_new:
		gap = Vector2(fresh_from.x, fresh_from.z) - at
		was = Vector3(gap.dot(face), gap.dot(side), fresh_from.y - high)
	_has_since += time
	if is_new or act != _has_act or (act == Do.NOTHING and wants.distance_to(_has) > 0.06):
		_has_off = was - wants
		_has_since = time
		var longest: float = {Do.PASS: 0.10, Do.LAYUP: 0.16, Do.DUNK: 0.16}.get(act, 0.30)
		_has_for = clampf(_has_off.length() / 2.0, 0.04, longest)
	_has = wants
	_has_act = act
	wants += _has_off * (1.0 - smoothstep(0.0, _has_for, _has_since))
	return from_him(wants.x, wants.y, wants.z)


## Keeps track of whether he sees the ball. Right at his chest he feels it.
func watch(ball: Vector3, time: float) -> void:
	var gap := Vector2(ball.x, ball.z) - at
	if absf(face.angle_to(gap)) < VIEW:
		sight += time
	elif gap.length() > 0.35:
		sight = 0.0
	if sees_ball():
		since_saw = 0.0
	else:
		since_saw += time


## Notes the ball while he sees it, also how it flies.
func note(ball: BallFlight, holder: LiveMan) -> void:
	if since_saw == 0.0:
		saw.at = ball.at
		saw.speed = Vector3(holder.speed.x, 0, holder.speed.y) if holder else ball.speed


## Whether he sees the ball, or saw it so shortly ago that he can judge where it is.
func knows_ball() -> bool:
	return since_saw <= judges


## Where he thinks the ball will be after this long. If he looked away he goes by what he saw: a hit or a tip since then he doesn't
## know about, and the longer ago it is and the lower his IQ, the more he is off.
func ball_ahead(ball: BallFlight, time: float) -> Vector3:
	if since_saw == 0.0:
		return ball.ahead(time)
	var off := since_saw * (1.1 - judges) * 1.2
	return saw.ahead(since_saw + time) + Vector3(cos(spot * 2.4 + tall * 40.0), 0, sin(spot * 2.4 + tall * 40.0)) * off


## Turns to the ball. On the run he looks over his shoulder and only turns as far as he needs to see it, until it is close.
func turn_to(ball: Vector3) -> void:
	var gap := Vector2(ball.x, ball.z) - at
	look = gap
	if want.length() < 2.5 or gap.length() < 3.2:
		return
	var off := want.angle_to(gap)
	var glance := VIEW - 0.30
	look = want if absf(off) < glance else want.rotated(off - signf(off) * glance)


func sees_ball() -> bool:
	return sight >= NOTICES


## Whether he faces a place enough to reach for it. What is behind him he turns to first.
func faces(where: Vector3) -> bool:
	var gap := Vector2(where.x, where.z) - at
	return gap.dot(face) > gap.length() * 0.25 - 0.15


func is_up() -> bool:
	return high > 0.0 or rise > 0.0


func begin(what: Do, how := {}) -> void:
	if fall > 0.0:
		return
	act = what
	since = 0.0
	plan = how


func stop() -> void:
	hangs = 0.0
	grips = [null, null]
	act = Do.NOTHING
	plan = {}
	crouch = 0.0
	toes = 0.0
	goes[0] = null
	goes[1] = null


## How fast he leaves the floor for this much of his best jump.
func rise_of(share: float) -> float:
	return sqrt(2.0 * PULL * leap * share * fresh())


func jump(share := 1.0) -> void:
	if is_up():
		return
	rise = rise_of(share)
	rose = maxf(rise, 0.1)
	topped = 0.0
	leapt += 1
	crouch = 0.0
	toes = 0.0



## How far he is in a jump, as the recordings have it: from 0 as he leaves the floor to 1 at the top and 2 as he comes down. On the rim
## he stays where he is.
func leap_on() -> float:
	if not is_up():
		return -1.0
	topped = maxf(topped, high)
	if rise > 0.0:
		return clampf(1.0 - rise / rose, 0.0, 1.0)
	return 1.0 + sqrt(clampf(1.0 - high / maxf(topped, 0.05), 0.0, 1.0))


## Which recorded jump this one looks like: the way he leaves the floor, and a take of it. He goes through them one after the other.
func leap_kind() -> int:
	if act == Do.DUNK or act == Do.LAYUP:
		return 2 if not plan.get("running", true) else (1 if plan.get("feet", 1) == 2 else 0)
	return 1 if speed.length() > 2.6 else 2


func leap_take() -> int:
	# It is counted as he leaves the floor: on the way up to that it is the next one.
	return (player.id + leapt + (0 if is_up() else 1)) % 12


## A place told from the middle between his shoulders in lengths of his arm, as the recordings have it, when he works along this line.
func from_chest(told: Vector3, line: Vector2) -> Vector3:
	var middle := (shoulder(0) + shoulder(1)) * 0.5
	return middle + (Vector3(line.y, 0, -line.x) * told.x + Vector3(0, told.y, 0) + Vector3(line.x, 0, line.y) * told.z) * arm


func can_reach(where: Vector3, more := 0.0) -> bool:
	return minf(shoulder(0).distance_to(where), shoulder(1).distance_to(where)) < arm + more


# --- Off his feet ---

## A body that moves this fast goes so far past its feet before it is over the point where they still hold it (metres per m/s).
const CARRY := 0.33
## How far his feet get in that time: behind him, and in front of him. Beside him it is in between.
const STEP_BACK := 0.98
const STEP_AHEAD := 1.32
const FALLS_FOR := 0.50
const GETS_UP_FOR := 1.20


## A bump changes his speed. His feet notice later. Whoever sees it coming leans against it.
func hit(change: Vector2, from: Vector2) -> void:
	off += change * (0.80 if from.dot(face) > 0.3 else 1.0)


## The fastest bump his feet can still catch up with, this way: strong legs and a low stance help, and off the ground there are no feet.
func holds_out(way: Vector2) -> float:
	var ahead := way.dot(face)
	var steps := lerpf(STEP_BACK, STEP_AHEAD, ahead * 0.5 + 0.5)
	steps *= 0.80 + 0.20 * strong + 0.12 * low
	if lands > 0.0:
		steps *= 0.70
	return steps / CARRY


func loses_balance() -> bool:
	return fall <= 0.0 and hangs <= 0.0 and not is_up() and off.length() > 1.0 and off.length() > holds_out(off.normalized())


## Down he goes, the way the bump sends him.
func go_down() -> void:
	stop()
	fall_way = off.normalized() if off.length() > 0.1 else -face
	on_back = fall_way.dot(face) < 0.35
	fall_side = 0
	if absf(fall_way.dot(face)) < 0.62:
		on_back = true
		fall_side = 1 if fall_way.dot(Vector2(face.y, -face.x)) > 0.0 else -1
	fall_hard = clampf((off.length() / holds_out(fall_way) - 0.95) * 1.6, 0.0, 1.0)
	fall = 0.001
	stagger = 0.0
	hunch = 0.0
	stoop = 0.0
	set_for = 0.0
	off = Vector2.ZERO


## Back on his feet at once, for when nobody sees it.
func stand_up() -> void:
	fall = 0.0
	off = Vector2.ZERO


## Falls, slides as far as the floor lets him, lies there and gets up again.
func _lie(time: float) -> void:
	var was := fall
	low = 0.0
	crouch = 0.0
	hunch = 0.0
	toes = 0.0
	stoop = 0.0
	off = Vector2.ZERO
	want = Vector2.ZERO
	goes[0] = null
	goes[1] = null
	if fall < 1.0:
		fall = minf(fall + time / FALLS_FOR, 1.0)
		speed = speed.move_toward(Vector2.ZERO, 2.0 * time)
	elif fall < 2.0:
		fall = minf(fall + time / (0.25 + 0.95 * fall_hard), 2.0)
		# Skin and cloth on a wooden floor.
		speed = speed.move_toward(Vector2.ZERO, 4.6 * time)
	else:
		fall += time / (GETS_UP_FOR + 0.25 * fall_hard)
		# From his back he comes forward over his feet. From his knees the feet come under him.
		var forward := 0.75 * smoothstep(2.25, 2.4, fall) * smoothstep(2.85, 2.7, fall) if on_back else 0.0
		speed = speed.move_toward(face * forward, 5.0 * time)
	at += speed * time
	var turned := 0.0
	if was < 1.3:
		# He turns in the air, so that he comes down on his back or on his hands.
		turned = clampf(face.angle_to(Vector2(-fall_way.y, fall_way.x) * fall_side if fall_side else (-fall_way if on_back else fall_way)), -5.0 * time, 5.0 * time)
		face = face.rotated(turned).normalized()
	for i in 2:
		hand_was[i] = hands[i]
		var place := from_him(-0.25 if on_back else 0.45, 0.42 if i == 1 else -0.42, 0.10)
		hands[i] = (hands[i] + Vector3(speed.x, 0, speed.y) * time).move_toward(place, 3.5 * time)
		hand_pace[i] = (hands[i] - hand_was[i]) / time
	if fall >= 3.0:
		fall = 0.0
		set_for = 0.0


## The nearest part of him on the floor: a man who lies is long.
func nearest_part(to: Vector2) -> Vector2:
	if fall < 0.4 or fall > 2.75:
		return at
	var out := smoothstep(0.4, 0.8, fall) * smoothstep(2.75, 2.3, fall)
	if fall_side:
		var long := Vector2(face.y, -face.x) * fall_side * out
		return Geometry2D.get_closest_point_to_segment(to, at - long * 0.70 + face * out * 0.2, at + long * 0.75)
	return Geometry2D.get_closest_point_to_segment(to, at - face * out * (0.55 if on_back else 1.0), at + face * out * (0.80 if on_back else 0.65))


func move(time: float, with_ball: bool) -> void:
	since += time
	if fall > 0.0:
		_lie(time)
		return
	off *= exp(-5.0 * time) if not is_up() else 1.0
	lands = 0.25 if is_up() else maxf(lands - time, 0.0)
	stoop = move_toward(stoop, stoop_to, 3.2 * time)
	stoop_to = 0.0
	stagger = maxf(stagger - time, 0.0)
	if not with_ball:
		hunch = move_toward(hunch, 0.0, 2.6 * time)
	if hangs > 0.0:
		_hang(time)
	elif is_up():
		swing_speed = swing_speed.move_toward(-swing * 9.0, 14.0 * time)
		swing += swing_speed * time
		high += rise * time - 0.5 * PULL * time * time
		rise -= PULL * time
		if high <= 0.0 and rise < 0.0:
			high = 0.0
			rise = 0.0
			# Landing takes the speed out of him.
			speed *= 0.72
		at += speed * time
	else:
		swing = swing.move_toward(Vector2.ZERO, 3.0 * time)
		swing_speed = Vector2.ZERO
		var most := top * fresh()
		if with_ball:
			most *= 0.76 + (player.rating("speed_with_ball") - 25) * 0.0028
		var fast := want.length()
		if fast > 0.05:
			# Nobody runs backwards or sideways as fast as straight ahead.
			var ahead := want.dot(face) / fast
			most *= 1.0 if ahead > 0.6 else lerpf(0.58, 1.0, clampf((ahead + 0.6) / 1.2, 0.0, 1.0))
			want *= minf(most / fast, 1.0)
		var can := push * fresh() * (0.25 if stagger > 0.0 else 1.0)
		var change := want - speed
		# Legs brake harder than they start, and give less the faster he already is.
		var braking := change.dot(speed) < 0.0
		can *= 1.25 if braking else 1.0 - 0.72 * clampf(speed.length() / top, 0.0, 1.0)
		speed += change.limit_length(can * time)
		at += speed * time
	set_for = set_for + time if speed.length() < 0.7 and not is_up() else 0.0
	var turned := 0.0
	var way := look if look.length_squared() > 0.01 else speed
	if way.length_squared() > 0.04:
		var off := face.angle_to(way)
		var step := clampf(off, -turn * time, turn * time) * (0.3 if is_up() else 1.0)
		face = face.rotated(step).normalized()
		turned = step
	_move_hands(time, turned)


## Takes hold of the rim. What speed he has left goes into the swing.
func grab(places: Array, how_long: float) -> void:
	grips = places
	hangs = how_long
	swing_speed = (speed * 0.95).limit_length(2.4)


## He hangs on his arms: they are as long as they are, and everything below swings like a pendulum.
func _hang(time: float) -> void:
	var middle := Vector3.ZERO
	var held := 0
	for i in 2:
		if grips[i] != null:
			middle += grips[i]
			held += 1
	middle /= held
	hangs -= time
	rise -= PULL * time
	var up := tall * 0.835 + 0.08
	var next := high + rise * time
	# His shoulders stay on the outside of the rim, a little below his hands.
	var gap := at - Vector2(middle.x, middle.z)
	var out: Vector2 = plan.get("out", gap.normalized())
	speed = (speed + ((out * 0.17 - gap) * 70.0 - speed * 13.0) * time).limit_length(4.0)
	at += speed * time
	gap = at - Vector2(middle.x, middle.z)
	var long := arm * 0.97
	var lowest := middle.y - sqrt(maxf(long * long - gap.length_squared(), 0.04)) - up
	if next < lowest:
		# The arms give a little, and stop him.
		next = lerpf(next, lowest, 0.75)
		rise = maxf(rise, -0.6)
	high = maxf(next, 0.02)
	for part in 2:
		swing_speed += (-swing * 9.0 - swing_speed * 0.7) * time * 0.5
		swing += swing_speed * time * 0.5
	if hangs <= 0.0 or high <= 0.03:
		hangs = 0.0
		grips = [null, null]
		rise = minf(rise, 0.0)
		speed *= 0.5


## Nothing that he holds goes through him: a place inside his trunk comes out at the side where it is nearest.
func beside(where: Vector3, room: float) -> Vector3:
	var top := tall * 0.80 * (1.0 - 0.10 * low - 0.12 * crouch) + high
	if where.y > top + 0.15 or where.y < high + tall * 0.30:
		return where
	room *= smoothstep(top + 0.15, top, where.y)
	var gap := Vector2(where.x, where.z) - at
	if gap.length_squared() >= room * room:
		return where
	# Not quite straight out, so that it never gets stuck behind him: it slides to the front.
	var out := (gap.normalized() + face * 0.6).normalized() if gap.length() > 0.02 else face
	return Vector3(at.x + out.x * room, where.y, at.y + out.y * room)


## The hands turn along with the body and then go where they are wanted.
func _move_hands(time: float, turned: float) -> void:
	var carried := Vector3(speed.x, rise, speed.y) * time
	# A shot goes up faster than hands that look for something.
	var fast := hand_speed * (1.6 if act in [Do.SHOOT, Do.LAYUP] else (2.3 if act == Do.DUNK and is_up() else (1.6 if act == Do.DUNK else 1.0)))
	for i in 2:
		hand_was[i] = hands[i]
		if turned != 0.0:
			var paced := Vector2(hand_pace[i].x, hand_pace[i].z).rotated(turned)
			hand_pace[i] = Vector3(paced.x, hand_pace[i].y, paced.y)
			var arm_out := (Vector2(hands[i].x, hands[i].z) - at).rotated(turned)
			hands[i] = Vector3(at.x + arm_out.x, hands[i].y, at.y + arm_out.y)
		if goes[i] == null:
			# Hanging, or up in front of him when he is down in a stance.
			var right := 0.33 if i == 1 else -0.33
			hands[i] = hands[i] + carried
			hands[i] = hands[i].move_toward(from_him(0.12 + 0.30 * low, right * (1.0 + 0.6 * low), tall * (0.48 + 0.12 * low)), 3.0 * time)
		elif holds:
			var way: Vector3 = goes[i] - hands[i] - carried
			var push_most := HAND_PUSH if act == Do.NOTHING else HAND_PUSH * 1.6
			var most := minf(minf(fast, 3.4) if act == Do.NOTHING else fast, minf(sqrt(1.5 * push_most * way.length()), way.length() / time))
			hand_pace[i] = hand_pace[i].move_toward(way.normalized() * most, push_most * time)
			hands[i] = beside(hands[i] + carried + hand_pace[i] * time, 0.17)
		else:
			# An empty hand is quicker, but it has to get going and stop like any other.
			var way: Vector3 = goes[i] - hands[i] - carried
			var push_most := HAND_PUSH_FREE if act == Do.NOTHING else HAND_PUSH_FREE * 1.6
			var most := minf(fast, minf(sqrt(1.5 * push_most * way.length()), way.length() / time))
			hand_pace[i] = hand_pace[i].move_toward(way.normalized() * most, push_most * time)
			hands[i] = beside(hands[i] + carried + hand_pace[i] * time, 0.17)
		if goes[i] == null:
			hand_pace[i] = (hands[i] - hand_was[i] - carried).limit_length(4.0 * time) / time
		var from := shoulder(i)
		var gap := hands[i] - from
		if gap.length_squared() > arm * arm:
			hands[i] = from + gap.normalized() * arm


func hand_velocity(hand: int, time: float) -> Vector3:
	return (hands[hand] - hand_was[hand]) / time


## Runs to a place and stops there, or runs through it.
func head_for(where: Vector2, share := 1.0, stops := true) -> void:
	var gap := where - at
	var far := gap.length()
	if far < 0.08:
		want = Vector2.ZERO
		return
	var fast := top * share
	if stops:
		fast = minf(fast, sqrt(2.0 * push * 0.75 * far))
	want = gap / far * fast


## How long he needs to get there, roughly.
func time_to(where: Vector2) -> float:
	var gap := where - at
	var far := gap.length()
	if far < 0.01:
		return 0.0
	var along := speed.dot(gap / far)
	return maxf(far - 0.35, 0.0) / (top * 0.82) + clampf((top - along) / push * 0.35, 0.0, 0.6)
