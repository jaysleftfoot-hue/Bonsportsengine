extends "res://tests/test_base.gd"
## Checks the TV graphics over a live game: what they say, that nothing goes by too fast to read, and that they keep
## clear of each other and of the buttons. Run from the project folder with:
##   godot --headless --path . --script res://tests/live_tv_tests.gd
## Add -- book, speeds, places, news, shootout or view to run only that part.

const SCREENS: Array[Vector2] = [Vector2(1152, 648), Vector2(1152, 720), Vector2(1152, 864), Vector2(1512, 648)]
const FRAME := 1.0 / 30.0


## Stands in for LiveMatch3D and its replays, without a building or figures.
class StandInReplays:
	var is_showing := false
	var _starts_in := -1.0
	var _left := 0.0
	var _gone := 0.0
	var _words: Control


class StandInView extends Node3D:
	var sim: LiveDirector
	var is_test := true
	var _paused := false
	var _speed := 1
	var _replays := StandInReplays.new()
	var _score: Label


func _initialize() -> void:
	await process_frame
	UiKit.make_theme()
	var parts := {"book": _test_book, "speeds": _test_speeds, "places": _test_places, "news": _test_news, "shootout": _test_shootout, "view": _test_view}
	var wanted := OS.get_cmdline_user_args()
	for part: String in parts:
		if wanted.is_empty() or part in wanted:
			await (parts[part] as Callable).call()
	_finish()


func _luck(number: int) -> RandomNumberGenerator:
	var luck := RandomNumberGenerator.new()
	luck.seed = number
	return luck


func _rules(league: League, minutes: float) -> Dictionary:
	var rules := league.rules.duplicate()
	rules["period_minutes"] = minutes
	return rules


func _view_for(league: League, home: Team, away: Team, minutes: float, number: int) -> StandInView:
	var view := StandInView.new()
	view.sim = LiveDirector.create(home, away, _rules(league, minutes), _luck(number))
	var root_box := VBoxContainer.new()
	view._score = Label.new()
	root_box.add_child(view._score)
	var row := HBoxContainer.new()
	root_box.add_child(row)
	for text: String in ["Pause", "1x", "2x", "4x", "8x", "16x", "Broadcast", "End view", "Ice level", "Back to menus"]:
		var button := Button.new()
		button.text = text
		row.add_child(button)
	var layer := CanvasLayer.new()
	layer.add_child(root_box)
	view.add_child(layer)
	root.add_child(view)
	return view


func _tv_for(view: StandInView, on_tv := {}) -> LiveTv:
	var tv := LiveTv.new()
	view.add_child(tv)
	tv.setup(view, on_tv)
	tv.set_process(false)
	return tv


## The network with this design, as in a game of the season or of a series.
func _on_tv(league: League, design: String, home: Team, away: Team) -> Dictionary:
	var networks := Networks.read(league.pack)
	for network: Dictionary in networks["regional"] + networks["prime_time"] + networks["playoffs"]:
		if design in network["design"]:
			var shown := {"network": network, "design": design}
			if network["role"] == "playoffs":
				shown.merge({"round": "Conference finals", "is_final": design == "bsn_crown", "game": 7, "best_of": 7, "teams": [home, away], "wins": [3, 3]})
			return shown
	return Networks.usual()


## Runs one frame of a match with its graphics. The replays go like those of LiveReplays.
func _frame(view: StandInView, tv: LiveTv, clock: Array[float]) -> void:
	var replays := view._replays
	var sim := view.sim
	if replays.is_showing:
		replays._left -= FRAME
		replays.is_showing = replays._left > 0.0
	if not replays.is_showing:
		var goals := sim.goals[0] + sim.goals[1]
		clock[0] += FRAME * view._speed
		while clock[0] >= MatchDirector.STEP:
			sim.step()
			clock[0] -= MatchDirector.STEP
		if replays._starts_in >= 0.0:
			replays._starts_in -= FRAME
			replays._gone += FRAME * view._speed
			if replays._starts_in < 0.0 or replays._gone > 3.0:
				replays._starts_in = -1.0
				replays.is_showing = true
				replays._left = 8.0
		if sim.goals[0] + sim.goals[1] > goals:
			replays._starts_in = LiveReplays.WAITS
			replays._gone = 0.0
	tv.advance(FRAME, false, view._speed, replays.is_showing)


