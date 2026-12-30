class_name LiveBody
extends SkeletonModifier3D
## Bends the skeleton of a LiveFigure: legs to where the feet are planted, the back into a stoop or a lean, and arms to where the
## hands are. Hands lead: the ball is drawn where the palms really got to. Wrists and elbows only go as far as real ones.

## From the wrist to the middle of the palm: along the hand, and out of it.
const ALONG := 0.088
const OUT := 0.034
## From the hip to the ankle, in metres.
const LEG := 0.98
## Half as wide and half as deep as his trunk with a wrist beside it, and how near a wrist gets to its shoulder.
const TRUNK := Vector2(0.23, 0.19)
const SHOULDER_ROOM := 0.24
## How far a wrist bends to the palm or the back of the hand and to the side, and how far a forearm rolls, in radians.
const WRIST := 1.22
const WRIST_SIDE := 0.48
## A hand that does nothing hangs easier than that.
const WRIST_FREE := 0.62
const ROLL := 1.45
## The hard stops of a shoulder, a little inside of what LiveJoints calls real: the sine of how far the upper arm goes back and
## across the chest, and how far it rolls. A hand that would need more doesn't get there.
const ARM_BACK := 0.857
const ARM_ACROSS := 0.766
const ARM_ROLL := 1.66
## Where the hips are as he stands.
const HIPS := Vector3(0, 1.075, -0.03)
## How fast an arm swings, in radians a second.
const ARM_FAST := 19.0
## The hardest a wrist, a hand and an elbow speed up (metres or radians per second, per second), and how fast jumps fade.
const WRIST_PUSH := 60.0
const WRIST_PUSH_BALL := 100.0
const FADES_BALL := 26.0
const HAND_PUSH := 420.0
const ELBOW_PUSH := 260.0
const FADES := 15.0
## An elbow or a knee folds until the bones of both halves are this close, in radians.
const FOLDED := 0.55
## Where an elbow can go round the line from the shoulder to the hand, from where it was, in radians.
const TRIES: Array[float] = [0.0, -0.05, 0.05, -0.18, 0.18, -0.5, 0.5, -1.1, 1.1]

var figure: LiveFigure
## Where the middle of each palm ended up, and which way it looks, in the world.
var palms: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var looks: Array[Vector3] = [Vector3.DOWN, Vector3.DOWN]
## Which way the fingers of each hand point, in the world.
var points: Array[Vector3] = [Vector3.DOWN, Vector3.DOWN]
## How far the shoulder blade carries the joint of a raised arm, in metres.
const BLADE_UP := 0.030
const BLADE_IN := 0.022
const BLADE_FRONT := 0.004
## How far each shoulder blade is up, from 0 to 1.
var lifted: Array[float] = [0.0, 0.0]
## Where each elbow points, seen from his chest: outward, up and to the front. And how far it is bent, in degrees.
var elbows: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO]
## How far each hand is from where the engine has it.
var missed: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]

## How far the finger bones of a hand on the ball are off its surface, at the nearest. Below 0 they would be in it.
var clear: Array[float] = [1.0, 1.0]
## How much further from the ball each palm is, so that no finger has to be inside it.
var _room: Array[float] = [0.0, 0.0]
## What takes a hand on its way to the other side of the ball round it, not through.
var _swung: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _aside_ball: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
## How far a hand has to stay further from the middle of the ball, in metres, and which way that is.
var _pushed: Array[float] = [0.0, 0.0]
var _push_way: Array[Vector3] = [Vector3.UP, Vector3.UP]
var _wrists: Array[LiveEase] = [LiveEase.new(), LiveEase.new()]
var _slides: Array[LiveEase] = [LiveEase.new(), LiveEase.new()]
var _hands: Array[LiveEase] = [LiveEase.new(), LiveEase.new()]
var _elbows: Array[LiveEase] = [LiveEase.new(), LiveEase.new()]

## Every joint in degrees after the last picture, for tests that ask for it.
var measures: LiveJoints
var _fingers: HandFingers
var measured := {}
## How abruptly the arms moved for this picture, for tests that ask for it.
var track: LiveSmooth
var jerks := {}

var _bone := {}
var _thigh: Array[Dictionary] = []
var _arm: Array[Dictionary] = []
## How far round each elbow is from where it hangs, and the time since the last picture.
var _chest_rest := Basis()
var _round: Array[float] = [0.0, 0.0]
## How many times faster than life the game runs.
var pace := 1.0
## Where he is solid, and how far he is pushed aside by others.
var solid: LiveSolid
var _time := 0.016
var _head_turn := 0.0
var _shoulder := 1.4


func set_up(skeleton: Skeleton3D, _rest: Dictionary) -> void:
	for name: String in ["pelvis", "spine", "chest", "neck", "head"]:
		_bone[name] = skeleton.find_bone(name)
	_fingers = HandFingers.new(skeleton)
	solid = LiveSolid.new(skeleton)
	_chest_rest = skeleton.get_bone_global_rest(_bone["chest"]).basis.orthonormalized().inverse()
	for side: String in ["_L", "_R"]:
		var rest := func(name: String) -> Transform3D: return skeleton.get_bone_global_rest(skeleton.find_bone(name + side))
		var hip: Vector3 = rest.call("thigh").origin
		var knee: Vector3 = rest.call("shin").origin
		var ankle: Vector3 = rest.call("foot").origin
		_thigh.append({
			"upper": skeleton.find_bone("thigh" + side), "lower": skeleton.find_bone("shin" + side), "end": skeleton.find_bone("foot" + side),
			"upper_basis": _frame((knee - hip).normalized(), Vector3.RIGHT).inverse() * rest.call("thigh").basis,
			"lower_basis": _frame((ankle - knee).normalized(), Vector3.RIGHT).inverse() * rest.call("shin").basis,
			"end_basis": rest.call("foot").basis,
		})
		var shoulder: Vector3 = rest.call("upper_arm").origin
		var elbow: Vector3 = rest.call("forearm").origin
		var wrist: Vector3 = rest.call("hand").origin
		var way := (wrist - shoulder).normalized()
		var out := elbow - shoulder
		out = (out - way * out.dot(way)).normalized()
		var hinge := out.cross(way).normalized()
		var hand: Transform3D = rest.call("hand")
		var fingers: Vector3 = (rest.call("middle_1").origin - wrist).normalized()
		var across: Vector3 = rest.call("index_1").origin - rest.call("pinky_1").origin
		var normal := fingers.cross(across).normalized() * (1.0 if side == "_L" else -1.0)
		_arm.append({
			"upper": skeleton.find_bone("upper_arm" + side), "lower": skeleton.find_bone("forearm" + side), "twist": skeleton.find_bone("twist" + side), "end": skeleton.find_bone("hand" + side),
			"upper_basis": _frame((elbow - shoulder).normalized(), hinge).inverse() * rest.call("upper_arm").basis,
			"lower_basis": _frame((wrist - elbow).normalized(), hinge).inverse() * rest.call("forearm").basis,
			"twist_basis": _frame((wrist - elbow).normalized(), hinge).inverse() * rest.call("twist").basis,
			"end_basis": _frame((wrist - elbow).normalized(), hinge).inverse() * hand.basis,
			"collar": skeleton.find_bone("clavicle" + side), "collar_basis": skeleton.get_bone_global_rest(_bone["chest"]).basis.inverse() * rest.call("clavicle").basis,
			"fingers": hand.basis.inverse() * fingers, "normal": hand.basis.inverse() * normal,
			"palm": _frame((wrist - elbow).normalized(), hinge).inverse() * normal,
		})


