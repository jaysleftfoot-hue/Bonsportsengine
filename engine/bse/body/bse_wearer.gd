class_name BseWearer
extends RefCounted
## Lays the shared player model over a body of the physics (BseAthlete): the physics says where everything is, and the model follows it.
## It only draws. Nothing here goes back into the physics, so a game comes out the same with and without a picture.
##
## Every bone's turn is worked out from how it was modelled, straight from the 15 points, without asking the skeleton where it is.

const LIMBS := [["upper_arm", "forearm", "hand"], ["thigh", "shin", "foot"]]
const SIDES: Array[String] = ["_L", "_R"]
## The physics has its hand in the middle of the hand. The wrist is this far down the line from the elbow.
const WRIST := 0.803
## How far a foot bends up towards the shin, in radians. Beyond that the heel comes off the ground.
const HEEL := 0.44
## How far a neck turns, and how fast eyes and head go after something, per second.
const LOOKS := 1.15
const LOOKS_UP := 0.75
const FOLLOWS := 7.0
const FINGERS: Array[String] = ["index", "middle", "ring", "pinky"]

var skeleton: Skeleton3D
## What he looks at in the world, INF for straight ahead.
var eyes := Vector3.INF
## How close his head is to somebody else's, 0 to 1. At 1 it is drawn exactly where the physics has it: on his feet he carries it a little
## higher and further ahead than that, and two such heads would go into each other.
var beside := 0.0
## From this distance between the middles of two heads on, in metres, and up to this one.
const HEADS_NEAR := Vector2(0.62, 0.36)
## How far the fingers are shut, left and right: 0 is flat and 1 a fist.
var shut: Array[float] = [0.35, 0.35]
## Which way the palms go, in the world, or ZERO for as they hang from the arms.
var palms: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
## A spot in the world that a palm lies on, or INF. With `palms` and `tips`: the arm then goes where the skin of the hand touches it.
var spots: Array[Vector3] = [Vector3.INF, Vector3.INF]
## For a hand that holds something round: tells how far a point of the world is outside of it, in metres. Every finger then bends until it
## lies on it. An empty Callable for a hand that is just `shut`.
var holds: Array[Callable] = [Callable(), Callable()]
## Whether the forearm lies round what that hand holds, and how far its elbow is swung for it, in radians.
var rounds: Array[bool] = [false, false]
## Something in the way of an arm that doesn't hold it, told like `holds`: the elbow swings aside for it. An empty Callable for nothing.
var shuns: Array[Callable] = [Callable(), Callable()]
var _swing: Array[float] = [0.0, 0.0]
## From the middle of a forearm to its skin, at the elbow and at the wrist, in metres; how far an elbow swings at most, and how fast.
const FOREARM := Vector2(0.034, 0.018)
const SWINGS := 0.9
const SWINGS_BY := 12.0
## From the middle of a finger to the skin under it.
const FINGER := 0.010
## A thumb is thicker.
const THUMB := 0.0125
## Where a wrist is from the spot its palm lies on.
var _rests: Array[Vector3] = [Vector3.INF, Vector3.INF]
var _held: Array[Basis] = [Basis.IDENTITY, Basis.IDENTITY]
## From the wrist to where a hand touches what it holds, and from the bone to the skin there.
const TOUCHES := 0.080
const SKIN := 0.018
## Where fingers point when a palm has a way to go.
var tips: Array[Vector3] = [Vector3.UP, Vector3.UP]

## How far the toes of each foot hang in the air, in radians from how he stands, or INF for loosely.
var hangs: Array[float] = [INF, INF]
## How a hand hangs by itself, told by its arm: x towards his middle round the hinge of the elbow, y along the forearm. Runners, men who
## back up and men who shuffle all do it alike (the average of 100STYLE, see clips/ways.recipe.json): the palm looks at the body.
const HANGS_PALM := Vector3(-0.90, 0.20, 0.38)
const HANGS_TIPS := Vector3(0.14, 0.97, -0.20)
## What a wrist can do from there, in radians: bend forwards and back, bend to the side, and how far the forearm rolls.
const WRIST_BENDS := 1.15
const WRIST_ASIDE := 0.45
const ROLLS := 1.40
## How fast a hand gets where it should, as a share a second and at most in radians a second: one that hangs, and one that holds something.
const HAND_FOLLOWS: Array[float] = [14.0, 34.0]
const HAND_FASTEST: Array[float] = [11.0, 24.0]
## How fast an elbow goes round the line from the shoulder to the hand, in radians a second.
const ELBOW_FASTEST := 12.0
## Left and right: how far the wrist is bent and the forearm rolled now, how much the palm lies on something, and where the elbow points.
var _wrist: Array[Vector3] = [Vector3.INF, Vector3.INF]
var _lies: Array[float] = [0.0, 0.0]
var _pole: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]

var _bone := {}
var _off := {}
var _before := {}
var _after := {}
var _was := {}
var _scale := 1.0
var _look := Vector2.ZERO
var _shut_now: Array[float] = [-1.0, -1.0]
var _palm: Array[Basis] = [Basis.IDENTITY, Basis.IDENTITY]
var _curl := {}
## Round these a thumb swings in front of the palm and away from the fingers, and how far finger by finger stands from the middle one.
var _opposes: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _spreads: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _fans := {}
## Left and right: how far the thumb is swung in front, away, and how far its two last joints are bent.
var _thumb: Array = [[0.0, 0.0, 0.0, 0.0], [0.0, 0.0, 0.0, 0.0]]
## How far a thumb goes: in front of the palm and away from the fingers from how it hangs, and its two last joints, in radians.
const OPPOSES := 0.95
const SPREADS := 0.45
const THUMB_BENDS: Array[float] = [0.80, 1.05]


