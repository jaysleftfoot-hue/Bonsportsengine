extends "res://tests/test_base.gd"
## Checks the referees and linesmen: that they change nothing about a game, skate like people do, are where they belong and
## stay out of the way. Run from the project folder with:
##   godot --headless --path . --script res://tests/official_tests.gd
## That runs every part: "same", "skating", "view" and "signals". Name one after a -- to run only that, for example two at the same time.

const GAMES := 6


func _initialize() -> void:
	var wanted := OS.get_cmdline_user_args()
	var league := _new_league(2)
	if wanted.is_empty() or "same" in wanted:
		_test_same(league)
	if wanted.is_empty() or "skating" in wanted:
		_test_skating(league)
	if wanted.is_empty() or "view" in wanted:
		await _test_view(league)
	if wanted.is_empty() or "signals" in wanted:
		await _test_signals()
	_finish()


## A signal of its own for every foul, and hands that can make it.
func _test_signals() -> void:
	var prints := JerseyPrints.new()
	root.add_child(prints)
	var figure := OfficialFigure.new()
	figure.dress(true, 0, "signals", prints)
	root.add_child(figure)
	await process_frame
	var animations: AnimationPlayer = figure.find_children("*", "AnimationPlayer", true, false)[0]
	var skeleton: Skeleton3D = figure.find_children("*", "Skeleton3D", true, false)[0]
	var wrong: Array[String] = []
	var used: Array[String] = []
	for foul: String in LivePenalties.PLAIN:
		var clip := str(Officials.FOULS.get(foul, "?"))
		if clip == "" and foul == "too many men on the ice":
			continue
		if not animations.has_animation(clip) or clip in used:
			wrong.append(foul)
		used.append(clip)
	_check(wrong.is_empty(), "every foul has a signal of its own %s" % ", ".join(wrong))
	var fingers := 0
	for finger: String in ["thumb", "index", "middle", "ring", "little"]:
		for i in 3:
			for side: String in ["L", "R"]:
				fingers += 1 if skeleton.find_bone("%s_%d_%s" % [finger, i + 1, side]) >= 0 else 0
	_check(fingers == 30, "every finger has its three bones (%d of 30)" % fingers)
	# How far the tip of the middle finger is from the wrist: near it in a fist.
	var reach := {}
	for mood: String in ["roughing", "delay"]:
		for i in 45:
			figure._show_mood(mood, 1.0 / 30.0)
			figure._tree.advance(1.0 / 30.0)
			skeleton.advance(1.0 / 30.0)
		reach[mood] = skeleton.get_bone_global_pose(skeleton.find_bone("middle_3_R")).origin.distance_to(skeleton.get_bone_global_pose(skeleton.find_bone("hand_R")).origin)
	_check(reach["roughing"] < 0.10 and reach["delay"] > 0.135, "a fist is closed and an open hand is open (%.1f and %.1f cm)" % [reach["roughing"] * 100.0, reach["delay"] * 100.0])
	for i in 45:
		figure._show_mood("arm_up", 1.0 / 30.0)
		figure._tree.advance(1.0 / 30.0)
		skeleton.advance(1.0 / 30.0)
	var arm: Array = ["upper_arm_R", "forearm_R", "hand_R"].map(func(bone: String) -> Vector3: return skeleton.get_bone_global_pose(skeleton.find_bone(bone)).origin)
	var bent := rad_to_deg((arm[1] - arm[0]).angle_to(arm[2] - arm[1]))
	_check(bent < 25.0 and arm[2].y > arm[0].y + 0.5, "an arm that is up is straight up (%.0f degrees at the elbow)" % bent)
	figure.queue_free()
	prints.queue_free()
	await process_frame


