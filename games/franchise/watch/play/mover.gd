class_name BodyMover
extends Node3D
## Moves a figure from poses: hips and feet first, then the chest, then the hands, and knees and elbows follow with their real
## lengths. A glove, a bat and a ball follow the hands, never the other way round. Wrists, elbows and knees only bend as far as
## real ones do.

## Half the thickness of the handle of a bat, and what tells that a hand is closed on it.
const HANDLE := 0.0125
const GRIPS := 99.0
const WRIST := 1.05
const WRIST_TURN := 1.45
## As far as an ankle bends with the foot flat and to the side, a thigh goes back behind the hips, and an upper arm behind the chest.
const ANKLE := 0.55
const ANKLE_ROLL := 0.36
const ANKLE_DOWN := 0.88
const HIP_IN := 0.68 ## How far a thigh rolls in and out in the hip.
const HIP_OUT := 0.90
const ARM_ROLLS := 1.72 ## How far an upper arm rolls in the shoulder.
const HIP_BACK := 0.50
const ARM_BACK := 0.80
const FINGERS: Array[String] = ["index", "middle", "ring", "pinky"]
const CURL: Array[float] = [0.75, 1.0, 0.7]

## What the body does now. Written by whoever owns the figure.
var pose := BodyPose.make({})
## The way he moves over the ground in his own frame, metres a second.
var going := Vector3.ZERO
## How much of him runs: legs, and arms.
var runs := 0.0
var arms_run := 0.0
## Where he looks, in the world, and how much.
var looks_at := Vector3.ZERO
var look := 0.0
## Where his glove hand has to bring the pocket, in the world, and how much; the ball comes from this way.
var glove_at := Vector3.ZERO
var glove_from := Vector3.FORWARD
var glove := 0.0
## Moves the hands on the bat, in the figure's frame.
var bat_off := Vector3.ZERO
## How high the ground is at a place.
var ground := Callable()

var glove_piece: Node3D
var glove_side := "L"
var bats_left := false
var bat_piece: Node3D
## Where the ball is when the bare hand or the glove has it, in the skeleton's frame.
var in_hand := Vector3.ZERO
var in_glove := Vector3.ZERO
## Where a ball lies in his glove, out of Leather.POCKETS.
var pocket := Vector3(0.004, 0.134, 0.046)
## The ball is in his glove, and how far his bare hand has come to take it from there, 0 to 1.
var gloved_ball := false
var takes := 0.0
var phase := 0.0
var costs := 0
## Only for tests/bake_thumbs.gd: gets how the bat lies in a hand.
var grips := Callable()

var _on: Skeleton3D
var _bone := {}
var _rest: Array[Basis] = []
var _step: Array[Vector3] = []
var _above := PackedInt32Array()
var _turned: Array[Basis] = []
var _at: Array[Vector3] = []
var _legs := 1.0
var _arms := 1.0
var _sizes := {}
var _shut := [-1.0, -1.0]
var _hidden := [false, false]
var _hand_frame: Array[Basis] = []
var _curls: Array = [[], []]
var _fingers: BallFingers
var has_ball := false ## His bare hand has the ball.
var _pinch := 0.0 ## How far his fingers are round it.
var _wide := 0.0 ## And how far they are still open.
var _taken := 9.0 ## How long ago.
var _took := Vector3.ZERO ## Where he took it out of his glove, off the place his move has the hand at.
## How far each hand is held away from his own body.
var _pushes: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
## How thick his middle and his thighs are next to those of a man of 200 pounds.
var girth := 1.0
## How much a chest protector adds to him in front, in metres.
var belly := 0.0 ## How far his belly stands out in front.
var padded := 0.0
## Where his chest is above his hips when he stands.
var _chest_up := Vector3(0, 0.31, 0)
## His back at the moment: the hips, the way from there to the chest, the height of the waist and how each part is turned.
var _low := Vector3.ZERO
var _back := Vector3.UP
var _waist := 0.0
var _by_hips := Basis()
var _by_spine := Basis()
var _by_chest := Basis()
var _thumb := [[], []]
var _held: Array[Transform3D] = [Transform3D(), Transform3D()]
var _run := BodyPose.make({})
## Feet in the world: whether it is down, where its ball is and which way it points, how far off the pose it is while it is up,
## and how far a step to a new place is, from 0 to 1.
var _down := [false, false]
var _spots: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _spot_yaws := [0.0, 0.0]
var _gaps: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _gap_yaws := [0.0, 0.0]
var _steps := [-1.0, -1.0]
## The foot that has to be at a spot in the world at a certain moment, as the one that holds the bag: which, where its ball is then and
## how much of the way it has gone.
var bag_foot := -1
var bag_at := Vector3.ZERO
var on_bag := 0.0
var _fresh := true
var _strides := [false, false]
## How far the hips came down to reach both feet.
var _sag := 0.0
## How much the forearms are rolled and where the elbows are, so that neither flips from one side to the other.
var _rolls := [0.0, 0.0]
var _rolled := [0.0, 0.0]
## How each hand is turned on its forearm now, and how it was a picture ago.
var _wrists := [Quaternion.IDENTITY, Quaternion.IDENTITY]
var _opens := 0.0 ## How far the elbow of the glove has come round.
var _glove_was := 0.0
var _wrist_was := [Quaternion.IDENTITY, Quaternion.IDENTITY]
var _asides: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _aside_was: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _last_going := Vector3.ZERO
var _lean := Vector3.ZERO
var _time := 0.0
var _now := BodyPose.make({})
var _batted := false
var _eases := 0.0
# How far he bends for a ball, and how far he did a moment ago.
var _bends := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0])
var _bent := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0])
var _unbent := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0])
## Behind the plate he stays down: his glove goes to the ball and his body hardly does.
var squats := false


## Once he is dressed and has his build.
func measure() -> void:
	_on = get_parent()
	var count := _on.get_bone_count()
	_rest.resize(count)
	_step.resize(count)
	_turned.resize(count)
	_at.resize(count)
	_above.resize(count)
	for i in count:
		_bone[_on.get_bone_name(i)] = i
		_above[i] = _on.get_bone_parent(i)
		_step[i] = _on.get_bone_rest(i).origin
		_rest[i] = _on.get_bone_global_rest(i).basis.orthonormalized()
	_legs = _on.get_bone_global_rest(_bone["pelvis"]).origin.y / BodyPose.HIP_HIGH
	var long := func(a: String, b: String) -> float: return _on.get_bone_global_rest(_bone[a]).origin.distance_to(_on.get_bone_global_rest(_bone[b]).origin)
	for side: String in ["_L", "_R"]:
		_sizes["thigh" + side] = long.call("thigh" + side, "shin" + side)
		_sizes["shin" + side] = long.call("shin" + side, "foot" + side)
		_sizes["upper_arm" + side] = long.call("upper_arm" + side, "forearm" + side)
		_sizes["forearm" + side] = long.call("forearm" + side, "hand" + side)
	_legs = (_sizes["thigh_L"] + _sizes["shin_L"]) / 0.979
	_arms = (_sizes["upper_arm_L"] + _sizes["forearm_L"]) / 0.592
	_chest_up = _on.get_bone_global_rest(_bone["chest"]).origin - _on.get_bone_global_rest(_bone["pelvis"]).origin
	_fingers = BallFingers.new(_on)
	_hand_frame.clear()
	_curls = [[], []]
	_shut = [-1.0, -1.0]
	for i in 2:
		var side: String = ["_L", "_R"][i]
		var hand := _on.get_bone_global_rest(_bone["hand" + side])
		var y := (_on.get_bone_global_rest(_bone["middle_1" + side]).origin - hand.origin).normalized()
		var index := _on.get_bone_global_rest(_bone["index_1" + side]).origin - hand.origin
		var pinky := _on.get_bone_global_rest(_bone["pinky_1" + side]).origin - hand.origin
		var z := (pinky.cross(index) if i == 0 else index.cross(pinky)).normalized()
		z = (z - y * z.dot(y)).normalized()
		_hand_frame.append(hand.basis.orthonormalized().inverse() * Basis(y.cross(z), y, z))
		for finger in FINGERS:
			for part in 3:
				var b: int = _bone["%s_%d%s" % [finger, part + 1, side]]
				var own := _on.get_bone_global_rest(b).basis.orthonormalized()
				var axis := (own.inverse() * own.y.cross(z)).normalized()
				_curls[i].append([b, _on.get_bone_rest(b).basis.get_rotation_quaternion(), axis, CURL[part]])
		# The thumb closes over the fingers.
		for part in 3:
			var b: int = _bone["thumb_%d%s" % [part + 1, side]]
			var own := _on.get_bone_global_rest(b).basis.orthonormalized()
			var over := (z * 0.75 + (pinky - index).normalized() * 0.8 - y * 0.25).normalized()
			_curls[i].append([b, _on.get_bone_rest(b).basis.get_rotation_quaternion(), (own.inverse() * own.y.cross(over)).normalized(), [0.28, 0.30, 0.35][part]])


func _put(bone: int, to: Basis) -> void:
	var above := _above[bone]
	if above >= 0:
		_at[bone] = _at[above] + _turned[above] * _step[bone]
		_on.set_bone_pose_rotation(bone, (_turned[above].inverse() * to).get_rotation_quaternion())
	_turned[bone] = to


## A frame with y along `y` and z as near `z` as it can be.
static func _frame(y: Vector3, z: Vector3) -> Basis:
	var b := y.normalized()
	var c := z - b * z.dot(b)
	if c.length_squared() < 0.000001:
		c = Vector3.RIGHT.cross(b) if absf(b.x) < 0.9 else Vector3.BACK.cross(b)
	c = c.normalized()
	return Basis(b.cross(c), b, c)


