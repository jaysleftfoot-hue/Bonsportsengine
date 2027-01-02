class_name BallClip
extends RefCounted
## Puts recorded movements (BseClip) under the poses of a ball player. Only directions come from a recording, so it fits every body.
## x is to his left, y up, and z where the ball goes.

var clip: BseClip
## How long after the recording's moment 0 the move has its own: the fingers let go when the forearm has come up and the hand is fastest.
var late := 0.048


func _init(path: String, after := 0.048) -> void:
	clip = BseClip.from_file(path)
	late = after


## Which way the trunk goes up from the hips.
func up(t: float) -> Vector3:
	return clip.up(t + late)


## How far hips (1) or shoulders (2) are turned to his left, in radians.
func yaw(t: float, part: int) -> float:
	var both := clip.turns(t + late)
	return -both.x if part == 1 else -both.y


## 0 thigh, 1 shin, 2 upper arm, 3 forearm; side is 0 for left.
func limb(t: float, which: int, side: int) -> Vector3:
	return clip.limb(t + late, which, side)


# What a body of BodyPose measures: from the pelvis to a hip, and the thigh, the shin, the two parts of an arm; the shoulder by the chest.
const HIP := Vector3(0.110, -0.014, -0.025)
const THIGH := 0.473
const SHIN := 0.506
const UPPER := 0.325
const FORE := 0.267
const SHOULDER := Vector3(0.221, 0.237, 0.0)
## How far the lead arm of a batter is stretched at most.
const ARM := 0.545
## And his front leg from hip to ankle when he hits.
const STIFF := 0.970
## How much of a lean is in the hips and how much in the chest: the back bends.
const LOW := 0.70
const HIGH := 1.21


## Puts the recorded pitch under the poses of our own: those say how it begins and ends, how hands, ball and feet are turned, where
## the front foot lands and where the ball leaves the hand. What lies between is how a pitcher really does it.
## roll: how much farther he leans away from his arm than the recorded man. glove: how much of the recorded glove arm there is.
static func pitch(times: PackedFloat32Array, own: Callable, path: String, roll := 0.0, glove := 1.0) -> Array:
	return _over(times, own, path, {"body": [-1.30, -0.95, 0.30, 0.74], "arms": [-0.86, -0.56, 0.26, 0.62], "legs": true, "trunk": 1.0, "other_arm": glove, "after": 0.22, "roll": roll})


## A throw from the field has the trunk and the arms of the recorded one. Its step is shorter, so the legs stay those of our own poses
## and the trunk leans less.
static func throws(times: PackedFloat32Array, own: Callable, path: String, trunk := 0.75) -> Array:
	return _over(times, own, path, {"body": [-0.44, -0.26, 0.16, 0.50], "arms": [-0.44, -0.20, 0.16, 0.46], "legs": false, "trunk": trunk, "other_arm": 0.45, "after": 0.12})