## How far the upper arm is rolled in the shoulder, for an arm that points a way (seen from the chest) and an elbow that folds
## round `hinge`. 0 is the middle of what a shoulder can do there.
static func arm_roll(way: Vector3, hinge: Vector3, out: float) -> float:
	return _folds(way, out).signed_angle_to(hinge.cross(way), way) * out


## Which way a forearm folds: to the front from a hanging arm, up from one held out, behind the head from one that is up.
static func _folds(way: Vector3, out: float) -> Vector3:
	var folds := Vector3(0, way.z, -way.y) + Vector3(-out * (0.25 + 0.30 * maxf(way.y, 0.0)), 0.75 * absf(way.x), 0.75 * absf(way.x))
	return (folds - way * folds.dot(way)).normalized()


## A turned set of axes with one along a bone and one along the hinge of its joint.
static func _frame(along: Vector3, hinge: Vector3) -> Basis:
	var x := (hinge - along * hinge.dot(along)).normalized()
	return Basis(x, along, x.cross(along))


func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null or figure == null or figure.pose == null or figure.shape() == null:
		return
	var out := skeleton.global_transform
	var size := figure.shape().even
	var into := out.affine_inverse()
	_time = delta * pace
	_trunk(skeleton, size, delta)
	for i in 2:
		_leg(skeleton, i, into, size)
	for i in 2:
		_reach(skeleton, i, out, into, size)
	_out_of_ball()
	var holds := figure.pose.has_ball and figure.sits <= 0.5
	var ball := into * (figure.ball_at + ball_off()) if holds else Vector3.ZERO
	for i in 2:
		var on := figure.hand_ball[i] * figure.hand_share[i]
		var touches := holds and on > 0.05
		_fingers.fold(skeleton, i, touches, ball, Ball.RADIUS / size, _time, not touches and (figure.pose.hooks_left if i == 0 else figure.pose.hooks_right))
		clear[i] = _fingers.clear[i] * size if touches else 1.0
		var deep := 0.008 - clear[i]
		if deep > 0.0:
			var way := out.basis * (skeleton.get_bone_global_pose(_arm[i]["end"]).basis * _fingers.way_out[i])
			_aside_ball[i] = (_aside_ball[i] + way.normalized() * minf(deep, _time * 5.0)).limit_length(0.12)
		else:
			# Once it is round, the palm goes back to the ball. Bent fingers touch it from far away too, so they don't count.
			_aside_ball[i] = _aside_ball[i].move_toward(Vector3.ZERO, _time * 0.25)
		_room[i] = clampf(_room[i] + (0.0075 - clear[i]) * minf(_time * 20.0, 0.5), 0.0, 0.025) if touches and on >= 1.0 else 0.0
	if measures:
		measured = measures.measure()
	# Whoever sits on the bench touches nobody.
	if figure.sits < 1.0 or solid.parts.is_empty():
		solid.measure()
		solid.give_way(_time, [figure.hand_ball[0] > 0.5, figure.hand_ball[1] > 0.5])
	if track:
		jerks = track.step()


# --- Back, hips and head ---

func _spin(skeleton: Skeleton3D, name: String, by: Basis) -> void:
	var bone: int = _bone[name]
	var pose := skeleton.get_bone_global_pose(bone).basis.orthonormalized()
	var parent := skeleton.get_bone_parent(bone)
	var over := skeleton.get_bone_global_pose(parent).basis.orthonormalized() if parent >= 0 else Basis()
	skeleton.set_bone_pose_rotation(bone, (over.inverse() * by * pose).get_rotation_quaternion())


