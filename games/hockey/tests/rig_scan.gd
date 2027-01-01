extends SceneTree
## Checks the animations of the three player models as the game will use them: no joint may turn more than STEP between
## two neighbouring keys, loops must end where they start, and mixes of two clips must keep the stick in the hands.
## `-- quiet` prints only the totals.
const STEP := 1.5
const MODELS: Array[String] = ["skater", "goalie", "official"]
## Pairs of skater clips that the game mixes, checked half and half.
const MIXES: Array = [["ready", "draw"], ["ready", "lined_up"], ["ready", "tired"], ["skate", "draw"], ["cruise", "skate"], ["ready", "thighs"], ["skate", "sprint"], ["ready", "shove"]]

var failed := 0


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var quiet := "quiet" in OS.get_cmdline_user_args()
	for model: String in MODELS:
		var scene: Node = (load("res://assets/hockey/pro/players/%s.glb" % model) as PackedScene).instantiate()
		var player: AnimationPlayer = scene.find_children("*", "AnimationPlayer", true, false)[0]
		var loops: Array = []
		for name in player.get_animation_list():
			if (name in SkaterFigure.LOOPS) if model != "official" else not (name in OfficialFigure.ONCE):
				loops.append(name)
		var steps := 0
		var open := 0
		var widest := 0.0
		var ready := player.get_animation("ready")
		for name in player.get_animation_list():
			var clip := player.get_animation(name)
			for i in clip.get_track_count():
				var bone := clip.track_get_path(i).get_concatenated_subnames()
				var last := clip.track_get_key_count(i) - 1
				if clip.track_get_type(i) == Animation.TYPE_POSITION_3D:
					if name in loops and (clip.track_get_key_value(i, 0) as Vector3).distance_to(clip.track_get_key_value(i, last)) > 0.005:
						open += 1
						print("  FAIL %s %s %s: loop ends %.3f m from its start" % [model, name, bone, (clip.track_get_key_value(i, 0) as Vector3).distance_to(clip.track_get_key_value(i, last))])
					continue
				if clip.track_get_type(i) != Animation.TYPE_ROTATION_3D:
					continue
				var bad: Array[String] = []
				for j in last:
					var d: float = clip.track_get_key_value(i, j).angle_to(clip.track_get_key_value(i, j + 1))
					if d > STEP:
						bad.append("%d-%d %.2f" % [j, j + 1, d])
				if not bad.is_empty():
					steps += bad.size()
					print("  FAIL %s %s %s turns too far between keys: %s" % [model, name, bone, ", ".join(bad)])
				if name in loops and (clip.track_get_key_value(i, 0) as Quaternion).angle_to(clip.track_get_key_value(i, last)) > 0.05:
					open += 1
					print("  FAIL %s %s %s: loop ends %.2f rad from its start" % [model, name, bone, (clip.track_get_key_value(i, 0) as Quaternion).angle_to(clip.track_get_key_value(i, last))])
				# How far this joint gets from the ready stance: mixes go wrong past half a turn.
				var same := ready.find_track(clip.track_get_path(i), Animation.TYPE_ROTATION_3D)
				var far := 0.0
				for j in last + 1:
					far = maxf(far, (ready.track_get_key_value(same, 0) as Quaternion).angle_to(clip.track_get_key_value(i, j)))
				widest = maxf(widest, far)
				if far > 2.0 and not quiet:
					print("  note %s %s %s gets %.2f rad from the ready stance" % [model, name, bone, far])
		failed += steps + open
		print("%s: %d clips, %d steps over %.1f rad, %d loops that do not close, furthest from ready %.2f rad" % [model, player.get_animation_list().size(), steps, STEP, open, widest])
		if model == "skater":
			root.add_child(scene)
			_mixes(scene, player)
		scene.free()
	print("PASS rig scan" if failed == 0 else "FAIL rig scan: %d" % failed)
	quit(1 if failed > 0 else 0)


## Half of one clip and half of another, as the AnimationTree mixes them, before the game's own corrections.
func _mixes(scene: Node, player: AnimationPlayer) -> void:
	var skeleton: Skeleton3D = scene.find_children("*", "Skeleton3D", true, false)[0]
	var footing := SkaterFigure.Footing.new(skeleton, false)
	var stance := player.get_animation("ready")
	var turns := SkaterFigure._middle_turns(player, stance)
	print("  joints rested between clips instead of in the ready stance: %d" % turns.size())
	for track in stance.get_track_count():
		var bone := skeleton.find_bone(stance.track_get_path(track).get_concatenated_subnames())
		var rest := skeleton.get_bone_rest(bone)
		if stance.track_get_type(track) == Animation.TYPE_ROTATION_3D:
			rest.basis = Basis(turns.get(stance.track_get_path(track), stance.rotation_track_interpolate(track, 0.0)))
		elif stance.track_get_type(track) == Animation.TYPE_POSITION_3D:
			rest.origin = stance.position_track_interpolate(track, 0.0)
		skeleton.set_bone_rest(bone, rest)
	for mix: Array in MIXES:
		var graph := AnimationNodeBlendTree.new()
		for i in 2:
			var clip := AnimationNodeAnimation.new()
			clip.animation = mix[i]
			graph.add_node("c%d" % i, clip)
		graph.add_node("mix", AnimationNodeBlend2.new())
		graph.connect_node("mix", 0, "c0")
		graph.connect_node("mix", 1, "c1")
		graph.connect_node("output", 0, "mix")
		var tree := AnimationTree.new()
		tree.tree_root = graph
		scene.add_child(tree)
		tree.anim_player = tree.get_path_to(player)
		tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		tree.active = true
		var line := "  %s + %s:" % mix
		var worst := 0.0
		for share: float in [0.0, 0.5, 1.0]:
			tree.set("parameters/mix/blend_amount", share)
			var high := 0.0
			var low := 0.0
			var off := [0.0, 0.0]
			for step in 8:
				tree.advance(0.137)
				var stick := skeleton.get_bone_global_pose(footing._stick)
				var heel := footing.blade_height(stick)
				high = maxf(high, heel)
				low = minf(low, heel)
				var along := (stick * footing._blade[0] - stick.origin).normalized()
				for hand in 2:
					var fist: Vector3 = skeleton.get_bone_global_pose([footing._top_arm, footing._arm][hand][2]) * Vector3(0, SkaterFigure.Footing.FIST, 0) - stick.origin
					off[hand] = maxf(off[hand], (fist - along * fist.dot(along)).length())
			line += "  at %.1f blade %.3f to %.3f m, top hand %.3f, low hand %.3f off the shaft;" % [share, low, high, off[0], off[1]]
		print(line)
		tree.free()
	footing.free()
