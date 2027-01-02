extends SceneTree
## Makes stage/suit.res, the commissioner's jacket, from the coach's suit of the hockey game: -- <path of official.glb>
## The jacket is moved from the pose of that model into the pose of ours and hung on our bones, so that it fits every build
## the way a shirt does. Only needed again when one of the two models changes.

const WORN := {"jersey": 0}
const FROM := 1.215
const TO := 0.865
const RINGS := 10
const SLICES := 56
## The joint at the other end of each bone of the arm.
const NEXT := {"upper_arm": "forearm", "forearm": "hand"}

var _ours := {}
var _theirs := {}
var _binds := {}
var _moves := {}


func _initialize() -> void:
	var state := GLTFState.new()
	var reader := GLTFDocument.new()
	reader.append_from_file(OS.get_cmdline_user_args()[0], state)
	var other := reader.generate_scene(state)
	var body: MeshInstance3D = other.find_children("*", "MeshInstance3D", true, false).filter(func(one: MeshInstance3D) -> bool: return one.mesh.get_surface_count() > 5)[0]
	var bones: Skeleton3D = other.find_children("*", "Skeleton3D", true, false)[0]
	var ball: Node3D = load("res://bse/body/clothes/ball.glb").instantiate()
	var shirt: MeshInstance3D = ball.find_child("shirt", true, false)
	for i in shirt.skin.get_bind_count():
		var name := str(shirt.skin.get_bind_name(i))
		_binds[name] = i
		_ours[name] = shirt.skin.get_bind_pose(i).affine_inverse().origin
	var names: Array[String] = []
	for i in body.skin.get_bind_count():
		var bone := body.skin.get_bind_bone(i)
		var name := bones.get_bone_name(bone) if bone >= 0 else str(body.skin.get_bind_name(i))
		names.append(name)
		_theirs[name] = body.skin.get_bind_pose(i).affine_inverse().origin
	for name in names:
		if _ours.has(name):
			_moves[name] = _way(name)
	var out := ArrayMesh.new()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var first := 0
	for surface in body.mesh.get_surface_count():
		if not WORN.has(body.mesh.surface_get_material(surface).resource_name):
			continue
		var arrays := body.mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var each: int = arrays[Mesh.ARRAY_BONES].size() / points.size()
		for i in points.size():
			var held := {}
			for k in each:
				var share: float = arrays[Mesh.ARRAY_WEIGHTS][i * each + k]
				var name := names[arrays[Mesh.ARRAY_BONES][i * each + k]]
				if share > 0.0 and _ours.has(name):
					held[name] = held.get(name, 0.0) + share
			_vertex(tool, _slim(points[i], held, arrays[Mesh.ARRAY_TEX_UV2][i].x), arrays[Mesh.ARRAY_NORMAL][i], held, arrays[Mesh.ARRAY_TEX_UV][i], arrays[Mesh.ARRAY_TEX_UV2][i], arrays[Mesh.ARRAY_COLOR][i] if arrays[Mesh.ARRAY_COLOR] else Color.WHITE)
		for index: int in arrays[Mesh.ARRAY_INDEX]:
			tool.add_index(first + index)
		first += points.size()
	_skirt(tool, body, first)
	tool.generate_normals()
	tool.commit(out)
	_collars(out, ball)
	print("SUIT: %d points, %s" % [out.surface_get_array_len(0), out.get_aabb()])
	print("SUIT: saved ", error_string(ResourceSaver.save(out, "res://assets/shared/wear/suit.res", ResourceSaver.FLAG_COMPRESS)))
	other.free()
	ball.free()
	quit()


## Their shirt goes over pads. A suit lies close: round sleeves, and shoulders that slope.
func _slim(at: Vector3, held: Dictionary, sleeve: float) -> Vector3:
	var side := "_L" if at.x > 0.0 else "_R"
	var on_arm: float = held.get("upper_arm" + side, 0.0) + held.get("forearm" + side, 0.0) + held.get("hand" + side, 0.0)
	var from: Vector3 = _theirs["upper_arm" + side]
	var to: Vector3 = _theirs["hand" + side]
	var way := (to - from).normalized()
	var down := (at - from).dot(way) / from.distance_to(to)
	var off := at - from - way * (at - from).dot(way)
	var thick := lerpf(0.066, 0.052, smoothstep(0.0, 0.45, down)) if down < 0.5 else lerpf(0.052, 0.040, smoothstep(0.5, 1.0, down))
	var far := off.length()
	var slim := at
	if far > thick:
		slim = at - off.normalized() * (far - thick) * 0.93
	var spot := at.lerp(slim, smoothstep(0.05, 0.55, on_arm) if sleeve < 0.001 else 1.0)
	var high := lerpf(1.648, 1.604, smoothstep(0.06, 0.17, absf(spot.x))) - 0.55 * maxf(absf(spot.x) - 0.17, 0.0)
	if spot.y > high and absf(spot.x) > 0.05:
		spot.y = high + (spot.y - high) * lerpf(0.10, 0.45, smoothstep(0.16, 0.24, absf(spot.x)))
	return spot


