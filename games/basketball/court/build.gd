class_name Build
extends RefCounted
## Small helpers for putting things together from simple shapes.

const FOOT := 0.3048
const INCH := 0.0254


static func paint(color: Color, rough := 0.6, metal := 0.0, glow := 0.0) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.albedo_color = color
	made.roughness = rough
	made.metallic = metal
	if glow > 0.0:
		made.emission_enabled = true
		made.emission = color
		made.emission_energy_multiplier = glow
	return made


static func mesh(parent: Node, shape: Mesh, at: Vector3, material: Material) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.mesh = shape
	made.position = at
	made.material_override = material
	parent.add_child(made)
	return made


static func box(parent: Node, size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	return mesh(parent, shape, at, material)


## A round bar between two points.
static func bar(parent: Node, from: Vector3, to: Vector3, radius: float, material: Material) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.top_radius = radius
	shape.bottom_radius = radius
	shape.height = from.distance_to(to)
	shape.radial_segments = 16
	shape.rings = 1
	var made := mesh(parent, shape, (from + to) / 2.0, material)
	made.basis = along(to - from)
	return made


## A square beam between two points.
static func beam(parent: Node, from: Vector3, to: Vector3, wide: float, high: float, material: Material) -> MeshInstance3D:
	var made := box(parent, Vector3(wide, from.distance_to(to), high), (from + to) / 2.0, material)
	made.basis = along(to - from)
	return made


## A basis whose y points this way.
static func along(way: Vector3) -> Basis:
	var y := way.normalized()
	var side := Vector3.BACK if absf(y.z) < 0.9 else Vector3.RIGHT
	var x := y.cross(side).normalized()
	return Basis(x, y, x.cross(y))


static func solid(parent: Node, shape: Shape3D, at: Vector3, turn := Basis.IDENTITY) -> CollisionShape3D:
	var made := CollisionShape3D.new()
	made.shape = shape
	made.transform = Transform3D(turn, at)
	parent.add_child(made)
	return made


static func solid_box(parent: Node, size: Vector3, at: Vector3) -> CollisionShape3D:
	var shape := BoxShape3D.new()
	shape.size = size
	return solid(parent, shape, at)


static func words(parent: Node, text: String, height: float, at: Vector3, color: Color, glow := false) -> Label3D:
	var made := Label3D.new()
	made.text = text
	made.font = load("res://assets/shared/fonts/BarlowCondensed-Bold.ttf")
	made.font_size = 128
	made.outline_size = 0
	made.pixel_size = height / 128.0
	made.position = at
	made.modulate = color
	made.shaded = not glow
	made.double_sided = false
	made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	parent.add_child(made)
	return made
