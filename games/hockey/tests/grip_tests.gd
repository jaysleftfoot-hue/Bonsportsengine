extends "res://tests/test_base.gd"
## Checks how players hold their sticks in a live game. Run from the project folder with:
##   godot --headless --path . --script res://tests/grip_tests.gd

const SECONDS := 15

var _gaps := PackedFloat32Array()
var _off := PackedFloat32Array()
var _askew := PackedFloat32Array()
var _top_off := PackedFloat32Array()
var _inside := 0
var _too_high := 0
## How often the shaft runs through his body or a leg, and an elbow or forearm through his body.
var _pierced := 0
var _ribs := 0
## How far the tip of each thumb is from the middle of the shaft.
var _thumbs := PackedFloat32Array()
## How far each wrist bends towards the palm or the back of the hand, and how far each hand turns from frame to frame.
var _bends := PackedFloat32Array()
var _turns := PackedFloat32Array()
var _last := {}


func _initialize() -> void:
	_test_gloves()
	await _test_hands()
	_finish()


## The shaft lies in the hollow of a closed fist: nothing of the glove runs through it, and there is glove all round it.
func _test_gloves() -> void:
	var model: Node3D = (load("res://assets/hockey/pro/players/skater.glb") as PackedScene).instantiate()
	var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	for side: String in ["hand_L", "hand_R"]:
		var nearest := INF
		var round := {}
		for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			# The hand and the bones of its fingers, all where they are on a closed fist.
			var bind := -1
			var fist := {}
			for i in part.skin.get_bind_count():
				var bone := part.skin.get_bind_name(i) if part.skin.get_bind_name(i) != &"" else StringName(skeleton.get_bone_name(part.skin.get_bind_bone(i)))
				if bone == side:
					bind = i
				if bone == side or (String(bone).ends_with(side.right(2)) and (String(bone).begins_with("fingers") or String(bone).begins_with("thumb"))):
					fist[i] = true
			for surface in part.mesh.get_surface_count():
				if part.mesh.surface_get_material(surface).resource_name not in ["glove", "base"]:
					continue
				var arrays := part.mesh.surface_get_arrays(surface)
				var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
				var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
				var per := bones.size() / points.size()
				for i in points.size():
					for k in per:
						if not fist.has(bones[i * per + k]) or weights[i * per + k] < 0.9:
							continue
						var at := part.skin.get_bind_pose(bind) * points[i] - Vector3(0, SkaterFigure.Footing.FIST, 0)
						if absf(at.z) > 0.045:
							continue
						var out := Vector2(at.x, at.y)
						nearest = minf(nearest, out.length())
						if out.length() < 0.05:
							round[int(floorf(out.angle() / TAU * 8.0))] = true
		_check(nearest > 0.015, "%s: the shaft runs clear through the fist (%.1f mm to the glove)" % [side, nearest * 1000.0])
		_check(round.size() == 8, "%s: palm, fingers and thumb close right round the shaft (%d of 8 sides)" % [side, round.size()])
	model.free()


func _test_hands() -> void:
	var league := LeagueLoader.new().load_pack(LeagueLoader.DEFAULT_PACK, 9)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var view := LiveMatch3D.new()
	view.setup(league.teams[2], league.teams[11], league.rules, rng, league.sponsors)
	root.add_child(view)
	view.set_process(false)
	await process_frame
	for i in 400:
		view.sim.step()
	# The hands ease into place in the first second.
	for i in 30:
		view._process(1.0 / 30.0)
		await process_frame
	for figure: SkaterFigure in view._figures.values():
		figure.posed.connect(_look.bind(figure))
	for i in SECONDS * 30:
		view._process(1.0 / 30.0)
		await process_frame
	view.queue_free()
	var close := 0
	for gap in _gaps:
		close += int(gap < 0.2)
	for list: PackedFloat32Array in [_gaps, _off, _askew, _top_off, _bends, _turns, _thumbs]:
		list.sort()
	var count := _gaps.size()
	_check(count > 1500, "players hold their sticks with both hands most of the time (%d)" % count)
	_check(close < count * 0.02, "hands stay apart on the stick (%d of %d closer than 20 cm)" % [close, count])
	_check(_gaps[count / 2] > 0.32 and _gaps[count / 2] < 0.5, "hands are about a forearm apart (%.2f m)" % _gaps[count / 2])
	_check(_off[count * 98 / 100] < 0.02, "the lower fist is on the shaft (%.3f m off)" % _off[count * 98 / 100])
	_check(_top_off[count * 98 / 100] < 0.03, "the top fist is on the shaft (%.3f m off)" % _top_off[count * 98 / 100])
	_check(_askew[count * 98 / 100] < 0.25, "the shaft runs straight through the fists (%.2f rad askew)" % _askew[count * 98 / 100])
	# The tip of one that lies over the fingers, off the shaft, is 59 mm away.
	var thumb := Vector3(_thumbs[_thumbs.size() * 3 / 100], _thumbs[_thumbs.size() / 2], _thumbs[_thumbs.size() * 97 / 100]) * 1000.0
	_check(thumb.x > 28.0 and thumb.y < 46.0 and thumb.z < 54.0, "and both thumbs lie round it, neither in it nor in the air (%.0f, %.0f and %.0f mm from its middle)" % [thumb.x, thumb.y, thumb.z])
	_check(_inside < count * 0.05, "the top hand stays out of the chest (%d of %d)" % [_inside, count])
	_check(_pierced < count * 0.01, "the shaft never runs through his body or legs (%d of %d)" % [_pierced, count])
	_check(_ribs < count * 0.02, "elbows and forearms stay outside his body (%d of %d)" % [_ribs, count])
	# A real wrist bends about 75 degrees either way, and turns no faster than about 1500 degrees a second.
	_check(_bends[_bends.size() * 97 / 100] < deg_to_rad(75.0), "wrists bend no further than real ones (%d degrees)" % rad_to_deg(_bends[_bends.size() * 97 / 100]))
	_check(_bends[_bends.size() / 2] < deg_to_rad(30.0), "wrists are nearly straight most of the time (%d degrees)" % rad_to_deg(_bends[_bends.size() / 2]))
	_check(_turns[_turns.size() * 995 / 1000] < deg_to_rad(50.0), "hands never flip over (%d degrees in a frame)" % rad_to_deg(_turns[_turns.size() * 995 / 1000]))
	_check(_too_high < count * 0.05, "the top hand stays below the shoulder (%d of %d)" % [_too_high, count])


