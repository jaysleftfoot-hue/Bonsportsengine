class_name HandFingers
extends RefCounted
## The fingers of both hands of one skeleton. Each joint has the range of a real one and nothing can move it further, and each bone
## folds until it lies on the ball. For players in a game and in pictures.

## From the middle of a finger to its skin, and how long the last bone of one is.
const FINGER := 0.0095
const TIP := 0.024
## How far the three joints of a finger go, in radians: to the back of the hand and to the palm. Then the same for a thumb.
const FINGER_LEAST: Array[float] = [-0.26, 0.0, 0.0]
const FINGER_MOST: Array[float] = [1.45, 1.75, 1.15]
const THUMB_LEAST: Array[float] = [-0.20, -0.05, -0.10]
const THUMB_MOST: Array[float] = [0.75, 0.85, 1.10]
## Fingers with nothing to hold are half closed.
const RELAXED: Array[float] = [0.34, 0.55, 0.32]
## Hooked over a rim.
const HOOKED: Array[float] = [0.75, 1.20, 0.70]
const THUMB_HOOKED: Array[float] = [0.45, 0.45, 0.40]
## The hands of an official: a fist, and a flat hand.
const CLOSED: Array[float] = [1.35, 1.65, 1.05]
const THUMB_CLOSED: Array[float] = [0.55, 0.70, 0.80]
const FLAT: Array[float] = [0.02, 0.06, 0.04]
const THUMB_FLAT: Array[float] = [0.05, 0.08, 0.05]
const THUMB_RELAXED: Array[float] = [0.12, 0.25, 0.25]
## How far thumb, index, middle, ring and pinky stand to the side of the middle of the hand: hanging easy, and spread over a ball.
const TOGETHER: Array[float] = [0.55, 0.06, 0.01, -0.04, -0.10]
const SPREAD: Array[float] = [1.02, 0.27, 0.05, -0.17, -0.40]
## The pads carry the ball: how far the end of each bone stays off it.
const ARCH: Array[float] = [0.010, 0.005, 0.0]

## How far the finger bones of a hand on the ball are off its surface, at the nearest. Below 0 they would be in it.
var clear: Array[float] = [1.0, 1.0]
## The way out of the ball for the joint that is closest to it, seen from the hand.
var way_out: Array[Vector3] = [Vector3.UP, Vector3.UP]
var nearest: Array[int] = [0, 0]
var _hand: Array[int] = []
var _fingers: Array = []


func _init(skeleton: Skeleton3D) -> void:
	for side: String in ["_L", "_R"]:
		var rest := func(name: String) -> Transform3D: return skeleton.get_bone_global_rest(skeleton.find_bone(name + side))
		var hand: Transform3D = rest.call("hand")
		var home := hand.affine_inverse()
		var level := ((home * rest.call("middle_1").origin) as Vector3).cross((home * rest.call("index_1").origin) - (home * rest.call("pinky_1").origin)).normalized() * (1.0 if side == "_L" else -1.0)
		_hand.append(skeleton.find_bone("hand" + side))
		var long_way: Vector3 = (home * rest.call("middle_1").origin).normalized()
		var to_pinky: Vector3 = (home * rest.call("pinky_1").origin) - (home * rest.call("index_1").origin)
		to_pinky = (to_pinky - long_way * to_pinky.dot(long_way)).normalized()
		# Round this a finger goes to the side of the thumb.
		var aside := level * (1.0 if level.cross(long_way).dot(to_pinky) < 0.0 else -1.0)
		var set: Array[Dictionary] = []
		for name: String in ["thumb", "index", "middle", "ring", "pinky"]:
			var is_thumb := name == "thumb"
			var bones: Array[int] = []
			var places: Array[Transform3D] = []
			for part in 3:
				bones.append(skeleton.find_bone("%s_%d%s" % [name, part + 1, side]))
				places.append(home * skeleton.get_bone_global_rest(bones[part]))
			var long: Array[float] = [places[0].origin.distance_to(places[1].origin), places[1].origin.distance_to(places[2].origin), TIP]
			# Straight fingers lie flat with the palm. A thumb folds across it.
			var way := long_way
			var folds := level
			if is_thumb:
				way = (long_way + level * 0.42).normalized()
				folds = level * 0.8 + to_pinky * 0.6
			folds = (folds - way * folds.dot(way)).normalized()
			var hinge := way.cross(folds).normalized()
			var turns: Array[Quaternion] = []
			var before := Quaternion.IDENTITY
			var hinges: Array[Vector3] = []
			for part in 3:
				var own := places[part].basis.orthonormalized()
				var straight := (Basis(Quaternion(own.y, way)) * own).get_rotation_quaternion()
				turns.append(before.inverse() * straight)
				hinges.append(before.inverse() * hinge)
				before = straight
			set.append({"bones": bones, "long": long, "from": places[0].origin, "way": way, "folds": folds, "turns": turns, "hinges": hinges, "is_thumb": is_thumb, "aside": aside, "spread": TOGETHER[set.size()], "at": set.size(), "now": [0.2, 0.3, 0.2], "after": [0.2, 0.3, 0.2], "still": []})
		_fingers.append(set)