func _trunk(skeleton: Skeleton3D, size: float, delta: float) -> void:
	var one := figure
	var legs := one.shape().legs
	var at := skeleton.get_bone_pose_position(_bone["pelvis"])
	# On the move his hips and back do what they do in the recordings, and in a shot too.
	var body := one.motion.trunk
	var moves := one.motion.weight
	var calm := 1.0 - moves
	if moves > 0.0:
		var leans := maxf(sin(body[4] + body[7]) - 0.35, 0.0)
		at = at.lerp((HIPS + Vector3(body[0], body[1], body[2] - 0.25 * leans) * LEG) * legs, moves)
		for name: String in ["pelvis", "spine", "chest"]:
			var bone: int = _bone[name]
			skeleton.set_bone_pose_rotation(bone, skeleton.get_bone_pose_rotation(bone).slerp(skeleton.get_bone_rest(bone).basis.get_rotation_quaternion(), moves))
	var shot := one.shot_body
	var shoots := one.drive
	var flies := one.flies
	at.y -= (0.24 * one.bend + 0.30 * one.stoop) * legs + one.spread * (1.0 - minf(one.bend, 1.0))
	# Up on his toes all of him rises, and he leans with it.
	at.y += sin(0.6 * one.toes) * 0.145 * legs
	at.z += 0.05 * one.toes * legs
	at.z -= (0.06 * one.bend + 0.16 * one.stoop) * legs
	# A shooter's weight is over the balls of his feet.
	at.z = lerpf(at.z, (HIPS.z + shot[0] * LEG) * legs, one.drive)
	at.y += 0.04 * one.bend * one.drive * legs
	# Up on his toes all of him is higher: the legs get straight, and stay it in the air.
	at.y += (0.115 * sin(maxf(minf(one.feet[0].tip, one.feet[1].tip), 0.0)) * (1.0 - minf(one.bend, 1.0))) * one.drive * (1.0 - one.toes) * legs
	# The body rises and falls twice a stride, and the weight rests on one leg at a time.
	at.y -= (one.sink * (1.0 - 0.5 * moves) + one.strides * calm * (0.030 + 0.026 * cos(2.0 * TAU * (one.phase - 0.10)))) * legs
	at.x += (one.sway * 0.030 + one.swing * 0.018 * one.strides * calm) * legs
	# Over a dribble he sits down into his stance and puts his weight where the ball goes.
	at.y -= (one.dip * (1.0 - 0.6 * moves) - 0.085 * one.handling * (1.0 - one.strides) * calm + 0.05 * one.hunch * (1.0 - one.strides) * calm) * legs
	at.x += one.shift * legs
	at.z -= 0.06 * one.hunch * (1.0 - one.strides) * calm * legs
	# Leaning into a start or a stop, from the feet up.
	var way := one.lean.rotated(one.hips)
	way *= 1.0 - 0.5 * moves
	at.x += sin(way.x) * 0.9 * legs
	at.z += sin(way.y) * 0.9 * legs
	if one.sits > 0.0:
		var down := smoothstep(0.0, 1.0, one.sits)
		at.y = lerpf(at.y, 0.585 / size + one.shape().floor_height(), down)
		at.z = lerpf(at.z, -0.02, down)
	at += skeleton.global_transform.basis.inverse() * solid.aside[4]
	# On the rim his hips swing out from under his shoulders.
	var dangles := one.dangles.rotated(one.hips)
	at += Vector3(sin(dangles.x), (2.0 - cos(dangles.x) - cos(dangles.y)) * 0.5, sin(dangles.y)) * 0.52 * legs
	skeleton.set_bone_pose_position(_bone["pelvis"], at)
	var tilt := Basis(Vector3.RIGHT, way.y * 1.0 + 0.14 * one.bend * (1.0 - shoots) + 0.45 * one.stoop + 0.16 * one.sits + body[4] * moves + shot[1] * maxf(shoots, flies)) * Basis(Vector3.BACK, -way.x) * Basis(Vector3.RIGHT, -dangles.y) * Basis(Vector3.BACK, dangles.x)
	# Hips one way, shoulders the other.
	var yaw := one.swing * 0.17 * one.strides * calm
	var roll := one.sway * 0.035 + one.swing * 0.05 * one.strides * calm + one.shift * 0.5
	tilt = tilt * Basis(Vector3.RIGHT, (0.46 * one.hunch + 0.10 * one.handling) * calm)
	var turns := shot[3] * maxf(shoots, 0.5 * flies)
	_spin(skeleton, "pelvis", Basis(Vector3.UP, one.coil * 0.25 - yaw + body[3] * moves + turns) * tilt * Basis(Vector3.BACK, roll + body[5] * moves))
	var bent := 0.10 * one.bend * (1.0 - shoots) + 0.07 * one.hunch * calm + 0.42 * one.stoop + one.sink * 1.1 * (1.0 - 0.5 * moves) + one.strides * 0.07 * calm - 0.07 * one.arch * (1.0 - shoots) + one.breath * 0.012 + one.nods * 0.5
	# Over a dribble he folds at the hips and keeps his chest up.
	bent -= 0.20 * one.handling * calm
	# What the recordings add is shared by the lower and the upper back.
	var turns_back := (body[6] * moves + shot[4] * maxf(shoots, 0.5 * flies)) * 0.5
	var bends_back := (body[7] * moves + shot[2] * maxf(shoots, flies)) * 0.5
	var tips_back := (body[8] * moves + shot[5] * maxf(shoots, 0.7 * flies) + one.tipped) * 0.5
	_spin(skeleton, "spine", Basis(Vector3.UP, one.twist * 0.42 + one.coil * 0.35 + yaw * 1.2 + turns_back) * Basis(Vector3.BACK, tips_back - roll * 0.8) * Basis(Vector3.RIGHT, bent + bends_back))
	_spin(skeleton, "chest", Basis(Vector3.UP, one.twist * 0.46 + one.coil * 0.40 + yaw * 1.0 + turns_back) * Basis(Vector3.BACK, tips_back - roll * 0.5) * Basis(Vector3.RIGHT, bent * 0.7 + bends_back))
	# He watches the ball as far as his neck turns.
	var head := skeleton.get_bone_global_pose(_bone["head"])
	var to := skeleton.global_transform.affine_inverse() * one.watch - head.origin
	var turn := clampf(angle_difference(one.twist * 0.88 + one.coil, atan2(to.x, to.z)), -1.15, 1.15)
	if to.length() < 0.5:
		turn = 0.0
	_head_turn = lerpf(_head_turn, turn, 1.0 - exp(-delta * 7.0))
	var nod := clampf(-atan2(to.y, maxf(Vector2(to.x, to.z).length(), 0.3)) * 0.6, -0.55, 0.45) - (bent * 0.8 + 0.3 * one.stoop + 0.2 * one.hunch * calm) - (body[4] + body[7]) * 0.75 * moves - (shot[1] + shot[2]) * 0.8 * maxf(shoots, flies)
	nod = clampf(nod, -1.05, 0.6)
	_spin(skeleton, "neck", Basis(Vector3.UP, _head_turn * 0.4) * Basis(Basis(Vector3.UP, one.twist + one.coil) * Vector3.RIGHT, nod * 0.45))
	_spin(skeleton, "head", Basis(Vector3.UP, _head_turn * 0.5) * Basis(Basis(Vector3.UP, one.twist + one.coil + _head_turn) * Vector3.RIGHT, nod * 0.55))
	# Loose arms: they stay behind when he starts or stops, and hang in front of him with bent elbows while the game is on.
	var late := one.drag.rotated(one.hips)
	for i in 2:
		var out := 1.0 if i == 0 else -1.0
		var live := one.alert * (1.0 - one.strides) * (1.0 if one._move == "stand" else 0.0) * calm
		var own := 0.8 + 0.4 * fmod(one.id * 0.37 + i * 0.5, 1.0)
		_turn_bone(skeleton, _arm[i]["upper"], Basis(Vector3.RIGHT, late.y * lerpf(0.35, 0.06, one.strides) - 0.16 * live * own + one.breath * 0.02) * Basis(Vector3.BACK, late.x * -0.3 * (1.0 - one.strides) + out * (0.08 * live + one.sink * 0.3)))
		_turn_bone(skeleton, _arm[i]["lower"], Basis(Vector3.RIGHT, late.y * 0.4 * (1.0 - one.strides) - live * own * (0.62 + 0.05 * one.sway)))
	if moves > 0.0:
		_swing_arms(skeleton, moves)
	elif one.walk > 0.0:
		for i in 2:
			var swing := sin(TAU * (one.phase + 0.5 * i + 0.30)) * 0.30 * one.walk
			_turn_bone(skeleton, _arm[i]["upper"], Basis(Vector3.RIGHT, swing))
			_turn_bone(skeleton, _arm[i]["lower"], Basis(Vector3.RIGHT, -0.18 * one.walk + minf(-swing, 0.0) * -0.5 * -1.0))