## `scale` is how much bigger the model is drawn than its bones are.
func _init(on: Skeleton3D, scale := 1.0) -> void:
	skeleton = on
	_scale = scale
	for i in on.get_bone_count():
		var name := on.get_bone_name(i)
		var own := on.get_bone_global_rest(i)
		var above := on.get_bone_parent(i)
		var over := on.get_bone_global_rest(above) if above >= 0 else Transform3D.IDENTITY
		_bone[name] = i
		_off[name] = own.origin - over.origin
		_before[name] = over.basis.get_rotation_quaternion().inverse()
		_after[name] = own.basis.get_rotation_quaternion()
	for kind in 2:
		for i in 2:
			var names: Array = LIMBS[kind]
			var one: Vector3 = _off[names[1] + SIDES[i]]
			var two := _joined(names[1], names[2], i)
			var line := (one + two).normalized()
			var out := one - line * one.dot(line) if kind == 0 else Vector3.BACK
			var hinge := out.slide(line).normalized().cross(line).normalized()
			_was[names[0] + SIDES[i]] = [BseLimb.frame(one.normalized(), hinge).inverse(), BseLimb.frame(two.normalized(), hinge).inverse(), one.length(), two.length(), one.normalized(), two.normalized()]
	for i in 2:
		var hand := on.get_bone_global_rest(_bone["hand" + SIDES[i]]).origin
		var ahead := (on.get_bone_global_rest(_bone["middle_1" + SIDES[i]]).origin - hand).normalized()
		var index := on.get_bone_global_rest(_bone["index_1" + SIDES[i]]).origin - hand
		var pinky := on.get_bone_global_rest(_bone["pinky_1" + SIDES[i]]).origin - hand
		var palm := (pinky.cross(index) if i == 0 else index.cross(pinky)).slide(ahead).normalized()
		_palm[i] = Basis(ahead.cross(palm), ahead, palm).inverse()
		for finger in FINGERS:
			for part in 3:
				var name := "%s_%d%s" % [finger, part + 1, SIDES[i]]
				var along := on.get_bone_global_rest(_bone[name]).basis.y.normalized()
				_curl[name] = along.cross(palm).normalized()
				if part == 0:
					var flat := along.slide(palm)
					_fans[finger + SIDES[i]] = flat.signed_angle_to(ahead, palm)
		var aside := (index - pinky).slide(ahead).slide(palm).normalized()
		_opposes[i] = aside.cross(palm).normalized()
		_spreads[i] = ahead.cross(aside).normalized()
		for part in 2:
			var name := "thumb_%d%s" % [part + 2, SIDES[i]]
			var along := on.get_bone_global_rest(_bone[name]).basis.y.normalized()
			_curl[name] = along.cross((palm * 0.8 - aside * 0.6).slide(along).normalized()).normalized()


## From the middle joint of a limb to its end, over the bones between.
func _joined(from: String, to: String, side: int) -> Vector3:
	return skeleton.get_bone_global_rest(_bone[to + SIDES[side]]).origin - skeleton.get_bone_global_rest(_bone[from + SIDES[side]]).origin


## Turns a bone. Both turns are from how the model was made.
func _turn(name: String, own: Basis, above: Basis) -> void:
	skeleton.set_bone_pose_rotation(_bone[name], (_before[name] as Quaternion) * (above.transposed() * own).get_rotation_quaternion() * (_after[name] as Quaternion))


## The picture cuts to another moment: nothing of how his arms, hands and eyes were on their way before counts any more.
func afresh() -> void:
	for i in 2:
		_wrist[i] = Vector3.INF
		_rests[i] = Vector3.INF
		_pole[i] = Vector3.ZERO
		_draws[i] = Vector3.ZERO
		_lies[i] = 0.0
		_swing[i] = 0.0
		_back[i] = 0.0
		_shut_now[i] = -1.0
	_look = Vector2.ZERO
	_gives = Vector3.ZERO
	_trunk_was = Basis.IDENTITY
	_exact = 0.0


## Puts a bone somewhere else than it was made: `to` is the way there from the bone above, which is turned like `above`.
func _shift(name: String, above: Basis, to: Vector3) -> void:
	skeleton.set_bone_pose_position(_bone[name], (_before[name] as Quaternion) * (above.transposed() * to))


## For everybody at once: who has his head next to another one. `heads` are where they are, in the same order.
static func beside_others(all: Array[BseWearer], heads: PackedVector3Array) -> void:
	for i in all.size():
		var near := INF
		for k in all.size():
			if k != i:
				near = minf(near, heads[i].distance_squared_to(heads[k]))
		all[i].beside = smoothstep(HEADS_NEAR.x, HEADS_NEAR.y, sqrt(near))


## The middle of a head from the top of its neck, in metres, and how long it takes until somebody who falls is drawn exactly where he is.
const MIDDLE_OF_HEAD := Vector3(0, 0.108, 0.004)
const EXACT_IN := 0.15
var _exact := 0.0
var _head_off := false
## The least a neck shows, in metres from its foot to the head.
const NECK_LEFT := 0.075
## How near the middle of his head one of his own forearms may come before the head is drawn exactly where it is, from and to, in metres.
const ARM_NEAR := Vector2(0.34, 0.24)


