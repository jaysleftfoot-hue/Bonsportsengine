extends SceneTree
func _initialize() -> void:
	# A hole is a spot outside among spots inside, or the other way round, farther from the wall than that.
	FieldPlan.make()
	var middle := Vector2.ZERO
	for wall in FieldPlan.wall: middle += wall / FieldPlan.wall.size()
	for park: Node in [Ballpark.new()]:
		for one: MeshInstance3D in park.find_children("*", "MeshInstance3D", true, false):
			var look := one.material_override as ShaderMaterial
			if look == null or look.shader != preload("res://watch/field/ground.gdshader"): continue
			var image: Image = (look.get_shader_parameter("wall") as Texture2D).get_image(); var bad := 0
			for y in range(1, image.get_height() - 1):
				for x in range(1, image.get_width() - 1):
					var v := image.get_pixel(x, y).r
					if absf(v) > 1.0 and signf(image.get_pixel(x - 1, y).r) != signf(v) and signf(image.get_pixel(x + 1, y).r) != signf(v): bad += 1; print("HOLE ", x, " ", y, " ", v)
			print("HOLES ", bad); break
	quit()
