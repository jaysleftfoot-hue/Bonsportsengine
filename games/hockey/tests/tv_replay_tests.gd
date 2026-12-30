extends "res://tests/test_base.gd"
## Checks the TV replays of a live game and how a game comes on screen. Run from the project folder with:
##   godot --headless --path . --script res://tests/tv_replay_tests.gd -- start (or goals, penalties, fast)

const FRAME := 1.0 / 30.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var part := OS.get_cmdline_user_args()
	if part.is_empty() or "start" in part:
		await _test_start()
	if part.is_empty() or "goals" in part:
		await _test_goal(1)
	if part.is_empty() or "penalties" in part:
		await _test_penalty()
	if part.is_empty() or "fast" in part:
		await _test_goal(16)
	_finish()


func _view(choice := "all") -> LiveMatch3D:
	var league := _league_of(4, 5, {"games_per_team": 6})
	var view := LiveMatch3D.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	Replays.set_choice(choice)
	view.setup(league.teams[0], league.teams[1], league.rules, rng)
	root.add_child(view)
	# The frames are made by hand, so that every computer sees the same ones.
	view.set_process(false)
	return view


## One picture of the match, with everything in it.
func _frame(view: LiveMatch3D) -> void:
	view._process(FRAME)
	for figure: SkaterFigure in view._crew.along_with(view._figures).values():
		figure._skeleton.advance(FRAME)
	await process_frame


## How far a hand is out to the side of the shoulder it belongs to, at most, from 0 to 1 for an arm held straight out.
func _arms_out(figure: SkaterFigure) -> float:
	var skeleton := figure._skeleton
	var least := 1.0
	for side: String in ["L", "R"]:
		var arm := skeleton.get_bone_global_pose(skeleton.find_bone("hand_" + side)).origin - skeleton.get_bone_global_pose(skeleton.find_bone("upper_arm_" + side)).origin
		least = minf(least, absf(arm.x) / maxf(arm.length(), 0.01))
	return least


func _test_start() -> void:
	var view := _view()
	_check(view._cover != null and view._cover.color.a == 1.0, "the picture is black while they take their places")
	var frames := 0
	while view._cover and view._cover.color.a == 1.0 and frames < 60:
		await _frame(view)
		frames += 1
	_check(frames < 25, "it comes up after %d pictures" % frames)
	_check(view.sim.time_to_faceoff() > 1.8, "and nothing of the game has gone by, %.1f s to go" % view.sim.time_to_faceoff())
	var wide: Array[String] = []
	for figure: SkaterFigure in view._crew.along_with(view._figures).values():
		if figure.visible and not figure.is_goalie() and _arms_out(figure) > 0.8:
			wide.append("%s %.2f" % ["on the bench" if figure.is_resting() else "on the ice", _arms_out(figure)])
	_check(wide.is_empty(), "nobody stands with his arms out %s" % [wide.slice(0, 5)])
	var turned: Array[String] = []
	var ready := 0
	for skater in view.sim.skaters:
		var figure: SkaterFigure = view._figures[skater.player.id]
		var faces := Vector2(-sin(figure.rotation.y), -cos(figure.rotation.y))
		if faces.dot(skater.facing) < 0.8:
			turned.append(skater.role)
		if skater.role == "C" and skater.mood == "draw" and figure._mood == "draw" and figure._mood_share > 0.9:
			ready += 1
		elif skater.role in ["LW", "RW"] and figure._mood == "lined_up" and figure._mood_share > 0.9:
			ready += 1
	_check(turned.is_empty(), "everybody faces the way he plays %s" % [turned])
	_check(ready == 6, "%d of 6 forwards are down for the faceoff" % ready)
	view.queue_free()
	await process_frame


## Somebody shoots, and it goes in.
func _score(view: LiveMatch3D) -> void:
	var live := view.sim.live
	for man in live.sides[0].on:
		if man.role != "C":
			continue
		live._last = man
		live._shot = {"by": man, "settled": false, "from": man.pos, "time": live.clock}
	live.puck.launch(Vector3(live.dir(0) * 27.0, 0.3, 0.2), Vector3(live.dir(0) * 3.0, 0, 0))
	live._goal()


func _play(view: LiveMatch3D, seconds: float) -> void:
	for i in int(seconds / FRAME):
		await _frame(view)


func _look_of(view: LiveMatch3D) -> Array:
	var found := []
	for figure: SkaterFigure in view._crew.along_with(view._figures).values():
		found.append(figure.transform)
		found.append(figure._skeleton.get_bone_pose_rotation(figure._skeleton.find_bone("forearm_R")))
	return found


## Goes on until the replays are at this, at most so many seconds.
func _until(view: LiveMatch3D, state: LiveReplays.State, seconds: float) -> bool:
	for i in int(seconds / FRAME):
		if view._replays.state == state:
			return true
		await _frame(view)
	return false


