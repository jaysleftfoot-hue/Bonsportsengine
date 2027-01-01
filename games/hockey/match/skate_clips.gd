class_name SkateClips
extends RefCounted
## Lays the keyed skating of assets/clips/skating.json into the animations of a player's model: how his trunk, his hips and his legs go.
## His arms and his stick stay as the model has them and go along with the trunk a little, as loose arms do. What he does with it in a
## game (when he pushes, how far he leans, what hits him, where the puck is) is the work of SkaterFigure, BodyMotion and Footing.
##
## The file has the form of the engine's gaits, and is made by tools/clips/make_skating.mjs from tools/clips/skating_keys.json.

const FILE := "res://assets/clips/skating.json"
## The lengths of his leg and half of it, in metres, and how high an ankle is above the ice he stands on.
const LEG := 0.92
const ANKLE := 0.14
## With a stick in front of him nobody's shoulders are quite square to where he goes, in degrees.
const SQUARE := -20.0
## How much of his lean is in his hips and how much in his back. The rest is in his chest.
const BENDS := Vector2(0.52, 0.80)
## How much of a leg's slant the boot goes along with: an ankle in a skate hardly tips sideways.
const EDGES := 0.6
## The arms, from the shoulder to the hand, and what hangs on the trunk.
const ARMS: Array[String] = ["_L", "_R"]

static var _done := {}
static var _read := {}


static func lay_into(animations: AnimationPlayer, skeleton: Skeleton3D) -> void:
	if _done.has(animations.get_animation("skate")):
		return
	if _read.is_empty():
		_read = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	# What the joints rest at goes by the clips the model came with.
	var stance := animations.get_animation("ready")
	stance.set_meta("middle_turns", SkaterFigure._middle_turns(animations, stance))
	if not animations.has_animation("stop_left"):
		# The model only stops to one side.
		animations.get_animation_library("").add_animation("stop_left", animations.get_animation("stop").duplicate())
	for gait: Dictionary in _read["gaits"]:
		if animations.has_animation(gait["name"]):
			_lay(gait, animations.get_animation(gait["name"]), skeleton)
	for move: String in _read["turns"]:
		if animations.has_animation(move):
			_turn(_read["turns"][move], animations.get_animation(move), skeleton)
	_done[animations.get_animation("skate")] = true


static func _lay(gait: Dictionary, clip: Animation, skeleton: Skeleton3D) -> void:
	var tracks := _tracks(clip, skeleton)
	var turns: Dictionary = tracks[0]
	var places: Dictionary = tracks[1]
	var frames: Array = gait["frames"]
	var made: Array[Array] = []
	for k in frames.size():
		made.append(_pose(gait, k, clip, skeleton, turns, places))
	made.append(made[0])
	_write(clip, skeleton, turns, places, made)


## Which track of a clip turns which joint, and which one moves it.
static func _tracks(clip: Animation, skeleton: Skeleton3D) -> Array[Dictionary]:
	var turns := {}
	var places := {}
	for track in clip.get_track_count():
		var bone := skeleton.find_bone(clip.track_get_path(track).get_concatenated_subnames())
		if clip.track_get_type(track) == Animation.TYPE_ROTATION_3D:
			turns[bone] = track
		elif clip.track_get_type(track) == Animation.TYPE_POSITION_3D:
			places[bone] = track
	return [turns, places]


## Puts these poses into a clip, evenly from its start to its end.
static func _write(clip: Animation, skeleton: Skeleton3D, turns: Dictionary, places: Dictionary, made: Array[Array]) -> void:
	for bone: int in turns:
		var track: int = turns[bone]
		while clip.track_get_key_count(track) > 0:
			clip.track_remove_key(track, 0)
		clip.track_set_interpolation_type(track, Animation.INTERPOLATION_CUBIC)
		var last := Quaternion.IDENTITY
		for k in made.size():
			var turn: Quaternion = (made[k][0] as Dictionary)[bone]
			if k > 0 and turn.dot(last) < 0.0:
				turn = -turn
			last = turn
			clip.rotation_track_insert_key(track, clip.length * k / (made.size() - 1), turn)
	var moves: int = places[skeleton.find_bone("pelvis")]
	while clip.track_get_key_count(moves) > 0:
		clip.track_remove_key(moves, 0)
	clip.track_set_interpolation_type(moves, Animation.INTERPOLATION_CUBIC)
	for k in made.size():
		clip.position_track_insert_key(moves, clip.length * k / (made.size() - 1), made[k][1])