## One picture further. The owner calls this after he has put the figure in its place.
func advance(delta: float) -> void:
	if _on == null:
		return
	var started := Time.get_ticks_usec()
	_time = delta
	for i in BodyPose.SIZE:
		_now[i] = pose[i]
	if runs > 0.001:
		_stride(delta)
		_now[BodyPose.HIPS + 1] += (_run[BodyPose.HIPS + 1] - _now[BodyPose.HIPS + 1]) * runs
		for i in range(0, BodyPose.TRUNK):
			_now[i] += (_run[i] - _now[i]) * runs
		for i in range(BodyPose.FOOT_L, BodyPose.HAND_L):
			_now[i] += (_run[i] - _now[i]) * runs
		# Who bends for a ball on the run stays bent.
		_now[BodyPose.PELVIS + 1] = maxf(_now[BodyPose.PELVIS + 1], lerpf(_now[BodyPose.PELVIS + 1], pose[BodyPose.PELVIS + 1], glove * 0.75))
		if arms_run > 0.001:
			if bat_piece != null and bat_piece.visible:
				# What he carries he swings only a little.
				for i in range(BodyPose.BAT, BodyPose.LIES):
					_run[i] = pose[i]
				var with: int = BodyPose.HAND_R if bats_left else BodyPose.HAND_L
				for i in 3:
					_run[with + i] += (pose[with + i] - _run[with + i]) * 0.65
			BodyPose.mix_top(_now, _run, arms_run)
	_leans(delta)
	_reaches(delta)
	if runs > 0.0:
		# Bent low he runs with flat steps: a foot doesn't come up to his seat.
		var room := maxf(BodyPose.HIP_HIGH + _now[BodyPose.HIPS + 1] - 0.40, 0.03)
		for i: int in [BodyPose.FOOT_L + 1, BodyPose.FOOT_R + 1]:
			if _now[i] > room * 0.7:
				_now[i] = lerpf(_now[i], room * (1.0 - 0.3 * exp(-(_now[i] / room - 0.7) / 0.3)), runs)
	_feet(delta)
	_build()
	costs = Time.get_ticks_usec() - started


## Everything that goes on from one picture to the next, to look at another pose in between and come back.
const LASTING: Array[StringName] = [&"_bends", &"_batted", &"_eases", &"_bent", &"runs", &"arms_run", &"look", &"glove", &"bat_off", &"phase", &"_fresh", &"_down", &"_spots", &"_spot_yaws", &"_gaps", &"_gap_yaws", &"_steps", &"_strides", &"_sag", &"_rolls", &"_wrists", &"_opens", &"_glove_was", &"_asides", &"_pushes", &"_thumb", &"_last_going", &"_lean", &"_palms", &"_pinch", &"_wide", &"_took", &"_taken"]


func keep() -> Array:
	return LASTING.map(func(name: StringName) -> Variant:
		var now: Variant = get(name)
		return now.duplicate() if now is Array or now is PackedFloat32Array else now)


func put_back(held: Array) -> void:
	for i in LASTING.size():
		set(LASTING[i], held[i])
	_shut = [-1.0, -1.0]


## After a cut: nothing is left of where he was.
func reset() -> void:
	_fresh = true
	_palms = [Vector3.INF, Vector3.INF]
	_last_going = global_transform.basis.orthonormalized() * going
	_lean = Vector3.ZERO
	_asides = [Vector3.ZERO, Vector3.ZERO]
	_wrists = [Quaternion.IDENTITY, Quaternion.IDENTITY]
	_opens = 0.0
	_took = Vector3.ZERO
	_taken = 9.0
	_thumb = [[], []]


## He leans into a start and a turn and sits back to stop. Who gets faster has his weight ahead of his feet.
func _leans(delta: float) -> void:
	var frame := global_transform.basis.orthonormalized()
	if delta <= 0.0:
		return
	var world := frame * going
	var push := (world - _last_going) / delta
	_last_going = world
	push = frame.inverse() * push.limit_length(9.0) / 9.81
	# A man pushes hardest out of the start; near his top speed there is little left to lean on.
	if push.z > 0.0:
		push.z *= lerpf(1.0, 0.18, smoothstep(2.5, 7.8, going.length()))
	_lean = _lean.lerp(push * runs, 1.0 - exp(-7.0 * delta))
	var z := clampf(_lean.z, -0.55, 0.62)
	var x := clampf(_lean.x, -0.5, 0.5)
	_now[BodyPose.PELVIS + 1] += z * (0.30 if z > 0.0 else 0.10)
	_now[BodyPose.TRUNK + 1] += z * (0.28 if z > 0.0 else 0.22)
	_now[BodyPose.HEAD + 1] -= z * 0.40
	_now[BodyPose.HIPS + 2] += z * (0.10 if z > 0.0 else 0.22)
	_now[BodyPose.HIPS + 1] -= absf(z) * 0.07 + absf(x) * 0.06
	_now[BodyPose.PELVIS + 2] += x * 0.42
	_now[BodyPose.TRUNK + 2] += x * 0.10
	_now[BodyPose.HIPS] += x * 0.16


## What of him gets the glove nearer to a ball that his arm alone doesn't reach: the part of the pose, how gladly he uses it, and
## as far as it goes.
const REACHES := [
	[BodyPose.HIPS + 1, 0.95, -0.60, 0.02], [BodyPose.PELVIS + 1, 0.9, -0.15, 1.12], [BodyPose.TRUNK + 1, 0.6, -0.15, 0.66], [BodyPose.PELVIS + 2, 0.35, -0.30, 0.30],
	[BodyPose.TRUNK + 2, 0.7, -0.35, 0.35], [BodyPose.TRUNK, 1.0, -0.70, 0.70], [BodyPose.HIPS, 0.0, -0.30, 0.30],
]
## The same for a catcher in his crouch, but how far from where he waits: he rocks over to a wide one and turns a shoulder to it.
const SQUATS := [
	[BodyPose.HIPS + 1, 0.5, -0.06, 0.025], [BodyPose.PELVIS + 1, 0.4, -0.10, 0.11], [BodyPose.TRUNK + 1, 0.4, -0.12, 0.08], [BodyPose.PELVIS + 2, 0.3, -0.12, 0.12],
	[BodyPose.TRUNK + 2, 0.5, -0.16, 0.16], [BodyPose.TRUNK, 1.0, -0.60, 0.60], [BodyPose.HIPS, 1.0, -0.24, 0.24],
]


## He bends down, leans or turns to a ball, also on the run.
func _reaches(delta: float) -> void:
	var v := _now
	if glove < 0.001 or glove_piece == null or not glove_piece.visible:
		_bend(v, delta, false)
		return
	for i in REACHES.size():
		_unbent[i] = v[REACHES[i][0]]
	var spot := global_transform.affine_inverse() * glove_at
	var side := Vector3(0.19 if glove_side == "L" else -0.19, 0.20, 0)
	var most: float = (_sizes["upper_arm_" + glove_side] + _sizes["forearm_" + glove_side]) * 0.93
	var pitch := v[BodyPose.PELVIS + 1]
	# The wrist stays over a ball on the ground and behind one in front of him.
	var low := smoothstep(0.55, 0.25, spot.y)
	var lays := 1.0 - smoothstep(0.05, 0.22, spot.y)
	spot += Vector3(0, 0.15 * low - 0.13 * lays, -0.10 * (1.0 - low) - 0.10 * lays)
	most *= 1.0 - 0.09 * lays
	var parts := SQUATS if squats else REACHES
	for go in 9:
		var at := _shoulder(v, side)
		var off := spot - at
		var short: float = off.length() - most
		if short < 0.005:
			break
		off = off.normalized()
		var sum := 0.0
		var steps: Array[float] = []
		for k in parts.size():
			var part: Array = parts[k]
			var was := v[part[0]]
			var rests := _unbent[k] if squats else 0.0
			v[part[0]] = was + 0.02
			var gain := (_shoulder(v, side) - at).dot(off) / 0.02 * float(part[1])
			v[part[0]] = was
			if was <= rests + part[2] and gain < 0.0 or was >= rests + part[3] and gain > 0.0:
				gain = 0.0
			steps.append(gain)
			sum += gain * gain
		if sum < 0.0001:
			break
		for i in REACHES.size():
			var part: Array = parts[i]
			var rests := _unbent[i] if squats else 0.0
			var was := v[part[0]]
			var to := was + clampf(steps[i] * float(part[1]) / sum * short, -0.35, 0.35)
			v[part[0]] = clampf(to, minf(rests + part[2], was), maxf(rests + part[3], was))
	_bend(v, delta, true)
	# His seat goes back as he bends, so that he doesn't fall on his nose.
	v[BodyPose.HIPS + 2] -= (v[BodyPose.PELVIS + 1] - pitch) * 0.22


## Nobody bends in no time: how far he does grows and falls at a pace a body has.
func _bend(v: PackedFloat32Array, delta: float, wants: bool) -> void:
	for i in REACHES.size():
		var at: int = REACHES[i][0]
		var to := 0.0
		if wants:
			to = (v[at] - _unbent[i]) * glove
			v[at] = _unbent[i]
		if delta > 0.0 and not _fresh:
			_bends[i] = move_toward(lerpf(_bends[i], to, 1.0 - exp(-22.0 * delta)), to, delta * 0.3)
			_bends[i] = clampf(_bends[i], _bent[i] - delta * (2.6 if i == 0 else 4.2), _bent[i] + delta * (2.6 if i == 0 else 4.2))
			_bent[i] = _bends[i]
		elif _fresh:
			_bends[i] = to
			_bent[i] = to
		v[at] += _bends[i]


func _shoulder(v: PackedFloat32Array, side: Vector3) -> Vector3:
	var chest := BodyPose.chest(v)
	return chest * side + Vector3(0, (_legs - 1.0) * (BodyPose.HIP_HIGH + v[1]), 0)


