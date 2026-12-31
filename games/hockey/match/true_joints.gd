class_name TrueJoints
extends RefCounted
## What a body can take. If it would break a bone or pull a joint out in real life, it doesn't happen: whatever moved him, a blow, a fall,
## a stick he reaches with, his back, his neck and his shoulders stop at the furthest a player's go. The back and the neck are held in before
## his arms and legs are put in their places, and the shoulders last of all: a hand that would need more than that comes along with its arm.

## The back and the neck in the order they carry each other. How far each goes is in assets/players/rig.json.
const COLUMN: Array[String] = ["spine", "chest", "neck", "head"]
const NECK: Array[String] = ["neck", "head"]
## How far behind him an upper arm goes, as the sine of it: hanging, straight out to the side, and above his head.
const BEHIND := Vector3(0.80, 0.42, 0.10)
## How far across his chest, as the sine of it: in front of him, and behind his back.
const ACROSS := Vector2(0.72, 0.15)
## How far above his shoulder, as the sine of it. In shoulder pads nobody gets his arm all the way up.
const ABOVE := 0.82
## How far the upper arm turns about itself, inwards and outwards, in radians: a high elbow with the forearm hanging down is nearly all of it. And how bent an elbow has to be to show it.
const TURNS := Vector2(-2.1, 1.6)
const BENT := 0.3
## The furthest a hand folds on its forearm, in radians.
const WRIST := 1.35
## Sideways it goes much less far: towards the thumb and towards the little finger, in radians.
const WRIST_SIDE := Vector2(0.384, 0.663)
## How fast an elbow swings round, in radians a second, and of somebody on the ice how fast his shoulder moves, turns and his
## elbow folds, in radians a second.
const SWINGS := 20.0
const SHOULDER_GOES := 9.0
const SHOULDER_TURNS := 13.0
const FOLDS := 14.0
## And how fast his hand goes with all of those together, as seen from his chest, in metres a second.
const HAND_GOES := 9.0
const ELBOW_GOES := 5.0
## How much faster an elbow gets out of the ice or his own body.
const GETS_OUT := 1.8
## How far on its way round an elbow keeps to the side it set out on, in radians past where it is right again.
const KEEPS_ON := 0.35
## How far a hand slides on the shaft before the stick has to come along, and how far an arm stays from the middle of his helmet, in metres.
const SLIDES := 0.08
const HEAD := 0.17

## How long his collarbone is, in metres, and how far it goes up, back and ahead, in radians.
const COLLARBONE := 0.15
const RISES := 0.45
const AHEAD := Vector2(-0.25, 0.4)

static var _limits := {}


## Holds his back and his neck within what they can do.
static func column(skeleton: Skeleton3D) -> void:
	_hold(skeleton, COLUMN)


## The same for somebody who holds a stick: his hands and the stick stay where they were, and only his shoulders come along. Where his arm
## doesn't reach that far any more, the stick comes as far as it has to, and not into the ice.
static func back(skeleton: Skeleton3D, footing: SkaterFigure.Footing) -> void:
	var stick := skeleton.get_bone_global_pose(footing._stick)
	var limbs: Array[PackedInt32Array] = [footing._arm, footing._top_arm]
	var hands: Array[Transform3D] = [skeleton.get_bone_global_pose(limbs[0][2]), skeleton.get_bone_global_pose(limbs[1][2])]
	column(skeleton)
	var short := Vector3.ZERO
	for i in 2:
		var now := skeleton.get_bone_global_pose(limbs[i][2]).origin
		if now.distance_squared_to(hands[i].origin) > 0.0000001:
			BseLimb.move_end(skeleton, limbs[i], Transform3D(hands[i].basis, now), hands[i].origin - now)
		collarbone(skeleton, footing, limbs[i], footing._chest)
		short = skeleton.get_bone_global_pose(limbs[i][2]).origin - hands[i].origin
	if footing.empty < 1.0:
		var held := stick
		stick.origin += short
		if short.length_squared() > 0.000001:
			stick = _on_the_ice(skeleton, footing, held, stick)
		skeleton.set_bone_global_pose(footing._stick, stick)


static func neck(skeleton: Skeleton3D) -> void:
	_hold(skeleton, NECK)


static func _hold(skeleton: Skeleton3D, bones: Array[String]) -> void:
	for bone in bones:
		var at := skeleton.find_bone(bone)
		var held := _held(skeleton, at, bone)
		if held[1] > 0.001:
			skeleton.set_bone_pose_rotation(at, held[0])


