class_name LiveBody
extends SkeletonModifier3D
## Bends the skeleton of a LiveFigure: legs to where the feet are planted, the back into a stoop or a lean, and arms to where the
## hands are. Hands lead: the ball is drawn where the palms really got to. Wrists and elbows only go as far as real ones.

## From the wrist to the middle of the palm: along the hand, and out of it.
const ALONG := 0.088
const OUT := 0.034
## From the hip to the ankle, in metres.
const LEG := 0.98
## The way of a foot. When it lands it can be a little off, and that much it gives to the place where the foot stands.
class FootEase extends BseEase:
	func hand_over() -> Vector3:
		var off := Vector3(_off.x, 0, _off.z).limit_length(0.16)
		_off -= off
		_off_speed = Vector3(0, _off_speed.y, 0)
		_was += off
		return off


## The bones of a leg, and how each is turned from the way it goes.
class Thigh:
	var upper := -1
	var lower := -1
	var end := -1
	var upper_basis := Basis()
	var lower_basis := Basis()
	var end_basis := Basis()
	var toe := -1
	var toe_rest := Basis()
	var toe_axis := Vector3.RIGHT


## The same for an arm, and which way its fingers point and its palm looks, seen from the hand.
class Arm:
	var upper := -1
	var lower := -1
	var twist := -1
	var end := -1
	var collar := -1
	var upper_basis := Basis()
	var lower_basis := Basis()
	var twist_basis := Basis()
	var end_basis := Basis()
	var collar_basis := Basis()
	var fingers := Vector3.DOWN
	var normal := Vector3.RIGHT
	## The palm seen from the forearm, the middle of it from the wrist, and what takes a hand back from the way it points and looks.
	var palm := Vector3.RIGHT
	var grip := Vector3.ZERO
	var back := Basis()


## An arm as it was drawn: [elbow, wrist, hinge], what it hangs on, and how long its two parts are.
class Drawn:
	var arm: Array[Vector3] = []
	var start := Vector3.ZERO
	var held := Basis()
	var a := 0.0
	var b := 0.0
	var limit := 0.0
	var ends := Vector3.ZERO


## How all bones of a skeleton are turned.
class Pose:
	var at := PackedVector3Array()
	var turned: Array[Quaternion] = []
	var scaled := PackedVector3Array()

	func take(skeleton: Skeleton3D) -> void:
		var count := skeleton.get_bone_count()
		if at.size() != count:
			at.resize(count)
			turned.resize(count)
			scaled.resize(count)
		for bone in count:
			at[bone] = skeleton.get_bone_pose_position(bone)
			turned[bone] = skeleton.get_bone_pose_rotation(bone)
			scaled[bone] = skeleton.get_bone_pose_scale(bone)

	func put(skeleton: Skeleton3D) -> void:
		for bone in at.size():
			skeleton.set_bone_pose_position(bone, at[bone])
			skeleton.set_bone_pose_rotation(bone, turned[bone])
			skeleton.set_bone_pose_scale(bone, scaled[bone])


## A leg is never quite straight on the floor: this much of its length at most. A locked knee snaps when it bends again.
const LEG_LONG := 0.988
## From here on the heel helps.
const LEG_EASES := 0.945
## The hardest a foot in the air speeds up, in metres per second, per second.
const STEP_PUSH := 110.0
## From under the ankle to the ball of the foot, and back to the heel, in metres. And how far up a heel goes, in radians.
const BALL_AHEAD := 0.1325
const HEEL_BEHIND := 0.055
## A shoe bends this high over the floor, where the toes begin. That place stays where it is while the heel comes up.
const TOES_HIGH := 0.0336
const TIP_MOST := 0.95
## And how far a foot rolls back on its heel.
const TIP_BACK := 0.45
## Half a head with its face and hair, in metres.
const HEAD_THICK := 0.128
## His own hand stays this far from the middle of his head.
const OWN_HEAD := 0.21
## And this much of his arm is the least from his shoulder to a free hand.
const SHORTEST := 0.56
## And how near its own shoulder a hand without the ball comes, in metres.
const CLOSEST := 0.33
const DOWN_PUSH := 9000.0
const DOWN_FADES := 190.0
## The same for a man who dribbles: his arms go up and down all the time, and quick corrections would show as jerks.
const DOWN_PUSH_DRIBBLES := 1000.0
const DOWN_FADES_DRIBBLES := 60.0
const UNFOLDS_PUSH := 150.0
const UNFOLDS_FADES := 24.0
## A shoe seen from the ankle, in metres: how far it goes back and ahead, and half as wide as it is.
const SHOE_BACK := 0.04
const SHOE_AHEAD := 0.17
const SHOE_WIDE := 0.052
## The middle of a held ball is at least this far in front of his shoulders.
const HELD_AHEAD := 0.30
## Half as wide and half as deep as his trunk with a wrist beside it, and how near a wrist gets to its shoulder.
const TRUNK := Vector2(0.23, 0.19)
const SHOULDER_ROOM := 0.24
## A hand that does nothing hangs easier than that.
const WRIST_FREE := 0.62
## Where the hips are as he stands.
const HIPS := Vector3(0, 1.075, -0.03)
## How fast an arm swings, in radians a second.
const ARM_FAST := 19.0
## The hardest a wrist, a hand and an elbow speed up (metres or radians per second, per second), and how fast jumps fade.
const WRIST_PUSH := 60.0
const WRIST_PUSH_BALL := 80.0
const MEETS := 84.0
## No hand speeds up or brakes harder than this, whatever pushes it.
const HARDEST := 86.0
## A hand that is far from the ball it should be on hurries, this much harder. Sooner on a dribble, which is quick anyway.
const HURRIES := 1.45
## The arms of a passer stop this much harder than they swing: they are nearly straight by then.
const THROWN := 1.2
## The same for the upper arm and the forearm as they turn, in radians.
const TURNS_HARD: Array[float] = [90.0, 120.0]
## How hard a hand changes the way it goes round a ball, in the same.
## The longest picture, in seconds of the game, that arms are followed through.
const LONG := 0.12
const SIDES_HARD := 220.0
## And how hard the last bit of its way to the ball is.
const JOINS_HARD := 60.0
const JOINS_MOST := 0.10
## How fast an arm that got past what its joints allow comes back, in radians per second.
const STOPS := 4.0
## How hard a wrist comes back from what its joints don't allow, and an elbow goes round, per second and per second.
## From the bones of a hand, a finger and a forearm (at the wrist and at the elbow) to the skin, in metres.
const SKIN_PALM := 0.011
## How fast the ball moves between two hands to where they have it together.
const ROLLS := 1.6
const SKIN_FINGER := 0.0085
const SKIN_ARM := Vector2(0.026, 0.040)
## How much room a free hand leaves a ball that comes past, and how hard it gets out of its way.
const LETS_BY := 0.055
const LETS_HARD := 70.0
## And how hard it goes back from where a ball pushed it.
const SHOVED_HARD := 60.0
## How fast a hand goes round a ball, in radians per second.
const ROUND_BALL := 15.0
const GIVES_HARD := 50.0
const POLES_HARD := 250.0
## The forearm rolls no faster than this, in radians a second. A nearly straight elbow has no side of its own that could be trusted.
const ROLLS_FASTEST := 12.0
## How far the toes of a foot on the floor point in or out from his hips before it turns with them, in radians.
const TOES_IN := 0.45
const TOES_OUT := 0.80
const FADES_BALL := 26.0
const HAND_PUSH := 420.0
const ELBOW_PUSH := 260.0
const FADES := 15.0
## An elbow or a knee folds this far, in radians.
const FOLDS := PI - 0.55
## Where an elbow can go round the line from the shoulder to the hand, from where it was, in radians.
const TRIES: Array[float] = [0.0, -0.05, 0.05, -0.18, 0.18, -0.5, 0.5, -1.1, 1.1]

## What a player's arms can do. The limits are a little inside of what BseJoints calls real: a hand that would need more doesn't get there.
static var can := BseArm.new()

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
## How much further out in front of his chest a ball in both hands is drawn than the engine has it: he leans over it, and arms need room.
var ahead := Vector3.ZERO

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
var _wrists: Array[BseEase] = [BseEase.new(), BseEase.new()]
## How much the rule that a free arm stays in front of him counts now.
var _front: Array[float] = [1.0, 1.0]
## How much lower a man who guards the ball has his hips, in metres (recorded: 0.70 of his legs over his ankles).
const DEEP := 0.115
var _ends: Array[BseFollow] = [BseFollow.new(), BseFollow.new()]
var _turns: Array[BseTurn] = [BseTurn.new(), BseTurn.new(), BseTurn.new(), BseTurn.new()]
## Which side of the ball each palm is on, seen from the ball. A hand goes round it, it never jumps to the other side.
var _sides: Array[BseTurn] = [BseTurn.new(), BseTurn.new()]
# The arms as they were drawn, for hands that then go to where the ball is.
var _drawn: Array[Drawn] = [null, null]
## Which way each elbow folds, seen from the chest.
var _hinges: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _fores: Array[Vector3] = [Vector3.DOWN, Vector3.DOWN]
## Which way the fingers of each hand point, seen from his chest.
var _pointed: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _lasts: Array[LiveWrist] = [LiveWrist.new(), LiveWrist.new()]
var _joins: Array[BseFollow] = [BseFollow.new(), BseFollow.new()]
# How far each foot is turned on its ball because the hip over it has come round.
var _swivel: Array[float] = [0.0, 0.0]
var _harder := 1.0
# Where each palm was beside the ball in the last picture.
var _shoved: Array[BseFollow] = [BseFollow.new(), BseFollow.new()]
var _beside_ball: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _lets: Array[BseFollow] = [BseFollow.new(), BseFollow.new()]
# How far from where the engine has it the ball is drawn, once the hands are where they are.
var _off_now := Vector3.ZERO
# Where the ball, both palms and the engine's ball were in the last picture, in the world.
var _ball_was := Vector3.INF
var _palms_were: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _engine_had := Vector3.ZERO
# What the joints keep a hand on the ball from, and where its elbow is, both seen from the chest.
var _gives: Array[BseFollow] = [BseFollow.new(), BseFollow.new()]
var _poles: Array[BseTurn] = [BseTurn.new(), BseTurn.new()]
var _folded: Array[Vector3] = [Vector3.RIGHT, Vector3.RIGHT]
var _blades: Array[BseFollow] = [BseFollow.new(), BseFollow.new()]
var _slides: Array[BseEase] = [BseEase.new(), BseEase.new()]
var _hands: Array[BseEase] = [BseEase.new(), BseEase.new()]
var _elbows: Array[BseEase] = [BseEase.new(), BseEase.new()]
var _feet: Array[FootEase] = [FootEase.new(), FootEase.new()]
var _stood := [true, true]

## Every joint in degrees after the last picture, for tests that ask for it.
var measures: BseJoints
var _fingers: HandFingers
var measured := {}
## How abruptly the arms moved for this picture, for tests that ask for it.
var track: BseSmooth
var jerks := {}

var _pelvis := -1
var _spine := -1
var _chest := -1
var _neck := -1
var _head := -1
var _thigh: Array[Thigh] = []
var _arm: Array[Arm] = []
## How far round each elbow is from where it hangs, and the time since the last picture.
var _chest_rest := Basis()
var _round: Array[float] = [0.0, 0.0]
## How much of the game went by since he was last bent, in seconds. What he does and how his arms get there keep the same time,
## however long a picture takes, in a replay and at any speed.
var passes := 0.0
## All his bones as they were worked out last, in which picture and where he stood.
var _found := Pose.new()
var _found_in := -1
var _found_at := Transform3D.IDENTITY
## Where his skeleton stands in this picture. The skeleton itself can't be asked for it from another core.
var _stands := Transform3D.IDENTITY
## His bones as the animation has them, while they are worked out ahead.
var _animated := Pose.new()
## Where he is solid, and how far he is pushed aside by others.
var solid: LiveSolid
## His own trunk and thighs in his clothes, how far an elbow goes round to stay out of them, and how far a held ball has to go ahead for it.
var own: BseOwnBody
var _swerves: Array[float] = [0.0, 0.0]
## How far each foot goes round his other shoe, along the floor.
var _past: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
## How far his hips go ahead, or back, to have his weight over his feet.
var _weighs := BseSpring.new()
var _falls_out := [0.0, 0.0]
## How far each elbow is turned down and each hand let down for that now: both go there and back, and never in one picture.
var _downs: Array[BseSpring] = [BseSpring.new(), BseSpring.new()]
var _unfolds: Array[BseSpring] = [BseSpring.new(), BseSpring.new()]
var _was_off := 0.0
var _clears: Array[BseSpring] = [BseSpring.new(), BseSpring.new()]
var _crowded := 0.0
var _crowds := 0.0
## For measuring: whether he minds his own body, whether it is looked at, and how deep each arm is in it (see BseOwnBody.deepest).
static var minds_himself := true
static var looks_inside := false
var inside_himself: Array = [[0.0, -1], [0.0, -1]]
var _time := 0.016
## How late each hand is for the ball, 0 to 1.
var _late: Array[float] = [0.0, 0.0]
var _hurry: Array[float] = [0.0, 0.0]
## How much each hand goes first and its elbow after it, 0 to 1.
var _leads: Array[float] = [0.0, 0.0]
var _head_turn := 0.0
var _sunk := 0.0
var _sinks := LiveGlide.new()
var _shoulder := 1.4


