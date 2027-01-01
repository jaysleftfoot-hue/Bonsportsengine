class_name BallClip
extends RefCounted
## A recorded movement that a body aims for. Made by tools/clips/make.mjs of the shared engine, whose BseClip reads the same file: once that
## is here it can take the place of this reader.
##
## Only directions are kept, so it fits every body. x is to his left, y up, and z where it goes.

var rate := 60.0
## The moment of the first frame. 0 is when the ball leaves the hand.
var starts := 0.0
var _frames: Array = []
## In the recorded pitch the fingers let go this much after its moment 0, when the forearm has come up and the hand is fastest.
const LATE := 0.048


func _init(path: String) -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	rate = data["rate"]
	starts = data["from"]
	_frames = data["frames"]


func _mixed(t: float, part: int, at: int) -> Vector3:
	var k := clampf((t + LATE - starts) * rate, 0.0, _frames.size() - 1.001)
	var one: Array = _frames[int(k)][part]
	var two: Array = _frames[int(k) + 1][part]
	return Vector3(one[at], one[at + 1], one[at + 2]).lerp(Vector3(two[at], two[at + 1], two[at + 2]), k - floorf(k)).normalized()


## Which way the trunk goes up from the hips.
func up(t: float) -> Vector3:
	return _mixed(t, 0, 0)


## How far hips (1) or shoulders (2) are turned to his left, in radians.
func yaw(t: float, part: int) -> float:
	var k := clampf((t + LATE - starts) * rate, 0.0, _frames.size() - 1.001)
	return -deg_to_rad(lerpf(_frames[int(k)][part], _frames[int(k) + 1][part], k - floorf(k)))


## 0 thigh, 1 shin, 2 upper arm, 3 forearm; side is 0 for left.
func limb(t: float, which: int, side: int) -> Vector3:
	return _mixed(t, 3, (which * 2 + side) * 3)


# What a body of BodyPose measures: from the pelvis to a hip, and the thigh, the shin, the two parts of an arm; the shoulder by the chest.
const HIP := Vector3(0.110, -0.014, -0.025)
const THIGH := 0.473
const SHIN := 0.506
const UPPER := 0.325
const FORE := 0.267
const SHOULDER := Vector3(0.221, 0.237, 0.0)
## How much of a lean is in the hips and how much in the chest: the back bends.
const LOW := 0.70
const HIGH := 1.21


## Puts the recorded pitch under the poses of our own: those say how it begins and ends, how hands, ball and feet are turned, where
## the front foot lands and where the ball leaves the hand. What lies between is how a pitcher really does it.
static func pitch(times: PackedFloat32Array, own: Callable, path: String) -> Array:
	var clip := BallClip.new(path)
	var made_times := PackedFloat32Array()
	var rows: Array[PackedFloat32Array] = []
	var first := times[0]
	var count := roundi((times[-1] - first) * 60.0)
	var plants := PackedFloat32Array()
	plants.resize(BodyPose.SIZE)
	own.call(LANDS, plants)
	var lands := clip._hips(plants, LANDS, 0) - clip._hips(plants, LANDS, 1)
	var lets_go := Vector3.ZERO
	for pass_of in 2:
		for i in count + 1:
			var t := first + i / 60.0 if pass_of == 1 else 0.0
			var v := PackedFloat32Array()
			v.resize(BodyPose.SIZE)
			own.call(t, v)
			var was := BodyPose.chest(v)
			var body := smoothstep(-1.30, -0.95, t) * (1.0 - smoothstep(0.30, 0.74, t))
			var arms := smoothstep(-0.86, -0.56, t) * (1.0 - smoothstep(0.26, 0.62, t))
			var new := clip._row(v, t, lands, plants)
			if pass_of == 0:
				# The ball leaves from where it always did.
				lets_go = was * (BodyPose.read(v, BodyPose.HAND_R) - BodyPose.CHEST) - BodyPose.chest(new) * (BodyPose.read(new, BodyPose.HAND_R) - BodyPose.CHEST)
				break
			for k in BodyPose.HEAD:
				new[k] = lerpf(v[k], new[k], body)
			for at: int in [BodyPose.FOOT_L, BodyPose.FOOT_R]:
				for k in 3:
					new[at + k] = lerpf(v[at + k], new[at + k], body)
			for k in 2:
				new[BodyPose.KNEES + k] = lerpf(v[BodyPose.KNEES + k], new[BodyPose.KNEES + k], body)
			var chest := BodyPose.chest(new)
			new[BodyPose.HEAD] += v[BodyPose.PELVIS] + v[BodyPose.TRUNK] - new[BodyPose.PELVIS] - new[BodyPose.TRUNK]
			var close := smoothstep(-0.20, 0.0, t) * (1.0 - smoothstep(0.0, 0.22, t))
			for side in 2:
				var hand: int = [BodyPose.HAND_L, BodyPose.HAND_R][side]
				var goes := BodyPose.read(new, hand)
				if side == 1:
					goes += chest.basis.inverse() * lets_go * close
				BodyPose.write(new, hand, BodyPose.read(v, hand).lerp(goes, arms))
				var elbow: int = [BodyPose.ELBOW_L, BodyPose.ELBOW_R][side]
				BodyPose.write(new, elbow, BodyPose.read(v, elbow).normalized().lerp(BodyPose.read(new, elbow), arms))
			# His hand is turned to the plate as it always was when the ball leaves, whatever his chest does.
			var turned := chest.basis.inverse() * was.basis
			for at: int in [BodyPose.PALM_R, BodyPose.FINGERS_R]:
				var way := BodyPose.read(v, at)
				BodyPose.write(new, at, way.lerp(turned * way, close))
			made_times.append(t)
			rows.append(new)
	return [made_times, rows]