## His collarbone: the model has none, so it is worked out here. An arm that goes up, ahead or across takes its shoulder along, about
## where the collarbone meets the breastbone, and his hand stays where it is.
static func collarbone(skeleton: Skeleton3D, footing: SkaterFigure.Footing, limb: PackedInt32Array, chest: int) -> void:
	var joint := skeleton.get_bone_global_pose(limb[0])
	var hand := skeleton.get_bone_global_pose(limb[2])
	var side := signf(skeleton.get_bone_global_rest(limb[0]).origin.x)
	var frame := facing(skeleton, chest)
	# From his shoulder to his hand: the elbow may still be anywhere.
	var way := frame.inverse() * joint.origin.direction_to(hand.origin)
	var up := smoothstep(-0.7, 0.8, way.y) * RISES
	var ahead := clampf(way.z * 0.6 - way.x * side * 0.5, -1.0, 1.0)
	ahead *= AHEAD.y if ahead > 0.0 else -AHEAD.x
	var bone := frame * Vector3(side * COLLARBONE, 0, 0)
	var turned := Basis(frame.y, -side * ahead) * (Basis(frame.z, side * up) * bone)
	joint.origin += turned - bone
	skeleton.set_bone_global_pose(limb[0], joint)
	var now := skeleton.get_bone_global_pose(limb[2])
	BseLimb.move_end(skeleton, limb, Transform3D(hand.basis, now.origin), hand.origin - now.origin)


## Holds a shoulder. The whole arm goes with it, hand and all. Says how far the hand had to go.
static func shoulder(skeleton: Skeleton3D, limb: PackedInt32Array, chest: int) -> Vector3:
	var pose := skeleton.get_bone_global_pose(limb[0])
	var elbow := skeleton.get_bone_global_pose(limb[1]).origin
	var hand := skeleton.get_bone_global_pose(limb[2]).origin
	var side := signf(skeleton.get_bone_global_rest(limb[0]).origin.x)
	var frame := facing(skeleton, chest)
	var points := pose.origin.direction_to(elbow)
	var goes := frame * reaches(frame.inverse() * points, side)
	var turn := Quaternion(points, goes) if points.dot(goes) < 0.99999 else Quaternion.IDENTITY
	var over := twist(frame, goes, turn * elbow.direction_to(hand), side)
	var back := clampf(over, TURNS.x, TURNS.y) - over
	if turn == Quaternion.IDENTITY and absf(back) < 0.001:
		return Vector3.ZERO
	turn = Quaternion(goes, -back * side) * turn
	pose.basis = Basis(turn) * pose.basis
	skeleton.set_bone_global_pose(limb[0], pose)
	return skeleton.get_bone_global_pose(limb[2]).origin - hand


## The last word on both arms and the stick: nothing past what a joint does, and nothing through the ice, the boards, his own body or his
## legs for it either. First the elbow goes where both are right and the hand stays. Only where there is no such place does the hand come
## along: it slides on the shaft as far as it can, and the stick turns about it for the rest.
static func settle(skeleton: Skeleton3D, footing: SkaterFigure.Footing, arms: TrueArms, lies: bool, delta: float) -> void:
	# A fall goes by the clock of the game, however fast the pictures come.
	if lies:
		delta = maxf(delta, footing.went_by)
	footing.went_by = 0.0
	if lies:
		_from_his_feet(skeleton, footing, arms)
	var stick := skeleton.get_bone_global_pose(footing._stick)
	var went := _settle_arm(skeleton, footing, arms, 1, lies, delta)
	if went.length_squared() > 0.000001 and footing.empty < 1.0:
		var held := stick
		var heel := stick * footing._blade[0]
		var shaft := stick.origin.direction_to(heel)
		# As far as he can, he only takes hold of it a little further along.
		went -= shaft * clampf(went.dot(shaft), -SLIDES, SLIDES)
		var now := (stick.origin + went).direction_to(heel)
		var turn := Quaternion(shaft, now) if shaft.dot(now) < 0.999999 else Quaternion.IDENTITY
		stick = Transform3D(Basis(turn) * stick.basis, stick.origin + went)
		stick = _on_the_ice(skeleton, footing, held, stick)
		var carried := stick * held.affine_inverse()
		var fist := skeleton.get_bone_global_pose(footing._top_arm[2])
		fist.basis = Basis(carried.basis.orthonormalized()) * fist.basis
		skeleton.set_bone_global_pose(footing._top_arm[2], fist)
		if footing.low_holds > 0.5:
			var other := skeleton.get_bone_global_pose(footing._arm[2])
			var goes := carried * other
			BseLimb.move_end(skeleton, footing._arm, Transform3D(goes.basis, other.origin), goes.origin - other.origin)
	_settle_arm(skeleton, footing, arms, 0, lies, delta)
	# A fist that holds the stick stays on it: the forearm comes to the hand rather than the hand off the shaft.
	if footing.empty < 1.0:
		_wrist_to_shaft(skeleton, footing, footing._top_arm)
	wrist(skeleton, footing._top_arm)
	# What is left of it the stick makes up for, turning on its heel: it is where his top hand is.
	if footing.empty < 1.0:
		var heel := stick * footing._blade[0]
		var shaft := stick.origin.direction_to(heel)
		var fist := skeleton.get_bone_global_pose(footing._top_arm[2]) * Vector3(0, SkaterFigure.Footing.FIST, 0)
		var off := (fist - stick.origin).slide(shaft)
		if off.length() > 0.004:
			var held := stick
			var turn := Quaternion((fist - off).direction_to(heel), fist.direction_to(heel))
			stick = Transform3D(Basis(turn) * stick.basis, heel + turn * (stick.origin - heel))
			stick = _on_the_ice(skeleton, footing, held, stick)
			if footing.low_holds > 0.5:
				var carried := stick * held.affine_inverse()
				var other := skeleton.get_bone_global_pose(footing._arm[2])
				var goes := carried * other
				BseLimb.move_end(skeleton, footing._arm, Transform3D(goes.basis, other.origin), goes.origin - other.origin)
		if footing.low_holds > 0.5:
			_wrist_to_shaft(skeleton, footing, footing._arm)
	wrist(skeleton, footing._arm)
	if lies:
		# Whatever came after: no hand is left in the ice.
		for limb: PackedInt32Array in [footing._top_arm, footing._arm]:
			var hand := skeleton.get_bone_global_pose(limb[2])
			if hand.origin.y < 0.0:
				BseLimb.move_end(skeleton, limb, hand, Vector3(0, -hand.origin.y, 0))
	# The stick stays where it is when only a hand turns on it.
	skeleton.set_bone_global_pose(footing._stick, stick)