## Arms that have nothing else to do swing like in the recordings.
func _swing_arms(skeleton: Skeleton3D, much: float) -> void:
	var held := skeleton.get_bone_global_pose(_bone["chest"]).basis.orthonormalized() * _chest_rest
	var arms := figure.motion.arms
	for i in 2:
		var upper := held * Vector3(arms[i * 6], arms[i * 6 + 1], arms[i * 6 + 2]).normalized()
		var lower := held * Vector3(arms[i * 6 + 3], arms[i * 6 + 4], arms[i * 6 + 5]).normalized()
		var hinge := upper.cross(lower)
		if hinge.length() < 0.08:
			continue
		hinge = hinge.normalized()
		for part: Array in [["upper", upper], ["lower", lower]]:
			var bone: int = _arm[i][part[0]]
			var now := skeleton.get_bone_global_pose(bone).basis.orthonormalized().get_rotation_quaternion()
			var to := (_frame(part[1], hinge) * (_arm[i][part[0] + "_basis"] as Basis)).orthonormalized().get_rotation_quaternion()
			_aim(skeleton, bone, Basis(now.slerp(to, much)))


func _turn_bone(skeleton: Skeleton3D, bone: int, by: Basis) -> void:
	var pose := skeleton.get_bone_global_pose(bone).basis.orthonormalized()
	_aim(skeleton, bone, by * pose)


func _aim(skeleton: Skeleton3D, bone: int, basis: Basis) -> void:
	var over := skeleton.get_bone_global_pose(skeleton.get_bone_parent(bone)).basis.orthonormalized()
	skeleton.set_bone_pose_rotation(bone, (over.inverse() * basis).get_rotation_quaternion())


# --- Two bones and a hinge ---

## Where the joint in the middle goes. Returns [joint, end, hinge].
static func _solve(start: Vector3, goal: Vector3, a: float, b: float, pole: Vector3) -> Array[Vector3]:
	var gap := goal - start
	var far := clampf(gap.length(), sqrt(a * a + b * b - 2.0 * a * b * cos(FOLDED)), (a + b) * 0.997)
	var way := gap.normalized() if gap.length_squared() > 0.0001 else Vector3.DOWN
	var side := pole - way * pole.dot(way)
	side = side.normalized() if side.length_squared() > 0.0001 else way.cross(Vector3.RIGHT).normalized()
	var along := (a * a - b * b + far * far) / (2.0 * far)
	var joint := start + way * along + side * sqrt(maxf(a * a - along * along, 0.0))
	return [joint, start + way * far, side.cross(way).normalized()]


func _leg(skeleton: Skeleton3D, i: int, into: Transform3D, size: float) -> void:
	var parts := _thigh[i]
	var foot := figure.feet[i]
	var start := skeleton.get_bone_global_pose(parts["upper"]).origin
	var a := (skeleton.get_bone_rest(parts["lower"]).origin).length()
	var b := (skeleton.get_bone_rest(parts["end"]).origin).length()
	var forward := Vector3(sin(foot.yaw), 0, cos(foot.yaw))
	# Up on the toes the ankle rises and comes forward.
	var up := BodyShape.ANKLE * size + sin(maxf(foot.tip, 0.0)) * 0.145 * size + foot.lift
	var ahead := (1.0 - cos(foot.tip)) * 0.145 * size
	var goal := into * (Vector3(foot.at.x, figure.high + up, foot.at.y) + forward * ahead)
	var aside := into.basis * solid.aside[2 + i]
	goal += aside
	if figure.knee > 0.0 and i != figure.pose.off_foot:
		goal = goal.lerp(start + Vector3(0, -0.52, 0.10) * figure.shape().legs, figure.knee * 0.85)
	var own := (into.basis * forward).normalized()
	var pole := (own + Vector3(0, 0, 0.6) + aside * 6.0).normalized()
	var found := _solve(start, goal, a, b, pole)
	_aim(skeleton, parts["upper"], _frame((found[0] - start).normalized(), found[2]) * (parts["upper_basis"] as Basis))
	_aim(skeleton, parts["lower"], _frame((found[1] - found[0]).normalized(), found[2]) * (parts["lower_basis"] as Basis))
	# The foot is flat on the floor or points its toes down.
	var tip := foot.tip
	var short := goal.distance_to(found[1])
	if short > 0.01:
		tip = maxf(tip, minf(short * 4.0, 0.9))
	var shin := (found[1] - found[0]).normalized()
	var turned := Basis(Vector3.UP, atan2(own.x, own.z)) * Basis(Vector3.RIGHT, tip) * (parts["end_basis"] as Basis)
	# An ankle only bends so far from the shin.
	var level := Basis(Vector3.UP, atan2(own.x, own.z)) * Vector3(0, -sin(tip), cos(tip))
	var angle := level.angle_to(-shin)
	if angle < 1.05:
		turned = Basis(found[2], 1.05 - angle) * turned
	_aim(skeleton, parts["end"], turned.orthonormalized())


