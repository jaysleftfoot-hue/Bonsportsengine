extends "res://tests/test_base.gd"
## The live 3D game: rules and box score, what a body and a ball can do, and that a watched game counts.

const MainScene := preload("res://main.tscn")

var _league: League


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	_league = _new_league(3)
	for team in _league.teams.slice(0, 60):
		team.set_order()
		team.rotation()
	# One part on its own, so that the parts can run side by side: play, steps, joints, throws, cores or watch.
	var part: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else ""
	if part in ["", "play"]:
		_games()
	if part in ["", "steps"]:
		await _steps()
	if part in ["", "joints"]:
		await _joints()
	if part in ["", "throws"]:
		await _free_throws()
	if part in ["", "cores"]:
		await _cores()
	if part in ["", "watch"]:
		await _watched()
	_finish()


func _games() -> void:
	var tests: Array[Callable] = [_plays.bind(4, 50, 7), _plays.bind(4, 50, 7), _plays.bind(4, 50, 8), _plays.bind(20, 31, 9), _moves.bind(3, 40, 5), _moves.bind(12, 44, 6), _dunks.bind(true), _dunks.bind(false), _handles.bind(3, 40, 90.0), _handles.bind(3, 40, 45.0)]
	var results: Array = []
	results.resize(tests.size())
	var task := WorkerThreadPool.add_group_task(func(i: int) -> void: results[i] = tests[i].call(), tests.size(), 8)
	WorkerThreadPool.wait_for_group_task_completion(task)
	var games: Array = results.slice(0, 4)
	_check(JSON.stringify(games[0].totals) == JSON.stringify(games[1].totals), "the same seed plays the same game")
	_check(JSON.stringify(games[0].totals) != JSON.stringify(games[2].totals), "another seed plays another game")
	for game: GameResult in games:
		_check(_box_problem(game) == "", "box score %d-%d adds up %s" % [game.score[0], game.score[1], _box_problem(game)])
	for i in [4, 5]:
		var seen: Dictionary = results[i]
		_check(seen["jump"] < 0.75, "the ball never jumps (%.2f m in a step)" % seen["jump"])
		_check(seen["man"] < 0.46, "nobody jumps (%.2f m in a step)" % seen["man"])
		_check(seen["inside"] < 0.02, "bodies don't go through each other (%.2f%% of the time)" % (seen["inside"] * 100.0))
		_check(seen["catches"] > 40 and seen["blind"] == 0, "nobody catches a ball he doesn't see (%d of %d)" % [seen["blind"], seen["catches"]])
		_check(seen["behind"] < 0.004, "or holds it behind his back (%.2f%% of the time)" % (seen["behind"] * 100.0))
		_check(seen["far"] < 0.02, "hands stay on their arms (%.2f%% too far)" % (seen["far"] * 100.0))
	var great: Dictionary = results[6]
	var poor: Dictionary = results[7]
	print("      a 99 dunker: %s\n      a 60: %s" % [great, poor])
	_check(great["dunks"] >= 3 * maxi(poor["dunks"], 1), "a 99 driving dunk dunks far more than a 60 in 3D")
	_check(_quick_dunks(true) > _quick_dunks(false) * 2.0, "and in the quick sim (%.2f to %.2f dunks a game)" % [_quick_dunks(true), _quick_dunks(false)])
	var smooth: Dictionary = results[8]
	var rough: Dictionary = results[9]
	print("      ball handle 90: %s\n      ball handle 45: %s" % [smooth, rough])
	_check(smooth["held"] > 0.45 and smooth["held"] < 0.75, "a dribbled ball is in the hand about as long as it is on its way (%.0f%%)" % (smooth["held"] * 100.0))
	_check(smooth["moves"] > rough["moves"] * 2.0, "good handlers use far more moves (%.2f to %.2f a dribble)" % [smooth["moves"], rough["moves"]])
	_check(smooth["lost"] < rough["lost"], "and lose fewer (%.3f to %.3f a dribble)" % [smooth["lost"], rough["lost"]])
	_check(smooth["between"] > 3 and smooth["wide"] < 0.30, "a ball between the legs hits the floor under him (%.2f m off on average)" % smooth["wide"])
	var shots := _shots_taken(3, 40)
	print("      jump shots: %s" % shots)
	_check(shots["count"] >= 8 and shots["floor"] == 0, "jump shots leave the hand in the air (%d shots)" % shots["count"])
	_check(shots["lowest"] > 0.12, "and above his head (%.2f m at least)" % shots["lowest"])
	_check(shots["quickest"] > 0.35 and shots["slowest"] < 0.85, "in a natural time (%.2f to %.2f s)" % [shots["quickest"], shots["slowest"]])
	var one := LiveShot.form_of(_league.teams[3].roster[0])
	var again := LiveShot.form_of(_league.teams[3].roster[0])
	var other := LiveShot.form_of(_league.teams[3].roster[1])
	_check(is_equal_approx(one.set_up, again.set_up) and is_equal_approx(one.stance, again.stance) and not is_equal_approx(one.set_up, other.set_up), "everybody keeps his own form")
	await _joints()
	await _free_throws()
	await _watched()
	_finish()