## On his feet his arms are not kept here. The first picture of a fall takes them from where they were drawn last, or they would
## jump to wherever they are right on the ice.
static func _from_his_feet(skeleton: Skeleton3D, footing: SkaterFigure.Footing, arms: TrueArms) -> void:
	var picture := Engine.get_process_frames()
	if picture - footing.stood_in > 4 or not footing._hand_was[0].is_finite():
		return
	for which in 2:
		var kept: Array = arms.get_meta(_drawn(which), [])
		if not kept.is_empty() and int(kept[0]) >= footing.stood_in:
			continue
		var limb := footing._top_arm if which == 1 else footing._arm
		var side := signf(skeleton.get_bone_global_rest(limb[0]).origin.x)
		var elbow := footing._elbow_was[which]
		var hand := footing._hand_was[which]
		var upper := elbow.normalized()
		var fore := elbow.direction_to(hand)
		var out := footing.chest_was.inverse() * elbow.slide(hand.normalized())
		var aside := out.normalized() if out.length() > 0.03 else TrueArms.EASY.normalized() * Vector3(side, 1, 1)
		arms.set_meta(_drawn(which), [footing.stood_in, aside, twist(footing.chest_was, upper, fore, side), footing.chest_was.inverse() * upper, upper.angle_to(fore), footing.chest_was.inverse() * hand])


## Turns a stick about the hand that holds it until no more of its blade is under the ice or past the boards than before.
static func _on_the_ice(skeleton: Skeleton3D, footing: SkaterFigure.Footing, was: Transform3D, stick: Transform3D) -> Transform3D:
	var into := skeleton.global_transform
	var back := into.basis.inverse()
	var places := Array(footing._blade)
	places.append(footing._middle)
	for again in 4:
		var most := 0.004
		var from := Vector3.ZERO
		var by := Vector3.ZERO
		for place: Vector3 in places:
			var at := stick * place
			var before := was * place
			var goes := Vector3.UP * maxf(minf(before.y, 0.0) - at.y, 0.0)
			var there := into * at
			var flat := Vector2(there.x, there.z)
			var inside := MatchDirector.inside_rink(flat, 0.0)
			if inside.distance_squared_to(flat) > 0.0001:
				var then := into * before
				var past := Vector2(then.x, then.z)
				if inside.distance_to(flat) > past.distance_to(MatchDirector.inside_rink(past, 0.0)) + 0.005:
					goes += back * Vector3(inside.x - flat.x, 0, inside.y - flat.y)
			if goes.length() > most:
				most = goes.length()
				from = at - stick.origin
				by = goes
		if by == Vector3.ZERO:
			break
		var to := from + by
		stick.basis = Basis(Quaternion(from.normalized(), to.normalized())) * stick.basis
	return stick


