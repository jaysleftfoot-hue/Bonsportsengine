class_name GridironWearer
extends BseWearer
## Lays a player over his body like the others, and then turns the bones that only his clothes hang on: each sits in a joint and goes
## half as far as the limb below it, so that trousers bend round a knee in an arc and a pad stays on the kneecap. The same bones are
## in the clothes (FOLDS in tools/body/build_pads.py). And his shirt gives way in front where a thigh is pulled up against it (LAPS).

const HALF := {"knee_fold": "shin", "hip_fold": "thigh", "arm_fold": "upper_arm"}
## Sixteen spots on the front of the shirt, by row from below: what of the trunk each row hangs on, as in LAPS in build_pads.py.
const LAPS: Array[Dictionary] = [{"pelvis": 1.0}, {"pelvis": 0.72, "spine": 0.28}, {"spine": 0.65, "pelvis": 0.15, "chest": 0.20}, {"chest": 0.60, "spine": 0.40}]
const COLUMNS := 4
## How far cloth stays off a thigh, and how far it gives way at most, in metres.
const GAP := 0.018
const GIVES := 0.15
## The front of a thigh in trousers: how far it stands out from the bone, every so many metres from the hip.
const STEP := 0.04

## The bone, the one it follows, and how that one is turned when he stands as he was modelled.
var _halves: Array = []
var pelvis := 0
## Which way is forward for the pelvis bone.
var ahead_in_pelvis := Vector3.BACK
## Left and right: bone of the thigh, bone of the shin, forward for the bone, and how far the front stands out.
var _thighs: Array = []
## As they are now, in the space of the skeleton: hip, way to the knee, forward, length.
var _now: Array = []
## Each spot: [bone, its rest turn, row, side, and by bone of the trunk [share, where the spot is, where the cloth there is]].
var _laps: Array = []
## Where the spots are now and which way the shirt looks there, in the space of the skeleton.
var _spots := PackedVector3Array()
var _looks := PackedVector3Array()
## Bones of the trunk and how they are turned at rest.
var _trunk := {}

static var _fronts := {}
static var _cloths := {}


static func lap(row: int, column: int) -> String:
	return "lap_%d%d" % [row, column]


## Gives a skeleton these bones. `rest` gets their rests too. `shirt` is the skin of any shirt: it says where the spots are.
static func prepare(on: Skeleton3D, rest: Dictionary, shirt: Skin) -> void:
	for name: String in HALF:
		for side in SIDES:
			var like := on.find_bone(HALF[name] + side)
			var own := on.add_bone(name + side)
			on.set_bone_parent(own, on.get_bone_parent(like))
			on.set_bone_rest(own, on.get_bone_rest(like))
			on.reset_bone_pose(own)
			rest[name + side] = on.get_bone_rest(like)
	for i in shirt.get_bind_count():
		var name := str(shirt.get_bind_name(i))
		if name.begins_with("lap_"):
			var own := on.add_bone(name)
			on.set_bone_rest(own, shirt.get_bind_pose(i).affine_inverse())
			on.reset_bone_pose(own)
			rest[name] = on.get_bone_rest(own)


func _init(on: Skeleton3D, scale := 1.0) -> void:
	super(on, scale)
	pelvis = on.find_bone("pelvis")
	ahead_in_pelvis = on.get_bone_global_rest(pelvis).basis.inverse() * Vector3.BACK
	for name: String in HALF:
		for side in SIDES:
			_halves.append([on.find_bone(name + side), on.find_bone(HALF[name] + side), on.get_bone_rest(on.find_bone(HALF[name] + side)).basis.get_rotation_quaternion()])


