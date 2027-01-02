extends SceneTree
## Cuts the shared uniform for ball players and stores it with a big belly to mix in. After it the pieces that lie on the clothes
## have to be made again: tests/bake_gear.gd.
## godot --headless --path games/franchise --script res://tests/bake_clothes.gd
const NAMES := {"shirt": "shirt", "pants_long": "trousers_long", "pants_short": "trousers_short", "belt": "belt", "crew": "crew"}


func _initialize() -> void:
	var made: Node3D = load("res://bse/body/clothes/ball.glb").instantiate()
	for part: MeshInstance3D in made.find_children("*", "MeshInstance3D", true, false):
		if not NAMES.has(str(part.name)):
			continue
		var arrays := part.mesh.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var list: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		# Points that lie on each other are one: the numbering of the pictures parts them.
		var one := PackedInt32Array()
		one.resize(points.size())
		var known := {}
		for i in points.size():
			one[i] = known.get_or_add((points[i] * 20000.0).round(), i)
		var flat := points.duplicate()
		var trousers := str(part.name).begins_with("pants")
		if trousers:
			flat = _eased(flat, list, one, 26, func(p: Vector3) -> float: return smoothstep(0.60, 0.72, p.y) * (1.0 - smoothstep(1.02, 1.06, p.y)) * 0.65 + 0.35)
			for i in flat.size():
				flat[i] = BuildCut.trousers(flat[i], part.name == "pants_long")
			_apart(flat)
		elif part.name == "shirt":
			for i in flat.size():
				flat[i] = BuildCut.shirt(flat[i])
		elif part.name == "crew":
			# Well inside the shirt, or it comes through at the collar.
			for i in flat.size():
				flat[i] -= normals[i] * 0.003 * smoothstep(1.60, 1.56, flat[i].y)
		var before := _normals(points, list, one)
		var after := _normals(flat, list, one)
		var turned := normals.duplicate()
		for i in turned.size():
			turned[i] = (normals[i] + after[i] - before[i]).normalized()
			if trousers:
				turned[i] = turned[i].lerp(after[i] if after[i].dot(turned[i]) > 0.0 else turned[i], 0.6).normalized()
		if trousers:
			var more := _parted(arrays, list, one)
			for i in more:
				flat.append(flat[i])
				turned.append(turned[i])
				after.append(after[i])
				one.append(one[i])
			list = arrays[Mesh.ARRAY_INDEX]
		arrays[Mesh.ARRAY_VERTEX] = flat
		arrays[Mesh.ARRAY_NORMAL] = turned
		var big := flat.duplicate()
		for i in big.size():
			big[i] = flat[i] + BuildCut.belly(flat[i], part.name == "belt" or trousers)
		var there := _normals(big, list, one)
		var leans := turned.duplicate()
		for i in leans.size():
			leans[i] = (turned[i] + there[i] - after[i]).normalized()
		var shape: Array = []
		shape.resize(Mesh.ARRAY_MAX)
		shape[Mesh.ARRAY_VERTEX] = big
		shape[Mesh.ARRAY_NORMAL] = leans
		shape[Mesh.ARRAY_TANGENT] = arrays[Mesh.ARRAY_TANGENT]
		var out := ImporterMesh.new()
		out.set_blend_shape_mode(Mesh.BLEND_SHAPE_MODE_NORMALIZED)
		out.add_blend_shape("belly")
		out.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [shape])
		out.generate_lods(60.0, 25.0, [])
		var mesh := out.get_mesh()
		var error := ResourceSaver.save(mesh, "res://assets/shared/wear/clothes/%s.res" % NAMES[str(part.name)], ResourceSaver.FLAG_COMPRESS)
		print(part.name, " ", flat.size(), " points, saved ", error)
	quit()


static func _neighbours(list: PackedInt32Array, one: PackedInt32Array) -> Dictionary:
	var next := {}
	for i in range(0, list.size(), 3):
		for k in 3:
			var a := one[list[i + k]]
			var b := one[list[i + (k + 1) % 3]]
			(next.get_or_add(a, {}) as Dictionary)[b] = true
			(next.get_or_add(b, {}) as Dictionary)[a] = true
	return next