## A foot that is down stays on its spot in the world. When the body has moved on or turned away from it, he takes a step, one
## foot after the other.
func _feet(delta: float) -> void:
	var here := global_transform
	var own := here.affine_inverse()
	var body := here.basis.get_euler().y
	var v := _now
	if delta <= 0.0 and not _fresh:
		# Only looking what a pose would be.
		return
	for i in 2:
		var at: int = [BodyPose.FOOT_L, BodyPose.FOOT_R][i]
		var up: bool = v[at + 1] > 0.012 or v[BodyPose.LOOSE + i] > 0.3 or runs > 0.5 and _strides[i]
		var yaw := body + v[at + 3]
		# The ball of the foot, which he turns on.
		var want := here * (Vector3(v[at], 0, v[at + 2]) * _legs)
		want.y = 0.0
		want += Basis(Vector3.UP, yaw) * Vector3(0, 0, 0.10)
		var spot := want
		if _fresh:
			_down[i] = not up
			_spots[i] = want
			_spot_yaws[i] = yaw
			_gaps[i] = Vector3.ZERO
			_gap_yaws[i] = 0.0
			_steps[i] = -1.0
			continue
		if _steps[i] >= 0.0 and up:
			# He lifts it anyway.
			_steps[i] = -1.0
			_down[i] = false
		if _steps[i] >= 0.0:
			var off := want - _spots[i]
			_steps[i] = minf(_steps[i] + delta / lerpf(0.30, 0.17, clampf(off.length() * 1.6 + absf(angle_difference(_spot_yaws[i], yaw)) * 0.5, 0.0, 1.0)), 1.0)
			var share := smoothstep(0.08, 1.0, _steps[i])
			spot = _spots[i].lerp(want, share)
			yaw = lerp_angle(_spot_yaws[i], yaw, share)
			var high := sin(PI * smoothstep(0.0, 0.92, _steps[i]))
			v[at + 1] += high * (0.035 + minf(off.length() * 0.14, 0.09))
			v[at + 4] += high * (1.0 - _steps[i]) * 0.55
			_gaps[i] = spot - want
			_gap_yaws[i] = angle_difference(body + v[at + 3], yaw)
			if _steps[i] >= 1.0:
				_steps[i] = -1.0
				_spots[i] = spot
				_spot_yaws[i] = yaw
				_down[i] = true
		elif up:
			_down[i] = false
			_gaps[i] *= exp(-9.0 * delta)
			_gap_yaws[i] *= exp(-lerpf(9.0, 20.0, runs) * delta)
			spot = want + _gaps[i]
			yaw += _gap_yaws[i]
		else:
			if not _down[i]:
				_down[i] = true
				_spots[i] = want + _gaps[i]
				_spot_yaws[i] = yaw + _gap_yaws[i]
			var off := want - _spots[i]
			# On the ball of the foot he can turn.
			if v[at + 4] > 0.12:
				_spot_yaws[i] = rotate_toward(_spot_yaws[i], yaw, 12.0 * delta)
			var round := absf(angle_difference(_spot_yaws[i], yaw))
			var most := lerpf(0.085, 0.40, runs)
			var other: bool = _steps[1 - i] < 0.0 and (_down[1 - i] or runs > 0.5)
			# Farther than this no leg reaches without sitting down.
			var far := (own * _spots[i] - Vector3(v[0], 0, v[2]) * _legs) * Vector3(1, 0, 1)
			var crosses := far.x * float([1.0, -1.0][i]) < -0.14 and off.length() > 0.10
			if bag_foot == i and on_bag > 0.0:
				pass
			elif crosses or far.length() > 0.70 and off.length() > 0.12 or (off.length() > most or round > lerpf(0.45, 0.8, runs)) and (other or off.length() > most * 3.0 or round > 1.3):
				_steps[i] = 0.0
			spot = _spots[i]
			yaw = _spot_yaws[i]
			_gaps[i] = spot - want
			_gap_yaws[i] = angle_difference(body + v[at + 3], yaw)
		if bag_foot == i and on_bag > 0.0:
			var off := (bag_at - spot) * Vector3(1, 0, 1)
			spot += off * on_bag
			v[at + 1] += sin(PI * on_bag) * minf(off.length() * 0.2, 0.07)
			v[at + 1] = lerpf(v[at + 1], 0.0, on_bag)
			if on_bag > 0.95:
				_steps[i] = -1.0
				_down[i] = true
				_spots[i] = spot
				_spot_yaws[i] = yaw
			_gaps[i] = spot - want
		# Over a bag he steps on top of it.
		if v[BodyPose.LOOSE + i] < 0.3 and v[BodyPose.LIES] < 0.3:
			v[at + 1] += PlayPlan.bag_high(spot) * (1.0 - v[BodyPose.LOOSE + i]) * clampf(1.0 - v[at + 1] * 4.0, 0.0, 1.0)
		var foot := spot - Basis(Vector3.UP, yaw) * Vector3(0, 0, 0.10)
		foot = own * Vector3(foot.x, here.origin.y, foot.z)
		v[at] = foot.x / _legs
		v[at + 2] = foot.z / _legs
		v[at + 3] = angle_difference(body, yaw)
	_fresh = false


## One moment of walking or running. The foot on the ground goes back exactly as fast as he goes on.
func _stride(delta: float) -> void:
	var fast := going.length()
	var way := going / fast if fast > 0.05 else Vector3.BACK
	# Slowly he takes short steps instead of slow ones.
	var cycle := maxf(minf(0.95 + 0.38 * fast, fast / 0.80), 0.12) * lerpf(0.62, 1.0, absf(way.z))
	# Out of a start come short quick steps.
	cycle = lerpf(cycle, minf(cycle, maxf(fast / 2.3, 0.5)), clampf(_lean.z / 0.35, 0.0, 1.0))
	if runs < 0.04:
		# He starts with the foot that is behind.
		phase = 0.62 if pose[BodyPose.FOOT_L + 2] * way.z < pose[BodyPose.FOOT_R + 2] * way.z else 0.12
	phase = fposmod(phase + fast * delta / cycle, 1.0)
	var hard := clampf((fast - 1.4) / 6.5, 0.0, 1.0)
	var on_ground := lerpf(0.60, 0.25, pow(hard, 0.55))
	var long := on_ground * cycle / _legs
	var front := long * 0.42
	var back := long - front
	var lift := lerpf(0.065, 0.29, hard) * lerpf(0.45, 1.0, maxf(way.z, 0.0))
	var r := _run
	for i in 2:
		var u := fposmod(phase + i * 0.5, 1.0)
		var along := 0.0
		var high := 0.0
		var heel := 0.0
		_strides[i] = u >= on_ground
		if u < on_ground:
			var s := u / on_ground
			along = front - long * s
			heel = lerpf(-0.12 * (1.0 - hard), 0.0, minf(s * 4.0, 1.0)) + maxf(s - 0.55, 0.0) / 0.45 * lerpf(0.55, 0.85, hard)
		else:
			var s := (u - on_ground) / (1.0 - on_ground)
			var e := s * s * (3.0 - 2.0 * s)
			# It leaves the ground with some of the speed it had there.
			var left := cycle * (1.0 - on_ground) / _legs * 0.35
			along = lerpf(-back, front, e) + sin(s * PI) * 0.06 - left * (s * (1.0 - s) * (1.0 - 2.0 * s))
			high = lift * pow(sin(PI * pow(s, lerpf(0.72, 0.58, hard))), 1.3)
			heel = lerpf(lerpf(0.55, 0.85, hard), -0.12 * (1.0 - hard), smoothstep(0.35, 1.0, s)) + hard * 0.55 * sin(PI * minf(s * 1.3, 1.0))
		var side: float = [1.0, -1.0][i]
		var at := [BodyPose.FOOT_L, BodyPose.FOOT_R][i] as int
		var wide := lerpf(0.10, 0.045, hard) + absf(way.x) * 0.10
		r[at] = side * wide + way.x * along
		r[at + 1] = high
		r[at + 2] = way.z * along
		r[at + 3] = side * 0.08
		r[at + 4] = heel
	var mid := fposmod(phase * 2.0 - on_ground, 1.0)
	# The hips go over the foot that carries him, and drop a little on the other side.
	var over := cos((phase - on_ground * 0.5) * TAU) * (1.0 - hard)
	r[0] = over * 0.028
	r[1] = lerpf(-0.025, -0.085, hard) + cos(mid * TAU) * lerpf(0.018, 0.034, hard) * -1.0
	r[2] = hard * 0.06 * way.z
	# Hips and shoulders turn against each other: with his left knee ahead his left hip and his right shoulder are. When the knee gets
	# there depends on how long a foot stays down. The shoulders are a little late, as they are in recordings of runners.
	var knee := phase * TAU + lerpf(0.47, 1.62, hard)
	var hip_turn := -cos(knee) * lerpf(0.06, 0.14, hard)
	var shoulder_turn := cos(knee - 0.26) * lerpf(0.19, 0.25, hard)
	r[BodyPose.PELVIS] = hip_turn
	r[BodyPose.PELVIS + 1] = lerpf(0.02, 0.14, hard) * way.z
	r[BodyPose.PELVIS + 2] = over * 0.05
	r[BodyPose.TRUNK] = shoulder_turn - hip_turn
	r[BodyPose.TRUNK + 1] = lerpf(0.02, 0.10, hard)
	r[BodyPose.TRUNK + 2] = -over * 0.055
	r[BodyPose.HEAD] = -r[BodyPose.PELVIS] - r[BodyPose.TRUNK]
	r[BodyPose.HEAD + 1] = -lerpf(0.02, 0.18, hard)
	r[BodyPose.KNEES] = 0.03
	r[BodyPose.KNEES + 1] = 0.03
	# Each arm goes with the other leg: a bent pendulum from the shoulder.
	for i in 2:
		var side: float = [1.0, -1.0][i]
		var turn := side * -cos(knee - 0.1) * lerpf(0.32, 0.85, hard) - 0.05
		var bend := lerpf(0.35, 1.60, pow(hard, 0.6)) + turn * 0.25
		var down := Basis(Vector3.RIGHT, -turn)
		var elbow := down * Vector3(0, -0.29, 0)
		var hand := elbow + down * (Basis(Vector3.RIGHT, -bend) * Vector3(0, -0.30, 0))
		var shoulder := Vector3(side * 0.205, 1.577, -0.03)
		BodyPose.write(r, [BodyPose.HAND_L, BodyPose.HAND_R][i], shoulder + hand + Vector3(side * (0.055 - 0.08 * hard * maxf(turn, 0.0)), 0, 0))
		BodyPose.write(r, [BodyPose.PALM_L, BodyPose.PALM_R][i], Vector3(-side, 0, -0.1))
		BodyPose.write(r, [BodyPose.FINGERS_L, BodyPose.FINGERS_R][i], Vector3.ZERO)
		BodyPose.write(r, [BodyPose.ELBOW_L, BodyPose.ELBOW_R][i], Vector3(side * 0.30, -0.35, -1.0))
		r[BodyPose.GRIP + i] = lerpf(0.5, 0.95, hard)