## The match on screen: at every speed, hidden, and showing recorded steps.
func _test_view(league: League) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 301
	var view := LiveMatch3D.new()
	view.setup(league.teams[0], league.teams[5], league.rules, rng, league.sponsors)
	root.add_child(view)
	await process_frame
	var crew := view._crew
	var are_together := true
	for speed in LiveMatch3D.SPEEDS:
		view._speed = speed
		for i in 40:
			view._process(0.05)
			for k in 4:
				var spot := crew.officials.crew[k].seen(view._time)
				are_together = are_together and Vector2(crew.figures[k].position.x, crew.figures[k].position.z).distance_to(spot) < 0.05
	_check(are_together, "the figures are where the officials are at every speed, up to %dx" % LiveMatch3D.SPEEDS[-1])

	var man := crew.figures[0]
	var person := man._person(0, "hands")
	var are_alike := true
	for tone in PlayerLooks.TONES.size():
		person.looks["skin"] = tone + 1
		man._wear(person)
		are_alike = are_alike and man._hands.albedo_color.is_equal_approx(PlayerLooks.TONES[tone])
	_check(are_alike, "their hands are as dark as their faces, for every skin tone")

	var kept := crew.record()
	var then := crew.figures.map(func(figure: OfficialFigure) -> Vector3: return figure.position)
	var ahead := view._time
	for i in 60:
		view._process(0.05)
	var now := crew.record()
	crew.show_recorded(kept, view.sim, ahead, 0.0, 1.0)
	var is_back := crew.figures.map(func(figure: OfficialFigure) -> Vector3: return figure.position) == then
	crew.officials.restore(now)
	_check(is_back and crew.record() == now and kept != now, "a recorded step can be shown again, and the match goes on afterwards")

	crew.hide()
	view._process(0.05)
	_check(crew.along_with(view._figures).size() == view._figures.size(), "they can be hidden")
	crew.show()
	_check(crew.along_with(view._figures).size() == view._figures.size() + 4, "and the close-up cameras look round them when they aren't")
	view.queue_free()
	await process_frame


## A whole game, with and without officials.
func _test_same(league: League) -> void:
	var traces: Array = [0, 0]
	var work := WorkerThreadPool.add_group_task(func(i: int) -> void:
		traces[i] = _follow(league.teams[0], league.teams[5], league.rules, 300, i == 1, 9)["trace"], 2)
	WorkerThreadPool.wait_for_group_task_completion(work)
	_check(traces[0] != 0 and traces[0] == traces[1], "a game goes exactly the same way without officials")


## The first period of a few games.
func _test_skating(league: League) -> void:
	var all: Array = []
	all.resize(GAMES)
	var work := WorkerThreadPool.add_group_task(func(i: int) -> void:
		all[i] = _follow(league.teams[i], league.teams[i + 5], league.rules, i + 300, true, 1), GAMES, 4)
	WorkerThreadPool.wait_for_group_task_completion(work)
	var sum := {}
	for seen: Dictionary in all:
		for key: String in seen:
			if key == "signals":
				var signals: Dictionary = sum.get_or_add("signals", {})
				for mood: String in seen["signals"]:
					signals[mood] = int(signals.get(mood, 0)) + int(seen["signals"][mood])
			elif key.begins_with("most"):
				sum[key] = maxf(sum.get(key, 0.0), seen[key])
			elif key != "trace":
				sum[key] = sum.get(key, 0) + seen[key]
	var share := func(part: String, whole: String) -> float: return 100.0 * sum[part] / maxf(sum[whole], 1.0)

	_check(sum["snaps"] == 0 and sum["most_speed"] < 9.5, "nobody jumps from one place to another (top speed %.1f m/s)" % sum["most_speed"])
	_check(sum["most_push"] < 14.0, "or changes speed faster than skates allow (%.1f m/s² at most)" % sum["most_push"])
	_check(sum["most_spin"] < 9.0, "or spins round in an instant (%.1f radians a second at most)" % sum["most_spin"])
	# Turning from forwards to backwards and hockey stops do that for a moment. Players do it about 10% of the time.
	_check(share.call("sideways", "skating") < 4.0, "skates point the way they go (sideways %.2f%% of the time)" % share.call("sideways", "skating"))
	_check(share.call("deep", "in_zone") > 85.0, "a referee is deep in the end where the puck is %.0f%% of the time" % share.call("deep", "in_zone"))
	_check(share.call("trailing", "in_zone") > 90.0, "and the other one stays out of that end %.0f%% of the time" % share.call("trailing", "in_zone"))
	_check(share.call("on_line", "in_zone") > 85.0, "a linesman is on the blue line %.0f%% of the time" % share.call("on_line", "in_zone"))
	_check(share.call("bumps", "steps") < 0.5, "players and officials don't run into each other (%.2f%% of the time)" % share.call("bumps", "steps"))
	_check(share.call("puck_close", "steps") < 1.0, "and they're clear of the puck (%.2f%% of the time within a metre)" % share.call("puck_close", "steps"))
	_check(sum["not_ready"] == 0 and sum["drops"] > 80, "a linesman is bent over the dot for every puck drop (%d of %d missed)" % [sum["not_ready"], sum["drops"]])
	var missing: Array[String] = []
	for mood: String in ["blow", "call", "arm_up", "point", "point_net", "over_dot", "hips", "wash_out"]:
		if not sum["signals"].has(mood):
			missing.append(mood)
	_check(missing.is_empty(), "they whistle and signal goals, penalties, offsides and icings %s" % ", ".join(missing))
	print("      signals: ", sum["signals"])
	print("      %.1f microseconds a step for all four" % (float(sum["took"]) / sum["steps"]))


