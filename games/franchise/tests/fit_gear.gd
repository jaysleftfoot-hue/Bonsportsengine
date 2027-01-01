extends RefCounted
## Lays hard gear over the cloth it is worn on and lets it hang on the same bones, point by point. So it bends, widens and
## lengthens with the shirt or the trousers, and the cloth can't come out through it. bake_gear.gd uses it, not the game.

const CELL := 0.012
## How far gear stays off the cloth: pads, and straps that lie flat on it.
const PAD := 0.006
const STRAP := 0.0025

var _points: PackedVector3Array
var _normals: PackedVector3Array
var _bones: PackedInt32Array
var _weights: PackedFloat32Array
var _corners: PackedInt32Array
var _around: Array[PackedInt32Array] = []
var _cells := {}


func _init(cloth: Mesh) -> void:
	var arrays := cloth.surface_get_arrays(0)
	_points = arrays[Mesh.ARRAY_VERTEX]
	_normals = arrays[Mesh.ARRAY_NORMAL]
	_bones = arrays[Mesh.ARRAY_BONES]
	_weights = arrays[Mesh.ARRAY_WEIGHTS]
	_corners = arrays[Mesh.ARRAY_INDEX]
	_around.resize(_points.size())
	for i in _corners.size():
		_around[_corners[i]].append(i / 3)
	_cells = _sorted(_points, CELL)


static func _sorted(points: PackedVector3Array, size: float) -> Dictionary:
	var cells := {}
	for i in points.size():
		var at := Vector3i((points[i] / size).floor())
		if not cells.has(at):
			cells[at] = []
		cells[at].append(i)
	return cells


## The arrays of a piece, put on the cloth. place is where it sits on the model.
func over(arrays: Array, place: Transform3D) -> Array:
	var points: PackedVector3Array = place * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var tones: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var turn := place.basis.inverse().transposed()
	for i in normals.size():
		normals[i] = (turn * normals[i]).normalized()
	var strap := PackedByteArray()
	for tone in tones:
		strap.append(int(tone.b > 0.9 and tone.a < 0.1))
	for step in 4:
		# The lowest point near each one says how far the piece has to come up there. Straps come down as well.
		var spread := 0.024 if step < 3 else 0.010
		var cells := _sorted(points, spread)
		var up := PackedFloat32Array()
		var out := PackedVector3Array()
		for p in points:
			var found := nearest(p)
			var off: Vector3 = p - found[0]
			var high := off.dot(found[1])
			# Past the end of the cloth there is nothing to come up from: the turned hem would only throw it about.
			up.append(maxf(high, PAD) if (off - found[1] * high).length() > 0.004 else high)
			out.append(found[1])
		var need := PackedFloat32Array()
		for i in points.size():
			var low := 1.0
			for k: int in _near(points[i], cells, spread):
				if points[k].distance_squared_to(points[i]) < spread * spread and strap[k] == strap[i]:
					low = minf(low, up[k])
			need.append(clampf(STRAP - low, -0.03, 0.05) if strap[i] else maxf(PAD - low, 0.0))
		var moved := points.duplicate()
		for i in points.size():
			var way := Vector3.ZERO
			var all := 0.0
			for k: int in _near(points[i], cells, spread):
				var far := points[k].distance_to(points[i]) / spread
				if far < 1.0 and strap[k] == strap[i]:
					var share := (1.0 - far * far) ** 2
					way += out[k] * need[k] * share
					all += share
			moved[i] += way / all
		points = moved
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	for p in points:
		var found := nearest(p)
		bones.append_array(found[2])
		weights.append_array(found[3])
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	arrays[Mesh.ARRAY_TANGENT] = null
	return arrays


static func _near(p: Vector3, cells: Dictionary, size: float) -> Array:
	var all := []
	var at := Vector3i((p / size).floor())
	for x in 3:
		for y in 3:
			for z in 3:
				all.append_array(cells.get(at + Vector3i(x - 1, y - 1, z - 1), []))
	return all