static func _over(times: PackedFloat32Array, own: Callable, path: String, how: Dictionary) -> Array:
	var in_body: Array = how["body"]
	var in_arms: Array = how["arms"]
	var legs: bool = how["legs"]
	var trunk: float = how["trunk"]
	var after: float = how["after"]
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
			var body := smoothstep(in_body[0], in_body[1], t) * (1.0 - smoothstep(in_body[2], in_body[3], t))
			# The lift is his own: the recorded man kicks his leg out and lies back with it.
			var lift := (1.0 - smoothstep(-0.64, -0.40, t)) if legs else 0.0
			var arms := smoothstep(in_arms[0], in_arms[1], t) * (1.0 - smoothstep(in_arms[2], in_arms[3], t))
			var new := clip._row(v, t, lands, plants)
			if not legs:
				var made := new
				new = v.duplicate()
				for at: int in [BodyPose.PELVIS, BodyPose.TRUNK]:
					BodyPose.write(new, at, BodyPose.read(v, at).lerp(BodyPose.read(made, at), trunk))
				for at: int in [BodyPose.HAND_L, BodyPose.HAND_R, BodyPose.ELBOW_L, BodyPose.ELBOW_R]:
					BodyPose.write(new, at, BodyPose.read(made, at))
			new[BodyPose.TRUNK + 2] += float(how.get("roll", 0.0)) * smoothstep(-0.24, -0.04, t) * (1.0 - smoothstep(0.03, 0.24, t))
			if pass_of == 0:
				# The ball leaves from where it always did.
				# In a throw from the field his arm is as long as in our own pose, whatever his chest does.
				var hangs := BodyPose.CHEST + (Vector3.ZERO if legs else Vector3(-SHOULDER.x, SHOULDER.y, SHOULDER.z))
				lets_go = was.basis * (BodyPose.read(v, BodyPose.HAND_R) - hangs) - BodyPose.chest(new).basis * (BodyPose.read(new, BodyPose.HAND_R) - hangs) if not legs else was * (BodyPose.read(v, BodyPose.HAND_R) - BodyPose.CHEST) - BodyPose.chest(new) * (BodyPose.read(new, BodyPose.HAND_R) - BodyPose.CHEST)
				break
			for k in BodyPose.HEAD:
				new[k] = lerpf(v[k], new[k], body * (1.0 - 0.7 * lift))
			for at: int in [BodyPose.FOOT_L, BodyPose.FOOT_R]:
				for k in 3:
					new[at + k] = lerpf(v[at + k], new[at + k], body * (1.0 - (lift if at == BodyPose.FOOT_L else 0.0)))
			for k in 2:
				new[BodyPose.KNEES + k] = lerpf(v[BodyPose.KNEES + k], new[BodyPose.KNEES + k], body * (1.0 - (lift if k == 0 else 0.0)))
			if legs:
				_bows(new, t)
			var chest := BodyPose.chest(new)
			new[BodyPose.HEAD] += v[BodyPose.PELVIS] + v[BodyPose.TRUNK] - new[BodyPose.PELVIS] - new[BodyPose.TRUNK]
			var close := smoothstep(-0.20, 0.0, t) * (1.0 - smoothstep(0.0, after, t))
			for side in 2:
				var hand: int = [BodyPose.HAND_L, BodyPose.HAND_R][side]
				var goes := BodyPose.read(new, hand)
				var share: float = arms * (1.0 if side == 1 else float(how["other_arm"]))
				if side == 1:
					goes += chest.basis.inverse() * lets_go * close
				var elbow: int = [BodyPose.ELBOW_L, BodyPose.ELBOW_R][side]
				if legs:
					BodyPose.write(new, hand, BodyPose.read(v, hand).lerp(goes, share))
					BodyPose.write(new, elbow, BodyPose.read(v, elbow).normalized().lerp(BodyPose.read(new, elbow), share))
				else:
					_arm_between(new, side, BodyPose.read(v, hand), BodyPose.read(v, elbow), goes, BodyPose.read(new, elbow), share)
					if side == 1:
						# His arm stays long until it is well past the ball.
						var from := BodyPose.CHEST + Vector3(-SHOULDER.x, SHOULDER.y, SHOULDER.z)
						var arm := BodyPose.read(new, hand) - from
						var out := smoothstep(-0.060, -0.012, t) * (1.0 - smoothstep(0.07, 0.17, t))
						BodyPose.write(new, hand, from + arm.normalized() * lerpf(arm.length(), maxf(arm.length(), 0.618), out))
			# His hand is turned to the plate as it always was when the ball leaves, whatever his chest does.
			var turned := chest.basis.inverse() * was.basis
			for at: int in [BodyPose.PALM_R, BodyPose.FINGERS_R]:
				var way := BodyPose.read(v, at)
				BodyPose.write(new, at, way.lerp(turned * way, close))
			made_times.append(t)
			rows.append(new)
	return [made_times, rows]