## A shoulder comes up and forward with the arm.
static func _collar(breast: Basis, reach: Vector3, way: float) -> Basis:
	return breast * Basis(Vector3.BACK, way * clampf(reach.y + 0.35, 0.0, 1.0) * 0.24) * Basis(Vector3.UP, -way * clampf(reach.z, -0.4, 1.0) * 0.16)


## How far the back of a falling man rounds or arches, turns and leans to the side, at most, in radians between hips and breast.
const BACK_GIVES := Vector3(0.75, 0.60, 0.40)
## How much of the turn of his trunk his shoulders are late with, in seconds: whoever is hit in the hips folds over the shoulder.
const SHOULDERS_LATE := 0.07
var _gives := Vector3.ZERO
var _trunk_was := Basis.IDENTITY

## The back of somebody who falls is no board either: legs drawn up round it, legs behind him arch it, shoulders and hips that lie across
## each other twist it, and his shoulders come after his hips. In radians round his side, his length and his front.
func _back_gives(p: PackedVector3Array, trunk: Basis, limp: bool, delta: float) -> Vector3:
	var to := Vector3.ZERO
	if limp:
		var legs := Vector3.ZERO
		for i in 2:
			legs += (p[11 + i] - p[9 + i]).normalized()
		legs = trunk.transposed() * legs
		to.x = atan2(legs.z, maxf(-legs.y, 0.2)) * 0.45
		var across := trunk.transposed() * (p[3] - p[4])
		var below := trunk.transposed() * (p[9] - p[10])
		to.y = wrapf(atan2(-across.z, across.x) - atan2(-below.z, below.x), -PI, PI)
		to.z = wrapf(atan2(across.y, across.x) - atan2(below.y, below.x), -PI, PI)
		if delta > 0.0 and _trunk_was != Basis.IDENTITY:
			var turned := (_trunk_was.transposed() * trunk).get_rotation_quaternion()
			to -= turned.get_axis().normalized() * wrapf(turned.get_angle(), -PI, PI) / delta * SHOULDERS_LATE if absf(turned.get_angle()) > 0.0001 else Vector3.ZERO
		to = to.clamp(-BACK_GIVES, BACK_GIVES)
	_trunk_was = trunk if limp else Basis.IDENTITY
	_gives = _gives.lerp(to, 1.0 - exp(-delta * 14.0))
	if _gives.length_squared() < 0.000001:
		_gives = Vector3.ZERO
	return _gives


## `p` are the body's points now, in the space of the skeleton's parent, and `limp` whether nobody is at home in it.
func lay(p: PackedVector3Array, limp: bool, delta: float) -> void:
	var small := 1.0 / _scale
	var hips := (p[9] + p[10]) * 0.5
	var chest := (p[3] + p[4]) * 0.5
	var side := ((p[3] - p[4]) + (p[9] - p[10])).normalized()
	var up := (chest - hips).slide(side).normalized()
	var trunk := Basis(side, up, side.cross(up))
	# A back is no board: hips stay a little behind the lean and turn with the legs, shoulders the other way.
	var leans := atan2(Vector3(trunk.y.x, 0, trunk.y.z).dot(Vector3(trunk.z.x, 0, trunk.z.z).normalized()), maxf(trunk.y.y, 0.05)) if not limp else 0.0
	var stride := clampf((p[13] - p[14]).dot(trunk.z) * 0.22, -0.16, 0.16) if not limp else 0.0
	var bends := clampf(leans, -0.4, 1.0) * 0.16
	# Far over, more and more of it comes from the small of the back: a hip only folds so far before the thigh meets the belly.
	var deep := 0.0
	if not limp:
		var folds := 0.0
		for i in 2:
			folds += clampf(trunk.y.angle_to(p[11 + i] - p[9 + i]), 0.0, PI) * 0.5
		deep = clampf((PI - folds - FOLDS) * 0.75, 0.0, SMALL_OF_BACK)
	var pelvis := trunk * Basis(Vector3.UP, -stride) * Basis(Vector3.RIGHT, -bends - deep)
	var spine := trunk * Basis(Vector3.UP, -stride * 0.2)
	var breast := trunk * Basis(Vector3.UP, stride * 0.5) * Basis(Vector3.RIGHT, bends + deep * 0.35)
	var gives := _back_gives(p, trunk, limp, delta)
	if gives != Vector3.ZERO:
		pelvis = pelvis * Basis.from_euler(gives * -0.5)
		breast = breast * Basis.from_euler(gives * 0.5)
	var root := hips * small - pelvis * (((_off["thigh_L"] as Vector3) + (_off["thigh_R"] as Vector3)) * 0.5)
	skeleton.set_bone_pose_position(_bone["pelvis"], root)
	_turn("pelvis", pelvis, Basis.IDENTITY)
	_turn("spine", spine, pelvis)
	_turn("chest", breast, spine)
	var at_chest := root + pelvis * (_off["spine"] as Vector3) + spine * (_off["chest"] as Vector3)
	# What others lie on and run into is where the physics has it. His shoulders and his head are drawn exactly there once he falls.
	var was_exact := _exact
	_exact = move_toward(_exact, float(limp), delta / EXACT_IN) if delta > 0.0 else float(limp)
	if _exact > 0.0 or was_exact > 0.0:
		var miss := Vector3.ZERO
		for i in 2:
			var way := 1.0 - 2.0 * i
			var reach := breast.transposed() * (p[5 + i] - p[3 + i]).normalized()
			miss += (p[3 + i] * small - at_chest - breast * (_off["clavicle" + SIDES[i]] as Vector3) - _collar(breast, reach, way) * (_off["upper_arm" + SIDES[i]] as Vector3)) * 0.5
		miss *= _exact
		at_chest += miss
		_shift("spine", pelvis, pelvis * (_off["spine"] as Vector3) + miss * 0.5)
		_shift("chest", spine, spine * (_off["chest"] as Vector3) + miss * 0.5)
	_head(p, trunk, breast, limp, delta, at_chest, small)
	for i in 2:
		_arm(i, p, at_chest, breast, small, delta)
		_leg(i, p, root, pelvis, small, limp)
		if holds[i].is_valid():
			_wraps(i)
			_thumb_wraps(i, delta)
			_keeps_out(i)
			# What he holds lies in his hand: never air between them.
			for round in 4:
				if not _closes_up(i, small):
					break
				_arm(i, p, at_chest, breast, small, 0.00001)
				_wraps(i)
				_lay_thumb(i)
			_draws[i] = Vector3.ZERO
		elif _thumb[i] != [0.0, 0.0, 0.0, 0.0]:
			for k in 4:
				_thumb[i][k] = move_toward(_thumb[i][k], 0.0, 6.0 * delta)
			_lay_thumb(i)
		if holds[i].is_valid():
			pass
		elif absf(shut[i] - _shut_now[i]) > 0.02:
			_fingers(i, delta)


