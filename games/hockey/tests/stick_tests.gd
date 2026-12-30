extends "res://tests/test_base.gd"
## Sticks that break or fly off on slap shots, the players who play on without one, and the puck along the whole blade.
##   godot --headless --script res://tests/stick_tests.gd [-- games|rare|view]

var _league: League


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	_league = _new_league(1)
	var part := OS.get_cmdline_user_args()
	if part.is_empty() or part[0] == "games":
		_test_games()
		_test_same_again()
	if part.is_empty() or part[0] == "rare":
		_test_rare()
	if part.is_empty() or part[0] == "view":
		_test_halves()
		await _test_view()
	_finish()


func _game(number: int, often: float) -> LiveGame:
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	var count := _league.teams.size()
	var game := LiveGame.new(_league.teams[number * 2 % count], _league.teams[(number * 2 + 1) % count], _league.rules, rng)
	game.sticks.often = often
	return game


## With far more of them than in a real game.
func _test_games() -> void:
	var lost := 0
	var owned := 0
	var by_goalie := 0
	var shot_first := true
	var strays := 0
	var away := 0
	var at_bench := true
	var handed := 0
	var plays_on := 0
	var early := 0
	var clear := true
	var out := false
	var all_back := true
	var forehand := 0.0
	var steps := 0
	var spread := PackedInt32Array([0, 0, 0])
	for number in [3, 7]:
		var game := _game(number, 14.0)
		var was := {}
		var slaps := 0
		var phase := game.phase
		while not game.is_over():
			var bare_were := {}
			# Those who are on their way up with their own one, from where it lies.
			var picks_up := {}
			for man in game.men:
				if man.bare:
					bare_were[man] = true
					var own: DroppedSticks.Lost = game.sticks.dropped._lost.get(man)
					if own and own.lifts > 0.0 and man.pos.distance_to(own.piece.pos) < 1.2:
						picks_up[man] = true
			var dropped := int(game.stats.get("dropped", 0))
			slaps = int(game.stats.get("slaps", 0))
			game.step()
			for man in game.men:
				if man.leaving and man.shift < LiveGame.SHIFT - 1.0 and game.clock - man.new_stick_at < 12.0 and phase == LiveGame.Phase.PLAY and game.phase == LiveGame.Phase.PLAY and not game.pens.is_barred(man):
					early += 1
				if man.bare and not bare_were.has(man):
					lost += 1
					by_goalie += int(man.role == "G")
					# Or he was knocked over or off balance, and dropped it whole.
					var knocked := int(game.stats.get("dropped", 0)) > dropped and (man.down > 0.0 or man.stagger > 0.0)
					shot_first = shot_first and (int(game.stats.get("slaps", 0)) > slaps or knocked)
				elif bare_were.has(man) and not man.bare and phase == LiveGame.Phase.PLAY and game.phase == LiveGame.Phase.PLAY:
					at_bench = at_bench and (picks_up.has(man) or man.pos.distance_to(game.sticks.bench_place(man)) < 1.6)
					handed += 1
					plays_on += int(not man.leaving and man in game.sides[man.side].on)
				if man.bare:
					away += 1
					owned += int(man == game.owner)
			for piece in game.sticks.pieces:
				for end in piece.ends():
					out = out or not is_finite(end.x) or MatchDirector.inside_rink(end, 0.0).distance_to(end) > 0.35
			if phase != LiveGame.Phase.PLAY and game.phase == LiveGame.Phase.PLAY:
				clear = clear and game.sticks.pieces.is_empty()
				all_back = all_back and not game.men.any(func(man: LiveGame.Man) -> bool: return man.bare)
			phase = game.phase
			var owner := game.owner
			if owner and owner.role != "G" and phase == LiveGame.Phase.PLAY:
				steps += 1
				forehand = maxf(forehand, absf(owner.along))
				spread[0 if owner.along < -0.04 else (1 if owner.along < 0.04 else 2)] += 1
	print("lost %d, steps without one %d, along the blade heel/middle/toe %s" % [lost, away, spread])
	_check(lost > 5, "sticks are lost when slap shots go wrong or go very hard")
	_check(shot_first, "nobody loses one without taking a slap shot or being knocked over or off balance")
	_check(by_goalie == 0, "goalies keep theirs")
	_check(owned == 0, "nobody carries the puck without a stick")
	_check(at_bench, "during play a new one only comes from the bench, and his own from where it lies")
	_check(handed > 3 and plays_on >= handed * 0.8, "and with it he plays on, unless his shift is up (%d of %d)" % [plays_on, handed])
	_check(early == 0, "nobody is called off for a new stick before his shift is up")
	_check(clear and all_back, "at every faceoff the ice is clear and everybody has a stick")
	_check(not out, "what is left of a stick stays inside the boards")
	_check(forehand > 0.08 and forehand < 0.16, "the puck uses the blade out to its ends and not beyond")
	_check(mini(spread[0], spread[2]) > steps * 0.10, "heel and toe both get their share of the puck")