# --- Traveling ---

func _steps() -> void:
	var tests: Array[Callable] = [_travels.bind(30.0, 5, false), _travels.bind(30.0, 6, false), _travels.bind(30.0, 7, false), _travels.bind(92.0, 5, false), _travels.bind(92.0, 6, false), _travels.bind(92.0, 7, false), _travels.bind(0.0, 5, false), _travels.bind(0.0, 5, true)]
	var results: Array = []
	results.resize(tests.size())
	var task := WorkerThreadPool.add_group_task(func(i: int) -> void: results[i] = tests[i].call(), tests.size(), 8)
	WorkerThreadPool.wait_for_group_task_completion(task)
	var poor := 0
	var good := 0
	for i in results.size():
		var seen: Dictionary = results[i]
		if i < 3:
			poor += int(seen["called"])
		elif i < 6:
			good += int(seen["called"])
		_check(seen["holds"] > 100 and seen["missed"] == 0, "every step too many is called (%d missed, %d called, ball held %d times, %s)" % [seen["missed"], seen["called"], seen["holds"], seen["score"]])
		_check(seen["called"] == seen["told"] and seen["called"] == seen["counted"] and seen["wrong"] == 0, "a travel is a turnover: told %d times, in the box score %d times, the ball to the wrong team %d times" % [seen["told"], seen["counted"], seen["wrong"]])
		_check(seen["moved"] < 0.02, "the pivot foot stays where it is (%.2f m at most)" % seen["moved"])
		_check(seen["gather"] <= 2 and seen["longest"] < 0.62, "two steps at most before a layup or a dunk (%d, %.2f s)" % [seen["gather"], seen["longest"]])
	_check(poor > good * 2 and good < 8, "poor hands and heads travel far more often (%d to %d in three games)" % [poor, good])
	_check(results[6]["score"] == results[7]["score"] and results[6]["called"] == results[7]["called"], "the same seed plays the same game, looked at or not (%s and %s)" % [results[6]["score"], results[7]["score"]])
	await _steps_seen()