## Arm 0 is his lower one and 1 the top one, as in TrueArms. Says how far the hand had to go.
static func _settle_arm(skeleton: Skeleton3D, footing: SkaterFigure.Footing, arms: TrueArms, which: int, lies: bool, delta: float) -> Vector3:
	var limb := footing._top_arm if which == 1 else footing._arm
	var frame := facing(skeleton, footing._chest)
	var side := signf(skeleton.get_bone_global_rest(limb[0]).origin.x)
	var a := skeleton.get_bone_rest(limb[1]).origin.length()
	var b := skeleton.get_bone_rest(limb[2]).origin.length()
	var began := skeleton.get_bone_global_pose(limb[2]).origin
	var head := skeleton.get_bone_global_pose(footing._head) * Vector3(0, 0.09, 0.01)
	var easy := frame * (TrueArms.EASY * Vector3(side, 1, 1))
	# An elbow swings on from where it was in the last picture. It never changes sides at once: between the two are places no shoulder goes.
	var was: Array = arms.get_meta(_drawn(which), [])
	var drawn := Vector3.ZERO
	# Some pictures are drawn twice, the second time with no time gone by: then everything stays where it is.
	if not was.is_empty() and Engine.get_process_frames() - int(was[0]) <= 4:
		if lies:
			# There he may take any way out: his arm goes there joint by joint, see _by_joints.
			var aims: Vector3 = arms.get_meta(_aim(which), Vector3.ZERO)
			if aims != Vector3.ZERO:
				drawn = frame * aims
		else:
			drawn = frame * (was[1] as Vector3)
	var swings := SWINGS * delta
	for again in 3:
		var from := skeleton.get_bone_global_pose(limb[0]).origin
		var elbow := skeleton.get_bone_global_pose(limb[1]).origin
		var hand := skeleton.get_bone_global_pose(limb[2])
		if again > 0:
			if lies and hand.origin.y < SkaterFigure.Footing.END_LIES:
				hand.origin.y = SkaterFigure.Footing.END_LIES
			var off := hand.origin - head
			if off.length() < HEAD:
				hand.origin = head + off.normalized() * HEAD
			hand.origin = from + (hand.origin - from).limit_length((a + b) * 0.999)
		var line := from.direction_to(hand.origin)
		var way := (elbow - from).slide(line)
		if way.length_squared() < 0.000001:
			break
		way = way.normalized()
		# A hand that is folded too far on its forearm tilts on what it holds.
		var over := folds(hand.basis, elbow.direction_to(hand.origin))
		if over.w > 0.01:
			var fist := hand * Vector3(0, SkaterFigure.Footing.FIST, 0)
			hand.basis = Basis(Vector3(over.x, over.y, over.z), over.w) * hand.basis
			hand.origin = fist - hand.basis.y.normalized() * SkaterFigure.Footing.FIST
			line = from.direction_to(hand.origin)
			way = way.slide(line).normalized()
		# A hand is at the end of its forearm, whatever pulled at it before.
		var whole := absf(elbow.distance_to(hand.origin) - b) < 0.001 and absf(from.distance_to(elbow) - a) < 0.001
		var middle := drawn.slide(line)
		var goes_on := middle.length() > 0.2 and not lies
		if lies and middle.length() > 0.2:
			way = middle.normalized()
		middle = middle.normalized()
		var wants := middle.signed_angle_to(way, line) if goes_on else 0.0
		var usual := easy.slide(line)
		var turned: float = arms.get_meta(_turning(which), 0.0)
		var past := middle.angle_to(usual) - TrueArms.ROUND if goes_on and usual.length() > TrueArms.TELLS else -1.0
		if past > (0.0 if turned != 0.0 else KEEPS_ON):
			if turned == 0.0:
				turned = signf(_round(frame, side, footing, arms, from, hand.origin, middle, usual, line, a, b, head, lies))
			wants = turned * PI
		elif past < 0.0:
			turned = 0.0
		arms.set_meta(_turning(which), turned)
		if again == 0 and whole and over.w <= 0.01 and absf(wants) <= swings and _wrong(frame, side, footing, arms, from, elbow, hand.origin, way, a, b, head, lies) < 0.012:
			break
		var least := INF
		var best := way
		var left := 0.0
		var fast := swings
		if goes_on and _wrong(frame, side, footing, arms, from, Vector3.INF, hand.origin, middle, a, b, head, lies) > 0.012:
			fast *= GETS_OUT
		for i in 9 if goes_on else 25:
			var by := (i + 1) / 2 * (PI / 12.0) * (1.0 if i % 2 == 1 else -1.0)
			var tries := way.rotated(line, by)
			if goes_on:
				by = lerpf(-fast, fast, i / 8.0)
				tries = middle.rotated(line, by)
				by -= clampf(wants, -fast, fast)
			var wrong := _wrong(frame, side, footing, arms, from, Vector3.INF, hand.origin, tries, a, b, head, lies)
			# Not the wrong way up, and not far from where it was.
			var costs := wrong * 40.0 + absf(by) * 0.8 + (maxf(tries.angle_to(usual) - TrueArms.ROUND, 0.0) * 6.0 if usual.length() > TrueArms.TELLS else 0.0)
			if costs < least:
				least = costs
				best = tries
				left = wrong
		arms._bend(skeleton, limb, from, hand, best, a, b)
		# The next picture starts from here, or his elbow would go to and fro between the two.
		arms._ways[which] = frame.inverse() * best
		if left < 0.012 or again == 2:
			break
		shoulder(skeleton, limb, footing._chest)
	shoulder(skeleton, limb, footing._chest)
	if lies:
		_out_of_the_way(skeleton, footing, arms, which, frame, side, a, b, head)
	_not_at_once(skeleton, footing, arms, which, frame, lies, a, b, delta)
	return skeleton.get_bone_global_pose(limb[2]).origin - began


