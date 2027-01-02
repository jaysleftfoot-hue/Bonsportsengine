extends SceneTree
## Turns what watch/tools/leather.js made into meshes with lighter versions for a distance.
func _initialize() -> void:
	var from := OS.get_cmdline_user_args()[0]
	for name: String in (OS.get_cmdline_user_args().slice(1) if OS.get_cmdline_user_args().size() > 1 else Leather.POCKETS.keys()):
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
		var mesh := ImporterMesh.new()
		mesh.add_surface(Mesh.PRIMITIVE_TRIANGLES, made.commit_to_arrays())
		mesh.generate_lods(60.0, 25.0, [])
		print(name, " lighter versions: ", range(mesh.get_surface_lod_count(0)).map(func(l: int) -> int: return mesh.get_surface_lod_indices(0, l).size() / 3))
		ResourceSaver.save(mesh.get_mesh(), "res://assets/baseball/shared/gloves/%s.res" % name, ResourceSaver.FLAG_COMPRESS)
	quit()