## The hand to where the engine has it, the palm to the ball or to where it is going.
func _reach(skeleton: Skeleton3D, i: int, out: Transform3D, into: Transform3D, size: float) -> void:
	var parts := _arm[i]
	var share := smoothstep(0.0, 1.0, figure.hand_share[i])
	var limit := WRIST
	if figure.pose.act != LiveMan.Do.SHOOT or i != figure.pose.main_hand:
		limit = lerpf(WRIST_FREE, WRIST, figure.hand_ball[i])
	# The animation's arm, which is what he does with a hand that has nowhere to go.
	var there := skeleton.get_bone_global_pose(parts["end"])
	var there_was := skeleton.get_bone_global_pose(parts["upper"]).origin
	var elbow_was := skeleton.get_bone_global_pose(parts["lower"]).origin - there_was
	var turned := there.basis.orthonormalized()
	var wrist := there.origin
	var a := skeleton.get_bone_rest(parts["lower"]).origin.length()
	var b := (skeleton.get_bone_rest(parts["twist"]).origin + skeleton.get_bone_rest(parts["twist"]).basis * skeleton.get_bone_rest(parts["end"]).origin).length()
	var side := 1.0 if i == 0 else -1.0
	var trunk := skeleton.get_bone_global_pose(_bone["chest"])
	var held := trunk.basis.orthonormalized() * _chest_rest
	var start := there_was
	var goal := Vector3.ZERO
	var grip := (parts["fingers"] as Vector3) * ALONG + (parts["normal"] as Vector3) * OUT
	var round := _angle_round(held, there.origin - there_was, elbow_was, side)
	if share > 0.0:
		var chest := Basis(Vector3.UP, figure.twist * 0.88 + figure.coil)
		var forward := chest * Vector3.BACK
		var outward := chest * Vector3(side, 0, 0)
		goal = figure.hand_at[i]
		_shoulder = there_was.y
		var wish := _wish(i, forward, outward, into, goal)
		var normal: Vector3 = wish[0]
		goal = wish[1] + into.basis * _push_way[i] * _pushed[i]
		if figure.sits > 0.0:
			# On his knees.
			var knee := skeleton.get_bone_global_pose(_thigh[i]["lower"]).origin
			goal = knee + Vector3(0, 0.075, -0.05)
			normal = Vector3(0, -1, 0.1)
		if figure.hand_ball[i] <= 0.0 and figure.sits <= 0.0:
			# A free hand keeps clear of the body it belongs to.
			var room := goal - there_was
			if room.length() < 0.44:
				goal += (outward * 0.45 + forward * 0.75 - Vector3.UP * 0.2).normalized() * (0.44 - room.length()) * 1.1
		_collar(skeleton, i, held, goal, share, size)
		start = skeleton.get_bone_global_pose(parts["upper"]).origin
		var over := smoothstep(-0.15, 0.25, goal.y - start.y)
		# Where he likes his elbow, and how much he cares.
		var like := outward * 0.30 - Vector3.UP * 0.45 - forward * 0.75
		var much := 0.25
		if figure.pose.act == LiveMan.Do.SHOOT:
			if i == figure.pose.main_hand:
				# Under the ball, pointing at the rim.
				like = like.lerp(outward * 0.28 + forward * 0.90 - Vector3.UP * 0.55, smoothstep(-0.26, 0.02, goal.y - start.y))
				much = 4.5
			else:
				var let_go := 1.0 - figure.hand_ball[i]
				like = like.lerp((outward * 0.65 + forward * 0.60).lerp(outward * 0.25 + forward * 0.90, let_go) - Vector3.UP * 0.45, smoothstep(-0.10, 0.20, goal.y - start.y))
				much = lerpf(0.8, 2.0, let_go)
		elif figure.pose.dribbles and figure.pose.has_ball:
			# Low beside his ribs and behind the hand, not out like a wing.
			like = outward * 0.28 - Vector3.UP * 0.80 - forward * 0.55
			much = lerpf(0.5, 1.4, figure.hand_ball[i])
		else:
			# With a hand in front of his stomach the elbow is out at his side, or the forearm would go through him.
			var front := chest.inverse() * (goal - trunk.origin)
			var across := smoothstep(0.24, 0.12, front.x * side) * smoothstep(0.32, 0.22, front.z) * (1.0 - over)
			if figure.pose.act in [LiveMan.Do.LAYUP, LiveMan.Do.DUNK] and figure.pose.has_ball and not figure.pose.up:
				# On his way up the elbows are down beside the ribs, both hands tight on the ball.
				like = outward * 0.35 - Vector3.UP * 0.90 - forward * 0.20
				much = 1.6
				across *= 0.25
			if figure.pose.up and figure.pose.has_ball and i == figure.pose.main_hand:
				# Carrying it up with one hand: the elbow is under the ball and goes ahead, like in a shot.
				like = outward * 0.28 + forward * 0.90 - Vector3.UP * 0.55
				much = 4.5
				across = 0.0
			like = like.lerp(outward * 0.85 - Vector3.UP * 0.45 - forward * 0.05, across)
			much = lerpf(much, 1.6, across)
		var hand := turned
		var reached := wrist
		var pole := like
		var found: Array[Vector3] = []
		for turn in 3:
			var along := (goal - start).normalized() if turn == 0 else (found[1] - found[0]).normalized()
			# Fingers go on from the forearm, as far as the palm's direction lets them.
			var fingers := along * 0.7 + forward * 0.35 * (1.0 - over) + Vector3.UP * 0.5 * over
			if figure.pose.dribbles and figure.pose.has_ball:
				# Over the ball they point where he looks.
				fingers = along * 0.45 + forward * 0.75 + outward * 0.10
			elif figure.pose.act == LiveMan.Do.SHOOT and i == figure.pose.main_hand and not figure.pose.has_ball:
				# After the snap they hang over the front, at the rim and never across to the other hand.
				fingers = forward * 0.95 - Vector3.UP * 0.25
			elif figure.pose.has_ball and figure.pose.act != LiveMan.Do.SHOOT and not (figure.pose.up and i == figure.pose.main_hand):
				# Close to his chest he holds it with the fingers up, the wrists beside it and not behind it.
				var close := smoothstep(0.50, 0.30, Vector2(goal.x - trunk.origin.x, goal.z - trunk.origin.z).length())
				fingers = fingers.lerp(Vector3.UP * 0.75 + forward * 0.50 + outward * 0.05, close * 0.9)
			fingers = (fingers - normal * fingers.dot(normal)).normalized()
			hand = _pair(fingers, normal) * _pair(parts["fingers"], parts["normal"]).inverse()
			if turn > 0:
				hand = _limited(_frame(along, found[2]) * (parts["end_basis"] as Basis), hand, along, parts["normal"], limit)
			var better := goal - hand * grip
			if turn == 1 and better.distance_squared_to(reached) < 0.000001:
				# It is where it will be.
				break
			reached = better
			if figure.pose.act == LiveMan.Do.SHOOT and figure.hand_ball[i] < 1.0:
				# After the shot the arm that shot is long, and the other one nearly, until they come down.
				var long := (a + b) * (0.985 if i == figure.pose.main_hand else 0.93)
				var gone := reached - start
				if gone.length() < long:
					var stays := (1.0 - figure.hand_ball[i]) * smoothstep(0.30, 0.62, gone.normalized().y)
					reached = start + gone.normalized() * lerpf(gone.length(), long, stays)
			if turn == 0:
				var liked := _elbow(i, start, reached, a, b, normal, held, like, much, lerpf(0.15, 1.0, figure.hand_ball[i]))
				_round[i] = lerpf(_round[i], liked, 1.0 - exp(-_time * 24.0))
				pole = _round_way(held, reached - start, _round[i], side)
			found = _solve(start, reached, a, b, pole)
		wrist = wrist.lerp(reached, share)
		turned = Basis(turned.get_rotation_quaternion().slerp(hand.get_rotation_quaternion(), share)) if share < 1.0 else hand
		round = lerpf(round, _round[i], share)
	else:
		_round[i] = round
	# Nothing moves in jumps: not the wrist, the elbow or the hand.
	var chest_in := held.inverse()
	var from := chest_in * (start - trunk.origin)
	# A hand on the ball stays with it, a free one takes its time.
	var on := figure.hand_ball[i] * share
	var push := lerpf(WRIST_PUSH, WRIST_PUSH_BALL, on)
	var fades := lerpf(FADES, FADES_BALL, on)
	if figure.pose.hooks_left if i == 0 else figure.pose.hooks_right:
		# The rim doesn't move, so a hand on it doesn't come late.
		push = 500.0
		fades = 45.0
	wrist = _round_him(_wrists[i].step(_round_him(chest_in * (wrist - trunk.origin), from), _time, push, fades), from)
	wrist = _slides[i].step(wrist, _time, push, fades * 2.0)
	wrist = trunk.origin + held * wrist + into.basis * solid.aside[i]
	wrist += into.basis * _aside_ball[i]
	round = clampf(_elbows[i].step(Vector3(round, 0, 0), _time, ELBOW_PUSH, FADES).x, -2.6, 2.6)
	var arm := _stopped(_solve(start, wrist, a, b, _round_way(held, wrist - start, round, side)), start, wrist, a, b, held, side)
	arm = _no_faster(i, arm, start, held, a, b)
	elbows[i] = _seen_elbow(arm, start, held, side)
	var line := (arm[1] - arm[0]).normalized()
	_aim(skeleton, parts["upper"], _frame((arm[0] - start).normalized(), arm[2]) * (parts["upper_basis"] as Basis))
	var fore := _frame(line, arm[2])
	_aim(skeleton, parts["lower"], fore * (parts["lower_basis"] as Basis))
	var neutral := fore * (parts["end_basis"] as Basis)
	var snaps := figure.pose.act == LiveMan.Do.SHOOT and i == figure.pose.main_hand
	var bends := _hands[i].step(_bends(neutral, turned, line, parts["normal"], limit), _time, HAND_PUSH, FADES * (2.2 if snaps else 1.0))
	bends = Vector3(clampf(bends.x, -ROLL, ROLL), clampf(bends.y, -WRIST, WRIST), clampf(bends.z, -WRIST_SIDE, WRIST_SIDE))
	var final := _bent(neutral, bends, line, parts["normal"])
	# Part of the roll of the hand is in the forearm.
	_aim(skeleton, parts["twist"], Basis(line, bends.x * 0.6) * fore * (parts["twist_basis"] as Basis))
	_aim(skeleton, parts["end"], final)
	palms[i] = out * (arm[1] + final * grip)
	looks[i] = (out.basis * (final * (parts["normal"] as Vector3))).normalized()
	points[i] = (out.basis * (final * (parts["fingers"] as Vector3))).normalized()
	missed[i] = palms[i] - out * goal if share > 0.0 else Vector3.ZERO


