class_name BseTorn
extends Node3D
## What shoes do to the ground: a hard step on grass throws up blades and soil and leaves a mark that stays; on artificial turf the black
## rubber between the blades jumps. Only a picture. The physics never asks it anything.
## The bits belong to this node, which moves with the play. The marks belong to the field, so that they stay where they were made.

const BITS := 420
const MARKS := 360
## From this change of speed on, in m/s², a step shows.
const SHOWS := 4.5
## At most so many steps a second by one foot.
const AGAIN := 0.16

var grassy := true
var wet := 0.0
var _bits := MultiMeshInstance3D.new()
var _marks := MultiMeshInstance3D.new()
var _at := PackedVector3Array()
var _goes := PackedVector3Array()
var _spins := PackedVector3Array()
var _sizes := PackedFloat32Array()
var _ages := PackedFloat32Array()
var _next := 0
var _next_mark := 0
var _lively := false
var _was := {}
var _dice := RandomNumberGenerator.new()


func _init(kind: String, how_wet := 0.0) -> void:
	grassy = kind == "grass"
	wet = how_wet
	_dice.seed = 77
	_at.resize(BITS)
	_goes.resize(BITS)
	_spins.resize(BITS)
	_sizes.resize(BITS)
	_ages.resize(BITS)
	_ages.fill(9.0)
	var bit := BoxMesh.new()
	bit.size = Vector3(0.006, 0.003, 0.034) if grassy else Vector3(0.008, 0.007, 0.009)
	_bits.multimesh = _many(bit, BITS, _look(Color.WHITE, 0.9))
	_bits.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_bits)
	var mark := PlaneMesh.new()
	mark.size = Vector2(1, 1)
	var look := _look(Color.WHITE, 1.0)
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.albedo_texture = _smudge()
	look.render_priority = 1
	_marks.multimesh = _many(mark, MARKS, look)
	_marks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The marks are laid on this, which is the field itself.
func lies_on(field: Node3D) -> void:
	field.add_child(_marks)


static func _look(color: Color, rough: float) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.albedo_color = color
	made.vertex_color_use_as_albedo = true
	made.roughness = rough
	return made


static func _many(mesh: PrimitiveMesh, count: int, look: Material) -> MultiMesh:
	mesh.material = look
	var made := MultiMesh.new()
	made.transform_format = MultiMesh.TRANSFORM_3D
	made.use_colors = true
	made.mesh = mesh
	made.instance_count = count
	for i in count:
		made.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -5, 0)))
		made.set_instance_color(i, Color.WHITE)
	return made


## A torn spot with ragged edges.
static func _smudge() -> ImageTexture:
	var image := Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = 5
	noise.frequency = 0.16
	for y in 32:
		for x in 32:
			var off := Vector2(x - 15.5, y - 15.5).length() / 15.5
			image.set_pixel(x, y, Color(1, 1, 1, clampf((0.72 - off + noise.get_noise_2d(x, y) * 0.55) * 3.5, 0.0, 1.0)))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


## A new play: nobody steps from where he was in the last one.
func afresh() -> void:
	_was.clear()


## Once a frame for everybody: his ankles and how fast he goes, both as the play sees them.
func treads(id: int, left: Vector3, right: Vector3, speed: Vector3, delta: float) -> void:
	if delta <= 0.0:
		return
	var was: Array = _was.get(id, [])
	if was.is_empty():
		_was[id] = [speed, Vector3.ZERO, 0.0, 0.0]
		return
	var change: Vector3 = (speed - was[0]) / delta
	change.y = 0.0
	# Over a tenth of a second, or every small jerk would tear the ground.
	was[1] = (was[1] as Vector3).lerp(change, 1.0 - exp(-delta * 12.0))
	was[0] = speed
	var hard: float = (was[1] as Vector3).length()
	for i in 2:
		was[2 + i] = maxf(was[2 + i] - delta, 0.0)
		var foot := left if i == 0 else right
		if was[2 + i] > 0.0 or foot.y > 0.13 or foot.y < 0.02:
			continue
		# At a run every push leaves a little, a stop or a cut a lot.
		var tears := maxf(hard - SHOWS, 0.0) / 5.0 + maxf(Vector2(speed.x, speed.z).length() - 6.0, 0.0) * 0.06
		if tears < 0.12:
			continue
		was[2 + i] = AGAIN
		_tear(foot, -(was[1] as Vector3).normalized() if hard > 2.0 else -speed.normalized(), minf(tears, 1.2))


func _tear(foot: Vector3, way: Vector3, how: float) -> void:
	_lively = true
	var many := int((14.0 if grassy else 20.0) * how * (1.0 - 0.5 * wet)) + 2
	for n in many:
		var k := _next
		_next = (_next + 1) % BITS
		_at[k] = foot * Vector3(1, 0, 1) + Vector3(_dice.randf_range(-0.07, 0.07), 0.012, _dice.randf_range(-0.07, 0.07))
		_goes[k] = way * _dice.randf_range(0.2, 1.9) * (0.5 + how) + Vector3(_dice.randf_range(-0.5, 0.5), _dice.randf_range(0.5, 2.1) * (0.5 + 0.5 * how), _dice.randf_range(-0.5, 0.5))
		_spins[k] = Vector3(_dice.randf_range(-3, 3), _dice.randf_range(-3, 3), _dice.randf_range(-3, 3))
		_ages[k] = 0.0
		var soil := grassy and _dice.randf() < 0.3 * how
		_sizes[k] = _dice.randf_range(0.7, 1.3) * (1.5 if soil else 1.0)
		_bits.multimesh.set_instance_color(k, Color(0.060, 0.040, 0.022) if soil else (Color(0.055, 0.120, 0.030) * _dice.randf_range(0.7, 1.3) if grassy else Color(0.012, 0.012, 0.013)))
	if not _marks.is_inside_tree() or how < (0.35 if grassy else 0.7):
		return
	var long := 0.10 + 0.13 * how
	var turn := Basis(Vector3.UP, atan2(way.x, way.z)) * Basis.from_scale(Vector3(0.10 + 0.03 * how, 1.0, long))
	var spot := Transform3D(turn, foot * Vector3(1, 0, 1) + Vector3(0, 0.006, 0))
	_marks.multimesh.set_instance_transform(_next_mark, _marks.global_transform.affine_inverse() * global_transform * spot)
	_marks.multimesh.set_instance_color(_next_mark, Color(0.050, 0.036, 0.018, 0.75) if grassy else Color(0.010, 0.014, 0.010, 0.35))
	_next_mark = (_next_mark + 1) % MARKS


## Lets the bits fly and fall.
func moves(delta: float) -> void:
	if not _lively or delta <= 0.0:
		return
	_lively = false
	for k in BITS:
		if _ages[k] > 1.6:
			continue
		_ages[k] += delta
		_lively = true
		if _ages[k] > 1.6:
			_bits.multimesh.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -5, 0)))
			continue
		_goes[k].y -= 9.8 * delta
		# Blades are light and float down; crumbs and soil fly on.
		_goes[k] *= exp(-delta * (3.2 if grassy else 1.0))
		_at[k] += _goes[k] * delta
		if _at[k].y < 0.006:
			_at[k].y = 0.006
			_goes[k] = Vector3.ZERO
			_spins[k] *= 0.5
		_bits.multimesh.set_instance_transform(k, Transform3D(Basis.from_euler(_spins[k] * (1.0 + 3.0 * minf(_ages[k], 0.4))).scaled(Vector3.ONE * _sizes[k]), _at[k]))