## When the front foot is down.
const LANDS := -0.11


func _leg(t: float, side: int) -> Vector3:
	return limb(t, 0, side) * THIGH + limb(t, 1, side) * SHIN


## From where a foot is said to be to its ankle, the way BodyMover stands it.
static func _ankle(v: PackedFloat32Array, side: int) -> Vector3:
	var at: int = [BodyPose.FOOT_L, BodyPose.FOOT_R][side]
	var turn := Basis(Vector3.UP, v[at + 3])
	if v[at + 4] < 0.0:
		return turn * Vector3(0, 0, -0.07) + turn * Basis(Vector3.RIGHT, v[at + 4]) * Vector3(0, 0.099, 0.038)
	return turn * Vector3(0, 0.034, 0.100) + turn * Basis(Vector3.RIGHT, v[at + 4]) * Vector3(0, 0.065, -0.132)


func _bends(t: float, part: float, yaw_part: int) -> Vector3:
	var all := up(t)
	var tilt := Vector3.UP.angle_to(all)
	var axis := Vector3.UP.cross(all).normalized()
	var way := Vector3.UP.rotated(axis, tilt * part) if axis.is_normalized() else Vector3.UP
	var turns := yaw(t, yaw_part)
	way = way.rotated(Vector3.UP, -turns)
	return Vector3(turns, atan2(way.z, way.y), asin(clampf(way.x, -1.0, 1.0)))


## Where his hips are when the foot of that side stands where v has it.
func _hips(v: PackedFloat32Array, t: float, side: int) -> Vector3:
	var low := _bends(t, LOW, 1)
	var hip := BodyPose.turned(low.x, low.y, low.z) * Vector3(HIP.x * (1 - 2 * side), HIP.y, HIP.z)
	return BodyPose.read(v, [BodyPose.FOOT_L, BodyPose.FOOT_R][side]) + _ankle(v, side) - _leg(t, side) - hip - Vector3(0, BodyPose.HIP_HIGH, -0.03)


func _row(v: PackedFloat32Array, t: float, lands: Vector3, plants: PackedFloat32Array) -> PackedFloat32Array:
	var made := v.duplicate()
	var low := _bends(t, LOW, 1)
	var high := _bends(t, HIGH, 2)
	# First over the foot on the rubber, then over the one that landed.
	var hips := _hips(plants, t, 0) if t > LANDS else _hips(v, t, 1) + lands * smoothstep(-0.50, LANDS, t)
	BodyPose.write(made, BodyPose.HIPS, hips)
	BodyPose.write(made, BodyPose.PELVIS, low)
	BodyPose.write(made, BodyPose.TRUNK, high - low)
	var by_hips := BodyPose.turned(low.x, low.y, low.z)
	for side in 2:
		var x := 1.0 - 2.0 * side
		var foot: int = [BodyPose.FOOT_L, BodyPose.FOOT_R][side]
		var ankle := hips + Vector3(0, BodyPose.HIP_HIGH, -0.03) + by_hips * Vector3(HIP.x * x, HIP.y, HIP.z) + _leg(t, side)
		var at := ankle - _ankle(v, side)
		at.y = maxf(at.y, 0.0)
		BodyPose.write(made, foot, at)
		_points_knee(made, t, side, ankle)
		var chest := BodyPose.turned(high.x, high.y, high.z).inverse()
		var upper := chest * limb(t, 2, side) * UPPER
		var hand := upper + chest * limb(t, 3, side) * FORE
		BodyPose.write(made, [BodyPose.HAND_L, BodyPose.HAND_R][side], BodyPose.CHEST + Vector3(SHOULDER.x * x, SHOULDER.y, SHOULDER.z) + hand)
		BodyPose.write(made, [BodyPose.ELBOW_L, BodyPose.ELBOW_R][side], upper.slide(hand.normalized()).normalized())
	return made


## Turns the word for the knee so that BodyMover bends the leg the way it was recorded.
func _points_knee(v: PackedFloat32Array, t: float, side: int, _at: Vector3) -> void:
	var line := _leg(t, side)
	var wants := limb(t, 0, side).slide(line.normalized())
	if wants.length() < 0.12:
		return
	wants = wants.normalized()
	var foot := v[[BodyPose.FOOT_L, BodyPose.FOOT_R][side] + 3]
	var plain := v[BodyPose.PELVIS] + clampf(foot - v[BodyPose.PELVIS], -1.1, 1.1) * 0.6
	var best := -2.0
	for k in 49:
		var knees := -1.2 + k * 0.05
		var turn := plain + (1.0 - 2.0 * side) * knees
		var out := (line.x * sin(turn) + line.z * cos(turn)) / maxf(-line.y, 0.15)
		var way := Vector3(sin(turn), 0.12 + clampf(out - 0.6, 0.0, 1.5) + clampf(out + 0.6, -1.5, 0.0), cos(turn)).slide(line.normalized()).normalized()
		if way.dot(wants) > best:
			best = way.dot(wants)
			v[BodyPose.KNEES + side] = knees
