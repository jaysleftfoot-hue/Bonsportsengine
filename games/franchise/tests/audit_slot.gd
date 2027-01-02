extends SceneTree
## Where each delivery lets go, how fast the hand is, and what building them costs.
func _initialize() -> void:
	var w := World.make(Sport.BASEBALL, false, "", 78)
	var man: Man = w.user.men.filter(func(m: Man) -> bool: return m.place == "SP")[0]
	var words: Array = ["old"]
	if ClassDB.class_exists("x") or ResourceLoader.exists("res://core/pitch_style.gd"): words = Array((OS.get_cmdline_user_args()[0] as String).split(","))
	for i in words.size() if words[0] != "old" else 4:
		var a := BallActor.make(man, BallWatch.team_of(w.user, 0, false), "home", "pitcher"); root.add_child(a); a.dress()
		if words[0] == "old": a.style = i
		else: a.call("take_delivery", words[i])
		await process_frame
		var t0 := Time.get_ticks_usec()
		var at := a.lets_go("pitch"); var t1 := Time.get_ticks_usec()
		var high := a.figure.skeleton.global_transform * a.mover._at[a.mover._bone["hand_R" if not a.lefty else "hand_L"]]
		print("SLOT ", words[i] if words[0] != "old" else "old%d" % i, " lefty ", a.lefty, " size ", a.figure.scale.y, " ball ", at.snappedf(0.01), "  first use ms ", (t1 - t0) / 1000.0)
		a.free()
	quit()
