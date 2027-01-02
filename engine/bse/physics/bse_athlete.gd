class_name BseAthlete
extends RefCounted
## One athlete as 15 heavy points held together by bones, with muscles that pull him into a pose and feet that push off the
## ground. Nothing here is moved by hand: muscles only shift weight about inside him, and only the ground and other bodies can
## change where he goes or turn him over. Left is +x, ahead is +z in his own space. Metres, seconds, kilograms.

enum { BACK, BREAST, HEAD, SHO_L, SHO_R, ELB_L, ELB_R, HAND_L, HAND_R, HIP_L, HIP_R, KNEE_L, KNEE_R, ANK_L, ANK_R }
const POINTS := 15
const G := 9.81
## A neck bends about 45 degrees any way before it is hurt: 1 / tan of that.
const NECK := 1.0
## What hips and back can turn, in newton metres for each kilogram he weighs. About twice 4 or 5: he has two of each.
const STRONG_BACK := 6.0
## How far he tips over feet that somebody holds before nothing brings him back, in radians.
const TIPS := 0.35
## Where the points are on somebody of 1.93 m who stands straight, from the shared player model's bones.
const STAND: Array[Vector3] = [Vector3(0, 1.10, -0.09), Vector3(0, 1.52, 0.07), Vector3(0, 1.785, 0.025), Vector3(0.193, 1.577, 0), Vector3(-0.193, 1.577, 0),
	Vector3(0.24, 1.292, -0.02), Vector3(-0.24, 1.292, -0.02), Vector3(0.25, 0.94, 0.10), Vector3(-0.25, 0.94, 0.10), Vector3(0.115, 1.06, 0), Vector3(-0.115, 1.06, 0),
	Vector3(0.13, 0.59, 0.03), Vector3(-0.13, 0.59, 0.03), Vector3(0.14, 0.09, 0), Vector3(-0.14, 0.09, 0)]
## Each point's part of his weight, from measured body segments (de Leva 1996), split between the ends of every segment.
const SHARE: Array[float] = [0.085, 0.100, 0.069, 0.0985, 0.0985, 0.0215, 0.0215, 0.014, 0.014, 0.1108, 0.1108, 0.0925, 0.0925, 0.0354, 0.0354]
## How thick he is at each point where it meets the ground.
const ROUND: Array[float] = [0.10, 0.12, 0.13, 0.09, 0.09, 0.05, 0.05, 0.045, 0.045, 0.11, 0.11, 0.065, 0.065, 0.09, 0.09]
## Bones: from, to. The first ones are the trunk, which doesn't bend.
const BONES: Array[int] = [0, 1, 0, 3, 0, 4, 0, 9, 0, 10, 1, 3, 1, 4, 1, 9, 1, 10, 3, 4, 9, 10, 3, 9, 4, 10, 3, 10, 4, 9,
	3, 5, 4, 6, 5, 7, 6, 8, 9, 11, 10, 12, 11, 13, 12, 14, 1, 2]
## How many of them are the trunk's.
const TRUNK := 15
## Solid parts: from, to, and how thick. Spine, shoulders, hips, head, arms, legs.
const PARTS: Array[int] = [0, 1, 3, 4, 9, 10, 2, 2, 3, 5, 4, 6, 5, 7, 6, 8, 9, 11, 10, 12, 11, 13, 12, 14]
const THICK: Array[float] = [0.125, 0.10, 0.105, 0.12, 0.052, 0.052, 0.042, 0.042, 0.078, 0.078, 0.052, 0.052]
const PART_NAMES: Array[String] = ["trunk", "shoulders", "hips", "head", "left upper arm", "right upper arm", "left forearm", "right forearm", "left thigh", "right thigh", "left shin", "right shin"]

var name := ""
var id := 0
var team := 0
var place := ""
## What he is given to know about himself. Read only: a sport says in learn() what it means for his body.
var ratings := {}
var weight := 100.0
var size := 1.0
## How much thicker than an average man his parts are.
var wide := 1.0

var x := PackedVector3Array()
var prev := PackedVector3Array()
var _before: PackedVector3Array
var v := PackedVector3Array()
var mass := PackedFloat32Array()
var light := PackedFloat32Array()
var long := PackedFloat32Array()
var thick := PackedFloat32Array()
var ground := PackedFloat32Array()

# --- What his head wants ---
var want := Vector3.ZERO
var face := 0.0
## How far the trunk leans ahead, and how low the hips are, as a share of standing height.
var lean := 0.12
var low := 0.94
var pose := "run"
## Both hands are round something heavy that his arms move together; then the arms work on that, not each on its own.
var grips := false
## Where the hands want to be in the world, INF for wherever the pose has them.
var hand_to: Array[Vector3] = [Vector3.INF, Vector3.INF]
## Speed ahead of the hands' goals.
var hand_speed := Vector3.ZERO
## Whether he works against somebody with his legs.
var drives := false
## He drops his shoulder into somebody: trunk and hips go down much quicker than in running. How quick: radians and shares of his height a second; estimates.
var dips := false
const DIPS := Vector2(5.0, 2.0)
## How fast hips and shoulders turn when they turn for a swing or a throw, in radians a second; 0 for an ordinary turn.
var whips := 0.0
## How far his shoulders are turned to the left of his hips, in radians: hips lead and shoulders follow in a throw or a swing.
var coils := 0.0
var _coiled := 0.0
## How far a back twists between hips and shoulders, in radians (about 45 degrees), and how fast, in radians a second.
const COILS_MOST := 0.78
const COILS_BY := 9.0

# --- What he is able to do ---
var top := 8.5
## How hard he can push sideways out of a run, in m/s²: his sharpest cut.
var cuts := 6.0
## How quickly he turns himself round, as a share of the ordinary.
var turns_fast := 1.0
## From the first speed on, in m/s, he can no longer go sideways with short steps; at the second his hips are at most this far off his way.
const SIDEWAYS_TO := Vector2(4.4, 5.6)
const SIDEWAYS_TO_OPEN := 0.85
## How hard he stops, in m/s2: short quick steps, not one leg rammed into the ground. Good athletes reach about 0.6 g.
var brakes := 6.0
## The share of his lean he keeps at speed: somebody runs with his pads down, 1, or comes up as he gets fast, 0.
var pads_down := 0.0
var tau := 0.8
var push := 8.0
## How far from the middle of his feet he can put his weight before he goes over, in metres.
var base := 0.24
## How much of what his feet allow his legs can push into another man.
var strong := 1.0
## How long a hit keeps him from gathering himself, against somebody ordinary.
var shaken := 0.82
## Whether a hand on the ground belongs to his stance, so that touching it isn't a fall.
var hand_down := false
var limp := false
## He has his arms round somebody and keeps them there while he falls.
var hugs := false
## How tired he is, or null for somebody who never tires. One that several things share is never put here: it is his own.
var stamina: BseStamina
## While he gets up: which part of it, and how far he is with that, from 0 to 1. -1 when he isn't.
var rises := -1
var _rise_time := 0.0
## How fast he gets up; 1 is somebody ordinary.
var springs := 1.0
## How much of a hurry he is in to get up, from 0 to 1: then he doesn't sit there first, and is up before he has stopped sliding.
var hurries := 0.0
var down_at := -1.0
var knee_down := false
var _hips_then := Vector3.ZERO
var facing := Basis.IDENTITY
var middle := Vector3.ZERO
var speed := Vector3.ZERO
var spin := Vector3.ZERO
var trunk_spin := Vector3.ZERO
var phase := 0.0
var on_feet := true
var load := 0.0
## Seconds until he has gathered himself after a hit that came harder than he could answer.
var dazed := 0.0
## How long he has hung in the air with his trunk near level, in seconds.
var _hangs := 0.0
## Legs that somebody has his arms round: they hardly step.
var tied: Array[bool] = [false, false]
## He is run over where he stood: his feet stay behind on the ground while the other one drives his weight away over them. Nobody steps
## backwards that fast. How fast and which way he is driven, level, in m/s; ZERO when nobody does.
var swept := Vector3.ZERO
## Going down with his arms round somebody who still moves: the way he is pulled, level and as long as one. He hangs there stretched out and
## his legs trail on the ground.
var trails := Vector3.ZERO
## How far and how fast he tips over a foot that somebody holds: he can't put it under himself any more.
var tips := Vector2.ZERO
var tips_to := Vector3.ZERO
## Where each foot stands on the ground, or INF while it is in the air. It stays there until its step is over.
var plant: Array[Vector3] = [Vector3.INF, Vector3.INF]
## A small step of somebody who stands: how far it is, below 0 for none, and where it began.
var _shift: Array[float] = [-1.0, -1.0]
var _shift_from: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
## How far each foot was from its usual place when it left the ground.
var _late: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _speed_before := Vector3.ZERO
## Seconds since he threw himself at something, or -1, and which way.
var flies := -1.0
var flies_to := Vector3.ZERO
## A dive: how long the legs push, how hard in m/s2, and how much of that holds him up, in g.
const PUSHES_OFF := 0.16
const DIVES := 13.0
const DIVE_RISE := 1.35
## How tilted he is from how he wants to be, in radians.
var tilt := 0.0
var _goal := PackedVector3Array()
var _goal_before := PackedVector3Array()
var _goal_speed := PackedVector3Array()
var _feet := Vector2.ZERO
var _goal_high := 1.0
var _trunk_goal := Basis.IDENTITY
## Which way he leans, in his own space.
var _leant := Vector3.ZERO
var _leans_to := Vector3(0, 0, 1)
## How much of the leaning and sinking into a start or a stop he leaves out, from 0 to 1: somebody who has to look and throw keeps his
## chest and his eyes level and brakes with his feet alone.
var stands_tall := 0.0
## How far ahead of his weight he sets his feet at most, in metres: who backs off at his ease keeps them under him.
var feet_ahead := 9.0
## For how many seconds nobody has touched him.
var left_alone := 9.0
## The same for his balance: a hold takes it, a push only as far as it was a hard one.
var steadied := 9.0
var _yaw := 0.0
var _into := Vector2.ZERO
## Lean and height as they are now: nobody changes his stance in no time.
var _lean := -1.0
## Somebody has hold of him and pulls: then his back has only what his feet give it, this many times his weight times half his stance.
## Zero for everybody nobody pulls at, whose steps always come back under him.
var on_his_feet := 0.0
var _low := 0.94
## What being tired leaves of his speed, his strength and his balance.
var _legs := 1.0
## How much of his stride is left while somebody hangs on him: 1 free, 0 none. Arms round a thigh shorten every step.
var stride_left := 1.0
var _power := 1.0
var _sure := 1.0
## The change of speed he is after now, in m/s2.
var wishes := Vector3.ZERO


func _init(who_place := "", inches := 74.0, pounds := 215.0, its := {}) -> void:
	place = who_place
	ratings = its
	weight = pounds * 0.4536
	size = inches * 0.0254 / 1.93
	wide = clampf(sqrt(weight / (95.0 * size)), 0.9, 1.3)
	x.resize(POINTS); prev.resize(POINTS); v.resize(POINTS)
	_goal.resize(POINTS); _goal_before.resize(POINTS); _goal_speed.resize(POINTS)
	for i in POINTS:
		mass.append(weight * SHARE[i])
		light.append(1.0 / (weight * SHARE[i]))
		ground.append(ROUND[i] * (wide if i in [0, 1, 9, 10] else 1.0))
	for i in range(0, BONES.size(), 2):
		long.append((STAND[BONES[i]] - STAND[BONES[i + 1]]).length() * size)
	for i in THICK.size():
		thick.append(THICK[i] * (wide if i != 3 else 1.0))
	learn()


func rating(key: String, other := 70.0) -> float:
	return float(ratings.get(key, other))


## What his ratings mean for his body. Every sport says that itself.
func learn() -> void:
	pass


func pounds() -> float:
	return weight / 0.4536


func stand_at(spot: Vector3, yaw: float) -> void:
	face = yaw
	_yaw = yaw
	_lean = lean
	_low = low
	want = Vector3.ZERO
	var turn := Basis(Vector3.UP, yaw)
	for i in POINTS:
		x[i] = spot + turn * (STAND[i] * size)
		v[i] = Vector3.ZERO
	look()
	_feet = Vector2(0, -OVER_FEET * size)
	_leant = Vector3.ZERO
	# Both feet go straight to their places.
	_shift = [1.0, 1.0]
	make_pose(1.0 / 60.0)
	# Straight into the pose that he starts in.
	var low_point := INF
	for i in POINTS:
		x[i] = spot + _goal[i]
		low_point = minf(low_point, x[i].y - ground[i])
	for i in POINTS:
		x[i].y -= low_point
		prev[i] = x[i]
	look()


## Works out where his middle is, how it moves, and how he is turned.
func look() -> void:
	middle = Vector3.ZERO
	speed = Vector3.ZERO
	for i in POINTS:
		middle += x[i] * SHARE[i]
		speed += v[i] * SHARE[i]
	var turning := Vector3.ZERO
	var xx := 0.0; var yy := 0.0; var zz := 0.0; var xy := 0.0; var xz := 0.0; var yz := 0.0
	for i in POINTS:
		var r := x[i] - middle
		var m := mass[i]
		turning += r.cross(v[i] - speed) * m
		xx += m * r.x * r.x; yy += m * r.y * r.y; zz += m * r.z * r.z
		xy += m * r.x * r.y; xz += m * r.x * r.z; yz += m * r.y * r.z
	_inertia = Basis(Vector3(yy + zz, -xy, -xz), Vector3(-xy, xx + zz, -yz), Vector3(-xz, -yz, xx + yy))
	_eased = _inertia.inverse()
	spin = _eased * turning
	var side := (x[3] - x[4]) + (x[9] - x[10])
	var up := (x[3] + x[4]) - (x[9] + x[10])
	side = side.normalized()
	up = (up - side * up.dot(side)).normalized()
	facing = Basis(side, up, side.cross(up))
	var rise := ((v[3] + v[4]) - (v[9] + v[10])) / ((x[3] + x[4]) - (x[9] + x[10])).length()
	var yaws := ((v[3] - v[4]) + (v[9] - v[10])) / ((x[3] - x[4]) + (x[9] - x[10])).length()
	trunk_spin = up.cross(rise) + up * up.dot(side.cross(yaws))


var _inertia := Basis.IDENTITY
var _eased := Basis.IDENTITY


func hips() -> Vector3:
	return (x[9] + x[10]) * 0.5


func chest() -> Vector3:
	return (x[3] + x[4]) * 0.5


func ahead() -> Vector3:
	return Vector3(sin(_yaw), 0, cos(_yaw))


## Works against somebody and stays in front of him: legs drive towards `way`, short steps keep him square to the other man.
func work(other: BseAthlete, way: Vector3, fast: float) -> void:
	var to := other.middle - middle
	to.y = 0.0
	var line := way.normalized()
	var aside := to - line * to.dot(line)
	want = line * fast + aside * 5.0 + (other.speed - line * other.speed.dot(line)) * Vector3(0.8, 0, 0.8)
	face = atan2(to.x, to.z)
	drives = true


## He throws himself at something: one push of the legs, and then he flies until he lands. `way` is level.
func dive(way: Vector3) -> void:
	if limp or flies >= 0.0 or not on_feet:
		return
	flies = 0.0
	flies_to = way.normalized()
	whips = 0.0


## A spot on the ground for a foot of somebody who stands, such as the step of a throw. INF leaves the foot to him.
var foot_to: Array[Vector3] = [Vector3.INF, Vector3.INF]


## He is off his feet: by a fall, or because he lets himself drop with all his weight on somebody he has hold of.
func goes_down(now: float) -> void:
	limp = true
	_falls.x = -1.0
	_lying = false
	swept = Vector3.ZERO
	flies = -1.0
	down_at = now
	hand_to = [Vector3.INF, Vector3.INF]
	foot_to = [Vector3.INF, Vector3.INF]
	whips = 0.0
	coils = 0.0
	elbows = Vector3.INF
	elbow_ways = [Vector3.INF, Vector3.INF]
	tilts = Vector3.ZERO
	_tilted = Vector3.ZERO
	grips = false


# --- Poses: from the middle of the hips on the ground, turned with where he looks ---

## Where his trunk leans besides his usual lean: a level direction in the world, as long as the angle in radians. A throw goes back with it
## and then over the front leg. ZERO for most of them.
var tilts := Vector3.ZERO
var _tilted := Vector3.ZERO
## What share of his lean a man gives up while he turns round; an estimate.
const COMES_UP := 0.65
## Above this speed, in m/s, nobody turns his back to where he runs, and so far he opens his hips instead, in radians; estimates.
const SPINS_BELOW := 3.5
const OPENS := 0.7
## How far his feet may turn ahead of his chest, in radians, and how fast he can take his chest from one lean to another, in radians a second.
const FEET_LEAD := 1.0
const LEANS_BY := 3.0
## How fast a trunk tips over like that, in radians a second; an estimate.
const TILTS_BY := 4.5


# --- A recorded movement as the baseline ---

## What he moves like now, or null for the poses made here; which moment of it; which way it goes, as a turn round the upright.
var clip: BseClip
var clip_at := 0.0
var clip_way := 0.0
## How much of it, from 0 to 1, and whether his legs follow it too. Feet that stand stay where they came down, whatever the clip's do.
var clip_share := 0.0
var clip_legs := false
## A body that heavy is a little behind what its muscles do, in seconds.
const CLIP_AHEAD := 0.035


## Called every step while it lasts.
func plays(what: BseClip, at: float, way: float, share: float, legs: bool) -> void:
	clip = what
	clip_at = at
	clip_way = way
	clip_share = clampf(share, 0.0, 1.0)
	clip_legs = legs
	var turned := clip.turns(at + CLIP_AHEAD)
	face = way - (turned.x + turned.y) * 0.5
	coils = (turned.x - turned.y) * clip_share
	whips = 12.0
	if legs:
		want = Basis(Vector3.UP, way) * clip.speed(at + CLIP_AHEAD) * (long[19] + long[21]) * clip_share


func clip_ends() -> void:
	if clip:
		clip = null
		clip_share = 0.0
		clip_legs = false
		coils = 0.0
		whips = 0.0