func set_up(skeleton: Skeleton3D, _rest: Dictionary) -> void:
	_pelvis = skeleton.find_bone("pelvis")
	_spine = skeleton.find_bone("spine")
	_chest = skeleton.find_bone("chest")
	_neck = skeleton.find_bone("neck")
	_head = skeleton.find_bone("head")
	_fingers = HandFingers.new(skeleton)
	# A head as big as it is with the face and the hair, or two men who bend forward put their faces into each other.
	var solid_body := BseParts.BODY.duplicate()
	solid_body["head"] = ["head", "head", HEAD_THICK]
	solid = LiveSolid.new(skeleton, solid_body)
	# Ten men in a small place: they make room a little earlier.
	solid.skin = 0.085
	solid.heads_apart = 0.07
	solid.ahead = 0.11
	solid.sooner = 0.24
	solid.most = [0.34, 0.34, 0.30, 0.30, 0.20]
	_chest_rest = skeleton.get_bone_global_rest(_chest).basis.orthonormalized().inverse()
	for side: String in ["_L", "_R"]:
		var rest := func(name: String) -> Transform3D: return skeleton.get_bone_global_rest(skeleton.find_bone(name + side))
		var hip: Vector3 = rest.call("thigh").origin
		var knee: Vector3 = rest.call("shin").origin
		var ankle: Vector3 = rest.call("foot").origin
		var leg := Thigh.new()
		leg.upper = skeleton.find_bone("thigh" + side)
		leg.lower = skeleton.find_bone("shin" + side)
		leg.end = skeleton.find_bone("foot" + side)
		leg.upper_basis = BseLimb.frame((knee - hip).normalized(), Vector3.RIGHT).inverse() * rest.call("thigh").basis
		leg.lower_basis = BseLimb.frame((ankle - knee).normalized(), Vector3.RIGHT).inverse() * rest.call("shin").basis
		leg.end_basis = rest.call("foot").basis
		leg.toe = skeleton.find_bone("toe" + side)
		leg.toe_rest = skeleton.get_bone_rest(skeleton.find_bone("toe" + side)).basis
		leg.toe_axis = (rest.call("toe").basis.inverse() * Vector3.RIGHT).normalized()
		_thigh.append(leg)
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
		var arm := Arm.new()
		arm.upper = skeleton.find_bone("upper_arm" + side)
		arm.lower = skeleton.find_bone("forearm" + side)
		arm.twist = skeleton.find_bone("twist" + side)
		arm.end = skeleton.find_bone("hand" + side)
		arm.upper_basis = BseLimb.frame((elbow - shoulder).normalized(), hinge).inverse() * rest.call("upper_arm").basis
		arm.lower_basis = BseLimb.frame((wrist - elbow).normalized(), hinge).inverse() * rest.call("forearm").basis
		arm.twist_basis = BseLimb.frame((wrist - elbow).normalized(), hinge).inverse() * rest.call("twist").basis
		arm.end_basis = BseLimb.frame((wrist - elbow).normalized(), hinge).inverse() * hand.basis
		arm.collar = skeleton.find_bone("clavicle" + side)
		arm.collar_basis = skeleton.get_bone_global_rest(_chest).basis.inverse() * rest.call("clavicle").basis
		arm.fingers = hand.basis.inverse() * fingers
		arm.normal = hand.basis.inverse() * normal
		arm.palm = BseLimb.frame((wrist - elbow).normalized(), hinge).inverse() * normal
		arm.grip = arm.fingers * ALONG + arm.normal * OUT
		arm.back = BseArm.pair(arm.fingers, arm.normal).inverse()
		_arm.append(arm)


## The picture has jumped to another moment: nothing of where his limbs were counts any more, and no arm flies there from it.
func cut() -> void:
	for i in 2:
		for one: Array in [_wrists, _slides, _hands, _elbows]:
			one[i] = BseEase.new()
		for one: Array in [_ends, _lasts, _joins, _shoved, _lets, _gives, _blades]:
			one[i] = LiveWrist.new() if one == _lasts else BseFollow.new()
		_sides[i] = BseTurn.new()
		_poles[i] = BseTurn.new()
		_drawn[i] = null
		_pointed[i] = Vector3.ZERO
		missed[i] = Vector3.ZERO
		_late[i] = 0.0
		_hurry[i] = 0.0
		_leads[i] = 0.0
		_aside_ball[i] = Vector3.ZERO
		solid.aside[i] = Vector3.ZERO
		_swerves[i] = 0.0
		_downs[i].reset()
		_unfolds[i].reset()
		_clears[i].reset()
		_past[i] = Vector2.ZERO
	_crowded = 0.0
	_weighs.reset()
	for i in _turns.size():
		_turns[i] = BseTurn.new()
	ahead = Vector3.ZERO
	_off_now = Vector3.ZERO
	_ball_was = Vector3.INF


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null or figure == null or figure.pose == null or figure.shape() == null:
		return
	# The engine often asks twice in one picture, and LiveCores has him done before it asks. Nothing has changed by then, so he stands as
	# he was worked out.
	_stands = skeleton.global_transform
	if passes <= 0.0 and _found_in == Engine.get_process_frames() and _found_at == _stands:
		_found.put(skeleton)
		return
	_work_out(skeleton)


## Whether where the ball is pushed to, by whoever was worked out before him in this picture, matters to him.
func minds_ball() -> bool:
	return (figure.pose.has_ball and figure.sits <= 0.5) or _near_ball() or not _shoved[0].at.is_zero_approx() or not _shoved[1].at.is_zero_approx()


## Before he is worked out on any core: what can only be asked on the first one. False when he has to wait for the engine.
func gets_ready() -> bool:
	if figure.pose == null or figure.shape() == null or measures or track:
		return false
	_stands = figure.skeleton.global_transform
	return true


## Works him out now, and leaves his bones as the animation has them. The engine puts him into the pose when it is his turn.
func work_ahead() -> void:
	var skeleton := figure.skeleton
	_animated.take(skeleton)
	_work_out(skeleton)
	_animated.put(skeleton)


func _work_out(skeleton: Skeleton3D) -> void:
	var out := _stands
	var size := figure.shape().even
	var into := out.affine_inverse()
	_time = passes
	passes = 0.0
	if _time > LONG:
		# Nobody saw where his arms went in so long a picture: they are where they belong.
		cut()
	for i in 2:
		if _time > 0.0:
			_late[i] = move_toward(_late[i], maxf(figure.hand_ball[i], figure.meets * figure.hand_share[i]) * smoothstep(0.04, 0.12, missed[i].length()), _time * 15.0)
			var far := missed[i].length()
			_hurry[i] = move_toward(_hurry[i], 0.0 if _threw() else figure.hand_ball[i] * (smoothstep(0.10, 0.18, far) if figure.pose.dribbles else smoothstep(0.20, 0.30, far)), _time * 15.0)
	_trunk(skeleton, size, _time)
	if figure.falls > 0.0:
		_lie_down(skeleton, into)
	_sink_to_feet(skeleton, size)
	for i in 2:
		_leg(skeleton, i, into, size)
	own.measure(skeleton, out)
	_room_in_front(skeleton, into)
	for i in 2:
		_reach(skeleton, i, out, into, size)
	_onto_ball(skeleton, out, into)
	_crowds = 0.0
	for i in 2:
		_no_jolt(skeleton, i, out)
	_crowded = clampf(_crowded + clampf(_crowds * 12.0 - _crowded, -0.3, 1.2) * _time, 0.0, 0.14)
	_off_now = _find_off()
	if figure.pose.has_ball and figure.sits <= 0.5:
		_off_now = _out_of_hands(skeleton, out, into, _off_now, size)
	else:
		_ball_was = Vector3.INF
	if figure.pose.has_ball and figure.sits <= 0.5 and figure.takes_ball.is_valid() and figure.hand_ball[0] * figure.hand_share[0] + figure.hand_ball[1] * figure.hand_share[1] > 0.0:
		figure.takes_ball.call(ball_off())
	_out_of_ball()
	var holds := figure.pose.has_ball and figure.sits <= 0.5
	var by := not holds and _near_ball()
	var ball := into * (figure.ball_at + (ball_off() if holds else figure.ball_aside))
	for i in 2:
		var on := figure.hand_ball[i] * figure.hand_share[i]
		var touches := holds and on > 0.05
		_fingers.fold(skeleton, i, touches, ball, Ball.RADIUS / size, _time, 0 if touches else (LiveGesture.HOOKED if (figure.pose.hooks_left if i == 0 else figure.pose.hooks_right) else (figure.shown[i][3] if figure.shown[i] else 0)), not touches and (by or holds))
		if holds or by or not _shoved[i].at.is_zero_approx():
			_keep_off(skeleton, i, out, ball, size, touches)
		clear[i] = _fingers.clear[i] * size if touches else 1.0
		var deep := 0.008 - clear[i]
		if deep > 0.0:
			var way := out.basis * (skeleton.get_bone_global_pose(_arm[i].end).basis * _fingers.way_out[i])
			_aside_ball[i] = (_aside_ball[i] + way.normalized() * minf(deep, _time * (1.4 if deep < 0.015 else 3.0))).limit_length(0.12)
		else:
			# Once it is round, the palm goes back to the ball. Bent fingers touch it from far away too, so they don't count.
			_aside_ball[i] = _aside_ball[i].move_toward(Vector3.ZERO, _time * 0.25)
		_room[i] = clampf(_room[i] + (0.0075 - clear[i]) * minf(_time * 20.0, 0.5), 0.0, 0.025) if touches and on >= 1.0 else 0.0
	if looks_inside:
		for i in 2:
			var palm := skeleton.get_bone_global_pose(_arm[i].end)
			inside_himself[i] = own.deepest(skeleton.get_bone_global_pose(_arm[i].upper).origin, skeleton.get_bone_global_pose(_arm[i].lower).origin, palm.origin, palm.origin + palm.basis.orthonormalized() * _arm[i].fingers * 0.09)
	if measures:
		measured = measures.measure()
	# Whoever sits on the bench touches nobody.
	if figure.sits < 1.0 or solid.parts.is_empty():
		solid.measure(_time, out)
		solid.give_way(_time, [figure.hand_ball[0] > 0.5, figure.hand_ball[1] > 0.5])
	_found.take(skeleton)
	_found_in = Engine.get_process_frames()
	_found_at = out
	if track and _time > 0.0:
		jerks = track.step(_time)


# --- Back, hips and head ---

func _spin(skeleton: Skeleton3D, bone: int, by: Basis) -> void:
	var pose := skeleton.get_bone_global_pose(bone).basis.orthonormalized()
	var parent := skeleton.get_bone_parent(bone)
	var over := skeleton.get_bone_global_pose(parent).basis.orthonormalized() if parent >= 0 else Basis()
	skeleton.set_bone_pose_rotation(bone, (over.inverse() * by * pose).get_rotation_quaternion())


## Whoever stands has his weight between his heels and his toes, or he would fall. How far his hips go for that, in metres: seen in the last
## picture, and on top of what they went already. Only who runs, jumps or is down is carried by something else.
func _over_his_feet(time: float) -> float:
	if not minds_himself or solid.parts.is_empty():
		return 0.0
	var goes := Vector3.ZERO
	if figure.falls <= 0.0 and figure.sits <= 0.0 and not figure.aloft and figure.pose.act != LiveMan.Do.SHOOT:
		var off := solid.off_balance(Vector3(sin(figure.hips), 0, cos(figure.hips)))
		var still := 1.0 - smoothstep(1.0, 2.5, figure.pose.speed.length())
		# A little inside of it, and then it stays: half a shoe is room to sway.
		# And he sees it coming: where it will be in a tenth of a second counts.
		var soon := minf(off, off + (off - _was_off) / maxf(time, 0.008) * 0.06) if off < 0.0 else off
		_was_off = off
		goes.z = clampf(_weighs.at.z * 0.97 - maxf(soon, -0.25) * 1.2, -0.10, 0.24) * still
	_weighs.step(goes, time, 420.0, 40.0)
	return _weighs.at.z


