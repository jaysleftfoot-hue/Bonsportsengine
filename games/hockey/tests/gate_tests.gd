extends SceneTree
## Players going to the bench and the box and coming back: the doors open for them, and nobody goes through the boards.

const FRAME := 1.0 / 30.0
var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(is_right: bool, what: String) -> void:
	print("PASS  " if is_right else "FAIL  ", what)
	if not is_right:
		_failed += 1


func _run() -> void:
	var league := LeagueLoader.new().load_pack(LeagueLoader.DEFAULT_PACK, 3)
	var view := LiveMatch3D.new()
	view.is_test = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	Replays.set_choice("none")
	view.setup(league.teams[0], league.teams[1], league.rules, rng)
	root.add_child(view)
	view.set_process(false)
	var live := view.sim.live
	live.pens.strict = 0.0
	var places := Benches.gates()
	var was := {}
	var through := 0
	var over := 0
	var bad: Array[String] = []
	var swept: Array[String] = []
	var opened := {}
	var called := 0
	var from_box := 0
	for i in 5400:
		if i % 1500 == 400 and live.phase == LiveGame.Phase.PLAY:
			live.pens.call_on(live, live.sides[called % 2].on[0], "tripping", live.sides[1 - called % 2].on[0])
			called += 1
		if i % 1500 == 1100:
			for sentence: LivePenalties.Sentence in live.pens.box:
				sentence.left = minf(sentence.left, 8.0)
		view._process(FRAME)
		for figure: SkaterFigure in view._figures.values():
			if not figure.visible:
				was.erase(figure)
				continue
			var at := figure.position
			var before: Vector3 = was.get(figure, at)
			was[figure] = at
			if at.distance_to(before) > 1.5:
				continue
			var middle := Benches.HALF_WIDTH + Benches.BOARD_THICKNESS / 2.0
			if (absf(at.z) > middle) != (absf(before.z) > middle):
				var fits := false
				for gate in places:
					if signf(gate.y) == signf(at.z) and absf(at.x - gate.x) < 0.2 and view._rink.gate_open(gate) > 0.8:
						fits = true
				if fits:
					through += 1
					if at.z > 0.0 and absf(before.z) > absf(at.z):
						from_box += 1
				elif at.z < 0.0 and at.y > 0.4 and not figure.is_goalie():
					over += 1
				else:
					bad.append("%.1f s at %.2f %.2f %.2f" % [i * FRAME, at.x, at.y, at.z])
			# Nobody stands in a door while it swings.
			for k in places.size():
				var hinge: Node3D = view._rink._gates[k]
				if view._rink._open[k] < 0.02 or absf(at.z) < Benches.HALF_WIDTH - 0.3 or signf(at.z) != signf(places[k].y):
					continue
				var tip := hinge.to_global(Vector3(-Benches.hinge_way(places[k]) * 0.77, 0, 0))
				var near := Geometry3D.get_closest_point_to_segment(Vector3(at.x, 0, at.z), hinge.global_position, tip)
				if near.distance_to(Vector3(at.x, 0, at.z)) < 0.24 and at.y < 0.5:
					swept.append("%.1f s gate %d open %.2f at %.2f %.2f" % [i * FRAME, k, view._rink._open[k], at.x, at.z])
		for k in places.size():
			if view._rink._open[k] > 0.95:
				opened[k] = int(opened.get(k, 0)) + 1
		if i % 30 == 0:
			await process_frame
	print("through ", through, " over ", over, " out of the box ", from_box, " open frames ", opened, " penalties ", called)
	_check(called >= 2 and from_box >= 1, "somebody was sent off and came back")
	_check(through >= 8 and over >= 8, "players go through the gates and over the boards")
	_check(bad.is_empty(), "nobody goes through the boards (%d: %s)" % [bad.size(), bad.slice(0, 6)])
	_check(swept.is_empty(), "nobody is in the way of a door (%d: %s)" % [swept.size(), swept.slice(0, 6)])
	_check(opened.has(2) or opened.has(5), "the door of the box opens")
	_check(opened.values().all(func(frames: int) -> bool: return frames < 5400 * 0.6), "and the doors close again")
	print("ALL PASSED" if _failed == 0 else "%d FAILED" % _failed)
	view.queue_free()
	await process_frame
	quit(_failed)