func _test_same_again() -> void:
	var results := []
	for i in 2:
		var game := _game(5, 14.0)
		for step in 24000:
			game.step()
		results.append([game.stats["goals"].duplicate(), game.stats["shots"].duplicate(), game.sticks._made, game.puck_at()])
	_check(results[0] == results[1], "the same game with the same dice loses the same sticks")


## In a real game it hardly ever happens: many slap shots, one after the other, by an ordinary player.
func _test_rare() -> void:
	var game := _game(2, 1.0)
	for i in 2000:
		game.step()
	var man: LiveGame.Man
	for other in game.men:
		if other.role != "G":
			man = other
	var count := func(speed: float, sits: float) -> Array:
		var gone := 0
		var kept := 0.0
		for i in 6000:
			man.bare = false
			var keeps := game.sticks.after_slap(game, man, Vector2.RIGHT, speed, sits)
			if man.bare:
				gone += 1
				kept += keeps
			game.sticks.pieces.clear()
			game.events.clear()
		return [gone / 6000.0, kept / maxf(gone, 1.0)]
	var usual: Array = count.call(36.0, 1.0)
	var hard: Array = count.call(44.0, 1.0)
	var bad: Array = count.call(36.0, 0.2)
	print("usual %.3f, howitzer %.3f, badly caught %.3f; speed kept %.2f and %.2f" % [usual[0], hard[0], bad[0], hard[1], bad[1]])
	_check(usual[0] < 0.08, "an ordinary slap shot rarely costs a stick")
	_check(hard[0] > usual[0] * 2.0 and hard[0] < 0.4, "a howitzer breaks more of them")
	_check(bad[0] > usual[0] * 2.0 and bad[0] < 0.6, "so does one that is caught badly")
	_check(hard[1] > 0.8 and bad[1] < 0.65, "a howitzer still goes in hard, a bad one dies")


func _test_halves() -> void:
	var figure := _figure()
	var size := func(part: String) -> AABB: return figure.stick_mesh(part, 0.9).custom_aabb
	var whole: AABB = size.call("whole")
	var shaft: AABB = size.call("shaft")
	var blade: AABB = size.call("blade")
	_check(absf(shaft.end.y - 0.9) < 0.09 and absf(shaft.position.y - whole.position.y) < 0.01, "the top half ends where it broke")
	_check(absf(blade.position.y - 0.9) < 0.09 and absf(blade.end.y - whole.end.y) < 0.01, "and the other half begins there")
	figure.show_stick(false)
	var hidden := figure.has_no_stick()
	var same: bool = size.call("whole").is_equal_approx(whole)
	figure.show_stick(true)
	_check(hidden and same and not figure.has_no_stick(), "his own stick goes away and comes back")
	figure.queue_free()


func _figure() -> SkaterFigure:
	var prints := JerseyPrints.new()
	root.add_child(prints)
	var figure := SkaterFigure.new()
	var team: Team = _league.teams[0]
	figure.setup(team, true, false, prints)
	for player: Player in team.roster:
		if not player.is_goalie():
			figure.become(player)
			break
	root.add_child(figure)
	return figure