## An elbow that has got to the wrong side of him goes back the way round that a shoulder can turn, though that may be the longer one.
static func _round(frame: Basis, side: float, footing: SkaterFigure.Footing, arms: TrueArms, from: Vector3, hand: Vector3, middle: Vector3, usual: Vector3, line: Vector3, a: float, b: float, head: Vector3, lies: bool) -> float:
	var short := middle.signed_angle_to(usual, line)
	var long := short - signf(short) * TAU
	var least := INF
	var best := short
	for way: float in [short, long]:
		var costs := absf(way) * 0.05
		for i in range(1, 7):
			costs += _wrong(frame, side, footing, arms, from, Vector3.INF, hand, middle.rotated(line, way * i / 7.0), a, b, head, lies)
		if costs < least:
			least = costs
			best = way
	return best


## However right the new place is, the arm of somebody on the ice gets there by moving. Keeps where the arm is for the next picture.
static func _not_at_once(skeleton: Skeleton3D, footing: SkaterFigure.Footing, arms: TrueArms, which: int, frame: Basis, lies: bool, a: float, b: float, delta: float) -> void:
	var limb := footing._top_arm if which == 1 else footing._arm
	var from := skeleton.get_bone_global_pose(limb[0]).origin
	var picture := Engine.get_process_frames()
	var was: Array = arms.get_meta(_drawn(which), [])
	var known := not was.is_empty() and picture - int(was[0]) <= 4
	var outward := signf(skeleton.get_bone_global_rest(limb[0]).origin.x)
	var now := _joints(skeleton, limb, frame, outward, was[2] if known else 0.0)
	if lies:
		var aims := (skeleton.get_bone_global_pose(limb[1]).origin - from).slide(from.direction_to(skeleton.get_bone_global_pose(limb[2]).origin))
		arms.set_meta(_aim(which), frame.inverse() * aims.normalized() if aims.length() > 0.03 else Vector3.ZERO)
		if known:
			now = _by_joints(was, now, delta)
			var hand := skeleton.get_bone_global_pose(limb[2])
			for again in 3:
				var elbow := from + frame * (now[0] as Vector3) * a
				hand.origin = _hand_from(frame, now, outward, elbow, b)
				# Still under the ice on its way there: the whole arm comes up.
				var deep := maxf(TrueArms.LIES - elbow.y, 0.0)
				var deeper := maxf(SkaterFigure.Footing.END_LIES - hand.origin.y, 0.0)
				var lifts := maxf(deep / a, deeper / maxf(from.distance_to(hand.origin), a))
				if lifts < 0.01 or again == 2:
					break
				var up := frame.inverse() * Vector3.UP
				var upper: Vector3 = now[0]
				var axis := upper.cross(up)
				if axis.length_squared() < 0.0001:
					break
				now[0] = reaches(upper.rotated(axis.normalized(), minf(lifts, 0.6)), outward)
			var at := from + frame * (now[0] as Vector3) * a
			var way := (at - from).slide(from.direction_to(hand.origin))
			if way.length() < 0.001:
				way = (frame * (TrueArms.EASY * Vector3(outward, 1, 1))).slide(from.direction_to(hand.origin))
			# Each joint keeps to its pace, but together they can still throw a hand or an elbow across. So the elbow goes no
			# further than an elbow gets, and the hand follows at the end of the forearm.
			var last := from + frame * (was[5] as Vector3)
			var elbow_was: Vector3 = from + frame * (was[3] as Vector3) * a
			var elbow_goes := from + (elbow_was + (at - elbow_was).limit_length(ELBOW_GOES * delta) - from).normalized() * a
			var hand_goes := last + (hand.origin - last).limit_length(HAND_GOES * delta)
			for again in 2:
				hand_goes.y = maxf(hand_goes.y, SkaterFigure.Footing.END_LIES)
				hand_goes = elbow_goes + elbow_goes.direction_to(hand_goes) * b
			hand.origin = hand_goes
			var line := from.direction_to(hand.origin)
			if (elbow_goes - from).slide(line).length() > 0.001:
				way = (elbow_goes - from).slide(line)
			way = way.slide(line).normalized()
			arms._bend(skeleton, limb, from, hand, way, a, b)
			now = _joints(skeleton, limb, frame, outward, now[1])
	else:
		arms.set_meta(_aim(which), Vector3.ZERO)
	var out := (skeleton.get_bone_global_pose(limb[1]).origin - from).slide(from.direction_to(skeleton.get_bone_global_pose(limb[2]).origin))
	# The elbow of an arm that is nearly straight tells nothing: then it is still the way it was.
	var side: Vector3 = frame.inverse() * out.normalized() if out.length() > 0.03 or not known else was[1]
	arms._ways[which] = side
	arms.set_meta(_drawn(which), [picture, side, now[1], now[0], now[2], frame.inverse() * (skeleton.get_bone_global_pose(limb[2]).origin - from)])