## A man of the visitors goes to the box with this long left. With LivePenalties in the build it goes through its own
## whistle, box and count. Without it nobody calls penalties, so the event and the strength are written down by hand.
func _send_off(sim: LiveDirector, man: LiveGame.Man, foul: String, left: float) -> void:
	var live := sim.live
	var pens: Variant = live.get("pens")
	if pens == null:
		live._note("penalty", man.side, man, {"foul": foul, "minutes": 2})
		sim._strength_held = {"skaters": [5, 4], "empty": [false, false], "left": left}
		return
	var call: RefCounted = ((pens as Object).get_script() as Script).get_script_constant_map()["Call"].new()
	call.set("man", man)
	call.set("foul", foul)
	call.set("spot", man.pos)
	pens.pending.append(call)
	live._set_faceoff(Vector2(10.0, 5.0), 60.0)
	pens.box[-1].left = left


# --- What it says ---

## What doesn't add up between the players of each side and their team, or nothing. A goal into an empty net is a shot
## and a goal of his, and no goalie's. The goal that wins a shootout is on the score and nobody's.
func _off_the_sums(tv: LiveTv) -> String:
	var sim := tv._sim
	var wrong: Array[String] = []
	for side in 2:
		var own := {"g": 0, "s": 0}
		var theirs := {"sv": 0, "ga": 0}
		for player: Player in sim.dressed[side]:
			for key: String in own:
				own[key] += int(tv.book.players.get(player.id, {}).get(key, 0))
		for player: Player in sim.dressed[1 - side]:
			for key: String in theirs:
				theirs[key] += int(tv.book.players.get(player.id, {}).get(key, 0))
		var scored := tv.book.result.scoring.filter(func(goal: Dictionary) -> bool: return goal["side"] == side)
		var empty := scored.filter(func(goal: Dictionary) -> bool: return goal["empty_net"]).size()
		var goals := sim.goals[side] - int(tv.book.result.decided_in == "SO" and tv.book.winner == side)
		var shots: int = tv.book.result.shots[side]
		if own["g"] != goals or scored.size() != goals or own["s"] != shots or theirs["ga"] != goals - empty or theirs["sv"] + theirs["ga"] != shots - empty:
			wrong.append("side %d has %d goals (%d empty net) and %d shots, its players %s, the other goalie %s" % [side, goals, empty, shots, own, theirs])
	return "; ".join(wrong)