## The collar of the white shirt round the neck, folded over, and the collar of the jacket round that.
func _collars(out: ArrayMesh, ball: Node3D) -> void:
	var heads: Node3D = load("res://assets/shared/body/heads.glb").instantiate()
	var face: MeshInstance3D = heads.find_child("face", true, false)
	var middle := Vector2(0, -0.030)
	var neck := PackedFloat32Array()
	neck.resize(SLICES)
	# How wide it is where the collar ends.
	var top := neck.duplicate()
	for part: MeshInstance3D in [face, ball.find_child("skin", true, false)]:
		for surface in part.mesh.get_surface_count():
			for at: Vector3 in part.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
				if at.y > 1.640 and at.y < 1.685:
					var off := Vector2(at.x, at.z) - middle
					if off.length() < 0.105:
						var slice := posmod(roundi(atan2(off.x, off.y) / TAU * SLICES), SLICES)
						neck[slice] = maxf(neck[slice], off.length())
						if at.y > 1.672:
							top[slice] = maxf(top[slice], off.length())
	heads.free()
	var highest := 0.0
	for far in top:
		highest = maxf(highest, far)
	print("SUIT: top of the neck ", highest, " ", top)
	var smooth := neck.duplicate()
	for slice in SLICES:
		var most := 0.0
		for near in range(-2, 3):
			most = maxf(most, neck[posmod(slice + near, SLICES)])
		smooth[slice] = clampf(most, 0.055, 0.090)
	for slice in SLICES:
		var sum := 0.0
		for near in range(-3, 4):
			sum += smooth[posmod(slice + near, SLICES)]
		neck[slice] = sum / 7.0
	print("SUIT: neck ", neck)
	for cloth in 2:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rows := 7
		for slice in SLICES + 1:
			var turn := TAU * slice / SLICES
			var front := absf(wrapf(turn, -PI, PI))
			var wide := neck[slice % SLICES]
			# Out from the neck, and how high.
			var line: Array[Vector2] = []
			if cloth == 0:
				var point := exp(-pow((front - 0.40) / 0.22, 2.0))
				var gap := smoothstep(0.03, 0.16, front)
				line = [Vector2(0.004, 1.610), Vector2(0.004, 1.650), Vector2(0.005, 1.684), Vector2(0.009, 1.690 - 0.004 * (1.0 - gap)), Vector2(0.014, 1.684), Vector2(0.020, 1.668 - 0.006 * point), Vector2(0.026 + 0.008 * point, 1.652 - 0.034 * point)]
				if front < 0.14:
					for k in range(4, 7):
						line[k] = line[3] + Vector2(0.001 * (k - 3), -0.001 * (k - 3))
			else:
				var shut := smoothstep(0.55, 1.05, front)
				line = [Vector2(0.020, 1.640), Vector2(0.024, 1.668), Vector2(0.028, 1.676), Vector2(0.034, 1.670), Vector2(0.041, 1.656), Vector2(0.052, 1.641), Vector2(0.066, 1.620)]
				for k in 7:
					line[k].y -= (1.0 - shut) * (0.030 + k * 0.006)
					# In front it lies on top of the shirt and the chest, so that its edge stays clean.
					line[k].x += (1.0 - shut) * 0.011
			for k in rows:
				var out_ := lerpf(wide, minf(wide, maxf(top[slice % SLICES], 0.062) + 0.004), smoothstep(1.650, 1.682, line[k].y)) + line[k].x
				var at := Vector3(sin(turn) * out_, line[k].y - 0.010 * cos(turn), middle.y + cos(turn) * out_)
				var share := clampf((line[k].y - 1.625) / 0.06, 0.0, 1.0) * 0.7
				tool.set_uv(Vector2(turn * 0.08, 1.0 - at.y))
				tool.set_uv2(Vector2(0.0, 0.8))
				tool.set_color(Color.WHITE)
				tool.set_bones(PackedInt32Array([_binds["neck"], _binds["chest"], 0, 0]))
				tool.set_weights(PackedFloat32Array([share, 1.0 - share, 0.0, 0.0]))
				tool.add_vertex(at)
		for slice in SLICES:
			if cloth == 1 and absf(wrapf(TAU * (slice + 0.5) / SLICES, -PI, PI)) < 0.52:
				continue
			for k in rows - 1:
				var a := slice * rows + k
				for corner: int in [a, a + rows, a + 1, a + 1, a + rows, a + rows + 1]:
					tool.add_index(corner)
		tool.generate_normals()
		tool.commit(out)