## After a hard pitch his chest goes down over the front leg and the foot he pushed off with comes up behind him.
static func _bows(v: PackedFloat32Array, t: float) -> void:
	var bow := smoothstep(0.0, 0.20, t) * (1.0 - smoothstep(0.32, 0.68, t))
	v[BodyPose.PELVIS + 1] = lerpf(v[BodyPose.PELVIS + 1], maxf(v[BodyPose.PELVIS + 1], 1.02), bow)
	v[BodyPose.TRUNK + 1] = lerpf(v[BodyPose.TRUNK + 1], maxf(v[BodyPose.TRUNK + 1], 0.40), bow)
	v[BodyPose.PELVIS + 2] *= 1.0 - 0.7 * bow
	v[BodyPose.TRUNK + 2] *= 1.0 - 0.7 * bow
	var kick := smoothstep(0.04, 0.25, t) * (1.0 - smoothstep(0.33, 0.64, t))
	var foot := Vector3(v[BodyPose.HIPS] - 0.16, 0.88, v[BodyPose.HIPS + 2] - 0.60)
	BodyPose.write(v, BodyPose.FOOT_R, BodyPose.read(v, BodyPose.FOOT_R).lerp(foot, kick))
	v[BodyPose.FOOT_R + 4] = lerpf(v[BodyPose.FOOT_R + 4], 1.9, kick)


## An arm some way from one pose to another, upper arm and forearm each turning there, so that the elbow never jumps over.
static func _arm_between(into: PackedFloat32Array, side: int, hand_a: Vector3, pole_a: Vector3, hand_b: Vector3, pole_b: Vector3, share: float) -> void:
	var from := BodyPose.CHEST + Vector3(SHOULDER.x * (1 - 2 * side), SHOULDER.y, SHOULDER.z)
	var upper: Array[Vector3] = []
	var fore: Array[Vector3] = []
	for one: Array in [[hand_a, pole_a], [hand_b, pole_b]]:
		var line: Vector3 = one[0] - from
		var far := clampf(line.length(), absf(UPPER - FORE) + 0.01, UPPER + FORE - 0.002)
		var way := line.normalized()
		var along := (UPPER * UPPER - FORE * FORE + far * far) / (2.0 * far)
		var elbow := way * along + (one[1] as Vector3).slide(way).normalized() * sqrt(maxf(UPPER * UPPER - along * along, 0.0))
		upper.append(elbow.normalized())
		fore.append((way * far - elbow).normalized())
	var up := upper[0].slerp(upper[1], share) * UPPER
	var goes := up + fore[0].slerp(fore[1], share) * FORE
	BodyPose.write(into, [BodyPose.HAND_L, BodyPose.HAND_R][side], from + goes)
	BodyPose.write(into, [BodyPose.ELBOW_L, BodyPose.ELBOW_R][side], up.slide(goes.normalized()).normalized())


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
	return _bent(up(t), part, yaw(t, yaw_part))


static func _bent(all: Vector3, part: float, turns: float) -> Vector3:
	var tilt := Vector3.UP.angle_to(all)
	var axis := Vector3.UP.cross(all).normalized()
	var way := Vector3.UP.rotated(axis, tilt * part) if axis.is_normalized() else Vector3.UP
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


