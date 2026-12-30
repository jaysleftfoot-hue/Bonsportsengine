class_name LiveSolid
extends RefCounted
## The solid parts of a figure as capsules, measured from the finished skeleton, and how deep two things are in each other.
## Only the ball in the net may go through anything.

## Where a part begins and ends, and how thick it is from the middle to the skin at an even size.
const PARTS := {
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
## They stay this far from each other.
const SKIN := 0.05

## How far arms, legs and body are pushed aside now, in the world.
var aside: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _speed: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _deep: Array[float] = [-1.0, -1.0, -1.0, -1.0, -1.0]
var _out: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var skeleton: Skeleton3D
var _bones := {}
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


func _init(of: Skeleton3D) -> void:
	skeleton = of
	for name: String in PARTS:
		_bones[name] = [skeleton.find_bone(PARTS[name][0]), skeleton.find_bone(PARTS[name][1]), PARTS[name][2]]
		for end in 2:
			if not _used.has(_bones[name][end]):
				_used.append(_bones[name][end])
		_names.append(name)
		_from.append(_used.find(_bones[name][0]))
		_to.append(_used.find(_bones[name][1]))
		_thick.append(PARTS[name][2])
	_places.resize(_used.size())
	_head = _names.find("head")
	for side: String in ["_L", "_R"]:
		var back := skeleton.get_bone_global_rest(_bones["calf" + side][1]).basis.orthonormalized().inverse()
		_soles.append([back * Vector3.BACK, back * Vector3.DOWN])


func measure() -> void:
	var out := skeleton.global_transform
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


## Puts a part where it is now, with its middle and how far it goes from there.
func _part(name: String, from: Vector3, to: Vector3, thick: float) -> void:
	parts[name] = [from, to, thick, (from + to) * 0.5, from.distance_to(to) * 0.5 + thick]


func _felt(what: int, deep: float, out: Vector3) -> void:
	if deep > _deep[what]:
		_deep[what] = deep
		_out[what] = out


## Finds where two players touch. What is lighter gives way: an arm to a body, and two arms or two bodies each half.
static func meet(one: LiveSolid, two: LiveSolid) -> void:
	for name: String in one.parts:
		var a: Array = one.parts[name]
		var mine: int = MOVES[name]
		var half: Vector3 = a[3]
		var long: float = a[4] + SKIN
		for with: String in two.parts:
			var b: Array = two.parts[with]
			var there: Vector3 = b[3]
			var room: float = long + b[4]
			if half.distance_squared_to(there) > room * room:
				continue
			var near := Geometry3D.get_closest_points_between_segments(a[0], a[1], b[0], b[1])
			var gap := near[0] - near[1]
			var deep: float = a[2] + b[2] + SKIN - gap.length()
			var his: int = MOVES[with]
			var out := gap.normalized()
			if out.length_squared() < 0.5:
				out = (half - there).normalized()
			if mine >= 2 and his >= 2:
				# Bodies and legs give way along the floor.
				out = Vector3(out.x, 0, out.z).normalized() if absf(out.y) < 0.95 else Vector3((half - there).x, 0, (half - there).z).normalized()
			if (mine < 2) == (his < 2):
				one._felt(mine, deep * 0.5, out)
				two._felt(his, deep * 0.5, -out)
			elif mine < 2:
				one._felt(mine, deep, out)
			else:
				two._felt(his, deep, -out)


## A ball bouncing next to him: his legs make room for it.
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
			want = _out[i] * minf(_deep[i] * 30.0, FAST)
		elif time > 0.0:
			want = (-aside[i] / time).limit_length(minf(-_deep[i] * 16.0, BACK))
		# Pushed, not thrown: no jump when it starts or stops.
		_speed[i] = _speed[i].move_toward(want, 100.0 * time)
		if i == 1 and holds[0] and holds[1]:
			# Both hands are on the ball, so it goes where they go together.
			_speed[0] = (_speed[0] + _speed[1]) * 0.5
			_speed[1] = _speed[0]
			aside[0] = (aside[0] + aside[1]) * 0.5
			aside[1] = aside[0]
		aside[i] = (aside[i] + _speed[i] * time).limit_length(MOST[i])
		_deep[i] = -1.0


## How deep a ball is in the deepest part, and in which: [metres, name].
func ball_in(at: Vector3, radius: float) -> Array:
	var most := [-9.0, ""]
	for name: String in parts:
		var part: Array = parts[name]
		var deep: float = radius + part[2] - at.distance_to(Geometry3D.get_closest_point_to_segment(at, part[0], part[1]))
		if deep > most[0]:
			most = [deep, name]
	return most


static func between(one: Array, two: Array) -> float:
	var near := Geometry3D.get_closest_points_between_segments(one[0], one[1], two[0], two[1])
	return one[2] + two[2] - near[0].distance_to(near[1])


## How deep he is in the rim, the glass or the stand: [metres, part, what].
func basket_in() -> Array:
	var most := [-9.0, "", ""]
	for name: String in parts:
		var part: Array = parts[name]
		for step in 5:
			var at: Vector3 = (part[0] as Vector3).lerp(part[1], step / 4.0)
			var way := signf(at.x)
			var x := at.x * way - BallFlight.HOOP_X
			var flat := Vector2(x, at.z)
			var ring := Vector2(flat.length() - BallFlight.RING, at.y - BallFlight.RIM_Y).length()
			var low := Basket.HEIGHT - 6 * Build.INCH
			var glass := Vector3(clampf(x, Basket.GLASS, Basket.GLASS + 0.05), clampf(at.y, low, low + Basket.BOARD.y), clampf(at.z, -Basket.BOARD.x / 2.0, Basket.BOARD.x / 2.0))
			for one: Array in [[part[2] + Basket.STEEL - ring, "rim"], [part[2] - Vector3(x, at.y, at.z).distance_to(glass), "glass"]]:
				if one[0] > most[0]:
					most = [one[0], name, one[1]]
	return most


## How deep this figure is in another one: [metres, own part, the other's part].
func deep_in(other: LiveSolid) -> Array:
	var most := [-9.0, "", ""]
	for name: String in parts:
		var one: Array = parts[name]
		for with: String in other.parts:
			var two: Array = other.parts[with]
			var deep := between(one, two)
			if deep > most[0]:
				most = [deep, name, with]
	return most