func _trunk(skeleton: Skeleton3D, size: float, delta: float) -> void:
	var one := figure
	var legs := one.shape().legs
	var at := skeleton.get_bone_pose_position(_pelvis)
	# On the move his hips and back do what they do in the recordings, and in a shot too.
	var body := one.motion.trunk
	var moves := one.motion.weight
	var calm := 1.0 - moves
	if moves > 0.0:
		var leans := maxf(sin(body[4] + body[7]) - 0.35, 0.0)
		at = at.lerp((HIPS + Vector3(body[0], body[1], body[2] - 0.25 * leans) * LEG) * legs, moves)
		for bone: int in [_pelvis, _spine, _chest]:
			skeleton.set_bone_pose_rotation(bone, skeleton.get_bone_pose_rotation(bone).slerp(skeleton.get_bone_rest(bone).basis.get_rotation_quaternion(), moves))
	var shot := one.shot_body
	var shoots := one.drive
	var flies := one.flies
	# A pass and a jump for the ball bend and turn his back as recorded, like a shot.
	var bends_by := maxf(maxf(shoots, flies), one.throws)
	var turns_by := maxf(maxf(shoots, lerpf(0.5, 1.0, one.slams) * flies), one.throws)
	at.y -= (0.24 * one.bend + 0.30 * one.stoop) * legs + one.spread * (1.0 - minf(one.bend, 1.0))
	# Bent over with his hands on his knees he breathes with his whole back.
	var rests := smoothstep(0.0, 1.0, one.rests) * calm
	at.y -= 0.075 * rests * legs
	at.z -= 0.17 * rests * legs
	at.y += 0.088 * one.tall * calm * legs
	at.z += 0.030 * one.tall * calm * legs
	# Up on his toes all of him rises, and he leans with it.
	at.y += sin(0.6 * one.toes) * 0.145 * legs
	at.z += 0.05 * one.toes * legs
	# In front of the man with the ball the recorded players sit deeper than on any of their other steps, and lean over it.
	at.y -= DEEP * one.deep * legs
	at.z -= 0.035 * one.deep * legs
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
	# A bump gets his chest first, and his hips go with it a little.
	var thrown := one.reel.rotated(one.hips)
	at.x += (sin(way.x) * 0.9 + sin(thrown.x) * 0.25) * legs
	at.z += (sin(way.y) * 0.9 + sin(thrown.y) * 0.25) * legs
	at.y -= 0.12 * one.reels * thrown.length() * legs
	way += thrown * 0.6
	if one.sits > 0.0:
		var down := smoothstep(0.0, 1.0, one.sits)
		at.y = lerpf(at.y, 0.585 / size + one.shape().floor_height(), down)
		at.z = lerpf(at.z, -0.02, down)
	at += _stands.basis.inverse() * solid.aside[4]
	at.z += _over_his_feet(delta) / size
	# On the rim his hips swing out from under his shoulders.
	var dangles := one.dangles.rotated(one.hips)
	at += Vector3(sin(dangles.x), (2.0 - cos(dangles.x) - cos(dangles.y)) * 0.5, sin(dangles.y)) * 0.52 * legs
	skeleton.set_bone_pose_position(_pelvis, at)
	var tilt := Basis(Vector3.RIGHT, way.y * 1.0 + 0.60 * rests + 0.10 * one.deep - 0.20 * one.tall * calm + 0.14 * one.bend * (1.0 - shoots) + 0.45 * one.stoop + one.leans_over * one.sits + body[4] * moves + shot[1] * bends_by) * Basis(Vector3.BACK, -way.x) * Basis(Vector3.RIGHT, -dangles.y) * Basis(Vector3.BACK, dangles.x)
	# Hips one way, shoulders the other.
	var yaw := one.swing * 0.17 * one.strides * calm
	var roll := one.sway * 0.035 + one.swing * 0.05 * one.strides * calm + one.shift * 0.5
	tilt = tilt * Basis(Vector3.RIGHT, (0.46 * one.hunch + 0.10 * one.handling) * calm)
	var turns := shot[3] * turns_by
	_spin(skeleton, _pelvis, Basis(Vector3.UP, one.coil * 0.25 - yaw + body[3] * moves + turns) * tilt * Basis(Vector3.BACK, roll + body[5] * moves))
	var bent := 0.10 * one.bend * (1.0 - shoots) + 0.07 * one.hunch * calm + 0.42 * one.stoop + one.sink * 1.1 * (1.0 - 0.5 * moves) + one.strides * 0.07 * calm - 0.07 * one.arch * (1.0 - shoots) + one.breath * 0.012 + one.nods * 0.5
	# Over a dribble he folds at the hips and keeps his chest up.
	bent -= 0.20 * one.handling * calm
	# What the recordings add is shared by the lower and the upper back.
	var turns_back := (body[6] * moves + shot[4] * turns_by) * 0.5
	var bends_back := (body[7] * moves + shot[2] * bends_by) * 0.5
	var tips_back := (body[8] * moves + shot[5] * maxf(maxf(shoots, 0.7 * flies), one.throws) + one.tipped) * 0.5
	bends_back += thrown.y * 0.30 + rests * (0.16 + 0.035 * one.breath)
	tips_back -= thrown.x * 0.30
	_spin(skeleton, _spine, Basis(Vector3.UP, one.twist * 0.42 + one.coil * 0.35 + yaw * 1.2 + turns_back) * Basis(Vector3.BACK, tips_back - roll * 0.8) * Basis(Vector3.RIGHT, bent + bends_back))
	_spin(skeleton, _chest, Basis(Vector3.UP, one.twist * 0.46 + one.coil * 0.40 + yaw * 1.0 + turns_back) * Basis(Vector3.BACK, tips_back - roll * 0.5) * Basis(Vector3.RIGHT, bent * 0.7 + bends_back))
	# He watches the ball as far as his neck turns.
	var head := skeleton.get_bone_global_pose(_head)
	var to := _stands.affine_inverse() * one.watch - head.origin
	var turn := clampf(angle_difference(one.twist * 0.88 + one.coil, atan2(to.x, to.z)), -1.15, 1.15)
	if to.length() < 0.5:
		turn = 0.0
	_head_turn = lerpf(_head_turn, turn, 1.0 - exp(-delta * 7.0))
	var nod := clampf(-atan2(to.y, maxf(Vector2(to.x, to.z).length(), 0.3)) * 0.6, -0.55, 0.45) - (bent * 0.8 + 0.3 * one.stoop + 0.2 * one.hunch * calm) - (body[4] + body[7]) * 0.75 * moves - (shot[1] + shot[2]) * 0.8 * bends_by
	nod = clampf(nod, -1.05, 0.6)
	_spin(skeleton, _neck, Basis(Vector3.UP, _head_turn * 0.4) * Basis(Basis(Vector3.UP, one.twist + one.coil) * Vector3.RIGHT, nod * 0.45))
	_spin(skeleton, _head, Basis(Vector3.UP, _head_turn * 0.5) * Basis(Basis(Vector3.UP, one.twist + one.coil + _head_turn) * Vector3.RIGHT, nod * 0.55))
	# Loose arms: they stay behind when he starts or stops, and hang in front of him with bent elbows while the game is on.
	var late := one.drag.rotated(one.hips)
	for i in 2:
		var out := 1.0 if i == 0 else -1.0
		var live := one.alert * (1.0 - one.strides) * (1.0 if one._move == "stand" else 0.0) * calm
		var own := 0.8 + 0.4 * fmod(one.id * 0.37 + i * 0.5, 1.0)
		_turn_bone(skeleton, _arm[i].upper, Basis(Vector3.RIGHT, late.y * lerpf(0.35, 0.06, one.strides) - 0.16 * live * own + one.breath * 0.02) * Basis(Vector3.BACK, late.x * -0.3 * (1.0 - one.strides) + out * (0.08 * live + one.sink * 0.3)))
		_turn_bone(skeleton, _arm[i].lower, Basis(Vector3.RIGHT, late.y * 0.4 * (1.0 - one.strides) - live * own * (0.62 + 0.05 * one.sway)))
		if one.guarding > 0.0:
			# The pose has his right hand up. Some hold their hands wide, others in front of them.
			var up := (one.guards + 1.0) * out * calm * one.guarding
			_turn_bone(skeleton, _arm[i].upper, Basis(Vector3.RIGHT, -0.20 * up) * Basis(Vector3.BACK, out * (-0.05 + 0.12 * (one.id % 4)) * one.guarding * calm))
			_turn_bone(skeleton, _arm[i].lower, Basis(Vector3.RIGHT, -0.14 * up))
		if one.helps > 0.0:
			# Away from the ball his elbows are bent, his hands open in front of him and a little apart, ready for a pass.
			var much := smoothstep(0.0, 1.0, one.helps) * calm
			_turn_bone(skeleton, _arm[i].upper, Basis(Vector3.BACK, out * (0.05 + 0.10 * own - 0.08) * much) * Basis(Vector3.RIGHT, -0.16 * own * much))
			var fore := (skeleton.get_bone_global_pose(_arm[i].end).origin - skeleton.get_bone_global_pose(_arm[i].lower).origin).normalized()
			_turn_bone(skeleton, _arm[i].lower, Basis(Vector3.RIGHT, -0.42 * own * much) * Basis(fore, out * HELP_TURNS * much))
	if moves > 0.0:
		_swing_arms(skeleton, moves * (1.0 - 0.6 * one.reels))
	elif one.walk > 0.0:
		for i in 2:
			var swing := sin(TAU * (one.phase + 0.5 * i + 0.30)) * 0.30 * one.walk
			_turn_bone(skeleton, _arm[i].upper, Basis(Vector3.RIGHT, swing))
			_turn_bone(skeleton, _arm[i].lower, Basis(Vector3.RIGHT, -0.18 * one.walk + minf(-swing, 0.0) * -0.5 * -1.0))
	if one.reels > 0.0:
		# Arms out for his balance, the one across from where he is going further.
		for i in 2:
			var out := 1.0 if i == 0 else -1.0
			var further := 1.0 - 1.6 * thrown.x * out
			_turn_bone(skeleton, _arm[i].upper, Basis(Vector3.BACK, out * 0.34 * one.reels * clampf(further, 0.2, 1.3)) * Basis(Vector3.RIGHT, (0.05 - 0.6 * thrown.y) * one.reels))
			_turn_bone(skeleton, _arm[i].lower, Basis(Vector3.RIGHT, -1.05 * one.reels))


## Arms that have nothing else to do swing like in the recordings.
func _swing_arms(skeleton: Skeleton3D, much: float) -> void:
	var held := skeleton.get_bone_global_pose(_chest).basis.orthonormalized() * _chest_rest
	var arms := figure.motion.arms
	# The faster he runs, the more his elbows stay at a right angle and the further his arms swing: from the hip up to the chest.
	var runs := smoothstep(2.4, 5.5, figure.pose.speed.length()) * (1.0 - absf(figure.motion.sideways))
	for i in 2:
		var upper := Vector3(arms[i * 6], arms[i * 6 + 1], arms[i * 6 + 2]).normalized()
		var lower := Vector3(arms[i * 6 + 3], arms[i * 6 + 4], arms[i * 6 + 5]).normalized()
		if runs > 0.0:
			var ahead_by := atan2(upper.z, -upper.y)
			var folds := upper.angle_to(lower)
			ahead_by += runs * (0.15 + 0.40 * ahead_by)
			folds = lerpf(folds, clampf(folds, 1.45, 1.72) + 0.45 * maxf(ahead_by, 0.0), runs)
			upper = Vector3(upper.x, -cos(ahead_by), sin(ahead_by)).normalized()
			lower = Vector3(lower.x * lerpf(1.0, 0.75, runs), -cos(ahead_by + folds), sin(ahead_by + folds)).normalized()
		upper = held * upper
		lower = held * lower
		var hinge := upper.cross(lower)
		if hinge.length() < 0.08:
			continue
		hinge = hinge.normalized()
		for part: Array in [[_arm[i].upper, upper, _arm[i].upper_basis], [_arm[i].lower, lower, _arm[i].lower_basis]]:
			var bone: int = part[0]
			var now := skeleton.get_bone_global_pose(bone).basis.orthonormalized().get_rotation_quaternion()
			var to := (BseLimb.frame(part[1], hinge) * (part[2] as Basis)).orthonormalized().get_rotation_quaternion()
			_aim(skeleton, bone, Basis(now.slerp(to, much)))


## His hips and his back in a fall. What he did before fades out.
func _lie_down(skeleton: Skeleton3D, into: Transform3D) -> void:
	var one := figure
	var much := smoothstep(0.0, 1.0, one.falls)
	var now := one.fallen
	var forward := Vector3(sin(one.hips), 0, cos(one.hips))
	# What he sits and lies on is as thick for a tall man as for a short one, but for his weight.
	var up := now[LiveFall.UP]
	up = lerpf(up, up * one.shape().legs, smoothstep(0.14, 0.40, up))
	var goal := into * (Vector3(one.place.x, one.high + up, one.place.y) + forward * now[LiveFall.AHEAD] * one.shape().legs)
	var bone: int = _pelvis
	skeleton.set_bone_pose_position(bone, skeleton.get_bone_pose_position(bone).lerp(goal, much))
	var bends := [["pelvis", now[LiveFall.PITCH], _pelvis], ["spine", now[LiveFall.PITCH] + now[LiveFall.BACK] * 0.5, _spine], ["chest", now[LiveFall.PITCH] + now[LiveFall.BACK], _chest], ["neck", now[LiveFall.PITCH] + now[LiveFall.BACK] + now[LiveFall.NECK] * 0.5, _neck], ["head", now[LiveFall.PITCH] + now[LiveFall.BACK] + now[LiveFall.NECK], _head]]
	# On his side the back bends up from the floor, and the head stays nearly upright.
	var rolls := {"pelvis": 1.0, "spine": 0.92, "chest": 0.80, "neck": 0.55, "head": 0.35}
	for part: Array in bends:
		var turn := Basis(Vector3.UP, one.wrench * 0.5 + (_head_turn * 0.5 if part[0] in ["neck", "head"] else 0.0)) * Basis(Vector3.BACK, now[LiveFall.ROLL] * rolls[part[0]])
		var to := (turn * Basis(Vector3.RIGHT, part[1]) * skeleton.get_bone_global_rest(part[2]).basis.orthonormalized()).get_rotation_quaternion()
		var was := skeleton.get_bone_global_pose(part[2]).basis.orthonormalized().get_rotation_quaternion()
		_aim(skeleton, part[2], Basis(was.slerp(to, much)))


## How far a waiting defender's palms turn in, in radians: nobody stands there with his palms up.
const HELP_TURNS := 0.9


func _turn_bone(skeleton: Skeleton3D, bone: int, by: Basis) -> void:
	var pose := skeleton.get_bone_global_pose(bone).basis.orthonormalized()
	_aim(skeleton, bone, by * pose)


func _aim(skeleton: Skeleton3D, bone: int, basis: Basis) -> void:
	var parent := skeleton.get_bone_parent(bone)
	var over := skeleton.get_bone_global_pose(parent).basis.orthonormalized() if parent >= 0 else Basis()
	skeleton.set_bone_pose_rotation(bone, (over.inverse() * basis).get_rotation_quaternion())


# --- Legs and arms ---