## The nearest place on the cloth: point, normal, bones and weights.
func nearest(p: Vector3) -> Array:
	var best := -1
	var least := INF
	var at := Vector3i((p / CELL).floor())
	for ring in range(0, 30):
		if best >= 0 and (ring - 1) * CELL > sqrt(least):
			break
		for x in range(-ring, ring + 1):
			for y in range(-ring, ring + 1):
				var edge: bool = absi(x) == ring or absi(y) == ring
				for z: int in (range(-ring, ring + 1) if edge else [-ring, ring]):
					for k: int in _cells.get(at + Vector3i(x, y, z), []):
						var far := _points[k].distance_squared_to(p)
						if far < least:
							least = far
							best = k
	var found := Vector3.ZERO
	var share := Vector3(1, 0, 0)
	var on := -1
	least = INF
	for t in _around[best]:
		var s := _on_triangle(p, _points[_corners[t * 3]], _points[_corners[t * 3 + 1]], _points[_corners[t * 3 + 2]])
		var q := _points[_corners[t * 3]] * s.x + _points[_corners[t * 3 + 1]] * s.y + _points[_corners[t * 3 + 2]] * s.z
		if q.distance_squared_to(p) < least:
			least = q.distance_squared_to(p)
			found = q
			share = s
			on = t
	var normal := Vector3.ZERO
	var pull := {}
	for c in 3:
		var corner := _corners[on * 3 + c]
		normal += _normals[corner] * share[c]
		var each := _bones.size() / _points.size()
		for k in each:
			var bone := _bones[corner * each + k]
			pull[bone] = pull.get(bone, 0.0) + _weights[corner * each + k] * share[c]
	var order := pull.keys()
	order.sort_custom(func(a: int, b: int) -> bool: return pull[a] > pull[b])
	var bones := PackedInt32Array([0, 0, 0, 0])
	var weights := PackedFloat32Array([0, 0, 0, 0])
	var all := 0.0
	for k in mini(4, order.size()):
		all += pull[order[k]]
	for k in mini(4, order.size()):
		bones[k] = order[k]
		weights[k] = pull[order[k]] / all
	return [found, normal.normalized(), bones, weights]


## How much of each corner makes up the point of a triangle that is nearest to p.
static func _on_triangle(p: Vector3, a: Vector3, b: Vector3, c: Vector3) -> Vector3:
	var ab := b - a
	var ac := c - a
	var ap := p - a
	var d1 := ab.dot(ap)
	var d2 := ac.dot(ap)
	if d1 <= 0.0 and d2 <= 0.0:
		return Vector3(1, 0, 0)
	var bp := p - b
	var d3 := ab.dot(bp)
	var d4 := ac.dot(bp)
	if d3 >= 0.0 and d4 <= d3:
		return Vector3(0, 1, 0)
	var vc := d1 * d4 - d3 * d2
	if vc <= 0.0 and d1 >= 0.0 and d3 <= 0.0:
		return Vector3(1.0 - d1 / (d1 - d3), d1 / (d1 - d3), 0)
	var cp := p - c
	var d5 := ab.dot(cp)
	var d6 := ac.dot(cp)
	if d6 >= 0.0 and d5 <= d6:
		return Vector3(0, 0, 1)
	var vb := d5 * d2 - d1 * d6
	if vb <= 0.0 and d2 >= 0.0 and d6 <= 0.0:
		return Vector3(1.0 - d2 / (d2 - d6), 0, d2 / (d2 - d6))
	var va := d3 * d6 - d5 * d4
	if va <= 0.0 and d4 - d3 >= 0.0 and d5 - d6 >= 0.0:
		var w := (d4 - d3) / ((d4 - d3) + (d5 - d6))
		return Vector3(0, 1.0 - w, w)
	var all := va + vb + vc
	return Vector3(1.0 - vb / all - vc / all, vb / all, vc / all) if all > 0.0 else Vector3(1, 0, 0)