static func _eased(points: PackedVector3Array, list: PackedInt32Array, one: PackedInt32Array, rounds: int, share: Callable) -> PackedVector3Array:
	var next := _neighbours(list, one)
	var now := points.duplicate()
	var much := {}
	for i: int in next:
		much[i] = share.call(points[i])
	for go in rounds * 2:
		# Out again after each step in, so that it gets smooth and not thin.
		var by := 0.55 if go % 2 == 0 else -0.57
		var then := now.duplicate()
		for i: int in next:
			var sum := Vector3.ZERO
			for k: int in next[i]:
				sum += now[k]
			then[i] = now[i] + (sum / next[i].size() - now[i]) * by * much[i]
		now = then
	for i in now.size():
		now[i] = now[one[i]]
	return now


## The numbering round a leg ends inside it, where it jumps from one side to the other. As modelled the last column of triangles
## ran back over the whole leg within a centimetre, and everything drawn by that number became a ragged line from crotch to shoe.
## Those triangles get points of their own that count on. Tells which points were doubled; they come last, so the others stay.
static func _parted(arrays: Array, list: PackedInt32Array, one: PackedInt32Array) -> PackedInt32Array:
	var spots: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var next := _neighbours(list, one)
	# A few points on the line itself were given the mean of both sides.
	var was := spots.duplicate()
	for i in spots.size():
		var all: Array = (next.get(one[i], {}) as Dictionary).keys().map(func(k: int) -> float: return was[k].x)
		var outer: Array = all.filter(func(x: float) -> bool: return absf(x) > 0.23)
		if absf(was[i].x) < 0.20 and outer.size() * 2 > all.size():
			var sum := 0.0
			for x: float in outer:
				sum += absf(x)
			spots[i].x = sum / outer.size() * (1.0 if was[i].x >= 0.0 else -1.0)
	var round := 0.0
	for spot in spots:
		round = maxf(round, absf(spot.x))
	var more := PackedInt32Array()
	var known := {}
	var size := spots.size()
	for i in range(0, list.size(), 3):
		var low := INF
		var high := -INF
		var sum := 0.0
		for k in 3:
			var x := spots[list[i + k]].x
			low = minf(low, x)
			high = maxf(high, x)
			sum += signf(x)
		if high - low < 0.25:
			continue
		for k in 3:
			var at := list[i + k]
			if signf(spots[at].x) != signf(sum):
				if not known.has(at):
					known[at] = size + more.size()
					more.append(at)
				list[i + k] = known[at]
	for i in more:
		spots.append(Vector2(-signf(spots[i].x) * (2.0 * round - absf(spots[i].x)), spots[i].y))
	arrays[Mesh.ARRAY_TEX_UV] = spots
	arrays[Mesh.ARRAY_INDEX] = list
	for part: int in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]:
		if arrays[part] == null:
			continue
		var values: Variant = arrays[part]
		var each: int = values.size() / size
		for i in more:
			for k in each:
				values.append(values[i * each + k])
		arrays[part] = values
	return more


## Trousers don't go through each other between the legs.
static func _apart(points: PackedVector3Array) -> void:
	for i in points.size():
		if points[i].y < 0.955 and absf(points[i].x) < 0.004:
			points[i].x = 0.004 * (signf(points[i].x) if points[i].x != 0.0 else 1.0)


static func _normals(points: PackedVector3Array, list: PackedInt32Array, one: PackedInt32Array) -> PackedVector3Array:
	var made := PackedVector3Array()
	made.resize(points.size())
	for i in range(0, list.size(), 3):
		var a := points[list[i]]
		var n := (points[list[i + 2]] - a).cross(points[list[i + 1]] - a)
		for k in 3:
			made[one[list[i + k]]] += n
	for i in made.size():
		made[i] = made[one[i]].normalized()
	return made