## How far a hip folds before the back helps, and how much the back can do, in radians.
const FOLDS := 0.75
const SMALL_OF_BACK := 0.80


func _head(p: PackedVector3Array, trunk: Basis, breast: Basis, limp: bool, delta: float, at_chest: Vector3, small: float) -> void:
	var was := trunk * Vector3(0, 0.984, -0.176)
	var now := (p[2] - p[1]).normalized()
	var bent := Basis(Quaternion(was, now)) if was.dot(now) > -0.99 else Basis.IDENTITY
	var goal := Vector2.ZERO
	if not limp:
		# Eyes stay level while the body leans, and go to what matters.
		var to := (eyes - p[2]) if eyes.is_finite() else Vector3(trunk.z.x, 0, trunk.z.z)
		var own := (bent * trunk).transposed() * to.normalized()
		goal = Vector2(clampf(atan2(own.x, own.z), -LOOKS, LOOKS), clampf(-asin(clampf(own.y, -1.0, 1.0)), -LOOKS_UP, LOOKS_UP))
	_look = _look.lerp(goal, 1.0 - exp(-FOLLOWS * delta))
	var neck := bent.slerp(Basis.IDENTITY, 0.5) * breast * Basis(Vector3.UP, _look.x * 0.4) * Basis(Vector3.RIGHT, _look.y * 0.4)
	var head := bent * trunk * Basis(Vector3.UP, _look.x) * Basis(Vector3.RIGHT, _look.y)
	var arm := minf(p[2].distance_to(Geometry3D.get_closest_point_to_segment(p[2], p[5], p[7])), p[2].distance_to(Geometry3D.get_closest_point_to_segment(p[2], p[6], p[8])))
	var exact := maxf(maxf(_exact, beside), smoothstep(ARM_NEAR.x, ARM_NEAR.y, arm))
	if exact <= 0.0 and _head_off:
		_shift("head", Basis.IDENTITY, _off["head"])
	_head_off = exact > 0.0
	if exact > 0.0:
		# The neck goes from the chest to where his head is.
		var long: Vector3 = _off["head"]
		var to := p[2] * small - head * MIDDLE_OF_HEAD - at_chest - breast * (_off["neck"] as Vector3)
		var from := neck * long
		to = from.lerp(to, exact)
		# On his feet he keeps a neck: the chin doesn't sink into the collar.
		var short := NECK_LEFT * (1.0 - _exact) - to.dot(breast.y)
		if short > 0.0:
			to += breast.y * short
		if to.length() > 0.02 and from.normalized().dot(to.normalized()) > -0.9:
			neck = Basis(Quaternion(from.normalized(), to.normalized())) * neck
		_shift("head", neck, to)
	_turn("neck", neck, breast)
	_turn("head", head, neck)