## A foot in the air goes past his other shoe, never through it, and lands beside it. Where it landed it stays.
func _past_his_shoe(i: int, size: float) -> void:
	var foot := figure.feet[i]
	if foot.is_down or figure.falls > 0.0 or not minds_himself:
		return
	var other := figure.feet[1 - i]
	var long := size * figure.shape().feet
	var turned := foot.yaw + _swivel[i]
	var on := Vector2(sin(turned), cos(turned)) * long
	turned = other.yaw + _swivel[1 - i]
	var with := Vector2(sin(turned), cos(turned)) * long
	# As far as others push his legs aside, that counts too.
	var pushed := solid.aside[3 - i] - solid.aside[2 + i]
	# A foot that turns on the floor turns on its ball.
	var own_at := foot.at + (Vector2(sin(foot.yaw), cos(foot.yaw)) * long - on) * BALL_AHEAD
	var there := other.at + (Vector2(sin(other.yaw), cos(other.yaw)) * long - with) * BALL_AHEAD + _past[1 - i] + Vector2(pushed.x, pushed.z)
	# Out to his own side, whatever side of the other one it is on now.
	var out := Vector2(cos(figure.hips), -sin(figure.hips)) * (1.0 if i == 0 else -1.0)
	var goes := LiveBody.beside(own_at, on, there, with, out, 2.0 * SHOE_WIDE * long) - own_at
	var high := smoothstep(0.20, 0.12, absf(foot.lift - other.lift))
	_past[i] = _past[i].move_toward(goes.limit_length(0.22) * high, _time * (5.0 if goes != Vector2.ZERO else 0.8))


## Where a shoe has room beside another one, with this much from middle to middle. on and with are the ways they point, out is the side it
## belongs on.
static func beside(at: Vector2, on: Vector2, there: Vector2, with: Vector2, out: Vector2, room: float) -> Vector2:
	for turn in 5:
		var ends := Geometry2D.get_closest_points_between_segments(at - on * SHOE_BACK, at + on * SHOE_AHEAD, there - with * SHOE_BACK, there + with * SHOE_AHEAD)
		var gap := ends[0] - ends[1]
		var deep := room - gap.length()
		if deep < 0.002:
			break
		# Once it is on its own side the nearest way out is right, and until then across.
		at += (gap.normalized() if gap.dot(out) > 0.02 else out) * deep
	return at



func _leg(skeleton: Skeleton3D, i: int, into: Transform3D, size: float) -> void:
	var parts := _thigh[i]
	var foot := figure.feet[i]
	var start := skeleton.get_bone_global_pose(parts.upper).origin
	var a := (skeleton.get_bone_rest(parts.lower).origin).length()
	var b := (skeleton.get_bone_rest(parts.end).origin).length()
	_turn_foot(i)
	var yaw := foot.yaw + _swivel[i]
	var forward := Vector3(sin(yaw), 0, cos(yaw))
	_past_his_shoe(i, size)
	var flat := Vector3(foot.at.x + _past[i].x, figure.high + foot.lift, foot.at.y + _past[i].y) + (Vector3(sin(foot.yaw), 0, cos(foot.yaw)) - forward) * BALL_AHEAD * size * figure.shape().feet
	var tip := foot.tip
	var aside := into.basis * solid.aside[2 + i]
	var goal := into * (flat + _ankle(tip, forward) * size * figure.shape().feet) + aside
	var flat_at := into * (flat + _ankle(0.0, forward) * size * figure.shape().feet) + aside
	# A leg gets straight slowly, and the last of it is the heel that comes up: a knee that runs into its stop snaps.
	var flat_far := start.distance_to(flat_at)
	var eases := lerpf(0.975, LEG_EASES, smoothstep(0.3, 1.5, figure.pose.speed.length()))
	var most := _straightens(flat_far, (a + b) * eases, (a + b) * (LEG_LONG - eases))
	var behind := (start - flat_at).dot((into.basis * forward).normalized()) > 0.05
	var near_floor := smoothstep(0.10, 0.03, foot.lift)
	figure.heels[i] = 0.0
	if figure.falls < 0.5 and not figure.aloft and near_floor > 0.0 and (behind or foot.is_down) and flat_far > most + 0.0002:
		# What the leg is too short for the heel does: it comes up as far as it has to, and the ball of the foot stays where it is.
		# How far it is with the foot rolled like that, in plain numbers, because it is worked out again and again.
		var long := size * figure.shape().feet
		var up := into.basis.y * long
		var on := into.basis * forward * long
		var from := into * flat + aside - start
		var all := from.length_squared() - most * most
		var from_up := 2.0 * from.dot(up)
		var from_on := 2.0 * from.dot(on)
		var one := up.length_squared()
		# Under and behind him it goes up on its toes. Well ahead of him it rolls back on its heel: on its toes it would be no nearer.
		# Once it does one of them it doesn't change over before it is flat again.
		var toes := foot.tip > 0.0 if absf(foot.tip) > 0.06 else from_on < 0.40 * long
		var ends := TIP_MOST if toes else -TIP_BACK
		var least := 0.0
		var enough := least
		var nearest := INF
		for turn in 7:
			var next := lerpf(least, ends, turn / 6.0)
			var far_is := all + _reach_by(next, from_up, from_on, one)
			if far_is >= nearest:
				# More of it doesn't help any more.
				break
			nearest = far_is
			if far_is <= 0.0:
				var short := enough
				enough = next
				for half in 6:
					var middle := (short + enough) * 0.5
					if all + _reach_by(middle, from_up, from_on, one) > 0.0:
						short = middle
					else:
						enough = middle
				break
			enough = next
		figure.heels[i] = enough * near_floor
	if figure.knee > 0.0 and i != figure.pose.off_foot:
		goal = goal.lerp(start + Vector3(0, -0.52, 0.10) * figure.shape().legs, figure.knee * 0.85)
	var own := (into.basis * forward).normalized()
	# A knee is a hinge that lies across his hips, and turns a little with the foot. So it points ahead under him, down when the shin is
	# folded up behind him, and up in front of him, and never flips over.
	var turns := 0.55 * own.x
	var line := (goal - start).normalized()
	var pole := (line.cross(Vector3.RIGHT.rotated(Vector3.UP, turns)) + (aside * 6.0).limit_length(0.35)).normalized()
	if figure.falls > 0.0:
		# His knees go where the front of his hips points, and a little apart.
		var front := skeleton.get_bone_global_pose(_pelvis).basis.orthonormalized() * skeleton.get_bone_global_rest(_pelvis).basis.orthonormalized().inverse() * Vector3(0.25 if i == 0 else -0.25, 0, 1)
		pole = pole.lerp(front + own * 0.15, figure.falls).normalized()
	# A foot in the air gets nowhere in a jump, and its leg never quite straight: a knee snaps at the end of its way.
	var flies := foot.lift > 0.004 or figure.aloft
	if foot.is_down and not _stood[i] and not figure.aloft:
		var off := into.basis.inverse() * _feet[i].hand_over()
		figure.landed(i, Vector2(off.x, off.z))
		goal += into.basis * Vector3(off.x, 0, off.z)
	_stood[i] = foot.is_down
	goal = start + _feet[i].step(goal - start, _time, STEP_PUSH if flies else 500.0, 24.0)
	if figure.falls > 0.5 and not figure.pose.on_back:
		goal = _on_knees(start, goal, a, b, into, forward)
	if not flies:
		var gap := goal - start
		goal = start + gap.normalized() * _straightens(gap.length(), (a + b) * 0.972, (a + b) * (LEG_LONG - 0.972))
	else:
		var gap := goal - start
		var soft := (a + b) * 0.94
		var room := (a + b) * 0.050
		if gap.length() > soft:
			var eased := soft + room * (1.0 - exp((soft - gap.length()) / room))
			goal = start + gap.normalized() * lerpf(gap.length(), eased, clampf(foot.lift * 25.0, float(figure.aloft), 1.0))
	var found := BseLimb.solve(start, goal, a, b, pole, FOLDS, 0.997 if figure.aloft else LEG_LONG)
	if figure.falls > 0.5:
		# A knee lies on the floor and never in it: the leg turns up round the line from hip to heel.
		var knee_least := (into * Vector3(0, figure.high, 0)).y + 0.060
		for turn in 8:
			if found[0].y >= knee_least:
				break
			pole = (pole + Vector3.UP * 0.18).normalized()
			found = BseLimb.solve(start, goal, a, b, pole, FOLDS, LEG_LONG)
	_aim(skeleton, parts.upper, BseLimb.frame((found[0] - start).normalized(), found[2]) * parts.upper_basis)
	_aim(skeleton, parts.lower, BseLimb.frame((found[1] - found[0]).normalized(), found[2]) * parts.lower_basis)
	# The foot is flat on the floor or points its toes down.
	var shin := (found[1] - found[0]).normalized()
	var turned := Basis(Vector3.UP, atan2(own.x, own.z)) * Basis(Vector3.RIGHT, tip) * parts.end_basis
	# An ankle only bends so far from the shin.
	var level := Basis(Vector3.UP, atan2(own.x, own.z)) * Vector3(0, -sin(tip), cos(tip))
	var angle := level.angle_to(-shin)
	if angle < 1.05:
		turned = Basis(found[2], 1.05 - angle) * turned
	_aim(skeleton, parts.end, turned.orthonormalized())
	# On the floor the toes stay flat while the heel comes up.
	var flexes := maxf(tip, 0.0) * smoothstep(0.07, 0.01, foot.lift) * float(not figure.aloft)
	skeleton.set_bone_pose_rotation(parts.toe, (parts.toe_rest * Basis(parts.toe_axis, -flexes)).get_rotation_quaternion())


## A thigh only rolls so far in its hip. When he turns over a foot that is down, the foot goes round on its ball with him.
func _turn_foot(i: int) -> void:
	var out := 1.0 if i == 0 else -1.0
	var goes := 0.0
	if figure.falls <= 0.0 and figure.sits <= 0.0:
		var off := angle_difference(figure.hips, figure.feet[i].yaw) * out
		goes = (clampf(off, -TOES_IN, TOES_OUT) - off) * out
	_swivel[i] = move_toward(_swivel[i], goes, _time * 11.0)


## A knee under a man on all fours or on his belly lies on the floor, never in it: his foot goes back as far as that takes.
func _on_knees(start: Vector3, goal: Vector3, a: float, b: float, into: Transform3D, forward: Vector3) -> Vector3:
	var floor_up := (into * Vector3(0, figure.high + 0.065, 0)).y
	var back := (into.basis * -forward).normalized()
	var gap := goal - start
	if start.y - a > floor_up or gap.dot(back) < 0.1:
		return goal
	var least := sqrt(maxf(a * a - pow(start.y - floor_up, 2.0), 0.0)) + sqrt(maxf(b * b - pow(goal.y - floor_up, 2.0), 0.0))
	return goal + back * maxf(least - gap.dot(back), 0.0)


## How long a leg gets that should be this long: the nearer it is to straight, the less it gives.
static func _straightens(long: float, soft: float, room: float) -> float:
	return long if long <= soft else soft + room * (1.0 - exp((soft - long) / room))


## What a foot rolled like that adds to the square of how far it is from his hip.
static func _reach_by(tip: float, from_up: float, from_on: float, one: float) -> float:
	var out := BALL_AHEAD if tip > 0.0 else -HEEL_BEHIND
	var bends := TOES_HIGH if tip > 0.0 else 0.0
	var high := bends + (BodyShape.ANKLE - bends) * cos(tip) + out * sin(tip)
	var far := out * (1.0 - cos(tip)) + (BodyShape.ANKLE - bends) * sin(tip)
	return high * from_up + far * from_on + (high * high + far * far) * one


## Where the ankle is over the place it has on a flat foot, for a foot that rolls over its ball (tip above 0) or on its heel.
static func _ankle(tip: float, forward: Vector3) -> Vector3:
	var out := BALL_AHEAD if tip > 0.0 else -HEEL_BEHIND
	var bends := TOES_HIGH if tip > 0.0 else 0.0
	return Vector3.UP * (bends + (BodyShape.ANKLE - bends) * cos(tip) + out * sin(tip)) + forward * (out * (1.0 - cos(tip)) + (BodyShape.ANKLE - bends) * sin(tip))


## How much higher than on a flat foot the ankle is, with the heel this far up.
static func risen(tip: float) -> float:
	return BALL_AHEAD * sin(maxf(tip, 0.0)) - (BodyShape.ANKLE - (TOES_HIGH if tip > 0.0 else 0.0)) * (1.0 - cos(tip))


## Legs are only so long. Where a foot is too far away for them his hips come down, never the leg off its foot.
func _sink_to_feet(skeleton: Skeleton3D, size: float) -> void:
	var needs := -1.0
	if not figure.aloft and figure.sits <= 0.0 and figure.falls <= 0.0:
		var into := _stands.affine_inverse()
		for i in 2:
			var foot := figure.feet[i]
			# A foot that is about to land has its say, one on its way has none.
			var counts := 1.0 if foot.is_down else smoothstep(0.10, 0.0, foot.left)
			if counts <= 0.0:
				continue
			var parts := _thigh[i]
			var most := (skeleton.get_bone_rest(parts.lower).origin.length() + skeleton.get_bone_rest(parts.end).origin.length()) * LEG_LONG
			var start := skeleton.get_bone_global_pose(parts.upper).origin
			# A foot behind him may come up on its toes for that.
			var forward := Vector3(sin(foot.yaw), 0, cos(foot.yaw))
			var tip := foot.tip
			var there := into * (Vector3(foot.at.x, figure.high + foot.lift, foot.at.y) + _ankle(tip, forward) * size * figure.shape().feet)
			var behind := smoothstep(0.02, 0.20, -(there - start).dot((into.basis * forward).normalized()))
			if behind > 0.0:
				there = there.lerp(into * (Vector3(foot.at.x, figure.high + foot.lift, foot.at.y) + _ankle(maxf(tip, 0.75), forward) * size * figure.shape().feet), behind)
			var gap := there - start
			var flat := Vector2(gap.x, gap.z).length()
			needs = maxf(needs, lerpf(-0.05, -gap.y - sqrt(maxf(most * most - flat * flat, 0.04)), counts))
	needs = (needs + sqrt(needs * needs + 0.0002)) * 0.5 if needs > -0.05 else 0.0
	_sunk = maxf(_sinks.step(clampf(needs, 0.0, 0.16), _time, 26.0), 0.0)
	if _sunk > 0.0005:
		var bone: int = _pelvis
		skeleton.set_bone_pose_position(bone, skeleton.get_bone_pose_position(bone) - Vector3(0, _sunk, 0))