static func _seen_elbow(arm: Array[Vector3], start: Vector3, chest: Basis, out: float) -> Vector4:
	var way := (arm[1] - start).normalized()
	var off := arm[0] - start
	off = chest.inverse() * (off - way * off.dot(way)).normalized()
	return Vector4(off.x * out, off.y, off.z, rad_to_deg((arm[0] - start).angle_to(arm[1] - arm[0])))


## A hand goes round his own trunk and shoulder, never through them. Seen from the chest.
static func _round_him(wrist: Vector3, shoulder: Vector3) -> Vector3:
	var solid := smoothstep(0.30, 0.16, wrist.y)
	if solid > 0.0:
		var flat := Vector2(wrist.x / TRUNK.x, wrist.z / TRUNK.y)
		if flat.length() < solid:
			# The deeper in, the more it comes out in front, so that it never flips from one side to the other.
			flat = (flat + Vector2(0, 2.0 * (solid - flat.length()))).normalized() * solid
			wrist = Vector3(flat.x * TRUNK.x, wrist.y, flat.y * TRUNK.y)
	# The middle is behind the shoulder, so that a hand that comes too close slides past in front of it.
	var middle := shoulder - Vector3(0, 0, 0.07)
	var off := wrist - middle
	if off.length() < SHOULDER_ROOM:
		wrist = middle + (off + Vector3(0, 0, 0.02)).normalized() * SHOULDER_ROOM
	return wrist


## Where an elbow is for how far round it goes, and the other way about. way goes from the shoulder to the wrist.
static func _round_way(chest: Basis, way: Vector3, round: float, out: float) -> Vector3:
	way = way.normalized()
	var zero := -(chest * _folds(chest.inverse() * way, out))
	return zero * cos(round) + way.cross(zero) * sin(round)


static func _angle_round(chest: Basis, way: Vector3, elbow: Vector3, out: float) -> float:
	way = way.normalized()
	var zero := -(chest * _folds(chest.inverse() * way, out))
	return atan2(elbow.dot(way.cross(zero)), elbow.dot(zero))


## An arm swings round in his shoulder and elbow no faster than a real one, also when he turns away from what he reaches for.
func _no_faster(i: int, arm: Array[Vector3], start: Vector3, chest: Basis, a: float, b: float) -> Array[Vector3]:
	var back := chest.inverse()
	var ways: Array[Vector3] = [back * (arm[0] - start).normalized(), back * (arm[1] - arm[0]).normalized()]
	# With a hand on the ball it is quicker, or the ball would leave without it: close to his chest a short way is a wide swing.
	var quick := 0.0
	if figure.pose.dribbles or figure.pose.act in [LiveMan.Do.LAYUP, LiveMan.Do.DUNK, LiveMan.Do.PASS]:
		quick = 0.9
	elif figure.pose.has_ball:
		quick = 0.4
	var most := ARM_FAST * _time * (1.6 if figure.pose.act == LiveMan.Do.SHOOT or figure.pose.up else 1.0 + quick * figure.hand_ball[i])
	var late := false
	for part in 2:
		var was := _swung[i * 2 + part]
		var off := was.angle_to(ways[part]) if was != Vector3.ZERO else 0.0
		if off > most and off < 3.1:
			ways[part] = was.slerp(ways[part], most / off).normalized()
			late = true
		_swung[i * 2 + part] = ways[part]
	if not late:
		return arm
	var elbow := start + chest * ways[0] * a
	var folds := ways[0].cross(ways[1])
	return [elbow, elbow + chest * ways[1] * b, chest * folds.normalized() if folds.length() > 0.1 else arm[2]]


## How far back an upper arm goes: a hanging one further than one that is up.
static func _most_back(high: float) -> float:
	return lerpf(ARM_BACK, 0.68, smoothstep(-0.80, -0.35, high))


## How far it comes in across him: far in front of his chest, hardly at all behind his back.
static func _most_across(ahead: float) -> float:
	return lerpf(0.10, ARM_ACROSS, smoothstep(-0.10, 0.45, ahead))