func _arm(i: int, p: PackedVector3Array, at_chest: Vector3, breast: Basis, small: float, delta: float) -> void:
	var s := SIDES[i]
	var was: Array = _was["upper_arm" + s]
	var elbow := p[5 + i] * small
	var hand := p[7 + i] * small
	var reach := breast.transposed() * (elbow - p[3 + i] * small).normalized()
	var way := 1.0 - 2.0 * i
	var collar := _collar(breast, reach, way)
	var at := at_chest + breast * (_off["clavicle" + s] as Vector3) + collar * (_off["upper_arm" + s] as Vector3)
	var wrist := elbow.lerp(hand, WRIST)
	var fingers := Vector3.ZERO
	var over := Vector3.ZERO
	var lies := 0.0
	if spots[i].is_finite() and palms[i] != Vector3.ZERO:
		# The palm lies flat on what it holds, and the fingers never point into it. The wrist only bends so far, and that depends on
		# where the wrist is: two rounds are enough.
		over = palms[i].normalized()
		var wants := tips[i].slide(over).normalized()
		var on := wrist
		for round in 2:
			var from := (on - elbow).normalized()
			var plain := from.slide(over)
			plain = plain.normalized() if plain.length() > 0.05 else wants
			var bend := from.angle_to(wants)
			fingers = plain.slerp(wants, clampf(1.15 / maxf(bend, 0.01), 0.0, 1.0)).normalized() if plain.angle_to(wants) < 3.0 else plain
			on = spots[i] * small - fingers * TOUCHES - over * (SKIN + _back[i])
		if delta > 0.0 and holds[i].is_valid() and _wrist[i].is_finite():
			# A wrist doesn't always get there. The palm is on it all the same, however the hand is turned.
			var real := (_held[i] * _palm[i].transposed()).orthonormalized()
			var misses := smoothstep(0.15, 0.50, maxf(real.y.angle_to(fingers), real.z.angle_to(over)))
			on = on.lerp(spots[i] * small - real.y * TOUCHES - real.z * (SKIN + _back[i]), misses)
			# Half of the way at a time, or hand and arm chase each other to and fro.
			var rests := on - spots[i] * small
			if _rests[i].is_finite():
				rests = _rests[i].lerp(rests, 0.45)
			_rests[i] = rests
			on = spots[i] * small + rests
		lies = 1.0 - smoothstep(0.20, 0.34, wrist.distance_to(on))
		_lies[i] = move_toward(_lies[i], lies, (20.0 if holds[i].is_valid() else 9.0) * delta) if delta > 0.0 else lies
		lies = _lies[i]
		wrist = wrist.lerp(on, lies) + _draws[i]
	else:
		_lies[i] = 0.0
		_back[i] = 0.0
		_rests[i] = Vector3.INF
	var gap := wrist - at
	var far := clampf(gap.length(), 0.05, (was[2] + was[3]) * 0.999)
	var line := gap.normalized()
	var out := (elbow - at).slide(line)
	# A nearly straight arm doesn't tell which way its elbow points: then it stays where it was.
	var sure := smoothstep(0.02, 0.07, out.length())
	var pole := breast * _pole[i] if _pole[i] != Vector3.ZERO else -breast.z
	pole = pole.slide(line).normalized()
	out = pole.slerp(out.normalized(), sure * (1.0 - exp(-30.0 * delta)) if _pole[i] != Vector3.ZERO and delta > 0.0 else sure) if out.length_squared() > 0.000001 and pole.dot(out.normalized()) > -0.995 else pole if sure < 0.5 else out
	out = out.slide(line).normalized()
	if _pole[i] != Vector3.ZERO and delta > 0.0:
		var swung := pole.angle_to(out)
		var most := ELBOW_FASTEST * delta
		if swung > most and swung < 3.1:
			out = pole.slerp(out, most / swung).slide(line).normalized()
	_pole[i] = breast.transposed() * out
	var swing := _lies_round(i, at, line, far, was[2], was[3], out, holds[i]) if rounds[i] and holds[i].is_valid() else _goes_past(i, at, line, far, was[2], was[3], out) if shuns[i].is_valid() else 0.0
	_swing[i] = move_toward(_swing[i], swing, SWINGS_BY * delta) if delta > 0.0 else swing
	out = out.rotated(line, _swing[i])
	var joint := BseLimb.joint(at, line, far, was[2], was[3], out)
	var hinge := out.cross(line).normalized()
	var upper: Basis = BseLimb.frame((joint - at).normalized(), hinge) * was[0]
	var along := (at + line * far - joint).normalized()
	var fore: Basis = BseLimb.frame(along, hinge) * was[1]
	_turn("clavicle" + s, collar, breast)
	_turn("upper_arm" + s, upper, collar)
	_turn("forearm" + s, fore, upper)
	# How the hand hangs on this arm by itself. Everything it does is a turn from there.
	var inwards := hinge * -way
	var third := inwards.cross(along) * way
	var loose := (inwards * HANGS_PALM.x + along * HANGS_PALM.y + third * HANGS_PALM.z)
	var points := (inwards * HANGS_TIPS.x + along * HANGS_TIPS.y + third * HANGS_TIPS.z).normalized()
	loose = loose.slide(points).normalized()
	var rest := Basis(points.cross(loose), points, loose)
	var aim := rest
	if palms[i] != Vector3.ZERO:
		var ahead := tips[i].normalized()
		var palm := palms[i].slide(ahead)
		if palm.length_squared() > 0.01:
			palm = palm.normalized()
			aim = Basis(ahead.cross(palm), ahead, palm)
	if lies > 0.0:
		aim = Basis(aim.get_rotation_quaternion().slerp(Basis(fingers.cross(over), fingers, over).get_rotation_quaternion(), lies))
	var now := _turned(rest, aim, _wrist[i].y if _wrist[i].is_finite() else 0.0)
	if _wrist[i].is_finite() and delta > 0.0:
		# A hand has weight: it takes a moment to get somewhere.
		var gap_now := now - _wrist[i]
		var busy := float(holds[i].is_valid())
		var quick := lerpf(HAND_FOLLOWS[0], HAND_FOLLOWS[1], busy)
		now = _wrist[i] + (gap_now * (1.0 - exp(-quick * delta))).limit_length(lerpf(HAND_FASTEST[0], HAND_FASTEST[1], busy) * delta)
	_wrist[i] = now
	var bends := Vector3(now.x, 0, now.z)
	var rolled := rest * Basis(Vector3.UP, now.y)
	var held := (rolled * Basis(bends.normalized(), bends.length()) if bends.length_squared() > 0.000001 else rolled) * _palm[i]
	# The roll of the hand is spread along the forearm.
	var rolls := (fore.transposed() * held).get_rotation_quaternion()
	var axis: Vector3 = was[5]
	var roll := 2.0 * atan2(Vector3(rolls.x, rolls.y, rolls.z).dot(axis), rolls.w)
	roll = wrapf(roll, -PI, PI)
	var twist := fore * Basis(axis, roll * 0.6)
	_turn("twist" + s, twist, fore)
	_turn("hand" + s, held, twist)
	_held[i] = held