## An arm as its joints see it: which way the upper arm points on his chest, how far it is turned and how far the elbow is folded.
static func _joints(skeleton: Skeleton3D, limb: PackedInt32Array, frame: Basis, side: float, turned: float) -> Array:
	var from := skeleton.get_bone_global_pose(limb[0]).origin
	var elbow := skeleton.get_bone_global_pose(limb[1]).origin
	var upper := from.direction_to(elbow)
	var fore := elbow.direction_to(skeleton.get_bone_global_pose(limb[2]).origin)
	var folded := upper.angle_to(fore)
	return [frame.inverse() * upper, twist(frame, upper, fore, side) if sin(folded) > BENT else turned, folded]


## From one arm to another as far as its joints get in that time. What lies between two arms he can hold is an arm he can hold.
static func _by_joints(was: Array, to: Array, delta: float) -> Array:
	var before: Vector3 = was[3]
	var wants: Vector3 = to[0]
	var far := before.angle_to(wants)
	var axis := before.cross(wants)
	var upper := wants
	if far > SHOULDER_GOES * delta and axis.length_squared() > 0.000001:
		upper = before.rotated(axis.normalized(), SHOULDER_GOES * delta)
	return [upper, move_toward(was[2], to[1], SHOULDER_TURNS * delta), move_toward(was[4], to[2], FOLDS * delta)]


static func _hand_from(frame: Basis, arm: Array, side: float, elbow: Vector3, b: float) -> Vector3:
	var upper: Vector3 = frame * (arm[0] as Vector3)
	var off := (Quaternion(-frame.y, upper) * frame.z).rotated(upper, -side * float(arm[1]))
	return elbow + (upper * cos(arm[2]) + off * sin(arm[2])) * b


static func _aim(which: int) -> StringName:
	return &"aims_top" if which == 1 else &"aims_low"


static func _turning(which: int) -> StringName:
	return &"turns_top" if which == 1 else &"turns_low"


static func _drawn(which: int) -> StringName:
	return &"drawn_top" if which == 1 else &"drawn_low"


## Somebody on the ice whose arm is still in something with all of that: his hand goes to the nearest place where it isn't.
static func _out_of_the_way(skeleton: Skeleton3D, footing: SkaterFigure.Footing, arms: TrueArms, which: int, frame: Basis, side: float, a: float, b: float, head: Vector3) -> void:
	var limb := footing._top_arm if which == 1 else footing._arm
	var from := skeleton.get_bone_global_pose(limb[0]).origin
	var elbow := skeleton.get_bone_global_pose(limb[1]).origin
	var hand := skeleton.get_bone_global_pose(limb[2])
	var way := (elbow - from).slide(from.direction_to(hand.origin))
	if way.length_squared() < 0.000001:
		way = (frame * (TrueArms.EASY * Vector3(side, 1, 1))).slide(from.direction_to(hand.origin))
	way = way.normalized()
	if _wrong(frame, side, footing, arms, from, elbow, hand.origin, way, a, b, head, true) + maxf(SkaterFigure.Footing.END_LIES - hand.origin.y, 0.0) < 0.012:
		return
	var least := INF
	var best := way
	var goes := hand.origin
	for far: float in [0.0, 0.1, 0.2, 0.32]:
		for to: Vector3 in [Vector3.UP, frame.z, frame.x * side, -frame.y, (frame.z + Vector3.UP + frame.x * side).normalized()]:
			var place := hand.origin + to * far
			place.y = maxf(place.y, SkaterFigure.Footing.END_LIES)
			place = from + (place - from).limit_length((a + b) * 0.999)
			var line := from.direction_to(place)
			var start := way.slide(line)
			if start.length_squared() < 0.01:
				continue
			start = start.normalized()
			for i in 12:
				var by := (i + 1) / 2 * (PI / 6.0) * (1.0 if i % 2 == 1 else -1.0)
				var tries := start.rotated(line, by)
				var wrong := _wrong(frame, side, footing, arms, from, Vector3.INF, place, tries, a, b, head, true) + maxf(SkaterFigure.Footing.END_LIES - place.y, 0.0)
				var costs := wrong * 40.0 + absf(by) * 0.5 + place.distance_to(hand.origin) * 2.0
				if costs < least:
					least = costs
					best = tries
					goes = place
			if far == 0.0:
				break
		if least < 0.5:
			break
	hand.origin = goes
	arms._bend(skeleton, limb, from, hand, best, a, b)
	arms._ways[which] = frame.inverse() * best