## An arm that ends where a real shoulder does. arm and the answer are [elbow, wrist, hinge].
static func _stopped(arm: Array[Vector3], start: Vector3, wrist: Vector3, a: float, b: float, chest: Basis, out: float) -> Array[Vector3]:
	var back := chest.inverse()
	var upper := back * (arm[0] - start).normalized()
	var real := upper
	for turn in 3:
		var most := _most_back(real.y)
		if real.z < -most:
			# The further it wanted to go, the more it comes out to the side and down, never in behind his spine.
			var over := minf((-real.z - most) * 4.0, 1.0)
			var flat := Vector2(real.x * out + 0.5 * over, real.y - 0.5 * over).normalized() * sqrt(1.0 - most * most)
			real = Vector3(flat.x * out, flat.y, -most)
		var least := -_most_across(real.z)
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
		var least := cos(PI - FOLDED)
		if real.dot(fore) < least:
			var flat := (fore - real * fore.dot(real)).normalized()
			fore = real * least + flat * sqrt(1.0 - least * least)
		hinge = Basis(Quaternion(upper, real)) * hinge
		var folds := real.cross(fore)
		if folds.length() > 0.1:
			hinge = folds.normalized()
	var roll := arm_roll(real, hinge, out)
	if absf(roll) > ARM_ROLL:
		var turn := Basis(real, (signf(roll) * ARM_ROLL - roll) * out)
		fore = turn * fore
		hinge = turn * hinge
	elif real == upper:
		return arm
	return [elbow, elbow + chest * fore * b, chest * hinge]


## A palm that couldn't get to its side of the ball goes round it, not into it.
func _out_of_ball() -> void:
	var holds := figure.pose.has_ball and figure.sits <= 0.5
	var middle := figure.ball_at + ball_off()
	for i in 2:
		var deep := -1.0
		if holds and figure.hand_ball[i] * figure.hand_share[i] > 0.2:
			var off := palms[i] - middle
			var knuckles := off + points[i] * 0.045
			deep = Ball.RADIUS + 0.004 - minf(off.length(), knuckles.length())
			if (off + knuckles).length() > 0.02:
				_push_way[i] = (off + knuckles).normalized()
		_pushed[i] = clampf(_pushed[i] + clampf(deep * 0.6, -_time * 0.5, _time * 3.0), 0.0, 0.12)


## How far from where it should be the ball is drawn: with his palms, and more with the one that got closer to it.
func ball_off() -> Vector3:
	var off := Vector3.ZERO
	var held := 0.0
	var most := 0.0
	for i in 2:
		var on := figure.hand_ball[i] * figure.hand_share[i]
		var much := on / pow(0.02 + missed[i].length(), 2.0)
		off += missed[i] * much
		held += much
		most += on
	return off / held * minf(most, 1.0) if held > 0.0 else Vector3.ZERO


## Axes from the way the fingers point and the way the palm looks.
static func _pair(fingers: Vector3, normal: Vector3) -> Basis:
	var n := (normal - fingers * normal.dot(fingers)).normalized()
	return Basis(fingers.cross(n), fingers, n)


## The nearest to `wanted` that a real wrist and forearm allow.
static func _limited(neutral: Basis, wanted: Basis, line: Vector3, normal: Vector3, most := WRIST) -> Basis:
	return _bent(neutral, _bends(neutral, wanted, line, normal, most), line, normal)


## How far the forearm rolls and the wrist bends to the palm and to the side for a hand like `wanted`, no further than they can.
static func _bends(neutral: Basis, wanted: Basis, line: Vector3, normal: Vector3, most: float) -> Vector3:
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
	var rolls := clampf(turned, -ROLL, ROLL)
	var bent := Vector3.ZERO
	var angle := swing.get_angle()
	if angle > 0.001:
		bent = Basis(line, rolls - turned) * swing.get_axis() * angle
	var sideways := (Basis(line, rolls) * neutral * normal).normalized()
	return Vector3(rolls, clampf(bent.dot(sideways.cross(line).normalized()), -most, most), clampf(bent.dot(sideways), -WRIST_SIDE, WRIST_SIDE))


static func _bent(neutral: Basis, bends: Vector3, line: Vector3, normal: Vector3) -> Basis:
	var rolled := Basis(line, bends.x) * neutral
	var sideways := (rolled * normal).normalized()
	var bent := sideways.cross(line).normalized() * bends.y + sideways * bends.z
	return Basis(Quaternion(bent.normalized(), bent.length())) * rolled if bent.length() > 0.001 else rolled


## The elbow goes where it is easiest on the shoulder, the forearm and the wrist, and never where a real one can't.
func _elbow(i: int, start: Vector3, wrist: Vector3, a: float, b: float, normal: Vector3, chest: Basis, like: Vector3, much: float, strict: float) -> float:
	var out := 1.0 if i == 0 else -1.0
	var gap := wrist - start
	var way := gap.normalized() if gap.length_squared() > 0.0001 else Vector3.DOWN
	# Round 0 is where the elbow is when the forearm folds the plain way.
	var zero := -(chest * _folds(chest.inverse() * way, out))
	var over := way.cross(zero)
	var far := clampf(gap.length(), sqrt(a * a + b * b - 2.0 * a * b * cos(FOLDED)), (a + b) * 0.997)
	var along := (a * a - b * b + far * far) / (2.0 * far)
	var off := sqrt(maxf(a * a - along * along, 0.0))
	var back := chest.inverse()
	var palm := back * normal
	var line := back * way
	var from := back * zero
	var beside := back * over
	var liked := back * like.normalized()
	var aim := (liked - line * liked.dot(line)).normalized()
	var flat: Vector3 = _arm[i]["palm"]
	var best := _round[i]
	var least := INF
	for turn: float in TRIES:
		var at := clampf(_round[i] + turn, -2.4, 2.4)
		var side := from * cos(at) + beside * sin(at)
		var upper := (line * along + side * off) / a
		var fore := (line * far - upper * a) / b
		var hinge := side.cross(line)
		var roll := arm_roll(upper, hinge, out)
		var cost := roll * roll * 0.35 + 9.0 * pow(maxf(absf(roll) - 1.25, 0.0), 2.0) + much * (1.0 - side.dot(aim)) + turn * turn * 0.10
		# Everything else only adds to it.
		if cost >= least:
			continue
		# Not far behind him, not into his chest, and no higher than it has to be.
		cost += 9.0 * pow(maxf(-upper.z - 0.60, 0.0), 2.0) + 6.0 * pow(maxf(upper.y + 0.30, 0.0), 2.0) * float(line.y < 0.0) + 9.0 * pow(maxf(-upper.x * out - 0.30, 0.0), 2.0) + 0.75 * (1.0 + upper.y)
		# Where a shoulder can't go at all.
		cost += 30.0 * pow(maxf(-upper.x * out - _most_across(upper.z) + 0.05, 0.0), 2.0) + 30.0 * pow(maxf(-upper.z - _most_back(upper.y) + 0.05, 0.0), 2.0)
		if upper.x * out < 0.10 and upper.z < 0.45 and upper.y > -0.92:
			cost += 2.0 * (0.10 - upper.x * out)
		if cost >= least:
			continue
		# What the wrist and the forearm would have to do for the palm.
		var bend := asin(clampf(palm.dot(fore), -1.0, 1.0))
		cost += (bend * bend * 0.45 + 9.0 * pow(maxf(absf(bend) - 1.10, 0.0), 2.0)) * strict
		var level := palm - fore * palm.dot(fore)
		if level.length_squared() > 0.02:
			var plain := _frame(fore, hinge) * flat
			var spun := (plain - fore * plain.dot(fore)).signed_angle_to(level, fore)
			cost += (spun * spun * 0.12 + 7.0 * pow(maxf(absf(spun) - 1.30, 0.0), 2.0)) * smoothstep(0.02, 0.3, level.length_squared()) * strict
		if cost < least:
			least = cost
			best = at
	return best