func _test_book() -> void:
	var league := _new_league()
	var goals := 0
	var helped := 0
	var wrong: Array[String] = []
	var sums := true
	var engine: Array[String] = []
	for number in 3:
		var home := league.teams[number * 2]
		var away := league.teams[number * 2 + 1]
		for team: Team in [home, away]:
			for player in team.everyone():
				player.stats["g"] = 10 + player.id % 7
				player.stats["a"] = 20 + player.id % 5
		var view := _view_for(league, home, away, 20.0, 40 + number)
		var before := view.sim.result
		var tv := _tv_for(view)
		# Shots the engine counts that were neither saved nor went in, less goals it doesn't count as shots.
		var live := view.sim.live
		var astray := 0
		var flying := {}
		var past := 0
		while not view.sim.is_finished():
			var before_shots: int = live.stats["shots"][0] + live.stats["shots"][1]
			var had := flying
			view.sim.step()
			flying = live._shot.duplicate()
			var goes_in := false
			var gained: int = live.stats["shots"][0] + live.stats["shots"][1] - before_shots
			for event in live.events.slice(past):
				if event["what"] == "goal":
					goes_in = true
					if not had.get("in", false) and gained == 0:
						astray -= 1
			past = live.events.size()
			if tv._in_shootout():
				# Nothing in it counts.
				flying = {}
				goes_in = true
			if had.get("in", false) and not flying.get("in", false) and not goes_in and gained == 0:
				astray += 1
			var news := tv.book.read()
			for event in news:
				if event["what"] != "goal":
					continue
				goals += 1
				var side: int = event["side"]
				var on := view.sim.dressed[side].map(func(player: Player) -> int: return player.id)
				var assists: Array = event["assists"]
				helped += assists.size()
				if not event["player"] in on or event["player"] in assists or assists.size() > 2 or assists.any(func(id: int) -> bool: return not id in on) or (assists.size() == 2 and assists[0] == assists[1]):
					wrong.append(str(event))
				var words := tv._goal_words(event)
				var scorer: Player = view.sim._players[event["player"]]
				if words["name"] != scorer.full_name() or words["facts"][1] != [str(10 + scorer.id % 7), "SEASON"] or words["facts"][0][0] != str(tv.book.players[scorer.id]["g"]):
					wrong.append(str(words))
				for id: int in assists:
					var helper: Player = view.sim._players[id]
					if not ("%s (%d)" % [helper.last_name, 20 + id % 5]) in str(words["line"]):
						wrong.append(str(words["line"]))
		var off := _off_the_sums(tv)
		if off != "":
			sums = false
			print("      game %d: %s" % [number + 1, off])
		var all_shots := tv.book.result.shots[0] + tv.book.result.shots[1]
		var counted := view.sim.shots[0] + view.sim.shots[1]
		if counted - all_shots != astray or tv._state().shots != tv.book.result.shots:
			engine.append("game %d: the engine has %d, the screen %d, %d went past the net" % [number + 1, counted, all_shots, astray])
		elif astray != 0:
			print("      game %d: the engine counts %d shots and the screen %d, because %d beat the goalie and missed the net" % [number + 1, counted, all_shots, astray])
		var summary := tv._summary()
		_check(summary["tag"].begins_with("FINAL") and summary["big"] == [str(view.sim.goals[0]), str(view.sim.goals[1])], "the end of game %d says %s, %s" % [number + 1, summary["tag"], summary["big"]])
		_check(view.sim.result == before, "the match keeps its own result")
		view.queue_free()
		await process_frame
	_check(goals > 0 and wrong.is_empty(), "%d goals with the right scorer, assists and season totals%s" % [goals, "" if wrong.is_empty() else ": " + ", ".join(wrong.slice(0, 3))])
	_check(helped > goals * 0.8 and helped <= goals * 2, "%.2f assists for every goal" % (float(helped) / maxi(goals, 1)))
	_check(sums, "goals, shots and saves of the players add up to those of the teams")
	_check(engine.is_empty(), "and to what the engine counts, but for shots that went past the net: %s" % [engine])


# --- How long it stays ---