## The recorded swing under the poses of a batter. He stands with the plate ahead of him (z) and the pitcher at his left (x), and his own
## poses say how he loads, where his feet are and how hands and bat go to the ball. How hips and shoulders turn one after the other, how
## he leans over the plate and back against his front leg, and how far he goes round after it are the recorded ones.
static func swings(times: PackedFloat32Array, own: Callable, path: String) -> Array:
	var made := BallClip.new(path, 0.022)
	var made_times := PackedFloat32Array()
	var rows: Array[PackedFloat32Array] = []
	var count := roundi((times[-1] - times[0]) * 60.0)
	for i in count + 1:
		var t := times[0] + i / 60.0
		var v := PackedFloat32Array()
		v.resize(BodyPose.SIZE)
		own.call(t, v)
		made_times.append(t)
		rows.append(v)
		var share := smoothstep(-0.34, -0.12, t) * (1.0 - 0.35 * smoothstep(0.30, 0.62, t))
		if share <= 0.0:
			continue
		var was := BodyPose.chest(v)
		var lean := made.up(t)
		lean = Vector3(maxf(lean.z, -0.24 + (lean.z + 0.24) * 0.4), lean.y, -lean.x).normalized()
		var low := _bent(lean, LOW, PI / 2.0 + made.yaw(t, 1))
		var high := _bent(lean, HIGH, PI / 2.0 + made.yaw(t, 2))
		BodyPose.write(v, BodyPose.PELVIS, BodyPose.read(v, BodyPose.PELVIS).lerp(low, share))
		BodyPose.write(v, BodyPose.TRUNK, BodyPose.read(v, BodyPose.TRUNK).lerp(high - low, share))
		# His head stays where it was, so his hips go out from under it: that is the weight against his front leg.
		var now := BodyPose.chest(v)
		for k in 3:
			v[BodyPose.HIPS + k] += (was.origin[k] - now.origin[k]) * (1.0 if k != 1 else 0.6)
		now = BodyPose.chest(v)
		# As far as the arm at the knob lets him.
		var reach := smoothstep(-0.20, -0.05, t) * (1.0 - smoothstep(0.02, 0.20, t))
		var arm := was * (BodyPose.read(v, BodyPose.HAND_L) - BodyPose.CHEST) - now * SHOULDER
		var short := (arm.normalized() * maxf(arm.length() - ARM, 0.0)).limit_length(0.07) * reach
		for k in 3:
			v[BodyPose.HIPS + k] += short[k]
		# Against a front leg that gets straight.
		var stiff := smoothstep(-0.11, -0.01, t) * (1.0 - smoothstep(0.30, 0.60, t))
		if stiff > 0.0:
			var hip := BodyPose.read(v, BodyPose.HIPS) + Vector3(0, BodyPose.HIP_HIGH, -0.03) + BodyPose.turned(v[BodyPose.PELVIS], v[BodyPose.PELVIS + 1], v[BodyPose.PELVIS + 2]) * HIP
			var leg := hip - BodyPose.read(v, BodyPose.FOOT_L) - _ankle(v, 0)
			var push := leg.normalized() * maxf(STIFF - leg.length(), 0.0) * stiff
			for k in 3:
				v[BodyPose.HIPS + k] += push[k]
		now = BodyPose.chest(v)
		# The front foot opens when the shoulders have gone by.
		v[BodyPose.FOOT_L + 3] += 0.75 * smoothstep(0.04, 0.26, t)
		v[BodyPose.KNEES] -= 0.15 * smoothstep(0.04, 0.26, t)

		# And his eyes stay on the same spot.
		var eyes := now.basis.inverse() * was.basis * BodyPose.turned(v[BodyPose.HEAD], v[BodyPose.HEAD + 1], 0.0) * Vector3.BACK
		v[BodyPose.HEAD] = clampf(atan2(eyes.x, eyes.z), -1.45, 1.45)
		v[BodyPose.HEAD + 1] = asin(clampf(-eyes.y, -0.95, 0.95))
		# To the ball hands and bat go their own way; after it they go round with his shoulders.
		var holds := was.interpolate_with(now, smoothstep(0.04, 0.24, t))
		var back := now.affine_inverse() * holds
		for hand: int in [BodyPose.HAND_L, BodyPose.HAND_R]:
			var at := back * (BodyPose.read(v, hand) - BodyPose.CHEST)
			var shoulder := Vector3(SHOULDER.x if hand == BodyPose.HAND_L else -SHOULDER.x, SHOULDER.y, SHOULDER.z)
			# As low as he wanted them, and as far out as the arm goes there.
			var goes := now.basis * (at - shoulder)
			if goes.length() > ARM:
				goes.y = clampf(goes.y, -ARM * 0.70, ARM * 0.70)
				var flat := Vector3(goes.x, 0, goes.z).normalized() * sqrt(ARM * ARM - goes.y * goes.y)
				goes = flat + Vector3(0, goes.y, 0)
			BodyPose.write(v, hand, shoulder + now.basis.inverse() * goes + BodyPose.CHEST)
		for way: int in [BodyPose.BAT, BodyPose.ELBOW_L, BodyPose.ELBOW_R]:
			BodyPose.write(v, way, back.basis * BodyPose.read(v, way))
	return [made_times, rows]