## Puts an arm where the clip has it. `share` of 0 leaves the hand where it was sent before.
func clip_arm(i: int, share: float, ahead_by := CLIP_AHEAD) -> void:
	var space := Basis(Vector3.UP, clip_way)
	var upper := space * clip.limb(clip_at + ahead_by, 2, i)
	var hand := x[3 + i] + upper * long[15 + i] + space * clip.limb(clip_at + ahead_by, 3, i) * long[17 + i]
	var usual := facing * _elbow_goes(i, facing)
	hand_to[i] = hand if share >= 1.0 or not hand_to[i].is_finite() else hand_to[i].lerp(hand, share)
	elbow_ways[i] = upper if share >= 1.0 else usual.normalized().slerp(upper, share)


## Where a foot is below his hip in the clip, in his own space.
func _clip_foot(i: int, turn: Basis) -> Vector3:
	var space := turn.inverse() * Basis(Vector3.UP, clip_way)
	var t := clip_at + CLIP_AHEAD
	return space * (clip.limb(t, 0, i) * long[19 + i] + clip.limb(t, 1, i) * long[21 + i])


## How high his hips are over the leg that carries him in the clip.
func _clip_high(turn: Basis) -> float:
	var high := 0.0
	var some := clip.stands_on(clip_at, 0) or clip.stands_on(clip_at, 1)
	for i in 2:
		if not some or clip.stands_on(clip_at, i):
			high = maxf(high, 0.09 - _clip_foot(i, turn).y)
	return high


## So far short of the foot ahead, in metres, his weight may come to rest and that foot still carries him.
const SHORT_OF := 0.22


func _clip_leg(i: int, turn: Basis) -> void:
	var under := Vector3(hips().x, 0, hips().z)
	var foot := _goal[9 + i] + _clip_foot(i, turn)
	foot.y = maxf(foot.y, 0.09)
	_shift[i] = -1.0
	_late[i] = Vector3.ZERO
	# The last foot only comes up when the other one carries him. Whoever falls away from that one keeps it on the ground.
	var carries := true
	if plant[i].is_finite():
		var there := x[14 - i] - x[13 + i]
		var along := Vector3(there.x, 0, there.z)
		if along.length() > 0.3 and plant[1 - i].is_finite():
			along = along.normalized()
			carries = (middle - x[14 - i]).dot(along) + speed.dot(along) * 0.33 > -SHORT_OF * size
	# It is up already and he falls back from the other one: he puts it down again behind him, whatever the clip does.
	var back := INF
	if not plant[i].is_finite() and plant[1 - i].is_finite() and not clip.stands_on(clip_at, i):
		var ahead_ := Vector3(sin(clip_way), 0, cos(clip_way))
		back = (middle - x[14 - i]).dot(ahead_) + speed.dot(ahead_) * 0.33
		if back < -SHORT_OF * size:
			carries = false
	if clip.stands_on(clip_at, i) or clip.stands_on(clip_at + CLIP_AHEAD, i) or not carries:
		if not plant[i].is_finite() and not carries and back < 0.0:
			var goes := middle + speed * 0.33
			foot = turn.inverse() * (Vector3(goes.x, 0.09, goes.z) - under)
		if not plant[i].is_finite() and x[13 + i].y < 0.13:
			plant[i] = Vector3(x[13 + i].x, 0.09, x[13 + i].z)
		if plant[i].is_finite():
			foot = turn.inverse() * (plant[i] - under)
	else:
		plant[i] = Vector3.INF
		foot = (turn.inverse() * (x[13 + i] - under)).lerp(foot, maxf(clip_share, 0.25))
	# The knee bends the way it does in the clip, seen from the line between hip and ankle. That line is another one here when the foot
	# stands somewhere else, so the way goes over with it.
	var line := _clip_foot(i, turn).normalized()
	var thigh := turn.inverse() * Basis(Vector3.UP, clip_way) * clip.limb(clip_at + CLIP_AHEAD, 0, i)
	var here := (foot - _goal[9 + i]).normalized()
	var out := Quaternion(line, here) * thigh.slide(line) if line.dot(here) > -0.9 else thigh.slide(here)
	out = _rolls_within((_goal[9] - _goal[10]).normalized(), here, out, i)
	var knee := _bend(_goal[9 + i], foot, long[19 + i], long[21 + i], out)
	_goal[11 + i] = knee[0]
	_goal[13 + i] = knee[1]


## How long he still comes up from his knee, in seconds at most, and how high his hips are when that is done.
var _stands_up := 0.0
const STANDS_UP := 1.2
const STANDS_UP_TO := 0.80


func make_pose(step: float) -> void:
	if limp:
		_stands_up = 0.0
		_leant = facing.y
		clip_ends()
		_twist = Vector4.ZERO
		_coil(step)
		return
	# Off one knee he first comes all the way up, and then he turns and goes.
	if _stands_up > 0.0:
		_stands_up = 0.0 if hips().y > STANDS_UP_TO * size and spin.length() < 2.0 else maxf(_stands_up - step, 0.0)
		if _stands_up <= 0.0:
			foot_to = [Vector3.INF, Vector3.INF]
		want = Vector3.ZERO
	# He turns round first, as fast as feet can.
	var most := (9.0 if speed.length() < 3.0 else 4.5) * turns_fast * step
	if whips > 0.0:
		most = whips * step
	elif flies < 0.0 and not plant[0].is_finite() and not plant[1].is_finite() and speed.length() > 1.0:
		# It takes a foot on the ground to turn round.
		most *= TURNS_IN_AIR
	# Out of a run hips and shoulders turn with the path: whoever turns them ahead of it has his feet beside him and goes over.
	var turns_to := face if _stands_up <= 0.0 else _yaw
	if speed.length() > 3.0 * turns_fast and want.length() > 2.0 and whips == 0.0 and absf(angle_difference(face, atan2(want.x, want.z))) < 0.5:
		var goes := atan2(speed.x, speed.z)
		turns_to = goes + clampf(angle_difference(goes, face), -LEADS, LEADS)
		# Whoever came sideways or backwards and already looks where he wants to go doesn't turn away from it first.
		if absf(angle_difference(_yaw, face)) < absf(angle_difference(turns_to, face)):
			turns_to = _yaw
	# At a run nobody spins round and goes on backwards: until he is slow enough he only opens his hips that way.
	if speed.length() > SPINS_BELOW and whips == 0.0 and flies < 0.0 and want.dot(speed) > 0.0:
		var goes := atan2(speed.x, speed.z)
		if absf(angle_difference(goes, _yaw)) < OPENS + 0.2 and absf(angle_difference(goes, turns_to)) > 1.9:
			turns_to = goes + clampf(angle_difference(goes, turns_to), -OPENS, OPENS)
	# Short steps sideways only carry him so fast. Faster than that he opens his hips into the run, and only his eyes stay where they were.
	if speed.length() > SIDEWAYS_TO.x and whips == 0.0 and flies < 0.0 and want.dot(speed) > 0.0:
		var goes := atan2(speed.x, speed.z)
		var off := angle_difference(goes, turns_to)
		if absf(off) > SIDEWAYS_TO_OPEN and absf(off) < 2.1:
			turns_to = goes + signf(off) * lerpf(absf(off), SIDEWAYS_TO_OPEN, smoothstep(SIDEWAYS_TO.x, SIDEWAYS_TO.y, speed.length()))
	var turned := clampf(angle_difference(_yaw, turns_to), -most, most)
	# His feet don't turn away from under a chest that can't follow as fast.
	var looks := facing.y + facing.z
	if whips == 0.0 and Vector2(looks.x, looks.z).length() > 0.3:
		var ahead_by := angle_difference(atan2(looks.x, looks.z), _yaw)
		if turned > 0.0:
			turned = clampf(FEET_LEAD - ahead_by, 0.0, turned)
		else:
			turned = -clampf(FEET_LEAD + ahead_by, 0.0, -turned)
	if whips == 0.0 and flies < 0.0 and speed.length() > 1.5:
		turned = _as_far_as_his_legs_cross(turned)
	_yaw = wrapf(_yaw + turned, -PI, PI)
	var turn := Basis(Vector3.UP, _yaw)
	var way := turn.inverse() * Vector3(speed.x, 0, speed.z)
	var pace := way.length()
	# Hips and shoulders turn against each other with every stride, and the chest sways over the foot that carries him.
	_twist = Vector4.ZERO
	if _strides > 0.0:
		_twist = _gait.trunk(phase + TWISTS_EARLY) * Vector4(SWAYS, SWAYS, 1, 1) * _strides * lerpf(TWISTS.x, TWISTS.y, smoothstep(3.0, 8.0, pace))
	_waits(step, pace)
	_coil(step)
	# Whoever turns round comes up first and goes down again on the other side.
	var comes_up := 1.0 - COMES_UP * smoothstep(0.7, 1.8, absf(angle_difference(_yaw, turns_to))) * float(flies < 0.0 and not drives)
	_lean = move_toward(_lean, lean * comes_up, (DIPS.x if dips else 2.6 if flies < 0.0 else 6.0) * step)
	_low = move_toward(_low, low, (DIPS.y if dips else 0.9) * step)
	# The faster he already is, the more upright he runs. What leans him into a start comes with the push, below.
	var leans := _lean * (1.0 - UPRIGHT * smoothstep(0.5, 0.95, pace / maxf(top, 1.0)) * float(not drives) * (1.0 - pads_down))
	# Into a start, a stop or a cut, as far as that takes.
	var own_wish := turn.inverse() * wishes
	if drives:
		own_wish *= 0.25
	own_wish *= 1.0 - stands_tall
	_into = _into.lerp(Vector2(own_wish.x, own_wish.z) / G, 1.0 - exp(-4.0 * step))
	# Whoever looks aside while he runs still leans into where he runs, not into where he looks.
	var toward := Vector3(0, 0, 1)
	if pace > 2.0 and not drives:
		toward = toward.slerp(way / pace, clampf((pace - 2.0) * 0.4, 0.0, 1.0) * smoothstep(-0.95, -0.30, way.z / pace))
	# Nobody changes from one lean to another at once: he comes up and goes over to the other side.
	_leans_to = _leans_to.lerp(toward, 1.0 - exp(-LEANS_OVER * step))
	leans *= minf(_leans_to.length(), 1.0)
	toward = _leans_to.normalized() if _leans_to.length() > 0.05 else Vector3(0, 0, 1)
	# Whoever stops keeps his chest up and sits down into it: only his feet go ahead of him.
	var stops := maxf(-_into.y, 0.0)
	var runs := _runs()
	# That holds for whichever way he was going: a chest that leans on past feet that stop takes him over them.
	var slows := maxf(stops, -(_into.x * way.x + _into.y * way.z) / pace * smoothstep(1.0, 2.5, pace)) if pace > 1.0 else stops
	leans *= 1.0 - STOPS_UPRIGHT * smoothstep(0.10, 0.45, slows) * float(runs)
	# Sideways a hip gives far less than ahead, so he hardly leans that way.
	if runs:
		leans *= 1.0 - LEANS_SIDE * absf(toward.x)
	var tips := Basis(Vector3.BACK, -_into.x * 0.55) * Basis(Vector3.RIGHT, _into.y * 0.55 if _into.y > 0.0 else stops * (BOWS if runs else BRACES)) * Basis(Vector3.UP.cross(toward).normalized(), leans)
	tips = tips * Basis(Vector3.BACK, -_twist.x) * Basis(Vector3.RIGHT, _twist.y)
	if tilts != Vector3.ZERO or _tilted != Vector3.ZERO:
		_tilted = _tilted.move_toward(tilts, TILTS_BY * step)
		if _tilted.length() > 0.001:
			tips = Basis(Vector3.UP.cross(turn.inverse() * _tilted).normalized(), _tilted.length()) * tips
	if clip:
		var ups := (turn.inverse() * Basis(Vector3.UP, clip_way) * clip.up(clip_at + CLIP_AHEAD)).normalized()
		tips = Basis(tips.get_rotation_quaternion().slerp(Quaternion(Vector3.UP, ups), clip_share))
	# A chest is heavy: it goes from one lean to the other no faster than his back can take it there.
	var leant := turn * tips.y
	if _leant != Vector3.ZERO and whips == 0.0 and flies < 0.0 and not clip and tilts == Vector3.ZERO:
		var apart := _leant.angle_to(leant)
		if apart > LEANS_BY * step:
			var slower := _leant.slerp(leant, LEANS_BY * step / apart).normalized()
			tips = turn.inverse() * (Basis(Quaternion(leant, slower)) * (turn * tips))
			leant = slower
	_leant = leant
	# To start, stop or cut hard he sinks, or his feet wouldn't reach far enough from under him.
	var high := 1.06 * _low * size * (1.0 - minf(_into.length() * 0.26 + stops * 0.04, 0.15 + stops * 0.04))
	if not drives:
		high -= WALK_SINKS * size * smoothstep(0.4, 0.9, pace) * smoothstep(2.8, 2.1, pace)
	# A long step takes him down: his hips are never higher than both legs reach the ground.
	var most_high := high
	for i in 2:
		if foot_to[i].is_finite():
			var far := Vector2(foot_to[i].x - hips().x, foot_to[i].z - hips().z).length()
			var leg := (long[19 + i] + long[21 + i]) * 0.97
			most_high = minf(most_high, 0.09 + sqrt(maxf(leg * leg - far * far, 0.60 * leg * leg)))
	# Not at once: whoever only pulls up his legs is in the air.
	_sinks = move_toward(_sinks, high - most_high, SINKS_BY * step)
	high -= _sinks
	# Out of a low run he comes up over several steps. Any faster is a hop, and the next foot wouldn't reach the ground.
	if pace > 2.0 and not drives and flies < 0.0 and _high_was > 0.0:
		high = minf(high, _high_was + COMES_UP_BY * step)
	_high_was = high
	if clip_legs:
		high = lerpf(high, _clip_high(turn), clip_share)
	var hip := Vector3(0, high, 0)
	for i: int in [0, 1, 2, 3, 4, 9, 10]:
		var half := 0.0 if i == 2 else _coiled * (0.5 if i in [1, 3, 4] else -0.5) - (_twist.z + _twist.w) * 0.5 * WHOLE
		_goal[i] = hip + tips * ((STAND[i] - Vector3(0, 1.06, 0)).rotated(Vector3.UP, half) * size)
	# He keeps his eyes ahead as far as a neck goes back.
	_goal[2] = _goal[1] + Basis(Vector3.RIGHT, maxf(leans * 0.45, leans - 0.70)) * ((STAND[2] - STAND[1]) * size)
	# Legs: one foot stands still on the ground while the body goes over it, the other swings.
	var rate := clampf(1.15 + pace * 0.115, 1.15, 2.25)
	# 250 ms on the ground at a jog, an eighth at 7 m/s, a tenth in a sprint.
	var stands := clampf(0.62 - pace * 0.052, 0.21, 0.62)
	# Who walks takes his time and has both feet down in between.
	var walks := smoothstep(2.6, 1.9, pace) * smoothstep(0.62, 0.85, way.z / maxf(pace, 0.1)) * float(not drives)
	rate = lerpf(rate, _by_pace(pace, WALK_RATES), walks)
	stands = lerpf(stands, _by_pace(pace, WALK_STANDS), walks)
	# Backwards a leg doesn't reach far: short steps, and many of them.
	var pedals := smoothstep(-0.55, -0.85, way.z / maxf(pace, 0.1)) * smoothstep(0.3, 1.0, pace) * float(not drives)
	rate = lerpf(rate, maxf(rate, PEDALS), pedals)
	stands = lerpf(stands, minf(stands, PEDAL_STANDS), pedals)
	var moves := smoothstep(0.25, 0.7, pace)
	# Out of a start the steps are quick and short: his feet are behind him to push, and one that stayed down as long as usual would end
	# up a whole leg behind.
	var starts := smoothstep(0.10, 0.35, _into.y) * smoothstep(1.0, 3.0, pace) * float(not drives)
	rate = lerpf(rate, maxf(rate, STARTS_RATE), starts)
	var behind := maxf(-_feet.y, 0.0)
	if not drives and behind > 0.0 and pace > 1.0:
		var longest := maxf(LEAVES_AT * size - behind, 0.20 * size) * 2.0
		stands = minf(stands, maxf(longest * rate / pace, 0.14))
	# Whoever stops or cuts hard chops his steps: low, quick, and a foot on the ground nearly all the time.
	var chops := 0.0
	if pace > 1.0 and not drives:
		var against := -(_into.x * way.x + _into.y * way.z) / pace
		var across := absf(_into.x * way.z - _into.y * way.x) / pace
		# A bend or a little less speed is still running: people do that in full stride.
		chops = maxf(smoothstep(CHOPS[0], CHOPS[1], against), smoothstep(CUTS[0], CUTS[1], across))
	_chops = move_toward(_chops, chops, CHOPS_IN * step) if not drives else 0.0
	chops = _chops
	if chops > 0.0:
		rate = lerpf(rate, maxf(rate, CHOP_RATE), chops)
		# A foot can't stay down longer than his leg reaches back and ahead.
		stands = lerpf(stands, clampf(1.10 * size * rate / maxf(pace, 0.1), stands, 0.62), chops)
	if drives:
		rate = 2.6
		stands = 0.55
		moves = 1.0
	var stands_still := (pace < 0.5 or pace < 2.0 and foot_to[0].is_finite()) and not drives
	if stands_still:
		moves = 0.0
	phase = fposmod(phase + rate * step, 1.0)
	var like_real := 0.0
	var heads := way.z / pace if pace > 0.1 else 1.0
	var goes := strides if heads > 0.62 else back_strides if heads < -0.62 else side_strides
	var fits := smoothstep(0.62, 0.85, absf(heads)) if goes != side_strides else smoothstep(0.38, 0.62, sqrt(maxf(1.0 - heads * heads, 0.0))) * smoothstep(0.62, 0.45, absf(heads))
	if not (clip or drives or stands_still) and pace > 0.5:
		like_real = (smoothstep(0.5, 0.9, pace) if goes == strides else smoothstep(1.0, 2.0, pace)) * fits * (1.0 - chops * (1.0 - CHOP_KEEPS))
	if goes != _gait:
		# From one way of going to another the recorded part first goes away, so that no leg jumps.
		like_real = 0.0
		if _strides < 0.05:
			_gait = goes
	_gait.mirror = _gait == side_strides and way.x < 0.0
	_strides = move_toward(_strides, like_real, 5.0 * step)
	# Arms swing on when the steps get short.
	_swings = move_toward(_swings, smoothstep(0.5, 1.1, pace) * float(not (clip or drives or stands_still)), 4.0 * step)
	var further := 1.0
	if _strides > 0.0:
		var legs := long[19] + long[21]
		_gait.pick(pace / legs)
		further = clampf(pace / 5.0, 1.0, SWINGS_MORE)
	for i in 2:
		var at := fposmod(phase + i * 0.5, 1.0)
		var half := (pace if pace > 0.6 or not drives else 0.6) * stands / rate * 0.5
		half = minf(half, 0.55 * size)
		var along := 0.0
		var lift := 0.0
		var ahead := 0.0
		if at < stands:
			along = lerpf(half, -half, at / stands)
		else:
			var k := (at - stands) / (1.0 - stands)
			along = lerpf(-half, half, smoothstep(0.0, 1.0, k))
			# Before it lands a foot is pulled back already, so that it meets the ground about as fast as the ground goes by under him.
			along += PULLS_BACK * 2.0 * half * (1.0 - stands) / stands * k * k * (1.0 - k) * clampf(pace / 3.0, 0.0, 1.0)
			# He picks it up at once and sets it down from above: a foot that goes forwards low scrapes over the ground.
			lift = _picks_up(k) * maxf((0.05 + 0.030 * pace) * (0.5 if drives else 1.0 - 0.35 * chops), CLEARS)
			if _strides > 0.0:
				# The way a real foot goes: the heel up behind him first, then under him, then out with the shin. From where this one
				# left the ground to where it is going to land.
				var thigh_part := long[19 + i] / (long[19 + i] + long[21 + i])
				var legs := long[19 + i] + long[21 + i]
				var off := _gait.swing(0.0, i, thigh_part)
				var on := _gait.swing(1.0, i, thigh_part)
				var high_at := _gait.swing(k, i, thigh_part).y - lerpf(off.y, on.y, k)
				k = _sooner(k, COMES_EARLY * rate / (1.0 - stands) * _strides)
				var now := _gait.swing(k, i, thigh_part)
				ahead = DRIVES_AHEAD * sin(k * PI) * _strides * float(_gait == strides)
				# Along the way he goes: the recorded ones went straight ahead, straight back or straight to the side.
				var line := Vector3(0, 0, 1) if _gait == strides else Vector3(0, 0, -1) if _gait == back_strides else Vector3(signf(way.x), 0, 0)
				var real := -half + (now - off).dot(line) / maxf((on - off).dot(line), 0.2) * 2.0 * half
				var up := maxf(high_at * legs * further * (1.0 - CHOPS_LOW * chops), _picks_up(k) * CLEARS * (1.0 - 0.35 * chops))
				along = lerpf(along, real, _strides)
				lift = lerpf(lift, up, _strides)
		var dir := way / pace if pace > 0.2 else Vector3(0, 0, 1)
		var apart := (0.10 if pace > 4.0 else 0.17) + (0.05 if low < 0.85 else 0.0)
		if _gait == side_strides:
			# Sideways the feet stay apart: the one that follows comes up to the other and never crosses it.
			apart = lerpf(apart, SHUFFLES, _strides)
		var foot := Vector3((1.0 - 2.0 * i) * apart * size, 0.09, 0) + (dir * along + Vector3(0, lift, 0)) * moves
		foot += foot_set(i)
		foot += Vector3(_beside(i, foot.x), 0, _feet.y * (1.0 - ahead if _feet.y < 0.0 else 1.0))
		if stands_still and foot_to[i].is_finite():
			foot = turn.inverse() * (foot_to[i] - Vector3(hips().x, 0, hips().z))
			foot.y = 0.09
		if clip_legs:
			_clip_leg(i, turn)
			continue
		if pace > 2.5 and flies < 0.0 and at >= stands and not foot_to[i].is_finite():
			# Further across than this a leg no longer gets down to the ground before the other one has to leave it.
			var side := 1.0 - 2.0 * i
			foot.x = side * maxf(foot.x * side, -SETS_ACROSS * size)
		_leg(i, _stood(i, foot, turn, step, stands_still, at < stands, clampf((at - stands) / (1.0 - stands), 0.0, 1.0)))
		if _strides > 0.0 and at >= stands and _shift[i] < 0.0:
			_folds(i, _sooner((at - stands) / (1.0 - stands), COMES_EARLY * rate / (1.0 - stands)), dir)
		if at >= stands and _shift[i] < 0.0 and pace > 1.0 and not plant[i].is_finite():
			_goes_round(i, turn, dir)
		_steady(i, step, pace, clampf((at - stands) / (1.0 - stands), 0.0, 1.0))
		_ankle(i, clampf((at - stands) / (1.0 - stands), 0.0, 1.0))
	_arms(turn, pace, tips)
	_hips_then = hips()
	_goal_high = 0.0
	_trunk_goal = turn * tips
	var unturn := tips.inverse()
	for i in POINTS:
		_goal_high += _goal[i].y * SHARE[i]
		# How fast a limb moves in the pose: arms as the trunk sees it, for turning the trunk is another muscle's work.
		var own := unturn * (_goal[i] - hip) if i < 11 else _goal[i] - hip
		_goal_speed[i] = (_trunk_goal if i < 11 else turn) * ((own - _goal_before[i]) / step).limit_length(14.0)
		_goal_before[i] = own
		_goal[i] = turn * _goal[i]
	# A foot that is down stands still on the ground from the first moment, however fast the rest of him goes on.
	for i in 2:
		if plant[i].is_finite():
			_goal_speed[13 + i] = Vector3(-speed.x, _goal_speed[13 + i].y, -speed.z)


