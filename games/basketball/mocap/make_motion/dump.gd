extends SceneTree
const B := ["hip","abdomen","chest","neck","head","rCollar","rShldr","rForeArm","rHand","lCollar","lShldr","lForeArm","lHand","rThigh","rShin","rFoot","lThigh","lShin","lFoot"]
func _init() -> void:
	# The second word after "--", such as cmu_2, reads the other folder.
	var dir := "res://mocap/%s/" % (OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else "cmu")
	var up := Basis(Vector3(1,0,0), Vector3(0,0,-1), Vector3(0,1,0))
	for n in DirAccess.get_files_at(dir):
		if not n.ends_with(".fbx"): continue
		var doc := FBXDocument.new()
		var st := FBXState.new()
		doc.append_from_file(ProjectSettings.globalize_path(dir + n), st)
		var r := doc.generate_scene(st, 60)
		root.add_child(r)
		var sk: Skeleton3D = r.find_children("*", "Skeleton3D", true, false)[0]
		var ap: AnimationPlayer = r.find_children("*", "AnimationPlayer", true, false)[0]
		var name: String = ap.get_animation_list()[0]
		var an := ap.get_animation(name)
		var rest := {}
		for b: String in B:
			rest[b] = sk.get_bone_global_rest(sk.find_bone(b))
		var frames := []
		for i in int(an.length * 60.0):
			for t in an.get_track_count():
				var bone := sk.find_bone(an.track_get_path(t).get_concatenated_subnames())
				if an.track_get_type(t) == Animation.TYPE_POSITION_3D: sk.set_bone_pose_position(bone, an.position_track_interpolate(t, i / 60.0))
				elif an.track_get_type(t) == Animation.TYPE_ROTATION_3D: sk.set_bone_pose_rotation(bone, an.rotation_track_interpolate(t, i / 60.0))
			var f := []
			var all: Array[Transform3D] = []
			for b in sk.get_bone_count():
				var own := Transform3D(Basis(sk.get_bone_pose_rotation(b)), sk.get_bone_pose_position(b))
				all.append(own if sk.get_bone_parent(b) < 0 else all[sk.get_bone_parent(b)] * own)
			for b: String in B:
				var t := all[sk.find_bone(b)]
				var p := up * t.origin
				var q := (up * (t.basis.orthonormalized() * (rest[b] as Transform3D).basis.orthonormalized().inverse()) * up.inverse()).get_rotation_quaternion()
				f.append([snappedf(p.x,1e-4),snappedf(p.y,1e-4),snappedf(p.z,1e-4),snappedf(q.x,1e-5),snappedf(q.y,1e-5),snappedf(q.z,1e-5),snappedf(q.w,1e-5)])
			frames.append(f)
		var rp := []
		for b: String in B:
			var p: Vector3 = up * (rest[b] as Transform3D).origin
			rp.append([p.x,p.y,p.z])
		var out := FileAccess.open(OS.get_cmdline_user_args()[0] + "/" + n.get_basename() + ".json", FileAccess.WRITE)
		out.store_string(JSON.stringify({"bones": B, "rest": rp, "frames": frames}))
		out.close()
		r.free()
	quit()