func _test_goal(speed: int) -> void:
	var view := _view("goals")
	await _play(view, 4.0)
	view._speed = speed
	for i in 200:
		await _frame(view)
		if view.sim.phase == MatchDirector.Phase.PLAY and view.sim.live.clock > view.sim.live._dropped_at + 4.0:
			break
	_score(view)
	var replays := view._replays
	_check(await _until(view, LiveReplays.State.COMING, 6.0), "%dx: the wipe comes after a goal" % speed)
	_check(await _until(view, LiveReplays.State.SHOWING, 2.0), "%dx: and the replay after it %s" % [speed, replays.left_out])
	if not replays.is_showing:
		view.queue_free()
		return
	_check(replays.shots.size() >= 2, "%dx: from %d cameras: %s, a %s" % [speed, replays.shots.size(), ", ".join(replays.shots.map(func(shot: ReplayAngles.Shot) -> String: return shot.title)), replays.current["story"]["kind"]])
	var at := view.sim.live.clock
	var held: Dictionary = (replays.current["clip"] as ReplayClip)._held
	var places := {}
	for id: int in held:
		places[id] = held[id]["place"]
	var seconds := 0.0
	var tagged := true
	var seen := {}
	while replays.is_showing and seconds < 40.0:
		seen[replays.shot_number] = true
		await _frame(view)
		if replays.is_showing and seconds > 0.1:
			tagged = tagged and view._tv.third.is_up() and view._tv.third.is_replay() and view._tv.third.c["kind"] == "goal"
		seconds += FRAME
	_check(seconds > 4.0 and seconds < 22.0 and seen.size() == replays.shots.size(), "%dx: it takes %.1f s and goes through all of them" % [speed, seconds])
	_check(tagged, "%dx: who scored is written under it" % speed)
	_check(is_equal_approx(at, view.sim.live.clock) or view.sim.live.clock - at < 0.2 * speed, "%dx: the match stood still meanwhile" % speed)
	_check(await _until(view, LiveReplays.State.LIVE, 2.0) and view._camera.current, "%dx: and the live picture is back" % speed)
	_check(replays.kept.size() == 1 and replays._menu.visible, "%dx: it is in the Highlights: %s" % [speed, replays.kept.map(func(item: Dictionary) -> String: return item["label"])])
	if speed == 1:
		await _test_list(view)
	view.queue_free()
	await process_frame


## A key ends a replay, and the list shows it again, also in a paused match, and everybody is where he was.
func _test_list(view: LiveMatch3D) -> void:
	var replays := view._replays
	view._paused = true
	await _play(view, 0.5)
	var before := _look_of(view)
	replays.pick(0)
	_check(await _until(view, LiveReplays.State.SHOWING, 2.0), "one picked from the list plays in a paused match")
	await _play(view, 1.0)
	var key := InputEventKey.new()
	key.keycode = KEY_SPACE
	key.pressed = true
	replays._input(key)
	_check(not replays.is_showing and replays.state == LiveReplays.State.LIVE, "a key ends it")
	var after := _look_of(view)
	var same := before.size() == after.size()
	for i in before.size():
		same = same and before[i].is_equal_approx(after[i])
	_check(same, "and everybody is exactly where he was")
	view._paused = false
	await _play(view, 1.0)
	_check(replays.state == LiveReplays.State.LIVE, "it doesn't come again by itself")
	replays._choice = "off"
	view.sim.live.phase = LiveGame.Phase.PLAY
	_score(view)
	await _play(view, 5.0)
	_check(replays.state == LiveReplays.State.LIVE and replays.kept.size() == 2, "turned off, a goal only goes into the list")


func _test_penalty() -> void:
	var view := _view("all")
	view.sim.live.pens.strict = 0.0
	await _play(view, 6.0)
	var live := view.sim.live
	var man: LiveGame.Man = live.sides[1].on[0]
	var victim: LiveGame.Man = live.sides[0].on[0]
	for i in 400:
		if live.phase == LiveGame.Phase.PLAY and man.pos.distance_to(victim.pos) < 6.0 and live.clock > live._dropped_at + 3.0:
			break
		await _frame(view)
	live._note("foul", 1, man, {"foul": "tripping", "called": true, "on": victim.player.id, "how": ""})
	live.pens.call_on(live, man, "tripping", victim)
	for i in 600:
		if not live.pens.called.is_empty():
			break
		await _frame(view)
	var replays := view._replays
	# First the referee shows what it was for, big in the picture.
	var signaled := 0
	var seen := 0
	for i in 240:
		if replays.state != LiveReplays.State.LIVE:
			break
		await _frame(view)
		for k in 2:
			if view._crew.officials.crew[k].mood == "tripping":
				signaled += 1
				seen += 1 if view._broadcast.showing == -1 - k else 0
	_check(signaled > 45 and seen > signaled * 0.8, "the picture is of the referee while he shows what it was for (%d of %d frames)" % [seen, signaled])
	_check(await _until(view, LiveReplays.State.SHOWING, 6.0), "a penalty is shown again %s" % replays.left_out)
	if replays.is_showing:
		_check(replays.shots.size() == 1 and replays.current["what"] == "penalty", "from one camera")
		await _play(view, 0.5)
		var third := view._tv.third
		_check(third.is_up() and third.is_replay() and third.c["kind"] == "penalty", "with who goes off written under it")
		_check(await _until(view, LiveReplays.State.LIVE, 15.0), "and then the live picture is back")
	view.queue_free()
	await process_frame
