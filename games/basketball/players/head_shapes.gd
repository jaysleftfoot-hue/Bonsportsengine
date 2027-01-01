class_name HeadShapes
extends RefCounted
## Makes a player's own head out of the one in heads.glb. That model is the middle of all faces and knows how far each of its
## points moves for every face, feature and expression (see SHAPES in tools/players/heads.py). A head is the middle one
## with all of those added in the player's own amounts. This is done once per player, so it costs nothing while drawing.
##
## Short hair is layers over the skin, so it is made here as well, from the finished head. Beards are cards of hair that everyone
## shares, see players/beard.gdshader: here they only get a picture that says where the points of the skin went.

## What the head is made wider, longer and taller from.
const EYES := Vector3(0.0, 1.8256, 0.0)
## What a face can do while he plays, as shapes the graphics card adds: which ones of the model go into each, and how much.
const MOVES := {"blink": {}, "breath": {"parted": 1.15, "stern": 0.25}, "strain": {"stern": 1.7, "parted": 0.45, "grin": 0.22}, "joy": {"grin": 1.15, "parted": 0.55}}
## The middle of the left eyeball in the model, and how far from it a lid can be.
const EYEBALL := Vector3(0.0305, 1.8255, 0.0838)
const LID := 0.0215

static var _parts: Array[Dictionary] = []
static var _patches := {}


## Reads the model. Every part, such as skin or eyes, becomes { name, arrays, lods, shapes: { name: [points, how far, how the
## light changes] } }, with only the points that move.
static func read(model: Mesh) -> void:
	for surface in model.get_surface_count():
		var arrays := model.surface_get_arrays(surface)
		var part := {"name": model.surface_get_material(surface).resource_name, "material": model.surface_get_material(surface), "arrays": arrays, "lods": {}, "shapes": {}}
		var stored: Dictionary = RenderingServer.mesh_get_surface(model.get_rid(), surface)
		for lod: Dictionary in stored.get("lods", []):
			part["lods"][lod["edge_length"]] = _indices(lod["index_data"], stored["vertex_count"])
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var moved := model.surface_get_blend_shape_arrays(surface)
		for i in moved.size():
			var there: PackedVector3Array = moved[i][Mesh.ARRAY_VERTEX]
			var facing: PackedVector3Array = moved[i][Mesh.ARRAY_NORMAL]
			var which := PackedInt32Array()
			var far := PackedVector3Array()
			var turn := PackedVector3Array()
			for point in points.size():
				var change := there[point] - points[point]
				var tilt := facing[point] - normals[point]
				if change.length_squared() > 1e-10 or tilt.length_squared() > 1e-4:
					which.append(point)
					far.append(change)
					turn.append(tilt)
			if not which.is_empty():
				part["shapes"][str((model as ArrayMesh).get_blend_shape_name(i))] = [which, far, turn]
		_parts.append(part)
	_measure_skin()


## Gives the skin a flat map in metres, across and up, for hairs that are drawn on it: round the head, and in under the chin.
## Nothing grows inside the mouth.
static func _measure_skin() -> void:
	var points: PackedVector3Array = _parts[0]["arrays"][Mesh.ARRAY_VERTEX]
	var spots := PackedFloat32Array()
	for point in points:
		spots.append(atan2(point.x, point.z + 0.015) * 0.078)
		spots.append(point.y - 0.75 * (0.100 - point.z) * smoothstep(1.725, 1.690, point.y))
	_parts[0]["arrays"][Mesh.ARRAY_CUSTOM0] = spots
	var colors: PackedColorArray = _parts[0]["arrays"][Mesh.ARRAY_COLOR]
	var lips := {}
	var places: PackedVector2Array = _parts[0]["arrays"][Mesh.ARRAY_TEX_UV2]
	for i in points.size():
		if absf(places[i].x) < 0.030 and absf(1.0 - places[i].y - 1.694) < 0.010:
			var strip := roundi(absf(places[i].x) / 0.004)
			lips[strip] = maxf(lips.get(strip, 0.0), points[i].z)
	for i in points.size():
		var ahead: float = lips.get(roundi(absf(places[i].x) / 0.004), 0.0)
		if absf(places[i].x) < 0.030 and absf(1.0 - places[i].y - 1.694) < 0.022 and points[i].z < ahead - 0.013:
			colors[i].g = 0.0
	_parts[0]["arrays"][Mesh.ARRAY_COLOR] = colors


static func is_read() -> bool:
	return not _parts.is_empty()