## The hand to where the engine has it, the palm to the ball or to where it is going.
func _reach(skeleton: Skeleton3D, i: int, out: Transform3D, into: Transform3D, size: float) -> void:
	var parts := _arm[i]
	var share := smoothstep(0.0, 1.0, figure.hand_share[i])
	var limit := can.wrist_to
	if figure.pose.act != LiveMan.Do.SHOOT or i != figure.pose.main_hand:
		limit = lerpf(WRIST_FREE, can.wrist_to, figure.hand_ball[i])
	if figure.falls > 0.0:
		# He leans on it.
		limit = lerpf(limit, 1.30, figure.falls)
	# The animation's arm, which is what he does with a hand that has nowhere to go.
	var there := skeleton.get_bone_global_pose(parts.end)
	var there_was := skeleton.get_bone_global_pose(parts.upper).origin
	var elbow_was := skeleton.get_bone_global_pose(parts.lower).origin - there_was
	var turned := there.basis.orthonormalized()
	var wrist := there.origin
	var a := skeleton.get_bone_rest(parts.lower).origin.length()
	var b := (skeleton.get_bone_rest(parts.twist).origin + skeleton.get_bone_rest(parts.twist).basis * skeleton.get_bone_rest(parts.end).origin).length()
	var side := 1.0 if i == 0 else -1.0
	var trunk := skeleton.get_bone_global_pose(_chest)
	var held := trunk.basis.orthonormalized() * _chest_rest
	var start := there_was
	var goal := Vector3.ZERO
	var grip := parts.grip
	var round := BseArm.angle_round(held, there.origin - there_was, elbow_was, side)
	if share > 0.0:
		var chest := Basis(Vector3.UP, figure.twist * 0.88 + figure.coil)
		var forward := chest * Vector3.BACK
		var outward := chest * Vector3(side, 0, 0)
		goal = figure.hand_at[i]
		_shoulder = there_was.y
		var wish := _wish(i, forward, outward, into, goal)
		var normal: Vector3 = wish[0]
		goal = wish[1] + into.basis * _push_way[i] * _pushed[i]
		if (figure.sits > 0.0 or (figure.rests > 0.0 and figure.falls <= 0.0)) and (not figure.shown[i] or figure.shown[i].size() > 4):
			# On his knees, or between them.
			var knee := skeleton.get_bone_global_pose(_thigh[i].lower).origin
			# On top of the cloth, a little to the outside, the palm flat on it.
			var on_it := (Vector3(side * 0.35, 1.0, 0.25) if figure.sits > 0.0 else Vector3(side * 0.30, 0.35, 1.0)).normalized()
			var rested := own.on_leg(i, 0.86, on_it)
			var faces := -on_it
			if figure.shown[i]:
				var off: Vector3 = figure.shown[i][4]
				var other := skeleton.get_bone_global_pose(_thigh[1 - i].lower).origin
				rested = knee.lerp(other, off.x) + Vector3(0, off.y, off.z)
				faces = figure.shown[i][1] * Vector3(side, 1, 1)
			# Whoever gets the ball takes them off, and standing up they leave as slowly as they came.
			var stays := (1.0 if figure.sits > 0.0 else smoothstep(0.0, 0.5, figure.rests)) * (1.0 - figure.hand_ball[i])
			goal = goal.lerp(rested, stays)
			normal = normal.lerp(faces, stays).normalized()
		if figure.falls > 0.0:
			# Flat on the floor when it gets there, the fingers away from him.
			var lands := figure.falls * smoothstep(0.55, 0.12, figure.hand_at[i].y - figure.high)
			normal = normal.lerp(Vector3.DOWN, lands).normalized()
			# Fingers that still point down stand on it.
			goal.y += maxf(-points[i].y * 0.125 - 0.01, 0.0) * lands
		elif figure.hand_ball[i] <= 0.0 and figure.sits <= 0.0 and figure.rests <= 0.0:
			# A free hand keeps clear of the body it belongs to.
			var room := goal - there_was
			if room.length() < 0.44 and not figure.shown[i]:
				goal += (outward * 0.45 + forward * 0.75 - Vector3.UP * 0.2).normalized() * (0.44 - room.length()) * 1.1 * (1.0 - figure.meets)
		_collar(skeleton, i, held, goal, share, size)
		start = skeleton.get_bone_global_pose(parts.upper).origin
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
			if not figure.pose.up and figure.hand_ball[i] + figure.meets > 0.0:
				# Both hands up for a ball: the elbows are in front of him under the hands, not out like wings.
				var high := smoothstep(-0.05, 0.20, goal.y - start.y) * minf(figure.hand_ball[i] + figure.meets, 1.0)
				like = like.lerp(outward * 0.22 + forward * 0.85 - Vector3.UP * 0.60, high)
				much = lerpf(much, 3.0, high)
			like = like.lerp(outward * 0.85 - Vector3.UP * 0.45 - forward * 0.05, across)
			much = lerpf(much, 1.6, across)
		var hand := turned
		var reached := wrist
		var pole := like
		var found: Array[Vector3] = []
		var points_now := Vector3.ZERO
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
			if figure.shown[i] and figure.shown[i][2] != Vector3.ZERO:
				var points_to: Vector3 = figure.shown[i][2]
				fingers = outward * points_to.x + Vector3.UP * points_to.y + forward * points_to.z
			if figure.falls > 0.0:
				fingers = fingers.lerp(along * 1.0 + outward * 0.3 + forward * (0.7 if not figure.pose.on_back else -0.2), figure.falls)
			if _pointed[i] != Vector3.ZERO and figure.pose.act != LiveMan.Do.SHOOT:
				# A hand turns on the ball, it doesn't flip.
				fingers = (held * _pointed[i]).lerp(fingers.normalized(), 1.0 - exp(-_time * 22.0))
			points_now = fingers.normalized()
			fingers = (fingers - normal * fingers.dot(normal)).normalized()
			hand = BseArm.pair(fingers, normal) * parts.back
			if turn > 0:
				hand = can.limited(BseLimb.frame(along, found[2]) * parts.end_basis, hand, along, parts.normal, limit)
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
				pole = BseArm.round_way(held, reached - start, _round[i], side)
			found = BseLimb.solve(start, reached, a, b, pole, FOLDS)
		_pointed[i] = held.inverse() * points_now
		wrist = wrist.lerp(reached, share)
		turned = Basis(turned.get_rotation_quaternion().slerp(hand.get_rotation_quaternion(), share)) if share < 1.0 else hand
		round = lerpf(round, _round[i], share)
	else:
		_pointed[i] = Vector3.ZERO
		_round[i] = round
	var chest_in := held.inverse()
	var from := chest_in * (start - trunk.origin)
	# A hand on the ball stays with it, a free one takes its time.
	var on := figure.hand_ball[i] * share
	# Nothing an arm does is as quick as the last part of a shot.
	_harder = 3.0 if figure.pose.act == LiveMan.Do.SHOOT and goal.y > start.y + 0.10 and share > 0.0 else 1.0
	var push := lerpf(WRIST_PUSH, WRIST_PUSH_BALL, on) * _harder
	var fades := lerpf(FADES, FADES_BALL, on)
	if share > 0.0:
		push = lerpf(push, MEETS, figure.meets * (1.0 - on))
		fades = lerpf(fades, 30.0, figure.meets * (1.0 - on))
	if _threw():
		# The arms of a passer stop where they pointed when it left.
		push = lerpf(push, MEETS, 1.0 - on)
		fades = lerpf(fades, 30.0, 1.0 - on)
	if figure.pose.hooks_left if i == 0 else figure.pose.hooks_right:
		# The rim doesn't move, so a hand on it doesn't come late.
		push = 500.0
		fades = 45.0
	# In a shot, a finish or a dribble the hands have their own ways to go.
	var busy := figure.pose.act in [LiveMan.Do.SHOOT, LiveMan.Do.LAYUP, LiveMan.Do.DUNK] or (figure.pose.has_ball and figure.pose.dribbles)
	_front[i] = move_toward(_front[i], 0.0 if busy else 1.0, _time * 6.0)
	var front := _front[i] * (1.0 - on) * (1.0 - figure.falls) * (0.0 if figure.shown[i] else 1.0)
	wrist = _in_front(_round_him(chest_in * (wrist - trunk.origin), from), from, front)
	if minds_himself and figure.falls <= 0.0 and not figure.shown[i] and figure.sits <= 0.0 and not figure.pose.act in [LiveMan.Do.SHOOT, LiveMan.Do.LAYUP, LiveMan.Do.DUNK]:
		# Straight under his shoulder and close to it, a hand would leave the elbow nowhere to go but out like a wing: then the forearm
		# points ahead instead.
		var pushed := into.basis * solid.aside[i]
		var gap := held * (wrist - from) + pushed
		# Somebody who leans on the hand takes more of its room.
		var more := 0.12 * smoothstep(0.05, 0.15, pushed.length())
		var ahead := Vector3(held.z.x, 0.0, held.z.z).normalized()
		var close_in := (1.0 - smoothstep(0.38 + more, 0.50 + more, gap.length())) * smoothstep(0.05, 0.17, -gap.y) * (1.0 - on) * (1.0 - figure.meets * share)
		wrist += chest_in * ahead * maxf(0.22 - gap.dot(ahead), 0.0) * close_in
		# And no hand that waits for something folds its arm up to his own shoulder or throat: it waits further ahead.
		wrist = _not_folded(wrist, from - chest_in * pushed, 1.0 - on)
	var ends := trunk.origin + held * wrist + into.basis * (solid.aside[i] + _aside_ball[i])
	var right := wrist
	wrist = _in_front(_round_him(_wrists[i].step(wrist, _time, push, fades), from), from, front)
	wrist = _slides[i].step(wrist, _time, push, fades * 1.5)
	if minds_himself and figure.falls <= 0.0 and not figure.shown[i] and figure.sits <= 0.0 and not figure.pose.act in [LiveMan.Do.SHOOT, LiveMan.Do.LAYUP, LiveMan.Do.DUNK]:
		# Nor does one that is late and cuts the corner.
		wrist = _not_folded(wrist, from - chest_in * (into.basis * solid.aside[i]), 1.0 - on)
	# The ball goes its way smoothly already: a hand that has it goes straight along, and only its muscles make it late.
	# So does a hand that waits for the ball: two soft followers in a row kept it a tenth of a second behind, and then it had to hurry.
	wrist = wrist.lerp(right, smoothstep(0.0, 1.0, maxf(on, figure.meets * share)))
	wrist = trunk.origin + held * wrist + into.basis * solid.aside[i]
	wrist += into.basis * (_aside_ball[i] + _let_by(i, on))
	if figure.falls > 0.0:
		# His hand lies on the floor and never goes into it, and nor do his fingers.
		var least := (into * Vector3(0, figure.high, 0)).y + (0.046 + maxf(-points[i].y, 0.0) * 0.150) / size
		wrist.y = lerpf(wrist.y, maxf(wrist.y, least), figure.falls)
	wrist = trunk.origin + held * _ends[i].step(chest_in * (wrist - trunk.origin), _time, 2.0 * HARDEST * _harder * lerpf(1.0, 1.35, figure.hand_ball[i]), from, a + b)
	round = clampf(_elbows[i].step(Vector3(round, 0, 0), _time, ELBOW_PUSH, FADES).x + _swerves[i], -2.6, 2.6)
	var arm := can.stopped(BseLimb.solve(start, wrist, a, b, BseArm.round_way(held, wrist - start, round, side), FOLDS), start, wrist, a, b, held, side)
	arm = _no_faster(i, arm, wrist, start, held, a, b)
	_bend(skeleton, i, out, arm, start, held, a, b, turned, limit, _time)
	missed[i] = palms[i] - out * goal if share > 0.0 else Vector3.ZERO
	var drawn := Drawn.new()
	drawn.arm = arm
	drawn.start = start
	drawn.held = held
	drawn.a = a
	drawn.b = b
	drawn.limit = limit
	drawn.ends = ends
	_drawn[i] = drawn


## The bones of one arm as it was worked out, and the hand turned as far as its wrist lets it.
func _bend(skeleton: Skeleton3D, i: int, out: Transform3D, arm: Array[Vector3], start: Vector3, held: Basis, a: float, b: float, turned: Basis, limit: float, time: float) -> void:
	var parts := _arm[i]
	var side := 1.0 if i == 0 else -1.0
	var grip := parts.grip
	elbows[i] = BseArm.seen_elbow(arm, start, held, side)
	var line := (arm[1] - arm[0]).normalized()
	var snaps := figure.pose.act == LiveMan.Do.SHOOT and i == figure.pose.main_hand
	var hinge := arm[2]
	# The fold he had comes along as the forearm swings round.
	var was_line := held * _fores[i]
	var rolls := ROLLS_FASTEST * time * (3.0 if snaps else 1.0)
	if _hinges[i] != Vector3.ZERO and was_line.dot(line) > -0.99:
		var was := (Quaternion(was_line, line) * (held * _hinges[i])).slide(line).normalized()
		hinge = was.rotated(line, clampf(was.signed_angle_to(hinge.slide(line).normalized(), line), -rolls, rolls))
	_hinges[i] = held.inverse() * hinge
	_fores[i] = held.inverse() * line
	var upper := (arm[0] - start).normalized()
	_aim(skeleton, parts.upper, BseLimb.frame(upper, hinge.slide(upper).normalized()) * parts.upper_basis)
	var fore := BseLimb.frame(line, hinge)
	_aim(skeleton, parts.lower, fore * parts.lower_basis)
	var neutral := fore * parts.end_basis
	var bends := _hands[i].step(can.bends_for(neutral, turned, line, parts.normal, limit), time, HAND_PUSH, FADES * (2.2 if snaps else 1.0))
	bends = Vector3(clampf(bends.x, -can.forearm_to, can.forearm_to), clampf(bends.y, -can.wrist_to, can.wrist_to), clampf(bends.z, -can.wrist_side_to, can.wrist_side_to))
	var final := BseArm.bent_by(neutral, bends, line, parts.normal)
	# Part of the roll of the hand is in the forearm.
	_aim(skeleton, parts.twist, Basis(line, bends.x * 0.6) * fore * parts.twist_basis)
	_aim(skeleton, parts.end, final)
	palms[i] = out * (arm[1] + final * grip)
	looks[i] = (out.basis * (final * parts.normal)).normalized()
	points[i] = (out.basis * (final * parts.fingers)).normalized()


