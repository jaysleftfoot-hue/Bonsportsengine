class_name TrueArms
extends RefCounted
## The last word on a skater's arms, whatever moved his hands before: an elbow is a hinge that points down his side, out or
## behind him, it is not in the ice and not in his own ribs, and a hand folds only so far on its forearm. His shoulders and,
## as far as his joints allow, his fists stay where they are. Footing runs it after everything else.

## How an elbow points when an arm hangs or holds something at ease, on him, for his left arm: out, down and back. How far
## round from there it goes either way, in radians.
const EASY := Vector3(0.7, -0.8, -0.5)
const ROUND := 1.45
## An arm that points nearly that way itself has no such side: below this much of it the elbow may be anywhere.
const TELLS := 0.35
## How fast an elbow swings round at most, in radians a second, and out of the ice or his own body.
const PACE := 14.0
const GETS_OUT := 26.0
## The deeper it is in there the quicker it gets out, so much for each metre, but never quicker than an arm is.
const DEEPER := 250.0
const QUICKEST := 40.0
## How fast a hand is moved out of him or the ice at most, in metres a second.
const HAND_PACE := 5.0
## The furthest a hand folds on its forearm and an elbow folds, in radians.
const MOST_WRIST := 1.35
const MOST_FOLD := 2.6
## And the furthest his forearm turns, from the thumb pointing back along the upper arm, in radians. An elbow that is less bent
## than this, as a sine, doesn't show it.
const MOST_TWIST := 1.3
const FOLDED := 0.3
## How far his upper arm turns inwards at ease, with the elbow ahead of him and straight out to the side, in radians.
const EASY_TURN := Vector2(1.5, 1.05)
## How far to the little finger's side of a fist the wrist is, in metres.
const LEANS := 0.050
## How far a hand that holds nothing comes round into line with its forearm: a loose one hangs a little to the side of its little finger.
const HANGS_IN := 0.45
## How far a hand on the stick bends towards the palm or the back before it rolls round the shaft instead, in radians.
const MOST_FLEX := 1.05
## How many ways round an elbow is tried where the one it has won't do.
const TRIES := 24
## Half the width and depth of his trunk under his clothes, for his own arms, in metres. A sleeve gives a little.
const TRUNK := Vector2(0.20, 0.145)
const SLEEVE := 0.035
const LIES := 0.06
## His thighs, thick at the hip and at the knee, with a sleeve lying on them, in metres.
const THIGH := Vector2(0.115, 0.095)
## A free hand has its thumb up and turned in this much, in radians.
const TURNED_IN := 0.5

## How fast a palm turns over at most, in radians a second: a hand that hangs, and one that holds the stick or is taking hold of it.
const PALM_PACE := Vector2(16.0, 22.0)
const HURRIES := 1.75

## Which way each elbow was drawn last, on his chest, lower hand first.
var _ways: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
## How far each hand was moved out of him or the ice.
var _moved: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _thighs: Array[Array] = []
## How far his top hand is without a stick, from 0 to 1.
var top_free := 0.0


## How each hand was drawn last, told by the stick and by its own forearm, and whether that is still good.
var _palms: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]
var _hung: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]
var _knows_palms := false


func forget() -> void:
	_knows_palms = false
	_ways.fill(Vector3.ZERO)
	_moved.fill(Vector3.ZERO)


