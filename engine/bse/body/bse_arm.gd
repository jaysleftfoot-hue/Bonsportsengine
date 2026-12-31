class_name BseArm
extends RefCounted
## What a real shoulder, forearm and wrist can do. All of it is seen from the chest: x to his left, y up along his back, z to his front.
## `out` is 1 for a left arm and -1 for a right one. The limits are those of somebody who isn't hurt; what he wears may ask for others,
## so every sport has a set of its own.

## The sine of how far an upper arm goes back: one that hangs, and one that is up.
var goes_back := 0.857
var goes_back_up := 0.68
## The sine of how far it comes in across him: behind his back, and in front of his chest.
var goes_across_behind := 0.10
var goes_across := 0.766
## How far it rolls about itself, in radians.
var rolls_to := 1.66
## How far the elbow folds, in radians.
var folds_to := PI - 0.55
## How far a forearm rolls, and a wrist bends to the palm or the back of the hand and to the side, in radians.
var forearm_to := 1.45
var wrist_to := 1.22
var wrist_side_to := 0.48


## How far the upper arm is rolled in the shoulder, for an arm that points a way (seen from the chest) and an elbow that folds
## round `hinge`. 0 is the middle of what a shoulder can do there.
static func roll_of(way: Vector3, hinge: Vector3, out: float) -> float:
	return folds(way, out).signed_angle_to(hinge.cross(way), way) * out


## Which way a forearm folds: to the front from a hanging arm, up from one held out, behind the head from one that is up.
static func folds(way: Vector3, out: float) -> Vector3:
	var goes := Vector3(0, way.z, -way.y) + Vector3(-out * (0.25 + 0.30 * maxf(way.y, 0.0)), 0.75 * absf(way.x), 0.75 * absf(way.x))
	return (goes - way * goes.dot(way)).normalized()


## Where an elbow points, seen from the chest: outward, up and to the front. And how far it is bent, in degrees.
static func seen_elbow(arm: Array[Vector3], start: Vector3, chest: Basis, out: float) -> Vector4:
	var way := (arm[1] - start).normalized()
	var off := arm[0] - start
	off = chest.inverse() * (off - way * off.dot(way)).normalized()
	return Vector4(off.x * out, off.y, off.z, rad_to_deg((arm[0] - start).angle_to(arm[1] - arm[0])))


## Where an elbow is for how far round it goes, and the other way about. way goes from the shoulder to the wrist.
static func round_way(chest: Basis, way: Vector3, round: float, out: float) -> Vector3:
	way = way.normalized()
	var zero := -(chest * folds(chest.inverse() * way, out))
	return zero * cos(round) + way.cross(zero) * sin(round)


static func angle_round(chest: Basis, way: Vector3, elbow: Vector3, out: float) -> float:
	way = way.normalized()
	var zero := -(chest * folds(chest.inverse() * way, out))
	return atan2(elbow.dot(way.cross(zero)), elbow.dot(zero))


## How far back an upper arm goes: a hanging one further than one that is up.
func most_back(high: float) -> float:
	return lerpf(goes_back, goes_back_up, smoothstep(-0.80, -0.35, high))


## How far it comes in across him: far in front of his chest, hardly at all behind his back.
func most_across(ahead: float) -> float:
	return lerpf(goes_across_behind, goes_across, smoothstep(-0.10, 0.45, ahead))


## An arm that ends where a real shoulder does. arm and the answer are [elbow, wrist, hinge].
func stopped(arm: Array[Vector3], start: Vector3, wrist: Vector3, a: float, b: float, chest: Basis, out: float) -> Array[Vector3]:
	var back := chest.inverse()
	var upper := back * (arm[0] - start).normalized()
	var real := upper
	for turn in 3:
		var most := most_back(real.y)
		if real.z < -most:
			# The further it wanted to go, the more it comes out to the side and down, never in behind his spine.
			var over := minf((-real.z - most) * 4.0, 1.0)
			var flat := Vector2(real.x * out + 0.5 * over, real.y - 0.5 * over).normalized() * sqrt(1.0 - most * most)
			real = Vector3(flat.x * out, flat.y, -most)
		var least := -most_across(real.z)
		if real.x * out < least:
			var flat := Vector2(real.y, real.z).normalized() * sqrt(1.0 - least * least)
			real = Vector3(least * out, flat.x, flat.y)
	var fore := back * (arm[1] - arm[0]).normalized()
	var hinge := back * arm[2]
	var elbow := arm[0]
	if real != upper:
		elbow = start + chest * real * a
		fore = back * (wrist - elbow).normalized()
		# It folds as far as an elbow does, and no further.
		var least := cos(folds_to)
		if real.dot(fore) < least:
			var flat := (fore - real * fore.dot(real)).normalized()
			fore = real * least + flat * sqrt(1.0 - least * least)
		hinge = Basis(Quaternion(upper, real)) * hinge
		var axis := real.cross(fore)
		if axis.length() > 0.1:
			hinge = axis.normalized()
	var roll := roll_of(real, hinge, out)
	if absf(roll) > rolls_to:
		var turn := Basis(real, (signf(roll) * rolls_to - roll) * out)
		fore = turn * fore
		hinge = turn * hinge
	elif real == upper:
		return arm
	return [elbow, elbow + chest * fore * b, chest * hinge]


## Axes from the way the fingers point and the way the palm looks.
static func pair(fingers: Vector3, normal: Vector3) -> Basis:
	var n := (normal - fingers * normal.dot(fingers)).normalized()
	return Basis(fingers.cross(n), fingers, n)


## The nearest to `wanted` that a real wrist and forearm allow.
func limited(neutral: Basis, wanted: Basis, line: Vector3, normal: Vector3, most := wrist_to) -> Basis:
	return bent_by(neutral, bends_for(neutral, wanted, line, normal, most), line, normal)


## How far the forearm rolls and the wrist bends to the palm and to the side for a hand like `wanted`, no further than they can.
func bends_for(neutral: Basis, wanted: Basis, line: Vector3, normal: Vector3, most: float) -> Vector3:
	var off := (wanted * neutral.inverse()).get_rotation_quaternion()
	if off.w < 0.0:
		off = -off
	var part := line * Vector3(off.x, off.y, off.z).dot(line)
	var roll := Quaternion(part.x, part.y, part.z, off.w)
	roll = roll.normalized() if roll.length_squared() > 0.0001 else Quaternion.IDENTITY
	var swing := off * roll.inverse()
	var turned := wrapf(2.0 * atan2(Vector3(roll.x, roll.y, roll.z).dot(line), roll.w), -PI, PI)
	if swing.w < 0.0:
		swing = -swing
	var rolls := clampf(turned, -forearm_to, forearm_to)
	var bent := Vector3.ZERO
	var angle := swing.get_angle()
	if angle > 0.001:
		bent = Basis(line, rolls - turned) * swing.get_axis() * angle
	var sideways := (Basis(line, rolls) * neutral * normal).normalized()
	return Vector3(rolls, clampf(bent.dot(sideways.cross(line).normalized()), -most, most), clampf(bent.dot(sideways), -wrist_side_to, wrist_side_to))


static func bent_by(neutral: Basis, bends: Vector3, line: Vector3, normal: Vector3) -> Basis:
	var rolled := Basis(line, bends.x) * neutral
	var sideways := (rolled * normal).normalized()
	var bent := sideways.cross(line).normalized() * bends.y + sideways * bends.z
	return Basis(Quaternion(bent.normalized(), bent.length())) * rolled if bent.length() > 0.001 else rolled