## How what hangs on one bone goes from their pose to ours.
func _way(name: String) -> Transform3D:
	var turn := Basis()
	var kind := name.left(-2)
	if NEXT.has(kind):
		var end: String = NEXT[kind] + name.right(2)
		var was: Vector3 = _theirs[end] - _theirs[name]
		var now: Vector3 = _ours[end] - _ours[name]
		var along := was.normalized()
		var more := now.length() / was.length() - 1.0
		turn = Basis(Quaternion(along, now.normalized())) * Basis(Vector3.RIGHT + along * along.x * more, Vector3.UP + along * along.y * more, Vector3.BACK + along * along.z * more)
	return Transform3D(turn, _ours[name]) * Transform3D(Basis(), -_theirs[name])


func _vertex(tool: SurfaceTool, at: Vector3, normal: Vector3, held: Dictionary, uv: Vector2, uv2: Vector2, color: Color) -> void:
	var sum := 0.0
	for name: String in held:
		sum += held[name]
	var spot := Vector3.ZERO
	var way := Vector3.ZERO
	var list: Array = []
	for name: String in held:
		var share: float = held[name] / sum
		var move: Transform3D = _moves[name]
		spot += move * at * share
		way += move.basis * normal * share
		list.append([share, _binds[name]])
	# Nothing of the old neck may stick out beside the new collar.
	var most := lerpf(1.626, 1.585, smoothstep(0.07, 0.19, absf(spot.x)))
	if absf(spot.x) < 0.20 and absf(spot.x) > 0.07 and spot.y > most:
		spot.y = most + (spot.y - most) * 0.08
	elif absf(spot.x) <= 0.07 and spot.y > 1.640:
		spot.y = 1.640
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	while list.size() < 4:
		list.append([0.0, 0])
	tool.set_uv(uv)
	tool.set_uv2(uv2)
	tool.set_color(color)
	tool.set_normal(way.normalized())
	tool.set_bones(PackedInt32Array(list.slice(0, 4).map(func(one: Array) -> int: return one[1])))
	tool.set_weights(PackedFloat32Array(list.slice(0, 4).map(func(one: Array) -> float: return one[0])))
	tool.add_vertex(spot)


## The lower half of the jacket: their shirt is tucked in. Rings round the body, never narrower than the one above.
func _skirt(tool: SurfaceTool, body: MeshInstance3D, first: int) -> void:
	var far: Array[PackedFloat32Array] = []
	for ring in RINGS:
		var row := PackedFloat32Array()
		row.resize(SLICES)
		far.append(row)
	var step := (FROM - TO) / (RINGS - 1)
	for surface in body.mesh.get_surface_count():
		if not body.mesh.surface_get_material(surface).resource_name in ["jersey", "pants"]:
			continue
		var arrays := body.mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i in points.size():
			var at := points[i]
			if at.y > FROM + step or at.y < TO - step or arrays[Mesh.ARRAY_TEX_UV2][i].x > 0.001:
				continue
			var slice := posmod(roundi(atan2(at.x, at.z) / TAU * SLICES), SLICES)
			var ring := clampi(roundi((FROM - at.y) / step), 0, RINGS - 1)
			far[ring][slice] = maxf(far[ring][slice], Vector2(at.x, at.z).length())
	for ring in RINGS:
		var even := far[ring].duplicate()
		for slice in SLICES:
			var most := 0.0
			for near in [-2, -1, 0, 1, 2]:
				most = maxf(most, far[ring][posmod(slice + near, SLICES)])
			even[slice] = maxf(most, far[ring - 1][slice] if ring > 0 else 0.0)
		far[ring] = even
	var wide := func(ring: int, slice: int) -> float:
		var share := float(ring) / (RINGS - 1)
		var sum := 0.0
		for near in [-2, -1, 0, 1, 2]:
			sum += far[ring][posmod(slice + near, SLICES)]
		return sum / 5.0 + lerpf(-0.010, 0.008, minf(share * 5.0, 1.0)) + share * 0.022
	for ring in RINGS:
		for slice in SLICES + 1:
			var turn := TAU * slice / SLICES
			var high := FROM - ring * step
			var out: float = wide.call(ring, slice)
			var at := Vector3(sin(turn) * out, high, cos(turn) * out)
			var on_spine := clampf((high - 1.08) / 0.13, 0.0, 1.0)
			_vertex(tool, at, Vector3(sin(turn), 0.05, cos(turn)).normalized(), {"pelvis": 1.0 - on_spine, "spine": on_spine}, Vector2(at.x, 1.0 - at.y), Vector2(0.0, 1.0 + at.z), Color.WHITE)
	for ring in RINGS - 1:
		for slice in SLICES:
			var a := first + ring * (SLICES + 1) + slice
			for corner: int in [a, a + 1, a + SLICES + 1, a + 1, a + SLICES + 2, a + SLICES + 1]:
				tool.add_index(corner)
