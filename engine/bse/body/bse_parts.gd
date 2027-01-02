class_name BseParts
extends RefCounted
## The solid parts of a body as capsules, measured from the finished skeleton, how deep two of them are in each other, and how both
## give way: arms before bodies, along the floor, and pushed rather than thrown. Nothing solid goes through anything solid.

## Where a part begins and ends, and how thick it is from the middle to the skin at an even size.
const BODY := {
	"trunk": ["pelvis", "chest", 0.105], "head": ["head", "head", 0.085],
	"thigh_L": ["thigh_L", "shin_L", 0.062], "thigh_R": ["thigh_R", "shin_R", 0.062],
	"calf_L": ["shin_L", "foot_L", 0.045], "calf_R": ["shin_R", "foot_R", 0.045],
	"upper arm_L": ["upper_arm_L", "forearm_L", 0.042], "upper arm_R": ["upper_arm_R", "forearm_R", 0.042],
	"forearm_L": ["forearm_L", "hand_L", 0.032], "forearm_R": ["forearm_R", "hand_R", 0.032],
	"hand_L": ["hand_L", "middle_1_L", 0.022], "hand_R": ["hand_R", "middle_1_R", 0.022],
}

## What moves to get a part out of something: 0 and 1 are his arms, 2 and 3 his legs, 4 his whole body over his feet.
const MOVES := {"trunk": 4, "head": 4, "upper arm_L": 4, "upper arm_R": 4, "forearm_L": 0, "hand_L": 0, "forearm_R": 1, "hand_R": 1,
	"thigh_L": 2, "calf_L": 2, "foot_L": 2, "thigh_R": 3, "calf_R": 3, "foot_R": 3}
## How far each of these goes at most, and how fast, in metres and seconds.
const MOST: Array[float] = [0.32, 0.32, 0.16, 0.16, 0.16]
const FAST := 3.6
const BACK := 0.5
## A hand that holds something doesn't take its time: it goes back to it as soon as the way is free.
const BACK_TO_IT := 2.5
## And it isn't pushed further off than this.
const OFF_IT := 0.20
## They stay this far from each other.
const SKIN := 0.05
## How far ahead they see each other coming, in seconds, and how much sooner that lets them make room at most.
const AHEAD := 0.07
const SOONER := 0.14

## How far arms, legs and body are pushed aside now, in the world.
var aside: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _speed: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _deep: Array[float] = [-1.0, -1.0, -1.0, -1.0, -1.0]
var _out: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var skeleton: Skeleton3D
var _took := 0.0
var _when := -1
## Whoever stands close now. What is left of a touch an arm stops at, see `stops`.
var near: Array[BseParts] = []
var _bones := {}
## How early he makes room, in metres between the two.
var skin := SKIN
## How far ahead he sees somebody coming, and how much sooner that lets him make room.
var ahead := AHEAD
var sooner := SOONER
## How much further than from the rest of him a hand stays away from somebody's head, in metres.
var off_heads := 0.0
## The real shape of his trunk, when it is known: hands of others stop at that, and not at the round one.
var shape: BseOwnBody
## How much further than the rest of them two heads stay from each other.
var heads_apart := 0.0
## How much of a body each part weighs. What is left are the hands and the feet.
const WEIGHS := {"trunk": 0.50, "head": 0.08, "upper arm_L": 0.027, "upper arm_R": 0.027, "forearm_L": 0.022, "forearm_R": 0.022,
	"thigh_L": 0.10, "thigh_R": 0.10, "calf_L": 0.061, "calf_R": 0.061}
var most: Array[float] = MOST.duplicate()
## The same as lists: every bone once and where it is now, and per part its name, which two of them it joins and how thick it is.
var _used := PackedInt32Array()
var _places := PackedVector3Array()
var _names: Array[String] = []
var _from := PackedInt32Array()
var _to := PackedInt32Array()
var _thick := PackedFloat32Array()
var _head := 0
## Which way each foot points and where its sole is, seen from its bone.
var _soles: Array = []
## Per part: from, to (in the world) and how thick.
var parts := {}