## Plays a game and counts his steps for whoever has the ball in his hands. rating is for hands and heads, 0 for their own.
## pictures: takes one of every step, as the view does.
func _travels(rating: float, of_seed: int, pictures: bool) -> Dictionary:
	var league := _new_league(3)
	for team: Team in [league.teams[3], league.teams[40]]:
		team.set_order()
		team.rotation()
		if rating > 0.0:
			for player in team.roster:
				player.ratings["ball_handle"] = rating
				player.ratings["offensive_iq"] = rating
	var game := LiveGame.new()
	game.quick = true
	game.begin(league.teams[3], league.teams[40], false, of_seed, true)
	var seen := {"holds": 0, "missed": 0, "called": 0, "told": 0, "counted": 0, "wrong": 0, "moved": 0.0, "gather": 0, "longest": 0.0, "score": []}
	var man: LiveMan
	var pivot := -1
	var came_up := false
	var was := [true, true]
	var place := Vector2.ZERO
	var gathers := 0
	while game.phase != LiveGame.Phase.OVER and game.time < 9000.0:
		var before := game.travels
		var lost := 0
		for side in 2:
			for line: GameSim.Man in game.squad(side).men:
				lost -= line.tov
		game.step()
		if pictures:
			LiveFrame.take(game)
		if game.travels > before:
			for side in 2:
				for line: GameSim.Man in game.squad(side).men:
					lost += line.tov
			seen["counted"] += lost
			var by := str(game.lines()[-1][3])
			for line: Array in game.lines().slice(-4):
				if str(line[3]).begins_with("Traveling on "):
					by = str(line[3])
			var side_of := 0
			for line: GameSim.Man in game.squad(1).men:
				side_of = 1 if by == "Traveling on %s" % line.player.short_name() else side_of
			seen["wrong"] += int(game.attack == side_of)
			man = null
			continue
		var holder := game.holder
		if game.phase != LiveGame.Phase.LIVE or holder == null or holder == game.inbound or holder.steps == null or not holder.steps.holds or holder.is_up():
			man = null
			continue
		var feet := holder.steps.feet
		if holder != man:
			man = holder
			seen["holds"] += 1
			pivot = -1
			came_up = false
			gathers = 0
			was = [feet[0].is_down, feet[1].is_down]
			if was[0] != was[1]:
				pivot = 0 if was[0] else 1
				place = feet[pivot].at
			continue
		var landed := 0
		for i in 2:
			landed += int(feet[i].is_down and not was[i])
		for i in 2:
			if was[i] and not feet[i].is_down:
				if pivot < 0 and was[1 - i]:
					pivot = 1 - i
					place = feet[pivot].at
				elif pivot == i:
					came_up = true
			if feet[i].is_down and not was[i]:
				if pivot < 0 and landed == 1:
					pivot = i
					place = feet[i].at
				elif pivot == i and came_up and not (landed == 2 and gathers == 0):
					seen["missed"] += 1
			if i == pivot and feet[i].is_down and not came_up:
				seen["moved"] = maxf(seen["moved"], place.distance_to(feet[i].at))
		if man.act in [LiveMan.Do.LAYUP, LiveMan.Do.DUNK]:
			gathers += int(landed > 0)
			seen["gather"] = maxi(seen["gather"], gathers)
			if man.steps.slip != "gather":
				# Who is about to take a step too many is called for it, and that one takes longer.
				seen["longest"] = maxf(seen["longest"], man.since)
		was = [feet[0].is_down, feet[1].is_down]
	seen["called"] = game.travels
	seen["score"] = game.result.score.duplicate()
	for line: Array in game.lines():
		seen["told"] += int(str(line[3]).begins_with("Traveling on "))
	return seen


## The same from the shoes on the screen, for a minute.
func _steps_seen() -> void:
	var fixture := Fixture.new()
	fixture.home = _league.teams[3]
	fixture.away = _league.teams[40]
	var view := LiveView.new()
	view.league = _league
	view.fixture = fixture
	view.game_seed = 5
	root.add_child(view)
	while view._settles > 0 or view._cover:
		await process_frame
	var man: LiveMan
	var holds := 0
	var apart := 0.0
	var pivot := -1
	var came_up := false
	var again := 0
	var was := [true, true]
	while view.sim.time < 75.0:
		await process_frame
		var game := view.sim
		var holder := game.holder
		var figure: LiveFigure = view.figures.get(holder.player.id) if holder else null
		if game.phase != LiveGame.Phase.LIVE or figure == null or holder == game.inbound or figure.pose == null or not figure.pose.has_ball or figure.pose.dribbles or figure.aloft:
			man = null
			continue
		var down := [figure.feet[0].is_down, figure.feet[1].is_down]
		if holder != man:
			man = holder
			holds += 1
			pivot = -1 if down[0] == down[1] else (0 if down[0] else 1)
			came_up = false
		else:
			for i in 2:
				if was[i] and not down[i]:
					if pivot < 0 and was[1 - i]:
						pivot = 1 - i
					elif pivot == i:
						came_up = true
				elif down[i] and not was[i]:
					if pivot < 0 and down[1 - i] == was[1 - i]:
						pivot = i
					elif pivot == i and came_up:
						# A drawn foot leaves the floor a step later than the game's own, so the pivot seen here can be his free foot.
						again += int(holder.steps.pivot == i)
		if pivot >= 0 and down[pivot] and not came_up and holder.steps.feet[pivot].is_down:
			apart = maxf(apart, figure.feet[pivot].at.distance_to(holder.steps.feet[pivot].at))
		was = down
	var called := view.sim.travels
	view.queue_free()
	await process_frame
	_check(holds > 12 and again <= called + 1, "on the screen the pivot foot doesn't come down twice either (%d times, %d called, ball held %d times)" % [again, called, holds])
	_check(apart < 0.45, "and it is where the engine has it (%.2f m off at most)" % apart)


