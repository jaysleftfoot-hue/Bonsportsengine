class_name BseOwnBody
extends RefCounted
## The shape of a man's own trunk and thighs with what he wears, and the way out of it for his own arms. The trunk is a stack of ovals,
## wider than deep like a real one, and each thigh a tube. Everything is in the space of his skeleton.

## Where along the upper arm, the forearm and the hand it is looked at: [part, share, how thick he is there]. 0 is the upper arm, 1 the
## forearm and 2 the hand. High up, every upper arm lies against the ribs.
const LOOKS: Array = [[0, 0.75, 0.040], [1, 0.0, 0.040], [1, 0.3, 0.040], [1, 0.6, 0.034], [1, 0.9, 0.028], [2, 0.5, 0.020], [2, 1.0, 0.016], [2, 1.75, 0.008]]

## How far below the lowest oval the seat goes on, in steps from one oval to the next.
const SEAT := 0.7

var _bones := PackedInt32Array()
var _local: Array[Transform3D] = []
var _half := PackedVector2Array()
var _legs: Array = []
## As it stands now.
var _rings: Array[Transform3D] = []
var _low := Vector3.ZERO
var _up := Vector3.UP
var _long := 1.0
var _tubes: Array = []
## Where his skeleton stood in the world then.
var stands := Transform3D.IDENTITY


## rings from the bottom up: [bone, its middle and its axes (x across, z ahead) seen from that bone, half as wide and half as deep].
## legs: [bone, from, to, how thick, how thick below the cloth, where the cloth ends as a share], seen from that bone.
func _init(rings: Array, legs: Array) -> void:
	for ring: Array in rings:
		_bones.append(ring[0])
		_local.append(ring[1])
		_half.append(ring[2])
	_legs = legs
	_rings.resize(_bones.size())


func measure(skeleton: Skeleton3D) -> void:
	stands = skeleton.global_transform
	for i in _bones.size():
		_rings[i] = skeleton.get_bone_global_pose(_bones[i]) * _local[i]
	_low = _rings[0].origin
	var all := _rings[_rings.size() - 1].origin - _low
	_long = all.length()
	_up = all / _long
	_tubes.clear()
	for leg: Array in _legs:
		var at := skeleton.get_bone_global_pose(leg[0])
		_tubes.append([at * (leg[1] as Vector3), at * (leg[2] as Vector3), leg[3], leg[4], leg[5]])


## How far something this thick at this place has to go that way to be out of him, or 0.
func way_out(at: Vector3, thick: float, way: Vector3) -> float:
	return maxf(_from_trunk(at, thick, way), _from_legs(at, thick, way))


func _from_trunk(at: Vector3, thick: float, way: Vector3) -> float:
	var last := _rings.size() - 1
	var on := (at - _low).dot(_up) / _long * last
	if on < -SEAT or on > last:
		return 0.0
	on = maxf(on, 0.0)
	var k := mini(int(on), last - 1)
	var share := on - k
	var ring := _rings[k]
	var next := _rings[k + 1]
	var half := _half[k].lerp(_half[k + 1], share) + Vector2(thick, thick)
	var off := at - ring.origin.lerp(next.origin, share)
	var across := ring.basis.x
	var ahead := ring.basis.z
	return _leaves(Vector2(off.dot(across) / half.x, off.dot(ahead) / half.y), Vector2(way.dot(across) / half.x, way.dot(ahead) / half.y))


func _from_legs(at: Vector3, thick: float, way: Vector3) -> float:
	var most := 0.0
	for tube: Array in _tubes:
		var from: Vector3 = tube[0]
		var line: Vector3 = (tube[1] as Vector3) - from
		var long := line.length_squared()
		var share := (at - from).dot(line) / long
		if share > 1.0:
			continue
		if share < 0.0:
			# The hip is round, and the cloth over it: between the trunk and a thigh that is bent there is no way in.
			var hip := at - from
			var ball: float = (tube[2] as float) + thick
			var left := hip.length_squared() - ball * ball
			if left < 0.0:
				var on := hip.dot(way)
				most = maxf(most, -on + sqrt(on * on - left))
			continue
		var round: float = (tube[2] if share < tube[4] else tube[3]) + thick
		var off := at - from - line * share
		if off.length_squared() >= round * round:
			continue
		var goes := way - line * (way.dot(line) / long)
		var a := goes.length_squared()
		if a < 0.05:
			continue
		var b := off.dot(goes)
		most = maxf(most, (-b + sqrt(maxf(b * b - a * (off.length_squared() - round * round), 0.0))) / a)
	return most