## `body` is for somebody who wears more, or has other bones: the same names with ends and thickness of its own.
func _init(of: Skeleton3D, body := BODY) -> void:
	skeleton = of
	for name: String in body:
		_bones[name] = [skeleton.find_bone(body[name][0]), skeleton.find_bone(body[name][1]), body[name][2]]
		for end in 2:
			if not _used.has(_bones[name][end]):
				_used.append(_bones[name][end])
		_names.append(name)
		_from.append(_used.find(_bones[name][0]))
		_to.append(_used.find(_bones[name][1]))
		_thick.append(body[name][2])
	_places.resize(_used.size())
	_head = _names.find("head")
	for side: String in ["_L", "_R"]:
		var back := skeleton.get_bone_global_rest(_bones["calf" + side][1]).basis.orthonormalized().inverse()
		_soles.append([back * Vector3.BACK, back * Vector3.DOWN])


## time is how long ago he was measured last. With it he sees somebody coming, and not only when they touch.
## at is where his skeleton stands, for somebody who is worked out on another core: only the first one may ask for it.
func measure(time := 0.0, at: Variant = null) -> void:
	_took = time
	_when = Engine.get_process_frames()
	var out: Transform3D = skeleton.global_transform if at == null else at
	var size := out.basis.get_scale().y
	for i in _used.size():
		_places[i] = out * skeleton.get_bone_global_pose(_used[i]).origin
	for i in _names.size():
		var from := _places[_from[i]]
		var to := _places[_to[i]]
		if i == _head:
			from.y += 0.09 * size
			to = from
		_part(_names[i], from, to, _thick[i] * size)
	for i in 2:
		# The shoe, from the heel to the toes.
		var side := "_L" if i == 0 else "_R"
		var foot := out * skeleton.get_bone_global_pose(_bones["calf" + side][1])
		var turned := foot.basis.orthonormalized()
		var ahead := turned * (_soles[i][0] as Vector3)
		var down := turned * (_soles[i][1] as Vector3)
		_part("foot" + side, foot.origin + down * 0.035 * size - ahead * 0.02 * size, foot.origin + down * 0.045 * size + ahead * 0.15 * size, 0.042 * size)


## How far his weight is off his feet along the floor, one way: below 0 behind his heels, above 0 ahead of his toes, and 0 over them. Nobody
## stands like that without falling.
func off_balance(way: Vector3) -> float:
	var weight := 0.0
	var all := 0.0
	for name: String in WEIGHS:
		weight += (parts[name][3] as Vector3).dot(way) * float(WEIGHS[name])
		all += float(WEIGHS[name])
	weight /= all
	var back := INF
	var front := -INF
	for name: String in ["foot_L", "foot_R"]:
		for end in 2:
			var at := (parts[name][end] as Vector3).dot(way)
			back = minf(back, at)
			front = maxf(front, at)
	return minf(weight - back, 0.0) + maxf(weight - front, 0.0)


## Puts a part where it is now, with its middle and how far it goes from there.
func _part(name: String, from: Vector3, to: Vector3, thick: float) -> void:
	var middle := (from + to) * 0.5
	var moves := Vector3.ZERO
	if parts.has(name):
		# The same picture again changes nothing.
		moves = (middle - (parts[name][3] as Vector3)) / _took if _took > 0.0 else parts[name][5]
	parts[name] = [from, to, thick, middle, from.distance_to(to) * 0.5 + thick, moves.limit_length(12.0)]


func _felt(what: int, deep: float, out: Vector3) -> void:
	if deep > _deep[what]:
		_deep[what] = deep
		_out[what] = out