func _test_speeds() -> void:
	var league := _new_league()
	for speed: int in [1, 2, 4, 8, 16]:
		var home := league.teams[3]
		var away := league.teams[9]
		var view := _view_for(league, home, away, 10.0, 7)
		view._speed = speed
		var tv := _tv_for(view)
		var clock: Array[float] = [0.0]
		var kinds := {}
		var shortest := INF
		var quick := ""
		var up := 0.0
		var said := ""
		var news := ""
		var news_for := 0.0
		var shortest_news := INF
		var shortest_arm := INF
		var bad := 0
		var replayed := 0
		var was_replay := false
		var ends: Array[String] = []
		var was_end := false
		var over := 0.0
		var frames := 0
		while over < 25.0 and frames < 400000:
			frames += 1
			_frame(view, tv, clock)
			if view.sim.is_finished() and not view._replays.is_showing and view._replays._starts_in < 0.0:
				over += FRAME
			var third := tv.third
			var now := str(third.c.get("tag", "")) + str(third.c.get("name", "")) if third.is_up() else ""
			if now != said:
				if said != "" and up < shortest:
					shortest = up
					quick = said
				said = now
				up = 0.0
				if now != "":
					kinds[third.c["kind"]] = int(kinds.get(third.c["kind"], 0)) + 1
			up += FRAME
			# How long each line of news can be seen. One that a replay cuts off doesn't count.
			var told := tv.bug._news if tv.bug._news_shown > 0.0 else ""
			if told != news or view._replays.is_showing:
				if news != "" and not view._replays.is_showing:
					if news.begins_with(LiveTv.DELAYED):
						shortest_arm = minf(shortest_arm, news_for)
					else:
						shortest_news = minf(shortest_news, news_for)
				news = told if not view._replays.is_showing else ""
				news_for = 0.0
			news_for += FRAME
			# During a replay only its own goal is up, and the score graphic is away.
			if view._replays.is_showing:
				if tv.bug.visible or not third.is_up() or third.c["kind"] != "goal" or not third.is_replay():
					bad += 1
				if not was_replay:
					replayed += 1
			elif not tv.bug.visible or (third.is_up() and third.is_replay()):
				bad += 1
			was_replay = view._replays.is_showing
			var is_end := tv.bug.state.clock == "END"
			if is_end and not was_end:
				ends.append(tv.bug.state.period)
			was_end = is_end
		var goals := view.sim.goals[0] + view.sim.goals[1]
		print("      %dx: %s, %d goals, shortest %s %.1f s, news %.1f s, delayed penalty %.1f s" % [speed, kinds, goals, quick, shortest, shortest_news, shortest_arm])
		_check(shortest >= LiveTv.LEAST, "%dx: every lower third stays long enough to read" % speed)
		_check(shortest_news >= LiveTv.NEWS_LEAST - 0.05, "%dx: news stays long enough to read" % speed)
		# The one line that may go sooner, because the call makes it untrue.
		_check(shortest_arm >= LiveTv.DELAYED_LEAST - 0.05 and (speed <= LiveTv.MOST_RATE or shortest_arm == INF), "%dx: that of a delayed penalty never just flashes" % speed)
		_check(int(kinds.get("goal", 0)) >= mini(goals, 1) and replayed > 0 and bad == 0, "%dx: %d replays with the goal's graphic and nothing else" % [speed, replayed])
		# With LiveRules it also says so for a moment after the last one, until the game is over.
		_check(ends == ["1ST", "2ND"] or ends == ["1ST", "2ND", "3RD"] and view.sim.live.get("law") != null, "%dx: the clock says END between periods: %s" % [speed, ends])
		_check(tv.third.is_up() and tv.third.c["kind"] == "summary" and tv.third.c["tag"].begins_with("FINAL"), "%dx: it ends with the final score" % speed)
		if speed == 1:
			# Overtime is one more.
			_check(int(kinds.get("summary", 0)) == view.sim.period, "1x: a summary after every period (%d of %d)" % [int(kinds.get("summary", 0)), view.sim.period])
			_check(int(kinds.get("matchup", 0)) == 1, "1x: the teams at the first quiet stoppage")
		if speed > 2:
			_check(int(kinds.get("summary", 0)) == 1 and not kinds.has("matchup") and not kinds.has("player"), "%dx: no quiet graphics" % speed)
		view.queue_free()
		await process_frame
	# The graphics must not change the game.
	var alone := LiveDirector.create(league.teams[3], league.teams[9], _rules(league, 10.0), _luck(7))
	var shown := _view_for(league, league.teams[3], league.teams[9], 10.0, 7)
	var watcher := _tv_for(shown)
	for i in 14000:
		alone.step()
		shown.sim.step()
		watcher.advance(MatchDirector.STEP, false, 1.0, false)
	_check(alone.live.events.size() == shown.sim.live.events.size() and alone.puck == shown.sim.puck and alone.goals == shown.sim.goals, "the game goes the same way with and without graphics")
	shown.queue_free()


# --- Where it stands ---

func _test_places() -> void:
	var league := _new_league()
	var home := league.teams[0]
	var away := league.teams[5]
	for design in Networks.DESIGNS:
		var touching: Array[String] = []
		for screen in SCREENS:
			root.size = Vector2i(screen)
			var view := _view_for(league, home, away, 10.0, 3)
			var tv := _tv_for(view, _on_tv(league, design, home, away))
			await process_frame
			await process_frame
			var picture := Rect2(Vector2.ZERO, tv.bug.size)
			var bug := Rect2(tv.bug.origin(), tv.bug.box)
			var row := tv.row_area()
			if row.intersects(bug.grow(2.0)) or not picture.encloses(row):
				touching.append("buttons %s, score %s in %s" % [row, bug, screen])
			for words: Dictionary in [TvFacts.matchup(home, away, tv._on_tv), TvFacts.goal(view.sim, {"player": view.sim.dressed[0][0].id, "side": 0, "assists": [], "strength": "EV", "empty_net": false, "period": 1, "time": 30.0})]:
				tv.third.put(words)
				tv.third.shown = 1.0
				if tv.third.area_used().intersects(row) or tv.third.area_used().intersects(bug):
					touching.append("%s %s, buttons %s, score %s in %s" % [words["kind"], tv.third.area_used(), row, bug, screen])
			view.queue_free()
			await process_frame
		_check(touching.is_empty(), "%s: the score, the names, the notice and the buttons keep clear of each other%s" % [design, "" if touching.is_empty() else ": " + touching[0]])
	root.size = Vector2i(1152, 648)
	var shown := LiveTv.plan_for(league, league.teams[0])
	var names := {}
	for team in league.teams:
		names[LiveTv.plan_for(league, team)["design"]] = true
	_check(shown.has("network") and names.size() == 4, "every home team has its own network: %s" % ", ".join(names.keys()))