func _build() -> void:
	var v := _now
	var here := global_transform
	var size := here.basis.y.length()
	var own := here.affine_inverse()
	var hips := BodyPose.read(v, 0) * _legs
	var under := 0.0
	var floors := ground.is_valid()
	if floors:
		under = (float(ground.call(here * Vector3(hips.x, 0, hips.z))) - here.origin.y) / size
	_ground = under
	var pelvis: int = _bone["pelvis"]
	_at[pelvis] = Vector3(hips.x, hips.y + _step[pelvis].y + under, hips.z + _step[pelvis].z)
	_turned[pelvis] = BodyPose.turned(v[3], v[4], v[5])
	# A leg never has to be longer than it is: the hips come down to both feet.
	var high_up := _at[pelvis].y
	var ankles: Array[Vector3] = []
	var heels: Array[Basis] = []
	for i in 2:
		var side: String = ["_L", "_R"][i]
		var at: int = [BodyPose.FOOT_L, BodyPose.FOOT_R][i]
		var foot := Vector3(v[at] * _legs, v[at + 1] * _legs, v[at + 2] * _legs)
		if floors:
			foot.y += (float(ground.call(here * Vector3(foot.x, 0, foot.z))) - here.origin.y) / size
		var turn := Basis(Vector3.UP, v[at + 3])
		var rolled := Basis()
		var ankle := Vector3.ZERO
		var hip := _at[pelvis] + _turned[pelvis] * _step[_bone["thigh" + side]]
		var tilt := 0.0
		for go in 3:
			rolled = turn * Basis(Vector3.RIGHT, v[at + 4]) * Basis(Vector3.BACK, tilt)
			var ball := foot + turn * Vector3(0, 0.034 + absf(sin(tilt)) * 0.035, 0.100)
			ankle = ball + rolled * Vector3(0, 0.065, -0.132)
			if v[at + 4] < 0.0:
				ankle = foot + turn * Vector3(0, 0, -0.07) + rolled * Vector3(0, 0.099, 0.038)
			var loose := v[BodyPose.LOOSE + i]
			if loose > 0.0:
				ankle = ankle.lerp(foot + Vector3(0, 0.050, 0), loose)
			if go == 2 or loose > 0.5:
				break
			# When the shin leans on farther than the ankle bends, the heel comes up, or he stands on the side of his shoe.
			var knee := _joint(hip, ankle, _sizes[&"thigh" + side], _sizes[&"shin" + side], _knee_way(i, ankle - hip, v), 0.30)
			var shin := rolled.inverse() * (knee - _end)
			var ahead := atan2(shin.z, maxf(shin.y, 0.01)) - ANKLE
			var over := atan2(shin.x, maxf(shin.y, 0.01))
			if ahead > 0.0:
				v[at + 4] = minf(v[at + 4] + ahead, 1.2)
			elif ahead < -ANKLE - ANKLE_DOWN:
				v[at + 4] = maxf(v[at + 4] + ahead + ANKLE + ANKLE_DOWN, minf(v[at + 4], -0.2))
			if absf(over) > ANKLE_ROLL:
				tilt = clampf(tilt - (over - signf(over) * ANKLE_ROLL), -0.45, 0.45)
		ankles.append(ankle)
		heels.append(rolled)
		var reach: float = (_sizes["thigh" + side] + _sizes["shin" + side]) * 0.992
		var flat := Vector2(ankle.x - hip.x, ankle.z - hip.z).length()
		if flat < reach:
			var most := ankle.y + sqrt(reach * reach - flat * flat)
			if hip.y > most:
				_at[pelvis].y -= hip.y - most
	# They come up again at their own pace.
	var sag := high_up - _at[pelvis].y
	if _time > 0.0:
		_sag = maxf(sag, move_toward(_sag, sag, (0.25 + _sag * 6.0) * _time))
	else:
		_sag = sag
	_at[pelvis].y = high_up - _sag
	# A thigh goes only so far back: the hips tip forward with it, and the chest stays where it is.
	var tips := 0.0
	for i in 2:
		var side: String = ["_L", "_R"][i]
		var hip := _at[pelvis] + _turned[pelvis] * _step[_bone["thigh" + side]]
		var knee := _joint(hip, ankles[i], _sizes[&"thigh" + side], _sizes[&"shin" + side], _knee_way(i, ankles[i] - hip, v), 0.30)
		var leg := _turned[pelvis].inverse() * (knee - hip)
		tips = maxf(tips, atan2(-leg.z, maxf(-leg.y, 0.01)) - HIP_BACK)
	tips = minf(tips, 0.55)
	if tips > 0.0:
		v[BodyPose.PELVIS + 1] += tips
		v[BodyPose.TRUNK + 1] -= tips
		_turned[pelvis] = BodyPose.turned(v[3], v[4], v[5])
	var chest: int = _bone["chest"]
	var high := BodyPose.turned(v[3] + v[6], v[4] + v[7], v[5] + v[8])
	_on.set_bone_pose_rotation(pelvis, _turned[pelvis].get_rotation_quaternion())
	for go in 4:
		_put(_bone["spine"], BodyPose.turned(v[3] + v[6] * 0.4, v[4] + v[7] * 0.5, v[5] + v[8] * 0.5) * _rest[_bone["spine"]])
		_put(chest, high * _rest[chest])
		for i in 2:
			_leg(i, ankles[i], heels[i], v)
		if v[BodyPose.LIES] <= 0.01 or go == 3:
			break
		# He lies on the ground, not over it and not in it.
		var off := _lowest(under)
		if absf(off) < 0.002 and go > 0:
			break
		_at[pelvis].y -= off if off < 0.0 else off * v[BodyPose.LIES]
	_on.set_bone_pose_position(pelvis, _at[pelvis])
	_head(high, own, v)
	_hands(high, own, size, v)


## Balls inside his body that touch the ground when he lies on it: the bone, where from there, and how big.
const LYING := [
	["pelvis", Vector3(0.09, -0.02, -0.050), 0.074], ["pelvis", Vector3(-0.09, -0.02, -0.050), 0.074], ["pelvis", Vector3(0.10, 0.0, 0.045), 0.118], ["pelvis", Vector3(-0.10, 0.0, 0.045), 0.118],
	["chest", Vector3(0.10, 0.05, -0.030), 0.100], ["chest", Vector3(-0.10, 0.05, -0.030), 0.100], ["chest", Vector3(0.09, 0.05, 0.050), 0.100], ["chest", Vector3(-0.09, 0.05, 0.050), 0.100],
	["upper_arm_L", Vector3.ZERO, 0.070], ["upper_arm_R", Vector3.ZERO, 0.070], ["shin_L", Vector3(0, 0, 0.032), 0.050], ["shin_R", Vector3(0, 0, 0.032), 0.050],
]


## How far the lowest of them is above the ground.
func _lowest(floor_at: float) -> float:
	var least := INF
	for row: Array in LYING:
		var bone: int = _bone[row[0]]
		var at := _at[bone]
		if row[1] != Vector3.ZERO:
			at += _turned[bone] * _rest[bone].inverse() * (row[1] as Vector3)
		least = minf(least, at.y - float(row[2]) * (girth if row[0] in ["pelvis", "chest"] else 1.0))
	return least - floor_at


## Where a knee points.
func _knee_way(i: int, line: Vector3, v: PackedFloat32Array) -> Vector3:
	var foot := v[[BodyPose.FOOT_L, BodyPose.FOOT_R][i] + 3]
	var yaw := v[3] + clampf(foot - v[3], -1.1, 1.1) * lerpf(0.6, 0.15, runs) + float([1.0, -1.0][i]) * v[BodyPose.KNEES + i]
	# With the leg up in front the knee points up as well, and with the foot up behind him down.
	var out := (line.x * sin(yaw) + line.z * cos(yaw)) / maxf(-line.y, 0.15)
	return _within_hip(i, line, Vector3(sin(yaw), 0.12 + clampf(out - 0.6, 0.0, 1.5) + clampf(out + 0.6, -1.5, 0.0), cos(yaw)))


## The nearest way for a knee that the hip allows.
func _within_hip(i: int, line: Vector3, out: Vector3) -> Vector3:
	var x: float = [1.0, -1.0][i]
	var one: float = _sizes[[&"thigh_L", &"thigh_R"][i]]
	var two: float = _sizes[[&"shin_L", &"shin_R"][i]]
	var pelvis: Basis = _turned[_bone["pelvis"]]
	for go in 5:
		var knee := _joint(Vector3.ZERO, line, one, two, out, 0.30)
		var thigh := knee.normalized()
		var bends := thigh - (_end - knee).normalized()
		bends -= thigh * bends.dot(thigh)
		var seen := pelvis.inverse() * thigh
		if bends.length_squared() < 0.02 or seen.y > 0.9:
			break
		var plain := pelvis * (Quaternion(Vector3.DOWN, seen) * Vector3.BACK)
		var rolls := -x * plain.signed_angle_to(bends.normalized(), thigh)
		var over := rolls - clampf(rolls, -HIP_IN, HIP_OUT)
		if absf(over) < 0.01:
			break
		out = out.rotated(line.normalized(), x * over)
	return out