func _plays(home: int, away: int, of_seed: int) -> GameResult:
	return LiveGame.play_all(_league.teams[home], _league.teams[away], false, of_seed, true).result


func _box_problem(game: GameResult) -> String:
	for side in 2:
		var total: Dictionary = game.totals[side]
		if int(total["pts"]) != game.score[side]:
			return "points %d and %d" % [total["pts"], game.score[side]]
		if int(total["fgm"]) * 2 + int(total["tpm"]) + int(total["ftm"]) != game.score[side]:
			return "baskets don't make the score"
		if total["fgm"] > total["fga"] or total["tpm"] > total["tpa"] or total["ftm"] > total["fta"]:
			return "more made than tried"
	if game.score[0] == game.score[1]:
		return "a tie"
	return ""


## Watches every step of a few minutes.
func _moves(home: int, away: int, of_seed: int) -> Dictionary:
	var game := LiveGame.new()
	game.begin(_league.teams[home], _league.teams[away], false, of_seed)
	var seen := {"jump": 0.0, "man": 0.0, "inside": 0.0, "far": 0.0, "catches": 0, "blind": 0, "behind": 0.0}
	var had: LiveMan
	var held := 0
	var pairs := 0
	var was := {}
	var ball := game.ball.at
	var live := false
	while game.time < 420.0:
		game.step()
		if live and game.phase == LiveGame.Phase.LIVE:
			if ball.distance_to(game.ball.at) > 0.7:
				print("      %.1f: ball from %s to %s, %s" % [game.time, ball, game.ball.at, str(game.flight.get("kind", "held"))])
			seen["jump"] = maxf(seen["jump"], ball.distance_to(game.ball.at))
		live = game.phase == LiveGame.Phase.LIVE
		ball = game.ball.at
		var holder := game.holder
		if live and holder and holder != had:
			seen["catches"] += 1
			seen["blind"] += int(not holder.sees_ball())
		if live and holder and not game.dribbling:
			held += 1
			seen["behind"] += float((Vector2(ball.x, ball.z) - holder.at).dot(holder.face) < -0.12)
		had = holder
		for i in game.men.size():
			var man: LiveMan = game.men[i]
			if was.has(man):
				var far := (was[man] as Vector2).distance_to(man.at)
				if far > 0.45:
					print("      %.1f: %s from %s to %s, act %d, phase %d" % [game.time, man.player.short_name(), was[man], man.at, man.act, game.phase])
				seen["man"] = maxf(seen["man"], far)
			for hand in 2:
				seen["far"] += float(man.hands[hand].distance_to(Vector3(man.at.x, man.high + man.tall * 0.8, man.at.y)) > man.arm + 0.45)
			for k in range(i + 1, game.men.size()):
				var other: LiveMan = game.men[k]
				pairs += 1
				seen["inside"] += float(man.at.distance_to(other.at) < 0.30 and absf(man.high - other.high) < 0.8)
		was.clear()
		for man: LiveMan in game.men:
			was[man] = man.at
	seen["inside"] /= pairs / 45.0
	seen["far"] /= pairs / 45.0 * 20.0
	seen["behind"] /= maxi(held, 1)
	return seen


## A wing who can fly, or who can't, in otherwise the same game.
func _dunks(can_fly: bool) -> Dictionary:
	var found := {"dunks": 0, "drives": 0, "highest": 0.0, "farthest": 0.0}
	var league := _new_league(3)
	for team: Team in [league.teams[4], league.teams[50]]:
		team.set_order()
		team.rotation()
	var player := _flyer(league.teams[4], can_fly)
	for of_seed in 4:
		var game := LiveGame.new()
		game.quick = true
		game.begin(league.teams[4], league.teams[50], false, 20 + of_seed)
		var was := 0
		while game.phase != LiveGame.Phase.OVER:
			game.step()
			for man: LiveMan in game.men:
				if man.player == player:
					if man.act == LiveMan.Do.DUNK and was != LiveMan.Do.DUNK:
						found["dunks"] += 1
						found["farthest"] = maxf(found["farthest"], man.at.distance_to(game.hoop(man.side)))
					elif man.act == LiveMan.Do.LAYUP and was != LiveMan.Do.LAYUP:
						found["drives"] += 1
					found["highest"] = maxf(found["highest"], man.high)
					was = man.act
	return found


