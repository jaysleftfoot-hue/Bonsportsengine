class_name IceShadows
extends MultiMeshInstance3D
## Soft shadows right under everybody's skates, which is what makes them stand on the ice and not float over it. A rink is lit from many
## lamps, so nobody has one hard shadow: there is a dark patch at each skate, a wide faint one below his body, and a weak one leading away
## from each corner of the roof. All of them are drawn at once, as flat patches on the ice.

const SHADER := preload("res://match/ice_shadow.gdshader")
## How high above the ice they lie, in metres: under the puck's own.
const LIES := 0.006
## The patches: one per skate, one for the body, and one for each way the lamps throw one.
const LAMPS: Array[Vector2] = [Vector2(0.72, 0.52), Vector2(-0.72, 0.52), Vector2(0.72, -0.52), Vector2(-0.72, -0.52)]
const EACH := 7
## How long and wide a skate's patch is, in metres, and how dark. It is gone once the skate is this high.
const SKATE := Vector2(0.62, 0.40)
const SKATE_DARK := 0.66
const SKATE_HIGH := 0.45
const BODY := 1.25
const BODY_DARK := 0.36
## How far a lamp throws a shadow for each metre he is tall, how wide it is and how dark.
const THROWS := 0.62
const THROWN_WIDE := 0.62
const THROWN_DARK := 0.20

var _figures: Array[SkaterFigure] = []
var _bones: Array[PackedInt32Array] = []


func _init() -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	var patch := PlaneMesh.new()
	patch.size = Vector2.ONE
	multimesh.mesh = patch
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.render_priority = -1
	material_override = material
	# They are all over the ice, so there is no point in looking for what is out of the picture.
	custom_aabb = AABB(Vector3(-36, -0.1, -18), Vector3(72, 0.3, 36))


## Everybody who can come onto the ice.
func follow(figures: Array) -> void:
	multimesh.instance_count = figures.size() * EACH
	for figure: SkaterFigure in figures:
		var skeleton := figure.skeleton()
		var legs := figure._footing.legs
		_bones.append(PackedInt32Array([legs[0][2], legs[1][2], skeleton.find_bone("pelvis"), skeleton.find_bone("neck")]))
		_figures.append(figure)
		var number := _figures.size() - 1
		clear(number)
		# As he is drawn: after everything that moves his legs, and not a picture late.
		figure._footing.modification_processed.connect(func() -> void: put(number))


## Call every frame. Somebody who sits on the bench or is out of sight throws none, and in a replay nothing else tells where they are.
func run(is_replay := false) -> void:
	for i in _figures.size():
		if not _is_on_ice(_figures[i]):
			clear(i)
		elif is_replay:
			put(i)


func _is_on_ice(figure: SkaterFigure) -> bool:
	return figure.is_visible_in_tree() and Rink.is_inside(figure.position)


func clear(number: int) -> void:
	for i in EACH:
		multimesh.set_instance_transform(number * EACH + i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -5, 0)))


func put(number: int) -> void:
	var figure := _figures[number]
	if not _is_on_ice(figure):
		return
	var skeleton := figure.skeleton()
	var here := skeleton.global_transform
	var bones := _bones[number]
	var first := number * EACH
	var middle := Vector3.ZERO
	for i in 2:
		var foot := skeleton.get_bone_global_pose(bones[i])
		var at := here * foot.origin
		middle += at * 0.5
		var along := here.basis * (foot.basis.orthonormalized() * skeleton.get_bone_global_rest(bones[i]).basis.orthonormalized().inverse() * Vector3.BACK)
		_lay(first + i, at, Vector2(along.x, along.z), SKATE, SKATE_DARK * (1.0 - smoothstep(0.10, SKATE_HIGH, at.y)))
	var hips := here * skeleton.get_bone_global_pose(bones[2]).origin
	var neck := here * skeleton.get_bone_global_pose(bones[3]).origin
	var size := 1.35 if figure.is_goalie() else 1.0
	# Lying down he is longer than he is wide, and nearer to the ice: darker.
	var flat := Vector2(neck.x - hips.x, neck.z - hips.z)
	var lies := 1.0 - smoothstep(0.45, 1.1, neck.y)
	var under := Vector3((hips.x + middle.x) * 0.5, 0, (hips.z + middle.z) * 0.5).lerp((hips + neck) * 0.5, lies)
	_lay(first + 2, under, flat if flat.length() > 0.05 else Vector2.RIGHT, Vector2(BODY * lerpf(1.0, 1.35, lies), BODY * lerpf(1.0, 0.8, lies)) * size, BODY_DARK * lerpf(1.0, 1.5, lies))
	for i in LAMPS.size():
		var far := maxf(neck.y, 0.25) * THROWS
		var at := under + Vector3(LAMPS[i].x, 0, LAMPS[i].y) * far * 0.55
		_lay(first + 3 + i, at, LAMPS[i], Vector2(far + 0.75, THROWN_WIDE * size), THROWN_DARK)


func _lay(which: int, at: Vector3, along: Vector2, size: Vector2, dark: float) -> void:
	var way := Vector3(along.x, 0, along.y).normalized()
	# A little apart, so that they never flicker through each other.
	var place := Vector3(at.x, LIES + (which % EACH) * 0.0003, at.z)
	multimesh.set_instance_transform(which, Transform3D(Basis(way * size.x, Vector3.UP, Vector3.UP.cross(-way) * size.y), place))
	multimesh.set_instance_color(which, Color(1, 1, 1, dark))