## Finds where two players touch. What is lighter gives way: an arm to a body, and two arms or two bodies each half.
static func meet(one: BseParts, two: BseParts) -> void:
	var apart: Vector3 = (one.parts["trunk"][0] as Vector3) - (two.parts["trunk"][0] as Vector3)
	apart = Vector3(apart.x, 0, apart.z).normalized()
	# A ball round all of the other one: what isn't in it touches none of his parts.
	var trunk: Vector3 = two.parts["trunk"][3]
	var around := maxf(one.heads_apart, 0.0) + 0.001
	var widest := 0.0
	for b: Array in two.parts.values():
		widest = maxf(widest, trunk.distance_to(b[3]) + b[4])
	around += widest
	for name: String in one.parts:
		var a: Array = one.parts[name]
		var half: Vector3 = a[3]
		var long: float = a[4] + one.skin + one.sooner
		if half.distance_squared_to(trunk) > (long + around) * (long + around):
			continue
		var mine: int = MOVES[name]
		for with: String in two.parts:
			var b: Array = two.parts[with]
			var there: Vector3 = b[3]
			var room: float = long + b[4] + (one.heads_apart if name == "head" else 0.0)
			if half.distance_squared_to(there) > room * room:
				continue
			var near := Geometry3D.get_closest_points_between_segments(a[0], a[1], b[0], b[1])
			var gap := near[0] - near[1]
			var deep: float = a[2] + b[2] + one.skin - gap.length()
			var his: int = MOVES[with]
			if name == "head" and with == "head":
				deep += maxf(one.heads_apart, two.heads_apart)
			var out := gap.normalized()
			deep += clampf(((b[5] as Vector3) - (a[5] as Vector3)).dot(out) * one.ahead, 0.0, one.sooner)
			if out.length_squared() < 0.5:
				out = (half - there).normalized()
			if mine >= 2 and his >= 2:
				# Bodies and legs give way along the floor.
				out = Vector3(out.x, 0, out.z).normalized() if absf(out.y) < 0.95 else Vector3((half - there).x, 0, (half - there).z).normalized()
				if gap.length_squared() < 0.0036 and apart != Vector3.ZERO and out.dot(apart) < 0.5:
					# They are crossed: out of it is back to his own side.
					out = (out * 0.3 + apart).normalized()
			if (mine < 2) == (his < 2):
				one._felt(mine, deep * 0.5, out)
				two._felt(his, deep * 0.5, -out)
				# An upper arm that is out to the side also comes in.
				if mine == 4 and name.begins_with("upper"):
					one._felt(0 if name.ends_with("L") else 1, deep, out)
				if his == 4 and with.begins_with("upper"):
					two._felt(0 if with.ends_with("L") else 1, deep, -out)
			elif mine < 2:
				one._felt(mine, deep, out)
			else:
				two._felt(his, deep, -out)


## How far a forearm with its hand, from elbow to knuckles, has to go to be out of everybody who stands close. A hand that gets to a body
## stops there: what a body does by making room comes too late for a quick one. `time` is how long a picture takes, `thick` half an arm.
## `shoulder` and `reach`: no further than that from there, so an arm that is too short goes round him instead.
func stops(elbow: Vector3, wrist: Vector3, knuckles: Vector3, thick: float, time: float, shoulder := Vector3.ZERO, reach := INF) -> Vector3:
	var goes := Vector3.ZERO
	for turn in 3:
		var more := _stops(elbow + goes * 0.5, wrist + goes, knuckles + goes, thick, time)
		goes += more
		if more.length_squared() < 0.000004:
			break
		if reach < INF:
			goes = shoulder + (wrist + goes - shoulder).limit_length(reach) - wrist
	return goes.limit_length(0.25)