# --- What others write down ---

func _test_news() -> void:
	var league := _new_league()
	var view := _view_for(league, league.teams[1], league.teams[2], 20.0, 5)
	var tv := _tv_for(view)
	var sim := view.sim
	var live := sim.live
	var who := live.sides[1].on[0]
	var late: Array[String] = []
	for i in 200:
		sim.step()
	var clear := func() -> void:
		live.phase = LiveGame.Phase.WAIT
		live._wait = 60.0
		sim._sync(Vector3.ZERO, true)
		for i in 400:
			tv.advance(FRAME, false, 1.0, false)
	clear.call()
	_send_off(sim, who, "tripping", 103.0)
	for i in 60:
		tv.advance(FRAME, false, 1.0, false)
	_check(tv.third.is_up() and tv.third.c["kind"] == "penalty" and tv.third.c["name"] == who.player.full_name() and tv.third.c["line"] == "Tripping", "a penalty that is written down gets its graphic")
	_check(tv.bug.alert(0) == "POWER PLAY  1:43", "the score graphic has the power play: %s" % tv.bug.alert(0))
	_check(tv.book.so_far()["pp"] == [1, 0], "and it counts as a power play")
	clear.call()
	live._note("icing", 0, null)
	tv.advance(FRAME, false, 1.0, false)
	_check(tv.bug._news == "Icing, %s" % sim._teams[0].name, "icing is news: %s" % tv.bug._news)
	live._note("tell", -1, null, {"text": "One"})
	live._note("tell", -1, null, {"text": "Two"})
	tv.advance(FRAME, false, 1.0, false)
	_check(tv.bug._news.begins_with("Icing"), "the next news waits until it could be read")
	for i in 60:
		tv.advance(FRAME, false, 1.0, false)
	_check(tv.bug._news == "Two", "and then the latest comes")
	clear.call()
	live._note("penalty", 1, who, {"foul": "hooking", "minutes": 2})
	for i in 60:
		tv.advance(FRAME, false, 8.0, false)
	_check(not tv.third.is_up() and "hooking" in tv.bug._news, "at 8x a penalty is news instead: %s" % tv.bug._news)
	# The line about a delayed penalty: not at all when the call comes at once or the game goes fast, and otherwise long
	# enough to be read, but no longer than that after the call.
	var told := 0
	for speed: int in [1, 2, 8]:
		for soon: float in [0.1, 0.5, 0.9, 1.5, 2.0, 5.0]:
			for waiting: bool in [false, true]:
				for wiped: bool in [false, true]:
					clear.call()
					if waiting:
						live._note("offside", 0, null)
					live._note("delayed", 1, null)
					var up := 0.0
					var stayed := 0.0
					for i in ceili(soon / FRAME) + 300:
						if i == ceili(soon / FRAME):
							if wiped:
								live._note("goal", 0, live.sides[0].on[0], {"strength": "EV", "assists": [], "empty_net": false})
							else:
								live._note("penalty", 1, who, {"foul": "holding", "minutes": 2})
						tv.advance(FRAME, false, speed, false)
						if tv.bug._news.begins_with("Delayed") and tv.bug._news_shown > 0.0:
							up += FRAME
							if i >= ceili(soon / FRAME):
								stayed += FRAME
					told += int(up > 0.0)
					var expected := speed <= 2 and soon > (LiveTv.NEWS_LEAST if waiting else LiveTv.DELAYED_WAIT) + 0.05
					if (up > 0.0) != expected or (up > 0.0 and up < LiveTv.DELAYED_LEAST - 0.05) or stayed > LiveTv.DELAYED_LEAST + 0.3:
						late.append("%dx, over after %.1f s%s%s: up %.1f s, %.1f s of it too late" % [speed, soon, ", waiting" if waiting else "", ", by a goal" if wiped else "", up, stayed])
	_check(late.is_empty() and told > 0, "the news of a delayed penalty never flashes and is gone with the call: %d shown, wrong: %s" % [told, late])
	# A replay in the middle of a line. If it could be read, the rest of it doesn't flash up after the replay. If it
	# couldn't, it comes again, for as long as any other.
	for before: float in [0.5, LiveTv.NEWS_LEAST + 0.7]:
		clear.call()
		live._note("offside", 0, null)
		for i in ceili(before / FRAME):
			tv.advance(FRAME, false, 8.0, false)
		for i in 30:
			tv.advance(FRAME, false, 8.0, true)
		var after := 0.0
		for i in 400:
			tv.advance(FRAME, false, 8.0, false)
			after += FRAME if tv.bug._news_shown > 0.0 else 0.0
		var is_read := before >= LiveTv.NEWS_LEAST
		_check(after == 0.0 if is_read else after >= LiveTv.NEWS_LEAST, "news up for %.1f s before a replay is there for %.1f s after it" % [before, after])
	clear.call()
	# A goal into an empty net: a shot and a goal of his, and nothing against the goalie on the bench.
	var goalie: int = tv.book.goalies[1]
	var against := int(tv.book.players.get(goalie, {}).get("ga", 0))
	var his := live.sides[0].on[0]
	var had: Dictionary = tv.book.players.get(his.player.id, {}).duplicate()
	var shots_had: int = tv.book.result.shots[0]
	live.stats["goals"][0] += 1
	live._note("goal", 0, his, {"strength": "EV", "assists": [], "empty_net": true})
	sim._sync(Vector3.ZERO, true)
	tv.advance(FRAME, false, 1.0, false)
	var has: Dictionary = tv.book.players[his.player.id]
	_check(int(has["g"]) == int(had.get("g", 0)) + 1 and int(has["s"]) == int(had.get("s", 0)) + 1 and tv._state().shots[0] == shots_had + 1 and int(tv.book.players.get(goalie, {}).get("ga", 0)) == against, "a goal into an empty net is a shot, and not against the goalie")
	clear.call()
	# A goal that says how strong they were and who helped.
	var mates := live.sides[0].on
	live.stats["goals"][0] += 1
	live._note("goal", 0, mates[0], {"strength": "PP", "assists": [mates[1].player.id], "empty_net": false})
	if live.get("pens"):
		# What LiveGame._goal does next: the penalties count the goals on a power play themselves.
		live.get("pens").scored(live, 0, mates[0])
	sim._sync(Vector3.ZERO, true)
	for i in 60:
		tv.advance(FRAME, false, 1.0, false)
	_check(tv.third.c.get("note", "") == "POWER PLAY" and mates[1].player.last_name in tv.third.c["line"] and tv.book.so_far()["ppg"][0] == 1, "a goal takes the strength and assists it is told")
	# Decided in a shootout.
	live.stats["goals"] = [2, 2]
	live.phase = LiveGame.Phase.OVER
	live._note("final", -1, null, {"decided_in": "SO", "winner": 1})
	sim._sync(Vector3.ZERO, true)
	for i in 400:
		tv.advance(FRAME, false, 1.0, false)
	_check(tv.third.c["tag"] == "FINAL IN A SHOOTOUT" and tv.third.c["side"] == 1 and tv.bug.state.winner == 1 and tv.book.result.goals == [2, 2], "a shootout names its winner")
	view.queue_free()
	await process_frame