## From a place in the circle of size 1 that way to its edge.
static func _leaves(at: Vector2, way: Vector2) -> float:
	var c := at.length_squared() - 1.0
	if c >= 0.0:
		return 0.0
	var a := way.length_squared()
	if a < 0.0001:
		return 0.0
	var b := at.dot(way)
	return (-b + sqrt(maxf(b * b - a * c, 0.0))) / a


## The way out for an arm: one that hangs at his side goes out to that side, one in front of him goes ahead. side is 1 for the left arm.
## pushed is how far somebody at his side pushes the arm: where that one stands it can't go, so it goes ahead.
func away(elbow: Vector3, wrist: Vector3, side: float, pushed := Vector3.ZERO) -> Vector3:
	var ring := _rings[_rings.size() / 2]
	var low := _rings[0]
	var beside := minf((elbow - ring.origin).dot(ring.basis.x), (wrist - low.origin).dot(low.basis.x) + 0.04) * side
	var out := smoothstep(0.02, 0.16, beside) * (1.0 - smoothstep(0.03, 0.12, -pushed.dot(low.basis.x) * side))
	return (low.basis.x * side * out + low.basis.z * (1.0 - out)).normalized()


## How far a wrist has to go that way until the forearm and the hand are out of him. Near the elbow it has further to go for the same.
func stops(elbow: Vector3, wrist: Vector3, knuckles: Vector3, way: Vector3) -> float:
	var most := 0.0
	for look: Array in LOOKS:
		if look[0] == 1 and look[1] > 0.5:
			most = maxf(most, way_out(elbow.lerp(wrist, look[1]), look[2], way) / (look[1] as float))
		elif look[0] == 2:
			most = maxf(most, way_out(wrist + (knuckles - wrist) * (look[1] as float), look[2], way))
	return most


## How an elbow gets out of him with the hand staying where it is: round the line from the shoulder to the wrist, the way that is better,
## and how deep it is now. It goes on the way it went (was) when both are the same. Above 0 turns it like a right-handed screw.
func elbow_out(shoulder: Vector3, elbow: Vector3, wrist: Vector3, side: float, was: float) -> float:
	var way := _rings[_rings.size() / 2].basis.x * side
	var deep := elbow_in(shoulder, elbow, wrist, way)
	if deep <= 0.0:
		return 0.0
	var line := (wrist - shoulder).normalized()
	var off := elbow - shoulder
	var least := INF
	var best := 0.0
	for turn: float in [0.5, -0.5]:
		var there := shoulder + off.rotated(line, turn)
		var left := elbow_in(shoulder, there, wrist, way) - 0.3 * (there - elbow).dot(way) - 0.02 * signf(turn) * clampf(was * 4.0, -1.0, 1.0)
		if left < least:
			least = left
			best = signf(turn)
	return best * deep


## And how deep the elbow is, with what is next to it.
func elbow_in(shoulder: Vector3, elbow: Vector3, wrist: Vector3, way: Vector3) -> float:
	return maxf(way_out(shoulder.lerp(elbow, 0.75), 0.040, way), maxf(way_out(elbow, 0.040, way), way_out(elbow.lerp(wrist, 0.3), 0.040, way)))


## How far a place in the world has to go that way, in the world, to be out of his trunk.
func world_out(at: Vector3, thick: float, way: Vector3) -> float:
	if _tubes.is_empty():
		return 0.0
	var size := stands.basis.get_scale().y
	var back := stands.affine_inverse()
	return _from_trunk(back * at, thick / size, (back.basis * way).normalized()) * size


## The deepest place of an arm, the shortest way out: [metres, 0 upper arm, 1 forearm, 2 hand]. For measuring.
func deepest(shoulder: Vector3, elbow: Vector3, wrist: Vector3, knuckles: Vector3) -> Array:
	var most := [0.0, -1]
	var low := _rings[0].basis
	for look: Array in LOOKS:
		var at: Vector3 = [shoulder.lerp(elbow, look[1]), elbow.lerp(wrist, look[1]), wrist + (knuckles - wrist) * (look[1] as float)][look[0]]
		var least := INF
		for k in 8:
			least = minf(least, way_out(at, look[2], low.x * cos(k * TAU / 8.0) + low.z * sin(k * TAU / 8.0)))
		if least > most[0]:
			most = [least, look[0]]
	return most


## A place on the cloth of a thigh, this share of the way down it, on the side that looks that way. i is 0 for the left leg.
func on_leg(i: int, share: float, way: Vector3) -> Vector3:
	var tube: Array = _tubes[i]
	var line: Vector3 = (tube[1] as Vector3) - (tube[0] as Vector3)
	return (tube[0] as Vector3) + line * share + way.slide(line.normalized()).normalized() * (tube[2] if share < tube[4] else tube[3])