## Tells it what he wears, as it was made and as it was fitted to him.
func dressed(shirt: Mesh, made: Skin, fitted: Skin, trousers: Mesh, legs: Skin, legs_fitted: Skin) -> void:
	var was := _binds(made)
	var now := _binds(fitted)
	if not was.has(lap(0, 0)):
		return
	for name: String in ["pelvis", "spine", "chest"]:
		var bone := skeleton.find_bone(name)
		_trunk[name] = [bone, skeleton.get_bone_global_rest(bone).basis.get_rotation_quaternion().inverse()]
	var cloth := _cloth_at(shirt, was)
	for row in LAPS.size():
		for column in COLUMNS:
			var name := lap(row, column)
			var rest: Transform3D = (was[name] as Transform3D).affine_inverse()
			var parts := []
			for bone: String in LAPS[row]:
				parts.append([bone, LAPS[row][bone], (now[bone] as Transform3D) * rest.origin, (now[bone] as Transform3D) * (cloth[name] as Vector3)])
			_laps.append([skeleton.find_bone(name), rest.basis.get_rotation_quaternion(), row, 0 if column >= COLUMNS / 2 else 1, parts])
	was = _binds(legs)
	now = _binds(legs_fitted)
	for side in 2:
		var bone := "thigh" + SIDES[side]
		var wider := ((was[bone] as Transform3D).affine_inverse() * (now[bone] as Transform3D)).basis.z.length()
		var front := _front_of(trousers, was, side).duplicate()
		for i in front.size():
			front[i] *= wider
		_thighs.append([skeleton.find_bone(bone), skeleton.find_bone("shin" + SIDES[side]), skeleton.get_bone_global_rest(skeleton.find_bone(bone)).basis.inverse() * Vector3.BACK, front])


static func _binds(skin: Skin) -> Dictionary:
	var all := {}
	for i in skin.get_bind_count():
		all[str(skin.get_bind_name(i))] = skin.get_bind_pose(i)
	return all


## Where the cloth of a shirt is at each spot, as it was made.
static func _cloth_at(shirt: Mesh, binds: Dictionary) -> Dictionary:
	if _cloths.has(shirt):
		return _cloths[shirt]
	var spots := {}
	for name: String in binds:
		if name.begins_with("lap_"):
			spots[name] = (binds[name] as Transform3D).affine_inverse().origin
	for p: Vector3 in shirt.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if p.z < 0.03 or p.y > 1.45 or absf(p.x) > 0.19:
			continue
		for name: String in spots:
			var spot: Vector3 = spots[name]
			if absf(p.x - spot.x) < 0.02 and absf(p.y - spot.y) < 0.02 and p.z > spot.z:
				spots[name].z = p.z
	_cloths[shirt] = spots
	return spots


static func _front_of(trousers: Mesh, binds: Dictionary, side: int) -> PackedFloat32Array:
	var key := [trousers, side]
	if _fronts.has(key):
		return _fronts[key]
	var hip := (binds["thigh" + SIDES[side]] as Transform3D).affine_inverse().origin
	var knee := (binds["shin" + SIDES[side]] as Transform3D).affine_inverse().origin
	var way := (knee - hip).normalized()
	var ahead := Vector3.BACK.slide(way).normalized()
	var aside := way.cross(ahead)
	var out := PackedFloat32Array()
	out.resize(int((knee - hip).length() / STEP) + 2)
	out.fill(0.07)
	for p: Vector3 in trousers.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if p.z < hip.z or signf(p.x) != signf(hip.x):
			continue
		var off := p - hip
		if absf(off.dot(aside)) > 0.05:
			continue
		var i := roundi(off.dot(way) / STEP)
		if i >= 0 and i < out.size():
			out[i] = maxf(out[i], off.slide(way).length())
	_fronts[key] = out
	return out


func lay(p: PackedVector3Array, limp: bool, delta: float) -> void:
	super(p, limp, delta)
	for one: Array in _halves:
		skeleton.set_bone_pose_position(one[0], skeleton.get_bone_pose_position(one[1]))
		skeleton.set_bone_pose_rotation(one[0], (one[2] as Quaternion).slerp(skeleton.get_bone_pose_rotation(one[1]), 0.5))
	if _laps.is_empty():
		return
	_now.clear()
	for thigh: Array in _thighs:
		var at := skeleton.get_bone_global_pose(thigh[0])
		var down := skeleton.get_bone_global_pose(thigh[1]).origin - at.origin
		var long := down.length()
		down /= long
		_now.append([at.origin, down, (at.basis * (thigh[2] as Vector3)).slide(down).normalized(), long, thigh[3]])
	_give_way()