## Every joint as a clip has it at a time, from his own spot.
static func _as_is(clip: Animation, time: float, skeleton: Skeleton3D, turns: Dictionary, places: Dictionary) -> Array[Transform3D]:
	var was: Array[Transform3D] = []
	for bone in skeleton.get_bone_count():
		var local := skeleton.get_bone_rest(bone)
		if turns.has(bone):
			local.basis = Basis(clip.rotation_track_interpolate(turns[bone], time))
		if places.has(bone):
			local.origin = clip.position_track_interpolate(places[bone], time)
		var above := skeleton.get_bone_parent(bone)
		was.append(was[above] * local if above >= 0 else local)
	return was


## How far every joint is turned in its own socket.
static func _locals(skeleton: Skeleton3D, turns: Dictionary, now: Array) -> Dictionary:
	var locals := {}
	for which: int in turns:
		var above := skeleton.get_bone_parent(which)
		var own: Basis = now[which].basis.orthonormalized()
		locals[which] = (own if above < 0 else now[above].basis.orthonormalized().inverse() * own).get_rotation_quaternion()
	return locals


## Winds his hips and shoulders up further in a shot and brings them round further after it. Hands, stick and skates stay where they are.
static func _turn(by: Array, clip: Animation, skeleton: Skeleton3D) -> void:
	var tracks := _tracks(clip, skeleton)
	var made: Array[Array] = []
	var pelvis := skeleton.find_bone("pelvis")
	var spine := skeleton.find_bone("spine")
	var chest := skeleton.find_bone("chest")
	for k in by.size():
		var was := _as_is(clip, clip.length * k / (by.size() - 1), skeleton, tracks[0], tracks[1])
		var now := was.duplicate()
		var hips := Basis(Vector3.UP, deg_to_rad(float(by[k][0])))
		now[pelvis] = Transform3D(hips * was[pelvis].basis, was[pelvis].origin + Vector3(by[k][2], -float(by[k][3]), 0))
		var shares := {spine: 0.5, chest: 1.0}
		for which: int in [spine, chest]:
			var up := (was[chest].origin - was[pelvis].origin).normalized()
			var round := Basis(up, deg_to_rad(lerpf(float(by[k][0]), float(by[k][0]) + float(by[k][1]), shares[which])))
			now[which] = Transform3D(round * was[which].basis, now[skeleton.get_bone_parent(which)] * was[skeleton.get_bone_parent(which)].affine_inverse() * was[which].origin)
		for name: String in ["neck", "head"]:
			var which := skeleton.find_bone(name)
			var above := skeleton.get_bone_parent(which)
			# His eyes stay on what he shoots at.
			now[which] = Transform3D(was[which].basis, now[above] * was[above].affine_inverse() * was[which].origin)
		for end in ARMS:
			_reach(skeleton, now, was, [skeleton.find_bone("thigh" + end), skeleton.find_bone("shin" + end), skeleton.find_bone("foot" + end)], pelvis, 0.995)
			_reach(skeleton, now, was, [skeleton.find_bone("upper_arm" + end), skeleton.find_bone("forearm" + end), skeleton.find_bone("hand" + end)], chest, 0.99)
		made.append([_locals(skeleton, tracks[0], now), now[pelvis].origin])
	_write(clip, skeleton, tracks[0], tracks[1], made)