static func _indices(bytes: PackedByteArray, points: int) -> PackedInt32Array:
	if points > 65536:
		return bytes.to_int32_array()
	var result := PackedInt32Array()
	result.resize(bytes.size() / 2)
	for i in result.size():
		result[i] = bytes.decode_u16(i * 2)
	return result


## Everything the model can do, by name.
static func names() -> Array:
	return _parts[0]["shapes"].keys()


## The lids of a finished head closed over its eyes. Returns what moves: [points, where they go, how the light changes].
static func _blink(part: Dictionary, points: PackedVector3Array, normals: PackedVector3Array, moved_eye: Vector3, gaps: Array) -> void:
	var is_lash: bool = part["name"] == "lash"
	for side in 2:
		var way := 1.0 if side == 0 else -1.0
		var middle := Vector3(EYEBALL.x * way, EYEBALL.y, EYEBALL.z) + Vector3(moved_eye.x * way, moved_eye.y, moved_eye.z)
		if not part.has("lids%d" % side):
			var which := PackedInt32Array()
			var model: PackedVector3Array = part["arrays"][Mesh.ARRAY_VERTEX]
			for i in model.size():
				var off := model[i] - Vector3(EYEBALL.x * way, EYEBALL.y, EYEBALL.z)
				if absf(off.x) < 0.021 and off.y > -0.014 and off.y < 0.019 and off.z > 0.002 and (is_lash or Vector2(off.y, off.z).length() < LID + 0.002):
					which.append(i)
			part["lids%d" % side] = which
		var lids: PackedInt32Array = part["lids%d" % side]
		if gaps.size() <= side:
			gaps.append(_openings(points, lids, middle))
		var open: Array = gaps[side]
		for i in lids:
			var off := points[i] - middle
			var at := clampf((off.x / 0.040 + 0.5) * open.size() - 0.5, 0.0, open.size() - 1.001)
			var gap: Vector2 = open[int(at)].lerp(open[int(at) + 1], at - int(at))
			var turn := atan2(off.y, off.z)
			if gap.y - gap.x < 0.02 or turn < (gap.x + gap.y) * 0.5:
				continue
			var much := 1.0 if is_lash else smoothstep(0.42, 0.0, turn - gap.y)
			var down := Basis(Vector3.RIGHT, (gap.y - gap.x) * 0.97 * much)
			points[i] = middle + down * off
			normals[i] = down * normals[i]


## How far an eye is open along its width: the lower and the upper lid as angles round the eyeball.
static func _openings(points: PackedVector3Array, lids: PackedInt32Array, middle: Vector3) -> Array:
	var found := []
	for bin in 20:
		var across := ((bin + 0.5) / 20.0 - 0.5) * 0.040
		var angles := PackedFloat32Array()
		for i in lids:
			var off := points[i] - middle
			if absf(off.x - across) < 0.0019:
				angles.append(atan2(off.y, off.z))
		angles.sort()
		var gap := Vector2.ZERO
		for k in range(1, angles.size()):
			if angles[k] - angles[k - 1] > gap.y - gap.x and angles[k] > -0.45 and angles[k - 1] < 0.35:
				gap = Vector2(angles[k - 1], angles[k])
		# Between two neighbouring points of a closed corner there is a little room too.
		found.append(gap if gap.y - gap.x > 0.13 else Vector2(gap.x, gap.x))
	return found


static func _add(part: Dictionary, amounts: Dictionary, points: PackedVector3Array, normals: PackedVector3Array) -> void:
	var shapes: Dictionary = part["shapes"]
	for name: String in amounts:
		var amount: float = amounts[name]
		if absf(amount) < 0.01 or not shapes.has(name):
			continue
		var which: PackedInt32Array = shapes[name][0]
		var far: PackedVector3Array = shapes[name][1]
		var turn: PackedVector3Array = shapes[name][2]
		for i in which.size():
			var point := which[i]
			points[point] += far[i] * amount
			normals[point] += turn[i] * amount