## How far the front of a thigh stands out from its bone, so many metres from the hip.
static func _out_at(front: PackedFloat32Array, along: float) -> float:
	var at := clampf(along / STEP, 0.0, front.size() - 1.001)
	return lerpf(front[int(at)], front[int(at) + 1], at - int(at))


## The front of the shirt hangs on the trunk, and where a thigh comes up into it, it lies on the thigh.
func _give_way() -> void:
	var at := {}
	var turns := {}
	for bone: String in _trunk:
		at[bone] = skeleton.get_bone_global_pose(_trunk[bone][0])
		turns[bone] = (at[bone] as Transform3D).basis.get_rotation_quaternion() * (_trunk[bone][1] as Quaternion)
	var rows: Array[Quaternion] = []
	for row in LAPS:
		var sum := Quaternion(0, 0, 0, 0)
		for bone: String in row:
			var turn: Quaternion = turns[bone]
			sum += turn * (float(row[bone]) * (-1.0 if sum.dot(turn) < 0.0 else 1.0))
		rows.append(sum.normalized())
	var down := (at["chest"] as Transform3D).origin.direction_to((at["pelvis"] as Transform3D).origin)
	_spots.clear()
	_looks.clear()
	for one: Array in _laps:
		var spot := Vector3.ZERO
		var cloth := Vector3.ZERO
		for part: Array in one[4]:
			var bone: Transform3D = at[part[0]]
			spot += bone * (part[2] as Vector3) * float(part[1])
			cloth += bone * (part[3] as Vector3) * float(part[1])
		var thigh: Array = _now[one[3]]
		# Only a thigh that is well up can reach him.
		if (thigh[1] as Vector3).dot(down) < 0.75:
			var off := cloth - (thigh[0] as Vector3)
			var along := off.dot(thigh[1])
			if along > -0.04 and along < float(thigh[3]) + 0.06:
				var front: Vector3 = thigh[2]
				var aside := off.dot((thigh[1] as Vector3).cross(front))
				# In the fold of the hip the trousers lie lower than on a straight leg.
				var out := (_out_at(thigh[4], along) + GAP) * lerpf(0.6, 1.0, smoothstep(0.03, 0.11, along))
				if absf(aside) < out:
					var sinks := sqrt(out * out - aside * aside) - off.dot(front)
					if sinks > 0.0:
						spot += front * minf(sinks, GIVES)
		_spots.append(spot)
		_looks.append(rows[one[2]] * Vector3.BACK)
		skeleton.set_bone_pose_position(one[0], spot)
		skeleton.set_bone_pose_rotation(one[0], rows[one[2]] * (one[1] as Quaternion))


## How a point of the world gets out of the front of his shirt, like out_of_thigh().
func out_of_shirt(point: Vector3, off: float) -> Vector3:
	var world := skeleton.global_transform
	var at := world.affine_inverse() * point
	var near := 0.0081
	var out := Vector3.ZERO
	for i in _spots.size():
		var from := at - _spots[i]
		var high := from.dot(_looks[i])
		var aside := from.length_squared() - high * high
		if aside < near and high > -0.16:
			near = aside
			out = _looks[i] * maxf(off / _scale - high, 0.0)
	return world.basis * out


## How a point of the world gets out of his thigh, in metres of the world; nothing when it is `off` outside of it.
func out_of_thigh(side: int, point: Vector3, off: float) -> Vector3:
	if _now.is_empty():
		return Vector3.ZERO
	var thigh: Array = _now[side]
	var world := skeleton.global_transform
	var from := world.affine_inverse() * point - (thigh[0] as Vector3)
	var along := from.dot(thigh[1])
	if along < -0.03 or along > float(thigh[3]) + 0.05:
		return Vector3.ZERO
	var away := from - (thigh[1] as Vector3) * along
	var far := away.length()
	var out := _out_at(thigh[4], along) + off / _scale
	if far >= out:
		return Vector3.ZERO
	# The shortest way, but out at the front when it is deep inside or behind: it hangs in front of him.
	var front: Vector3 = thigh[2]
	var ahead := away.dot(front)
	if far < 0.5 * out or ahead < -0.5 * far:
		var aside := away - front * ahead
		return world.basis * (front * (sqrt(maxf(out * out - aside.length_squared(), 0.0)) - ahead))
	return world.basis * (away * (out / far - 1.0))