## How real runners move their legs and arms, and how much of that there is in what he does now: nothing when he stands, backs up, goes
## sideways, chops his steps or plays a clip.
var strides := _ahead(true)
var back_strides := BseGait.from_file((BseGait as Script).resource_path.get_base_dir() + "/clips/ways.json", "back")
var side_strides := BseGait.from_file((BseGait as Script).resource_path.get_base_dir() + "/clips/ways.json", "side")
## The recordings that know what hands and feet do in a run.
var run_ends := _ahead(false)


## Straight ahead from a walk to a sprint; `runs` with the runners, otherwise with the recordings that know hands and feet.
static func _ahead(runs: bool) -> BseGait:
	var folder: String = (BseGait as Script).resource_path.get_base_dir() + "/clips/"
	var slow := BseGait.from_file(folder + "ways.json", "ahead")
	var parts := [[slow, 0, WALKS[0]], [slow, 0, WALKS[1]], [slow, 1, WALKS[2]]]
	if not runs:
		return BseGait.joined("ahead with its ends", parts + [[slow, 2, 2.9]])
	var fast := BseGait.from_file(folder + "run.json")
	return BseGait.joined("ahead", parts + [[fast, 0, 3.4], [fast, 1, 4.27], [fast, 2, 5.1]])


## He walks up to the second of these speeds and jogs from the third on, in lengths of the leg a second: people change at about 2 m/s.
const WALKS := [0.87, 1.75, 2.35]
## Strides a second and the share of one a foot is down, for a slow walk, a brisk one and a jog, at so many metres a second: a brisk walk
## is known to take just under one stride a second with each foot down for three fifths of it.
static var WALK_PACES := [0.8, 1.4, 2.3]
static var WALK_RATES := [0.76, 1.0, 1.36]
static var WALK_STANDS := [0.65, 0.58, 0.46]
## How much lower his hips are for the longest walking steps, in metres for a man of 1.93 m.
static var WALK_SINKS := 0.035


static func _by_pace(pace: float, what: Array) -> float:
	return lerpf(what[0], what[1], inverse_lerp(WALK_PACES[0], WALK_PACES[1], maxf(pace, 0.5))) if pace < WALK_PACES[1] else lerpf(what[1], what[2], clampf(inverse_lerp(WALK_PACES[1], WALK_PACES[2], pace), 0.0, 1.0))
var _gait := strides
var _strides := 0.0
var _swings := 0.0
## How far to the side each foot is from his middle when he shuffles, in metres for a man of 1.93 m: from the recording.
const SHUFFLES := 0.30
## For the picture: how far the toes of each foot hang against the shin while it is in the air, in radians from how he stands, or INF.
var hangs: Array[float] = [INF, INF]
## How he stands: the line from the ankle to the ball of the foot goes down by so much. And how hard he pushes off over his toes: from film
## of sprinters, whose foot is stretched by 25 to 30 degrees when it leaves the ground; the recorded joggers do less.
const STANDS_AT := 0.47
const STRETCHES := 0.38


## A foot is stretched when it leaves the ground, then the toes come up so that it clears the ground.
func _ankle(i: int, share: float) -> void:
	if _strides <= 0.0 or share <= 0.0:
		hangs[i] = INF
		return
	var from := run_ends if _gait == strides else _gait
	if _gait == strides:
		from.pick(speed.length() / (long[19] + long[21]))
	var real := from.foot(lerpf(from.stand(), 1.0, share) + 0.5 * i, 0, i) - STANDS_AT
	hangs[i] = lerpf(0.30, real + STRETCHES * (1.0 - smoothstep(0.0, 0.45, share)), _strides)
## Recorded runners did 5 m/s. Somebody faster swings further, up to this many times as far.
const SWINGS_MORE := 1.35
## The share of his lean he gives up towards top speed, how long before its time a leg starts to come through (muscles need that long to
## bring it), and how much less than the other foot it stays behind him while he speeds up: the knee drives ahead.
const UPRIGHT := 0.5
## Strides a second out of a start, and how far behind his hips a foot leaves the ground at the latest, in metres for a man of 1.93 m.
const STARTS_RATE := 2.3
const LEAVES_AT := 0.62
const COMES_EARLY := 0.035
const DRIVES_AHEAD := 0.7
## The middle of the swing of an upper arm (how far behind him), how much wider these players swing than the recorded joggers,
## and how much of the lean of his trunk goes into his arms. Estimates from sprinters on film.
const ARMS_MIDDLE := -0.40
const ARMS_MORE := 1.35
const ARMS_LEAN := 0.35
## From how hard a stop on, in g, he chops his steps, and from where on fully; the same for a cut. People run a bend of half their weight in
## full stride, and only break it up for a real cut.
const CHOPS := [0.20, 0.50]
const CUTS := [0.20, 0.50]
## Strides a second when he chops, how much of the recorded stride is left then, and how fast he goes over to that, in shares a second.
## A hard stop takes four to five steps a second on film, not six.
const CHOP_RATE := 2.35
const CHOP_KEEPS := 0.6
const CHOPS_IN := 4.0
## How much of the height of a running step is gone when he chops. Players who stop or cut keep their feet close to the ground.
const CHOPS_LOW := 0.7
## How much of the arms of somebody in a rush a man has who runs hard.
const RUSHES := 0.65


## Whether an arm swings as it likes now: a sport says no for one that carries something.
func arm_swings(_i: int) -> bool:
	return pose == "run" or pose == "ready"


## He is on his own way, with nobody to hold up. Who braces himself against another man needs his weight into him instead.
func _runs() -> bool:
	return not drives and not braces()


## He holds somebody up just now, or is about to.
func braces() -> bool:
	return false


## How much he swings them at this speed: somebody who waits for what comes has his hands ready, and uses them to run when he has to run.
func swings_by(pace: float) -> float:
	return smoothstep(2.5, 4.5, pace) if pose == "ready" else 1.0


## How far over to the other side of him a foot may stand when he turns on it, in metres for a man of 1.93 m.
const CROSSES_MOST := 0.24


## A foot that is down stays where it is while he turns, and so it comes to stand across under him. A hip lets it do that only so far:
## then his hips wait for the next step. Turned on by force, the leg would lever his trunk over.
func _as_far_as_his_legs_cross(turned: float) -> float:
	var goes := Basis(Vector3.UP, _yaw + turned)
	for i in 2:
		if not plant[i].is_finite() or _shift[i] >= 0.0:
			continue
		var off := Vector3(plant[i].x - hips().x, 0, plant[i].z - hips().z)
		var out := 1.0 - 2.0 * i
		var was := off.dot(Basis(Vector3.UP, _yaw).x) * out
		var now := off.dot(goes.x) * out
		var most := -CROSSES_MOST * size
		if now < most and now < was:
			turned *= clampf((was - most) / (was - now), 0.0, 1.0)
			goes = Basis(Vector3.UP, _yaw + turned)
	return turned


## How far a foot goes across to the other side of him when he has to step sideways under a push, in metres for a man of 1.93 m.
const CROSSES := 0.12


## How far to the side foot `i` goes for a push, when it would be at `there` without one. The outside foot steps out as far as the push
## needs; the inside one stays under him. Put across just as far, it would pull its thigh up against the end of what his hip allows,
## and that lever throws his trunk over: he fell on his face in a cut that nobody touched him in.
func _beside(i: int, there: float) -> float:
	var out := 1.0 - 2.0 * i
	var goes := _feet.x * out
	return maxf(goes, minf(-CROSSES * size - there * out, 0.0)) * out


## How much of the ground's speed a foot has when it lands, from 0 to 1.
const PULLS_BACK := 1.0


## Where a foot goes that would like to be at `foot` in his own space. One on the ground stays where it came down.
func _stood(i: int, foot: Vector3, turn: Basis, step: float, still: bool, down: bool, swung: float) -> Vector3:
	var under := Vector3(hips().x, 0, hips().z)
	if _shift[i] >= 0.0:
		_shift[i] += step / (SHIFT if still else lerpf(CATCH_UP[0], CATCH_UP[1], smoothstep(2.5, 6.0, speed.length())))
		_late[i] = Vector3.ZERO
		if _shift[i] > LANDS and x[13 + i].y < TOUCHES and x[13 + i].y < _foot_was[i]:
			# It is down: the step is over where it landed.
			_shift[i] = -1.0
			plant[i] = Vector3(x[13 + i].x, 0.09, x[13 + i].z)
			_late[i] = turn.inverse() * (plant[i] - under) - foot
			_late[i].y = 0.0
			_foot_was[i] = x[13 + i].y
			var lands := turn.inverse() * (plant[i] - under)
			lands.y = foot.y if still else 0.09
			return lands
		_foot_was[i] = x[13 + i].y
		if _shift[i] >= 1.0:
			_shift[i] = -1.0
			if still:
				plant[i] = under + turn * foot
			return foot
		return (turn.inverse() * (_shift_from[i] - under)).lerp(foot, smoothstep(0.0, 1.0, minf(_shift[i] * 1.15, 1.0))) + Vector3(0, sin(clampf(_shift[i], 0.0, 1.0) * PI) * STEPS_HIGH, 0)
	if still:
		_late[i] = Vector3.ZERO
		if not plant[i].is_finite():
			plant[i] = Vector3(x[13 + i].x, 0.09, x[13 + i].z)
		var stays := turn.inverse() * (plant[i] - under)
		stays.y = foot.y
		# Somebody who has just stopped with his weight beside his feet steps under it; whoever stands well leaves them where they are.
		var over := Vector2(sin(_yaw), cos(_yaw)) * OVER_FEET * size
		var beside := (Vector2(middle.x - (x[13].x + x[14].x) * 0.5, middle.z - (x[13].z + x[14].z) * 0.5) - over).length()
		var near_enough := 0.12 if foot_to[i].is_finite() or beside < 0.07 * size else 0.05
		if stays.distance_to(foot) > near_enough * size and _shift[1 - i] < 0.0:
			_shift[i] = 0.0
			_shift_from[i] = plant[i]
			plant[i] = Vector3.INF
		return stays
	if plant[i].is_finite() and x[13 + i].y > OFF_GROUND * size:
		# It has left the ground, whatever he meant it to do. Nothing holds it there any more.
		plant[i] = Vector3.INF
		down = false
	if not down and swung > lerpf(LANDS_WALKING, LANDS, smoothstep(2.5, 4.0, speed.length())) and (plant[i].is_finite() or x[13 + i].y < TOUCHES and x[13 + i].y < _foot_was[i]):
		# It came down a little before its time. It stands where it landed; nobody drags it on along the ground.
		down = true
		foot.y = minf(foot.y, 0.09)
	if not down and plant[i].is_finite() and not plant[1 - i].is_finite() and (speed.length() < RUNS_FROM or (tilt > OFF_BALANCE or _strides < IN_STRIDE) and speed.length() < RUNS_FROM * 2.0 and x[9 + i].distance_to(plant[i]) < (long[19 + i] + long[21 + i]) * 0.99):
		# Only who runs has both feet off the ground. Starting and walking, and whenever he tips or changes his way of going, the last foot
		# waits until the other one is down.
		down = true
		foot.y = minf(foot.y, 0.09)
	_foot_was[i] = x[13 + i].y
	if not down:
		plant[i] = Vector3.INF
		return foot + _late[i] * (1.0 - smoothstep(0.0, 0.7, swung))
	if not plant[i].is_finite():
		if x[13 + i].y > 0.125:
			return foot
		plant[i] = Vector3(x[13 + i].x, 0.09, x[13 + i].z)
	var off := turn.inverse() * (plant[i] - under) - foot
	off.y = 0.0
	if _strains[i] > STRAINS or off.length() > FAR_OFF * size * (1.0 - 0.4 * _chops) or x[9 + i].distance_to(plant[i]) > (long[19 + i] + long[21 + i]) * 1.02:
		# Too far for his leg: he takes a quick step, or slips when the other foot isn't down either.
		# Never with the other one in the air: nothing would carry him.
		if plant[1 - i].is_finite() or _shift[1 - i] < 0.0 and x[14 - i].y < OTHER_LOW:
			_shift[i] = 0.0
			_shift_from[i] = plant[i]
			plant[i] = Vector3.INF
			return foot + off
		if speed.length() > RUNS_FROM * 1.4 and (turn * off).dot(speed) < 0.0:
			# Behind a runner it has done its work: he lifts it, and is in the air for a moment as in every stride. He doesn't drag it after him.
			plant[i] = Vector3.INF
			return foot + off
		off = off.limit_length(FAR_OFF * size)
		plant[i] = under + turn * (foot + off)
		plant[i].y = 0.09
	_late[i] = off
	return foot + off


## How much of its length a leg that steps uses at most.
const LEG_OUT := 0.985