func _leg(i: int, ankle: Vector3, heel: Basis, v: PackedFloat32Array, again := false) -> void:
	var goal := ankle
	var stands := heel
	var side: String = ["_L", "_R"][i]
	var thigh: int = _bone["thigh" + side]
	var shin: int = _bone["shin" + side]
	var foot: int = _bone["foot" + side]
	var hip := _at[_above[thigh]] + _turned[_above[thigh]] * _step[thigh]
	var loose := v[BodyPose.LOOSE + i]
	if loose > 0.0:
		ankle.y += _under_shoe[i]
	var line := ankle - hip
	var out := _knee_way(i, line, v)
	var one: float = _sizes[&"thigh" + side]
	var two: float = _sizes[&"shin" + side]
	var knee := _joint(hip, ankle, one, two, out, 0.30)
	# At rest the legs hang straight with the knees ahead.
	var ahead := knee - hip.lerp(ankle, clampf((knee - hip).dot(line) / maxf(line.length_squared(), 0.0001), 0, 1))
	var side_way := out if ahead.length() < 0.03 else ahead
	var rest_leg := _rest[thigh]
	_put(thigh, _frame(knee - hip, side_way) * _frame(rest_leg.y, Vector3.BACK).inverse() * rest_leg)
	var end := _end
	_put(shin, _frame(end - knee, side_way) * _frame(_rest[shin].y, Vector3.BACK).inverse() * _rest[shin])
	if loose > 0.0:
		var hangs := _turned[shin] * _rest[shin].inverse() * Basis(Vector3.RIGHT, v[[BodyPose.FOOT_L, BodyPose.FOOT_R][i] + 4])
		heel = Basis(heel.get_rotation_quaternion().slerp(hangs.get_rotation_quaternion(), minf(loose, 1.0)))
		# The toes come only so near to the shin.
		var up_shin := (knee - end).normalized()
		var near_shin := ANKLE - asin(clampf(heel.z.dot(up_shin), -1.0, 1.0))
		if near_shin < 0.0 and heel.z.cross(up_shin).length_squared() > 0.01:
			heel = Basis(heel.z.cross(up_shin).normalized(), near_shin) * heel
	if loose > 0.0:
		# However it hangs, no part of the shoe goes into the ground.
		var least := INF
		for corner: Vector3 in SHOE:
			least = minf(least, (heel * corner).y)
		var deep := _ground + 0.004 - end.y - least
		_under_shoe[i] = maxf(_under_shoe[i] + deep, 0.0)
		if deep > 0.008 and not again:
			_leg(i, goal, stands, v, true)
			return
	else:
		_under_shoe[i] = 0.0
	_put(foot, heel * _rest[foot])
	var toe: int = _bone["toe" + side]
	var lift := v[[BodyPose.FOOT_L, BodyPose.FOOT_R][i] + 4]
	var near := clampf(1.0 - v[[BodyPose.FOOT_L, BodyPose.FOOT_R][i] + 1] * 8.0, 0.0, 1.0)
	_put(toe, heel * Basis(Vector3.RIGHT, -minf(maxf(lift, 0.0), 0.9) * near) * _rest[toe])


var _end := Vector3.ZERO
var _under_shoe := PackedFloat32Array([0, 0])
## The corners of a shoe as seen from the ankle.
const SHOE := [Vector3(0.045, -0.095, 0.17), Vector3(-0.045, -0.095, 0.17), Vector3(0.034, -0.095, -0.055), Vector3(-0.034, -0.095, -0.055), Vector3(0.045, -0.050, 0.15), Vector3(-0.045, -0.050, 0.15)]


## Where the joint in the middle of a limb is. The end goes as near to `to` as the limb allows; _end tells where.
func _joint(from: Vector3, to: Vector3, one: float, two: float, out: Vector3, least: float) -> Vector3:
	var line := to - from
	var far := clampf(line.length(), maxf(absf(one - two) + 0.02, least), (one + two) * 0.997)
	var way := line.normalized()
	var aside := out - way * out.dot(way)
	aside = aside.normalized() if aside.length_squared() > 0.0001 else Vector3.UP.cross(way).normalized()
	var share := (one * one - two * two + far * far) / (2.0 * far)
	_end = from + way * far
	return from + way * share + aside * sqrt(maxf(one * one - share * share, 0.0))


func _head(high: Basis, own: Transform3D, v: PackedFloat32Array) -> void:
	var yaw := v[BodyPose.HEAD]
	var nod := v[BodyPose.HEAD + 1]
	if look > 0.001:
		var eyes := _at[_bone["chest"]] + _turned[_bone["chest"]] * _step[_bone["neck"]] + Vector3(0, 0.2, 0)
		var to := high.inverse() * (own * looks_at - eyes).normalized()
		var wanted := atan2(to.x, to.z)
		# What is behind him he can't look at.
		var sees := look * (1.0 - smoothstep(1.7, 2.3, absf(wanted)))
		yaw = lerpf(yaw, clampf(wanted, -1.25, 1.25), sees)
		nod = lerpf(nod, clampf(-asin(clampf(to.y, -1, 1)), -0.95, 0.75), sees)
	for part: Array in [["neck", 0.42], ["head", 1.0]]:
		var bone: int = _bone[part[0]]
		_put(bone, high * Basis(Vector3.UP, yaw * part[1]) * Basis(Vector3.RIGHT, nod * part[1]) * _rest[bone])