## How a wrist gets from `rest` to `aim`, as far as it goes: bent forwards or back (x), rolled with the forearm (y), bent aside (z). Columns
## are across the palm, along the fingers, and out of the palm. `before` is how far it is rolled now: it never goes the long way round.
static func _turned(rest: Basis, aim: Basis, before: float) -> Vector3:
	var all := rest.transposed() * aim
	var bends := Quaternion(Vector3.UP, all.y.normalized()) if all.y.y > -0.999 else Quaternion(Vector3.RIGHT, PI)
	var rolls := Basis(bends).transposed() * all
	var roll := clampf(before + wrapf(atan2(rolls.z.x, rolls.z.z) - before, -PI, PI), -ROLLS, ROLLS)
	# Told by the rolled hand.
	var own := Basis(Vector3.UP, -roll) * (bends.get_axis() * bends.get_angle() if bends.get_angle() > 0.0001 else Vector3.ZERO)
	return Vector3(clampf(own.x, -WRIST_BENDS, WRIST_BENDS), roll, clampf(own.z, -WRIST_ASIDE, WRIST_ASIDE))


func _leg(i: int, p: PackedVector3Array, root: Vector3, pelvis: Basis, small: float, limp: bool) -> void:
	var s := SIDES[i]
	var was: Array = _was["thigh" + s]
	var at := root + pelvis * (_off["thigh" + s] as Vector3)
	var ankle := p[13 + i] * small
	var knee := p[11 + i] * small
	var toe: Vector3 = _off["toe" + s]
	var floor_at := absf(skeleton.get_bone_global_rest(_bone["toe" + s]).origin.y - skeleton.get_bone_global_rest(_bone["foot" + s]).origin.y)
	var shin := (ankle - knee).normalized()
	var air := clampf((ankle.y - 0.115) / 0.12, 0.0, 1.0)
	# Beyond what the ankle bends, the heel comes up over the ball of the foot.
	var tilt := 0.0
	if not limp and air < 1.0:
		var heads := Vector3(pelvis.z.x, 0, pelvis.z.z).normalized()
		tilt = maxf(atan2(-shin.dot(heads), -shin.y) - HEEL, 0.0) if shin.y < -0.1 else 0.0
		tilt = minf(tilt, 0.95) * (1.0 - air)
		var ahead := toe.z
		ankle += Vector3.UP * (sin(tilt) * ahead - (1.0 - cos(tilt)) * floor_at) + heads * ((1.0 - cos(tilt)) * ahead + sin(tilt) * floor_at) * 0.6
	var gap := ankle - at
	var far := clampf(gap.length(), 0.1, (was[2] + was[3]) * 0.999)
	var line := gap.normalized()
	var out := (knee - at).slide(line)
	var plain := pelvis.z.slide(line)
	# A nearly straight leg has no side of its own that could be trusted.
	out = plain.normalized().lerp(out.normalized(), smoothstep(0.02, 0.07, out.length())) if out.length_squared() > 0.000001 else plain
	out = out.slide(line).normalized()
	var joint := BseLimb.joint(at, line, far, was[2], was[3], out)
	var hinge := out.cross(line).normalized()
	var upper: Basis = BseLimb.frame((joint - at).normalized(), hinge) * was[0]
	var end := at + line * far
	var lower: Basis = BseLimb.frame((end - joint).normalized(), hinge) * was[1]
	_turn("thigh" + s, upper, pelvis)
	_turn("shin" + s, lower, upper)
	# In the air the toes hang a little; on the ground the sole lies flat.
	var loose := lower * Basis(Vector3.RIGHT, hangs[i] if hangs[i] < 9.0 else 0.42)
	var foot := loose
	if not limp and air < 1.0:
		var heads := hinge.cross(Vector3.UP)
		if heads.length_squared() > 0.05:
			heads = heads.normalized()
			var flat := Basis(Vector3.UP.cross(heads), Vector3.UP, heads) * Basis(Vector3.RIGHT, tilt)
			foot = flat.slerp(loose.orthonormalized(), smoothstep(0.0, 1.0, air))
	# Nothing of it goes into the ground.
	var deep := end.y + (foot * toe).y - 0.030
	if deep < 0.0:
		var x := foot.x
		foot = Basis(x, -clampf(asin(clampf(-deep / maxf(toe.length(), 0.05), 0.0, 1.0)), 0.0, 1.2)) * foot
	_turn("foot" + s, foot, lower)
	# The toes stay flat on the ground while the heel comes up.
	_turn("toe" + s, foot * Basis(Vector3.RIGHT, -clampf(tilt, 0.0, 0.85) * (1.0 - air)), foot)