## Bends a limb from where its top is now to where its end was.
static func _reach(skeleton: Skeleton3D, now: Array, was: Array[Transform3D], limb: Array[int], above: int, straight: float) -> void:
	var on: Transform3D = now[above] * was[above].affine_inverse()
	var top: Transform3D = on * was[limb[0]]
	var middle: Transform3D = on * was[limb[1]]
	var end: Transform3D = on * was[limb[2]]
	var solved := BseLimb.solve(top.origin, was[limb[2]].origin, top.origin.distance_to(middle.origin), middle.origin.distance_to(end.origin), was[limb[1]].origin - was[limb[0]].origin.lerp(was[limb[2]].origin, 0.5), 2.5, straight)
	now[limb[0]] = Transform3D(Basis(Quaternion((middle.origin - top.origin).normalized(), (solved[0] - top.origin).normalized())) * top.basis, top.origin)
	now[limb[1]] = Transform3D(Basis(Quaternion((end.origin - middle.origin).normalized(), (solved[1] - solved[0]).normalized())) * middle.basis, solved[0])
	now[limb[2]] = Transform3D(was[limb[2]].basis, solved[1])


## How every joint is turned in one frame, and where his hips are.
static func _pose(gait: Dictionary, k: int, clip: Animation, skeleton: Skeleton3D, turns: Dictionary, places: Dictionary) -> Array:
	var time := clip.length * k / (gait["frames"] as Array).size()
	# As the model has it.
	var was := _as_is(clip, time, skeleton, turns, places)
	var f: Array = gait["frames"][k]
	var hips: Array = gait["hips"][k]
	var skates: Array = gait["skates"][k]
	var up := Vector3(f[0][0], f[0][1], f[0][2])
	var turned := deg_to_rad(-float(f[1]))
	var shoulders := deg_to_rad(-float(f[2]) + SQUARE)
	var now := was.duplicate()
	var bone := func(name: String) -> int: return skeleton.find_bone(name)
	var pelvis: int = bone.call("pelvis")
	# His hips are turned and tipped as they are, and bent forward with a part of his back.
	var square := Basis(Vector3.UP, turned) * Basis(Vector3.BACK, deg_to_rad(float(hips[2])))
	var lean := Quaternion(Vector3.UP, up)
	now[pelvis] = Transform3D(Basis(Quaternion.IDENTITY.slerp(lean, BENDS.x)) * square, Vector3(hips[0], f[4], hips[1]) * LEG + Vector3(0, ANKLE, 0))
	for part: Array in [["spine", BENDS.y, 0.45], ["chest", 1.24, 1.0]]:
		var which: int = bone.call(part[0])
		var above: int = skeleton.get_bone_parent(which)
		now[which] = Transform3D(Basis(Quaternion.IDENTITY.slerpni(lean, part[1])) * Basis(Vector3.UP, lerpf(turned, shoulders, part[2])), now[above] * skeleton.get_bone_rest(which).origin)
	# He keeps looking where he looked, with a steady head.
	var chest: int = bone.call("chest")
	for name: String in ["neck", "head"]:
		var which: int = bone.call(name)
		now[which] = Transform3D(was[which].basis if name == "head" else Basis((now[chest].basis.get_rotation_quaternion() * was[chest].basis.get_rotation_quaternion().inverse() * was[which].basis.get_rotation_quaternion()).slerp(was[which].basis.get_rotation_quaternion(), 0.5)), now[skeleton.get_bone_parent(which)] * skeleton.get_bone_rest(which).origin)
	for side in 2:
		_lay_leg(skeleton, now, side, f[3], skates)
	_lay_arms(skeleton, now, was, chest, float(gait["arms"]))
	return [_locals(skeleton, turns, now), now[pelvis].origin]


