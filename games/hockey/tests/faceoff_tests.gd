extends "res://tests/test_base.gd"
## Faceoffs in the live 3D engine: the stance and the draw are shown, no two go the same way, and none of it changes a game.
## Godot --headless --path . --script res://tests/faceoff_tests.gd


func _initialize() -> void:
	var league := _new_league(1)
	_test_clip()
	_test_variety()
	_test_game(league)
	_test_cost(league)
	_finish()


func _steps(clip: Animation) -> int:
	var steps := 0
	for track in clip.get_track_count():
		if clip.track_get_type(track) != Animation.TYPE_ROTATION_3D:
			continue
		for key in clip.track_get_key_count(track) - 1:
			if (clip.track_get_key_value(track, key) as Quaternion).angle_to(clip.track_get_key_value(track, key + 1)) > 1.5:
				steps += 1
	return steps


func _skeleton() -> Skeleton3D:
	var scene: Node = (load("res://assets/hockey/pro/players/skater.glb") as PackedScene).instantiate()
	root.add_child(scene)
	return scene.find_children("*", "Skeleton3D", true, false)[0]


func _test_clip() -> void:
	var scene: Node = (load("res://assets/hockey/pro/players/skater.glb") as PackedScene).instantiate()
	var player: AnimationPlayer = scene.find_children("*", "AnimationPlayer", true, false)[0]
	var clip: Animation = player.get_animation("draw").duplicate(true)
	var before := _steps(clip)
	var pelvis := clip.find_track(NodePath("Skeleton/Skeleton3D:pelvis"), Animation.TYPE_ROTATION_3D)
	var first: Quaternion = clip.track_get_key_value(pelvis, 0)
	FaceoffMotion.mend(clip)
	_check(_steps(clip) == 0, "no arm rolls over between two keys of the draw animation after mending (%d before, %d after)" % [before, _steps(clip)])
	_check(pelvis >= 0 and first.is_equal_approx(clip.track_get_key_value(pelvis, 0)), "mending leaves the keys that were right as they were")
	scene.free()


func _test_variety() -> void:
	var skeleton := _skeleton()
	var motion := FaceoffMotion.new(skeleton, SkaterFigure.Footing.new(skeleton, false))
	var seen := {}
	var ways := {}
	for salt in 60:
		motion._id = 17
		motion._salt = hash([5, salt])
		for wins: bool in [true, false]:
			var way := motion._way_for(wins, Vector2(0.3, 1.0).normalized(), 9.0)
			ways[[wins, way]] = true
			var table := motion._mix(FaceoffMotion.WINS if wins else FaceoffMotion.LOSES, way)
			seen[str(wins, table, motion._own("coil"), motion._own("taps"), motion._own("low"))] = true
	_check(seen.size() == 120, "60 faceoffs of one centre, won and lost, are 120 different motions (%d)" % seen.size())
	_check(ways.size() >= 5, "he wins and loses them in several ways (%d)" % ways.size())
	var same := 0
	for salt in 30:
		if FaceoffMotion.chance(17, salt, "way") == FaceoffMotion.chance(23, salt, "way"):
			same += 1
	_check(same < 3, "two centres at the same faceoff don't do the same (%d of 30 alike)" % same)
	var habit := 0.0
	for salt in 200:
		motion._salt = salt
		habit += motion._own("low") / 200.0
	_check(absf(habit - (FaceoffMotion.chance(17, 0, "low") + 0.5) / 2.0) < 0.06, "half of it is his own habit, the same at every faceoff (%.2f)" % habit)
	skeleton.get_parent().free()


func _test_game(league: League) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var game := LiveDirector.create(league.teams[3], league.teams[4], league.rules, rng)
	var moods := {}
	var salts := {}
	var touched := false
	var drops := 0
	var was_waiting := false
	while drops < 6 and not game.is_finished():
		var state := game.live._rng.state
		var draw := game.last_draw()
		game.from_faceoff(0.0)
		touched = touched or state != game.live._rng.state
		var waits := game.live.phase == LiveGame.Phase.WAIT
		if waits:
			salts[draw[2]] = true
			for skater in game.skaters:
				if skater.mood != "":
					moods[[skater.role == "C", skater.mood]] = true
		if was_waiting and not waits:
			drops += 1
		was_waiting = waits
		game.step()
	_check(not touched, "asking about the faceoff never rolls the game's dice")
	_check(salts.size() >= 6, "every faceoff has a number of its own (%d in 6 faceoffs)" % salts.size())
	_check(moods.has([true, "draw"]), "centres go down over the dot")
	_check(moods.has([false, "lined_up"]), "wingers lean in")
	_check(not moods.has([false, "draw"]), "only centres take the draw")


func _test_cost(league: League) -> void:
	var skeleton := _skeleton()
	var motion := FaceoffMotion.new(skeleton, SkaterFigure.Footing.new(skeleton, false))
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var game := LiveDirector.create(league.teams[3], league.teams[4], league.rules, rng)
	var men := game.skaters.filter(func(skater: MatchDirector.Skater) -> bool: return skater.role != "G")
	var start := Time.get_ticks_usec()
	for frame in 2000:
		for skater: MatchDirector.Skater in men:
			motion.advance(skater, -2.0 + frame * 0.0015, [0, Vector2(2, 8), 77], 1.0 / 60.0)
	var each := (Time.get_ticks_usec() - start) / 2000.0 / 1000.0
	_check(each < 0.25, "working out the motion of all ten skaters takes %.3f ms a frame" % each)
	skeleton.get_parent().free()