func _look(figure: SkaterFigure) -> void:
	var foot := figure._footing
	if foot._time <= 0.0:
		return
	if not figure.visible or figure.is_goalie() or figure.is_resting() or figure._mood != "" or foot.grip * (1.0 - foot.loose) < 0.99 or foot.let_go > 0.0 or foot._apart < 1.0:
		_last.erase(figure)
		return
	var skeleton := figure._skeleton
	var stick := skeleton.get_bone_global_pose(foot._stick)
	var along := (stick * foot._blade[0] - stick.origin).normalized()
	var fists: Array[Vector3] = []
	var chest := skeleton.get_bone_global_pose(foot._chest).basis.orthonormalized()
	var now: Array[Basis] = []
	for limb: PackedInt32Array in [foot._arm, foot._top_arm]:
		var pose := skeleton.get_bone_global_pose(limb[2])
		var fore := pose.origin - skeleton.get_bone_global_pose(limb[1]).origin
		_bends.append(absf(atan2(fore.dot(pose.basis.y.cross(pose.basis.z)), fore.dot(pose.basis.y))))
		now.append((chest.inverse() * pose.basis).orthonormalized())
		if _last.has(figure):
			_turns.append((_last[figure] as Array)[now.size() - 1].get_rotation_quaternion().angle_to(now[-1].get_rotation_quaternion()))
		fists.append(pose * Vector3(0, SkaterFigure.Footing.FIST, 0) - stick.origin)
		_askew.append(pose.basis.z.angle_to(along))
		var thumb := skeleton.find_bone("thumb_2" + ("_L" if limb == foot._arm else "_R"))
		var first := skeleton.get_bone_global_pose(thumb)
		var ends: Vector3 = preload("res://match/hand_shapes.gd").THUMB_MODELLED[3] * Vector3(1.0 if limb == foot._arm else -1.0, 1, 1)
		var at := first * (skeleton.get_bone_global_rest(thumb).affine_inverse() * (skeleton.get_bone_global_rest(limb[2]) * ends)) - stick.origin
		if limb == foot._top_arm or foot.bow.w <= 0.0:
			_thumbs.append((at - along * at.dot(along)).length())
	_last[figure] = now
	_gaps.append((fists[0] - fists[1]).dot(along))
	_off.append((fists[0] - along * fists[0].dot(along)).length())
	_top_off.append((fists[1] - along * fists[1].dot(along)).length())
	_inside += int(foot._off_body(fists[1] + stick.origin, 0.0, along).length() > 0.02)
	var pierced := false
	var limbs := [["thigh_L", "shin_L", 0.13, 0.10], ["shin_L", "foot_L", 0.09, 0.05], ["thigh_R", "shin_R", 0.13, 0.10], ["shin_R", "foot_R", 0.09, 0.05]]
	var tip := stick * foot._blade[0]
	for i in 30:
		var place := stick.origin.lerp(tip, i / 31.0)
		pierced = pierced or foot._off_body(place, -0.04, along).length() > 0.0
		for part: Array in limbs:
			var from := skeleton.get_bone_global_pose(skeleton.find_bone(part[0])).origin
			var to := skeleton.get_bone_global_pose(skeleton.find_bone(part[1])).origin
			var at := clampf((place - from).dot(to - from) / from.distance_squared_to(to), 0.0, 1.0)
			pierced = pierced or place.distance_to(from.lerp(to, at)) < lerpf(part[2], part[3], at) - 0.02
	_pierced += int(pierced)
	for limb: PackedInt32Array in [foot._arm, foot._top_arm]:
		var elbow := skeleton.get_bone_global_pose(limb[1]).origin
		var wrist := skeleton.get_bone_global_pose(limb[2]).origin
		_ribs += int(foot._off_body(elbow, -0.05, Vector3.UP).length() > 0.0 or foot._off_body(elbow.lerp(wrist, 0.5), -0.05, Vector3.UP).length() > 0.0)
	_too_high += int(fists[1].y + stick.origin.y > skeleton.get_bone_global_pose(foot._top_arm[0]).origin.y)
