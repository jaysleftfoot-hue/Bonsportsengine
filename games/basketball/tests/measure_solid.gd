extends SceneTree
## Counts what goes through what in a live game: ball, players, their own arms and the basket. It isn't a test. In centimetres.
## godot --headless --path . --fixed-fps 60 --script res://tests/measure_solid.gd -- [seconds] [home] [away]

var seen := {}


func _init() -> void:
	_run.call_deferred()


func _note(what: String, deep: float, parts: String) -> void:
	if not seen.has(what):
		seen[what] = {"all": 0, "deep": 0, "in": 0, "most": 0.0, "parts": {}}
	var one: Dictionary = seen[what]
	one["all"] += 1
	one["deep"] += int(deep > 0.04)
	if deep > 0.015:
		one["in"] += 1
		one["parts"][parts] = int(one["parts"].get(parts, 0)) + 1
	one["most"] = maxf(one["most"], deep)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var league := LeagueLoader.new().load_league(LeagueLoader.DEFAULT_PACK, 3)
	var fixture := Fixture.new()
	fixture.home = league.teams[int(args[1]) if args.size() > 1 else 3]
	fixture.away = league.teams[int(args[2]) if args.size() > 2 else 40]
	var view := LiveView.new()
	view.league = league
	view.fixture = fixture
	view.game_seed = 5
	root.add_child(view)
	while view._settles > 0 or view._cover:
		await process_frame
	for i in int(float(args[0]) * 60.0) if args.size() > 0 else 1800:
		await process_frame
		if i % 3 != 0:
			continue
		var on: Array[LiveFigure] = []
		for man: LiveMan in view.sim.men:
			var figure: LiveFigure = view.figures.get(man.player.id)
			if figure == null or figure.pose == null or not figure.visible:
				continue
			on.append(figure)
		var ball := view._ball.global_position
		for a in on.size():
			var one := on[a].body.solid
			if one.parts.is_empty():
				continue
			var into := one.ball_in(ball, Ball.RADIUS)
			_note("ball in holder" if on[a].pose.has_ball else "ball in others", into[0], into[1])
			for arm: String in ["forearm_L", "forearm_R", "hand_L", "hand_R"]:
				_note("own arm in trunk", LiveSolid.between(one.parts[arm], one.parts["trunk"]), arm.get_slice("_", 0))
			for b in range(a + 1, on.size()):
				if on[a].place.distance_to(on[b].place) < 2.5 and not on[b].body.solid.parts.is_empty():
					var deep := one.deep_in(on[b].body.solid)
					var names := [str(deep[1]).get_slice("_", 0), str(deep[2]).get_slice("_", 0)]
					names.sort()
					_note("two players", deep[0], "%s in %s" % names)
			var basket := one.basket_in()
			_note("basket", basket[0], "%s in %s" % [str(basket[1]).get_slice("_", 0), basket[2]])
	for what: String in seen:
		var one: Dictionary = seen[what]
		print("%-17s | %d of %d (%.1f%%, %d deeper than 4 cm), %.1f cm at most | %s" % [what, one["in"], one["all"], 100.0 * one["in"] / one["all"], one["deep"], one["most"] * 100.0, one["parts"]])
	quit()
