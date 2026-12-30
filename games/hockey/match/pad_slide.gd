class_name PadSlide
extends RefCounted
## Shows a goalie pushing across his crease on his pads: down in the butterfly, the leg he pushes with stretched out behind
## the move and his body leaning into it. The poses are made here from the "save" clip, which has him down.

## When in the "save" clip he is fully down, in seconds.
const DOWN_AT := 0.6
## How far the pushing leg opens out from the butterfly and how far its knee straightens, and how far he leans, in radians.
const DROPS := 0.42
const LEANS := 0.16
## How fast he has to be going sideways for the whole of it to show, in metres a second, and how fast it fades in and out.
const FULL_SPEED := 1.6
const FADE := 7.0

## How much of the slide shows, from 0 to 1, and which way: 1 to his left and -1 to his right.
var share := 0.0
var side := 1

var _clip: AnimationNodeAnimation


## Adds the two poses to a goalie's animations and the blend to his graph, over everything so far.
func add_to(graph: AnimationNodeBlendTree, animations: AnimationPlayer, skeleton: Skeleton3D, below: String) -> String:
	var library := animations.get_animation_library(animations.get_animation_library_list()[0])
	for way: int in [1, -1]:
		var name := "slide_left" if way == 1 else "slide_right"
		if not library.has_animation(name):
			library.add_animation(name, pose(animations, skeleton, way))
	_clip = AnimationNodeAnimation.new()
	_clip.animation = "slide_left"
	graph.add_node("slide_clip", _clip)
	var blend := AnimationNodeBlend2.new()
	# Only his legs and trunk: his hands go on doing what they were doing.
	blend.filter_enabled = true
	var made := animations.get_animation("slide_left")
	for track in made.get_track_count():
		var bone := str(made.track_get_path(track)).get_slice(":", 1)
		if bone in ["pelvis", "spine", "thigh_L", "shin_L", "foot_L", "thigh_R", "shin_R", "foot_R"]:
			blend.set_filter_path(made.track_get_path(track), true)
	graph.add_node("slide", blend)
	graph.connect_node("slide", 0, below)
	graph.connect_node("slide", 1, "slide_clip")
	return "slide"


## `sideways` is how fast he is going to his own left, and `is_down` whether he is on his pads.
func advance(tree: AnimationTree, sideways: float, is_down: bool, time: float) -> void:
	var wanted := clampf(absf(sideways) / FULL_SPEED, 0.0, 1.0) if is_down else 0.0
	if share < 0.05 and wanted > 0.0:
		side = 1 if sideways > 0.0 else -1
		_clip.animation = "slide_left" if side == 1 else "slide_right"
	if wanted > 0.0 and (1 if sideways > 0.0 else -1) != side:
		wanted = 0.0
	share = move_toward(share, wanted, time * FADE)
	tree.set("parameters/slide/blend_amount", smoothstep(0.0, 1.0, share))


## One still pose: the butterfly with the leg away from the move pushed out and the body leaning into the move.
static func pose(animations: AnimationPlayer, skeleton: Skeleton3D, way: int) -> Animation:
	var down := animations.get_animation("save")
	var turns := {}
	var places := {}
	for track in down.get_track_count():
		var bone := str(down.track_get_path(track)).get_slice(":", 1)
		if down.track_get_type(track) == Animation.TYPE_ROTATION_3D:
			turns[bone] = down.rotation_track_interpolate(track, DOWN_AT)
		elif down.track_get_type(track) == Animation.TYPE_POSITION_3D:
			places[bone] = down.position_track_interpolate(track, DOWN_AT)
	# Which leg is on which side of him, as the model has it.
	var left_is_plus := skeleton.get_bone_global_rest(skeleton.find_bone("thigh_L")).origin.x > 0.0
	var plus := 1.0 if left_is_plus else -1.0
	# Going to his left he pushes with his right leg.
	var leg := "R" if way == 1 else "L"
	var out := -plus * float(way)
	var world := _world(skeleton, turns)
	# The pushing leg is stretched out to the side and a little behind him, down to the ice, its knee nearly straight.
	var along := Vector3(out * 0.8, -DROPS, -0.3).normalized()
	_aim(skeleton, turns, world, "thigh_" + leg, "shin_" + leg, along)
	world = _world(skeleton, turns)
	_aim(skeleton, turns, world, "shin_" + leg, "foot_" + leg, (along + Vector3(0, -0.12, -0.1)).normalized())
	# He leans into the move from the hips up.
	world = _world(skeleton, turns)
	_turn(skeleton, turns, world, "spine", Vector3.BACK, LEANS * out)
	var made := Animation.new()
	made.length = 0.1
	made.loop_mode = Animation.LOOP_LINEAR
	var root := str(down.track_get_path(0)).get_slice(":", 0)
	for bone: String in turns:
		var track := made.add_track(Animation.TYPE_ROTATION_3D)
		made.track_set_path(track, "%s:%s" % [root, bone])
		made.rotation_track_insert_key(track, 0.0, turns[bone])
	for bone: String in places:
		var track := made.add_track(Animation.TYPE_POSITION_3D)
		made.track_set_path(track, "%s:%s" % [root, bone])
		made.position_track_insert_key(track, 0.0, places[bone])
	return made


## Every bone's turn in the skeleton's own space, for a pose given as each bone's turn against its parent.
static func _world(skeleton: Skeleton3D, turns: Dictionary) -> Dictionary:
	var world := {}
	for i in skeleton.get_bone_count():
		var bone := skeleton.get_bone_name(i)
		var own: Quaternion = turns.get(bone, skeleton.get_bone_rest(i).basis.get_rotation_quaternion())
		var parent := skeleton.get_bone_parent(i)
		world[bone] = (world[skeleton.get_bone_name(parent)] as Quaternion) * own if parent >= 0 else own
	return world


## Points one bone at its child along a direction in the skeleton's own space.
static func _aim(skeleton: Skeleton3D, turns: Dictionary, world: Dictionary, bone: String, child: String, along: Vector3) -> void:
	var now := ((world[bone] as Quaternion) * skeleton.get_bone_rest(skeleton.find_bone(child)).origin).normalized()
	var parent := skeleton.get_bone_parent(skeleton.find_bone(bone))
	var above: Quaternion = world[skeleton.get_bone_name(parent)] if parent >= 0 else Quaternion.IDENTITY
	turns[bone] = above.inverse() * Quaternion(now, along) * (world[bone] as Quaternion)


## Turns one bone about an axis of the skeleton's own space, keeping its parent as it is.
static func _turn(skeleton: Skeleton3D, turns: Dictionary, world: Dictionary, bone: String, axis: Vector3, angle: float) -> void:
	var parent := skeleton.get_bone_parent(skeleton.find_bone(bone))
	var above: Quaternion = world[skeleton.get_bone_name(parent)] if parent >= 0 else Quaternion.IDENTITY
	turns[bone] = above.inverse() * Quaternion(axis, angle) * (world[bone] as Quaternion)
