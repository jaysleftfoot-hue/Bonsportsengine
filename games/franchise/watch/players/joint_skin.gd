class_name JointSkin
extends RefCounted
## Gives elbows and knees a bony corner. As modelled the skin turned slowly from one bone to the next, so a bent arm looked like a
## hose. The tip of an elbow belongs to the forearm and a kneecap to the shin, and they go round the joint in one piece.

## The bones above and below each joint, how far the turn is spread out in metres, and how far the bony side reaches up.
const JOINTS := [
	{"above": "upper_arm", "below": ["forearm", "twist"], "end": "hand", "bony": -1.0, "soft": 0.036, "inside": 0.052, "up": 0.020, "thick": 0.040, "near": 0.085},
	{"above": "thigh", "below": ["shin"], "end": "foot", "bony": 1.0, "soft": 0.040, "inside": 0.075, "up": 0.024, "thick": 0.060, "near": 0.120},
]
const PARTS: Array[String] = ["skin", "arm_sleeve", "leg_sleeve", "elbow_pad", "knee_pad", "pants", "jersey", "shirt"]

static var _done := {}


## Changes the weights of a part once. Everybody shares the meshes.
static func fix(part: MeshInstance3D) -> void:
	var fits := false
	for name in PARTS:
		fits = fits or str(part.name).begins_with(name)
	if not fits or _done.has(part.mesh.get_rid()):
		return
	_done[part.mesh.get_rid()] = true
	var binds := {}
	var starts := {}
	for i in part.skin.get_bind_count():
		var bone := str(part.skin.get_bind_name(i))
		binds[bone] = i
		starts[bone] = part.skin.get_bind_pose(i).affine_inverse().origin
	# Clothes that were sewn with bones of their own in the joints bend well already.
	if binds.has("knee_fold_L") and not str(part.name).begins_with("skin"):
		return
	for surface in part.mesh.get_surface_count():
		var points: PackedVector3Array = part.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
		var data: PackedByteArray = RenderingServer.mesh_get_surface(part.mesh.get_rid(), surface).get("skin_data", PackedByteArray())
		if data.is_empty() or data.size() % points.size() != 0:
			continue
		var each := data.size() / points.size()
		for joint: Dictionary in JOINTS:
			for side: String in ["_L", "_R"]:
				if binds.has(joint["above"] + side) and binds.has(joint["end"] + side):
					_turn(data, points, each, joint, side, binds, starts)
		if str(part.name).begins_with("pants") and binds.has("pelvis"):
			for side: String in ["_L", "_R"]:
				_seat(data, points, each, side, binds, starts)
		if binds.has("chest") and binds.has("neck"):
			_collar(data, points, each, binds, starts)
		RenderingServer.mesh_surface_update_skin_region(part.mesh.get_rid(), surface, 0, data)


static func _turn(data: PackedByteArray, points: PackedVector3Array, each: int, joint: Dictionary, side: String, binds: Dictionary, starts: Dictionary) -> void:
	var bones := each / 4
	var above: int = binds[joint["above"] + side]
	var below: Array[int] = []
	for name: String in joint["below"]:
		below.append(binds[name + side])
	var middle: Vector3 = starts[joint["below"][0] + side]
	var along: Vector3 = ((starts[joint["end"] + side] as Vector3) - (starts[joint["above"] + side] as Vector3)).normalized()
	var bony := Vector3(0, 0, joint["bony"])
	bony = (bony - along * bony.dot(along)).normalized()
	var near: float = joint["near"]
	for i in points.size():
		var off := points[i] - middle
		var down := off.dot(along)
		if absf(down) > near or (off - along * down).length() > 0.11 or signf(points[i].x) != signf(middle.x):
			continue
		var at := i * each
		var total := 0
		var first := -1
		var second := -1
		var free := -1
		for k in bones:
			var bone := data.decode_u16(at + k * 2)
			var weight := data.decode_u16(at + bones * 2 + k * 2)
			if bone == above and weight > 0:
				first = k
				total += weight
			elif bone in below and weight > 0:
				total += weight
				if second < 0 or weight > data.decode_u16(at + bones * 2 + second * 2):
					second = k
			elif weight == 0:
				free = k
		if total < 6000 or (first < 0 and second < 0):
			continue
		var tip := clampf(off.dot(bony) / float(joint["thick"]), -1.0, 1.0)
		# On the inside of the bend the skin turns slowly, or the flesh there folds into a sharp notch.
		var soft := lerpf(joint["soft"], joint["inside"], maxf(-tip, 0.0))
		var share := smoothstep(-soft, soft, down + tip * float(joint["up"]))
		# What was modelled comes back away from the joint.
		var was := 0.0
		for k in bones:
			if data.decode_u16(at + k * 2) in below:
				was += data.decode_u16(at + bones * 2 + k * 2) / float(total)
		share = lerpf(share, was, smoothstep(near * 0.65, near, absf(down)))
		if first < 0:
			if free < 0:
				continue
			first = free
			data.encode_u16(at + first * 2, above)
		elif second < 0:
			if free < 0:
				continue
			second = free
			data.encode_u16(at + second * 2, below[0])
		var lower := int(total * share)
		# The parts of the forearm keep their shares of it.
		var own := 0
		for k in bones:
			if k != first and data.decode_u16(at + k * 2) in below:
				own += data.decode_u16(at + bones * 2 + k * 2)
		var given := 0
		for k in bones:
			if k != first and k != second and data.decode_u16(at + k * 2) in below:
				var part := int(lower * data.decode_u16(at + bones * 2 + k * 2) / float(maxi(own, 1)))
				data.encode_u16(at + bones * 2 + k * 2, part)
				given += part
		data.encode_u16(at + bones * 2 + second * 2, lower - given)
		data.encode_u16(at + bones * 2 + first * 2, total - lower)