## near: he doesn't hold it, but it is there, and fingers make room for it.
## Folds the fingers of a hand round a ball in the skeleton's space, or lets them hang easy. time 0 does it at once.
func fold(skeleton: Skeleton3D, i: int, holds: bool, ball: Vector3, round: float, time: float, hooks := 0, near := false) -> void:
	clear[i] = 1.0
	var middle := Vector3.ZERO
	var over := 0.0
	var scale := 1.0
	if holds or near:
		var hand := skeleton.get_bone_global_pose(_hand[i])
		scale = hand.basis.get_scale().x
		middle = hand.affine_inverse() * ball
		over = (round + FINGER) / scale
	var quick := 1.0 - exp(-time * 34.0) if time > 0.0 else 1.0
	for finger: Dictionary in _fingers[i]:
		var is_thumb: bool = finger["is_thumb"]
		var least := THUMB_LEAST if is_thumb else FINGER_LEAST
		var most := THUMB_MOST if is_thumb else FINGER_MOST
		var easy := THUMB_RELAXED if is_thumb else RELAXED
		match hooks:
			LiveGesture.HOOKED:
				easy = THUMB_HOOKED if is_thumb else HOOKED
			LiveGesture.FIST:
				easy = THUMB_CLOSED if is_thumb else CLOSED
			LiveGesture.OPEN:
				easy = THUMB_FLAT if is_thumb else FLAT
			LiveGesture.THREE_UP:
				easy = THUMB_CLOSED if is_thumb else (CLOSED if int(finger["at"]) == 4 else FLAT)
		var still: Array = finger["still"]
		if holds or near or hooks > 0:
			still.clear()
		elif not still.is_empty():
			# A free finger that has come to rest stays as it is.
			for part in 3:
				skeleton.set_bone_pose_rotation(finger["bones"][part], still[part])
			continue
		var now: Array = finger["now"]
		var after: Array = finger["after"]
		var from: Vector3 = finger["from"]
		var spread := lerpf(finger["spread"], (SPREAD if holds else TOGETHER)[finger["at"]], 1.0 - exp(-time * 20.0) if time > 0.0 else 1.0)
		finger["spread"] = spread
		var to_side := Quaternion(finger["aside"], spread)
		var way: Vector3 = to_side * (finger["way"] as Vector3)
		var folds: Vector3 = to_side * (finger["folds"] as Vector3)
		var sum := 0.0
		var rests := not holds and not near and absf(spread - float(TOGETHER[finger["at"]])) < 0.002
		var turns: Array[Quaternion] = []
		for part in 3:
			var long: float = finger["long"][part]
			var wanted := easy[part]
			if holds or near:
				var to := middle - from
				var x := to.dot(way)
				var y := to.dot(folds)
				var reach := sqrt(x * x + y * y)
				if reach > 0.001:
					# Too far away to touch, he closes his hand a little and no more. The rest of the finger has to fit over the ball
					# too, even if it stays straight.
					wanted = 0.75 if holds else easy[part]
					var far := 0.0
					for next in range(part, 3):
						far += finger["long"][next]
						var off := over + ARCH[next]
						var need := (far * far + to.length_squared() - off * off) / (2.0 * far)
						wanted = minf(wanted, atan2(y, x) - acos(clampf(need / reach, -1.0, 1.0)) - sum)
				wanted = clampf(wanted, least[part], most[part])
			if (holds or near) and wanted < after[part]:
				# The ball is solid: it pushes a finger open at once. Closing takes its time.
				after[part] = wanted
				now[part] = minf(now[part], wanted)
			else:
				after[part] = lerpf(after[part], wanted, quick)
			now[part] = clampf(lerpf(now[part], after[part], quick), least[part], most[part])
			sum += now[part]
			var turned := Quaternion(finger["hinges"][part], now[part]) * (finger["turns"][part] as Quaternion)
			if part == 0:
				turned = to_side * turned
			skeleton.set_bone_pose_rotation(finger["bones"][part], turned)
			if holds or near:
				from += (way * cos(sum) + folds * sin(sum)) * long
				var gap := from.distance_to(middle) * scale - round
				if gap < clear[i]:
					clear[i] = gap
					way_out[i] = (from - middle).normalized()
					nearest[i] = int(finger["at"]) * 10 + part
			else:
				rests = rests and absf(now[part] - easy[part]) < 0.002
				turns.append(turned)
		if rests and hooks == 0:
			finger["still"] = turns


## The bones of a hand as lines in the skeleton's space: [from, to, whether it is a finger].
func segments(skeleton: Skeleton3D, i: int) -> Array:
	var found: Array = []
	var wrist := skeleton.get_bone_global_pose(_hand[i])
	for finger: Dictionary in _fingers[i]:
		var at := wrist
		var was := wrist.origin
		for part in 3:
			at = at * skeleton.get_bone_pose(finger["bones"][part])
			if part > 0 or not finger["is_thumb"]:
				found.append([was, at.origin, part > 0])
			was = at.origin
		found.append([was, was + at.basis.orthonormalized().y * 0.016, true])
	return found