## A head with shapes added: { name: amount }.
static func made(amounts: Dictionary) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for name: String in MOVES:
		mesh.add_blend_shape(name)
	mesh.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	var moved_eye := Vector3.ZERO
	for part in _parts:
		if part["name"] == "eye":
			for name: String in amounts:
				if part["shapes"].has(name):
					var far: PackedVector3Array = part["shapes"][name][1]
					var which: PackedInt32Array = part["shapes"][name][0]
					var sum := Vector3.ZERO
					for i in far.size():
						sum += far[i] * Vector3(signf(part["arrays"][Mesh.ARRAY_VERTEX][which[i]].x), 1, 1)
					moved_eye += sum / part["arrays"][Mesh.ARRAY_VERTEX].size() * amounts[name]
	var gaps := []
	for part in _parts:
		var arrays: Array = part["arrays"].duplicate()
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX].duplicate()
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL].duplicate()
		_add(part, amounts, points, normals)
		# Behind shut lips the teeth are out of the way.
		var back := Vector3.ZERO
		if part["name"] == "teeth" and amounts.get("grin", 0.0) + amounts.get("parted", 0.0) < 0.05:
			back.z = 0.012
			for i in points.size():
				points[i] -= back
		var moves: Array[Array] = []
		for name: String in MOVES:
			var there := points.duplicate()
			var facing := normals.duplicate()
			if name == "blink":
				if part["name"] in ["skin", "lash"]:
					_blink(part, there, facing, moved_eye, gaps)
			else:
				_add(part, MOVES[name], there, facing)
				if back.z > 0.0:
					for i in there.size():
						there[i] += back
			var shape := []
			shape.resize(Mesh.ARRAY_MAX)
			shape[Mesh.ARRAY_VERTEX] = there
			shape[Mesh.ARRAY_NORMAL] = facing
			if arrays[Mesh.ARRAY_TANGENT] != null:
				shape[Mesh.ARRAY_TANGENT] = arrays[Mesh.ARRAY_TANGENT]
			moves.append(shape)
		if part["name"] == "skin":
			for i in normals.size():
				normals[i] = normals[i].normalized()
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_NORMAL] = normals
		var extra := Mesh.ARRAY_CUSTOM_RG_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT if part["name"] == "skin" else 0
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, moves, part["lods"], extra)
		mesh.surface_set_material(mesh.get_surface_count() - 1, part["material"])
	return mesh


## Makes the whole head, with its hair and beard, wider, taller and longer. Returns what holds it to the skeleton.
static func sized(skin: Skin, size: Vector3) -> Skin:
	var result: Skin = skin.duplicate()
	var stretch := Transform3D(Basis.from_scale(size), EYES - EYES * size)
	for bind in skin.get_bind_count():
		if skin.get_bind_name(bind) == &"head" or skin.get_bind_name(bind) == &"" and bind == 0:
			result.set_bind_pose(bind, skin.get_bind_pose(bind) * stretch)
	return result


# --- Beards ---

## Points in one row of the picture that beard.gdshader reads.
const HELD_ROW := 128
## The skin points that beards hold on to, by the numbers the cards know them by.
static var _held := PackedInt32Array()
static var _beards := {}


## Finds the points that beards hold on to: the model file stores its points in another order than it was built in.
static func read_beards(numbered: Mesh) -> void:
	var skin: PackedVector3Array = _parts[0]["arrays"][Mesh.ARRAY_VERTEX]
	var near := {}
	for point in skin.size():
		if skin[point].y < 1.85:
			var cell := Vector3i((skin[point] * 1000.0).round())
			if not near.has(cell):
				near[cell] = PackedInt32Array()
			near[cell].append(point)
	var arrays := numbered.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var numbers: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	for i in points.size():
		var number := roundi(numbers[i].x)
		if number >= _held.size():
			_held.resize(number + 1)
		var middle := Vector3i((points[i] * 1000.0).round())
		var best := 1.0
		for x in range(-1, 2):
			for y in range(-1, 2):
				for z in range(-1, 2):
					for point: int in near.get(middle + Vector3i(x, y, z), PackedInt32Array()):
						var away := skin[point].distance_squared_to(points[i])
						if away < best:
							best = away
							_held[number] = point