## A collar lies round the neck on the trunk. As modelled it hung on the collarbones, and a raised arm pulled one side of it up into a
## step. Up to `NEAR` from the middle of the neck nearly all of it goes with the chest, from `FAR` on a shoulder has its own way again.
const NEAR := 0.090
const FAR := 0.170
const STAYS := 0.88


static func _collar(data: PackedByteArray, points: PackedVector3Array, each: int, binds: Dictionary, starts: Dictionary) -> void:
	var bones := each / 4
	var chest: int = binds["chest"]
	var neck: Vector3 = starts["neck"]
	for i in points.size():
		if points[i].y < neck.y - 0.14:
			continue
		var far := Vector2(points[i].x - neck.x, points[i].z - neck.z).length()
		var stays := STAYS * (1.0 - smoothstep(NEAR, FAR, far))
		if stays <= 0.0:
			continue
		var at := i * each
		var moved := 0
		var to := -1
		var least := -1
		for k in bones:
			var bone := data.decode_u16(at + k * 2)
			var weight := data.decode_u16(at + bones * 2 + k * 2)
			if bone == chest and weight > 0:
				to = k
			elif bone == binds.get("clavicle_L", -1) or bone == binds.get("clavicle_R", -1):
				var part := int(weight * stays)
				data.encode_u16(at + bones * 2 + k * 2, weight - part)
				moved += part
			elif least < 0 or weight < data.decode_u16(at + bones * 2 + least * 2):
				least = k
		if moved == 0:
			continue
		if to < 0:
			# Somebody has to make room: whoever had the least to say there.
			if least < 0:
				continue
			to = least
			data.encode_u16(at + to * 2, chest)
		data.encode_u16(at + bones * 2 + to * 2, mini(data.decode_u16(at + bones * 2 + to * 2) + moved, 65535))


## Hips. In front the cloth folds in the groin and the belly stays where it is; behind it stretches over the whole seat; at the side
## it turns round the joint. `CREASE` is how far under the joint the middle of the turn lies in front, at the side and behind, and
## `SPREAD` how far it is spread each way, in metres.
const CREASE := Vector3(0.045, 0.030, 0.060)
const SPREAD := Vector3(0.060, 0.095, 0.150)


static func _seat(data: PackedByteArray, points: PackedVector3Array, each: int, side: String, binds: Dictionary, starts: Dictionary) -> void:
	var bones := each / 4
	var pelvis: int = binds["pelvis"]
	var thigh: int = binds["thigh" + side]
	var middle: Vector3 = starts["thigh" + side]
	for i in points.size():
		if signf(points[i].x) != signf(middle.x):
			continue
		var at := i * each
		var total := 0
		var first := -1
		var second := -1
		var free: Array[int] = []
		for k in bones:
			var bone := data.decode_u16(at + k * 2)
			var weight := data.decode_u16(at + bones * 2 + k * 2)
			if weight == 0:
				free.append(k)
			elif bone == pelvis:
				first = k
				total += weight
			elif bone == thigh:
				second = k
				total += weight
		if total < 6000:
			continue
		var ahead := clampf((points[i].z - middle.z) / 0.075, -1.0, 1.0)
		var crease := lerpf(CREASE.y, CREASE.x if ahead > 0.0 else CREASE.z, absf(ahead))
		var spread := lerpf(SPREAD.y, SPREAD.x if ahead > 0.0 else SPREAD.z, absf(ahead))
		var share := smoothstep(-spread, spread, middle.y - points[i].y - crease)
		if first < 0:
			if share > 0.999 or free.is_empty():
				continue
			first = free.pop_back()
			data.encode_u16(at + first * 2, pelvis)
		if second < 0:
			if share < 0.001 or free.is_empty():
				continue
			second = free.pop_back()
			data.encode_u16(at + second * 2, thigh)
		var lower := int(total * share)
		data.encode_u16(at + bones * 2 + second * 2, lower)
		data.encode_u16(at + bones * 2 + first * 2, total - lower)
