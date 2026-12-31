class_name BseFingers
extends RefCounted
## The fingers of both hands of one skeleton, round a ball or round a bar. Each joint has the range of a real one and nothing can move it further, and each bone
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
			set.append({"bones": bones, "long": long, "from": places[0].origin, "way": way, "folds": folds, "turns": turns, "hinges": hinges, "is_thumb": is_thumb, "aside": aside, "spread": TOGETHER[set.size()], "at": set.size(), "now": [0.2, 0.3, 0.2], "after": [0.2, 0.3, 0.2]})
		_fingers.append(set)


## Folds the fingers of a hand round a ball in the skeleton's space, or lets them hang easy. time 0 does it at once.
func fold(skeleton: Skeleton3D, i: int, holds: bool, ball: Vector3, round: float, time: float) -> void:
	clear[i] = 1.0
	var hand := skeleton.get_bone_global_pose(_hand[i])
	var middle := hand.affine_inverse() * ball
	var over := (round + FINGER) / hand.basis.get_scale().x
	var quick := 1.0 - exp(-time * 34.0) if time > 0.0 else 1.0
	for finger: Dictionary in _fingers[i]:
		var is_thumb: bool = finger["is_thumb"]
		var least := THUMB_LEAST if is_thumb else FINGER_LEAST
		var most := THUMB_MOST if is_thumb else FINGER_MOST
		var easy := THUMB_RELAXED if is_thumb else RELAXED
		var now: Array = finger["now"]
		var after: Array = finger["after"]
		var from: Vector3 = finger["from"]
		var spread := lerpf(finger["spread"], (SPREAD if holds else TOGETHER)[finger["at"]], 1.0 - exp(-time * 20.0) if time > 0.0 else 1.0)
		finger["spread"] = spread
		var to_side := Quaternion(finger["aside"], spread)
		var way: Vector3 = to_side * (finger["way"] as Vector3)
		var folds: Vector3 = to_side * (finger["folds"] as Vector3)
		var sum := 0.0
		for part in 3:
			var long: float = finger["long"][part]
			var wanted := easy[part]
			if holds:
				var to := middle - from
				var x := to.dot(way)
				var y := to.dot(folds)
				var reach := sqrt(x * x + y * y)
				if reach > 0.001:
					# Too far away to touch, he closes his hand a little and no more. The rest of the finger has to fit over the ball
					# too, even if it stays straight.
					wanted = 0.75
					var far := 0.0
					for next in range(part, 3):
						far += finger["long"][next]
						var off := over + ARCH[next]
						var need := (far * far + to.length_squared() - off * off) / (2.0 * far)
						wanted = minf(wanted, atan2(y, x) - acos(clampf(need / reach, -1.0, 1.0)) - sum)
				wanted = clampf(wanted, least[part], most[part])
			if holds and wanted < after[part]:
				# The ball is solid: it pushes a finger open at once. Closing takes its time.
				after[part] = wanted
				now[part] = minf(now[part], wanted)
			else:
				after[part] = lerpf(after[part], wanted, quick)
			now[part] = clampf(lerpf(now[part], after[part], quick), least[part], most[part])
			sum += now[part]
			skeleton.set_bone_pose_rotation(finger["bones"][part], (to_side if part == 0 else Quaternion.IDENTITY) * Quaternion(finger["hinges"][part], now[part]) * (finger["turns"][part] as Quaternion))
			from += (way * cos(sum) + folds * sin(sum)) * long
			if holds:
				var gap := from.distance_to(middle) * hand.basis.get_scale().x - round
				if gap < clear[i]:
					clear[i] = gap
					way_out[i] = (from - middle).normalized()
					nearest[i] = int(finger["at"]) * 10 + part


## From the bones of a hand to the skin of its palm.
const PALM := 0.020
## Side by side in a fist.
const FIST: Array[float] = [0.0, 0.05, 0.01, -0.03, -0.08]

# How a thumb goes over a bar, by hand and by where the bar is: [spread, first, second and third joint].
static var _thumbs := {}