## A step goes no farther than where the leg still gets down to the ground: what is too far is taken off its length, never off how low it is.
func _in_reach(from: Vector3, foot: Vector3, most: float) -> Vector3:
	if from.distance_squared_to(foot) <= most * most:
		return foot
	var deep := minf(from.y - foot.y, most)
	var flat := Vector3(foot.x - from.x, 0, foot.z - from.z).limit_length(sqrt(maxf(most * most - deep * deep, 0.0)))
	return Vector3(from.x, from.y - deep, from.z) + flat


func _leg(side: int, foot: Vector3) -> void:
	var from := _goal[9 + side]
	var one := long[19 + side]
	var two := long[21 + side]
	foot = _in_reach(from, foot, (one + two) * LEG_OUT)
	var knee := _bend(from, foot, one, two, Vector3((0.25 if low < 0.85 else 0.1) * (1 - 2 * side), 0.1, 1.0))
	_goal[11 + side] = knee[0]
	_goal[13 + side] = knee[1]


## A leg in the air bends as a real one does: the knee folds first and the heel comes up under him, then the thigh drives ahead and the
## shin swings out. Near the ground the foot goes where the step needs it.
func _folds(i: int, share: float, dir: Vector3) -> void:
	# In the short steps of a stop or a cut the foot stays low: there is no time to bring the heel up, and nobody does.
	var much := _strides * (1.0 - CHOPS_LOW * _chops) * smoothstep(0.0, 0.22, share) * (1.0 - smoothstep(0.72, 0.95, share))
	if much <= 0.0:
		return
	var at := lerpf(_gait.stand(), 1.0, share) + 0.5 * i
	# Who runs ahead turns his hips where he goes, the others look ahead and go elsewhere.
	var out := Basis(Vector3.UP, atan2(dir.x, dir.z)) if _gait == strides else Basis.IDENTITY
	var thigh := out * _gait.limb(at, 0, i)
	var shin := out * _gait.limb(at, 1, i)
	var knee := _goal[9 + i] + _goal[9 + i].direction_to(_goal[11 + i]).slerp(thigh, much) * long[19 + i]
	var foot := knee + _goal[11 + i].direction_to(_goal[13 + i]).slerp(shin, much) * long[21 + i]
	foot.y = _at_least(foot.y, minf(_goal[13 + i].y, 0.09 + CLEARS), 0.02)
	# Whoever runs lower than the recorded ones bends his knee more, so that his foot still goes by the other leg as high as theirs.
	var legs := long[19 + i] + long[21 + i]
	var higher := (_gait.high(at) * legs + _gait.limb(at, 0, i).y * long[19 + i] + _gait.limb(at, 1, i).y * long[21 + i] + 0.09 - foot.y) * much
	if higher > 0.0:
		# Comes in softly and ends softly: nothing in a swinging leg starts from one moment to the next.
		foot.y += 0.20 * (1.0 - exp(-higher * higher / (higher + 0.02) / 0.20))
		knee = _bend(_goal[9 + i], foot, long[19 + i], long[21 + i], knee - _goal[9 + i])[0]
	_goal[11 + i] = knee
	_goal[13 + i] = foot


## After a crossed step the other leg stands in the way of the one that comes through: it swings round the outside of it. Straight on, it
## would get caught behind it, and he would fall over his own feet.
const PASSES_BY := 0.17
## How far past his middle a running man sets a foot across, in metres for a man of 1.93 m; an estimate.
const SETS_ACROSS := 0.24

func _goes_round(i: int, turn: Basis, dir: Vector3) -> void:
	var root := Vector3(hips().x, 0, hips().z)
	var mine := turn.inverse() * (x[13 + i] - root)
	var other := turn.inverse() * (x[14 - i] - root)
	# Straight to the side there is no outside to go round.
	var to_pass := smoothstep(0.22, 0.05, (mine - other).dot(dir)) * smoothstep(0.15, 0.45, absf(dir.z))
	if to_pass <= 0.0:
		return
	# Round its own side, whether he goes ahead or backwards.
	var aside := Vector3.UP.cross(dir) * (1.0 - 2.0 * i) * (1.0 if dir.z > 0.0 else -1.0)
	var foot := _goal[13 + i]
	var short := PASSES_BY * size - (foot - other).dot(aside)
	if short <= 0.0:
		return
	foot += aside * minf(short * to_pass, 0.45)
	var knee := _bend(_goal[9 + i], foot, long[19 + i], long[21 + i], _goal[11 + i] - _goal[9 + i] + aside * short * 0.3)
	_goal[11 + i] = knee[0]
	_goal[13 + i] = knee[1]


## Where a foot in the air was last meant to be and how fast it went there, in his own space.
var _foot_goal: Array[Vector3] = [Vector3.INF, Vector3.INF]
var _foot_goes: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
## How much of a new place, and of a new speed, a swinging leg takes over at once. A leg weighs something: when the step changes, its way
## bends to the new place. An even swing goes through as it is.
const FOOT_TAKES := 0.42
const FOOT_TURNS := 0.12


## `swung` is how far through its swing it is: where it comes down has to catch his weight, so there it goes just where it is needed.
func _steady(i: int, step: float, pace: float, swung: float) -> void:
	var foot := _goal[13 + i]
	var takes: float = lerpf(FOOT_TAKES, 1.0, smoothstep(0.25, 0.60, swung))
	if _shift[i] >= 0.0:
		takes = maxf(takes, 0.8)
	if plant[i].is_finite() or pace < 0.5 or not _foot_goal[i].is_finite():
		_foot_goes[i] = Vector3.ZERO if not _foot_goal[i].is_finite() else ((foot - _foot_goal[i]) / step).limit_length(14.0)
		_foot_goal[i] = foot
		return
	var due := _foot_goal[i] + _foot_goes[i] * step
	var off := foot - due
	var now := due + off * takes
	_foot_goes[i] = (_foot_goes[i] + off * (FOOT_TURNS / step)).limit_length(18.0)
	now.y = maxf(now.y, 0.09)
	_foot_goal[i] = now
	var out := _goal[11 + i] - _goal[9 + i]
	var knee := _bend(_goal[9 + i], now, long[19 + i], long[21 + i], out)
	_goal[11 + i] = knee[0]
	_goal[13 + i] = knee[1]


## How high a foot is over its step, from 0 to 1: up in the first part, there for a while, and down again in the last.
static func _picks_up(k: float) -> float:
	k = clampf(k, 0.0, 1.0)
	var edge := clampf(minf(k, 1.0 - k) / PICKS_UP, 0.0, 1.0)
	return sin(edge * PI * 0.5)


## How far a swing should be when it runs ahead of its time by so much: the lead grows while the leg comes through and is gone when it
## lands. All of it at once, the foot would jump as it leaves the ground.
static func _sooner(k: float, by: float) -> float:
	k = clampf(k, 0.0, 1.0)
	return k + minf(by, 0.25) * sin(k * PI)


## The larger of two, without a corner where one takes over from the other.
static func _at_least(a: float, b: float, soft: float) -> float:
	var over := maxf(soft - absf(a - b), 0.0) / soft
	return maxf(a, b) + over * over * soft * 0.25


var _sinks := 0.0
## How much he chops his steps now, from 0 to 1: a foot that stays behind comes along sooner then.
var _chops := 0.0
## How fast he goes down into a long step, in m/s; an estimate, well under what a fall gives.
const SINKS_BY := 0.7
## How fast a lean changes its direction, as a share a second; an estimate.
const LEANS_OVER := 7.0
## How far his shoulders turn ahead of the way he runs, in radians.
const LEADS := 0.35
## How long a standing man takes to move one foot.
const SHIFT := 0.24
## The same for a quick step of somebody whose foot got too far from under him, and how far that is.
## Slower going he has more time for it, in a sprint he has to be quick or he falls over the leg that isn't there yet.
const CATCH_UP := [0.19, 0.145]
## How high such a step goes, in metres. It starts and ends softly.
const STEPS_HIGH := 0.07
const FAR_OFF := 0.40
## How far he bows forward while he stops, in radians for each g, and how much of the lean he ran with he gives up for it: he stops with
## his chest up and his hips low. Bent over, his weight is ahead of him and his feet have to reach even further out.
const BOWS := 0.20
const BRACES := 0.70
const STOPS_UPRIGHT := 0.55
## How much of a planted foot's own way his leg takes out in one short step.
const STOPS := 0.7
## How high the lowest step is, and how soon a foot is up there, as a share of the step: it leaves the ground with a speed a leg can give
## it and not in a jump.
const CLEARS := 0.11
const PICKS_UP := 0.30
## From which share of its swing on a foot that comes down stays there, and how low an ankle is then, in metres.
const LANDS := 0.60
## Walking, a foot comes by close over the ground: that isn't landing yet.
const LANDS_WALKING := 0.80
const TOUCHES := 0.125
var _foot_was: Array[float] = [0.09, 0.09]
const OTHER_LOW := 0.13


## A limb of two bones from `from` to `to`, with the joint towards `out`: [joint, end].
static func _bend(from: Vector3, to: Vector3, one: float, two: float, out: Vector3) -> Array[Vector3]:
	var far := clampf(from.distance_to(to), (one + two) * 0.36, (one + two) * 0.985)
	var way := (to - from).normalized()
	var aside := (out - way * out.dot(way)).normalized()
	var share := (one * one - two * two + far * far) / (2.0 * far)
	return [from + way * share + aside * sqrt(maxf(one * one - share * share, 0.0)), from + way * far]


## Which way his elbows go in his own space, x to the outside, or INF for as they usually do.
var elbows := Vector3.INF
## Which way from his shoulder each elbow is, in the world, or INF: for a throw the elbow's own way matters as much as the hand's.
var elbow_ways: Array[Vector3] = [Vector3.INF, Vector3.INF]


func _arms(turn: Basis, pace: float, tips: Basis) -> void:
	for i in 2:
		var side := 1.0 - 2.0 * i
		var from := _goal[3 + i]
		var to: Vector3
		var out := _elbow_goes(i, turn)
		if hand_to[i].is_finite():
			to = turn.inverse() * (hand_to[i] - Vector3(hips().x, 0, hips().z))
		else:
			to = hand_rests(i, side, from, tips, pace)
			if _swings > 0.0 and arm_swings(i):
				strides.pick(pace / (long[19] + long[21]))
				var upper := strides.limb(phase, 2, i)
				var fore := strides.limb(phase, 3, i)
				# Joggers keep their elbows bent. Whoever runs hard throws his hand back past his hip, his elbow opens, and shuts as the hand
				# comes up to his chest: that is in the recording of somebody in a rush.
				var hard := RUSHES * smoothstep(3.5, 6.5, pace)
				if hard > 0.0:
					run_ends.pick(pace / (long[19] + long[21]))
					upper = upper.slerp(run_ends.limb(phase, 2, i), hard).normalized()
					fore = fore.slerp(run_ends.limb(phase, 3, i), hard).normalized()
				# The recorded runners are upright. Whoever leans still swings his elbows from behind him to beside him, so the arms lean
				# with him only in part, and the swing grows round its own middle.
				upper.z = ARMS_MIDDLE + (upper.z - ARMS_MIDDLE) * ARMS_MORE * clampf(pace / 5.0, 1.0, SWINGS_MORE)
				var part := Basis(Quaternion.IDENTITY.slerp(tips.get_rotation_quaternion(), ARMS_LEAN))
				upper = part * upper.normalized()
				var real := upper * long[15 + i] + part * fore * long[17 + i]
				# Backwards and sideways he swings less, his hands stay ready in front.
				var much := _swings * (1.0 if _gait == strides else 0.45) * swings_by(pace)
				to = to.lerp(from + real, much)
				out = out.lerp(upper, much)
			# Who stops or turns back keeps his elbows bent and his hands up in front of him: they help him balance.
			if arm_swings(i):
				var up := smoothstep(0.08, 0.30, -_into.y) * smoothstep(4.0, 2.0, pace)
				to = to.lerp(from + tips * Vector3(side * 0.05, -0.24, 0.30), up)
				out = out.lerp(_elbow_goes(i, turn), up)
		# No hand goes behind his own back.
		var reach := to - from
		reach.z = maxf(reach.z, -0.30)
		var arm := _bend(from, from + reach, long[15 + i], long[17 + i], out)
		_goal[5 + i] = arm[0]
		_goal[7 + i] = arm[1]


## Which way an elbow goes, seen in `space`.
func _elbow_goes(i: int, space: Basis) -> Vector3:
	if elbow_ways[i].is_finite():
		return space.inverse() * elbow_ways[i]
	var out := elbows if elbows.is_finite() else Vector3(0.6, -0.8, -0.45)
	return Vector3((1.0 - 2.0 * i) * out.x, out.y, out.z)


## Where a hand is when it has nothing to do, in his own space: a sport adds its stances here. `from` is his shoulder.
func hand_rests(i: int, side: float, from: Vector3, tips: Basis, pace: float) -> Vector3:
	if pose == "ready":
		return from + tips * Vector3(-side * 0.02, -0.26, 0.36)
	var swing := sin((phase + 0.5 * i + 0.25) * TAU) * clampf(pace * 0.05, 0.02, 0.33)
	return from + tips * Vector3(-side * 0.03, -0.33, 0.12 + swing)


## How much somebody who stands may move with it: all of it while he only waits, nothing in a stance he has to hold still. A sport says
## it for its own stances.
func idles() -> float:
	return 0.5 if pose == "ready" else 1.0


## Nobody stands like a post: his trunk goes with his weight from foot to foot, and he breathes, deeper the more tired he is. The sway
## is a recording of somebody who waits; athletes between two efforts move more than he did.
const WAITS_MORE := 2.2
const BREATHES := 0.010
## The slow shift from one foot to the other that the recorded man hardly did, in radians of his trunk; an estimate from players on film.
const SHIFTS := 0.035
static var _waiting := BseClip.from_file((BseClip as Script).resource_path.get_base_dir() + "/clips/idle.json")
var _waited := 0.0
var _still := 0.0


func _waits(step: float, pace: float) -> void:
	_still = move_toward(_still, idles() * float(pace < 0.35 and clip == null and not drives and flies < 0.0), 0.8 * step)
	if _still <= 0.0:
		return
	_waited += step
	# Everybody has his own moment and his own pace, or a whole line would sway together.
	var own := fposmod(id * 0.618, 1.0)
	var at := pingpong((_waited * (0.85 + 0.3 * own) + own * 14.0), 14.0)
	var up := _waiting.up(at)
	var turns := _waiting.turns(at)
	var breath := sin(TAU * (_waited * lerpf(0.55, 0.27, _legs) + own)) * BREATHES * lerpf(3.0, 1.0, _legs)
	var shift := (sin(TAU * (_waited * (0.10 + 0.05 * own) + own)) + 0.45 * sin(TAU * (_waited * 0.27 + own * 3.0))) * SHIFTS
	_twist += Vector4((up.x + 0.016) * WAITS_MORE + shift, (up.z + 0.006) * WAITS_MORE + breath, turns.x * WAITS_MORE, (turns.y - 0.03) * WAITS_MORE) * _still


## How far a foot is from its usual place in the stance he takes.
func foot_set(_i: int) -> Vector3:
	return Vector3.ZERO


# --- One short step ---