## A free arm that is up stays in front of his shoulders, however fast he turns. Only a low hand swings back past his hip. Seen from the chest.
static func _in_front(wrist: Vector3, shoulder: Vector3, much: float) -> Vector3:
	var least := shoulder.z + lerpf(-0.60, 0.02, smoothstep(-0.50, -0.26, wrist.y - shoulder.y))
	if wrist.z < least:
		wrist.z = lerpf(wrist.z, least, much)
	return wrist


## A hand that is not on the ball keeps its distance from its own shoulder by going further ahead. Seen from the chest.
static func _not_folded(wrist: Vector3, shoulder: Vector3, much: float) -> Vector3:
	var near := wrist - shoulder
	var flat := CLOSEST * CLOSEST - near.x * near.x - near.y * near.y
	if flat > 0.0:
		wrist.z += maxf(sqrt(flat) - near.z, 0.0) * much
	return wrist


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


## An arm swings round in his shoulder and elbow no faster than a real one, also when he turns away from what he reaches for.
func _no_faster(i: int, arm: Array[Vector3], wrist: Vector3, start: Vector3, chest: Basis, a: float, b: float) -> Array[Vector3]:
	var back := chest.inverse()
	var ways: Array[Vector3] = [back * (arm[0] - start).normalized(), back * (arm[1] - arm[0]).normalized()]
	# With a hand on the ball it is quicker, or the ball would leave without it: close to his chest a short way is a wide swing.
	var quick := 0.0
	if figure.pose.dribbles or figure.pose.act in [LiveMan.Do.LAYUP, LiveMan.Do.DUNK, LiveMan.Do.PASS]:
		quick = 0.9
	elif figure.pose.has_ball:
		quick = 0.4
	var most := ARM_FAST * _time * (1.6 * _harder if figure.pose.act == LiveMan.Do.SHOOT or figure.pose.up else 1.0 + quick * figure.hand_ball[i])
	var late := false
	for part in 2:
		var was := _swung[i * 2 + part]
		var off := was.angle_to(ways[part]) if was != Vector3.ZERO else 0.0
		if off > most and off < 3.1:
			ways[part] = was.slerp(ways[part], most / off).normalized()
			late = true
		_swung[i * 2 + part] = ways[part]
		# And none of it starts or stops dead, whatever a joint or the floor says.
		var follows := _turns[i * 2 + part]
		var eased := follows.step(ways[part], _time, TURNS_HARD[part] * _harder * (THROWN if _threw() else lerpf(1.0, 1.7 if figure.pose.act == LiveMan.Do.SHOOT or figure.pose.has_ball else 1.0, maxf(figure.hand_ball[i], figure.meets))))
		if eased.distance_squared_to(ways[part]) > 0.000004:
			late = true
		ways[part] = eased
	if not late and figure.hand_ball[i] <= 0.0 and _leads[i] <= 0.0:
		return arm
	var elbow := start + chest * ways[0] * a
	# The axis the elbow folds round. A nearly straight arm keeps the one it had.
	var folds := ways[0].cross(ways[1])
	var hinge := (back * arm[2]).slide(ways[1])
	if folds.length() > 0.1:
		hinge = folds
	elif hinge.length() < 0.3:
		hinge = _folded[i].slide(ways[1])
	if hinge.length() < 0.001:
		hinge = Vector3.UP.slide(ways[1]) if absf(ways[1].y) < 0.9 else Vector3.RIGHT.slide(ways[1])
	_folded[i] = hinge.normalized()
	# On the way there the joints hold too: two parts that come round each in its own time don't bend an elbow too far.
	var least := cos(can.folds_to)
	if ways[0].dot(ways[1]) < least:
		ways[1] = ways[0] * least + (ways[1] - ways[0] * ways[1].dot(ways[0])).normalized() * sqrt(1.0 - least * least)
	var eased_arm: Array[Vector3] = [elbow, elbow + chest * ways[1] * b, chest * _folded[i]]
	var real := can.stopped(eased_arm, start, eased_arm[1], a, b, chest, 1.0 if i == 0 else -1.0)
	# What a joint says counts from now on, but that doesn't come in a jump either.
	for part in 2:
		var is_at := _turns[i * 2 + part].at
		var should := back * ((real[0] - start) if part == 0 else (real[1] - real[0])).normalized()
		var far := is_at.angle_to(should)
		if far > 0.0005:
			_turns[i * 2 + part].at = is_at.slerp(should, minf(1.0, STOPS * _time / far)).normalized()
	elbow = start + chest * _turns[i * 2].at * a
	eased_arm[0] = elbow
	eased_arm[1] = elbow + chest * _turns[i * 2 + 1].at * b
	# A hand that has the ball gets to it. Its wrist took its time already, so only the elbow may come late, and what a joint
	# keeps from it comes and goes without a jolt too.
	# The hand of a passer goes on to where it pointed after the ball, whatever his elbow does meanwhile.
	_leads[i] = move_toward(_leads[i], 1.0 if _threw() else 0.0, _time * (60.0 if _threw() else 6.0))
	var on := maxf(figure.hand_ball[i], _leads[i]) * smoothstep(0.0, 1.0, figure.hand_share[i])
	var gives := _gives[i].step(back * (arm[1] - wrist), _time, GIVES_HARD)
	var sides := _poles[i].step((back * (arm[0] - start)).slide((back * (wrist - start)).normalized()).normalized(), _time, POLES_HARD)
	if on <= 0.0:
		return eased_arm
	var to := eased_arm[1].lerp(wrist + chest * gives, on)
	var pole := (eased_arm[0] - start).normalized().slerp(chest * sides, on)
	var there := BseLimb.solve(start, to, a, b, pole, FOLDS)
	_turns[i * 2].at = back * (there[0] - start).normalized()
	_turns[i * 2 + 1].at = back * (there[1] - there[0]).normalized()
	_swung[i * 2] = _turns[i * 2].at
	_swung[i * 2 + 1] = _turns[i * 2 + 1].at
	return there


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


## Both hands hold the same ball. Each came to it in its own way and as fast as an arm can; the ball is where they have it together, and
## from there every palm goes the last bit to its own side of it.
func _onto_ball(skeleton: Skeleton3D, out: Transform3D, into: Transform3D) -> void:
	var holds := figure.pose.has_ball and not figure.pose.dribbles and figure.sits <= 0.5
	var has := [figure.hand_ball[0] * figure.hand_share[0], figure.hand_ball[1] * figure.hand_share[1]]
	holds = holds and has[0] > 0.0 and has[1] > 0.0
	var off := _find_off() / minf(has[0] + has[1], 1.0) - ahead if holds else Vector3.ZERO
	for i in 2:
		# This too takes its time, and the hand that is close has the ball meanwhile.
		var goes := _joins[i].step(((off - missed[i]) * has[i]).limit_length(JOINS_MOST) if holds else Vector3.ZERO, _time, JOINS_HARD * _harder)
		if goes.length_squared() < 0.000001 or not _drawn[i]:
			continue
		var gap: Vector3 = into.basis * goes
		var was := _drawn[i]
		var side := 1.0 if i == 0 else -1.0
		var start: Vector3 = was.start
		var held: Basis = was.held
		var a: float = was.a
		var b: float = was.b
		var hand := skeleton.get_bone_global_pose(_arm[i].end).basis.orthonormalized()
		var before := palms[i]
		for turn in 2:
			# The wrist may not be able to keep the hand as it was, so the second time the rest of the way is known.
			var wrist: Vector3 = was.arm[1] + gap
			# It is a short way, so the elbow stays where the joints had it.
			var had: Array[Vector3] = was.arm
			var arm := BseLimb.solve(start, wrist, a, b, (wrist - start).cross(had[2]), FOLDS)
			_bend(skeleton, i, out, arm, start, held, a, b, hand, was.limit, 0.0)
			was.arm = arm
			gap = into.basis * (before + goes - palms[i]).limit_length(0.04)
			if gap.length_squared() < 0.000004:
				break
		missed[i] += palms[i] - before


## Whether he just let go of a pass.
func _threw() -> bool:
	return figure.pose.act == LiveMan.Do.PASS and not figure.pose.has_ball


## Whatever all of that came to, an arm doesn't speed up or brake harder than an arm can.
func _no_jolt(skeleton: Skeleton3D, i: int, out: Transform3D) -> void:
	if not _drawn[i]:
		_lasts[i].reset()
		return
	var was := _drawn[i]
	var held: Basis = was.held
	var middle := skeleton.get_bone_global_pose(_chest).origin
	var had: Array[Vector3] = was.arm
	var at := held.inverse() * (had[1] - middle)
	var hand := skeleton.get_bone_global_pose(_arm[i].end).basis.orthonormalized()
	var wants := at
	if minds_himself:
		wants += _out_of_himself(skeleton, i, was, held, hand)
	_lasts[i].ends = held.inverse() * (was.ends - middle)
	_lasts[i].late = 0.0 if _threw() else _late[i]
	var goes := _lasts[i].step(wants, _time, HARDEST * _harder * lerpf(1.0, HURRIES, _hurry[i]), held.inverse() * (was.start - middle), was.a + was.b, BseLimb.nearest(was.a, was.b, FOLDS))
	var start: Vector3 = was.start
	var wrist := middle + held * goes
	if not solid.near.is_empty():
		# A free hand has no business at anybody's head.
		solid.off_heads = 0.09 * (1.0 - figure.hand_ball[i])
		var hits := solid.stops(out * (had[0] + (wrist - had[1]) * 0.5), out * wrist, out * (wrist + hand * _arm[i].fingers * 0.09), 0.030, _time, out * start, (was.a + was.b) * 0.995 * out.basis.get_scale().y)
		if hits != Vector3.ZERO:
			# Somebody is there: it stops at him, and doesn't bounce.
			hits = out.basis.inverse() * hits
			if figure.pose.act != LiveMan.Do.SHOOT and figure.high <= 0.0 and figure.hand_ball[i] < 0.5:
				# A hand that is pushed gives way back to himself, and not up into a face.
				var over := minf(hits.y, wrist.y + hits.y - maxf(start.y - 0.12, wrist.y))
				if over > 0.0:
					hits.y -= over
					hits += Vector3(start.x - wrist.x, 0, start.z - wrist.z).limit_length(over)
			wrist += hits
			goes += held.inverse() * hits
			_lasts[i].stop_at(goes, held.inverse() * hits.normalized())
	var lets := Vector3.ZERO
	if minds_himself and figure.pose.act != LiveMan.Do.SHOOT and figure.sits <= 0.0 and not figure.shown[i]:
		# A free hand isn't folded up at its own shoulder: an idle one goes down in front of him, and one that reaches goes ahead.
		var line := wrist - start
		var least := SHORTEST * (was.a + was.b) * (1.0 - figure.hand_ball[i])
		if line.length() < least:
			var reaches := figure.hand_share[i]
			var way := Vector3.DOWN.lerp(held.z, reaches).normalized()
			var along := line.dot(way)
			lets = held.inverse() * way * (sqrt(along * along + least * least - line.length_squared()) - along) * smoothstep(lerpf(0.10, 0.30, reaches), lerpf(0.0, 0.15, reaches), line.y)
	goes += _unfolds[i].step(lets, _time, UNFOLDS_PUSH, UNFOLDS_FADES)
	_bend_to(skeleton, i, out, was, goes, at, hand)