## How wrong an arm is with its elbow out that way: in metres in something solid, and as much again for each radian past a joint's end.
static func _wrong(frame: Basis, side: float, footing: SkaterFigure.Footing, arms: TrueArms, from: Vector3, elbow: Vector3, hand: Vector3, way: Vector3, a: float, b: float, head: Vector3, lies: bool) -> float:
	if elbow == Vector3.INF:
		elbow = arms._elbow(from, hand, way, a, b)
	var upper := from.direction_to(elbow)
	var local := frame.inverse() * upper
	var over := twist(frame, upper, elbow.direction_to(hand), side)
	var near := Geometry3D.get_closest_point_to_segment(head, elbow, hand)
	return arms._wrong(footing, from, hand, way, side, a, b, lies) + maxf(HEAD - near.distance_to(head), 0.0) + local.angle_to(reaches(local, side)) + absf(clampf(over, TURNS.x, TURNS.y) - over)


## Points a forearm at its hand, whatever moved the hand last, and folds the hand no further on it than a wrist goes.
static func wrist(skeleton: Skeleton3D, limb: PackedInt32Array) -> void:
	var hand := skeleton.get_bone_global_pose(limb[2])
	var arm := skeleton.get_bone_global_pose(limb[1])
	var fore := arm.origin.direction_to(hand.origin)
	var along := arm.basis.y.normalized()
	if along.dot(fore) < 0.9999 and along.dot(fore) > -0.99:
		arm.basis = Basis(Quaternion(along, fore)) * arm.basis
		skeleton.set_bone_global_pose(limb[1], arm)
		skeleton.set_bone_global_pose(limb[2], hand)
	var over := folds(hand.basis, fore)
	if over.w <= 0.001:
		return
	hand.basis = Basis(Vector3(over.x, over.y, over.z), over.w) * hand.basis
	skeleton.set_bone_global_pose(limb[2], hand)


## Takes what a wrist can't do out of it by moving the forearm, with the fist where it is.
static func _wrist_to_shaft(skeleton: Skeleton3D, footing: SkaterFigure.Footing, limb: PackedInt32Array) -> void:
	for again in 3:
		var hand := skeleton.get_bone_global_pose(limb[2])
		var over := folds(hand.basis, skeleton.get_bone_global_pose(limb[1]).origin.direction_to(hand.origin))
		if over.w <= 0.01:
			return
		var fist := hand * Vector3(0, SkaterFigure.Footing.FIST, 0)
		var goes := Transform3D(Basis(Vector3(over.x, over.y, over.z), over.w) * hand.basis, hand.origin)
		BseLimb.move_end(skeleton, limb, goes, fist - goes * Vector3(0, SkaterFigure.Footing.FIST, 0))


## How far a hand is folded on its forearm past what a wrist does, in radians, and about which axis it has to come back. Towards the palm and
## the back of the hand it goes far, towards the thumb and the little finger much less.
static func folds(hand: Basis, fore: Vector3) -> Vector4:
	var along := hand.y.normalized()
	var angle := along.angle_to(fore)
	var axis := along.cross(fore)
	if angle < 0.05 or axis.length_squared() < 0.0001:
		return Vector4.ZERO
	var flat := Vector2(fore.dot(hand.x.normalized()), fore.dot(hand.z.normalized())).normalized()
	var sideways := WRIST_SIDE.x if flat.y < 0.0 else WRIST_SIDE.y
	var most := 1.0 / Vector2(flat.x / WRIST, flat.y / sideways).length()
	axis = axis.normalized()
	return Vector4(axis.x, axis.y, axis.z, maxf(angle - most, 0.0))


## Which way his chest is turned: x to his left, y up along his back, z to his front.
static func facing(skeleton: Skeleton3D, chest: int) -> Basis:
	return skeleton.get_bone_global_pose(chest).basis.orthonormalized() * skeleton.get_bone_global_rest(chest).basis.orthonormalized().inverse()


## The nearest an upper arm can point to `way`, on his chest.
static func reaches(way: Vector3, side: float) -> Vector3:
	var to := Vector3(way.x * side, way.y, way.z)
	for again in 8:
		var least := -(lerpf(BEHIND.y, BEHIND.x, -to.y) if to.y < 0.0 else lerpf(BEHIND.y, BEHIND.z, to.y))
		to.z = maxf(to.z, least)
		to.x = maxf(to.x, -lerpf(ACROSS.y, ACROSS.x, smoothstep(-0.2, 0.4, to.z)))
		to.y = minf(to.y, ABOVE)
		to = to.normalized()
	return Vector3(to.x * side, to.y, to.z) if to.distance_squared_to(Vector3(way.x * side, way.y, way.z)) > 0.000004 else way