func _flyer(team: Team, can_fly: bool) -> Player:
	var best := team.roster[0]
	for player in team.roster:
		if player.position in ["SG", "SF"] and player.exact_overall() > (best.exact_overall() if best.position in ["SG", "SF"] else 0.0):
			best = player
	for key: String in ["driving_dunk", "vertical"]:
		best.ratings[key] = 99.0 if can_fly else 60.0
	return best


func _quick_dunks(can_fly: bool) -> float:
	var league := _new_league(3)
	var home := league.teams[4]
	var player := _flyer(home, can_fly)
	home.set_order()
	home.rotation()
	league.teams[50].rotation()
	var dunks := 0
	for i in 40:
		var game := GameSim.play(home, league.teams[50], false, i, true)
		for line: Array in game.log:
			dunks += int(line[10] == "dunk" and str(line[3]).begins_with(player.short_name()))
	return dunks / 40.0


## Counts what is inside something else right now.
func _through(view: LiveView, solid: Dictionary) -> void:
	var on: Array[LiveFigure] = []
	for man: LiveMan in view.sim.men:
		var figure: LiveFigure = view.figures.get(man.player.id)
		if figure and figure.pose and figure.visible and not figure.body.solid.parts.is_empty():
			on.append(figure)
	for a in on.size():
		var one := on[a].body.solid
		_deep(solid["ball"], one.ball_in(view._ball.global_position, Ball.RADIUS)[0])
		_deep(solid["basket"], one.basket_in()[0])
		for arm: String in ["forearm_L", "forearm_R", "hand_L", "hand_R"]:
			_deep(solid["own arms"], LiveSolid.between(one.parts[arm], one.parts["trunk"]))
		for b in range(a + 1, on.size()):
			if on[a].place.distance_to(on[b].place) < 2.5:
				_deep(solid["players"], one.deep_in(on[b].body.solid)[0])


func _deep(count: Array, deep: float) -> void:
	count[0] += 1
	count[1] += int(deep > 0.04)


## Half a minute of a watched game, with every joint of the ten measured. At 60 even pictures a second, whatever else the computer
## does, and then once more with pictures that take 4 to 60 ms.
func _joints() -> void:
	await _joints_at(false)
	await _joints_at(true)