## The cards for a kind of beard, without the ones that never show: only those on the middle of the face if narrow, only those
## under the nose if on_lip, and only this share of all cards. The same for everyone.
static func beard(model: Mesh, key: String, narrow: bool, on_lip: bool, share: float) -> ArrayMesh:
	if _beards.has(key):
		return _beards[key]
	var arrays := model.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var roots: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var corners: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var all := PackedInt32Array()
	var few := PackedInt32Array()
	for i in range(0, corners.size(), 3):
		var corner := corners[i]
		var luck := colors[corner].g
		if luck > share or (narrow and absf(roots[corner].x) > 0.042) or (on_lip and 1.0 - roots[corner].y < 1.688):
			continue
		all.append(corner)
		all.append(corners[i + 1])
		all.append(corners[i + 2])
		if luck < share * 0.4:
			few.append(corner)
			few.append(corners[i + 1])
			few.append(corners[i + 2])
	# Two straight directions, from which the shader sees how the head is turned.
	var up := PackedVector3Array()
	up.resize(points.size())
	up.fill(Vector3.UP)
	var ahead := PackedFloat32Array([0.0, 0.0, 1.0, 1.0])
	while ahead.size() < points.size() * 4:
		ahead.append_array(ahead)
	ahead.resize(points.size() * 4)
	arrays[Mesh.ARRAY_NORMAL] = up
	arrays[Mesh.ARRAY_TANGENT] = ahead
	arrays[Mesh.ARRAY_INDEX] = all
	var mesh := ArrayMesh.new()
	# Where a pixel is bigger than these metres, fewer cards are enough, because the skin has the beard's colour by then.
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {0.0025: few}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	_beards[key] = mesh
	return mesh