## `free` is how far the lower hand is off the stick, from 0 to 1, and `lies` that he is on the ice or getting up from it. With `solid` it is
## his stick on the ice too, which goes along and stays out of everybody.
func run(skeleton: Skeleton3D, footing: SkaterFigure.Footing, free: float, lies: bool, solid: SolidBodies, delta: float) -> void:
	footing._find_body(skeleton)
	var chest := skeleton.get_bone_global_pose(footing._chest).basis.orthonormalized() * skeleton.get_bone_global_rest(footing._chest).basis.orthonormalized().inverse()
	_thighs.clear()
	for leg in footing.legs:
		_thighs.append([skeleton.get_bone_global_pose(leg[0]).origin, skeleton.get_bone_global_pose(leg[1]).origin])
	var stick := skeleton.get_bone_global_pose(footing._stick)
	# The stick stays where it is unless that hand has to go somewhere else.
	var held := stick
	stick.origin += _arm(skeleton, footing, footing._top_arm, 1, chest, top_free, lies, delta)
	skeleton.set_bone_global_pose(footing._stick, stick)
	if solid:
		solid.lone = free > 0.5
		stick = solid.clear_stick(skeleton, footing, stick, true, delta)
		_arm(skeleton, footing, footing._top_arm, 1, chest, top_free, lies, 0.0, false)
		skeleton.set_bone_global_pose(footing._stick, stick)
		if free < 0.99:
			var hand := skeleton.get_bone_global_pose(footing._arm[2])
			var goes := stick * held.affine_inverse() * hand
			skeleton.set_bone_global_pose(footing._arm[2], hand.interpolate_with(goes, 1.0 - free))
	_arm(skeleton, footing, footing._arm, 0, chest, free, lies, delta)


## The same elbows again for hands that were moved a little after that.
func follow(skeleton: Skeleton3D, footing: SkaterFigure.Footing, free: float, lies: bool) -> void:
	var chest := skeleton.get_bone_global_pose(footing._chest).basis.orthonormalized() * skeleton.get_bone_global_rest(footing._chest).basis.orthonormalized().inverse()
	_arm(skeleton, footing, footing._top_arm, 1, chest, top_free, lies, 0.0, false)
	_arm(skeleton, footing, footing._arm, 0, chest, free, lies, 0.0, false)


## The very last: no palm turns over from one picture to the next. One on the shaft rolls round it, and the fist stays where it is.
func calm_palms(skeleton: Skeleton3D, footing: SkaterFigure.Footing, free: float, lies: bool, delta: float) -> void:
	var held := skeleton.get_bone_global_pose(footing._stick)
	var stick := held.basis.get_rotation_quaternion()
	for which in 2:
		var limb := footing._arm if which == 0 else footing._top_arm
		var off := maxf(free, footing.hangs) if which == 0 else top_free
		var hand := skeleton.get_bone_global_pose(limb[2])
		var goes := hand.basis.get_rotation_quaternion()
		if _knows_palms and not lies:
			# What the stick does, the hand on it does too, and one that hangs goes with its forearm.
			var from := (stick * _palms[which]).slerp(skeleton.get_bone_global_pose(limb[1]).basis.get_rotation_quaternion() * _hung[which], off)
			var turns := from.angle_to(goes)
			var most := lerpf(PALM_PACE.y, PALM_PACE.x, off) * delta
			var fore := skeleton.get_bone_global_pose(limb[1]).origin.direction_to(hand.origin)
			if turns > most and (from.slerp(goes, most / turns) * Vector3.UP).angle_to(fore) > maxf(MOST_WRIST, hand.basis.y.angle_to(fore)):
				# Better quick than bent further than a wrist goes.
				most *= HURRIES
			if turns > most:
				goes = from.slerp(goes, most / turns)
				var fist := hand * Vector3(0, SkaterFigure.Footing.FIST, 0)
				var turned := Basis(goes)
				BseLimb.move_end(skeleton, limb, hand, (fist - turned.y * SkaterFigure.Footing.FIST - hand.origin) * (1.0 - off))
				skeleton.set_bone_global_pose(limb[2], Transform3D(turned, skeleton.get_bone_global_pose(limb[2]).origin))
		_palms[which] = stick.inverse() * goes
		_hung[which] = skeleton.get_bone_global_pose(limb[1]).basis.get_rotation_quaternion().inverse() * goes
	# It hangs on his top hand, but is where it should be already.
	skeleton.set_bone_global_pose(footing._stick, held)
	_knows_palms = true


## Where the wrist is for a hand that is placed by its fist: the heel of a hand that holds a stick lies off to the little finger's
## side, so that the shaft runs slanted across the palm. The glove is modelled that way (LEANS in tools/players/gloves.py).
static func wrist_of(hand: Transform3D) -> Vector3:
	return hand.origin - hand.basis.z.normalized() * LEANS


