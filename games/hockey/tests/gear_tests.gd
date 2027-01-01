extends "res://tests/test_base.gd"
## Checks that goalie gear has believable sizes on small and large goalies, inside the limits of real rule books, and that
## it stays out of the ice. Run from the project folder with:
##   godot --headless --path . --script res://tests/gear_tests.gd

const GOALIE := preload("res://assets/hockey/pro/players/goalie.glb")
const PADS: Array[String] = ["pads_flat", "pads_single", "pads_double", "pads_classic"]
## Heights on the model, in metres.
const KNEE := 0.60
const HIP := 1.06
const EYES := 1.862
const BROW := 1.905
## What a point on the leather belongs to, from goalie_gear.py.
const FACE := 0
const ROLL := 1
const BOARD := 4
## A point within this many cm of a limit is on it.
const CLOSE := 0.06

var _model: Node3D
var _skeleton: Skeleton3D
var _body: MeshInstance3D


func _initialize() -> void:
	_model = GOALIE.instantiate()
	root.add_child(_model)
	_skeleton = _model.find_children("*", "Skeleton3D", true, false)[0]
	_body = _model.find_children("*", "MeshInstance3D", true, false)[0]
	_test_sizes()
	_test_growth()
	_test_mask()
	_test_ice()
	_finish()


## A body with the given build, from the shortest to the tallest that a goalie can be.
func _shape(height: int, weight: int, legs := 50) -> BodyShape:
	var player := Player.new()
	player.position = "G"
	player.age = 28
	player.looks = {"height": height, "weight": weight, "shoulders": 50, "legs": legs, "jersey_fit": "regular"}
	return BodyShape.new(player)


## The points of a model by material and bone, such as "pad/hand_L", or only those in some panels. `move` holds what to do with
## the points of each bone.
func _points(mesh: Mesh, skin: Skin, move: Array[Transform3D], start: String, panels: Array = []) -> PackedVector3Array:
	var found := PackedVector3Array()
	for surface in mesh.get_surface_count():
		if mesh.surface_get_material(surface).resource_name != start.get_slice("/", 0):
			continue
		var arrays := mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var details: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
		var each := bones.size() / points.size()
		for i in points.size():
			if not panels.is_empty() and not roundi(details[i].x * 10.0) in panels:
				continue
			var point := Vector3.ZERO
			var most := i * each
			for k in range(i * each, (i + 1) * each):
				if weights[k] > 0.0:
					point += move[bones[k]] * points[i] * weights[k]
				if weights[k] > weights[most]:
					most = k
			if str(skin.get_bind_name(bones[most])).begins_with(start.get_slice("/", 1)):
				found.append(point)
	return found


## The points on a goalie of this build who stands up straight.
func _worn(shape: BodyShape, mesh: Mesh, skin: Skin, is_pads: bool, start: String, panels: Array = []) -> PackedVector3Array:
	var fitted := shape.fitted(skin, is_pads)
	var move: Array[Transform3D] = []
	for i in skin.get_bind_count():
		var place := skin.get_bind_pose(i).affine_inverse()
		if str(skin.get_bind_name(i)).begins_with("foot"):
			place.origin.y -= (shape.legs - 1.0) * (KNEE - BodyShape.ANKLE)
		move.append(place * fitted.get_bind_pose(i))
	return _points(mesh, skin, move, start, panels)


## From the least to the most along an axis, in cm.
func _reach(points: PackedVector3Array, axis: Vector3, size := 1.0) -> Vector2:
	var reach := Vector2(INF, -INF)
	for point in points:
		var at := point.dot(axis) * size * 100.0
		reach = Vector2(minf(reach.x, at), maxf(reach.y, at))
	return reach


func _length(points: PackedVector3Array, axis: Vector3, size: float) -> float:
	var reach := _reach(points, axis, size)
	return reach.y - reach.x


## All sizes of a goalie's gear in cm, and how far his pads go from the knee to the hip.
func _sizes(shape: BodyShape, build: String) -> Dictionary:
	var pads := PlayerLooks._part(build)
	var size := shape.even
	var front := _worn(shape, pads["mesh"], pads["skin"], true, "pad/shin_L", [FACE, ROLL])
	var boot := _worn(shape, pads["mesh"], pads["skin"], true, "pad/foot_L", [FACE, ROLL])
	var whole := front.duplicate()
	whole.append_array(boot)
	var worn := func(start: String, panels: Array = []) -> PackedVector3Array: return _worn(shape, _body.mesh, _body.skin, false, start, panels)
	var sizes := {}
	sizes["pad width"] = _length(whole, Vector3.RIGHT, size)
	sizes["pad length"] = _length(whole, Vector3.UP, size)
	sizes["share of the thigh"] = (_reach(front, Vector3.UP).y / 100.0 - KNEE) / ((HIP - KNEE) * shape.legs)
	# The catching glove is laid flat, back down, with a tape round it.
	var glove: PackedVector3Array = worn.call("pad/hand_L")
	glove.append_array(worn.call("fitting/hand_L"))
	var arm := Vector3(1, -1, 0).normalized()
	var flat := PackedVector2Array()
	for point in glove:
		flat.append(Vector2(point.z, point.dot(arm)) * size * 100.0)
	var tape := Geometry2D.convex_hull(flat)
	sizes["glove round"] = 0.0
	for i in tape.size() - 1:
		sizes["glove round"] += tape[i].distance_to(tape[i + 1])
	# The board of the blocker leans from the thumb.
	var board: PackedVector3Array = worn.call("pad/hand_R", [BOARD])
	var other_arm := Vector3(-1, -1, 0).normalized()
	sizes["blocker length"] = _length(board, (Vector3.BACK * 0.97 - other_arm * 0.24).normalized(), size)
	sizes["blocker width"] = _length(board, (Vector3.BACK * 0.24 + other_arm * 0.97).normalized(), size)
	# One leg of the pants, 12.7 cm above its end.
	var leg: PackedVector3Array = worn.call("pants/thigh_L")
	var end := _reach(leg, Vector3.UP).x / 100.0
	var ring := PackedVector3Array()
	for point in leg:
		if absf(point.y - end - 0.127) < 0.02:
			ring.append(point)
	sizes["pants leg"] = _length(ring, Vector3.RIGHT, size)
	return sizes


