class_name Gear
extends RefCounted
## Helmets, caps, masks, a chest protector and leg guards in a team's colors. watch/tools/gear.js makes the models, after photos
## of real ones. Head pieces sit round the middle of a hat, the leg guard's y goes down the shin and its z forward.

static var _looks := {}


static func make(kind: String, main: Color, second: Color, pads := Color.BLACK, steel := Color("9da1a6")) -> MeshInstance3D:
	var key := "%s %s %s %s" % [main.to_html(), second.to_html(), pads.to_html(), kind == "umpire_mask"]
	if not _looks.has(key):
		var look := ShaderMaterial.new()
		look.shader = load("res://watch/field/gear.gdshader")
		look.set_shader_parameter("main", main)
		look.set_shader_parameter("second", pads if kind == "umpire_mask" else second)
		look.set_shader_parameter("steel", steel)
		look.set_shader_parameter("grain", load("res://assets/shared/players/materials/leather.png"))
		_looks[key] = look
	var made := MeshInstance3D.new()
	made.mesh = load("res://assets/baseball/shared/gear/%s.res" % kind)
	made.material_override = _looks[key]
	return made


static var _mirrored := {}


## The same piece made for the other side.
static func other_side(piece: Mesh) -> Mesh:
	if not _mirrored.has(piece):
		var made := ArrayMesh.new()
		for k in piece.get_surface_count():
			var arrays := piece.surface_get_arrays(k)
			for part: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL]:
				var points: PackedVector3Array = arrays[part]
				for i in points.size():
					points[i].x = -points[i].x
				arrays[part] = points
			arrays[Mesh.ARRAY_TANGENT] = null
			if arrays[Mesh.ARRAY_INDEX] == null:
				arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(range((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()))
			arrays[Mesh.ARRAY_INDEX] = _turned_over(arrays[Mesh.ARRAY_INDEX])
			# The lighter versions for a distance, too.
			var lighter := {}
			var short: bool = (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() <= 65536
			for one: Dictionary in RenderingServer.mesh_get_surface(piece.get_rid(), k).get("lods", []):
				var bytes: PackedByteArray = one["index_data"]
				var order := bytes.to_int32_array()
				if short:
					order.resize(bytes.size() / 2)
					for i in order.size():
						order[i] = bytes.decode_u16(i * 2)
				lighter[one["edge_length"]] = _turned_over(order)
			made.add_surface_from_arrays(piece.surface_get_primitive_type(k), arrays, [], lighter)
		_mirrored[piece] = made
	return _mirrored[piece]


static func _turned_over(order: PackedInt32Array) -> PackedInt32Array:
	for i in range(0, order.size(), 3):
		var held := order[i]
		order[i] = order[i + 1]
		order[i + 1] = held
	return order