# --- After overtime ---

## A game that goes to a shootout, at the speed of life and fast. The summary of the overtime has to be gone before the
## first shooter starts, and nothing of the shootout counts for anybody.
func _test_shootout() -> void:
	var league := _new_league()
	for speed: int in [1, 8]:
		var view: StandInView
		for number in range(1, 40):
			var rules := _rules(league, 0.4)
			rules["overtime_minutes"] = 0.3
			var sim := LiveDirector.create(league.teams[number % 32], league.teams[(number + 5) % 32], rules, _luck(number))
			while not sim.live.is_over():
				sim.live.step()
			if sim.live.law.decided_in == "SO":
				view = _view_for(league, league.teams[number % 32], league.teams[(number + 5) % 32], 0.4, number)
				view.sim = LiveDirector.create(league.teams[number % 32], league.teams[(number + 5) % 32], rules, _luck(number))
				break
		if view == null:
			_check(false, "a game that goes to a shootout")
			return
		view._speed = speed
		var tv := _tv_for(view)
		var clock: Array[float] = [0.0]
		var tags := {}
		var over_play := 0.0
		var attempts := 0
		var counted := {}
		var over := 0.0
		while over < 5.0:
			_frame(view, tv, clock)
			var law := view.sim.live.law
			if view.sim.is_finished():
				over += FRAME
				continue
			if not law.in_shootout():
				continue
			if counted.is_empty():
				counted = {"players": tv.book.players.duplicate(true), "shots": tv._state().shots.duplicate()}
			if tv.third.is_up():
				tags[tv.third.c.get("tag", "")] = true
				if view.sim.phase == MatchDirector.Phase.PLAY:
					over_play += FRAME
			attempts = law.results[0].size() + law.results[1].size()
		_check(attempts >= 2 and over_play == 0.0, "%dx: nothing covers an attempt of the shootout (%.1f s of it covered, seen: %s)" % [speed, over_play, tags.keys()])
		if speed == 1:
			_check(tags.keys() == ["END OF OVERTIME"], "the overtime is summed up before the shootout: %s" % [tags.keys()])
		_check(tv.book.players == counted["players"] and tv.book.result.shots == counted["shots"], "%dx: the attempts count for no player and no team" % speed)
		var off := _off_the_sums(tv)
		_check(off == "", "%dx: after a shootout the players still add up to their teams %s" % [speed, off])
		var summary := tv._summary()
		_check(summary["tag"] == "FINAL IN A SHOOTOUT" and absi(int(summary["big"][0]) - int(summary["big"][1])) == 1, "%dx: it ends %s, %s" % [speed, summary["tag"], summary["big"]])
		view.queue_free()
		await process_frame