func _joints_at(uneven: bool) -> void:
	var name_of := " with uneven pictures" if uneven else ""
	var luck := RandomNumberGenerator.new()
	luck.seed = 5
	var fixture := Fixture.new()
	fixture.home = _league.teams[3]
	fixture.away = _league.teams[40]
	var view := LiveView.new()
	view.league = _league
	view.fixture = fixture
	view.game_seed = 5
	root.add_child(view)
	view.set_process(false)
	while view._settles > 0 or view._cover:
		view._process(1.0 / 60.0)
		await process_frame
	var seen := {}
	var broken := {}
	var moves := {}
	var jumps := {}
	var snaps := 0
	var grips := 0
	var sunk := 0
	var off_it := 0
	var lowest := 1.0
	var good := 0
	# What goes through what by more than 4 cm: how often it was looked at, and how often it did.
	var solid := {"players": [0, 0], "own arms": [0, 0], "ball": [0, 0], "basket": [0, 0]}
	# Half a minute, and on until some jump shots are taken.
	var i := 0
	while view.sim.time < 34.0 or (snaps < 12 and view.sim.time < 150.0):
		view._process(luck.randf_range(0.004, 0.060) if uneven else 1.0 / 60.0)
		await process_frame
		i += 1
		if i % 4 != 0:
			continue
		_through(view, solid)
		for man: LiveMan in view.sim.men:
			var figure: LiveFigure = view.figures.get(man.player.id)
			if figure == null or figure.pose == null or not figure.visible:
				continue
			if figure.body.measures == null:
				figure.body.measures = BseJoints.new(figure.skeleton)
				continue
			for hand in 2:
				if figure.hand_ball[hand] > 0.999 and figure.body.clear[hand] < 1.0:
					grips += 1
					sunk += int(figure.body.clear[hand] < -0.01)
					off_it += int(figure.body.palms[hand].distance_to(figure.ball_at + figure.body.ball_off()) > Ball.RADIUS + 0.035)
			if man.act == LiveMan.Do.NOTHING and view.sim.holder == man and view.sim.dribbling:
				var bones := figure.skeleton
				lowest = minf(lowest, (bones.global_transform * bones.get_bone_global_pose(bones.find_bone("pelvis")).origin).y / man.tall)
			var after: float = man.since - float(man.plan.get("left", man.since))
			if man.act == LiveMan.Do.SHOOT and after > 0.2 and after < 0.4:
				# The hand hangs over at the rim, not back at his own head.
				var seen_way := figure.body.points[man.strong_hand]
				snaps += 1
				good += int(Vector2(seen_way.x, seen_way.z).dot(man.face) > 0.4)
			if figure.body.track == null:
				figure.body.track = BseSmooth.new(figure.skeleton)
			for name: String in figure.body.jerks:
				moves[name] = int(moves.get(name, 0)) + 1
				jumps[name] = int(jumps.get(name, 0)) + int(figure.body.jerks[name] > BseSmooth.NAMES[name] * 2.0)
			for name: String in figure.body.measured:
				var joint := name.trim_suffix("_L").trim_suffix("_R")
				var most: Vector2 = BseJoints.RANGES[joint]
				var value: float = figure.body.measured[name]
				seen[joint] = int(seen.get(joint, 0)) + 1
				broken[joint] = int(broken.get(joint, 0)) + int(value < most.x - 3.0 or value > most.y + 3.0)
	view.queue_free()
	await process_frame
	var limits := {"players": 0.02, "own arms": 0.005, "ball": 0.005, "basket": 0.002}
	for what: String in solid:
		var share := float(solid[what][1]) / maxi(solid[what][0], 1)
		_check(solid[what][0] > 100 and share < limits[what], "solid things stay out of each other%s: %s (%.2f%% deeper than 4 cm)" % [name_of, what, share * 100.0])
	var bad: Array[String] = []
	for joint: String in seen:
		if float(broken[joint]) / seen[joint] > 0.01:
			bad.append("%s %.1f%%" % [joint, 100.0 * broken[joint] / seen[joint]])
	var rough: Array[String] = []
	for name: String in moves:
		if float(jumps[name]) / moves[name] > 0.015:
			rough.append("%s %.1f%%" % [name, 100.0 * jumps[name] / moves[name]])
	_check(moves.size() == BseSmooth.NAMES.size() and rough.is_empty(), "hands, arms and fingers move without jumps%s (%s)" % [name_of, ", ".join(rough) if not rough.is_empty() else "%d kinds" % moves.size()])
	_check(grips > 100 and sunk <= grips * 0.02, "fingers lie on the ball, not in it (%d of %d a centimetre deep, for a moment)" % [sunk, grips])
	_check(off_it <= grips * 0.12, "and the palms with them (%.1f%% of the time more than 3.5 cm off)" % (100.0 * off_it / maxi(grips, 1)))
	_check(lowest > 0.36, "nobody squats to dribble (hips at %.2f of his height at the lowest)" % lowest)
	_check(snaps > 0 and good >= snaps * 0.9, "after a jump shot the hand points at the rim (%d of %d)" % [good, snaps])
	_check(seen.size() >= 11 and bad.is_empty(), "no joint bends further than a real one (%s)" % (", ".join(bad) if not bad.is_empty() else "%d kinds" % seen.size()))


## Sends five men to the line and looks at how they stand, dip and let go.
## The same game twice side by side, one worked out on one core and one on many: nobody stands any different.
func _cores() -> void:
	var views: Array[LiveView] = []
	var fixture := Fixture.new()
	fixture.home = _league.teams[3]
	fixture.away = _league.teams[40]
	for which in 2:
		var view := LiveView.new()
		view.league = _league
		view.fixture = fixture
		view.game_seed = 5
		root.add_child(view)
		view.set_process(false)
		views.append(view)
	var alike := 0
	var other := 0
	var ahead := 0
	for picture in 600:
		for which in 2:
			seed(picture)
			LiveCores.on = which == 1
			views[which]._process(1.0 / 60.0)
		for figure: LiveFigure in views[1]._everybody():
			if figure.body._found and figure.body._found_in == Engine.get_process_frames():
				ahead += 1
		await process_frame
		if picture % 3 == 0:
			var one: Array = views[0]._everybody()
			var two: Array = views[1]._everybody()
			for i in one.size():
				var a: LiveBody.Pose = one[i].body._found
				var b: LiveBody.Pose = two[i].body._found
				if a and b:
					if a.at == b.at and a.turned == b.turned:
						alike += 1
					else:
						other += 1
	LiveCores.on = true
	# Somebody who got up from the bench knows one who doesn't know him: they still belong together, and nobody is in two groups.
	var bodies: Array[LiveBody] = []
	for figure: LiveFigure in views[0].figures.values():
		if figure.pose:
			figure.body.solid.near.clear()
			bodies.append(figure.body)
	bodies[-1].solid.near.append(bodies[0].solid)
	var placed := {}
	var twice := 0
	var together := false
	for group: Array in LiveCores.groups_of(bodies):
		together = together or (group.has(bodies[0]) and group.has(bodies[-1]))
		for body: LiveBody in group:
			twice += 1 if placed.has(body) else 0
			placed[body] = true
	_check(together and twice == 0 and placed.size() == bodies.size(), "everybody is in one group with all he touches")
	_check(ahead > 2000, "many cores work the players out (%d times)" % ahead)
	_check(alike > 2000 and other == 0, "on many cores everybody stands as on one (%d alike, %d not)" % [alike, other])
	for view in views:
		view.queue_free()