func _follow(home: Team, away: Team, rules: Dictionary, game_seed: int, has_officials: bool, periods: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = game_seed
	var sim := LiveDirector.create(home, away, rules, rng)
	var officials := LiveOfficials.new()
	var seen := {"trace": 0, "steps": 0, "snaps": 0, "most_speed": 0.0, "most_push": 0.0, "most_spin": 0.0, "skating": 0, "sideways": 0, "in_zone": 0, "deep": 0, "trailing": 0, "on_line": 0,
		"bumps": 0, "puck_close": 0, "drops": 0, "not_ready": 0, "signals": {}, "took": 0}
	if has_officials:
		officials.place(sim)
	var deep_since := 0
	while not sim.is_finished() and sim.period <= periods:
		var was := sim.phase
		var period := sim.period
		var ready := officials.dropper != null and officials.dropper.mood == "over_dot"
		var moods: Array = officials.crew.map(func(official: Officials.Official) -> String: return official.mood)
		sim.step()
		var places := sim.puck
		for skater in sim.skaters:
			places += skater.pos * float(skater.player.id % 97) + skater.facing
		seen["trace"] = hash([seen["trace"], places])
		if not has_officials:
			continue
		var facings: Array = officials.crew.map(func(official: Officials.Official) -> Vector2: return official.facing)
		var start := Time.get_ticks_usec()
		officials.step(sim)
		seen["took"] += Time.get_ticks_usec() - start
		seen["steps"] += 1
		if was == MatchDirector.Phase.LINE_UP and sim.phase == MatchDirector.Phase.PLAY:
			seen["drops"] += 1
			seen["not_ready"] += 0 if ready else 1
		if period != sim.period:
			continue
		for i in 4:
			var official := officials.crew[i]
			if official.mood != "" and official.mood != moods[i]:
				seen["signals"][official.mood] = int(seen["signals"].get(official.mood, 0)) + 1
			var speed := official.vel.length()
			seen["most_speed"] = maxf(seen["most_speed"], speed)
			seen["snaps"] += 1 if official.pos.distance_to(official.was) > 10.0 * MatchDirector.STEP else 0
			seen["most_push"] = maxf(seen["most_push"], official.vel.distance_to(official.was_vel) / MatchDirector.STEP)
			seen["most_spin"] = maxf(seen["most_spin"], absf(official.facing.angle_to(facings[i])) / MatchDirector.STEP)
			if speed > 1.5:
				seen["skating"] += 1
				seen["sideways"] += 1 if absf(official.vel.dot(official.facing)) < 0.5 * speed else 0
			if sim.phase != MatchDirector.Phase.PLAY:
				continue
			seen["puck_close"] += 1 if official.pos.distance_to(sim.puck) < 1.0 and sim.puck_height < 1.9 else 0
			for skater in sim.skaters:
				if skater.pos.distance_to(official.pos) < 0.7:
					seen["bumps"] += 1
					break
		var end := signf(sim.puck.x)
		deep_since = deep_since + 1 if sim.phase == MatchDirector.Phase.PLAY and absf(sim.puck.x) > 13.0 else 0
		if deep_since * MatchDirector.STEP > 1.5:
			seen["in_zone"] += 1
			var refs: Array = officials.crew.slice(0, 2).map(func(official: Officials.Official) -> float: return official.pos.x * end)
			seen["deep"] += 1 if maxf(refs[0], refs[1]) > 19.0 else 0
			seen["trailing"] += 1 if minf(refs[0], refs[1]) < 10.0 else 0
			seen["on_line"] += 1 if officials.crew.slice(2).any(func(official: Officials.Official) -> bool: return absf(official.pos.x * end - MatchDirector.BLUE_LINE) < 3.2) else 0
	return seen