func _hands(high: Basis, own: Transform3D, size: float, v: PackedFloat32Array) -> void:
	var chest: int = _bone["chest"]
	var spine: int = _bone["spine"]
	_low = _at[_bone["pelvis"]]
	_back = _at[chest] - _low
	_waist = _at[spine].y
	_by_hips = _turned[_bone["pelvis"]]
	_by_spine = _turned[spine] * _rest[spine].inverse()
	_by_chest = _turned[chest] * _rest[chest].inverse()
	var bat := Vector3.ZERO
	var batting := bat_piece != null and bat_piece.visible
	if batting:
		bat = (high * BodyPose.read(v, BodyPose.BAT)).normalized()
	var low := Vector3.ZERO
	var both := v[BodyPose.BOTH] if batting else 0.0
	# The hand at the knob is the one towards the pitcher.
	var first := (1 if bats_left else 0) if batting else (0 if glove_side == "L" else 1)
	for i in 2:
		_rolled[i] = _rolls[i]
		_wrist_was[i] = _wrists[i]
		_aside_was[i] = _asides[i]
		_round_was[i] = _rounds[i]
	var both_off := Vector3.ZERO
	var first_target := Vector3.ZERO
	var first_hint := Vector3.ZERO
	var first_palm := Vector3.ZERO
	var first_fingers := Vector3.ZERO
	for turn in 2:
		var i := turn if first == 0 else 1 - turn
		var side: String = ["_L", "_R"][i]
		var x: float = [1.0, -1.0][i]
		var target := _at[chest] + high * ((BodyPose.read(v, [BodyPose.HAND_L, BodyPose.HAND_R][i]) - BodyPose.CHEST) * _arms)
		var palm := high * BodyPose.read(v, [BodyPose.PALM_L, BodyPose.PALM_R][i])
		var fingers := high * BodyPose.read(v, [BodyPose.FINGERS_L, BodyPose.FINGERS_R][i])
		var hint := high * BodyPose.read(v, [BodyPose.ELBOW_L, BodyPose.ELBOW_R][i])
		var shut := v[BodyPose.GRIP + i]
		var catches := not batting and glove_piece != null and glove_piece.visible and side == "_" + glove_side
		if catches and glove <= 0.001:
			_opens = 0.0
			_glove_was = 0.0
		if catches and glove > 0.001:
			var from := (own.basis * glove_from).normalized()
			var spot := own * glove_at
			# For a ball on the ground the glove lies open with its tips in the dirt: a palm straight to the ball has them under it.
			var lays := 1.0 - smoothstep(0.05, 0.22, spot.y - _ground)
			from.z = lerpf(from.z, maxf(from.z, 0.35), lays)
			from = (from + Vector3.UP * lays * (1.5 + 3.0 * v[BodyPose.LIES]) * (1.0 - absf(from.y))).normalized()
			var shoulder := _at[chest] + high * Vector3(x * 0.19, 0.20, 0)
			# Below the belt the fingers point down, above it up.
			var up := smoothstep(-0.42, -0.28, spot.y - shoulder.y) * smoothstep(0.25, 0.55, spot.y) * 2.0 - 1.0
			var aim := Vector3(x * 0.15, up, 0.25 * (1.0 - absf(up)) + 0.10)
			# Flat out after it they point where he flies, a little to the middle.
			aim = aim.lerp(Vector3(spot.x - shoulder.x, 0, spot.z - shoulder.z).normalized() + Vector3(-x * 0.2, 0, 0), smoothstep(0.8, 1.3, v[BodyPose.PELVIS + 1]))
			var f := _frame(aim - from * aim.dot(from), from)
			palm = palm.lerp(f.z, glove).normalized()
			if fingers.length_squared() < 0.01:
				# Nothing said: from where the hand points now.
				fingers = (_turned[_bone["hand" + side]] * _hand_frame[i]).y
			fingers = fingers.lerp(f.y, glove).normalized()
			target = target.lerp(spot - f.y * pocket.y - f.z * (pocket.z + 0.008) - f.x * x * pocket.x, glove)
			# A forearm only rolls so far: for the rest of the way the elbow comes round, so that the glove really opens to the ball.
			var arm := (target - shoulder).normalized()
			var flat := hint - arm * hint.dot(arm)
			var best := arm.cross(palm) * x
			if flat.length() > 0.05 and best.length() > 0.2:
				var off := flat.signed_angle_to(best, arm)
				var opened := 0.0
				if absf(off) > GLOVE_ROLLS:
					var down := high * Vector3(x * 0.3, -1.0, -0.6)
					var one := best.rotated(arm, GLOVE_ROLLS)
					var two := best.rotated(arm, -GLOVE_ROLLS)
					opened = flat.signed_angle_to(one if one.dot(down) > two.dot(down) else two, arm)
				# Only for a glove that points down, and no faster than an elbow comes round.
				opened *= glove * (1.0 - smoothstep(-0.42, -0.28, spot.y - shoulder.y))
				if _time <= 0.0:
					_opens = opened
				elif glove < _glove_was:
					# And back the way it came.
					_opens *= glove / _glove_was
				else:
					_opens = wrapf(_opens + clampf(angle_difference(_opens, opened), -ELBOW_TURNS * _time, ELBOW_TURNS * _time), -PI, PI)
				_glove_was = glove
				hint = flat.rotated(arm, _opens)
		if not batting:
			# The way out may change from one side to the other: the hand goes there, it doesn't jump.
			var push := _clear(target, (fingers.normalized() if fingers.length_squared() > 0.01 else Vector3.DOWN), catches, palm.normalized() if catches and gloved_ball else Vector3.ZERO) - target
			if _batted and _time > 0.0:
				# The bat is gone: the hands go on from where they held it.
				_pushes[i] = (_at[_bone["hand" + side]] - target).limit_length(0.6)
				_eases = 1.0
			_pushes[i] = _pushes[i].lerp(push, 1.0 - exp(-20.0 * (1.0 - _eases) * _time)) if _time > 0.0 else push
			target += _pushes[i]
			if not catches and turn == 1:
				if takes > 0.0:
					# His hand comes over the pocket, open, with the palm to the ball, and then down on it.
					var leather := _turned[_bone["hand" + ["_R", "_L"][i]]] * _hand_frame[1 - i]
					var there := smoothstep(0.0, 0.6, takes)
					palm = palm.normalized().lerp(-leather.z, there).normalized()
					var along := (leather.y * 0.8 + Vector3.UP * 0.2 - leather.x * x * 0.55)
					fingers = (fingers.normalized() if fingers.length_squared() > 0.01 else Vector3.ZERO).lerp(along, there)
					fingers = (fingers - palm * fingers.dot(palm)).normalized()
					_took = (in_glove - fingers * BallFingers.ALONG - palm * (BallFingers.OUT + 0.09 * (1.0 - smoothstep(0.45, 1.0, takes))) - target) * there
					_taken = 0.0
				elif _time > 0.0:
					_took *= exp(-11.0 * _time)
					_taken += _time
				target += _took
				if has_ball and _taken < 0.20:
					# Out of the pocket it goes the way it came in, not through the leather.
					target += (_turned[_bone["hand" + ["_R", "_L"][i]]] * _hand_frame[1 - i]).z * 0.13 * sin(PI * _taken / 0.20)
			if not catches and gloved_ball and takes < 0.6:
				# The bare hand comes near, but it isn't in the ball before he takes it.
				var off := target + _ball_from_wrist(i, palm, fingers) - in_glove
				var far := off.length()
				if far < HAND_ROOM and far > 0.005:
					target += off * (HAND_ROOM / far - 1.0) * (1.0 - smoothstep(0.0, 0.6, takes))
			if not catches and has_ball:
				target += _past_his_head(target + _ball_from_wrist(i, palm, fingers))
			if v[BodyPose.LIES] > 0.01 and not (catches and glove > 0.5):
				# He leans on the ground with his hand flat, not in it.
				var room := maxf(target.y - _ground - 0.022, 0.026)
				target.y = _ground + 0.022 + room
				var way := fingers.normalized() if fingers.length_squared() > 0.01 else (target - _at[_bone["upper_arm" + side]]).normalized()
				if way.y * 0.17 < -room:
					way.y = 0.0
					fingers = way.normalized() * sqrt(1.0 - minf(room / 0.17, 1.0) ** 2) + Vector3.DOWN * minf(room / 0.17, 1.0)
					palm = palm.lerp(Vector3.DOWN, 0.8).normalized()
		if batting:
			if turn == 0:
				target += bat_off
				first_target = target
				first_hint = hint
				first_palm = palm
				first_fingers = fingers
			else:
				# His other fist goes on the handle right above the first one, wherever that puts the wrist.
				var free := target
				var least := INF
				var best := [target, both_off]
				for go in 9:
					var fist := low + bat * v[BodyPose.CHOKE]
					target = free.lerp(fist - _grip_off, both)
					_arm(i, high, target, hint, palm, fingers, bat, both)
					var short := (fist - _fist(i)) * both
					if short.length() < least:
						least = short.length()
						best = [target, both_off]
					elif go > 3:
						break
					if least < 0.004:
						break
					_grip_off = _fist(i) - _at[_bone["hand" + side]]
					# Where this arm doesn't reach the handle, both hands come nearer to it.
					if go > 0:
						both_off -= short * (smoothstep(0.85, 1.0, both) if steady else 1.0)
						_arm(1 - i, high, first_target + both_off, first_hint, first_palm, first_fingers, bat, 1.0)
						low = _fist(1 - i)
				# Near the end of his reach the wrist may tip over on the way: he holds on as it was nearest.
				target = best[0]
				if both_off != best[1]:
					_arm(1 - i, high, first_target + (best[1] as Vector3), first_hint, first_palm, first_fingers, bat, 1.0)
					low = _fist(1 - i)
		_arm(i, high, target, hint, palm, fingers, bat, 0.0 if not batting else (1.0 if turn == 0 else both))
		if batting and steady and turn == 1 and both < 0.98 and _time > 0.0 and _palms[i].is_finite():
			# This hand comes off the handle, and no faster than a hand goes.
			var most := HAND_FAST * _time / size
			for go in 3:
				var way := _at[_bone["hand" + side]] - _palms[i]
				if way.length() <= most * 1.03:
					break
				target = (_at[_bone["hand" + side]] if go == 0 else target) - way * (1.0 - most / way.length())
				_arm(i, high, target, hint, palm, fingers, bat, both)
		if catches and glove > 0.3:
			# The wrist doesn't turn as far as asked everywhere: the arm makes up for it, so that the pocket is where the ball is.
			for go in 4:
				var turned := _turned[_bone["hand" + side]] * _hand_frame[i]
				var lies := _at[_bone["hand" + side]] + turned.y * pocket.y + turned.z * pocket.z + turned.x * x * pocket.x
				target += (own * glove_at - lies).limit_length(0.12) * smoothstep(0.3, 1.0, glove)
				_arm(i, high, target, hint, palm, fingers, bat, 0.0)
		if not batting and not catches and turn == 1 and takes > 0.5:
			# The wrist turns only so far: the arm makes up for it, so that the ball is where his fingers close.
			for go in 5:
				var turned := _turned[_bone["hand" + side]] * _hand_frame[i]
				var holds := _at[_bone["hand" + side]] + turned.y * BallFingers.ALONG + turned.z * (BallFingers.OUT + 0.09 * (1.0 - smoothstep(0.45, 1.0, takes))) - turned.x * x * BallFingers.ASIDE
				var short := (in_glove - holds).limit_length(0.12) * smoothstep(0.5, 0.8, takes)
				target += short
				_took += short
				_arm(i, high, target, hint, palm, fingers, bat, 0.0)
		if not batting:
			# No hand goes faster than a hand can: what is left of the way it makes up in the next pictures.
			var hand: int = _bone["hand" + side]
			if _time > 0.0 and _palms[i].is_finite() and quick < 1.0:
				var most := (HAND_FAST + 14.0 * quick + 5.0 * glove + 6.0 * takes) * _time / size
				for go in 3:
					var way := _at[hand] - _palms[i]
					if way.length() <= most * 1.03:
						break
					target = (_at[hand] if go == 0 else target) - way * (1.0 - most / way.length())
					_arm(i, high, target, hint, palm, fingers, bat, 0.0)
			if v[BodyPose.LIES] > 0.01 or v[BodyPose.LOOSE + i] > 0.01:
				# Neither his fingers nor his elbow go into the ground.
				for go in 3:
					var flat := _turned[hand] * _hand_frame[i]
					var deep := _ground + 0.012 + absf(flat.x.y) * 0.055 + absf(flat.z.y) * (0.050 if not catches else 0.035) - minf(flat.y.y, 0.0) * (0.18 if not catches else 0.24) - _at[hand].y
					if deep < 0.004:
						break
					target = _at[hand] + Vector3(0, deep, 0)
					_arm(i, high, target, hint, palm, fingers, bat, 0.0)
			if catches and gloved_ball:
				# A knee that comes up quicker than the hand gets away pushes the glove with the ball ahead of itself.
				for go in 3:
					var held := _turned[hand] * _hand_frame[i]
					var out := _off_his_legs(_at[hand] + held.y * pocket.y + held.z * pocket.z + held.x * x * pocket.x)
					if out.length() < 0.003:
						break
					target = _at[hand] + out
					_arm(i, high, target, hint, palm, fingers, bat, 0.0)
			_palms[i] = _at[hand]
		if batting and turn == 1:
			_grip_off = _fist(i) - _at[_bone["hand" + side]]
		var hand: int = _bone["hand" + side]
		var f := _turned[hand] * _hand_frame[i]
		if turn == 0:
			low = _fist(i) if batting else _at[hand]
		if not batting:
			if not catches and _pinch > 0.0:
				_shut[i] = -1.0
			_close(i, shut, catches)
			if not catches:
				_pinch = move_toward(_pinch, 1.0 if has_ball else smoothstep(0.0, 0.5, takes), _time * (18.0 if has_ball or takes > 0.0 else 9.0) if _time > 0.0 else 1.0)
				# They close on it only when it is between them.
				_wide = 1.0 if takes > 0.0 else move_toward(_wide, 0.0, _time * 16.0 if _time > 0.0 else 1.0)
				if _pinch > 0.0:
					_fingers.hold(_on, i, _pinch, _wide)
				if gloved_ball and _at[hand].distance_to(in_glove) < 0.36:
					# Till it is between his fingers, the ball is as solid for this hand as anything.
					for go in 7:
						if takes > 0.5 and (_at[hand] + _turned[hand] * _hand_frame[i] * Vector3(-x * BallFingers.ASIDE, BallFingers.ALONG, BallFingers.OUT)).distance_to(in_glove) < 0.008:
							break
						var out := _out_of_ball(i, hand)
						if out.length() < 0.0008:
							break
						target = _at[hand] + out
						_arm(i, high, target, hint, palm, fingers, bat, 0.0)
					_palms[i] = _at[hand]
		if catches:
			# Where the glove is, and the ball in its pocket.
			glove_piece.transform = Transform3D(Basis(f.x * x, f.y, f.z) if glove_side == "L" else Basis(f.x, f.y, f.z), _at[hand] + f.y * 0.004 + f.z * 0.004)
			in_glove = _at[hand] + f.y * pocket.y + f.z * pocket.z + f.x * x * pocket.x
		elif not batting:
			in_hand = _at[hand] + f.y * BallFingers.ALONG + f.z * BallFingers.OUT - f.x * x * BallFingers.ASIDE
	_batted = batting
	if batting:
		for i in 2:
			_palms[i] = _at[_bone["hand" + ["_L", "_R"][i]]]
	_eases = move_toward(_eases, 0.0, _time * 1.6)
	if batting:
		var fist := _fist(first)
		var above := _fist(1 - first)
		var along := above - fist
		var clear := smoothstep(0.045, 0.080, along.dot(bat))
		along = (along.normalized() * clear + bat * (1.0 - clear)).lerp(bat, 1.0 - 0.25 * both).normalized()
		bat_piece.transform = Transform3D(Build.along(along), fist - along * 0.060)
		for i in 2:
			# The fingers close on the handle where it really is. They only move again when it has moved in the hand.
			var hand: int = _bone["hand" + ["_L", "_R"][i]]
			var there := Transform3D(_turned[hand], _at[hand]).affine_inverse() * bat_piece.transform
			if i != first and both < 0.9:
				# This one is off the bat.
				_close(i, v[BodyPose.GRIP + i], false)
				continue
			if _shut[i] == GRIPS and there.origin.distance_to(_held[i].origin) < 0.003 and there.basis.y.dot(_held[i].basis.y) > 0.999:
				continue
			if _hidden[i]:
				_close(i, 0.0, false)
			_held[i] = there
			_shut[i] = GRIPS
			_grip(i, fist, along)


