extends SceneTree
## Is the hand where the ball leaves, at the moment it leaves? And where do his eyes go in the delivery? -- word,word
func _initialize() -> void:
	var w := World.make(Sport.BASEBALL, false, "", 78)
	Look.make(Sport.BASEBALL, false, w.user)
	var men: Array = w.user.men.filter(func(m: Man) -> bool: return PitchStyle.pitches(m))
	print("START")
	var words := OS.get_cmdline_user_args()[0].split(",")
	for r in words.size():
		var stage := StancePage.Stage.new(); root.add_child(stage)
		stage.set_up(men[r % men.size()], w.user, false, true); stage.wears(words[r]); stage.set_process(false)
		await process_frame
		var a := stage._actor
		var aim := Vector3(0, 0.9, 16.0)
		var go := a.lets_go("pitch")
		var said := "MAN %s lefty %s" % [words[r], a.lefty]
		var fresh := true
		for k in 91:
			var t := -1.2 + k / 60.0
			a.show_at(stage._track, t, 1.0 / 60.0, aim, fresh); fresh = false
			var sk := a.figure.skeleton
			var hand := a.figure.global_transform.affine_inverse() * (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("hand_L" if a.lefty else "hand_R"))).origin
			if k % 6 == 0 or absf(t) < 0.04:
				var head := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("head"))
				var to := (aim - head.origin).normalized()
				said += "\n  t %.3f hand %s  off ball %.2f  eyes off target %d" % [t, hand.snappedf(0.01), hand.distance_to(go), roundi(rad_to_deg(head.basis.orthonormalized().z.angle_to(to)))]
		print(said, "\n  ball ", go.snappedf(0.01)); stage.queue_free()
	print("DONE"); quit()