## The collarbone lifts the shoulder for a hand that goes up, and brings it forward for one that reaches.
func _collar(skeleton: Skeleton3D, i: int, chest: Basis, goal: Vector3, share: float, size: float) -> void:
	var out := 1.0 if i == 0 else -1.0
	var parts := _arm[i]
	var gap := chest.inverse() * (goal - skeleton.get_bone_global_pose(parts["upper"]).origin)
	var way := gap.normalized()
	# With a folded arm the hand is up but the upper arm isn't, and the shoulder goes by the upper arm.
	var long := smoothstep(0.26, 0.56, gap.length())
	var up := (lerpf(0.34, 0.62, long) * smoothstep(-0.25, 0.92, way.y) - 0.05) * share
	var ahead := (0.34 * maxf(way.z, 0.0) * smoothstep(0.30, 0.62, gap.length()) - 0.20 * maxf(-way.z, 0.0) + 0.16 * maxf(-way.x * out, 0.0)) * share
	var turn := Basis(chest.y, -ahead * out) * Basis(chest.z, up * out)
	var raised := turn * skeleton.get_bone_global_pose(_bone["chest"]).basis.orthonormalized() * (parts["collar_basis"] as Basis)
	var was := skeleton.get_bone_global_pose(parts["collar"]).basis.orthonormalized()
	_aim(skeleton, parts["collar"], Basis(was.get_rotation_quaternion().slerp(raised.get_rotation_quaternion(), share)))
	# The shoulder blade swings up under a raised arm and takes the joint with it, up and in towards the ear.
	var lift := smoothstep(0.10, 0.90, way.y) * long * share
	lifted[i] = lift
	var at := skeleton.get_bone_global_pose(parts["upper"])
	var home := skeleton.get_bone_global_pose(parts["collar"]) * skeleton.get_bone_rest(parts["upper"]).origin
	at.origin = home + (chest.y * BLADE_UP - chest.x * out * BLADE_IN + chest.z * BLADE_FRONT) * lift * size
	skeleton.set_bone_global_pose(parts["upper"], at)


## Which way the palm looks and where its middle goes, in the skeleton's space.
func _wish(i: int, forward: Vector3, outward: Vector3, into: Transform3D, hand: Vector3) -> Array[Vector3]:
	var one := figure
	var ball := into * one.ball_at
	var goal := into * hand
	var round := Ball.RADIUS / one.shape().even + 0.004 + _room[i]
	var strong := i == one.pose.main_hand
	var on := one.hand_ball[i]
	var act := one.pose.act
	# From the middle of the ball to the palm.
	var from := goal - ball
	from = from.normalized() if from.length_squared() > 0.0004 else outward
	if one.pose.has_ball:
		if one.pose.dribbles:
			# The engine knows how far round the ball the hand is.
			from = into.basis * one.pose.palm.normalized() - forward * 0.12
		elif act == LiveMan.Do.SHOOT:
			# By the chest the hand is already behind and under the ball.
			var over := smoothstep(-0.32, 0.02, ball.y - _shoulder)
			from = (-forward * 0.75 - Vector3.UP * 0.62 + outward * 0.18).lerp(outward * 0.7 - forward * 0.5, 1.0 - over) if strong else outward * 0.95 - Vector3.UP * 0.12
			if strong:
				# As the arm gets long the wrist folds and the hand comes up behind the ball, which goes off the fingers.
				from = from.lerp(-forward * 0.98 - Vector3.UP * 0.10, smoothstep(0.42, 0.66, ball.y - _shoulder))
		elif act == LiveMan.Do.LAYUP and strong and one.pose.up:
			from = -Vector3.UP * 0.80 - forward * 0.52 + outward * 0.10
		elif act == LiveMan.Do.DUNK and strong and one.pose.up:
			# Under and behind the ball all the way up, and over the top of it only at the rim, when the arm is long.
			from = (-Vector3.UP * 0.72 - forward * 0.62 + outward * 0.10).lerp(Vector3.UP * 0.35 - forward * 0.85, smoothstep(0.44, 0.66, ball.y - _shoulder))
		else:
			from = outward * 0.95 - forward * 0.32 - Vector3.UP * 0.10
		from = from.normalized()
	if on > 0.0 and (one.pose.has_ball or act != LiveMan.Do.SHOOT):
		goal = goal.lerp(ball + from * round, on)
		return [-from, goal]
	if one.pose.has_ball and one.pose.dribbles and strong:
		# It waits for the ball with the palm to where that comes from.
		return [((ball - goal).normalized() + Vector3.DOWN * 0.7).normalized(), goal]
	if act == LiveMan.Do.SHOOT:
		# The wrist has snapped: the fingers hang over what he aimed at.
		return [(-Vector3.UP * 0.85 - forward * 0.58).normalized() if strong else (-outward + forward * 0.3).normalized(), goal]
	if one.pose.has_ball and one.pose.dribbles:
		# The free arm keeps people off with the forearm, the hand easy and the palm down.
		return [(forward * 0.35 - Vector3.UP * 0.62 - outward * 0.55).normalized(), goal]
	if one.pose.hooks_left if i == 0 else one.pose.hooks_right:
		# Over the rim, the palm to the middle of it.
		var over := into * one.pose.rim - goal
		return [(Vector3(over.x, 0, over.z).normalized() - Vector3.UP * 0.55).normalized(), goal]
	if act == LiveMan.Do.CONTEST or one.pose.up:
		return [(forward - Vector3.UP * 0.25).normalized(), goal]
	return [((ball - goal).normalized() * 0.8 + forward * 0.3 - outward * 0.2).normalized(), goal]