## Where the skin under a beard is on a finished head, as a picture: how far each point moved from the middle face, and below
## that the way it faces.
## Below that comes how far each point goes in every one of MOVES that opens the mouth.
static func held_points(head: ArrayMesh) -> ImageTexture:
	var skin := head.surface_get_arrays(0)
	var moves := head.surface_get_blend_shape_arrays(0)
	var points: PackedVector3Array = skin[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = skin[Mesh.ARRAY_NORMAL]
	var middle: PackedVector3Array = _parts[0]["arrays"][Mesh.ARRAY_VERTEX]
	var rows := ceili(_held.size() / float(HELD_ROW))
	var values := PackedFloat32Array()
	values.resize(HELD_ROW * rows * (1 + moves.size()) * 3)
	var at := 0
	var below := HELD_ROW * rows * 3
	for point in _held:
		var moved := points[point] - middle[point]
		var normal := normals[point]
		values[at] = moved.x
		values[at + 1] = moved.y
		values[at + 2] = moved.z
		values[below + at] = normal.x
		values[below + at + 1] = normal.y
		values[below + at + 2] = normal.z
		for i in range(1, moves.size()):
			var gone: Vector3 = moves[i][Mesh.ARRAY_VERTEX][point] - points[point]
			values[below * (i + 1) + at] = gone.x
			values[below * (i + 1) + at + 1] = gone.y
			values[below * (i + 1) + at + 2] = gone.z
		at += 3
	return ImageTexture.create_from_image(Image.create_from_data(HELD_ROW, rows * (1 + moves.size()), false, Image.FORMAT_RGBF, values.to_byte_array()))


# --- Layers of short hair ---

## Copies of a patch of the finished head for fuzz.gdshader, which moves each one further out.
static func layers(head: ArrayMesh, count: int) -> ArrayMesh:
	var key := count
	if not _patches.has(key):
		_patches[key] = _patch(count)
	var kept: PackedInt32Array = _patches[key]["kept"]
	var skin := head.surface_get_arrays(0)
	var points: PackedVector3Array = skin[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = skin[Mesh.ARRAY_NORMAL]
	var one := PackedVector3Array()
	var facing := PackedVector3Array()
	for point in kept:
		one.append(points[point])
		facing.append(normals[point])
	var arrays: Array = _patches[key]["arrays"].duplicate()
	arrays[Mesh.ARRAY_VERTEX] = _repeated(one, count)
	arrays[Mesh.ARRAY_NORMAL] = _repeated(facing, count)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## The parts of a patch that are the same for everyone. UV is the place on the middle head across and in depth, and UV2 the
## height and how far out the layer is.
static func _patch(count: int) -> Dictionary:
	var skin: Array = _parts[0]["arrays"]
	var points: PackedVector3Array = skin[Mesh.ARRAY_VERTEX]
	var places: PackedVector2Array = skin[Mesh.ARRAY_TEX_UV2]
	var colors: PackedColorArray = skin[Mesh.ARRAY_COLOR]
	var corners: PackedInt32Array = skin[Mesh.ARRAY_INDEX]
	var wanted := func(point: int) -> bool:
		var across := absf(places[point].x)
		var height := 1.0 - places[point].y
		return colors[point].b > 0.42 and not (across > 0.0765 and height < 1.79 and height > 1.715 and points[point].z > -0.030 and points[point].z < 0.018)
	var number := {}
	var kept := PackedInt32Array()
	var indices := PackedInt32Array()
	for i in range(0, corners.size(), 3):
		if wanted.call(corners[i]) or wanted.call(corners[i + 1]) or wanted.call(corners[i + 2]):
			for corner in corners.slice(i, i + 3):
				if not number.has(corner):
					number[corner] = kept.size()
					kept.append(corner)
				indices.append(number[corner])
	var spots := PackedVector2Array()
	var heights := PackedVector2Array()
	var shades := PackedColorArray()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var all := PackedInt32Array()
	var per_point: int = skin[Mesh.ARRAY_BONES].size() / points.size()
	for layer in count:
		for point in kept:
			spots.append(Vector2(places[point].x, 0.010 + (-points[point].z - 0.010) / 1.04))
			heights.append(Vector2(1.0 - places[point].y, (layer + 1.0) / count))
			shades.append(colors[point])
			for i in per_point:
				bones.append(skin[Mesh.ARRAY_BONES][point * per_point + i])
				weights.append(skin[Mesh.ARRAY_WEIGHTS][point * per_point + i])
		for corner in indices:
			all.append(corner + layer * kept.size())
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_TEX_UV] = spots
	arrays[Mesh.ARRAY_TEX_UV2] = heights
	arrays[Mesh.ARRAY_COLOR] = shades
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	arrays[Mesh.ARRAY_INDEX] = all
	return {"kept": kept, "arrays": arrays}


static func _repeated(values: PackedVector3Array, count: int) -> PackedVector3Array:
	var result := PackedVector3Array()
	for i in count:
		result.append_array(values)
	return result


# --- Hair under a headband ---

static var _banded := {}


## How far from the middle of the middle head the outside of a headband is, in the direction of a point.
static func _band_ring(point: Vector3) -> float:
	var far := maxf(Vector2(point.x, point.z).length(), 0.001)
	return pow(pow(absf(point.x) / far / 0.080, 2.6) + pow(absf(point.z) / far / (0.110 if point.z > 0.0 else 0.102), 2.6), -1.0 / 2.6)


## A hair model as a headband holds it: pressed flat under the band, springing out again above and below it, and held back from
## the forehead. half is half the band's height and out how far the band is pushed off the head. The same for everyone.
static func banded(model: Mesh, key: String, half: float, out: float) -> ArrayMesh:
	key += "/%.4f/%.4f" % [half, out]
	if _banded.has(key):
		return _banded[key]
	var arrays := model.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var gone := PackedByteArray()
	gone.resize(points.size())
	for i in points.size():
		var point := points[i]
		var above := point.y - 1.8766 - 0.115 * point.z
		var off := maxf(absf(above) - half - (0.010 if above > 0.0 else 0.004), 0.0)
		if above < -half * 0.6 and point.z > 0.052 - 0.4 * maxf(-above - 0.045, 0.0):
			gone[i] = 1
		var far := Vector2(point.x, point.z).length()
		var most := _band_ring(point) + out - 0.0095 + off * (2.2 if above > 0.0 else 1.1)
		if far > most:
			# What is pressed keeps a little of its thickness, or the locks would all lie in one plane.
			var held := most - 0.0025 * (1.0 - exp((most - far) * 60.0)) if off < 0.002 else most
			points[i] = Vector3(point.x * held / far, point.y, point.z * held / far)
	arrays[Mesh.ARRAY_VERTEX] = points
	var corners: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	arrays[Mesh.ARRAY_INDEX] = _without(corners, gone)
	var lods := {}
	var stored: Dictionary = RenderingServer.mesh_get_surface(model.get_rid(), 0)
	for lod: Dictionary in stored.get("lods", []):
		var fewer := _without(_indices(lod["index_data"], stored["vertex_count"]), gone)
		if not fewer.is_empty():
			lods[lod["edge_length"]] = fewer
	var mesh := ArrayMesh.new()
	var eight := Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if (arrays[Mesh.ARRAY_WEIGHTS] as PackedFloat32Array).size() == points.size() * 8 else 0
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], lods, eight)
	_banded[key] = mesh
	return mesh


## The triangles that have none of these points.
static func _without(corners: PackedInt32Array, gone: PackedByteArray) -> PackedInt32Array:
	var kept := PackedInt32Array()
	for i in range(0, corners.size(), 3):
		if gone[corners[i]] + gone[corners[i + 1]] + gone[corners[i + 2]] == 0:
			kept.append(corners[i])
			kept.append(corners[i + 1])
			kept.append(corners[i + 2])
	return kept