## Brings each forearm to its wrist, the elbow on the same side as before. A hand that holds nothing turns in line with its forearm.
func meet_wrists(skeleton: Skeleton3D, footing: SkaterFigure.Footing, free: float) -> void:
	var stick := skeleton.get_bone_global_pose(footing._stick)
	for which in 2:
		var limb := footing._arm if which == 0 else footing._top_arm
		var off := maxf(free, footing.hangs) if which == 0 else top_free
		var hand := skeleton.get_bone_global_pose(limb[2])
		var held := hand
		if off > 0.0:
			hand = Transform3D(hand.basis.rotated(hand.basis.x.normalized(), atan(LEANS / SkaterFigure.Footing.FIST) * HANGS_IN * off), hand.origin)
			# It hangs on the wrist where that was.
			hand.origin += wrist_of(held).lerp(held.origin, off) - wrist_of(hand)
		var shoulder := skeleton.get_bone_global_pose(limb[0]).origin
		var elbow := skeleton.get_bone_global_pose(limb[1]).origin
		var wrist := wrist_of(hand)
		var line := shoulder.direction_to(wrist)
		var way := (elbow - shoulder).slide(line)
		if way.length_squared() < 0.000001:
			continue
		way = way.normalized()
		var a := skeleton.get_bone_rest(limb[1]).origin.length()
		var b := skeleton.get_bone_rest(limb[2]).origin.length()
		for again in 3 if off <= 0.0 else 0:
			var fore := wrist - _elbow(shoulder, wrist, way, a, b)
			var flex := atan2(fore.dot(hand.basis.x), fore.dot(hand.basis.y))
			if absf(flex) <= MOST_FLEX + 0.01:
				break
			var fist := hand * Vector3(0, SkaterFigure.Footing.FIST, 0)
			hand.basis = hand.basis.rotated(hand.basis.z.normalized(), -signf(flex) * (absf(flex) - MOST_FLEX))
			hand.origin = fist - hand.basis.y * SkaterFigure.Footing.FIST
			wrist = wrist_of(hand)
			way = way.slide(shoulder.direction_to(wrist)).normalized()
		_bend(skeleton, limb, shoulder, Transform3D(hand.basis, wrist), way, a, b)
		skeleton.set_bone_global_pose(limb[2], hand)
	skeleton.set_bone_global_pose(footing._stick, stick)


## How far his hand had to go for it. Not `moves` is for a hand that was moved already. A picture that is drawn again, with no
## time gone by, is the same as before.
func _arm(skeleton: Skeleton3D, footing: SkaterFigure.Footing, limb: PackedInt32Array, which: int, chest: Basis, free: float, lies: bool, delta: float, moves := true) -> Vector3:
	var shoulder := skeleton.get_bone_global_pose(limb[0]).origin
	var hand := skeleton.get_bone_global_pose(limb[2])
	hand.basis = hand.basis.orthonormalized()
	var side := signf(skeleton.get_bone_global_rest(limb[0]).origin.x)
	var easy := (chest * (EASY * Vector3(side, 1, 1))).normalized()
	# His bones as long as they are: a hand that was moved on its own just now has pulled its own bone out of place.
	var a := skeleton.get_bone_rest(limb[1]).origin.length()
	var b := skeleton.get_bone_rest(limb[2]).origin.length()
	var elbow := skeleton.get_bone_global_pose(limb[1]).origin
	var held := hand.origin
	if moves and (lies or free > 0.5):
		# A hand that holds nothing isn't in his own body.
		hand.origin += _out_of(footing, hand.origin, side, SLEEVE)
		hand.origin += _off_thighs(footing, hand.origin)
		if lies:
			for place: Vector3 in [Vector3(0, SkaterFigure.Footing.FIST, 0), Vector3.ZERO]:
				# The knuckles as well.
				hand.origin.y += maxf(SkaterFigure.Footing.END_LIES - (hand * place).y, 0.0)
			hand.origin.y = maxf(hand.origin.y, SkaterFigure.Footing.END_LIES)
	var goes := hand.origin - held
	if moves:
		# Not all at once, though.
		goes = _moved[which].move_toward(goes, HAND_PACE * delta)
		_moved[which] = goes
		hand.origin = held + goes
	var way := _way(footing, shoulder, elbow, hand.origin, easy, chest, side, a, b, which, lies, delta, hand.basis.z if which == 0 and free < 0.5 and not lies else Vector3.ZERO)
	if free > 0.0:
		var fore := (hand.origin - _elbow(shoulder, hand.origin, way, a, b)).normalized()
		hand.basis = Basis(hand.basis.get_rotation_quaternion().slerp(_relaxed(fore, shoulder - hand.origin, chest * Vector3(side, 0, 0)).get_rotation_quaternion(), smoothstep(0.0, 1.0, free)))
	# A wrist that would fold too far turns the hand round what it holds, and the forearm comes along.
	for again in 3:
		var fore := (hand.origin - _elbow(shoulder, hand.origin, way, a, b)).normalized()
		var over := hand.basis.y.angle_to(fore) - MOST_WRIST
		if over <= 0.01:
			break
		var axis := hand.basis.y.cross(fore)
		if axis.length_squared() < 0.0001:
			break
		var fist := hand * Vector3(0, SkaterFigure.Footing.FIST, 0)
		hand.basis = Basis(axis.normalized(), over) * hand.basis
		if free < 0.5:
			hand.origin = fist - hand.basis.y * SkaterFigure.Footing.FIST
		var line := (hand.origin - shoulder).normalized()
		way = way.slide(line).normalized()
	_ways[which] = chest.inverse() * way
	_bend(skeleton, limb, shoulder, hand, way, a, b)
	return goes