## In the 3D view: arms like a person's, pieces on the ice, linesmen who clear them, and a replay that shows it all again.
func _test_view() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var view := LiveMatch3D.new()
	view.setup(_league.teams[6], _league.teams[7], _league.rules, rng, _league.sponsors)
	view.sim.live.sticks.often = 14.0
	root.add_child(view)
	view.set_process(false)
	await process_frame
	var bent := 0.0
	var grabs := 0.0
	var straight := 0.0
	var frames := 0
	var low := INF
	var taken := 0
	var lying := 0
	var recorded := false
	# Poses only count at the moment they are drawn.
	var limbs := {}
	for figure: SkaterFigure in view._figures.values():
		figure.skeleton().skeleton_updated.connect(func() -> void:
			limbs[figure] = [figure._footing._arm, figure._footing._top_arm].map(func(limb: PackedInt32Array) -> Array: return Array(limb).map(func(bone: int) -> Transform3D: return figure.skeleton().get_bone_global_pose(bone))))
	var until := Time.get_ticks_msec() + 60000
	while Time.get_ticks_msec() < until and not view.sim.live.is_over():
		# With enough seen of a stick on the ice, on to the whistle: play can go on for minutes.
		var seen := frames > 100 and lying > 1000 and recorded and view.sim.live.phase == LiveGame.Phase.PLAY
		if view.sim.live.sticks.pieces.is_empty() or seen:
			view.sim.step()
			view._crew.step(view.sim)
			continue
		var before := view.sim.live.sticks.pieces.size()
		view._process(1.0 / 30.0)
		await process_frame
		if view._replays.is_showing:
			# That is how it was then.
			view._replays.stop()
			continue
		if view.sim.live.phase == LiveGame.Phase.WAIT and view.sim.live.sticks.pieces.size() < before:
			taken += 1
		for one: LooseSticks.Drawn in view._loose._all.values():
			if one.node.visible and one.piece.lies() and one.left <= 0.0:
				lying += 1
				low = minf(low, (one.node.transform * one.node.mesh.custom_aabb).position.y)
		for skater in view.sim.skaters:
			var figure: SkaterFigure = view._figures[skater.player.id]
			# His arms take a moment to come down to his sides.
			if figure._footing.empty < 1.0 or figure._footing.hangs < 1.0 or skater.down > 0.0 or not view.sim.is_bare(skater) or not limbs.has(figure):
				continue
			frames += 1
			for poses: Array in limbs[figure]:
				var fore: Vector3 = poses[1].origin.direction_to(poses[2].origin)
				var wrist := rad_to_deg(fore.angle_to((poses[2].basis.y as Vector3)))
				if figure._footing.picks.share > 0.0:
					# He is closing his hand round his stick on the ice, which is as far as a wrist goes and no further.
					grabs = maxf(grabs, wrist)
				else:
					bent = maxf(bent, wrist)
				straight = maxf(straight, rad_to_deg((poses[0].origin.direction_to(poses[1].origin) as Vector3).angle_to(fore)))
		var kept := view._replays.recorder.frames
		if not recorded and kept.size() > 3 and not kept[-1].sticks.is_empty() and not kept[-1].bare.is_empty():
			recorded = true
			_test_replay(view, kept.slice(0))
	print("frames without a stick %d, wrist bent %.0f, elbow from %.0f, lying %d, lowest %.3f, cleared away %d" % [frames, bent, straight, lying, low, taken])
	_check(frames > 30, "players skate without a stick in the 3D view")
	_check(bent < 25.0, "with their hands in line with their forearms")
	_check(grabs < 75.0, "and no wrist past what a wrist does as one picks his own up (%.0f)" % grabs)
	_check(straight < 135.0, "and elbows bent no further than a person's")
	_check(lying > 10 and low > -0.03, "sticks lie on the ice and not in it")
	_check(taken > 0, "a linesman clears them away")
	_check(recorded, "replays have the loose sticks as well")
	view.queue_free()


func _test_replay(view: LiveMatch3D, frames: Array[ReplayRecorder.Frame]) -> void:
	var places := view._loose.places()
	var bare := view._figures.values().filter(func(figure: SkaterFigure) -> bool: return figure.has_no_stick())
	var clip := ReplayClip.new(frames)
	clip.hold(view)
	clip.show(view, clip.start(), null)
	var at_first := view._loose.places().size() == frames[0].sticks.size()
	clip.show(view, clip.end(), null)
	var figure: SkaterFigure = view._figures[frames[-1].bare[0]]
	var at_last := figure.has_no_stick() and view._loose.places().size() == frames[-1].sticks.size()
	clip.let_go(view)
	var after := view._figures.values().filter(func(each: SkaterFigure) -> bool: return each.has_no_stick())
	_check(at_first and at_last, "a replay takes sticks away and gives them back when it happened")
	_check(after == bare and view._loose.places() == places, "and leaves everything the way it was")
