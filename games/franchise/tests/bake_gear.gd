extends SceneTree
const FitGear := preload("res://tests/fit_gear.gd")
## Turns what watch/tools/gear.js made into meshes with lighter versions for a distance. A catcher's protector and leg guards are
## laid over his clothes and hang on their bones. Needs a window, the knees of the trousers are only right on the graphics card.
## godot --path games/franchise --script res://tests/bake_gear.gd -- <folder> [names, with commas between]
func _initialize() -> void:
	await process_frame
	var from := OS.get_cmdline_user_args()[0]
	var names: PackedStringArray = ["catcher_helmet", "umpire_mask", "batting_helmet", "cap", "chest_protector", "leg_guard"]
	if OS.get_cmdline_user_args().size() > 1:
		names = OS.get_cmdline_user_args()[1].split(",")
	for name in names:
		var file := FileAccess.open(from + "/" + name + ".bin", FileAccess.READ)
		var points := file.get_32()
		var corners := file.get_32()
		var all := file.get_buffer(points * 48).to_float32_array()
		var list := file.get_buffer(corners * 4).to_int32_array()
		var made := SurfaceTool.new()
		made.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in points:
			var k := i * 12
			made.set_normal(Vector3(all[k + 3], all[k + 4], all[k + 5]))
			made.set_uv(Vector2(all[k + 6], all[k + 7]))
			made.set_color(Color(all[k + 8], all[k + 9], all[k + 10], all[k + 11]))
			made.add_vertex(Vector3(all[k], all[k + 1], all[k + 2]))
		for i in range(0, corners, 3):
			# Godot's front faces go the other way round.
			for k in [0, 2, 1]:
				made.add_index(list[i + k])
		made.generate_tangents()
		if name == "chest_protector":
			_save(name, _worn(made.commit_to_arrays(), "shirt", "chest"))
		elif name == "leg_guard":
			for side: String in ["_L", "_R"]:
				_save(name + side, _worn(made.commit_to_arrays(), "trousers_long", "shin" + side))
		else:
			_save(name, made.commit_to_arrays())
	quit()


func _save(name: String, arrays: Array) -> void:
	var mesh := ImporterMesh.new()
	var shapes: Array[Array] = []
	if name == "chest_protector":
		# Over a big belly like the shirt below.
		mesh.set_blend_shape_mode(Mesh.BLEND_SHAPE_MODE_NORMALIZED)
		mesh.add_blend_shape("belly")
		var big: Array = []
		big.resize(Mesh.ARRAY_MAX)
		var points: PackedVector3Array = (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
		for i in points.size():
			points[i] += BuildCut.belly(points[i] - Vector3(0, 0, 0.012)) * 1.08
		big[Mesh.ARRAY_VERTEX] = points
		big[Mesh.ARRAY_NORMAL] = arrays[Mesh.ARRAY_NORMAL]
		big[Mesh.ARRAY_TANGENT] = arrays[Mesh.ARRAY_TANGENT]
		shapes.append(big)
	mesh.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, shapes)
	mesh.generate_lods(60.0, 25.0, [])
	print(name, " lighter versions: ", range(mesh.get_surface_lod_count(0)).map(func(l: int) -> int: return mesh.get_surface_lod_indices(0, l).size() / 3))
	ResourceSaver.save(mesh.get_mesh(), "res://assets/baseball/shared/gear/%s.res" % name, ResourceSaver.FLAG_COMPRESS)


## A piece laid over a part of the uniform, where it sits on a bone.
func _worn(arrays: Array, cloth: String, bone: String) -> Array:
	var man := BallFigure.new()
	root.add_child(man)
	var skin: Skin = man._skins[cloth]
	var rests := {}
	for i in skin.get_bind_count():
		rests[str(skin.get_bind_name(i))] = skin.get_bind_pose(i).affine_inverse()
	var place := Transform3D(Basis(), (rests[bone] as Transform3D).origin)
	if bone == "chest":
		place = place * Transform3D(Basis.from_scale(Vector3(1.05, 1.03, 1.07)), Vector3(0, 0.002, 0.004))
	else:
		# Down the shin along y, and z ahead of him.
		var down: Vector3 = (rests[bone.replace("shin", "foot")] as Transform3D).origin - place.origin
		var y := down.normalized()
		var z := (Vector3.BACK - y * y.z).normalized()
		place.basis = Basis(y.cross(z), y * down.length() / 0.425, z)
	var fitted: Array = FitGear.new(man._parts[cloth].mesh).over(arrays, place)
	man.free()
	# The bumps of the leather run along the new shape.
	var made := SurfaceTool.new()
	made.create_from_arrays(fitted)
	made.generate_tangents()
	return made.commit_to_arrays()