## Closes a fist round a bar: at is any place on it and along its way, both in the skeleton's space, round is half its thickness.
## Every bone of a finger folds until it touches the bar, the tips stop at the palm, and the thumb goes over it from the other side.
func grip(skeleton: Skeleton3D, i: int, at: Vector3, along: Vector3, round: float) -> void:
	var hand := skeleton.get_bone_global_pose(_hand[i])
	var home := hand.affine_inverse()
	var spot := home * at
	var way_on := (home.basis * along).normalized()
	var over := (round + FINGER) / hand.basis.get_scale().x
	for finger: Dictionary in _fingers[i]:
		if finger["is_thumb"]:
			_thumb_over(skeleton, i, finger, spot, way_on, over)
			continue
		var to_side := Quaternion(finger["aside"], FIST[finger["at"]])
		var way: Vector3 = to_side * (finger["way"] as Vector3)
		var folds: Vector3 = to_side * (finger["folds"] as Vector3)
		var from: Vector3 = finger["from"]
		var base := from
		# Where the bar goes through the plane this finger folds in.
		var out := way.cross(folds)
		var through := way_on.dot(out)
		var middle := spot + way_on * ((from - spot).dot(out) / through) if absf(through) > 0.2 else spot
		var sum := 0.0
		for part in 3:
			var to := middle - from
			var x := to.dot(way)
			var y := to.dot(folds)
			var reach := sqrt(x * x + y * y)
			# A line from this joint that just touches the bar.
			var wanted := wrapf(atan2(y, x) - sum, -PI / 2.0, PI * 1.5) - asin(clampf(over / maxf(reach, 0.0001), -1.0, 1.0))
			wanted = clampf(wanted, FINGER_LEAST[part], FINGER_MOST[part])
			var long: float = finger["long"][part]
			var next := from
			for tries in 24:
				next = from + (way * cos(sum + wanted) + folds * sin(sum + wanted)) * long
				if (next - base).dot(finger["folds"]) >= PALM + FINGER * 0.6 or sum + wanted < PI / 2.0:
					break
				wanted -= 0.07
			wanted = maxf(wanted, FINGER_LEAST[part])
			sum += wanted
			from += (way * cos(sum) + folds * sin(sum)) * long
			finger["now"][part] = wanted
			finger["after"][part] = wanted
			skeleton.set_bone_pose_rotation(finger["bones"][part], (to_side if part == 0 else Quaternion.IDENTITY) * Quaternion(finger["hinges"][part], wanted) * (finger["turns"][part] as Quaternion))


func _thumb_over(skeleton: Skeleton3D, i: int, thumb: Dictionary, spot: Vector3, way_on: Vector3, over: float) -> void:
	var key := "%d %s %s" % [i, (spot - way_on * spot.dot(way_on)).snappedf(0.004), way_on.snappedf(0.06)]
	if not _thumbs.has(key):
		_thumbs[key] = _find_thumb(i, thumb, spot, way_on, over)
	var found: Array = _thumbs[key]
	var to_side := Quaternion(thumb["aside"], found[0])
	for part in 3:
		thumb["now"][part] = found[part + 1]
		thumb["after"][part] = found[part + 1]
		skeleton.set_bone_pose_rotation(thumb["bones"][part], (to_side if part == 0 else Quaternion.IDENTITY) * Quaternion(thumb["hinges"][part], found[part + 1]) * (thumb["turns"][part] as Quaternion))


## Tries the thumb in every way a real one goes and keeps the one that lies best on the bar, beside the first finger.
func _find_thumb(i: int, thumb: Dictionary, spot: Vector3, way_on: Vector3, over: float) -> Array:
	var index: Dictionary = _fingers[i][1]
	var up: Vector3 = index["folds"]
	var ahead: Vector3 = index["way"]
	# Away from the other fingers, where the bar passes the first one.
	var beside: Vector3 = ((index["from"] as Vector3) - (_fingers[i][2]["from"] as Vector3)).normalized()
	var place: Vector3 = index["from"] + beside * 0.017
	var on_bar := spot + way_on * (place - spot).dot(way_on)
	var rises := (up - way_on * up.dot(way_on)).normalized()
	var beyond := (ahead - way_on * ahead.dot(way_on)).normalized()
	var round_to := (rises * 0.90 + beyond * 0.42).normalized()
	var best := [0.5, 0.2, 0.2, 0.2]
	var least := INF
	for a in 17:
		var spread := lerpf(-0.4, 1.3, a / 16.0)
		var to_side := Quaternion(thumb["aside"], spread)
		var way: Vector3 = to_side * (thumb["way"] as Vector3)
		var folds: Vector3 = to_side * (thumb["folds"] as Vector3)
		for b in 10:
			var one := lerpf(THUMB_LEAST[0], THUMB_MOST[0], b / 9.0)
			for c in 7:
				var two := lerpf(THUMB_LEAST[1], THUMB_MOST[1], c / 6.0)
				for d in 7:
					var three := lerpf(THUMB_LEAST[2], THUMB_MOST[2], d / 6.0)
					var from: Vector3 = thumb["from"]
					var sum := 0.0
					var cost := 0.0
					for part in 3:
						sum += [one, two, three][part]
						var next := from + (way * cos(sum) + folds * sin(sum)) * float(thumb["long"][part])
						for share: float in ([0.6, 1.0] if part == 0 else [0.5, 1.0]):
							var off := from.lerp(next, share) - spot
							var gap := (off - way_on * off.dot(way_on)).length() - over
							if gap < 0.0:
								cost += gap * gap * 40.0
						from = next
					# The pad on the bar first, then beside the first finger, then as far round as it gets.
					var rest_off := from - on_bar
					var by := rest_off.dot(way_on)
					var out := rest_off - way_on * by
					cost += pow(out.length() - over, 2.0) * 6.0 + by * by * 0.6 + out.normalized().distance_squared_to(round_to) * over * over * 0.35
					if cost < least:
						least = cost
						best = [spread, one, two, three]
	return best
