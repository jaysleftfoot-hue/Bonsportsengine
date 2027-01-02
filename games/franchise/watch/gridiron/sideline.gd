class_name GridironSideline
extends Node3D
## The players along the sidelines who aren't in the play. A few men of each team are dressed and posed once, their models are frozen
## and thinned out, and each one stands there several times, so a hundred men cost about as much as a few in the play.

## How many different men each team has, and how often each of them stands there.
const KINDS := 5
const EACH := 11
## Metres from the middle of the field: the first row stands clear of where the play stops a runner (GRASS in snap.gd), the last one in
## front of the benches.
const OFF := 30.6
const DEEP := 1.9


## Freezes the men in `posed` (already laid over their bodies, standing on the origin and looking along +z) and puts them on one side.
func line_up(posed: Array[GridironFigure], way: float, seed_: int) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_
	var places: Array[Transform3D] = []
	var x := -24.5
	var left := 0
	for k in posed.size() * EACH:
		if left <= 0:
			# Two to five stand together, then there is a gap.
			left = dice.randi_range(4, 9)
			x += dice.randf_range(0.6, 1.8)
		left -= 1
		x += dice.randf_range(0.62, 0.95)
		var turn := (0.0 if way < 0.0 else PI) + dice.randf_range(-0.6, 0.6)
		var size := dice.randf_range(0.97, 1.03)
		places.append(Transform3D(Basis(Vector3.UP, turn) * Basis.from_scale(Vector3.ONE * size), Vector3(x, 0, way * (OFF + DEEP * (0.0 if k % 2 else 0.42 + 0.58 * dice.randf()) + dice.randf_range(0.0, 0.35)))))
	# Shuffled, so that the same man doesn't stand every fifth place.
	for i in range(places.size() - 1, 0, -1):
		var j := dice.randi_range(0, i)
		var kept := places[i]
		places[i] = places[j]
		places[j] = kept
	for k in posed.size():
		for piece: Array in _frozen(posed[k]):
			var many := MultiMesh.new()
			many.transform_format = MultiMesh.TRANSFORM_3D
			many.mesh = piece[0]
			many.instance_count = EACH
			for n in EACH:
				many.set_instance_transform(n, places[k * EACH + n] * (piece[1] as Transform3D))
			var shown := MultiMeshInstance3D.new()
			shown.multimesh = many
			add_child(shown)


## Everything visible of a man as still models: [mesh, where]. What is too small to see from the field is left out, plain parts of one
## colour become one model, and of every model only a rough version is kept: nobody comes closer than twenty metres.
static func _frozen(man: GridironFigure) -> Array:
	var all := []
	var home := man.global_transform.affine_inverse()
	var plain := {}
	for node: MeshInstance3D in man.find_children("*", "MeshInstance3D", true, false):
		if not node.is_visible_in_tree() or node.mesh == null or node.visibility_range_begin > 0.0:
			continue
		var at := home * node.global_transform
		var paint: Material = node.get_active_material(0)
		if node.skin == null and paint is StandardMaterial3D:
			if not plain.has(paint):
				plain[paint] = SurfaceTool.new()
			for i in node.mesh.get_surface_count():
				(plain[paint] as SurfaceTool).append_from(node.mesh, i, at)
			continue
		if node.get_aabb().size.length() < SMALL or node.name.begins_with("lace") or node.name == "PreviewBall":
			continue
		var still: ArrayMesh = node.bake_mesh_from_current_skeleton_pose() if node.skin and node.mesh is ArrayMesh else null
		var source: Mesh = still if still else node.mesh
		all.append([_rough(source, range(source.get_surface_count()).map(node.get_active_material)), at])
	for paint: Material in plain:
		var one: ArrayMesh = (plain[paint] as SurfaceTool).commit()
		all.append([_rough(one, [paint]), Transform3D.IDENTITY])
	return all


## Metres across: smaller parts, such as eyes and brows, aren't drawn.
const SMALL := 0.09
## Triangles a part may keep.
const MOST := 700


static func _rough(source: Mesh, paints: Array) -> ArrayMesh:
	var made := ArrayMesh.new()
	for i in source.get_surface_count():
		var tool := SurfaceTool.new()
		tool.create_from(source, i)
		tool.index()
		var arrays := tool.commit_to_arrays()
		var many: int = arrays[Mesh.ARRAY_INDEX].size()
		var fewer := tool.generate_lod(0.15, MOST * 3) if many > MOST * 3 else PackedInt32Array()
		if fewer.size() >= 60 and fewer.size() < arrays[Mesh.ARRAY_INDEX].size():
			arrays[Mesh.ARRAY_INDEX] = fewer
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, source.surface_get_format(i) & ~Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
		made.surface_set_material(i, paints[i])
	return made