## Which way the elbow points off the line from his shoulder to his hand. `thumb` is where the thumb of a hand that holds the
## stick points: the elbow goes where the forearm doesn't have to turn too far for it.
func _way(footing: SkaterFigure.Footing, shoulder: Vector3, elbow: Vector3, hand: Vector3, easy: Vector3, chest: Basis, side: float, a: float, b: float, which: int, lies: bool, delta: float, thumb := Vector3.ZERO) -> Vector3:
	var line := (hand - shoulder).normalized()
	var now := (elbow - shoulder).slide(line)
	var was := (chest * _ways[which]).slide(line)
	if now.length_squared() < 0.0004:
		now = was if was.length_squared() > 0.0004 else easy.slide(line)
	now = now.normalized()
	was = now if was.length_squared() < 0.0004 else was.normalized()
	var best := easy.slide(line)
	var tells := smoothstep(TELLS * 0.5, TELLS, best.length())
	if best.length_squared() < 0.0001:
		best = now
	best = best.normalized()
	var most := lerpf(PI, ROUND, tells)
	var drawn := best.signed_angle_to(was, line)
	var wants := best.signed_angle_to(now, line)
	if absf(wants) > most:
		# Past the end of it either way round would do: it stays on the side it is on.
		wants = most * (signf(drawn) if absf(drawn) > 0.1 else signf(wants))
	if thumb != Vector3.ZERO and _twisted(shoulder, hand, best.rotated(line, wants), thumb, a, b) > 0.0:
		var least := INF
		var from := wants
		for i in TRIES + 1:
			var by := lerpf(-most, most, float(i) / TRIES)
			var costs := absf(by - from) * 0.12 + absf(by - drawn) * 0.12
			if costs >= least:
				# Too far round to be worth a look.
				continue
			costs += _twisted(shoulder, hand, best.rotated(line, by), thumb, a, b)
			if costs < least:
				least = costs
				wants = by
	if not lies and _strained(shoulder, hand, best.rotated(line, wants), chest, side, a, b) > 0.0:
		# He lets the elbow down until the shoulder is at ease: no further than it has to, coming from where it was if that was all right.
		var from := wants
		var least := INF
		var ease := drawn
		if absf(drawn) > most or _strained(shoulder, hand, best.rotated(line, drawn), chest, side, a, b) > 0.0:
			for i in 9:
				var by := lerpf(-most, most, i / 8.0)
				var costs := absf(by - from) * 0.12 + absf(by - drawn) * 0.12
				if costs >= least:
					continue
				costs += _strained(shoulder, hand, best.rotated(line, by), chest, side, a, b)
				if costs < least:
					least = costs
					ease = by
		for i in 4:
			var half := (from + ease) * 0.5
			if _strained(shoulder, hand, best.rotated(line, half), chest, side, a, b) > 0.0:
				from = half
			else:
				ease = half
		wants = ease
	var pace := PACE
	var deep := _wrong(footing, shoulder, hand, best.rotated(line, drawn), side, a, b, lies)
	if deep > 0.012 or _wrong(footing, shoulder, hand, best.rotated(line, wants), side, a, b, lies) > 0.012:
		var least := INF
		var from := wants
		for i in TRIES + 1:
			var by := lerpf(-most, most, float(i) / TRIES)
			var costs := absf(by - from) * 0.3 + absf(by - drawn) * 0.5
			if costs >= least:
				continue
			costs += _wrong(footing, shoulder, hand, best.rotated(line, by), side, a, b, lies) * 40.0
			if costs < least:
				least = costs
				wants = by
		pace = minf(GETS_OUT + deep * DEEPER, QUICKEST)
	# Not the long way round through where it can't go, but for an elbow that has no such place just now.
	var goes := wants - drawn if tells > 0.0 else angle_difference(drawn, wants)
	return best.rotated(line, drawn + clampf(goes, -pace * delta, pace * delta))