## His own body is solid for him too: how far his hand has to go to stay out of it, seen from the chest. A free hand goes round it,
## and with a ball in it his elbow turns out and the ball goes ahead.
func _out_of_himself(skeleton: Skeleton3D, i: int, was: Drawn, held: Basis, hand: Basis) -> Vector3:
	var side := 1.0 if i == 0 else -1.0
	var start: Vector3 = was.start
	var had: Array[Vector3] = was.arm
	var long := (was.a + was.b) * 0.995
	var fingers := hand * _arm[i].fingers * 0.09
	var up := 1.0 - figure.falls
	var free := up * (1.0 - figure.hand_ball[i] * figure.hand_share[i])
	var away := own.away(had[0], had[1], side, _stands.basis.orthonormalized().inverse() * solid.aside[i])
	var inside := own.stops(had[0], had[1], had[1] + fingers, away)
	var goes := Vector3.ZERO
	if free > 0.0:
		# His elbow goes along, so how far that got him out is seen with the arm as it is then.
		var more := inside
		for turn in 3:
			if more < 0.002:
				break
			goes += away * minf(more, 0.22)
			var line := (had[1] + goes - start).limit_length(long)
			goes = start + line - had[1]
			var bent := BseLimb.solve(start, start + line, was.a, was.b, line.cross(had[2]), FOLDS)
			more = own.stops(bent[0], start + line, start + line + fingers, away)
	if free > 0.0 and not figure.shown[i] and not figure.pose.has_ball and figure.sits <= 0.0 and _drawn[1 - i]:
		# His two hands don't cross into each other.
		var gap: Vector3 = had[1] - (_drawn[1 - i].arm[1] as Vector3)
		var close := maxf(0.13 - gap.length(), 0.16 - palms[i].distance_to(palms[1 - i]))
		goes += held.x * side * maxf(close, 0.0) * 0.7
	if free > 0.0 and not figure.shown[i] and figure.sits <= 0.0 and figure.pose.act != LiveMan.Do.SHOOT:
		# A free hand that nobody needs stays lower than his shoulder, whoever pushes against it.
		var idle := (1.0 - figure.hand_share[i]) * (1.0 - smoothstep(0.2, 1.0, figure.high))
		if figure.pose.has_ball and figure.pose.dribbles:
			# The hand that guards the dribble is at the chest of who defends him, and not at his face, however low he goes.
			idle = 1.0 - smoothstep(0.0, 0.6, figure.hand_ball[i])
			goes.y -= maxf(had[1].y + goes.y - start.y + 0.17, 0.0) * idle
		else:
			goes.y -= maxf(had[1].y + goes.y - start.y + 0.06, 0.0) * idle
		# And his own face is solid: a hand and a forearm go past in front of it.
		var head := skeleton.get_bone_global_pose(_head).origin + held.y * 0.09
		var most := 0.0
		for at: Vector3 in [had[1] + goes, had[1] + goes + fingers, had[0].lerp(had[1], 0.6) + goes * 0.6]:
			most = maxf(most, OWN_HEAD - at.distance_to(head))
		if most > 0.0:
			goes += (had[1] + goes - head).normalized().lerp((held.z + held.x * side * 0.6).normalized(), 0.7).normalized() * most
	# Out of himself at once and back slowly: a running man's arms then swing a little wider all the time, and don't dodge at every step.
	var clear := held.inverse() * goes * free
	var back := clear.length() < _clears[i].at.length()
	# The deeper he is in himself the quicker he is out, and a wide way round ends soon after what it went round.
	var deep := smoothstep(0.02, 0.08, clear.distance_to(_clears[i].at))
	var wide := smoothstep(0.05, 0.16, _clears[i].at.length() - clear.length())
	if back:
		_clears[i].step(clear, _time, lerpf(30.0, 170.0, wide), lerpf(14.0, 26.0, wide))
	else:
		_clears[i].step(clear, _time, lerpf(1500.0, 6400.0, deep), lerpf(70.0, 160.0, deep))
	var turns := own.elbow_out(start, had[0], had[1], side, _swerves[i]) * up
	var wing := minf(had[0].y - start.y + 0.03, had[0].y - had[1].y)
	if wing > 0.0 and figure.pose.act != LiveMan.Do.SHOOT:
		# No elbow is higher than the shoulder with the hand hanging down from it: it turns down.
		turns -= signf((had[1] - start).cross(had[0] - start).y) * minf(wing, 0.10) * 1.6 * up
	_swerves[i] = clampf(_swerves[i] + (clampf(turns, -0.10, 0.10) * 60.0 - _swerves[i] * 0.8) * _time, -1.2, 1.2)
	if figure.pose.has_ball:
		_crowds = maxf(_crowds, maxf(inside * (1.0 - free), absf(turns)))
	return _clears[i].at


## An elbow hangs lower than its shoulder and lower than its hand, unless he shoots: how far it turns round the line from the shoulder
## to the wrist for that. It always goes down on his outside, and never behind his back or through his chest.
func _elbow_down(i: int, start: Vector3, elbow: Vector3, wrist: Vector3, held: Basis) -> float:
	if not minds_himself or figure.falls > 0.0 or figure.pose.act == LiveMan.Do.SHOOT:
		return 0.0
	var line := (wrist - start).normalized()
	var off := (elbow - start).slide(line)
	var hangs := (Vector3.DOWN + held.x * (0.6 if i == 0 else -0.6)).slide(line)
	if off.length() < 0.02 or hangs.length() < 0.05:
		return 0.0
	var highest := maxf(start.y - 0.15, wrist.y - 0.10)
	# Over a low hand an elbow that swings back behind him may come higher than one out at his side: that is how a man runs who leans
	# forward.
	var swings := 0.16 * smoothstep(-0.08, -0.25, wrist.y - start.y)
	var behind := Vector3(-held.z.x, 0.0, -held.z.z).normalized()
	var aside := Vector3(held.x.x, 0.0, held.x.z).normalized() * (1.0 if i == 0 else -1.0)
	var above := func(at: Vector3) -> float:
		var goes := at - start
		return at.y - highest - clampf(goes.dot(behind) - maxf(goes.dot(aside), 0.0), 0.0, swings)
	if above.call(elbow) <= 0.0:
		_falls_out[i] = 0.0
		return 0.0
	var whole := off.signed_angle_to(hangs, line)
	if absf(whole) > 2.4:
		# As far one way round as the other: it goes on the way it went.
		if _falls_out[i] == 0.0:
			_falls_out[i] = signf(whole)
		elif signf(whole) != _falls_out[i]:
			whole += TAU * _falls_out[i]
	else:
		_falls_out[i] = signf(whole)
	# No further than it has to.
	var least := 0.0
	var most := 1.0
	for turn in 7:
		var half := (least + most) * 0.5
		if above.call(start + (elbow - start).rotated(line, whole * half)) > 0.0:
			least = half
		else:
			most = half
	return whole * most


## The arm to where its wrist goes, seen from the chest. at is where it was.
func _bend_to(skeleton: Skeleton3D, i: int, out: Transform3D, was: Drawn, goes: Vector3, at: Vector3, hand: Basis) -> void:
	var held: Basis = was.held
	var start: Vector3 = was.start
	var had: Array[Vector3] = was.arm
	var wrist := skeleton.get_bone_global_pose(_chest).origin + held * goes
	var before := palms[i]
	var arm := BseLimb.solve(start, wrist, was.a, was.b, (wrist - start).cross(had[2]), FOLDS)
	var down := _elbow_down(i, start, arm[0], wrist, held)
	if down != 0.0:
		# Down as far as his own chest leaves room for it.
		var side := held.x * (1.0 if i == 0 else -1.0)
		var along := (wrist - start).normalized()
		var least := maxf(own.elbow_in(start, arm[0], wrist, side), 0.03)
		for share: float in [1.0, 0.8, 0.6, 0.4, 0.2, 0.0]:
			if own.elbow_in(start, start + (arm[0] - start).rotated(along, down * share), wrist, side) <= least:
				down *= share
				break
	var bounces: bool = figure.pose.has_ball and figure.pose.dribbles
	var lower := _downs[i].step(Vector3(down, 0, 0), _time, DOWN_PUSH_DRIBBLES if bounces else DOWN_PUSH, DOWN_FADES_DRIBBLES if bounces else DOWN_FADES).x
	if goes.distance_squared_to(at) < 0.0000005 and absf(lower) < 0.0005:
		return
	if lower != 0.0:
		var line := (wrist - start).normalized()
		arm = BseLimb.solve(start, wrist, was.a, was.b, (arm[0] - start).slide(line).rotated(line, lower), FOLDS)
	_bend(skeleton, i, out, arm, start, held, was.a, was.b, hand, was.limit, 0.0)
	was.arm = arm
	missed[i] += palms[i] - before


## The ball lies against his hands and never in them: it is the ball that makes room, not the hands that jump.
func _out_of_hands(skeleton: Skeleton3D, out: Transform3D, into: Transform3D, off: Vector3, size: float) -> Vector3:
	var has := [figure.hand_ball[0] * figure.hand_share[0], figure.hand_ball[1] * figure.hand_share[1]]
	var both: float = has[0] + has[1]
	var wanted := figure.ball_at + off
	var first := figure.ball_at if _ball_was == Vector3.INF else _ball_was
	if _ball_was != Vector3.INF:
		# It goes along with the hands that have it, and without them where it goes by itself.
		var goes := (figure.ball_at - _engine_had) * (1.0 - minf(both, 1.0))
		for i in 2:
			goes += (palms[i] - _palms_were[i]) * has[i] / maxf(both, 1.0)
		first += goes
	_palms_were.assign(palms)
	_engine_had = figure.ball_at
	var far := first.distance_to(wanted)
	if both <= 0.0 or far > 1.2:
		_ball_was = wanted
		return off
	# Between them it rolls to its place, and doesn't jump there.
	first = first.move_toward(wanted, maxf(ROLLS, far * 14.0) * _time)
	var round := Ball.RADIUS / size
	var ball := into * first
	var parts: Array = []
	for i in 2:
		if has[i] < 0.5 and has[1 - i] > has[i]:
			# The hand that lets go makes room for the one that has it.
			continue
		# Fingers open for it. Only what can't make room holds it off.
		_fingers.fold(skeleton, i, true, ball, round, 0.0001)
		for part: Array in _fingers.segments(skeleton, i):
			parts.append([part[0], part[1], round + (SKIN_FINGER if part[2] else SKIN_PALM) / size])
		var wrist := skeleton.get_bone_global_pose(_arm[i].end).origin
		var elbow := skeleton.get_bone_global_pose(_arm[i].lower).origin
		parts.append([wrist.lerp(elbow, 0.5), wrist, round + lerpf(SKIN_ARM.x, SKIN_ARM.y, 0.4) / size])
		parts.append([elbow, wrist.lerp(elbow, 0.5), round + SKIN_ARM.y / size])
	for turn in 8:
		var most := 0.0
		for part: Array in parts:
			var gap := ball - Geometry3D.get_closest_point_to_segment(ball, part[0], part[1])
			var deep: float = part[2] - gap.length()
			if deep > 0.0:
				most = maxf(most, deep)
				ball += gap.normalized() * deep
		if most < 0.001:
			break
	_ball_was = out * ball
	return _ball_was - figure.ball_at


func ball_off() -> Vector3:
	return _off_now


func _near_ball() -> bool:
	return figure.place.distance_squared_to(Vector2(figure.ball_at.x, figure.ball_at.z)) < 2.2 and figure.sits <= 0.5


## A free hand in the way of a ball gets out of it before it is there.
func _let_by(i: int, on: float) -> Vector3:
	var wants := Vector3.ZERO
	var pace := figure.ball_speed
	if _near_ball() and on < 0.5 and not figure.pose.has_ball and pace.length_squared() > 1.0:
		var gap := palms[i] - _lets[i].at - (figure.ball_at + figure.ball_aside)
		var soon := clampf(gap.dot(pace) / pace.length_squared(), 0.0, 0.25)
		gap -= pace * soon
		var room := Ball.RADIUS + lerpf(LETS_BY, 0.0, figure.meets)
		if gap.length() < room and gap.length() > 0.005:
			wants = gap.normalized() * (room - gap.length()) * (1.0 - smoothstep(0.12, 0.25, soon))
	return _lets[i].step(wants, _time, LETS_HARD)


## How fast a loose ball knocks a hand away, in metres a second.
const KNOCKED := 6.0


## Whatever the arm wanted, no part of a hand or a forearm is in the ball. A hand stays on the side of it where it was, and on its way
## to another one it goes round it.
func _keep_off(skeleton: Skeleton3D, i: int, out: Transform3D, ball: Vector3, size: float, touches: bool) -> void:
	if not _drawn[i]:
		_beside_ball[i] = Vector3.ZERO
		return
	var turned := out.basis.orthonormalized()
	# Where the ball pushed it from it comes back to in its own time.
	var raw := palms[i]
	var left := _shoved[i].step(Vector3.ZERO, _time, SHOVED_HARD)
	if not left.is_zero_approx():
		_move_hand(skeleton, i, out, turned.inverse() * left, ball, Ball.RADIUS / size, touches)
	var hand := skeleton.get_bone_global_pose(_arm[i].end)
	var near_it := 0.16 / (size * size)
	if (hand.origin.distance_squared_to(ball) > near_it and skeleton.get_bone_global_pose(_arm[i].lower).origin.distance_squared_to(ball) > near_it):
		_beside_ball[i] = Vector3.ZERO
		return
	var back := out.affine_inverse()
	var middle := back * palms[i] - ball
	var round := Ball.RADIUS / size
	var free := figure.ball_loose and not figure.pose.has_ball and figure.takes_ball.is_valid() and _time > 0.0
	var can_go := KNOCKED * _time / size
	var bounced := Vector3.ZERO
	# Seen from the ball, in the world's axes, so that it doesn't matter how he turns.
	var was_at := turned.inverse() * _beside_ball[i]
	var side := middle.normalized()
	if _beside_ball[i] != Vector3.ZERO and Geometry3D.get_closest_point_to_segment(Vector3.ZERO, was_at, middle).length() < round * 0.97:
		var from := was_at.normalized()
		var angle := from.angle_to(side)
		var most := ROUND_BALL * _time
		if angle > most and angle < 3.1:
			side = from.slerp(side, most / angle).normalized()
		elif angle >= 3.1:
			side = from
		var by := side * maxf(middle.length(), round) - middle
		if free:
			by = by.limit_length(can_go)
			can_go -= by.length()
		_move_hand(skeleton, i, out, by, ball, round, touches)
	var last := INF
	for turn in 12:
		var most := 0.0
		for part: Array in _fingers.segments(skeleton, i):
			most = maxf(most, _way_off(ball, part[0], part[1], round + (SKIN_FINGER if part[2] else SKIN_PALM) / size, side))
		hand = skeleton.get_bone_global_pose(_arm[i].end)
		var elbow := skeleton.get_bone_global_pose(_arm[i].lower).origin
		var at := Geometry3D.get_closest_point_to_segment(ball, elbow, hand.origin)
		var share := clampf(at.distance_to(elbow) / maxf(elbow.distance_to(hand.origin), 0.01), 0.0, 1.0)
		most = maxf(most, _way_off(ball, elbow, hand.origin, round + lerpf(SKIN_ARM.y, SKIN_ARM.x, share) / size, side) / maxf(share, 0.35))
		if most < 0.0012:
			break
		if most > last * 0.5:
			# The arm is too short to get out of it this way: then back towards his shoulder.
			side = (side + (skeleton.get_bone_global_pose(_arm[i].upper).origin - ball).normalized() * 0.8).normalized()
		last = most
		most += 0.0006
		if free and most > can_go:
			# A hand is only so quick. The rest of the way it is the ball that bounces off it.
			var rest := side * (most - can_go)
			ball -= rest
			bounced -= out.basis * rest
			most = can_go
		can_go -= most if free else 0.0
		if most > 0.0001:
			_move_hand(skeleton, i, out, side * most, ball, round, touches)
	if bounced != Vector3.ZERO:
		figure.takes_ball.call(figure.ball_aside + bounced)
	_beside_ball[i] = turned * (back * palms[i] - ball)
	# Pushed further, it goes on from there.
	var gone := palms[i] - raw
	if gone.distance_squared_to(left) > 0.000009:
		_shoved[i].at = gone


