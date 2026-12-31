extends SceneTree
## Watches games the way a player does, with the Watch button, very fast, and checks the score, the books and the calendar.
## -- <edition> [games]
var wrong := 0

func _check(good: bool, what: String) -> void:
	if not good:
		wrong += 1
		print("WRONG: ", what)


func _initialize() -> void:
	var words := OS.get_cmdline_user_args()
	seed(int(words[2]) if words.size() > 2 else 7)
	var app: Control = load("res://main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	var college := words[0].ends_with("college")
	app.show_world(World.make(Sport.BASEBALL, college))
	var w: World = app.world
	for n in int(words[1]):
		var before := w.user.results.size()
		if n >= 2:
			# From the third on they are playoff games, of a team that belongs there.
			while w.phase == "season":
				Season.step(w)
			if not w.alive(w.user):
				if n > 2:
					print("out of the playoffs")
					break
				w.user = w.bracket[-1][0]["a"]
				app.show_world(w)
			before = w.user_played()
		app.watch()
		var start := Time.get_ticks_msec()
		while app._watch == null and Time.get_ticks_msec() - start < 20000:
			await process_frame
		var watch: BallWatch = app._watch
		_check(watch != null, "nothing to watch")
		if watch == null:
			break
		while not watch.ready_to_show:
			await process_frame
		watch.pace = 1
		watch.speed = 40.0
		var last := [0, 0]
		var out := 0
		while not watch._ended and Time.get_ticks_msec() - start < 100000:
			await process_frame
			for side in 2:
				if watch.bug._score[side] < last[side]:
					_check(false, "the score fell from %s to %s" % [last, watch.bug._score])
			last = watch.bug._score.duplicate()
			for actor: BallActor in watch._actors.values():
				if actor.visible and FieldPlan.inside(actor.position, 0.2).distance_to(actor.position) > 0.3:
					out += 1
			if n == 1 and watch.sim.inning > 4:
				watch.finish_game()
				watch._scenes.clear()
				watch._made.clear()
				watch._end()
		_check(watch._ended, "it didn't end")
		_check(out == 0, "%d times behind the wall" % out)
		var sums := [0, 0]
		for side in 2:
			for runs: Variant in watch._line[side]:
				sums[side] += int(runs)
		_check(sums == Array(watch.sim.score), "the innings add up to %s, not %s" % [sums, watch.sim.score])
		var game: Dictionary = watch.game
		watch.over.emit()
		await process_frame
		_check(game["played"], "not in the books")
		_check(w.live.is_empty(), "still open")
		_check((w.user_played() if n >= 2 else w.user.results.size()) == before + 1, "%d games counted" % (w.user.results.size() - before))
		_check(w.last_game == game, "another game is the last one")
		_check(app._watch == null and app.visible, "the menus didn't come back")
		print("%s %d - %d %s  %.0f s  %s" % [(game["away"] as Club).full(), game["away_score"], game["home_score"], (game["home"] as Club).full(), (Time.get_ticks_msec() - start) / 1000.0, w.phase])
	# Leaving, and saving, while the park still loads.
	for how in 2:
		var before := w.user_played()
		app.watch()
		while app._watch == null and w.alive_now():
			await process_frame
		if app._watch == null:
			break
		if how == 0:
			app._watch.bug._press("leave")
		else:
			app.keep()
		await process_frame
		_check(app._watch == null and app.visible and w.user_played() == before + 1, "leaving early went wrong")
	print("WATCH TESTS %s: %d wrong" % [words[0], wrong])
	quit()