## How far an elbow that way is in the ice, in him or, with the forearm, in his legs, in metres.
func _wrong(footing: SkaterFigure.Footing, shoulder: Vector3, hand: Vector3, way: Vector3, side: float, a: float, b: float, lies: bool) -> float:
	var elbow := _elbow(shoulder, hand, way, a, b)
	var wrong := _out_of(footing, elbow, side, SLEEVE).length() + _out_of(footing, elbow.lerp(hand, 0.5), side, SLEEVE).length()
	for thigh in _thighs:
		var near := Geometry3D.get_closest_points_between_segments(elbow, elbow.lerp(hand, 0.85), thigh[0], thigh[1])
		wrong += maxf(lerpf(THIGH.x, THIGH.y, near[1].distance_to(thigh[0]) / maxf((thigh[0] as Vector3).distance_to(thigh[1]), 0.01)) * footing.girth.z - near[0].distance_to(near[1]), 0.0)
	return wrong + maxf(LIES - elbow.y, 0.0) if lies else wrong


## How far a hand is from being out of his thighs, straight off them.
func _off_thighs(footing: SkaterFigure.Footing, place: Vector3) -> Vector3:
	var goes := Vector3.ZERO
	for thigh in _thighs:
		var on := Geometry3D.get_closest_point_to_segment(place + goes, thigh[0], thigh[1])
		var off := place + goes - on
		var deep := lerpf(THIGH.x, THIGH.y, on.distance_to(thigh[0]) / maxf((thigh[0] as Vector3).distance_to(thigh[1]), 0.01)) * footing.girth.z + SLEEVE - off.length()
		if deep > 0.0 and off.length_squared() > 0.0001:
			goes += off.normalized() * deep
	return goes


## How much too far his forearm would be turned with the elbow that way, in radians.
func _twisted(shoulder: Vector3, hand: Vector3, way: Vector3, thumb: Vector3, a: float, b: float) -> float:
	var elbow := _elbow(shoulder, hand, way, a, b)
	var fore := elbow.direction_to(hand)
	var back := elbow.direction_to(shoulder).slide(fore)
	var to := thumb.slide(fore)
	if back.length() < FOLDED or to.length_squared() < 0.01:
		return 0.0
	return maxf(back.angle_to(to) - MOST_TWIST, 0.0)