## The way his bare hand has to go so that none of it is in the ball in his glove.
func _out_of_ball(i: int, hand: int) -> Vector3:
	var size := global_transform.basis.get_scale().x
	var wrist := Transform3D(_turned[hand], _at[hand])
	var deepest := 0.0
	var way := Vector3.ZERO
	for finger: Dictionary in _fingers._fingers[i]:
		var from := wrist
		for part in 4:
			var to := from
			if part < 3:
				var bone: int = finger["bones"][part]
				to = from * Transform3D(Basis(_on.get_bone_pose_rotation(bone)), _on.get_bone_pose_position(bone))
			else:
				to.origin = from * Vector3(0, BseFingers.TIP, 0)
			var near := Geometry3D.get_closest_point_to_segment(in_glove, from.origin, to.origin)
			var thick := 0.017 if part == 0 else 0.0115
			var deep := BallFlight.ROUND / size + thick - near.distance_to(in_glove)
			if deep > deepest:
				deepest = deep
				way = near - in_glove
			from = to
	if deepest <= 0.0:
		return Vector3.ZERO
	# Rather off the palm of the glove than through it.
	var leather := _turned[_bone["hand" + ["_R", "_L"][i]]] * _hand_frame[1 - i]
	var out := (way.normalized() + leather.z * 0.6).normalized()
	return out * minf(deepest * 1.08 / maxf(out.dot(way.normalized()), 0.35), 0.06)


## The way out of his thighs for the ball in his glove.
func _off_his_legs(ball: Vector3) -> Vector3:
	var out := Vector3.ZERO
	for side: String in ["_L", "_R"]:
		var hip := _at[_bone["thigh" + side]]
		var line := _at[_bone["shin" + side]] - hip
		var along := clampf((ball - hip).dot(line) / line.length_squared(), 0.0, 1.0)
		var off := ball - hip - line * along
		var short := lerpf(0.105, 0.066, along) * girth + 0.040 - off.length()
		if short > 0.0 and off.length() > 0.005:
			out += off.normalized() * short
	return out


## Hands stay outside of his own hips, belly and thighs. The wrist and the middle of the hand are looked at.
func _clear(target: Vector3, fingers: Vector3, gloved: bool, ball := Vector3.ZERO) -> Vector3:
	var pelvis: int = _bone["pelvis"]
	var parts: Array = [[0.0, 0.034], [0.10, 0.052 if not gloved else 0.070]]
	if _pinch > 0.5 and not gloved:
		parts.append([BallFingers.ALONG, 0.052])
	elif ball != Vector3.ZERO:
		parts.append([pocket.y, 0.046])
	# A glove turns slower than he wants: where the ball in it really is counts too.
	var lies := in_glove - _at[_bone["hand_" + glove_side]] if ball != Vector3.ZERO and _time > 0.0 else Vector3.ZERO
	if lies != Vector3.ZERO:
		parts.append([0.0, 0.046])
	for go in 4:
		var first := target
		for k in parts.size():
			var part: Array = parts[k]
			var spot := target + (lies if k == 3 else fingers * float(part[0]) + (ball * pocket.z if ball != Vector3.ZERO and k == 2 else Vector3.ZERO))
			var size: float = part[1]
			var was := spot
			for leg in 2:
				var side: String = ["_L", "_R"][leg]
				var hip := _at[_bone["thigh" + side]]
				var line := _at[_bone["shin" + side]] - hip
				var along := clampf((spot - hip).dot(line) / line.length_squared(), 0.0, 1.0)
				var out := spot - hip - line * along
				var thick := lerpf(0.105, 0.066, along) * girth + size
				if out.length() < thick:
					spot += (out.normalized() if out.length() > 0.01 else _turned[pelvis].z) * (thick - out.length())
			spot += _out_of_him(spot, size)
			target += spot - was
		if first.distance_squared_to(target) < 0.00001:
			break
	return target


## The way out of his hips, belly and chest for a spot in them. The middle is wider than it is deep.
func _out_of_him(spot: Vector3, size: float) -> Vector3:
	# Most spots are nowhere near him.
	var off := spot - _low
	off -= _back * clampf(off.dot(_back) / _back.length_squared(), 0.0, 1.0)
	if off.length_squared() > (0.25 * girth + size + padded + belly) ** 2:
		return Vector3.ZERO
	# Seen from the part of the back it is at, so that it turns and leans with him.
	var turned := _by_hips if spot.y < _waist else _by_spine
	var in_him := (spot - _low) * turned
	var up := (spot - _low - _back) * _by_chest + _chest_up
	var high := smoothstep(0.18, 0.34, up.y)
	if high > 0.0:
		in_him = in_him.lerp(up, high)
		turned = turned.slerp(_by_chest, high)
	if in_him.y <= -0.12 or in_him.y >= 0.58:
		return Vector3.ZERO
	var wide := lerpf(0.180, 0.190, smoothstep(0.05, 0.40, in_him.y)) * girth + size
	var deep := (lerpf(0.150, 0.136, smoothstep(0.20, 0.40, in_him.y)) if in_him.z > 0.0 else 0.128) * girth + size + (padded + belly * exp(-pow((in_him.y - 0.13) / 0.15, 2.0)) if in_him.z > 0.0 else 0.0)
	# Flatter in front than an ellipse.
	var share := pow(pow(absf(in_him.x) / wide, 2.5) + pow(absf(in_him.z) / deep, 2.5), 0.4)
	if share >= 1.0 or share <= 0.05:
		return Vector3.ZERO
	var fades := smoothstep(-0.12, -0.04, in_him.y) * (1.0 - smoothstep(0.48, 0.58, in_him.y))
	var more := lerpf(1.0, 1.0 / share, fades) - 1.0
	return turned * Vector3(in_him.x * more, 0.0, in_him.z * more)


## Where the ball in his hand is from his wrist: as he is told to turn it, and as he had it turned in the last picture.
func _ball_from_wrist(i: int, palm: Vector3, fingers: Vector3) -> Vector3:
	var f := fingers.normalized() if fingers.length_squared() > 0.01 else (_turned[_bone[["hand_L", "hand_R"][i]]] * _hand_frame[i]).y
	return f * BallFingers.ALONG + palm.normalized() * BallFingers.OUT


const HAND_ROOM := 0.12 ## From a ball in the glove to where the bare hand would hold one.
const HEAD_ROOM := 0.165 ## From the middle of his head to the middle of a ball that goes past it.


## How far a ball has to go aside to pass his head.
func _past_his_head(ball: Vector3) -> Vector3:
	var head: int = _bone["head"]
	var up := (_turned[head] * _rest[head].inverse()).y
	var off := ball - _at[head] - up * 0.02
	off -= up * clampf(off.dot(up), 0.0, 0.12)
	var far := off.length()
	return off * (HEAD_ROOM / far - 1.0) if far < HEAD_ROOM and far > 0.01 else Vector3.ZERO


## The longest way out of him anywhere between an elbow and a wrist.
func _forearm_out(elbow: Vector3, wrist: Vector3) -> Vector3:
	var most := Vector3.ZERO
	for part: float in [0.0, 0.33, 0.66]:
		var out := _out_of_him(elbow.lerp(wrist, part), 0.036)
		if out.length_squared() > most.length_squared():
			most = out
	return most


## Closes a hand on the handle. The thumb moves over it instead of jumping.
func _grip(i: int, fist: Vector3, along: Vector3) -> void:
	var hand := Transform3D(_turned[_bone["hand" + ["_L", "_R"][i]]], _at[_bone["hand" + ["_L", "_R"][i]]])
	var spot := hand.affine_inverse() * fist
	var way := (hand.basis.inverse() * along).normalized()
	if grips.is_valid():
		grips.call(i, spot, way)
	else:
		HandThumbs.ready(i, spot, way)
	_fingers.grip(_on, i, fist, along, HANDLE)
	var share := 1.0 - exp(-22.0 * _time) if _time > 0.0 and not _thumb[i].is_empty() else 1.0
	var now: Array = []
	for part in 3:
		var bone: int = _bone["thumb_%d%s" % [part + 1, ["_L", "_R"][i]]]
		var turn := _on.get_bone_pose_rotation(bone)
		if share < 1.0:
			turn = (_thumb[i][part] as Quaternion).slerp(turn, share)
			_on.set_bone_pose_rotation(bone, turn)
		now.append(turn)
	_thumb[i] = now


## Where a stick goes through a closed hand.
func _fist(i: int) -> Vector3:
	var hand: int = _bone["hand" + ("_L" if i == 0 else "_R")]
	var f := _turned[hand] * _hand_frame[i]
	return _at[hand] + f.y * 0.090 + f.z * 0.036


var _grip_off := Vector3.ZERO
var _palms: Array[Vector3] = [Vector3.INF, Vector3.INF] ## Where his hands were, when they are free.
var quick := 0.0 ## 1 in a throw: his hands go as fast as the throw needs.
var whips := true ## The arm comes through: now nothing holds his hand back.
var steady := false ## Nothing but standing or walking with the bat.
var _rounds: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO] ## Which way his elbows point off the line from shoulder to hand.
var _round_was: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
const ELBOW_SWINGS := 9.0
const WRIST_SIDE := 0.46 ## How far a wrist goes to the side, with a bat in it.
const HAND_FAST := 5.6
const ELBOW_TURNS := 14.0
const GLOVE_ROLLS := 1.15 ## How far his forearm rolls to open the glove before the elbow helps.
const HAND_TURNS := 13.0 ## Radians a second a free hand turns on its forearm.
var _ground := 0.0 ## How high the ground is under him.


