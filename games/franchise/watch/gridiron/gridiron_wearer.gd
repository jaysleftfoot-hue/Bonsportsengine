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
## Each spot: [bone, row, side, where the spot is, where the cloth there is], both as it was fitted to him.
var _laps: Array = []
## A row has a bone of its own that its spots hang on: [bone, [[bone of the trunk, its share, where that holds the middle of the row]],
## the middle of the row as it was fitted].
var _rows: Array = []
## The rows as they are now, and the spots that a thigh has pushed out.
var _frames: Array[Transform3D] = []
var _pushed := PackedInt32Array()
## Where the pelvis bone is, in the space of the skeleton.
var hips := Transform3D()
## Where the spots are now and which way the shirt looks there, in the space of the skeleton. Only worked out when a towel asks.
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
	var above := PackedInt32Array()
	for row in LAPS.size():
		above.append(on.add_bone("lap_row_%d" % row))
		rest["lap_row_%d" % row] = Transform3D()
	for i in shirt.get_bind_count():
		var name := str(shirt.get_bind_name(i))
		if name.begins_with("lap_"):
			var own := on.add_bone(name)
			on.set_bone_parent(own, above[name.substr(4, 1).to_int()])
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
		var parts := []
		for bone: String in LAPS[row]:
			parts.append([bone, float(LAPS[row][bone]), now[bone]])
		var still := _blend(parts, func(bone: String) -> Transform3D: return skeleton.get_bone_global_rest(_trunk[bone][0]))
		var middle := Vector3.ZERO
		for column in COLUMNS:
			var name := lap(row, column)
			var spot := (was[name] as Transform3D).affine_inverse().origin
			middle += spot / COLUMNS
			_laps.append([skeleton.find_bone(name), row, 0 if column >= COLUMNS / 2 else 1, still * spot, still * (cloth[name] as Vector3)])
			skeleton.set_bone_pose_position(_laps[-1][0], _laps[-1][3])
		for part: Array in parts:
			part[2] = (part[2] as Transform3D) * middle
		_rows.append([skeleton.find_bone("lap_row_%d" % row), parts, still * middle])
	was = _binds(legs)
	now = _binds(legs_fitted)
	for side in 2:
		var bone := "thigh" + SIDES[side]
		var wider := ((was[bone] as Transform3D).affine_inverse() * (now[bone] as Transform3D)).basis.z.length()
		var front := _front_of(trousers, was, side).duplicate()
		for i in front.size():
			front[i] *= wider
		_thighs.append([skeleton.find_bone(bone), skeleton.find_bone("shin" + SIDES[side]), skeleton.get_bone_global_rest(skeleton.find_bone(bone)).basis.inverse() * Vector3.BACK, front])


## How a row moves what was made for the trunk, when its bones are where `at` says.
static func _blend(parts: Array, at: Callable) -> Transform3D:
	var move := Transform3D(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO)
	for part: Array in parts:
		var one := (at.call(part[0]) as Transform3D) * (part[2] as Transform3D)
		move.basis.x += one.basis.x * float(part[1])
		move.basis.y += one.basis.y * float(part[1])
		move.basis.z += one.basis.z * float(part[1])
		move.origin += one.origin * float(part[1])
	return move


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
	hips = at["pelvis"]
	_frames.clear()
	_spots.clear()
	for row: Array in _rows:
		var sum := Quaternion(0, 0, 0, 0)
		var middle := Vector3.ZERO
		for part: Array in row[1]:
			var turn: Quaternion = turns[part[0]]
			var share: float = part[1]
			sum += turn * (share * (-1.0 if sum.dot(turn) < 0.0 else 1.0))
			middle += (at[part[0]] as Transform3D) * (part[2] as Vector3) * share
		sum = sum.normalized()
		middle -= sum * (row[2] as Vector3)
		_frames.append(Transform3D(Basis(sum), middle))
		skeleton.set_bone_pose_position(row[0], middle)
		skeleton.set_bone_pose_rotation(row[0], sum)
	for i in _pushed:
		skeleton.set_bone_pose_position(_laps[i][0], _laps[i][3])
	_pushed.clear()
	var down := (at["chest"] as Transform3D).origin.direction_to(hips.origin)
	for side in 2:
		var thigh: Array = _now[side]
		var way: Vector3 = thigh[1]
		# Only a thigh that is well up can reach him.
		if way.dot(down) >= 0.75:
			continue
		var front: Vector3 = thigh[2]
		var across := way.cross(front)
		for i in _laps.size():
			var one: Array = _laps[i]
			if one[2] != side:
				continue
			var frame := _frames[one[1]]
			var off := frame * (one[4] as Vector3) - (thigh[0] as Vector3)
			var along := off.dot(way)
			if along <= -0.04 or along >= float(thigh[3]) + 0.06:
				continue
			var aside := off.dot(across)
			# In the fold of the hip the trousers lie lower than on a straight leg.
			var out := (_out_at(thigh[4], along) + GAP) * lerpf(0.6, 1.0, smoothstep(0.03, 0.11, along))
			if absf(aside) >= out:
				continue
			var sinks := sqrt(out * out - aside * aside) - off.dot(front)
			if sinks > 0.0:
				skeleton.set_bone_pose_position(one[0], (one[3] as Vector3) + front * minf(sinks, GIVES) * frame.basis)
				_pushed.append(i)


## How a point gets out of the front of his shirt, in the space of the skeleton; nothing when it is `off` outside of it.
func out_of_shirt(at: Vector3, off: float) -> Vector3:
	if _spots.is_empty():
		_looks.clear()
		for one: Array in _laps:
			_spots.append(_frames[one[1]] * skeleton.get_bone_pose_position(one[0]))
			_looks.append(_frames[one[1]].basis.z)
	var near := 0.0081
	var out := Vector3.ZERO
	for i in _spots.size():
		var from := at - _spots[i]
		var high := from.dot(_looks[i])
		var aside := from.length_squared() - high * high
		if aside < near and high > -0.16:
			near = aside
			out = _looks[i] * maxf(off - high, 0.0)
	return out


## How a point gets out of his thigh, like out_of_shirt().
func out_of_thigh(side: int, at: Vector3, off: float) -> Vector3:
	if _now.is_empty():
		return Vector3.ZERO
	var thigh: Array = _now[side]
	var from := at - (thigh[0] as Vector3)
	var along := from.dot(thigh[1])
	if along < -0.03 or along > float(thigh[3]) + 0.05:
		return Vector3.ZERO
	var away := from - (thigh[1] as Vector3) * along
	var far := away.length()
	var out := _out_at(thigh[4], along) + off
	if far >= out:
		return Vector3.ZERO
	# The shortest way, but out at the front when it is deep inside or behind: it hangs in front of him.
	var front: Vector3 = thigh[2]
	var ahead := away.dot(front)
	if far < 0.5 * out or ahead < -0.5 * far:
		var aside := away - front * ahead
		return front * (sqrt(maxf(out * out - aside.length_squared(), 0.0)) - ahead)
	return away * (out / far - 1.0)