## Muscles and ground. `h` is the length of the step.
func act(h: float, grip: float) -> void:
	look()
	var pull := Vector3(0, -G * h, 0)
	on_feet = false
	if limp and rises >= 0:
		_climb(h, grip)
		return
	_fallen_for = _fallen_for + h if limp else 0.0
	if limp:
		_brace(h)
		for i in POINTS:
			v[i] += pull
		return
	var under := minf(x[13].y, x[14].y) - 0.09
	on_feet = under < 0.12
	_in_stride = 0.0 if on_feet else _in_stride + h
	# Between two steps of his own his legs and trunk turn against each other as they do on the ground. Who was hit, held or thrown, who
	# dives or stays up longer than any stride, has only himself to turn against.
	var strides_on := not on_feet and _in_stride < STRIDE_AIR and facing.y.angle_to(_trunk_goal.y) < IN_BALANCE and dazed <= 0.0 and flies < 0.0 and not (tied[0] or tied[1]) and not hand_down
	# Muscles: every point towards its place in the pose. Whatever that would push the whole of him is taken out. What it would
	# turn, the ground has to take up, and what the ground can't take turns him over.
	var hung := facing * _trunk_goal.inverse()
	var root := hips()
	var sum := Vector3.ZERO
	var moved := PackedVector3Array()
	moved.resize(POINTS)
	var most_kick := 420.0 * h
	var hip_goal := (_goal[9] + _goal[10]) * 0.5
	# A hand that has a place to go to goes to that place, however far his trunk is behind with turning.
	var arms := PackedVector3Array()
	for i in 2:
		if hand_to[i].is_finite() and not grips:
			var from := x[3 + i]
			var way := facing.inverse() * (hand_to[i] + root - _hips_then - from)
			way.z = maxf(way.z, -0.30)
			arms.append_array(_bend(from, from + facing * way, long[15 + i], long[17 + i], facing * _elbow_goes(i, facing)))
		else:
			arms.append_array([Vector3.INF, Vector3.INF])
	var legs := _legs_can(root, hip_goal) if flies < 0.0 else PackedVector3Array()
	for i in POINTS:
		var by := _goal[i] - hip_goal
		var to := root + (by if on_feet and i >= 11 else hung * by)
		if i >= 5 and i <= 8:
			var placed := arms[((i - 5) % 2) * 2 + (i - 5) / 2]
			if placed.is_finite():
				to = placed
		elif i >= 11 and not legs.is_empty():
			to = legs[i - 11]
		elif i >= 11 and on_feet and flies < 0.0:
			# How high a foot is counts from the ground, not from his hips: while he sinks or rises his legs bend, and his feet stay down.
			to.y += (hip_goal.y - root.y) * (1.0 if i >= 13 else 0.5)
			if i >= 13 and plant[i - 13].is_finite() and not clip_legs:
				# The ground stays where it is while his hips go on.
				to.x = plant[i - 13].x
				to.z = plant[i - 13].z
		var swings := _goal_speed[i] if i < 11 or _catching != (i - 11) % 2 else Vector3.ZERO
		if i >= 11 and not legs.is_empty():
			# A leg at the end of what its hip allows isn't swung any further that way: the stride gives in, not his trunk.
			var back := _held_back[(i - 11) % 2]
			if back.length_squared() > 0.000001:
				back = back.normalized()
				swings -= back * minf(swings.dot(back), 0.0)
		var kick := ((to - x[i]) * (16.0 if i < 11 or (i - 11) % 2 != _catching else CATCHES_QUICK) + swings + speed + (Vector3.ZERO if i >= 11 and (on_feet or not legs.is_empty()) else trunk_spin.cross(x[i] - middle)) - v[i]) * (0.35 if i < 13 or not plant[i - 13].is_finite() else STOPS)
		if kick.length_squared() > most_kick * most_kick:
			kick = kick.normalized() * most_kick
		if i >= 11 and tied[(i - 11) % 2]:
			kick *= 0.2
		if swept != Vector3.ZERO and i >= 13 and x[i].y < 0.20:
			# Studs in the grass: the foot stays where it is.
			kick = (Vector3(0, minf(v[i].y, 0.0), 0) - v[i]) * DRAGS
		if grips and i >= 5 and i <= 8:
			kick *= 0.12
		moved[i] = kick
		sum += kick * SHARE[i]
	var twist := Vector3.ZERO
	for i in POINTS:
		twist += (x[i] - middle).cross(moved[i] - sum) * mass[i]
	if not on_feet and not strides_on and not legs.is_empty():
		var calm := _calm_legs(moved, twist, h)
		if calm < 1.0:
			sum = Vector3.ZERO
			for i in POINTS:
				# The leg that catches him does all it can: without it he goes down for certain.
				if i >= 11 and (i - 11) % 2 != _catching:
					moved[i] *= calm
				sum += moved[i] * SHARE[i]
			twist = Vector3.ZERO
			for i in POINTS:
				twist += (x[i] - middle).cross(moved[i] - sum) * mass[i]
	var caught := tied[0] or tied[1] or swept != Vector3.ZERO
	var bodily := Vector3.ZERO
	var ground_turn := Vector3.ZERO
	if on_feet:
		# How hard the ground carries him, never pulling and never more than three times his weight.
		# In a long step it is his hips that have to be at the right height, or a raised arm would lift his feet off the ground.
		var too_low := hip_goal.y - root.y if foot_to[0].is_finite() or clip_legs else _goal_high - middle.y
		if _runs():
			# When his chest dips, his hips may not rise for it: his feet would come off the ground, and nothing would hold him up.
			too_low = minf(too_low, hip_goal.y - root.y + PUSHED_OVER)
		var rise := clampf(G + 130.0 * too_low - 20.0 * speed.y, 0.0, 3.0 * G)
		# Whoever stops to go the other way sits down into it and keeps his feet pressed on the ground. He doesn't bob off it.
		var back_again := _runs() and want.length() > 1.0 and want.dot(speed) < 0.0 and not drives
		if back_again:
			rise = maxf(rise, G * SITS_IN)
		var carry := rise * weight
		# His ratings say how hard he can stop, cut and start; the ground says how much of that it holds.
		var ground := clampf(grip / BseSurface.USUAL, 0.4, 1.1)
		var flat := Vector3(speed.x, 0, speed.z)
		var wish := want
		var fast := top * _legs * stride_left
		# Backwards and sideways nobody gets as fast as ahead. Below that he goes as fast as he wants to.
		var straight := wish.normalized().dot(ahead()) if wish.length() > 0.1 else 1.0
		fast *= lerpf(0.55, 1.0, clampf(straight * 0.5 + 0.5, 0.0, 1.0))
		if wish.length() > fast:
			wish = wish.normalized() * fast
		var change := (wish - flat) * 7.0
		var going := flat.normalized() if flat.length() > 0.3 else change.normalized()
		var along := change.dot(going)
		# A sprinter's push fades as he nears his top speed. Stopping and cutting only depend on the ground.
		var most := maxf((fast - flat.length()) / tau, 0.0)
		if drives:
			most = minf(maxf(most, 2.0), push * _power)
		most *= lerpf(1.0, ground, 0.5)
		if along > most:
			change += going * (most - along)
		change = change.limit_length(minf(grip * rise, 9.5))
		if dazed > 0.0 or caught:
			change = change.limit_length(3.0)
		if flat.length() > 3.0 and not drives:
			var on := going * change.dot(going)
			change = on + (change - on).limit_length(cuts * ground)
		along = change.dot(going)
		if along < -brakes * ground and _runs() and flat.length() > 0.5:
			change -= going * (along + brakes * ground)
		if _runs():
			# Who feels himself tip stops pushing until he has himself upright again.
			change *= 1.0 - CATCHES_HIMSELF * smoothstep(0.26, 0.61, facing.y.angle_to(_trunk_goal.y))
		wishes = change
		# Whoever pushes off has to have his weight ahead of his feet, or he would go over backwards. So the push is what the
		# place of his feet allows: the feet go where the push needs them, and until they are there he can't push that hard.
		var from_feet := maxf(middle.y - 0.02, 0.2)
		var force := Vector3.ZERO
		if carry > weight * 1.0:
			var feet := Vector2(x[13].x + x[14].x, x[13].z + x[14].z) * 0.5 - Vector2(middle.x, middle.z)
			# A planted foot stays behind while he passes it. What carries him is where his steps go, over the whole stride.
			for i in 2:
				if plant[i].is_finite():
					var passed := _late[i].rotated(Vector3.UP, _yaw) * 0.5
					feet -= Vector2(passed.x, passed.z)
			var wide_base := base * _sure * (0.35 if dazed > 0.0 or caught else 1.0)
			if clip_legs:
				var left := Vector2(x[13].x - middle.x, x[13].z - middle.z)
				var right := Vector2(x[14].x - middle.x, x[14].z - middle.z)
				if plant[0].is_finite() != plant[1].is_finite():
					feet = left if plant[0].is_finite() else right
				else:
					feet = (left + right) * 0.5
					wide_base = maxf(wide_base, left.distance_to(right) * 0.5)
			elif foot_to[0].is_finite() and foot_to[1].is_finite():
				# In a long step only the foot on the ground carries him; with both down he can shift his weight all the way between them.
				var one := Vector2(x[13].x - middle.x, x[13].z - middle.z)
				var two := Vector2(x[14].x - middle.x, x[14].z - middle.z)
				if _shift[0] >= 0.0 and _shift[1] < 0.0:
					feet = two
				elif _shift[1] >= 0.0 and _shift[0] < 0.0:
					feet = one
				else:
					feet = (one + two) * 0.5
					wide_base = maxf(wide_base, one.distance_to(two) * 0.5)
			var under_him := Vector2(-change.x, -change.z) * (from_feet / rise)
			var runs_now := _runs()
			if runs_now:
				under_him = _stops_over(under_him, from_feet)
			# The ground carries him over the middle of his feet and not over his ankles.
			var middles := Vector2(sin(_yaw), cos(_yaw)) * OVER_FEET * size
			feet += middles
			var propped := hand_down and minf(x[7].y, x[8].y) < 0.30
			# Who stumbles steps to the side he tips to, and so gets his feet under himself again.
			var falls := facing.y - _trunk_goal.y
			var catches := Vector2(falls.x, falls.z) * STUMBLES * size if runs_now and not propped else Vector2.ZERO
			_step_to(Vector2.ZERO if propped else under_him + catches - middles + Vector2(middle.x - hips().x, middle.z - hips().z), h)
			var place_at := feet + (under_him - feet).limit_length(wide_base)
			if propped:
				# His hand on the ground carries what his feet don't.
				place_at = under_him
			force = Vector3(-place_at.x, 0, -place_at.y) * (carry / from_feet)
			if drives:
				force *= strong * _power
			var holds := minf(grip * carry, 12.0 * weight)
			if force.length() > holds:
				# His feet slide or his weight is too far out: what they can't hold turns him over.
				var short := force - force.normalized() * holds
				force -= short
				ground_turn = Vector3(0, -from_feet, 0).cross(-short)
		if flies >= 0.0:
			# Legs that push him off, and then no ground under him any more.
			var pushes_off := flies < PUSHES_OFF
			force = flies_to * minf(DIVES * _power, grip * DIVE_RISE * G) * weight if pushes_off else Vector3.ZERO
			rise = DIVE_RISE * G if pushes_off else 0.0
			ground_turn = Vector3.ZERO
		bodily = (force / weight + Vector3(0, rise, 0)) * h
		load = force.length()
		_straighten(h)
	elif strides_on:
		_straighten(h)
	elif flies < 0.0 and dazed == 0.0:
		_straighten_in_air(h)
	var rest := ground_turn * h if on_feet else Vector3.ZERO if strides_on else -twist
	if on_feet and whips == 0.0 and flies < 0.0 and absf(trunk_spin.y) > WHIRLS and twist.y * trunk_spin.y > 0.0:
		# Studs hold a leg that swings, but they don't whirl him round like a top: beyond what feet can turn, the swing turns the rest of him back.
		rest.y -= twist.y
	var whirl := _eased * rest
	whirl += _keeps_balance(h)
	for i in POINTS:
		v[i] += moved[i] - sum + bodily + whirl.cross(x[i] - middle) + pull


## From how far off his balance on, in radians, he catches himself, at how much he does all he can, and how much that is, in radians per
## second each second.
const FEELS_TIP := Vector2(0.25, 0.60)
const CATCHES_BY := 60.0
## How far ahead he feels himself tip, in seconds.
const FEELS_AHEAD := 0.10
## How long after the last hand or hard knock that begins and is all there, in seconds.
const FINDS_FEET := Vector2(0.03, 0.18)
## As fast as a man turns round on his feet, in radians a second.
const WHIRLS := 6.0
## How much of his speed a foot that stays behind loses in every part of a step.
const DRAGS := 0.30
## How much of that speed turns him over; the rest his heels take up, sliding. An estimate.
const TURNS_OVER := 0.6


## Ankles, toes and arms keep a healthy man up in a hundred ways this body doesn't have. So whoever nobody touches turns himself upright
## again when he tips, no harder than legs can. It never helps against a hit, a hold or a shove, nor in a dive: those bring him down.
func _keeps_balance(h: float) -> Vector3:
	if dazed > 0.0 or flies >= 0.0 or hand_down or tied[0] or tied[1] or swept != Vector3.ZERO:
		return Vector3.ZERO
	# Nobody whirls round faster than his feet bring him: what is over that he takes back, or it would throw him over as soon as he leans.
	var whirls := trunk_spin.y
	var too_fast := 0.0
	if whips == 0.0 and left_alone > 0.1 and absf(whirls) > WHIRLS:
		too_fast = -signf(whirls) * minf((absf(whirls) - WHIRLS) * 20.0, CATCHES_BY) * h
	var over := facing.y.cross(_trunk_goal.y)
	var off := facing.y.angle_to(_trunk_goal.y)
	if over.length_squared() < 0.000001:
		return Vector3(0, too_fast, 0)
	var way := over.normalized()
	# He feels how fast he goes over as well, and doesn't wait until he is there.
	var soon := off + maxf(-trunk_spin.dot(way), 0.0) * FEELS_AHEAD
	var much := smoothstep(FEELS_TIP.x, FEELS_TIP.y, soon) * smoothstep(FINDS_FEET.x, FINDS_FEET.y, steadied)
	if much <= 0.0:
		return Vector3(0, too_fast, 0)
	return Vector3(0, too_fast, 0) + way * clampf(off * 90.0 - trunk_spin.dot(way) * 14.0, 0.0, CATCHES_BY) * much * h


## How much of his strength against being whirled round his own long axis is left to who is dazed by a hit; an estimate.
const DAZED_ROUND := 0.35


## Hips and back turn the trunk to where he wants it, as hard as muscles can. His legs take up the other end of that.
func _straighten(h: float) -> void:
	var error := (_trunk_goal * facing.inverse()).get_rotation_quaternion()
	if error.w < 0.0:
		error = -error
	var off := Vector3(error.x, error.y, error.z) * 2.0
	tilt = Vector2(off.x, off.z).length()
	# A trunk with arms and head turns about as hard as a rod of 0.6 of his weight that stands on the hips.
	var heavy := weight * 0.6 * 0.16 * size * size
	var most := weight * STRONG_BACK * (0.2 if dazed > 0.0 else 1.0) / heavy * h
	if on_his_feet > 0.0:
		# His back can only turn him as hard as his feet can push off the ground: his weight times how wide he stands.
		most = minf(most, weight * G * base * _sure * on_his_feet / heavy * h)
	var change := (((off * (10.0 if whips == 0.0 else 22.0)).limit_length(maxf(7.0, whips)) - trunk_spin) * minf(20.0 * h, 1.0)).limit_length(most)
	var turns := whips if whips > 0.0 else 7.0
	var quick := 22.0 if whips > 0.0 else 10.0
	# Round his own long axis he is far lighter, and hips and trunk together turn him there with about 4 Nm for each kilogram.
	var long_way := facing.y
	var round_most := weight * 4.0 / (weight * 0.6 * 0.035 * size * size) * h * (1.0 if whips > 0.0 or dazed == 0.0 else DAZED_ROUND)
	change -= long_way * change.dot(long_way)
	change += long_way * clampf((clampf(off.dot(long_way) * quick, -turns, turns) - trunk_spin.dot(long_way)) * minf(60.0 * h, 1.0), -round_most, round_most)
	var about := hips()
	var sum := Vector3.ZERO
	for i in 11:
		sum += change.cross(x[i] - about) * SHARE[i]
	for i in POINTS:
		v[i] += (change.cross(x[i] - about) if i < 11 else Vector3.ZERO) - sum


## With no foot on the ground his back still works, but there is nothing to push against: what his trunk turns one way, all of him
## turns the other.
func _straighten_in_air(h: float) -> void:
	var before := v.duplicate()
	_straighten(h)
	var turned := Vector3.ZERO
	for i in POINTS:
		turned += (x[i] - middle).cross(v[i] - before[i]) * mass[i]
	var back := _eased * turned
	for i in POINTS:
		v[i] -= back.cross(x[i] - middle)


## How fast the swing of his legs may turn him further out of balance while nothing is under him, in radians per second each second.
const THROWS_HIMSELF := 12.0
## How long a stride may have both feet off the ground, in seconds: a sprinter has about 0.13.
const STRIDE_AIR := 0.22
## Up to how far off his balance, in radians, that is still a stride. Beyond it he was knocked off his feet.
const IN_BALANCE := 0.35
var _in_stride := 0.0


## With both feet off the ground, legs that are thrown one way turn the rest of him the other way. Nobody swings them so that it throws him
## over: how much of what his legs want to do he does, from 0 to 1.
func _calm_legs(moved: PackedVector3Array, twist: Vector3, h: float) -> float:
	var over := _trunk_goal.y.cross(facing.y)
	var off := over.length()
	if off < 0.03:
		return 1.0
	over /= off
	var all := -(_eased * twist).dot(over)
	var most := THROWS_HIMSELF * h
	if all <= most:
		return 1.0
	var theirs := Vector3.ZERO
	for i in range(11, POINTS):
		theirs += (x[i] - middle).cross(moved[i]) * mass[i]
	var legs := -(_eased * theirs).dot(over)
	return clampf(1.0 - (all - most) / legs, 0.0, 1.0) if legs > 0.0001 else 1.0


## From this speed on, in m/s, both feet may be off the ground between two steps.
const RUNS_FROM := 2.5
## Who leans so far from how he wants to hold himself, in radians, keeps a foot down; and so does who isn't in his stride yet.
const OFF_BALANCE := 0.22
## An ankle higher than this, in metres for a man of 1.93 m, belongs to a foot that isn't on the ground: on his toes it is at about 0.2.
const OFF_GROUND := 0.26
const IN_STRIDE := 0.8
## How much of what a hip allows his own muscles use. The limit itself is for what others do to him.
const HIP_USES := 0.9
## A planted foot this far from where his hips let it be is let go for a quick step, in metres.
const STRAINS := 0.05
var _strains := PackedFloat32Array([0.0, 0.0])
## How far each leg was kept from where the pose wanted it, because his hip doesn't go that far.
var _held_back := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])


## Which leg reaches for the ground to catch him, or -1.
var _catching := -1
## From how fast he sinks on, in m/s, and after how long with both feet off the ground, in seconds, that begins, and how far ahead of his
## weight, in seconds of his way, the foot comes down; estimates.
const SINKS_FAST := 0.5
const SINKS_SINCE := 0.03
const STEPS_AHEAD := 0.06
## How much of the way to there that foot wants to make up in a second; any other limb does 16.
const CATCHES_QUICK := 30.0


## Knocked off his stride and sinking with no foot under him, he doesn't finish the swing of his legs: the lower foot goes straight for the
## ground under his weight. That is how somebody who is tripped stumbles on instead of going down.
func _catches_step(to: PackedVector3Array) -> void:
	if on_feet or hand_down or dazed > 0.2:
		_catching = -1
		return
	if _catching < 0:
		if speed.y > -SINKS_FAST or _in_stride < SINKS_SINCE:
			return
		_catching = 0 if x[13].y < x[14].y else 1
		if tied[_catching]:
			_catching = 1 - _catching
	var i := _catching
	if tied[i]:
		return
	var at := middle + Vector3(speed.x, 0, speed.z) * STEPS_AHEAD + facing.x * ((1.0 - 2.0 * i) * 0.08)
	at.y = ground[13 + i] + 0.02
	at = _in_reach(x[9 + i], at, (long[19 + i] + long[21 + i]) * LEG_OUT)
	var bent := _bend(x[9 + i], at, long[19 + i], long[21 + i], facing.z + facing.x * ((1.0 - 2.0 * i) * 0.1))
	to[i] = bent[0]
	to[2 + i] = bent[1]