func _arm(i: int, high: Basis, target: Vector3, hint: Vector3, palm: Vector3, fingers: Vector3, bat: Vector3, holds: float) -> void:
	var side: String = ["_L", "_R"][i]
	var x: float = [1.0, -1.0][i]
	var clavicle: int = _bone["clavicle" + side]
	var upper: int = _bone["upper_arm" + side]
	var lower: int = _bone["forearm" + side]
	var twist: int = _bone["twist" + side]
	var hand: int = _bone["hand" + side]
	# The shoulder itself goes up and forward with a far reach.
	var chest: int = _above[clavicle]
	var from_chest := high.inverse() * (target - _at[chest])
	var lift := clampf((from_chest.y - 0.28) / 0.45, 0.0, 1.0) * 0.42
	var ahead := clampf((from_chest.z - 0.30) / 0.35, 0.0, 1.0) * 0.30 - clampf((-from_chest.z - 0.05) / 0.3, 0.0, 1.0) * 0.18
	_put(clavicle, high * Basis(Vector3.BACK, x * lift) * Basis(Vector3.UP, -x * ahead) * _rest[clavicle])
	var shoulder := _at[clavicle] + _turned[clavicle] * _step[upper]
	var one: float = _sizes[&"upper_arm" + side]
	var two: float = _sizes[&"forearm" + side]
	# Where the hint says little, the elbow stays on the side where it was.
	var to_hand := (target - shoulder).normalized()
	var aside := hint.normalized() - to_hand * hint.normalized().dot(to_hand)
	if _aside_was[i] != Vector3.ZERO and _time > 0.0:
		var was := high * _aside_was[i]
		aside += (was - to_hand * was.dot(to_hand)) * 0.22
	aside = aside.normalized()
	_asides[i] = high.inverse() * aside
	var elbow := _joint(shoulder, target, one, two, aside, 0.24)
	for go in 4 if holds > 0.0 else 3:
		# The forearm goes round his belly, not through it: the elbow swings out, and a free hand comes along.
		var out := _forearm_out(elbow, _end)
		if out.length() < 0.002:
			break
		if go > 0 and holds <= 0.0:
			target += out
			to_hand = (target - shoulder).normalized()
		elif holds > 0.0 and i == int(bats_left):
			# The bottom hand on a bat comes off his chest, and the bat and the other hand go with it. An elbow pushed up instead
			# would turn his upper arm further than it goes.
			target += out * 1.15
			to_hand = (target - shoulder).normalized()
			elbow = _joint(shoulder, target, one, two, aside, 0.24)
			continue
		var wide := elbow + out * 1.4 - shoulder
		wide -= to_hand * wide.dot(to_hand)
		if wide.length() > 0.01:
			aside = wide.normalized()
		elbow = _joint(shoulder, target, one, two, aside, 0.24)
	for go in 2:
		# No upper arm goes far behind the chest: the elbow comes round to the front instead.
		var from_side := high.inverse() * (elbow - shoulder)
		var back := atan2(-from_side.z, maxf(from_side.x * x, 0.02))
		if from_side.y > one * 0.8 or back < ARM_BACK or -from_side.z < one * 0.55:
			break
		var flat := Vector2(from_side.x, from_side.z).length()
		var most := maxf(flat * sin(ARM_BACK), one * 0.55)
		var better := Vector3(x * sqrt(maxf(flat * flat - most * most, 0.0)), from_side.y, -most)
		aside = high * better - to_hand * (high * better).dot(to_hand)
		elbow = _joint(shoulder, target, one, two, aside, 0.24)
	for go in 4:
		# An upper arm rolls only so far in the shoulder: the elbow goes round instead.
		var fold := (elbow - shoulder).cross(_end - elbow)
		if fold.length_squared() < 0.0004:
			break
		var way := (high.inverse() * (elbow - shoulder)).normalized()
		var rolls := BseArm.roll_of(way, high.inverse() * fold.normalized(), x)
		var over := rolls - clampf(rolls, -ARM_ROLLS, ARM_ROLLS)
		if absf(over) < 0.01:
			break
		aside = aside.rotated(to_hand, -x * over)
		elbow = _joint(shoulder, target, one, two, aside, 0.24)
	if elbow.y < _ground + 0.045 and _now[BodyPose.LIES] > 0.01:
		# Lying down he props himself on the elbow, not in the ground.
		for go in 4:
			aside = (aside + Vector3.UP * 0.5).normalized()
			aside = (aside - to_hand * aside.dot(to_hand)).normalized()
			elbow = _joint(shoulder, target, one, two, aside, 0.24)
			if elbow.y >= _ground + 0.045:
				break
	var round := elbow - shoulder
	round = (round - to_hand * round.dot(to_hand)).normalized()
	if steady and _time > 0.0 and _round_was[i] != Vector3.ZERO:
		# Nothing hurries him: the elbow swings round, it doesn't flip to the other side.
		var was := high * _round_was[i]
		was = (was - to_hand * was.dot(to_hand)).normalized()
		var off := was.signed_angle_to(round, to_hand)
		if absf(off) > ELBOW_SWINGS * _time:
			round = was.rotated(to_hand, clampf(off, -ELBOW_SWINGS * _time, ELBOW_SWINGS * _time))
			elbow = _joint(shoulder, target, one, two, round, 0.24)
	_rounds[i] = high.inverse() * round
	var end := _end
	var line := end - shoulder
	var out := elbow - shoulder - line * ((elbow - shoulder).dot(line) / maxf(line.length_squared(), 0.0001))
	if out.length() < 0.02:
		out = hint
	# At rest the elbow points back.
	var ru := _rest[upper]
	_put(upper, _frame(elbow - shoulder, out) * _frame(ru.y, Vector3.FORWARD).inverse() * ru)
	var rl := _rest[lower]
	var fore := _frame(end - elbow, out) * _frame(rl.y, Vector3.FORWARD).inverse() * rl
	_put(lower, fore)
	var y := fore.y
	fingers += y * (1.0 - smoothstep(0.35, 0.95, fingers.length()))
	if holds > 0.0:
		# The handle lies across the fingers, thumbs towards the barrel, and the wrist stays as straight as it can.
		var straight := y - bat * y.dot(bat)
		# A wrist hardly goes to the side: past that the handle runs slantwise through the hand.
		var leans := atan2(y.dot(bat), straight.length())
		var slant := clampf(clampf(0.29, leans - WRIST_SIDE, leans + WRIST_SIDE), -0.45, 0.85)
		var fy := (straight.normalized() * cos(slant) + bat * sin(slant)).normalized() if straight.length() > 0.05 else palm
		var thumb := -x * (bat - fy * bat.dot(fy)).normalized()
		fingers = fingers.normalized().lerp(fy, holds)
		palm = palm.lerp(thumb.cross(fy), holds)
	var wanted := _frame(fingers, palm) * _hand_frame[i].inverse()
	# As far as a wrist goes: first how it bends, then how the forearm rolls.
	var resting := fore * (rl.inverse() * _rest[hand])
	var bend := (resting.inverse() * wanted).get_rotation_quaternion().normalized()
	var axis := (resting.inverse() * y).normalized()
	var part := Vector3(bend.x, bend.y, bend.z)
	var along := axis * part.dot(axis)
	var turns := 2.0 * atan2(part.dot(axis), bend.w)
	var bent := bend * Quaternion(axis, turns).inverse()
	bent = _within(bent, WRIST)
	# He goes on rolling the same way rather than all the way round, and no faster than a forearm can.
	if _time > 0.0:
		turns = float(_rolled[i]) + angle_difference(_rolled[i], turns)
		if absf(turns) > PI + 0.6:
			turns -= signf(turns) * TAU
		turns = move_toward(_rolled[i], turns, (60.0 if holds > 0.98 or quick > 0.5 and (whips or _taken <= 0.03) else 24.0 + 20.0 * glove) * _time)
	else:
		turns = wrapf(turns, -PI, PI)
	_rolls[i] = turns
	var roll := Quaternion(axis, clampf(turns, -WRIST_TURN, WRIST_TURN))
	# To the side it goes less far than to and fro.
	var sides: Vector3 = roll * _hand_frame[i].z
	var most_side := lerpf(WRIST_SIDE, 0.80, holds)
	var lean := 2.0 * atan2(Vector3(bent.x, bent.y, bent.z).dot(sides), bent.w)
	if absf(lean) > most_side:
		bent = bent * Quaternion(sides, clampf(lean, -most_side, most_side) - lean)
	# The bone in the forearm takes most of the roll, so that the skin doesn't wring.
	var world_roll := Quaternion(resting * Basis(roll) * resting.inverse())
	var half := Quaternion.IDENTITY.slerp(world_roll, 0.65)
	_put(twist, Basis(half) * fore * (rl.inverse() * _rest[twist]))
	var held := bent * roll
	if _time > 0.0 and holds < 0.98 and (quick < 0.5 or not whips and _taken > 0.03) and _wrist_was[i] != Quaternion.IDENTITY:
		# A hand has weight: it takes a moment to turn, in a glove a little less because he sees the ball coming.
		var gap := (_wrist_was[i] as Quaternion).angle_to(held)
		var most := lerpf(HAND_TURNS, 40.0, glove if side == "_" + glove_side else 0.0)
		# Coming off the bat or on his way to throw it is quicker.
		most = maxf(most, maxf(lerpf(HAND_TURNS, 50.0, smoothstep(0.6, 0.98, holds)), 22.0 if quick >= 0.5 else 0.0)) * _time
		if gap > most:
			held = (_wrist_was[i] as Quaternion).slerp(held, most / gap)
	_wrists[i] = held
	_put(hand, resting * Basis(held))


static func _within(q: Quaternion, most: float) -> Quaternion:
	if q.w < 0.0:
		q = -q
	var angle := q.get_angle()
	return Quaternion(q.get_axis(), most) if angle > most else q


func _close(i: int, shut: float, inside: bool) -> void:
	if inside != _hidden[i]:
		_hidden[i] = inside
		_shut[i] = -1.0
		for finger: String in FINGERS + ["thumb"]:
			# These fingers are inside the leather.
			_on.set_bone_pose_scale(_bone["%s_1%s" % [finger, ["_L", "_R"][i]]], Vector3.ONE * (0.05 if inside else 1.0))
	if inside or absf(shut - _shut[i]) < 0.02:
		return
	_shut[i] = shut
	for row: Array in _curls[i]:
		_on.set_bone_pose_rotation(row[0], row[1] * Quaternion(row[2], shut * row[3]))