## How far the upper arm is turned about itself, outwards, in radians. 0 is with the forearm pointing ahead of a hanging arm.
static func twist(frame: Basis, upper: Vector3, fore: Vector3, side: float) -> float:
	var off := fore.slide(upper)
	if off.length() < BENT or upper.dot(frame.y) > 0.98:
		return 0.0
	var ahead := Quaternion(-frame.y, upper) * frame.z
	return ahead.signed_angle_to(off, upper) * side * -1.0


## For the tests and the test rink: how deep his own stick is in him, in metres, by the part of him: "trunk", "leg" or "head".
static func stick_in(skeleton: Skeleton3D, footing: SkaterFigure.Footing) -> Dictionary:
	var at := func(bone: String) -> Vector3: return skeleton.get_bone_global_pose(skeleton.find_bone(bone)).origin
	var stick := skeleton.get_bone_global_pose(footing._stick)
	var butt := stick.origin
	var heel := stick * footing._blade[0]
	var parts: Array = [["trunk", at.call("pelvis"), at.call("chest"), 0.13], ["trunk", at.call("chest"), at.call("neck"), 0.12]]
	for side: String in ["_L", "_R"]:
		parts.append(["leg", (at.call("thigh" + side) as Vector3).lerp(at.call("shin" + side), 0.15), at.call("shin" + side), 0.08])
		parts.append(["leg", at.call("shin" + side), at.call("foot" + side), 0.06])
	var head := skeleton.get_bone_global_pose(skeleton.find_bone("head"))
	parts.append(["head", head * Vector3(0, 0.05, 0.01), head * Vector3(0, 0.12, 0.01), 0.10])
	var deep := {}
	for part: Array in parts:
		var near := Geometry3D.get_closest_points_between_segments(butt, heel, part[1], part[2])
		var into: float = part[3] - near[0].distance_to(near[1])
		if into > deep.get(part[0], 0.02):
			deep[part[0]] = into
	return deep


## For the tests and the test rink: how far each joint is past what it can do just now, in degrees.
static func broken(skeleton: Skeleton3D) -> Dictionary:
	var past := {}
	for bone in COLUMN:
		past[bone] = rad_to_deg(_held(skeleton, skeleton.find_bone(bone), bone)[1])
	var frame := facing(skeleton, skeleton.find_bone("chest"))
	for which: String in ["L", "R"]:
		var side := 1.0 if which == "L" else -1.0
		var joints: Array[Transform3D] = []
		for bone: String in ["upper_arm_", "forearm_", "hand_"]:
			joints.append(skeleton.get_bone_global_pose(skeleton.find_bone(bone + which)))
		var upper := joints[0].origin.direction_to(joints[1].origin)
		var fore := joints[1].origin.direction_to(joints[2].origin)
		var local := frame.inverse() * upper
		past["shoulder_" + which] = rad_to_deg(local.angle_to(reaches(local, side)))
		var over := twist(frame, upper, fore, side)
		past["shoulder_turn_" + which] = rad_to_deg(absf(clampf(over, TURNS.x, TURNS.y) - over))
		var gap := absf(joints[1].origin.distance_to(joints[2].origin) - skeleton.get_bone_rest(skeleton.find_bone("hand_" + which)).origin.length()) * 1000.0
		past["hand off his arm, mm " + which] = gap
		past["elbow_" + which] = maxf(rad_to_deg(upper.angle_to(fore)) - 150.0, 0.0)
		past["wrist_" + which] = rad_to_deg(folds(joints[2].basis, fore).w)
	return past


## A joint's turn held within its limits, and how far past them it was, in radians.
static func _held(skeleton: Skeleton3D, at: int, bone: String) -> Array:
	if not _limits.has(bone):
		var rig := RigData.of("skater")
		_limits[bone] = [rig.limit(bone, "x"), rig.limit(bone, "y"), rig.limit(bone, "z")]
	var rest := skeleton.get_bone_rest(at).basis.get_rotation_quaternion()
	var now := skeleton.get_bone_pose_rotation(at)
	var turned := rest.inverse() * now
	if turned.w < 0.0:
		turned = -turned
	var angle := turned.get_angle()
	if angle < 0.001:
		return [now, 0.0]
	var axis := turned.get_axis()
	# Every way at once it goes as far as an egg with the limits for its ends.
	var share := 0.0
	for i in 3:
		var most: Vector2 = _limits[bone][i]
		var one := axis[i] * angle
		share += pow(one / maxf(most.y if one > 0.0 else -most.x, 0.01), 2.0)
	share = sqrt(share)
	if share <= 1.0:
		return [now, 0.0]
	return [rest * Quaternion(axis, angle / share), angle * (1.0 - 1.0 / share)]
