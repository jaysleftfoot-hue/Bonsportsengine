extends SceneTree
func _init() -> void:
	var made: Node = load("res://assets/players/player.glb").instantiate() if ResourceLoader.exists("res://assets/players/player.glb") else null
	if made == null:
		print("MESH none"); quit(); return
	for node: MeshInstance3D in made.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = node.mesh
		var box := mesh.get_aabb()
		var tris := 0
		for s in mesh.get_surface_count():
			tris += mesh.surface_get_array_index_len(s) / 3
		print("MESH %s surfaces %d tris %d box %s to %s blend %d" % [node.name, mesh.get_surface_count(), tris, box.position, box.end, mesh.get_blend_shape_count()])
	quit()