## Where his knees and ankles go: left knee, right knee, left ankle, right ankle. His muscles never ask a leg for what his hips, as they
## are turned now, don't allow, nor push one thigh into the other. Else the leg is a lever that throws his trunk over.
func _legs_can(root: Vector3, hip_goal: Vector3) -> PackedVector3Array:
	var to := PackedVector3Array()
	to.resize(4)
	for k in 4:
		var i := 11 + k
		var by := _goal[i] - hip_goal
		# How high a foot is counts from the ground, not from his hips: while he sinks or rises his legs bend, and his feet stay down.
		# With both feet off the ground too: legs reach for where he will come down. They don't tip over with him.
		to[k] = root + by
		to[k].y += (hip_goal.y - root.y) * (1.0 if k >= 2 else 0.5)
		if k >= 2 and plant[k - 2].is_finite() and not clip_legs:
			# The ground stays where it is while his hips go on.
			to[k].x = plant[k - 2].x
			to[k].z = plant[k - 2].z
	_catches_step(to)
	for i in 2:
		var thigh := long[19 + i]
		var out := facing.x * (1.0 - 2.0 * i)
		var way := to[i] - x[9 + i]
		var was := way
		way += facing.z * maxf(-way.dot(facing.z) - 0.50 * HIP_USES * thigh, 0.0)
		way -= out * maxf(way.dot(out) - 0.77 * HIP_USES * thigh, 0.0)
		way += out * maxf(-way.dot(out) - 0.45 * HIP_USES * thigh, 0.0)
		to[i] += way - was
		to[2 + i] += way - was
		_held_back[i] = way - was
	var near := BseSolid.nearest(x[9], to[0], x[10], to[1])
	var apart := x[10].lerp(to[1], near.y) - x[9].lerp(to[0], near.x)
	var deep := thick[8] + thick[9] + 0.01 - apart.length()
	if deep > 0.0:
		var aside := apart.normalized() if apart.length() > 0.01 else -facing.x
		if aside.dot(facing.x) > 0.0:
			# They have gone through each other already: each goes back to its own side.
			aside = -facing.x
		var by := aside * minf(deep * 0.5 / maxf(minf(near.x, near.y), 0.3), 0.15)
		to[0] -= by
		to[2] -= by
		to[1] += by
		to[3] += by
	for i in 2:
		to[2 + i] = _in_reach(x[9 + i], to[2 + i], (long[19 + i] + long[21 + i]) * LEG_OUT)
		_strains[i] = Vector2(to[2 + i].x - plant[i].x, to[2 + i].z - plant[i].z).length() if plant[i].is_finite() and not clip_legs else 0.0
	return to


## Who only wants to stop sets his feet no further ahead than it takes: a body of this height that goes so fast comes to rest just over a
## foot put down speed * sqrt(height / g) ahead of it. Any further, and he would sit back behind his own feet.
const COMES_TO_REST := 1.1
## How far he steps after his own weight when he tips, in metres for each radian and a man of 1.93 m.
const STUMBLES := 0.25
## How quick the steps of somebody who goes backwards are, in strides a second, and how much of each a foot is down.
const PEDALS := 2.1
const PEDAL_STANDS := 0.54
## How fast a runner's hips come up out of a low stride, in m/s, and how far legs may push them over where he wants them, in metres. Any
## more, and his feet leave the ground while he tips.
const COMES_UP_BY := 0.12
const PUSHED_OVER := 0.03
var _high_was := 0.0
## How much of his quickest turn is left between two steps, with no foot down.
const TURNS_IN_AIR := 0.3
## How much less he leans to his side than ahead.
const LEANS_SIDE := 0.5
## His weight rests on the middle of his feet: so far ahead of his ankles, in metres for a man of 1.93 m. People stand that way.
const OVER_FEET := 0.045
## How much of his push he gives up when his trunk is far from where he wants it.
const CATCHES_HIMSELF := 0.8
## So much further, in metres, when he goes back the other way at once.
const TURNS_BACK := 0.14
## How much of his weight stays on his feet while he turns back, at least.
const SITS_IN := 0.6

func _stops_over(spot: Vector2, tall: float) -> Vector2:
	var goes := Vector2(speed.x, speed.z)
	var pace := goes.length()
	if pace < 0.05:
		return spot
	var more := TURNS_BACK if Vector2(want.x, want.z).dot(goes) < 0.0 else 0.0
	var way := goes / pace
	var ahead := spot.dot(way)
	return spot - way * maxf(ahead - pace * sqrt(tall / G) * COMES_TO_REST - more, 0.0)


func _step_to(spot: Vector2, h: float) -> void:
	var own := Vector3(spot.x, 0, spot.y).rotated(Vector3.UP, -_yaw)
	var to := Vector2(own.x, own.z).limit_length(0.62 * size)
	to.y = minf(to.y, feet_ahead)
	# Back under himself he gets his feet sooner than out to where a push needs them.
	var soon := 12.0 if _runs() and to.length() < _feet.length() and to.dot(_feet) >= 0.0 else 6.0
	# Quick feet are what a sharp turn back is made of.
	if _runs() and want.dot(speed) < 0.0:
		soon *= turns_fast * turns_fast
	_feet = _feet.lerp(to, 1.0 - exp(-(2.0 if dazed > 0.0 else soon) * h))


## Going down: he only pulls his limbs in a little, so that he is neither a plank nor a rag.
## The arm that clamps something to him, 0 left and 1 right, or -1. It keeps its strength when he goes down.
var clamps := -1


## Recorded falls. In the air his limbs go the way of the one that fits him best, and on the ground they lie as somebody lies who is about
## to get up. Where he falls and how hard is up to physics.
var ways_down := BseRise.from_file((BseRise as Script).resource_path.get_base_dir() + "/clips/falls.json")
## Which recording (x) at which frame (y), or -1, and whether he lies already.
var _falls := Vector2(-1, 0)
var _lying := false
## Below this his hips are on the ground, in metres for a man of 1.93 m.
const LIES := 0.30


## Where elbows, hands, knees and feet want to be while he goes down, in the order of his points 5 to 8 and 11 to 14.
func _falls_to(h: float) -> PackedVector3Array:
	var lies := hips().y < LIES * size and chest().y < LIES * 1.5 * size
	if _falls.x < 0.0 or (lies and not _lying):
		var limbs := PackedVector3Array()
		for pair: Vector2i in [Vector2i(9, 11), Vector2i(10, 12), Vector2i(11, 13), Vector2i(12, 14), Vector2i(3, 5), Vector2i(4, 6), Vector2i(5, 7), Vector2i(6, 8)]:
			limbs.append((x[pair.y] - x[pair.x]).normalized())
		_lying = lies
		var found := (ways_up if lies else ways_down).joins(facing, limbs)
		_falls = Vector2(found.x, found.y)
	var way := ways_up if _lying else ways_down
	var clip := int(_falls.x)
	if not _lying:
		_falls.y = minf(_falls.y + way.rate * h, way.lasts(clip))
	var own := facing * way.trunk(clip, _falls.y).inverse()
	var to := PackedVector3Array()
	to.resize(8)
	for i in 2:
		to[i] = x[3 + i] + own * way.limb(clip, _falls.y, 4 + i) * long[15 + i]
		to[2 + i] = to[i] + own * way.limb(clip, _falls.y, 6 + i) * long[17 + i]
		var thigh := own * way.limb(clip, _falls.y, i)
		var shin := own * way.limb(clip, _falls.y, 2 + i)
		if _lying:
			# Until he gets up his legs lie as they come to rest: nearly long, one of them drawn up more than the other.
			var out := 0.16 if i == 0 else -0.16
			var drawn := lerpf(0.10, 0.75, fposmod(down_at * 7.31 + i * 0.5, 1.0))
			thigh = facing * Vector3(out, -1.0, drawn * 0.8).normalized()
			shin = facing * Vector3(out * 0.5, -1.0, -drawn * 0.7).normalized()
		if trails != Vector3.ZERO:
			var apart := trails.cross(Vector3.UP) * (0.14 if i == 0 else -0.14) * signf(trails.cross(Vector3.UP).dot(x[9] - x[10]) + 0.001)
			thigh = (apart - trails - Vector3.UP * lerpf(0.9, 0.25, clampf(1.0 - hips().y / size, 0.0, 1.0))).normalized()
			shin = (apart - trails * 1.2 - Vector3.UP * (0.25 if i == 0 else 0.10)).normalized()
			if (x[13 + i] - x[9 + i]).dot(trails) > -0.15 * size:
				# This leg is still in front of him, and the ground is in its way: it folds first, the foot comes back under him.
				thigh = (apart + trails * 0.25 - Vector3.UP * 0.5).normalized()
				shin = (apart - trails + Vector3.UP * 0.25).normalized()
		to[4 + i] = x[9 + i] + thigh * long[19 + i]
		to[6 + i] = to[4 + i] + shin * long[21 + i]
	return to


## How much of the difference to his falling pose his limbs make up in every short step while he is still in the air. Little: what hits him
## throws them about, and they come after his trunk instead of turning with it like one piece.
const LOOSE := 0.02
## A man who falls is loose, not lifeless. From here to here, in shares of a stretched arm, his elbow gives a flung arm less and less way, and
## his neck brings his head back over his shoulders the harder, the further it is bent, in radians. Estimates.
const ARM_GIVES := Vector2(0.84, 0.95)
const ARM_HOLDS := 0.10
## The same for a leg: nobody keeps a knee stretched stiff while he falls.
const LEG_GIVES := Vector2(0.88, 0.97)
const LEG_HOLDS := 0.15
const NECK_GIVES := Vector2(0.15, 0.60)
const NECK_HOLDS := Vector2(0.03, 0.16)


## Whoever goes over backwards folds at the hips and sits down: from here to here, in how far his front faces up, and how much of it he does.
const SITS := Vector2(0.0, 0.40)
const SITS_DOWN := 0.90
## How firmly: how fast his legs come up, and the share of it he makes up in every short step. Somebody may have him by the thighs.
const SITS_FIRM := Vector2(14.0, 0.28)


func _brace(h: float) -> void:
	var goes_to := _falls_to(h)
	var sits := 0.0 if _lying or trails != Vector3.ZERO else SITS_DOWN * smoothstep(SITS.x, SITS.y, facing.z.y)
	# An arm that has somebody keeps him while its man falls: it doesn't go where falling arms go.
	var clamped: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
	for i in 2:
		if (i == clamps or hugs) and hand_to[i].is_finite():
			clamped[i] = _bend(x[3 + i], hand_to[i], long[15 + i], long[17 + i], facing * _elbow_goes(i, facing))
	# Nobody falls with an arm stretched stiff: his elbows stay bent, whatever he reaches for, and they catch an arm that is flung out.
	var flung := [0.0, 0.0]
	for i in 2:
		var all := long[15 + i] + long[17 + i]
		var out := goes_to[2 + i] - x[3 + i]
		if out.length() > ARM_GIVES.x * all:
			var hand := x[3 + i] + out.normalized() * ARM_GIVES.x * all
			var both := _bend(x[3 + i], hand, long[15 + i], long[17 + i], facing * _elbow_goes(i, facing))
			goes_to[i] = both[0]
			goes_to[2 + i] = both[1]
		flung[i] = smoothstep(ARM_GIVES.x, ARM_GIVES.y, x[3 + i].distance_to(x[7 + i]) / all)
	var kicked := [0.0, 0.0]
	for i in 2:
		var all := long[19 + i] + long[21 + i]
		if trails == Vector3.ZERO:
			var out := goes_to[6 + i] - x[9 + i]
			if out.length() > LEG_GIVES.x * all:
				var both := _bend(x[9 + i], x[9 + i] + out.normalized() * LEG_GIVES.x * all, long[19 + i], long[21 + i], facing.z)
				goes_to[4 + i] = both[0]
				goes_to[6 + i] = both[1]
			kicked[i] = smoothstep(LEG_GIVES.x, LEG_GIVES.y, x[9 + i].distance_to(x[13 + i]) / all)
	var upright := facing * (STAND[2] - STAND[1])
	var nods := smoothstep(NECK_GIVES.x, NECK_GIVES.y, (x[2] - x[1]).angle_to(upright))
	var over_head := 0.0 if trails != Vector3.ZERO else smoothstep(0.0, 0.5, -facing.y.y)
	var stretched := 1.0 if trails != Vector3.ZERO else 0.0
	var sum := Vector3.ZERO
	var moved := PackedVector3Array()
	moved.resize(POINTS)
	for i in POINTS:
		var own := speed + spin.cross(x[i] - middle)
		var kick := Vector3.ZERO
		if over_head > 0.0 and i == 2:
			# Chin to the chest, so that he comes down on his shoulders and not on his head.
			kick = (x[1] + facing * (Vector3(0, 0.20, 0.17) * size) - x[2]) * 9.0 * over_head
		elif i >= 5 and i <= 8:
			kick = (goes_to[i - 5] - x[i]) * lerpf(5.0, 12.0, flung[(i - 5) % 2])
		elif i == 2:
			kick = (x[1] + upright.normalized() * x[1].distance_to(x[2]) - x[2]) * 12.0
		elif i >= 11:
			var side := 1.0 if i % 2 else -1.0
			var to := goes_to[i - 7]
			if over_head > 0.0:
				# Knees to the chest: rolled up like that nobody stands on his head.
				to = to.lerp(hips() + facing * ((Vector3(side * 0.16, 0.02, 0.42) if i < 13 else Vector3(side * 0.16, -0.36, 0.38)) * size), over_head)
			elif sits > 0.0:
				# The seat goes first, the thighs come up in front and the shins hang.
				to = to.lerp(hips() + facing * ((Vector3(side * 0.14, -0.20, 0.38) if i < 13 else Vector3(side * 0.15, -0.58, 0.34)) * size), sits)
			kick = (to - x[i]) * lerpf(4.0, 8.0, maxf(maxf(over_head, stretched), kicked[(i - 11) % 2]))
			if sits > 0.0 and over_head <= 0.0:
				kick *= lerpf(1.0, SITS_FIRM.x / 4.0, sits)
		var share := lerpf(0.06 if _lying else LOOSE, 0.12, maxf(over_head, stretched))
		if i == 2:
			share = maxf(share, lerpf(NECK_HOLDS.x, NECK_HOLDS.y, nods))
		elif i >= 5 and i <= 8:
			share = maxf(share, ARM_HOLDS * flung[(i - 5) % 2])
		elif i >= 11:
			share = maxf(share, maxf(LEG_HOLDS * kicked[(i - 11) % 2], SITS_FIRM.y * sits))
		kick = ((kick + own - v[i]) * share).limit_length(60.0 * h)
		if i >= 5 and i <= 8 and not clamped[(i - 5) % 2].is_empty():
			kick = (((clamped[(i - 5) % 2][(i - 5) / 2] - x[i]) * 16.0 + own - v[i]) * 0.35).limit_length(420.0 * h)
		moved[i] = kick
		sum += kick * SHARE[i]
	var twist := Vector3.ZERO
	for i in POINTS:
		twist += (x[i] - middle).cross(moved[i] - sum) * mass[i]
	twist = _eased * twist
	for i in POINTS:
		v[i] += moved[i] - sum - twist.cross(x[i] - middle)


func move(h: float) -> void:
	for i in POINTS:
		prev[i] = x[i]
		x[i] += v[i] * h


## His back twists: the trunk keeps being one solid piece, but of another shape.
## What the stride does with his trunk now, as in BseGait._trunks. It is a little ahead of the legs, because a trunk is slow to follow, and
## more than in the recording, at a jog (x) and in a sprint (y): those runners only went as fast as 5 m/s.
var _twist := Vector4.ZERO
const TWISTS_EARLY := 0.06
const TWISTS := Vector2(2.0, 3.0)
const SWAYS := 0.6
## How much of it turns the whole trunk one way. The rest is shoulders against hips, which needs nothing from his feet.
const WHOLE := 0.2


func _coil(step: float) -> void:
	var to := clampf(coils + _twist.z - _twist.w, -COILS_MOST, COILS_MOST)
	if to == _coiled:
		return
	_coiled = move_toward(_coiled, to, COILS_BY * step)
	for k in TRUNK:
		var ends: Array[Vector3] = [STAND[BONES[k * 2]], STAND[BONES[k * 2 + 1]]]
		for e in 2:
			ends[e] = ends[e].rotated(Vector3.UP, _coiled * (0.5 if BONES[k * 2 + e] in [1, 3, 4] else -0.5))
		long[k] = (ends[0] - ends[1]).length() * size


## Bones keep their length, and joints only bend the way they do.
func hold() -> void:
	for k in long.size():
		var a := BONES[k * 2]
		var b := BONES[k * 2 + 1]
		var way := x[b] - x[a]
		var is_long := way.length()
		var by := way * ((is_long - long[k]) / (is_long * (light[a] + light[b])))
		x[a] += by * light[a]
		x[b] -= by * light[b]


## The limits of the joints: neck, knees, hips, shoulders and elbows.
func limit() -> void:
	if not limp or rises >= 0:
		_limits()
		return
	# Somebody lying in a heap can be bent far past a limit in one go. That puts his joints right, but it is no spring
	# that throws him: a limit takes away the movement into it and gives nothing back.
	_before = x.duplicate()
	_limits()
	# His own joints never move the whole of him: what one part loses by this the others share, or a man who lies there alone would set off.
	var whole := Vector3.ZERO
	for i in POINTS:
		var by := x[i] - _before[i]
		var far := by.length()
		if far < 0.00001:
			continue
		var gives := by * maxf(1.0 - (_before[i] - prev[i]).length() / far, 0.0)
		prev[i] += gives
		whole += gives * SHARE[i]
	for i in POINTS:
		prev[i] -= whole


## Where the joints of a man end who falls or lies there, however hard he is hit, pulled or lain on. Nothing may take a limb past these. On
## his feet his muscles and poses keep him well inside them. The neck bends 29 degrees, as the length along it for each length aside. An
## elbow stays 36 degrees short of straight, as the share of the arm's length from shoulder to palm. The thighs open 97 degrees, as the
## distance of the knees for thighs of length 1. The rest are sines: an upper arm goes 42 degrees back and 37 across him, a thigh 27 back,
## 42 out and 22 in.
const FALLEN_NECK := 1.80
const FALLEN_ELBOW := 0.951
const FALLEN_SPLIT := 1.50
const FALLEN_ARM := Vector2(0.67, 0.60)
## An arm that holds somebody works in front of him: its elbow doesn't come up behind his back. The same sine, 20 degrees.
const HOLDS_IN_FRONT := 0.34
const FALLEN_THIGH := Vector3(0.45, 0.67, 0.38)
## How far a knee comes up to the chest, as a sine: a hip bends 125 degrees.
const FALLEN_KNEE_UP := 0.57
## A runner may lose his feet with a leg or an arm further out than that. It comes back within this time, in seconds, and doesn't snap.
const FALLEN_EASES := 0.10
var _fallen_for := 0.0