## The air between a forearm and a thing, with the elbow swung that far.
func _air(swing: float, top: Vector3, line: Vector3, far: float, a: float, b: float, out: Vector3, thing: Callable) -> float:
	var elbow := skeleton.global_transform * BseLimb.joint(top, line, far, a, b, out.rotated(line, swing))
	var end := skeleton.global_transform * (top + line * far)
	var least := INF
	for q in 6:
		var share := q * 0.16
		least = minf(least, thing.call(elbow.lerp(end, share)) - lerpf(FOREARM.x, FOREARM.y, share))
	return least


## An arm that has nothing to do with it only swings when it would be in it.
func _goes_past(i: int, top: Vector3, line: Vector3, far: float, a: float, b: float, out: Vector3) -> float:
	if _air(0.0, top, line, far, a, b, out, shuns[i]) > 0.0:
		return 0.0
	return _lies_round(i, top, line, far, a, b, out, shuns[i])


## How far his elbow swings round the line from shoulder to hand until the forearm just touches what he has under his arm: the least swing
## that does it, or the one that leaves the least air.
func _lies_round(i: int, top: Vector3, line: Vector3, far: float, a: float, b: float, out: Vector3, thing: Callable) -> float:
	var air := _air.bind(top, line, far, a, b, out, thing)
	var now: float = air.call(_swing[i])
	if absf(now) < 0.0015:
		return _swing[i]
	var best := _swing[i]
	var left := absf(now)
	for way: float in [1.0, -1.0]:
		var before := _swing[i]
		var was := now
		for step in 8:
			var next := before + way * 0.12
			if absf(next) > SWINGS:
				break
			var got: float = air.call(next)
			if signf(got) != signf(was):
				var hit := lerpf(before, next, was / (was - got))
				if left > 0.0 or absf(hit - _swing[i]) < absf(best - _swing[i]):
					best = hit
					left = 0.0
				break
			if absf(got) < left - 0.0005:
				left = absf(got)
				best = next
			before = next
			was = got
	return best


## The fingers go round what the hand holds: joint after joint bends just until the next one touches.
func _wraps(i: int) -> void:
	var s := SIDES[i]
	var world := skeleton.global_transform
	var hand := skeleton.get_bone_global_pose(_bone["hand" + s]).origin
	for finger in FINGERS:
		# Closer together than they hang.
		var above := Basis(_palm[i].transposed().z, (_fans[finger + s] as float) * 0.5)
		var at := hand + _held[i] * (_off[finger + "_1" + s] as Vector3)
		for part in 3:
			var name := "%s_%d%s" % [finger, part + 1, s]
			# The last joint has none after it: its tip is a little nearer.
			var on: Vector3 = _off["%s_%d%s" % [finger, mini(part + 2, 3), s]] * (1.0 if part < 2 else 0.85)
			# Nor may the next part, straight on, go into it: a finger bends only one way.
			var next: Vector3 = on + (_off["%s_3%s" % [finger, s]] as Vector3) * (1.0 if part == 0 else 0.85)
			var least := -0.30 if part == 0 else 0.0
			var most: float = [1.35, 1.55, 0.95][part]
			# What a finger goes past it doesn't close on: then it only lies bent beside it.
			var open := most * 0.35
			var shuts := _held[i] * (above * Basis(_curl[name], most))
			if holds[i].call(world * (at + shuts * on)) > FINGER and (part == 2 or holds[i].call(world * (at + shuts * next)) > FINGER) and holds[i].call(world * (at + _held[i] * (above * Basis(_curl[name], most * 0.5)) * on)) > FINGER:
				most = open
				least = open
			for round in 6:
				var half := (least + most) * 0.5
				var turned := _held[i] * (above * Basis(_curl[name], half))
				if holds[i].call(world * (at + turned * on)) > FINGER and (part == 2 or holds[i].call(world * (at + turned * next)) > FINGER):
					least = half
				else:
					most = half
			var own := above * Basis(_curl[name], least)
			_turn(name, own, above if part > 0 else Basis.IDENTITY)
			at += _held[i] * (own * on)
			above = own
	# Let go, they open from about here.
	_shut_now[i] = 0.45


## How far a hand keeps back from where its palm would lie, because a knuckle or the thumb would be in what it holds, in metres.
var _back: Array[float] = [0.0, 0.0]
const BACK_MOST := 0.02
## Less than this deep a finger only lies on it, and how far the hand sinks onto it at a time, in metres.
const TOUCHED := 0.002
const SINKS := 0.005


## Hands are solid: fingers open as far as they go, and if that is not enough the whole hand gives way.
func _keeps_out(i: int) -> void:
	var world := skeleton.global_transform
	var deep := -0.02
	for name: String in ["index_1", "middle_1", "pinky_1", "index_2", "middle_2", "ring_2", "pinky_2", "index_3", "pinky_3", "thumb_1", "thumb_2", "thumb_3"]:
		deep = maxf(deep, (THUMB if name.begins_with("thumb") else FINGER) - holds[i].call(world * skeleton.get_bone_global_pose(_bone[name + SIDES[i]]).origin))
	# A finger that just lies on it is no reason to stay away: the hand sinks onto it until the palm is there, and the fingers open for it.
	_back[i] = clampf(_back[i] + (deep * 0.6 if deep > TOUCHED else maxf(-SINKS, deep * 0.6 - SINKS)), 0.0, BACK_MOST)