static func _lay_leg(skeleton: Skeleton3D, now: Array, side: int, limbs: Array, skates: Array) -> void:
	var end: String = ARMS[side]
	var bones: Array[int] = [skeleton.find_bone("thigh" + end), skeleton.find_bone("shin" + end), skeleton.find_bone("foot" + end)]
	var thigh := Vector3(limbs[side * 3], limbs[side * 3 + 1], limbs[side * 3 + 2]).normalized()
	var shin := Vector3(limbs[6 + side * 3], limbs[7 + side * 3], limbs[8 + side * 3]).normalized()
	var toes := Basis(Vector3.UP, deg_to_rad(float(skates[side * 2]))) * Vector3.BACK
	var hinge := thigh.cross(shin)
	hinge = hinge.normalized() if hinge.length() > 0.08 else Vector3.UP.cross(toes).slide(thigh).normalized()
	now[bones[0]] = Transform3D(BseLimb.turned(thigh, hinge, skeleton.get_bone_rest(bones[1]).origin.normalized(), skeleton.get_bone_rest(bones[1]).basis.x.normalized()), now[skeleton.get_bone_parent(bones[0])] * skeleton.get_bone_rest(bones[0]).origin)
	now[bones[1]] = Transform3D(BseLimb.turned(shin, hinge, skeleton.get_bone_rest(bones[2]).origin.normalized(), Vector3.RIGHT), now[bones[0]] * skeleton.get_bone_rest(bones[1]).origin)
	# A boot is stiff: seen from the front it stands as his shin does, and so he is on his edge in a push.
	var aside := Vector3.UP.cross(toes)
	var upright := (Vector3.UP - aside * (shin.dot(aside) / maxf(-shin.y, 0.3)) * EDGES).normalized()
	toes = (toes.slide(upright).normalized()).rotated(upright.cross(toes).normalized(), deg_to_rad(float(skates[side * 2 + 1])))
	upright = upright.slide(toes).normalized()
	var flat := Basis(upright.cross(toes), upright, toes)
	now[bones[2]] = Transform3D(flat * skeleton.get_bone_global_rest(bones[2]).basis.orthonormalized(), now[bones[1]] * skeleton.get_bone_rest(bones[2]).origin)


## Both hands and the stick go as one piece, part of the way with his chest. His elbows follow.
static func _lay_arms(skeleton: Skeleton3D, now: Array, was: Array[Transform3D], chest: int, share: float) -> void:
	var limbs: Array[PackedInt32Array] = []
	for end in ARMS:
		limbs.append(PackedInt32Array([skeleton.find_bone("upper_arm" + end), skeleton.find_bone("forearm" + end), skeleton.find_bone("hand" + end)]))
	var along: Transform3D = now[chest] * was[chest].affine_inverse()
	var middle := (was[limbs[0][2]].origin + was[limbs[1][2]].origin) * 0.5
	var stays: Vector3 = middle + (now[chest].origin - was[chest].origin) * Vector3(1, 0.5, 1)
	var goes := Basis(Quaternion.IDENTITY.slerp(along.basis.get_rotation_quaternion(), share))
	var to: Vector3 = stays.lerp(along * middle, share)
	for limb in limbs:
		var shoulder: Transform3D = now[chest] * (was[chest].affine_inverse() * was[limb[0]])
		var elbow := now[chest] * (was[chest].affine_inverse() * was[limb[1]]) as Transform3D
		var hand := Transform3D(goes * was[limb[2]].basis, to + goes * (was[limb[2]].origin - middle))
		var carried := now[chest] * (was[chest].affine_inverse() * was[limb[2]]) as Transform3D
		var a := shoulder.origin.distance_to(elbow.origin)
		var b := elbow.origin.distance_to(carried.origin)
		var pole := elbow.origin - shoulder.origin.lerp(carried.origin, 0.5)
		var solved := BseLimb.solve(shoulder.origin, hand.origin, a, b, pole, 2.5)
		shoulder.basis = Basis(Quaternion((elbow.origin - shoulder.origin).normalized(), (solved[0] - shoulder.origin).normalized())) * shoulder.basis
		elbow.basis = Basis(Quaternion((carried.origin - elbow.origin).normalized(), (solved[1] - solved[0]).normalized())) * elbow.basis
		now[limb[0]] = shoulder
		now[limb[1]] = Transform3D(elbow.basis, solved[0])
		now[limb[2]] = Transform3D(hand.basis, solved[1])