## How far a line has to go one way until a ball is no longer in it.
static func _way_off(ball: Vector3, from: Vector3, to: Vector3, room: float, way: Vector3) -> float:
	var gap := Geometry3D.get_closest_point_to_segment(ball, from, to) - ball
	var deep := room * room - gap.length_squared()
	return sqrt(gap.dot(way) * gap.dot(way) + deep) - gap.dot(way) if deep > 0.0 else 0.0


## The last bit of a hand's way: the arm goes with it, the hand stays as it is turned and its fingers make room.
func _move_hand(skeleton: Skeleton3D, i: int, out: Transform3D, by: Vector3, ball: Vector3, round: float, touches: bool) -> void:
	var was := _drawn[i]
	var start: Vector3 = was.start
	var had: Array[Vector3] = was.arm
	var before := palms[i]
	var hand := skeleton.get_bone_global_pose(_arm[i].end).basis.orthonormalized()
	var arm := BseLimb.solve(start, had[1] + by, was.a, was.b, had[0] - start, FOLDS)
	_bend(skeleton, i, out, arm, start, was.held, was.a, was.b, hand, was.limit, 0.0)
	was.arm = arm
	missed[i] += palms[i] - before
	_fingers.fold(skeleton, i, touches, ball, round, 0.0001, 0, not touches)


## How far from where it should be the ball is drawn: with his palms, and more with the one that got closer to it.
func _find_off() -> Vector3:
	var off := Vector3.ZERO
	var held := 0.0
	var most := 0.0
	for i in 2:
		var on := figure.hand_ball[i] * figure.hand_share[i]
		# A shot lies on the hand that shoots. The other one only keeps it there.
		var much := on / pow(0.02 + missed[i].length(), 2.0) * (8.0 if figure.pose.act == LiveMan.Do.SHOOT and i == figure.pose.main_hand else 1.0)
		off += missed[i] * much
		held += much
		most += on
	return (ahead + off / held) * minf(most, 1.0) if held > 0.0 else Vector3.ZERO


## A ball that he holds is never under his chin or against his ribs, wherever his back leans. It moves there without a jump.
func _room_in_front(skeleton: Skeleton3D, into: Transform3D) -> void:
	var one := figure
	var wants := Vector3.ZERO
	var fast := 1.2
	if one.pose.has_ball and not one.pose.dribbles and not one.pose.up and one.sits <= 0.0 and one.pose.act != LiveMan.Do.SHOOT:
		var chest := skeleton.get_bone_global_pose(_chest)
		var front := chest.basis.orthonormalized() * _chest_rest * Vector3.BACK
		front = Vector3(front.x, 0, front.z).normalized()
		var top := (skeleton.get_bone_global_pose(_arm[0].upper).origin + skeleton.get_bone_global_pose(_arm[1].upper).origin) * 0.5
		var gap := into * one.ball_at - top
		# In front of his face it is a little further away.
		var least := (HELD_AHEAD + _crowded + 0.07 * smoothstep(-0.10, 0.15, gap.y)) * smoothstep(0.75, 0.45, gap.y)
		wants = into.basis.inverse() * front * clampf(least - gap.dot(front), 0.0, 0.18)
	elif minds_himself and one.pose.has_ball and one.pose.dribbles and one.sits <= 0.0 and one.falls <= 0.0:
		# And a dribble that changes hands between his legs or behind him goes round his thigh with the hand that takes it.
		var i := 0 if one.hand_ball[0] * one.hand_share[0] >= one.hand_ball[1] * one.hand_share[1] else 1
		if one.hand_ball[i] * one.hand_share[i] > 0.0:
			wants = into.basis.inverse() * _round_thigh(i, into)
			fast = 3.0
	ahead = ahead.move_toward(wants, _time * fast)


## The shortest way for the ball and the hand on it out of his own trunk and thighs: to that hand's side or to the front of him.
func _round_thigh(i: int, into: Transform3D) -> Vector3:
	var ball := into * figure.ball_at
	var palm := into * (figure.ball_at + Vector3.UP * Ball.RADIUS)
	# The forearm comes along: its elbow is where it was a moment ago.
	var elbow: Vector3 = _drawn[i].arm[0] if _drawn[i] else palm + Vector3.UP * 0.25
	var wrist := palm + (elbow - palm).limit_length(0.08)
	var front := Vector3(0, 0, 1)
	var aside := Vector3(1.0 if i == 0 else -1.0, 0, 0)
	var least := INF
	var best := Vector3.ZERO
	for way: Vector3 in [aside, (aside * 2.0 + front).normalized(), (aside + front).normalized(), front]:
		var far := maxf(own.way_out(ball, 0.07, way), maxf(own.way_out(palm, 0.035, way), own.stops(elbow, wrist, palm, way)))
		if far < least:
			least = far
			best = way
	# A ball that is higher than his hips just comes out of a catch, and is on its way down in front of him.
	var hips := figure.skeleton.get_bone_global_pose(_pelvis).origin.y
	return best * minf(least, 0.24) * smoothstep(hips + 0.12, hips, ball.y)


## The elbow goes where it is easiest on the shoulder, the forearm and the wrist, and never where a real one can't.
func _elbow(i: int, start: Vector3, wrist: Vector3, a: float, b: float, normal: Vector3, chest: Basis, like: Vector3, much: float, strict: float) -> float:
	var out := 1.0 if i == 0 else -1.0
	var gap := wrist - start
	var way := gap.normalized() if gap.length_squared() > 0.0001 else Vector3.DOWN
	# Round 0 is where the elbow is when the forearm folds the plain way.
	var zero := -(chest * BseArm.folds(chest.inverse() * way, out))
	var over := way.cross(zero)
	var far := clampf(gap.length(), BseLimb.nearest(a, b, FOLDS), (a + b) * 0.997)
	var along := (a * a - b * b + far * far) / (2.0 * far)
	var off := sqrt(maxf(a * a - along * along, 0.0))
	var back := chest.inverse()
	var palm := back * normal
	var line := back * way
	var from := back * zero
	var beside := back * over
	var liked := back * like.normalized()
	var aim := (liked - line * liked.dot(line)).normalized()
	var flat: Vector3 = _arm[i].palm
	# Which way is really up, however far he leans, and how high an elbow hangs at most. A shot takes it higher.
	var upward := back * Vector3.UP
	var highest := maxf(-0.17, gap.y - 0.12)
	var hangs: bool = minds_himself and figure.falls <= 0.0 and figure.pose.act != LiveMan.Do.SHOOT
	var best := _round[i]
	var least := INF
	for turn: float in TRIES:
		var at := clampf(_round[i] + turn, -2.4, 2.4)
		var side := from * cos(at) + beside * sin(at)
		var upper := (line * along + side * off) / a
		var fore := (line * far - upper * a) / b
		var hinge := side.cross(line)
		var roll := BseArm.roll_of(upper, hinge, out)
		var cost := roll * roll * 0.35 + 9.0 * pow(maxf(absf(roll) - 1.25, 0.0), 2.0) + much * (1.0 - side.dot(aim)) + turn * turn * 0.10
		# Everything else only adds to it.
		if cost >= least:
			continue
		# Not far behind him, not into his chest, and no higher than it has to be.
		cost += 9.0 * pow(maxf(-upper.z - 0.60, 0.0), 2.0) + 6.0 * pow(maxf(upper.y + 0.30, 0.0), 2.0) * float(line.y < 0.0) + 9.0 * pow(maxf(-upper.x * out - 0.30, 0.0), 2.0) + 0.75 * (1.0 + upper.y)
		if hangs:
			cost += 120.0 * pow(maxf(upper.dot(upward) * a - highest, 0.0), 2.0)
		# Where a shoulder can't go at all.
		cost += 30.0 * pow(maxf(-upper.x * out - can.most_across(upper.z) + 0.05, 0.0), 2.0) + 30.0 * pow(maxf(-upper.z - can.most_back(upper.y) + 0.05, 0.0), 2.0)
		if upper.x * out < 0.10 and upper.z < 0.45 and upper.y > -0.92:
			cost += 2.0 * (0.10 - upper.x * out)
		if cost >= least:
			continue
		# What the wrist and the forearm would have to do for the palm.
		var bend := asin(clampf(palm.dot(fore), -1.0, 1.0))
		cost += (bend * bend * 0.45 + 9.0 * pow(maxf(absf(bend) - 1.10, 0.0), 2.0)) * strict
		var level := palm - fore * palm.dot(fore)
		if level.length_squared() > 0.02:
			var plain := BseLimb.frame(fore, hinge) * flat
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
	var gap := chest.inverse() * (goal - skeleton.get_bone_global_pose(parts.upper).origin)
	var way := gap.normalized()
	# With a folded arm the hand is up but the upper arm isn't, and the shoulder goes by the upper arm.
	var long := smoothstep(0.26, 0.56, gap.length())
	var up := (lerpf(0.34, 0.62, long) * smoothstep(-0.25, 0.92, way.y) - 0.05) * share
	var ahead := (0.34 * maxf(way.z, 0.0) * smoothstep(0.30, 0.62, gap.length()) - 0.20 * maxf(-way.z, 0.0) + 0.16 * maxf(-way.x * out, 0.0)) * share
	# The shoulder blade swings up under a raised arm and takes the joint with it, up and in towards the ear. It has to get there too.
	var goes := _blades[i].step(Vector3(up, ahead, smoothstep(0.10, 0.90, way.y) * long * share), _time, 110.0)
	up = goes.x
	ahead = goes.y
	var lift := clampf(goes.z, 0.0, 1.0)
	var turn := Basis(chest.y, -ahead * out) * Basis(chest.z, up * out)
	var raised := turn * skeleton.get_bone_global_pose(_chest).basis.orthonormalized() * parts.collar_basis
	var was := skeleton.get_bone_global_pose(parts.collar).basis.orthonormalized()
	_aim(skeleton, parts.collar, Basis(was.get_rotation_quaternion().slerp(raised.get_rotation_quaternion(), share)))
	lifted[i] = lift
	var at := skeleton.get_bone_global_pose(parts.upper)
	var home := skeleton.get_bone_global_pose(parts.collar) * skeleton.get_bone_rest(parts.upper).origin
	at.origin = home + (chest.y * BLADE_UP - chest.x * out * BLADE_IN + chest.z * BLADE_FRONT) * lift * size
	skeleton.set_bone_global_pose(parts.upper, at)


## Which way the palm looks and where its middle goes, in the skeleton's space.
func _wish(i: int, forward: Vector3, outward: Vector3, into: Transform3D, hand: Vector3) -> Array[Vector3]:
	var one := figure
	var ball := into * (one.ball_at + ahead)
	var goal := into * (hand + ahead)
	# There is air between the palm and the ball: it lies on the pads.
	var round := Ball.RADIUS / one.shape().even + 0.010 + _room[i]
	var strong := i == one.pose.main_hand
	var on := one.hand_ball[i]
	var act := one.pose.act
	if one.shown[i] and on <= 0.0:
		var looks_to: Vector3 = one.shown[i][1]
		return [(outward * looks_to.x + Vector3.UP * looks_to.y + forward * looks_to.z).normalized(), goal]
	# From the middle of the ball to the palm.
	var from := goal - ball
	from = from.normalized() if from.length_squared() > 0.0004 else outward
	if one.pose.has_ball:
		if one.pose.dribbles:
			# The engine knows how far round the ball the hand is.
			from = into.basis * one.pose.palm.normalized() - forward * 0.12
		elif act == LiveMan.Do.SHOOT:
			# By the chest the hand comes behind the ball, and under it on the way up, so that it lies on the fingers of a wrist that is
			# bent back. The other hand is only beside it.
			var over := smoothstep(-0.32, 0.02, ball.y - _shoulder)
			from = (-forward * 0.58 - Vector3.UP * 0.80 + outward * 0.14).lerp(outward * 0.42 - forward * 0.78 - Vector3.UP * 0.30, 1.0 - over) if strong else outward * 0.95 - Vector3.UP * 0.12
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
	var round_it := _sides[i]
	if on <= 0.0 or not one.pose.has_ball:
		round_it.reset()
	elif one.pose.dribbles and (round_it.at == Vector3.ZERO or round_it.at.dot(from) > 0.995):
		# In a dribble the hand is where the engine has it. Out of both hands it comes round to the top first.
		round_it.reset()
	else:
		if round_it.at == Vector3.ZERO:
			# It starts on the side of the ball where he touched it.
			var now := into * palms[i] - ball
			round_it.step(now.normalized() if now.length_squared() > 0.0025 and now.length() < 0.35 else from, 0.0, SIDES_HARD)
		from = round_it.step(from, _time, SIDES_HARD)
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

