extends SceneTree
## Films every catch of a pass from the front in slow motion, and measures how the hands are round the ball when it arrives. It isn't a test.
## godot --fixed-fps 60 --write-movie <file.avi> --resolution 1280x720 --path . --script res://tests/film_catch.gd -- <from second> <seconds> [seed] [film]
## Without `film`, with --headless, it only measures.


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var film := args.has("film")
	var league := LeagueLoader.new().load_league(LeagueLoader.DEFAULT_PACK, 3)
	var fixture := Fixture.new()
	fixture.home = league.teams[3]
	fixture.away = league.teams[40]
	league.user_team = fixture.home
	for team: Team in [fixture.home, fixture.away]:
		team.set_order()
		team.rotation()
	var view := LiveView.new()
	view.league = league
	view.fixture = fixture
	view.game_seed = int(args[2]) if args.size() > 2 else 5
	root.add_child(view)
	view.set_process(false)
	while view.sim.time < float(args[0]):
		view.sim.step()
		if view.sim.time > float(args[0]) - 1.0:
			view._after = LiveFrame.take(view.sim)
			view._before = view._after
	view.set_process(true)
	while view._settles > 0 or view._cover:
		await process_frame
	var lens := Camera3D.new()
	lens.fov = 30.0
	root.add_child(lens)
	if film:
		lens.current = true
		view._hud.hide()
	var one: LiveFigure
	var after := 0.0
	var track: Array = []
	var from_side := Vector3.ZERO
	var angles: Array[float] = []
	var wides: Array[float] = []
	var outside := 0
	var count := 0
	var until := view.sim.time + float(args[1])
	while view.sim.time < until:
		await process_frame
		var kind: String = view.sim.flight.get("kind", "") if view.sim.holder == null else ""
		var man: LiveMan = view.sim.flight.get("to") if kind == "pass" else null
		if man and view.figures.get(man.player.id) != one:
			one = view.figures.get(man.player.id)
			after = 0.0
			track = []
			from_side = Vector3.ZERO
		if one == null or one.pose == null:
			Engine.time_scale = 1.0
			continue
		var caught := one.pose.has_ball
		if kind != "pass" and not caught or after > 0.45:
			one = null
			Engine.time_scale = 1.0 if not film else 6.0
			continue
		if film:
			Engine.time_scale = 0.35 if one.meets > 0.0 or caught else 1.0
		if caught:
			after += 1.0 / 60.0 * Engine.time_scale
		var hands := (one.body.palms[0] + one.body.palms[1]) * 0.5
		if not caught:
			track.append([one.body.palms[0], one.body.palms[1], one.ball_at, one.hand_at[0], one.hand_at[1], one.meets, one.body.elbows[0], one.body.elbows[1]])
		elif not track.is_empty():
			# The last picture before he had it.
			var last: Array = track[-1]
			track = []
			count += 1
			angles.append(rad_to_deg((last[0] - last[2]).angle_to(last[1] - last[2])))
			wides.append(last[0].distance_to(last[1]))
			# Seen along the way it came: beside both hands, or between them.
			var line: Vector3 = last[1] - last[0]
			var share: float = (last[2] - last[0]).dot(line) / maxf(line.length_squared(), 0.0001)
			outside += int(share < 0.0 or share > 1.0)
			if last[2].y > one.global_position.y + 1.75:
				print("HIGH elbows (out, up, front, degrees bent) ", last[6], last[7])
			print("%.1f #%d angle %.0f, hands %.2f m apart, ball %.2f and %.2f m from them, share %.2f | drawn hands late by %.2f and %.2f m, meant %.2f and %.2f from the ball, %.1f" % [view.sim.time, one.player.id, angles[-1], wides[-1], last[0].distance_to(last[2]), last[1].distance_to(last[2]), share, last[0].distance_to(last[3]), last[1].distance_to(last[4]), last[3].distance_to(last[2]), last[4].distance_to(last[2]), last[5]])
			var who: LiveMan = view.sim.holder
			if who:
				var turned: float = rad_to_deg(absf(angle_difference(atan2(who.face.x, who.face.y), one.hips + one.twist)))
				var off: Vector3 = last[2] - (one.global_position + Vector3(0, who.tall * 0.82, 0))
				print("   ball %.2f high (he is %.2f), %.2f of his arm from his shoulders, %.2f flat; chest %.0f degrees off" % [last[2].y, who.tall, off.length() / who.arm, Vector2(off.x, off.z).length(), turned])
		var chest := Vector3(sin(one.hips + one.twist), 0, cos(one.hips + one.twist))
		from_side = chest if from_side == Vector3.ZERO else from_side.slerp(chest, 0.06).normalized()
		var middle := one.global_position + Vector3(0, 1.45, 0)
		lens.look_at_from_position(middle + from_side.rotated(Vector3.UP, 0.55) * 3.4 + Vector3(0, 0.15, 0), middle)
	angles.sort()
	wides.sort()
	if count:
		print("%d catches | middle angle of the hands round the ball %.0f, a tenth is under %.0f | %.2f m apart | ball outside both hands %d%%" % [count, angles[count / 2], angles[count / 10], wides[count / 2], 100 * outside / count])
	quit()