func fallen_for() -> float:
	return _fallen_for if limp else 0.0


## From an ankle to the tip of the toes: flat ahead of whoever stands, and hanging a little from somebody who lies there.
func toe(i: int) -> Vector3:
	var shin := (x[13 + i] - x[11 + i]).normalized()
	var fore := shin.cross(facing.x)
	if limp:
		return (shin * 0.124 + fore.normalized() * 0.131) * size
	fore.y = 0.0
	return (fore.normalized() * 0.17 + Vector3.DOWN * 0.03) * size


func _fallen_limits(loose: float) -> void:
	for i in 2:
		_within(3 + i, 7 + i, (long[15 + i] + long[17 + i]) * lerpf(FALLEN_ELBOW, 1.0, loose))
		var back := HOLDS_IN_FRONT if hugs and hand_to[i].is_finite() else FALLEN_ARM.x
		_not_past(3 + i, 5 + i, -facing.z, long[15 + i] * lerpf(back, 0.85, loose))
		_not_past(3 + i, 5 + i, facing.x * (2 * i - 1), long[15 + i] * lerpf(FALLEN_ARM.y, 0.75, loose))
	_fallen_hips(loose)


## The hips of whoever lies there, and of whoever gets up from there.
func _fallen_hips(loose: float) -> void:
	for i in 2:
		_not_past(9 + i, 11 + i, -facing.z, long[19 + i] * lerpf(FALLEN_THIGH.x, 0.50, loose))
		_not_past(9 + i, 11 + i, facing.x * (1 - 2 * i), long[19 + i] * lerpf(FALLEN_THIGH.y, 0.77, loose))
		_not_past(9 + i, 11 + i, facing.x * (2 * i - 1), long[19 + i] * lerpf(FALLEN_THIGH.z, 0.45, loose))
		_not_past(9 + i, 11 + i, facing.y, long[19 + i] * FALLEN_KNEE_UP)
	# Both knees come together, each with its hip for a hold.
	var apart := (x[11] - x[9]) - (x[12] - x[10])
	var far := apart.length()
	var most := long[19] * lerpf(FALLEN_SPLIT, 2.0, loose)
	if far > most:
		var by := apart * ((far - most) / (far * (light[9] + light[10] + light[11] + light[12])))
		x[11] -= by * light[11]
		x[12] += by * light[12]
		x[9] += by * light[9]
		x[10] -= by * light[10]


func _within(a: int, b: int, most: float) -> void:
	var way := x[b] - x[a]
	var far := way.length()
	if far <= most:
		return
	var by := way * ((far - most) / (far * (light[a] + light[b])))
	x[a] += by * light[a]
	x[b] -= by * light[b]


## On his feet a thigh may point up along the trunk by this many times as much as it points forward: about 150 degrees from straight down.
## More would take his stride away: the same rule lets a thigh go back only 30 degrees with 1.7, and 20 with 2.75.
const KNEE_FOLDS := 1.7
## A leg that points down may trail behind him and out to the side at once, as in a hard push. From here to here, in how far the thigh points
## down, and by how much of its length.
const TRAILS := Vector2(0.05, 0.45)
const TRAILS_BY := 0.30


func trails_by(i: int) -> float:
	return TRAILS_BY * smoothstep(TRAILS.x, TRAILS.y, (x[9 + i] - x[11 + i]).dot(facing.y) / long[19 + i])


func _limits() -> void:
	var fallen := limp and rises < 0
	var loose := 1.0 - smoothstep(0.0, FALLEN_EASES, _fallen_for)
	var neck_ends := lerpf(FALLEN_NECK, NECK, loose) if fallen else NECK
	if fallen:
		_fallen_limits(loose)
	for i in 2:
		# A knee comes up in front of him only, also on his feet: a thigh that points up along the trunk, beside or behind it, is out of its hip.
		# Straight in front it folds up as far as a deep crouch needs; whoever lies there doesn't fold that far.
		var folds := 1.0 if fallen else KNEE_FOLDS
		_not_past(9 + i, 11 + i, (facing.y - facing.z * folds) / sqrt(1.0 + folds * folds), 0.0 if fallen else long[19 + i] * trails_by(i))
	# The neck: the head stays away from both shoulders and the lower back.
	var straight := facing * (STAND[2] - STAND[1]).normalized()
	var bent := x[2] - x[1]
	var along := bent.dot(straight)
	var aside := bent - straight * along
	var out := aside.length()
	if along < out * neck_ends:
		var to := x[1] + (straight * neck_ends + aside / out).normalized() * bent.length()
		var move_by := (to - x[2]) / (light[2] + light[1])
		x[2] += move_by * light[2]
		x[1] -= move_by * light[1]
	# Breast and back stay on their own side of the ribs: bones of the right length would also fit inside out.
	_on_side(1, 3, 4, 1.0)
	_on_side(0, 9, 10, -1.0)
	for i in 2:
		_apart(3 + i, 7 + i, (long[15 + i] + long[17 + i]) * 0.34)
		_apart(9 + i, 13 + i, (long[19 + i] + long[21 + i]) * 0.36)
		_apart(1, 11 + i, 0.33 * size)
		var side := facing.x
		var ahead_of := facing.z
		# A knee never bends forwards like a bird's: the shin stays behind the front of the thigh.
		var fore := (x[11 + i] - x[9 + i]).cross(side)
		var wide_enough := fore.length()
		if wide_enough > 0.3 * long[19 + i]:
			fore /= wide_enough
			var wrong := (x[13 + i] - x[11 + i]).dot(fore)
			if wrong > 0.0:
				var by := fore * (wrong / (light[13 + i] + light[11 + i]))
				x[13 + i] -= by * light[13 + i]
				x[11 + i] += by * light[11 + i]
		# A thigh goes back about 30 degrees and out about 50, an upper arm back about 60.
		_not_past(9 + i, 11 + i, -ahead_of, long[19 + i] * 0.5)
		_not_past(9 + i, 11 + i, side * (1 - 2 * i), long[19 + i] * 0.77)
		_not_past(9 + i, 11 + i, side * (2 * i - 1), long[19 + i] * 0.45)
		_hip_rolls(i)
		_not_past(3 + i, 5 + i, -ahead_of, long[15 + i] * 0.85)
		_not_past(3 + i, 5 + i, side * (2 * i - 1), long[15 + i] * 0.75)
		_not_behind(i)
		_not_inside(5 + i)
		_not_inside(7 + i)


## How far a thigh rolls in its hip, outwards and inwards, in radians: about what a limber athlete can do.
const ROLLS_OUT := 0.90
const ROLLS_IN := 0.70
## How far a knee that went past that comes back at a time, in metres.
const ROLLS_BACK := 0.012


## The way a knee bends, brought back to what the hip allows. `side` goes to his left along the hips, `line` from hip to ankle.
func _rolls_within(side: Vector3, line: Vector3, out: Vector3, i: int) -> Vector3:
	var plain := line.cross(side)
	if plain.length() < 0.35 or out.length_squared() < 0.000001:
		return out
	var outwards := 1.0 - 2.0 * i
	var rolled := plain.signed_angle_to(out, -line) * outwards
	var most := clampf(rolled, -ROLLS_IN, ROLLS_OUT)
	return out if most == rolled else plain.normalized().rotated(-line, most * outwards) * out.length()


func _hip_rolls(i: int) -> void:
	var line := (x[13 + i] - x[9 + i]).normalized()
	var out := (x[11 + i] - x[9 + i]).slide(line)
	# A straight leg has no side it bends to.
	if out.length() < 0.06 * size:
		return
	var may := _rolls_within((x[9] - x[10]).normalized(), line, out, i)
	if may == out:
		return
	var turns := may - out
	if limp:
		# Of a man who falls it comes back at the pace of a leg, not from one side to the other in an instant.
		turns = turns.limit_length(ROLLS_BACK * size)
	var by := turns / (light[11 + i] + (light[9 + i] + light[13 + i]) * 0.25)
	x[11 + i] += by * light[11 + i]
	x[9 + i] -= by * (0.5 * light[9 + i])
	x[13 + i] -= by * (0.5 * light[13 + i])


## No hand gets caught behind his own back: from inside his chest it comes out in front, and from behind him round his side. Outwards
## from his middle and ahead of it, and how far it comes at a time, in metres.
const BEHIND := Vector2(0.12, 0.03)
const COMES_ROUND := 0.006
## The same for whoever falls: no arm ends up on his own back, between his shoulder blades or at his nape.
const FALLEN_BEHIND := Vector2(0.25, 0.0)
## And above his waist no hand of his is further behind his breast than this, however far out: the shoulder doesn't turn that way.
const FALLEN_HAND_BACK := 0.10
const ELBOW_OUT := 0.19


func _not_behind(i: int) -> void:
	var outwards := facing.x * (1 - 2 * i)
	# An elbow that is behind him is beside him too.
	var elbow := x[5 + i] - x[1]
	var behind := smoothstep(0.02, 0.12, -elbow.dot(facing.z) / size)
	var narrow := ELBOW_OUT * size * behind - elbow.dot(outwards)
	if behind > 0.0 and narrow > 0.0:
		var out := outwards * (minf(narrow, COMES_ROUND * 2.0) / (light[5 + i] + light[1]))
		x[5 + i] += out * light[5 + i]
		x[1] -= out * light[1]
	var from := x[7 + i] - x[1]
	var fallen := limp and rises < 0
	if from.dot(facing.y) > 0.35 * size and not fallen or from.dot(facing.y) < -0.62 * size:
		return
	var most := FALLEN_BEHIND if fallen else BEHIND
	var over := most.x * size - from.dot(outwards)
	var back := most.y * size - from.dot(facing.z)
	if fallen and over <= 0.0 and from.dot(facing.y) > -0.30 * size:
		var late := back - FALLEN_HAND_BACK * size
		if late > 0.0:
			var fore := facing.z * (minf(late, COMES_ROUND) / (light[7 + i] + light[1]))
			x[7 + i] += fore * light[7 + i]
			x[1] -= fore * light[1]
		return
	if over <= 0.0 or back <= 0.0:
		return
	var way := facing.z if back < 0.13 * size else outwards
	var by := way * (minf(back if back < 0.13 * size else over, COMES_ROUND) / (light[7 + i] + light[1]))
	x[7 + i] += by * light[7 + i]
	x[1] -= by * light[1]


## His own arms don't go into his own trunk: how near the line from his back to his breast an elbow or a palm comes, and how far it
## is moved out of there at a time, in metres.
const OFF_TRUNK := 0.165
const COMES_OUT := 0.015


func _not_inside(a: int) -> void:
	var line := x[1] - x[0]
	var share := clampf((x[a] - x[0]).dot(line) / maxf(line.length_squared(), 0.0001), 0.0, 1.0)
	var off := x[a] - (x[0] + line * share)
	var far := off.length()
	if far >= OFF_TRUNK * size or far < 0.001:
		return
	var by := off * (minf(OFF_TRUNK * size - far, COMES_OUT) / (far * (light[a] + (light[0] + light[1]) * 0.25)))
	x[a] += by * light[a]
	x[0] -= by * (0.5 * light[0])
	x[1] -= by * (0.5 * light[1])


func _on_side(a: int, one: int, two: int, side: float) -> void:
	var way := facing.z * side
	var past := (x[a] - (x[one] + x[two]) * 0.5).dot(way)
	if past > 0.02 * size:
		return
	var by := way * ((absf(STAND[a].z) * size - past) / (light[a] + (light[one] + light[two]) * 0.25))
	x[a] += by * light[a]
	x[one] -= by * (0.5 * light[one])
	x[two] -= by * (0.5 * light[two])


func _apart(a: int, b: int, least: float) -> void:
	var way := x[b] - x[a]
	var far := way.length()
	if far >= least:
		return
	var by := way * ((far - least) / (far * (light[a] + light[b])))
	x[a] += by * light[a]
	x[b] -= by * light[b]


func _not_past(from: int, to: int, way: Vector3, most: float) -> void:
	var over := (x[to] - x[from]).dot(way) - most
	if over <= 0.0:
		return
	var by := way * (over / (light[from] + light[to]))
	x[from] += by * light[from]
	x[to] -= by * light[to]


## The ground under him. `rough` is how hard it holds what lies on it.
func land(rough: float, h := 1.0 / 240) -> void:
	if rises >= 0:
		_stands_on_it(h)
	elif not limp and flies < 0.0:
		_stays_planted(h)
	var lifted := 0.0
	var slides := limp and rises < 0
	var going := Vector3.ZERO
	if slides:
		for i in POINTS:
			going += (x[i] - prev[i]) * mass[i]
		going.y = 0.0
	var rubbed := Vector3.ZERO
	for i in POINTS:
		var deep := ground[i] - x[i].y
		if deep <= 0.0:
			continue
		x[i].y += deep
		lifted += deep * mass[i]
		var slid := x[i] - prev[i]
		slid.y = 0.0
		# Feet that carry him are held by act(), the rest of him rubs.
		var holds := deep * (rough if limp or i < 13 else 0.05)
		var far := slid.length()
		if far > 0.0001:
			var rubs := slid * minf(holds / far, 1.0)
			x[i] -= rubs
			rubbed -= rubs * mass[i]
		if not limp and i in [0, 1, 2, 3, 4, 5, 6, 9, 10, 11, 12] and not hand_down:
			knee_down = true
	if limp and rises < 0 and lifted > 0.0:
		_stays_down(lifted / weight, h)
		_only_slows(rubbed / weight, going / weight)


## Turf slows a man who slides over it. It never drives him on, whatever his joints press into it: nobody swims over the grass.
func _only_slows(rubbed: Vector3, going: Vector3) -> void:
	var way := going.normalized()
	var too_much := rubbed - way * clampf(rubbed.dot(way), -going.length(), 0.0)
	for i in POINTS:
		prev[i] += too_much


## The ground stops a man who has lost his feet, but it doesn't throw him up again. Joints and men on top of him may press a hand or a knee
## into it, and taking that out again only puts it right: it gives the whole man no speed upwards.
func _stays_down(lifted: float, h: float) -> void:
	var up := 0.0
	for i in POINTS:
		up += mass[i] * (x[i].y - prev[i].y)
	var over := minf(up / weight - THROWS_BACK * h, lifted)
	if over <= 0.0:
		return
	for i in POINTS:
		prev[i].y += over


# --- Getting up ---

## How well a shoe holds on the ground before it slides, and how far it may be from its place before he sets it down anew, in metres.
const HOLDS_STILL := 1.1
const SLIPS := 0.05
## How near its place a foot is set down, and how far from it he takes a step, in metres.
const SETS_DOWN := 0.10
const STANDS_WRONG := 0.22


## A shoe that carries him doesn't slide along under him: his leg keeps it where it came down, as hard as the ground lets it, as long as it
## reaches that far. The rest of him gets the same push the other way. Held by the ground alone it would brake him in every stride, and a
## receiver would be 2 m/s slower after a second.
func _stays_planted(h: float) -> void:
	var on := int(plant[0].is_finite()) + int(plant[1].is_finite())
	for i in 2:
		if not plant[i].is_finite() or tied[i] or x[13 + i].y > ground[13 + i] + 0.05:
			continue
		if x[9 + i].distance_to(plant[i]) > long[19 + i] + long[21 + i]:
			continue
		var off := Vector3(plant[i].x - x[13 + i].x, 0, plant[i].z - x[13 + i].z)
		var by := off.limit_length(HOLDS_STILL * G * h * h / (SHARE[13 + i] * on))
		var back := by * SHARE[13 + i] / (1.0 - SHARE[13 + i])
		for k in POINTS:
			x[k] += by if k == 13 + i else -back


## A foot that stands while he gets up doesn't move: the ground holds it as long as the push along it is less than his weight lets it hold.
func _stands_on_it(h: float) -> void:
	var on := 0
	for i in 2:
		if _rise_feet[i].is_finite():
			on += 1
	for i in 2:
		if not _rise_feet[i].is_finite():
			continue
		var off := Vector3(_rise_feet[i].x - x[13 + i].x, 0, _rise_feet[i].z - x[13 + i].z)
		x[13 + i] += off.limit_length(HOLDS_STILL * G * h * h / (SHARE[13 + i] * on))
		if off.length() > SLIPS:
			_rise_feet[i] = Vector3(x[13 + i].x, _rise_feet[i].y, x[13 + i].z)


## Recorded ways of getting up. He joins the one that fits how he lies, and goes on from there.
var ways_up := BseRise.from_file((BseRise as Script).resource_path.get_base_dir() + "/clips/rises.json")
## Which of them, how far he is in it in frames, and how it is turned about the vertical.
var _rise_way := 0
var _rise_at := 0.0
var _rise_turn := 0.0
## Where his hips belong over the ground by now.
var _rise_spot := Vector3.ZERO
## Where a foot stands while he gets up, or INF for one that is on its way.
var _rise_feet: Array[Vector3] = [Vector3.INF, Vector3.INF]
## How long he can go without getting any further before he gives up for a while, in seconds.
const RISE_TRIES := 1.6

## He starts to get up, if he lies still enough to. Whether he makes it depends on what is on top of him.
func get_up() -> bool:
	if not limp or rises >= 0 or dazed > 0.0 or speed.length() > lerpf(1.2, 2.2, hurries) or spin.length() > lerpf(2.5, 3.5, hurries):
		return false
	# Only from the ground: with hips or chest still up on somebody he has to get off him first.
	if hips().y > 0.50 * size or chest().y > 0.55 * size:
		return false
	var limbs := PackedVector3Array()
	for bone: Vector2i in [Vector2i(9, 11), Vector2i(10, 12), Vector2i(11, 13), Vector2i(12, 14), Vector2i(3, 5), Vector2i(4, 6), Vector2i(5, 7), Vector2i(6, 8)]:
		limbs.append((x[bone.y] - x[bone.x]).normalized())
	var found := ways_up.joins(facing, limbs)
	rises = 0
	_rise_way = int(found.x)
	_rise_at = found.y
	_rise_turn = found.z
	_rise_time = 0.0
	_rise_spot = hips()
	_rise_feet = [Vector3.INF, Vector3.INF]
	_yaw = _rise_turn
	face = _yaw
	_pose_up()
	return true