## How far the whole hand still has to go to what it holds.
var _draws: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
## More air than this between a hand and what it holds is a gap, and a hand further off than this isn't holding it, in metres.
const AIR := Vector2(0.014, 0.16)


func _closes_up(i: int, small: float) -> bool:
	if not spots[i].is_finite() or palms[i] == Vector3.ZERO:
		return false
	var world := skeleton.global_transform
	var near := INF
	var from := Vector3.ZERO
	for name: String in ["index_1", "middle_1", "pinky_1", "index_2", "middle_2", "ring_2", "pinky_2", "index_3", "middle_3", "ring_3", "pinky_3", "thumb_2", "thumb_3"]:
		var at := world * skeleton.get_bone_global_pose(_bone[name + SIDES[i]]).origin
		var off: float = holds[i].call(at)
		if off < near:
			near = off
			from = at
	# The palm is thicker than a finger.
	var hand := world * skeleton.get_bone_global_pose(_bone["hand" + SIDES[i]]).origin
	var palm := (world * skeleton.get_bone_global_pose(_bone["middle_1" + SIDES[i]]).origin).lerp(hand, 0.45)
	var flat: float = holds[i].call(palm) - 0.005
	if flat < near:
		near = flat
		from = palm
	if near > AIR.y or near > FINGER - 0.003 and near < AIR.x:
		return false
	# Straight to the skin of it, or straight out of it.
	var way := Vector3.ZERO
	for axis in 3:
		var bit := Vector3.ZERO
		bit[axis] = 0.004
		way[axis] = holds[i].call(from + bit) - holds[i].call(from - bit)
	_draws[i] += way.normalized() * (FINGER - near) * small
	return true


func _lay_thumb(i: int) -> void:
	var s := SIDES[i]
	var now: Array = _thumb[i]
	var one := Basis(_opposes[i], now[0]) * Basis(_spreads[i], now[1])
	var two := one * Basis(_curl["thumb_2" + s], now[2])
	_turn("thumb_1" + s, one, Basis.IDENTITY)
	_turn("thumb_2" + s, two, one)
	_turn("thumb_3" + s, two * Basis(_curl["thumb_3" + s], now[3]), two)


## The thumb goes to the other side of what the fingers are round: of all the ways it can swing, the one whose end lies on it furthest
## from the fingertips. Its two last joints bend until they touch.
func _thumb_wraps(i: int, delta: float) -> void:
	var s := SIDES[i]
	var world := skeleton.global_transform
	var hand := _held[i]
	var base := skeleton.get_bone_global_pose(_bone["hand" + s]).origin + hand * (_off["thumb_1" + s] as Vector3)
	var frame := _palm[i].transposed()
	var to_two: Vector3 = _off["thumb_2" + s]
	var to_three: Vector3 = _off["thumb_3" + s]
	var to_end := to_three * 0.85
	var best: Array = _thumb[i]
	var most := -INF
	for a in 7:
		for b in 5:
			var swings := lerpf(-0.25, OPPOSES, a / 6.0)
			var away := lerpf(-0.35, SPREADS, b / 4.0)
			var one := Basis(_opposes[i], swings) * Basis(_spreads[i], away)
			var two_at := base + hand * (one * to_two)
			var deep := minf(holds[i].call(world * two_at) - THUMB, 0.0)
			var found: Array = [swings, away, 0.0, 0.0]
			var above := one
			var at := two_at
			var off := 0.0
			for part in 2:
				var on := to_three if part == 0 else to_end
				var axis: Vector3 = _curl["thumb_%d%s" % [part + 2, s]]
				var least := -0.20
				var high := THUMB_BENDS[part]
				for round in 5:
					var half := (least + high) * 0.5
					if holds[i].call(world * (at + hand * (above * Basis(axis, half) * on))) > THUMB:
						least = half
					else:
						high = half
				above = above * Basis(axis, least)
				at += hand * (above * on)
				found[part + 2] = least
				off = holds[i].call(world * at) - THUMB
				deep += minf(off, 0.0)
			var reached := hand.transposed() * (at - base)
			var good := reached.dot(frame.z) - reached.dot(frame.y) * 0.9 + deep * 12.0 - maxf(off, 0.0) * 5.0 - absf(swings - _thumb[i][0]) * 0.004
			if good > most:
				most = good
				best = found
	var quick := 1.0 - exp(-delta * 22.0)
	for k in 4:
		_thumb[i][k] = lerpf(_thumb[i][k], best[k], quick)
	_lay_thumb(i)
	# On its way there it may not go through it either.
	if holds[i].call(world * skeleton.get_bone_global_pose(_bone["thumb_3" + s]).origin) < THUMB * 0.5:
		_thumb[i] = best.duplicate()
		_lay_thumb(i)


func _fingers(i: int, delta: float) -> void:
	_shut_now[i] = shut[i] if _shut_now[i] < 0.0 else move_toward(_shut_now[i], shut[i], 6.0 * delta)
	for finger in FINGERS:
		var above := Basis.IDENTITY
		for part in 3:
			var name := "%s_%d%s" % [finger, part + 1, SIDES[i]]
			var own := above * Basis(_curl[name], _shut_now[i] * [1.25, 1.5, 1.0][part])
			_turn(name, own, above)
			above = own