func _test_sizes() -> void:
	const MOST := {"pad width": 28.0, "pad length": 97.0, "share of the thigh": 0.45, "glove round": 114.3, "blocker length": 38.5, "blocker width": 20.5}
	const LEAST := {"pad width": 25.5, "pad length": 65.0, "share of the thigh": 0.36, "glove round": 100.0, "blocker length": 34.0, "blocker width": 18.0}
	var wrong := {}
	for build: Array in [[165, 75, 50], [180, 80, 0], [188, 91, 50], [200, 104, 100], [208, 118, 50]]:
		var shape := _shape(build[0], build[1], build[2])
		for construction in PADS:
			var sizes := _sizes(shape, construction)
			for part: String in MOST:
				if sizes[part] > MOST[part] + CLOSE * (0.1 if part == "share of the thigh" else 1.0) or sizes[part] < LEAST[part]:
					wrong["%s of %s at %d cm" % [part, construction, build[0]]] = sizes[part]
	_check(wrong.is_empty(), "pads, glove and blocker are inside the real limits on goalies of every height %s" % (wrong if wrong else ""))
	var pants: float = _sizes(_shape(200, 104), PADS[0])["pants leg"]
	_check(pants > 22.0 and pants < 25.5, "the legs of a big goalie's pants are full, but not wider than allowed (%.1f cm)" % pants)


func _test_growth() -> void:
	var small := _sizes(_shape(180, 80), PADS[1])
	var large := _sizes(_shape(200, 104), PADS[1])
	print("      180 cm: ", small, "\n      200 cm: ", large)
	var grows := true
	for part: String in ["pad width", "pad length", "glove round", "blocker length"]:
		grows = grows and large[part] > small[part]
	_check(grows and large["pad length"] > small["pad length"] * 1.05, "a taller goalie wears longer pads, and a bigger glove and blocker")
	_check(absf(large["share of the thigh"] - small["share of the thigh"]) < 0.02, "pads reach the same part of the thigh on both")
	var short_legs: float = _sizes(_shape(188, 91, 0), PADS[1])["pad length"]
	var long_legs: float = _sizes(_shape(188, 91, 100), PADS[1])["pad length"]
	_check(long_legs > short_legs + 2.0, "and follow the legs, not only the height")


## Heads are made separately, so the room for them must not shrink.
func _test_mask() -> void:
	var points := PackedVector3Array()
	for surface in _body.mesh.get_surface_count():
		if _body.mesh.surface_get_material(surface).resource_name in ["mask", "helmet"]:
			points.append_array(_body.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX])
	var side := INF
	var front := INF
	var back := INF
	var top := INF
	for point in points:
		if absf(point.y - EYES) < 0.012 and absf(point.z) < 0.03:
			side = minf(side, absf(point.x))
		if absf(point.x) < 0.02 and point.z > 0.0 and absf(point.y - BROW) < 0.012:
			front = minf(front, point.z)
		if absf(point.x) < 0.02 and point.z < 0.0 and absf(point.y - EYES) < 0.012:
			back = minf(back, -point.z)
		if absf(point.x) < 0.012 and absf(point.z) < 0.02 and point.y > 1.9:
			top = minf(top, point.y)
	print("      inside the mask: %.1f cm wide at the eyes, %.1f from the brow to the back, top at %.1f" % [side * 200.0, (front + back) * 100.0, top * 100.0])
	_check(side * 2.0 > 0.222 and front + back > 0.262 and top > 1.985, "the mask keeps its room for the head")


func _test_ice() -> void:
	var player: AnimationPlayer = _model.find_children("*", "AnimationPlayer", true, false)[0]
	var wall := {}
	var lowest := 0.0
	var pads := PlayerLooks._part(PADS[0])
	var skin: Skin = pads["skin"]
	for clip: String in ["ready", "stand", "save", "glove", "blocker", "cover"]:
		player.play(clip)
		player.seek(minf(0.35, player.current_animation_length * 0.5), true)
		_skeleton.force_update_all_bone_transforms()
		var move: Array[Transform3D] = []
		for i in skin.get_bind_count():
			move.append(_skeleton.get_bone_global_pose(_skeleton.find_bone(skin.get_bind_name(i))) * skin.get_bind_pose(i))
		for side: String in ["_L", "_R"]:
			var pad := _points(pads["mesh"], skin, move, "pad/shin" + side)
			pad.append_array(_points(pads["mesh"], skin, move, "pad/foot" + side))
			var reach := _reach(pad, Vector3.UP)
			lowest = minf(lowest, reach.x)
			wall[clip + side] = reach
	_check(lowest > -1.5, "no pose pushes the pads into the ice (%.1f cm)" % lowest)
	var closed := true
	for clip: String in ["save_L", "save_R", "glove_L", "glove_R", "blocker_L", "blocker_R"]:
		closed = closed and wall[clip].x < 2.0 and wall[clip].y > 26.0
	_check(closed, "on his knees a goalie's pads stand up as a wall along the ice")