# --- The real view ---

func _test_view() -> void:
	var league := _new_league()
	var view := LiveMatch3D.new()
	view.is_test = true
	view.on_tv = LiveTv.plan_for(league, league.teams[2])
	view.setup(league.teams[2], league.teams[7], league.rules, _luck(11), Sponsors.for_arena(league.sponsors, league.teams[2], league.teams))
	root.add_child(view)
	await process_frame
	var tv: LiveTv
	for child in view.get_children():
		if child is LiveTv:
			tv = child
	_check(tv != null and tv.bug.visible and not view._score.visible, "the live view has its score graphic and no line of text")
	var notices := view.find_children("*", "Label", true, false).filter(func(label: Label) -> bool: return label.text == LiveTv.TEST_NOTICE and label.is_visible_in_tree())
	_check(notices.size() == 1, "it says once that the game doesn't count")
	var left := [false]
	view.left.connect(func() -> void: left[0] = true)
	for button: Button in view.find_children("*", "Button", true, false):
		if button.text == "Back to menus" and button.is_visible_in_tree():
			button.pressed.emit()
	_check(left[0], "and has a button back to the menus")
	# A goal with the real replays.
	for i in 120:
		await process_frame
	view.sim.live.phase = LiveGame.Phase.PLAY
	var saw_live := false
	var saw_replay := false
	var saw_after := false
	view._speed = 4
	for i in 60:
		await process_frame
	view.sim.live._last = view.sim.live.sides[0].on[0]
	view.sim.live._shot = {}
	view.sim.live.puck.launch(Vector3(27.5, 0.2, 0), Vector3(1, 0, 0))
	view.sim.live._goal()
	view._speed = 1
	var began := Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < 25000 and not saw_after:
		await process_frame
		if view._replays.is_showing:
			saw_replay = saw_replay or (tv.third.is_up() and tv.third.is_replay() and not tv.bug.visible)
		elif saw_replay:
			saw_after = tv.bug.visible and not (tv.third.is_up() and tv.third.is_replay())
		elif tv.third.is_up() and tv.third.c["kind"] == "goal":
			saw_live = true
	_check(saw_live and saw_replay and saw_after, "a goal is told live, with its replay, and is gone after it (%s %s %s)" % [saw_live, saw_replay, saw_after])
	view.queue_free()
	await process_frame
