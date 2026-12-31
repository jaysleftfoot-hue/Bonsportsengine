class_name FootballField
extends Node3D
## A plain field with its lines at the real places: the prototype is about what moves on it. The ball is snapped at 0, 0.


func _init() -> void:
	_plate(Vector3(0, 0, 0), Vector2(170, 80), Color("3c6b34"), 0.0)
	for i in range(-6, 12):
		if i % 2:
			_plate(Vector3(i * 4.572 + 2.286, 0, 0), Vector2(4.572, 48.8), Color("437539"), 0.002)
	for i in range(-6, 12):
		_plate(Vector3(i * 4.572, 0, 0), Vector2(0.10, 48.8), Color("e4e8e0"), 0.004)
	for side: float in [-1.0, 1.0]:
		_plate(Vector3(12, 0, side * 25.3), Vector2(85, 1.8), Color("e4e8e0"), 0.004)
		for i in range(-30, 58):
			_plate(Vector3(i * 0.9144, 0, side * 2.82), Vector2(0.10, 0.61), Color("e4e8e0"), 0.004)
	_plate(Vector3(0, 0, 0), Vector2(0.12, 48.8), Color("2b55b0"), 0.006)
	_plate(Vector3(9.144, 0, 0), Vector2(0.12, 48.8), Color("e8c62c"), 0.006)


func _plate(at: Vector3, size: Vector2, color: Color, high: float) -> void:
	var made := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = size
	made.mesh = mesh
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.roughness = 0.95
	made.material_override = paint
	made.position = at + Vector3(0, high, 0)
	add_child(made)


## The ball: pointed ends, long axis along +y, laces and two stripes.
static func ball() -> ArrayMesh:
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 24
	var sides := 24
	for ring in rings:
		for side in sides:
			for k: Vector2i in [Vector2i(ring, side), Vector2i(ring + 1, side + 1), Vector2i(ring + 1, side), Vector2i(ring, side), Vector2i(ring, side + 1), Vector2i(ring + 1, side + 1)]:
				var up := lerpf(-1.0, 1.0, float(k.x) / rings)
				var wide := OvalBall.WIDE * pow(maxf(1.0 - up * up, 0.0), 0.62)
				var turn := float(k.y) / sides * TAU
				var middle := lerpf(-1.0, 1.0, (ring + 0.5) / rings)
				var lace: bool = absf(middle) < 0.34 and side == 0
				made.set_color(Color("f1efe8") if lace or absf(absf(middle) - 0.62) < 0.05 else Color("6b3417"))
				made.add_vertex(Vector3(cos(turn) * wide, up * OvalBall.LONG, sin(turn) * wide))
	made.generate_normals()
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.roughness = 0.6
	made.set_material(paint)
	return made.commit()
