extends SceneTree
# The gloved hand of several men, in the space of the glove: points of the skin in millimetres.
func _initialize() -> void:
	seed(5)
	var w := World.make(Sport.BASEBALL, false)
	Look.make(Sport.BASEBALL, false, w.user)
	var game: Dictionary = w.next_game(w.user)
	var watch := BallWatch.make(w, game)
	watch.pace = 0; root.add_child(watch); watch._rng.seed = 5
	while not watch.ready_to_show: await process_frame
	watch.set_process(false)
	while true:
		if watch._task >= 0: watch._collect()
		watch._made.clear(); watch._asked = false; watch._ask()
		if watch._task >= 0: WorkerThreadPool.wait_for_task_completion(watch._task); watch._task = -1
		var made: Dictionary = watch._worked_out
		var rows: Array = made["plans"].filter(func(r: Dictionary) -> bool: return not r.has("small") and not r.has("wild"))
		if rows.is_empty(): continue
		watch._begin({"plan": rows[0]["plan"], "step": made["step"], "count": [0, 0], "to": 1.0, "from": 0.3, "shots": [[-INF, "high"]], "rate": 1.0})
		for i in 30: watch._clock += 1.0 / 60; watch._show(1.0 / 60)
		break
	await process_frame
	var out := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	var men := 0
	for id in watch._actors:
		var a: BallActor = watch._actors[id]
		if a.mover.glove_piece == null or not a.mover.glove_piece.visible: continue
		var arms: MeshInstance3D = a.figure._parts["arms"]
		var all := arms.mesh.surface_get_arrays(0)
		var rest: PackedVector3Array = all[Mesh.ARRAY_VERTEX]
		var bi: PackedInt32Array = all[Mesh.ARRAY_BONES]; var bw: PackedFloat32Array = all[Mesh.ARRAY_WEIGHTS]
		var each := bi.size() / rest.size(); var sk := a.figure.skeleton; var binds := []
		for b in arms.skin.get_bind_count():
			var bone := arms.skin.get_bind_bone(b)
			if bone < 0: bone = sk.find_bone(arms.skin.get_bind_name(b))
			binds.append(sk.get_bone_global_pose(bone) * arms.skin.get_bind_pose(b))
		var p := PackedVector3Array()
		for v in rest.size():
			var q := Vector3.ZERO
			for k in each: q += (binds[bi[v * each + k]] * rest[v]) * bw[v * each + k]
			p.append(q)
		var inv: Transform3D = a.mover.glove_piece.global_transform.affine_inverse() * arms.global_transform
		var near := PackedVector3Array(); var map := {}
		var bones := {}
		for name in ["hand", "index_01", "index_02", "index_03", "middle_01", "middle_03", "ring_01", "ring_03", "pinky_01", "pinky_03", "thumb_01", "thumb_02", "thumb_03"]:
			var b := a.figure.skeleton.find_bone(name + "_" + a.mover.glove_side)
			if b < 0: b = a.figure.skeleton.find_bone(name.replace("_0", "_" + "0") + "_" + a.mover.glove_side.to_lower())
			if b >= 0: bones[name] = str((a.mover.glove_piece.global_transform.affine_inverse() * a.figure.skeleton.global_transform * a.figure.skeleton.get_bone_global_pose(b).origin * 1000).round())
		for i in p.size():
			var q := inv * p[i] * 1000.0
			if q.length() < 260 and q.y > -70: near.append(q)
		men += 1
		print(a.figure._role, " side ", a.mover.glove_side, " ", near.size(), " scale ", a.mover.glove_piece.global_transform.basis.get_scale(), " ", bones)
		out.store_line(JSON.stringify({"side": a.mover.glove_side, "role": a.figure._role, "p": Array(near).map(func(v): return [snappedf(v.x,.1), snappedf(v.y,.1), snappedf(v.z,.1)])}))
		if men == 1:
			var names := []
			for b in a.figure.skeleton.get_bone_count(): names.append(a.figure.skeleton.get_bone_name(b))
			print(names)
		if men >= 10: break
	quit()