func _stops(elbow: Vector3, wrist: Vector3, knuckles: Vector3, thick: float, time: float) -> Vector3:
	var goes := Vector3.ZERO
	for other in near:
		# Who was worked out before him in this picture is where he is, the others will have moved on.
		var on := 0.0 if other._when == Engine.get_process_frames() else time
		for name: String in other.parts:
			if name.begins_with("foot") or name.begins_with("calf"):
				continue
			var part: Array = other.parts[name]
			var by: Vector3 = (part[5] as Vector3) * on
			var more := off_heads if name == "head" else 0.0
			var room: float = part[4] + more + 0.30
			if (wrist + goes).distance_squared_to((part[3] as Vector3) + by) > room * room:
				continue
			for turn in 2:
				var from := elbow if turn == 0 else wrist + goes
				var to := (wrist if turn == 0 else knuckles) + goes
				var ends := Geometry3D.get_closest_points_between_segments(from, to, (part[0] as Vector3) + by, (part[1] as Vector3) + by)
				var gap := ends[0] - ends[1]
				var deep: float = (part[2] as float) + more + thick - gap.length()
				if deep > 0.0 and gap.length_squared() > 0.000001:
					# Near the elbow the wrist has further to go for the same way out.
					var share := 1.0 if turn == 1 else clampf(ends[0].distance_to(from) / maxf(from.distance_to(to), 0.01), 0.4, 1.0)
					goes += gap.normalized() * deep / share
				if turn == 1 and name == "trunk" and other.shape != null and gap.length_squared() > 0.000001:
					var out := gap.normalized()
					var inside := 0.0
					for share: float in [0.0, 1.0, 1.7]:
						inside = maxf(inside, other.shape.world_out((wrist + goes).lerp(knuckles + goes, share) - by, thick * 0.7, out))
					goes += out * inside
	return goes


## Something round next to him: his legs make room for it.
func meet_ball(at: Vector3, radius: float) -> void:
	for name: String in parts:
		if MOVES[name] != 2 and MOVES[name] != 3:
			continue
		var part: Array = parts[name]
		var gap := Geometry3D.get_closest_point_to_segment(at, part[0], part[1]) - at
		_felt(MOVES[name], radius + part[2] + SKIN - gap.length(), Vector3(gap.x, 0, gap.z).normalized())


## Moves everything that touched something further out of it, and lets the rest come back.
func give_way(time: float, holds: Array[bool]) -> void:
	for name: String in ["forearm_L", "hand_L", "forearm_R", "hand_R"]:
		if holds[MOVES[name]]:
			continue
		var arm: Array = parts[name]
		var trunk: Array = parts["trunk"]
		var near := Geometry3D.get_closest_points_between_segments(arm[0], arm[1], trunk[0], trunk[1])
		_felt(MOVES[name], arm[2] + trunk[2] - near[0].distance_to(near[1]), (near[0] - near[1]).normalized())
	for i in 5:
		var want := Vector3.ZERO
		if _deep[i] > 0.0:
			# As far as it takes, and not further when a picture takes long.
			want = _out[i] * minf(_deep[i] * 30.0, minf(FAST, _deep[i] / maxf(time, 0.001)))
		elif time > 0.0:
			want = (-aside[i] / time).limit_length(minf(-_deep[i] * 16.0, BACK_TO_IT if i < 2 and holds[i] else BACK))
		# Pushed, not thrown: no jump when it starts or stops.
		_speed[i] = _speed[i].move_toward(want, 100.0 * time)
		if i == 1 and holds[0] and holds[1]:
			# Both hands are on the ball, so it goes where they go together.
			_speed[0] = (_speed[0] + _speed[1]) * 0.5
			_speed[1] = _speed[0]
			aside[0] = (aside[0] + aside[1]) * 0.5
			aside[1] = aside[0]
		aside[i] = (aside[i] + _speed[i] * time).limit_length(OFF_IT if i < 2 and holds[i] else most[i])
		_deep[i] = -1.0


## How deep a ball is in the deepest part, and in which: [metres, name].
func ball_in(at: Vector3, radius: float) -> Array:
	var most := [-9.0, ""]
	for name: String in parts:
		var part: Array = parts[name]
		var deep: float = BseSolid.ball_deep(at, part[0], part[1], radius + part[2])
		if deep > most[0]:
			most = [deep, name]
	return most


static func between(one: Array, two: Array) -> float:
	return BseSolid.deep(one[0], one[1], two[0], two[1], one[2] + two[2])


## How deep this figure is in another one: [metres, own part, the other's part].
func deep_in(other: BseParts) -> Array:
	var most := [-9.0, "", ""]
	for name: String in parts:
		var one: Array = parts[name]
		for with: String in other.parts:
			var two: Array = other.parts[with]
			var deep := between(one, two)
			if deep > most[0]:
				most = [deep, name, with]
	return most
