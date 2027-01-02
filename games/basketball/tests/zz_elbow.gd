extends SceneTree
func _init() -> void:
	_go.call_deferred()
func _go() -> void:
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1500, 900)
	var world := Node3D.new(); root.add_child(world)
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color(0.25, 0.28, 0.35)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color(0.55, 0.55, 0.6)
	world.add_child(env)
	var lamp := DirectionalLight3D.new(); lamp.rotation_degrees = Vector3(-50, 35, 0); world.add_child(lamp)
	var eye := Camera3D.new(); eye.projection = Camera3D.PROJECTION_ORTHOGONAL; eye.size = 1.45; world.add_child(eye); eye.position = Vector3(0, 0, 5); eye.current = true
	var bends: Array[float] = [3, 30, 60, 90, 120, 145]
	for row in 2:
		for col in bends.size():
			var player: Node3D = (load("res://assets/shared/body/player.glb") as PackedScene).instantiate()
			world.add_child(player)
			var bones: Skeleton3D = player.find_children("*", "Skeleton3D")[0]
			for part: MeshInstance3D in player.find_children("*", "MeshInstance3D"):
				part.visible = str(part.name) == "skin"
				if part.visible:
					if OS.get_cmdline_user_args().size() < 2:
						JointSkin.fix(part)
					var m := StandardMaterial3D.new(); m.albedo_color = Color(0.72, 0.50, 0.38); m.roughness = 0.6
					part.material_override = m
					for k in part.get_surface_override_material_count(): part.set_surface_override_material(k, m)
			var up := bones.find_bone("upper_arm_L"); var low := bones.find_bone("forearm_L")
			var a := bones.get_bone_global_rest(up).origin; var b := bones.get_bone_global_rest(low).origin; var c := bones.get_bone_global_rest(bones.find_bone("hand_L")).origin
			var hinge := (b - a).cross(c - b).normalized()
			var by := deg_to_rad(bends[col]) - (b - a).angle_to(c - b)
			for gone: String in ["thigh_L", "thigh_R", "upper_arm_R", "clavicle_R", "neck", "head"]:
				bones.set_bone_pose_scale(bones.find_bone(gone), Vector3.ONE * 0.001)
			var rest := bones.get_bone_global_rest(low)
			bones.set_bone_global_pose(low, Transform3D(Basis(hinge, by) * rest.basis, rest.origin))
			# The upper arm hangs down in the picture and the forearm folds to the right, or to the eye.
			var y := -(b - a).normalized()
			var folds := (hinge.cross(b - a)).normalized()
			var from := Basis(folds, y, folds.cross(y))
			var to := Basis.IDENTITY if row == 0 else Basis(Vector3.UP, PI * 0.5 + 0.3)
			var turn := to * from.inverse()
			player.transform = Transform3D(turn, Vector3(-1.05 + col * 0.40, 0.36 - row * 0.68, 0) - turn * b)
	await process_frame
	await process_frame
	await process_frame
	root.get_texture().get_image().save_jpg(OS.get_cmdline_user_args()[0], 0.92)
	quit()