func _free_throws() -> void:
	var fixture := Fixture.new()
	fixture.home = _league.teams[3]
	fixture.away = _league.teams[40]
	var deepest := [180.0, 0.0]
	var left := 0.0
	var lean := 0.0
	var over := -1.0
	var shots := 0
	for place in 5:
		var view := LiveView.new()
		view.league = _league
		view.fixture = fixture
		view.game_seed = 5
		root.add_child(view)
		view.set_process(false)
		var game := view.sim
		while game.phase != LiveGame.Phase.LIVE or game.holder == null or game.time < 4.0:
			game.step()
		game._to_the_line(game.fives[0][place], 1, false)
		var man := game.free_shooter
		view.set_process(true)
		var deep := 0.0
		var gone := false
		for i in 3000:
			await process_frame
			var figure: LiveFigure = view.figures.get(man.player.id)
			if figure == null or man.act != LiveMan.Do.SHOOT:
				if gone:
					break
				continue
			if figure.body.measures == null:
				figure.body.measures = BseJoints.new(figure.skeleton)
				continue
			var knee := maxf(figure.body.measured.get("knee_L", 0.0), figure.body.measured.get("knee_R", 0.0))
			var bones := figure.skeleton
			var hips := (bones.global_transform * bones.get_bone_global_pose(bones.find_bone("pelvis"))).origin
			if not gone:
				deep = maxf(deep, knee)
				# The front of the shoe against the line.
				for foot in figure.feet:
					var toe: float = foot.at.x + sin(foot.yaw) * 0.19 * man.tall / 1.95
					over = maxf(over, LiveGame.LINE - absf(game.hoop(0).x - toe))
			lean = maxf(lean, absf(hips.x - man.at.x))
			if game.holder != man and not gone:
				gone = true
				left = maxf(left, knee)
				shots += 1
		deepest = [minf(deepest[0], deep), maxf(deepest[1], deep)]
		view.queue_free()
		await process_frame
	_check(shots == 5 and deepest[0] > 30.0 and deepest[1] < 70.0, "a free throw is a dip of the knees, not a squat (%.0f to %.0f degrees)" % [deepest[0], deepest[1]])
	_check(left < 32.0, "his legs are straight when it leaves the hand (%.0f degrees at most)" % left)
	_check(over < 0.02, "his toes stay behind the line (%.0f cm over)" % (over * 100.0))
	_check(lean < 0.2, "and he stays over his feet (%.0f cm off)" % (lean * 100.0))


## Every jump shot of some minutes, at the moment it leaves the hand.
func _shots_taken(home: int, away: int) -> Dictionary:
	var game := LiveGame.new()
	game.begin(_league.teams[home], _league.teams[away], false, 5)
	var seen := {"count": 0, "floor": 0, "lowest": 9.0, "quickest": 9.0, "slowest": 0.0}
	var held := true
	while game.time < 500.0:
		game.step()
		var flies: bool = game.flight.get("kind", "") == "shot"
		if flies and held:
			var man: LiveMan = game.flight["by"]
			if man.act == LiveMan.Do.SHOOT:
				seen["count"] += 1
				seen["floor"] += int(not man.is_up())
				seen["lowest"] = minf(seen["lowest"], float(game.flight["tall"]) - man.tall)
				seen["quickest"] = minf(seen["quickest"], man.since)
				seen["slowest"] = maxf(seen["slowest"], man.since)
		held = not flies
	return seen