## How far out to the side a thigh goes while he gets up, in shares of its length. The recorded men spread theirs wider than looks right in pads.
const RISES_OUT := 0.50


## The same thigh, no further out than that: what it loses there it gains in front of him.
func _less_wide(thigh: Vector3, trunk: Basis, side: int) -> Vector3:
	var out := thigh.dot(trunk.x * side)
	if out <= RISES_OUT:
		return thigh
	var rest := thigh - trunk.x * side * out + trunk.z * (out - RISES_OUT)
	return trunk.x * side * RISES_OUT + rest.normalized() * sqrt(1.0 - RISES_OUT * RISES_OUT)


## The recorded pose for a body of his lengths, as low as whatever of it is lowest lets it be.
func _pose_up() -> void:
	var tips := ways_up.trunk(_rise_way, _rise_at)
	for i: int in [0, 1, 3, 4, 9, 10]:
		_goal[i] = tips * ((STAND[i] - Vector3(0, 1.06, 0)) * size)
	_goal[2] = _goal[1] + ways_up.head(_rise_way, _rise_at) * (STAND[2] - STAND[1]).length() * size
	for i in 2:
		_goal[11 + i] = _goal[9 + i] + _less_wide(ways_up.limb(_rise_way, _rise_at, i), tips, 1 - 2 * i) * long[19 + i]
		_goal[13 + i] = _goal[11 + i] + ways_up.limb(_rise_way, _rise_at, 2 + i) * long[21 + i]
		_goal[5 + i] = _goal[3 + i] + ways_up.limb(_rise_way, _rise_at, 4 + i) * long[15 + i]
		_goal[7 + i] = _goal[5 + i] + ways_up.limb(_rise_way, _rise_at, 6 + i) * long[17 + i]
	var lowest := INF
	for i in POINTS:
		lowest = minf(lowest, _goal[i].y - ROUND[i] * size)
	var turn := Basis(Vector3.UP, _rise_turn)
	_goal_high = 0.0
	_trunk_goal = turn * tips
	for i in POINTS:
		_goal[i].y -= lowest
		_goal_high += _goal[i].y * SHARE[i]
		_goal[i] = turn * _goal[i]
		_goal_speed[i] = Vector3.ZERO


## Muscles shape him, and only the ground under what touches it lifts and turns him.
func _climb(h: float, grip: float) -> void:
	var root := hips()
	var hip_goal := (_goal[9] + _goal[10]) * 0.5
	var hung := facing * _trunk_goal.inverse()
	# Until his trunk is about right his limbs go with it. Then they go to their places on the ground.
	var right := clampf(1.0 - tilt * 0.9, 0.0, 1.0)
	var sum := Vector3.ZERO
	var moved := PackedVector3Array()
	moved.resize(POINTS)
	for i in POINTS:
		var by := _goal[i] - hip_goal
		var to := root + (hung * by).lerp(by, right if i >= 5 else 0.0)
		if i >= 13 and _rise_feet[i - 13].is_finite():
			to = _rise_feet[i - 13]
		elif i >= 11 and i < 13 and _rise_feet[i - 11].is_finite():
			# The knee of a standing leg is where foot and hip leave it, on the side the recording has it.
			to = _bend(x[i - 2], _rise_feet[i - 11], long[8 + i], long[10 + i], to - x[i - 2])[0]
		elif i >= 11:
			# A foot or a knee that has to go somewhere else is lifted there, not dragged.
			to.y += minf(Vector2(to.x - x[i].x, to.z - x[i].z).length() * 0.45, 0.20)
		var kick := (((to - x[i]) * 11.0 + speed + trunk_spin.cross(x[i] - middle) * (1.0 - right) - v[i]) * 0.25).limit_length(90.0 * h * _power)
		moved[i] = kick
		sum += kick * SHARE[i]
	var twist := Vector3.ZERO
	for i in POINTS:
		twist += (x[i] - middle).cross(moved[i] - sum) * mass[i]
	# What of him is on the ground, and how far that reaches: more than that no push from the ground can turn him.
	var props := 0
	var mid := Vector3.ZERO
	for i in POINTS:
		if x[i].y < ground[i] + (0.03 if i < 13 or not _rise_feet[i - 13].is_finite() else 0.08):
			props += 1
			mid += x[i]
	var rise := 0.0
	var turning := Vector3.ZERO
	var holds := Vector3.ZERO
	if props > 0:
		mid /= props
		var reach := 0.12
		for i in POINTS:
			if x[i].y < ground[i] + 0.03:
				reach = maxf(reach, Vector2(x[i].x - mid.x, x[i].z - mid.z).length())
		rise = clampf(G + 60.0 * (_goal_high - middle.y) - 11.0 * speed.y, 0.0, 1.3 * G * _power)
		var drifts := Vector3(_rise_spot.x - root.x, 0, _rise_spot.z - root.z) * 4.0
		holds = ((drifts - Vector3(speed.x, 0, speed.z)) * 7.0).limit_length(grip * 0.6 * rise)
		var error := (_trunk_goal * facing.inverse()).get_rotation_quaternion()
		if error.w < 0.0:
			error = -error
		var off := Vector3(error.x, error.y, error.z) * 2.0
		tilt = off.length()
		turning = _inertia * ((off * 7.0).limit_length(5.0) - trunk_spin) * 12.0
		turning = turning.limit_length(weight * maxf(rise, G) * minf(reach, 0.45))
	var whirl := _eased * (turning * h - twist)
	for i in POINTS:
		v[i] += moved[i] - sum + whirl.cross(x[i] - middle) + (holds + Vector3(0, rise - G, 0)) * h


## Goes on in the recording as far as his body has come, and gives up for a while when he can't.
func _get_on(step: float) -> void:
	# Whoever is held down or not there yet waits for his body: the recording never runs ahead of him.
	var behind := maxf(absf(middle.y - _goal_high) / (0.16 * size), tilt / 0.60)
	var goes := clampf(1.6 - behind, 0.0, 1.0) * springs * lerpf(1.0, ways_up.hurry(_rise_way, _rise_at), hurries)
	_rise_time = 0.0 if goes > 0.3 else _rise_time + step
	var leg := long[19] + long[21]
	_rise_spot += Basis(Vector3.UP, _rise_turn) * ways_up.goes(_rise_way, _rise_at) * leg * goes * step
	_rise_at += goes * ways_up.rate * step
	# A foot that stands stays where it is, and his hips go where the recorded ones are over it.
	var root := hips()
	var over := Vector3.ZERO
	var on := 0
	var hip_goal := (_goal[9] + _goal[10]) * 0.5
	for i in 2:
		if not ways_up.stands_on(_rise_way, _rise_at, i) or x[13 + i].distance_to(x[9 + i]) > leg * 1.01:
			_rise_feet[i] = Vector3.INF
			continue
		# It is set down where it belongs. One that stands wrong steps there, as long as the other one stands.
		var off_by := x[13 + i] - root - (_goal[13 + i] - hip_goal)
		off_by.y = 0.0
		if not _rise_feet[i].is_finite():
			if x[13 + i].y < ground[13 + i] + 0.05 and off_by.length() < (SETS_DOWN if _rise_feet[1 - i].is_finite() else STANDS_WRONG):
				_rise_feet[i] = Vector3(x[13 + i].x, ground[13 + i], x[13 + i].z)
		elif off_by.length() > STANDS_WRONG and _rise_feet[1 - i].is_finite():
			_rise_feet[i] = Vector3.INF
			continue
		if _rise_feet[i].is_finite():
			over += _rise_feet[i] - (_goal[13 + i] - hip_goal)
			on += 1
	if on > 0:
		over /= on
		over.y = _rise_spot.y
		_rise_spot = _rise_spot.move_toward(over, 1.2 * step)
	# Where he has been pushed to is where he goes on.
	var off := Vector3(root.x - _rise_spot.x, 0, root.z - _rise_spot.z)
	_rise_spot += off - off.limit_length(0.12)
	if _rise_at >= ways_up.lasts(_rise_way):
		rises = -1
		limp = false
		knee_down = false
		_lean = acos(clampf(facing.y.y, -1.0, 1.0))
		_low = clampf(hips().y / (STAND[9].y * size), 0.62, 1.0)
		_stands_up = STANDS_UP
		# He pushes up from the feet he has under him: neither is taken away before he is up.
		for i in 2:
			foot_to[i] = Vector3(x[13 + i].x, 0.09, x[13 + i].z)
			# Where he stood before he fell is forgotten.
			plant[i] = foot_to[i]
			_shift[i] = -1.0
			_late[i] = Vector3.ZERO
		_into = Vector2.ZERO
		_feet = Vector2.ZERO
		want = Vector3.ZERO
		_speed_before = speed
		make_pose(step)
	elif _rise_time > RISE_TRIES or (facing.y.y < TIPS_OVER and hips().y > x[2].y + 0.10 * size and facing.y.dot(_trunk_goal.y) < 0.75):
		# Nobody can hold him down for ever, and nobody gets up by way of his own head: he lets himself drop and tries again.
		rises = -1
		dazed = 0.6
	else:
		_pose_up()


## From here on, in how far his trunk points up, he has tipped over on the way up.
const TIPS_OVER := -0.30


## What the last tick took out of him, and what that leaves of him now.
func breathe(step: float) -> void:
	if stamina == null:
		return
	var flat := Vector2(speed.x, speed.z).length()
	var gains := 0.0 if limp else Vector2(speed.x, speed.z).normalized().dot(Vector2(wishes.x, wishes.z))
	stamina.spend(BseStamina.costs(flat if not limp else 0.0, gains, load / weight if drives and not limp else 0.0), step)
	_legs = stamina.legs()
	_power = stamina.strength()
	_sure = stamina.control()


## How fast something that lies on the ground may come off it by itself, in m/s.
const THROWS_BACK := 0.4
## A man who has no control over his body: no limb of his goes faster past the rest of him than this, and nothing throws him up faster, in
## m/s. Squeezed between two solid things a joint would otherwise shoot out.
const FLAILS := 12.0
## Nobody throws a leg about while he gets up.
const FLAILS_RISING := 5.5
const THROWN_UP := 3.0


## Whether somebody on his feet ran into him in this short step. Two who lie in a heap are pushed out of each other, and that alone gives
## neither of them speed upwards. A foot or a knee that runs into him moves him a little, but it throws no man of 100 kilos into the air:
## so fast, in m/s, he may come up from that; an estimate.
var struck := false
const KICKED_UP := 1.0


func _speed_up() -> float:
	var up := 0.0
	for i in POINTS:
		up += mass[i] * v[i].y
	return up / weight


func _rises_no_more(was: float) -> void:
	var over := _speed_up() - maxf(was, KICKED_UP if struck else THROWS_BACK)
	if over <= 0.0:
		return
	for i in POINTS:
		v[i].y -= over


func settle(h: float) -> void:
	var lies := limp and rises < 0
	var before := _speed_up() if lies else 0.0
	for i in POINTS:
		var was := v[i].y
		v[i] = (x[i] - prev[i]) / h
		# Turf gives way and doesn't throw anybody back up: a joint that pushes a part of him into it doesn't make him jump.
		if lies and x[i].y < ground[i] + 0.005 and v[i].y > THROWS_BACK:
			v[i].y = maxf(minf(v[i].y, was), THROWS_BACK)
		# The ground is solid too, however hard somebody lies on him.
		if x[i].y < ground[i]:
			x[i].y = ground[i]
			v[i].y = maxf(v[i].y, 0.0)
	if limp or rises > 0.0:
		_flails()
	if lies:
		_rises_no_more(before)
	struck = false


func _flails() -> void:
	var most := FLAILS if rises < 0 else FLAILS_RISING
	var all := Vector3.ZERO
	for i in POINTS:
		all += v[i] * SHARE[i]
	var too_high := maxf(all.y - THROWN_UP, 0.0)
	var lost := Vector3.ZERO
	for i in POINTS:
		var own := v[i] - all
		if own.length_squared() > most * most:
			v[i] = all + own.limit_length(most)
			lost += (own - own.limit_length(most)) * SHARE[i]
	for i in POINTS:
		v[i] += lost
		v[i].y -= too_high


## How fast a falling man may turn over, in radians a second, as long as his back is no lower than level, and past level, where his legs
## would go over his head. Estimates.
const TURNS_FALLING := 6.5
const TURNS_ON_HEAD := 0.6
## How far up his back still points when that begins and when it is all there, 1 is upright and 0 level; estimates.
const FLAT_FROM := Vector2(0.70, 0.25)


## Somebody who loses his feet lands on his back, his front or his side. He spreads his arms and arches against the turn, so he hardly ever
## goes head over heels. This takes away only the turning that is too much and nothing of where he goes.
func _lands_flat() -> void:
	var at := Vector3.ZERO
	var goes := Vector3.ZERO
	for i in POINTS:
		at += x[i] * SHARE[i]
		goes += v[i] * SHARE[i]
	var turns := Vector3.ZERO
	for i in POINTS:
		turns += (x[i] - at).cross(v[i] - goes) * SHARE[i]
	turns.y = 0.0
	if turns.length_squared() < 0.0001:
		return
	var around := turns.normalized()
	var inertia := 0.0
	for i in POINTS:
		inertia += (x[i] - at).cross(around).length_squared() * SHARE[i]
	var fast := turns.length() / maxf(inertia, 0.02)
	var back := (x[BREAST] - (x[HIP_L] + x[HIP_R]) * 0.5).normalized()
	var most := TURNS_FALLING
	if around.cross(back).y < 0.0:
		most = lerpf(TURNS_FALLING, TURNS_ON_HEAD, smoothstep(FLAT_FROM.x, FLAT_FROM.y, back.y))
	if fast <= most:
		return
	for i in POINTS:
		v[i] -= around.cross(x[i] - at) * (fast - most)


## Up to how far from upright a trunk is never one that falls, whatever lean he was after, in radians.
const STILL_UP := 0.70


## How long somebody can hang near level in the air before he is falling, in seconds.
const HANGS := 0.08


## How long a man whom nobody holds has to get his trunk back under control, in seconds, and how far up it must still point for that, 1 is
## upright. Estimates.
const CATCHES := 0.15
const CAUGHT := 0.50
var _off := 0.0


## Whether he has lost his feet. Called once a tick.
func check_fall(now: float, step: float) -> void:
	look()
	dazed = maxf(dazed - step, 0.0)
	var jolt := (speed - _speed_before).length() - 0.5
	_speed_before = speed
	if jolt > 0.5:
		dazed = maxf(dazed, minf(jolt * 0.16, 0.6) * shaken)
	if rises >= 0:
		_get_on(step)
	if limp:
		if rises < 0:
			_lands_flat()
		return
	if flies >= 0.0:
		flies += step
		if flies > 0.2 and (chest().y < 0.42 * size or flies > 0.8):
			goes_down(now)
		return
	if _tips_over(step):
		# He goes over whole, round his feet, and not only with his back.
		for i in POINTS:
			v[i] += tips_to * (tips.y * (x[i].y - middle.y))
		goes_down(now)
		tips = Vector2.ZERO
		return
	# A trunk near level and no foot on the ground: nothing carries him, whatever pose he is after.
	_hangs = _hangs + step if facing.y.y < 0.42 and not on_feet and not hand_down else 0.0
	if _hangs > HANGS:
		_hangs = 0.0
		goes_down(now)
		return
	var up := facing.y.dot(_trunk_goal.y)
	# Knocked upright out of a deep lean he still stands: only whoever is also far from upright has lost his feet.
	var off := up < cos(0.95) and facing.y.y < cos(STILL_UP)
	# Nobody has hold of him and he isn't far over yet: he gets a moment to catch himself.
	_off = _off + step if off and steadied > 0.0 and facing.y.y > CAUGHT else 0.0
	if off and (_off == 0.0 or _off > CATCHES) or hips().y < 0.45 * _low * size:
		_off = 0.0
		goes_down(now)


## With a leg held he stands like a pole on the feet he has: once his weight is outside them, it pulls him over. With one leg free he can
## still hop after his weight, so that only half of it counts.
func _tips_over(step: float) -> bool:
	if not (tied[0] or tied[1] or swept != Vector3.ZERO) or hand_down:
		tips = tips.move_toward(Vector2.ZERO, step * 2.0)
		return false
	var off := middle - (x[13] + x[14]) * 0.5
	off.y = 0.0
	var both := tied[0] and tied[1] or swept != Vector3.ZERO
	var beyond := off.length() - base * _sure * (0.5 if both else 0.9)
	if beyond > 0.0:
		tips_to = off.normalized()
	tips.y += G * beyond / maxf(middle.y, 0.4) * (1.0 if both else 0.5) * step
	tips.y = maxf(tips.y, -1.5)
	if swept != Vector3.ZERO:
		# His feet stay and his weight goes on: that is a turn round his feet, as fast as he is driven for how tall he stands.
		tips_to = swept.normalized()
		tips.y = maxf(tips.y, TURNS_OVER * swept.length() / maxf(middle.y, 0.4))
	tips.x = maxf(tips.x + tips.y * step, 0.0)
	if tips.x == 0.0:
		tips.y = maxf(tips.y, 0.0)
	return tips.x > TIPS


# --- Checks that know nothing of how he is solved ---

## The worst change of a bone's length, as a share of it.
func strain() -> float:
	var worst := 0.0
	for k in long.size():
		worst = maxf(worst, absf(x[BONES[k * 2]].distance_to(x[BONES[k * 2 + 1]]) / long[k] - 1.0))
	return worst


## How far the worst knee is bent the wrong way, in degrees.
func wrong_knee() -> float:
	var worst := 0.0
	for i in 2:
		var thigh := (x[11 + i] - x[9 + i]).normalized()
		var shin := (x[13 + i] - x[11 + i]).normalized()
		var fore := thigh.cross(facing.x)
		if fore.length() > 0.5 and shin.dot(fore) > 0.0:
			worst = maxf(worst, rad_to_deg(asin(clampf(shin.dot(fore.normalized()), 0, 1))))
	return worst


## How far the head is bent from the line of the trunk, in degrees.
func neck() -> float:
	return rad_to_deg((x[2] - x[1]).angle_to(facing * (STAND[2] - STAND[1])))