## How much further his upper arm would be turned inwards with the elbow that way than is easy for him, in radians.
func _strained(shoulder: Vector3, hand: Vector3, way: Vector3, chest: Basis, side: float, a: float, b: float) -> float:
	var elbow := _elbow(shoulder, hand, way, a, b)
	var upper := chest.inverse() * shoulder.direction_to(elbow)
	var fore := chest.inverse() * elbow.direction_to(hand)
	if sin(upper.angle_to(fore)) < TrueJoints.BENT:
		return 0.0
	return maxf(-lerpf(EASY_TURN.x, EASY_TURN.y, smoothstep(0.35, 0.95, upper.x * side)) - TrueJoints.twist(Basis.IDENTITY, upper, fore, side), 0.0)


func _elbow(shoulder: Vector3, hand: Vector3, way: Vector3, a: float, b: float) -> Vector3:
	var reach := _reach(shoulder.distance_to(hand), a, b)
	return BseLimb.joint(shoulder, shoulder.direction_to(hand), reach, a, b, way)


## No straighter than straight, and no further folded than an elbow goes.
func _reach(far: float, a: float, b: float) -> float:
	return clampf(far, BseLimb.nearest(a, b, MOST_FOLD), (a + b) * 0.999)


## How far a place is from being out of his trunk: to his front or to this arm's own side of him.
func _out_of(footing: SkaterFigure.Footing, place: Vector3, side: float, room: float) -> Vector3:
	var line := footing._ribs - footing._hips
	var from := footing._hips
	var up := (place - from).dot(line) / line.length_squared()
	if up < -0.3:
		return Vector3.ZERO
	var size := TRUNK
	if up > 1.0:
		from = footing._ribs
		line = footing._collar - footing._ribs
		up = (place - from).dot(line) / line.length_squared()
		if up > 0.75:
			return Vector3.ZERO
		size = TRUNK * lerpf(1.0, 0.75, maxf(up, 0.0))
	var aside := footing._body.x * -side
	var off := place - from - line * up
	var x := off.dot(aside)
	var z := off.dot(footing._body.z)
	var wide := size.x * footing.girth.x + room
	var deep := size.y * footing.girth.y + room
	if x * x / (wide * wide) + z * z / (deep * deep) >= 1.0:
		return Vector3.ZERO
	var ahead := deep * sqrt(maxf(1.0 - x * x / (wide * wide), 0.0)) - z
	var beside := wide * sqrt(maxf(1.0 - z * z / (deep * deep), 0.0)) - x
	return footing._body.z * ahead if ahead < beside and footing._body.z.y > -0.35 else aside * beside


## A hand in line with its forearm, with the thumb up and a little in.
func _relaxed(fore: Vector3, up: Vector3, aside: Vector3) -> Basis:
	up = up.slide(fore)
	if up.length_squared() < 0.0004:
		up = Vector3.UP.slide(fore)
	var inwards := aside.slide(fore)
	var thumb := (up.normalized() * cos(TURNED_IN) - inwards.normalized() * sin(TURNED_IN)).slide(fore).normalized()
	return Basis(fore.cross(thumb), fore, thumb)


## Puts the arm there with its elbow out to that side, folding about its hinge and nothing else.
func _bend(skeleton: Skeleton3D, limb: PackedInt32Array, shoulder: Vector3, hand: Transform3D, way: Vector3, a: float, b: float) -> void:
	var line := shoulder.direction_to(hand.origin)
	var elbow := _elbow(shoulder, hand.origin, way, a, b)
	hand.origin = shoulder + line * _reach(shoulder.distance_to(hand.origin), a, b)
	var hinge := way.cross(line)
	var to_elbow := skeleton.get_bone_rest(limb[1]).origin
	var to_hand := skeleton.get_bone_rest(limb[2]).origin
	var scaled := skeleton.get_bone_global_pose(limb[0]).basis.get_scale()
	var upper := BseLimb.turned((elbow - shoulder) / a, hinge, to_elbow / a, skeleton.get_bone_rest(limb[1]).basis.x.normalized())
	var lower := BseLimb.turned((hand.origin - elbow) / b, hinge, to_hand / b, Vector3.RIGHT)
	skeleton.set_bone_global_pose(limb[0], Transform3D(upper.scaled_local(scaled), shoulder))
	skeleton.set_bone_global_pose(limb[1], Transform3D(lower, elbow))
	skeleton.set_bone_global_pose(limb[2], hand)