## What some minutes of dribbling look like when everybody handles the ball equally well.
func _handles(home: int, away: int, rating: float) -> Dictionary:
	var league := _new_league(3)
	for team: Team in [league.teams[home], league.teams[away]]:
		team.set_order()
		team.rotation()
		for player in team.roster:
			player.ratings["ball_handle"] = rating
	var held := 0
	var all := 0
	var moves := 0
	var lost := 0
	var between := 0
	var wide := 0.0
	var before := 1.0
	var pushed := 0
	# A few games, because a ball is not lost often.
	for of_seed in range(5, 9):
		var game := LiveGame.new()
		game.begin(league.teams[home], league.teams[away], false, of_seed)
		var was_out := false
		while game.time < 700.0:
			game.step()
			if game.dribbling and game.holder:
				var man := game.holder
				all += 1
				held += int(not game.bouncing)
				var falls := game.ball.speed.y
				if game.bouncing and before < 0.0 and falls > 0.0 and game.handle.move == LiveDribble.Move.BETWEEN and man.speed.length() < 1.2:
					between += 1
					wide += Vector2(game.ball.at.x, game.ball.at.z).distance_to(man.at)
				before = falls
				pushed += int(game.bouncing and not was_out)
				moves += int(game.bouncing and not was_out and game.handle.move != LiveDribble.Move.POUND)
				was_out = game.bouncing
			else:
				was_out = false
		for name: String in game.counts:
			if name.begins_with("lost "):
				lost += int(game.counts[name])
	return {"held": held / float(maxi(all, 1)), "moves": moves / float(maxi(pushed, 1)), "lost": lost / float(maxi(pushed, 1)), "between": between, "wide": wide / maxi(between, 1)}


## Presses Watch, lets it run at 16x, skips to the end, and looks for the result in the season.
func _watched() -> void:
	var main := MainScene.instantiate()
	root.add_child(main)
	await process_frame
	var league := _new_league()
	league.take_over(league.teams[0])
	main._on_league_ready(league)
	league.start_season()
	var fixture := league.next_game()
	(main._screen as HubScreen).refresh()
	_check((main._screen as HubScreen)._watch.visible, "the Watch button is there")
	(main._screen as HubScreen)._watch.pressed.emit()
	for i in 200:
		await process_frame
		if main._screen is LiveView:
			break
	var view := main._screen as LiveView
	_check(view != null and view.fixture == fixture, "Watch opens the next game")
	if view == null:
		return
	view.set_speed(4)
	var worst := 0.0
	var bent := 0.0
	var holds := 0
	var far := 0
	while view.sim.time < 100.0:
		await process_frame
		for figure: LiveFigure in view.figures.values():
			if figure.pose and figure.sits <= 0.0:
				for i in 2:
					if figure.hand_ball[i] > 0.95:
						var off := figure.body.missed[i].length()
						if off > 0.3 and off > worst:
							print("      %.1f: hand %d is %.2f off, act %d, high %.2f, dribbles %s, twist %.2f, wants %s from him" % [view.sim.time, i, off, figure.pose.act, figure.high, figure.pose.dribbles, figure.twist, figure.to_local(figure.hand_at[i])])
						worst = maxf(worst, off)
						holds += 1
						far += int(off > 0.2)
				bent = maxf(bent, figure.feet[0].at.distance_to(figure.place))
	# The worst moment of a game is luck, how often it happens isn't.
	_check(worst < 0.60 and far < holds * 0.02, "a hand on the ball reaches it (%.1f%% of the time more than 20 cm off, %.2f m at most)" % [100.0 * far / maxi(holds, 1), worst])
	_check(bent < 1.3, "feet stay under him (%.2f m at most)" % bent)
	view.skip_to_end()
	var from := Time.get_ticks_msec()
	while view.sim.phase != LiveGame.Phase.OVER and Time.get_ticks_msec() - from < 60000:
		await process_frame
	await process_frame
	_check(view._done.visible, "Continue shows at the end (%.1f s to skip)" % ((Time.get_ticks_msec() - from) / 1000.0))
	var result := view.sim.result
	view._done.pressed.emit()
	await process_frame
	_check(fixture.result == result and result != null, "the watched result counts")
	_check(league.user_team.wins + league.user_team.losses == 1 and league.day == fixture.day + 1, "the season goes on the next day")
	_check((main._screen as HubScreen)._current() is GamePage, "and its page opens")
	main.free()
