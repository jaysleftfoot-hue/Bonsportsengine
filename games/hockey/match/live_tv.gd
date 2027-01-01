class_name LiveTv
extends Node
## The TV graphics over a game that is being played live: the network's score graphic, its lower thirds, the summary
## between periods and at the end, and the row with the notice and the buttons, kept clear of all of it. The designs and
## words are those of the watched match (Scorebug, LowerThird, TvFacts). Only when they come up is decided here, because
## a live game knows nothing ahead of time and may run sixteen times as fast as life.
##
## It only watches. Whoever adds something to the game writes it down in LiveGame.events and it shows up here:
##   goal                   strength ("EV", "PP", "SH"), empty_net, assists (ids). All optional
##   penalty, fight         foul, minutes, and other (the player who goes off with him)
##   icing, offside, delayed, goalie_pulled, shootout_goal, shootout_miss, tell   a line of news. A tell brings its own text
##   period_end             the period is over, even if the next one hasn't begun
##   final                  decided_in ("REG", "OT", "SO") and winner (0, 1 or -1)
## Power plays and their clocks come from LiveDirector.strength(), and the names of periods from is_overtime() and
## period_text(). LiveGame.law.facts() says when there is a shootout.

## Faster than this, quiet graphics and penalties stay away and the score graphic tells the news.
const MOST_RATE := TvDesk.MOST_RATE
## Everything that comes up stays at least this long, in real seconds, whatever the game does meanwhile.
const LEAST := 2.8
## A quiet one only comes up if the stoppage leaves it this long, in real seconds.
const WORTH_IT := 3.0
## Seconds after a goal until its graphic comes up. The replay starts soon after and it stays on through it.
const GOAL_DELAY := 0.35
## News goes by at most this much faster than in the game, so that it always stays for about three seconds.
const NEWS_RATE := 3.0
const DELAYED := "Delayed penalty, "
## The arm is often up for only half a second, so its news waits this long and stays out if the call has come by then.
## Once it is up it stays at least the second time, which is over about when the penalty's own graphic comes up.
const DELAYED_WAIT := 0.8
const DELAYED_LEAST := 1.0
## How long a line of news stays before the next one may replace it, and how long that one is still news, in seconds.
const NEWS_LEAST := 1.6
const NEWS_OLD := 6.0
const MARGIN := 16.0
const TEST_NOTICE := "FRIENDLY - DOES NOT COUNT"

var bug: BseScorebug
var third: BseLowerThird
var book: LiveTvBook

var _view: Node3D
var _sim: LiveDirector
var _on_tv := {}
## What comes next: { words, wait (real seconds until then), stays }.
var _waiting: Array[Dictionary] = []
## How long the one that is up has been, in real seconds.
var _age := 0.0
var _is_replay := false
var _last_goal := {}
## The words for every goal and penalty so far, for its replay.
var _told := {}
## What a replay is showing the words of, and what was up before it and comes back.
var _replayed := {}
var _cut_off := {}
var _was := MatchDirector.Phase.LINE_UP
var _period := 1
## The period that has just ended, until the next one starts, or 0.
var _break := 0
var _summed_up := 0
var _is_over := false
var _with_teams := true
var _last_quiet := -TvDesk.QUIET_GAP / 2.0
var _turn := 0
var _seen := {}
var _news_age := INF
var _next_news := ""
var _next_age := 0.0
## The news of a raised arm: what it says, how long until it comes up, or -1, and whether it has to go.
var _delayed := ""
var _delayed_in := -1.0
var _delayed_ends := false
var _row: Control


## Which network shows a game of this league that isn't one of the schedule: the one of the home team's own games.
static func plan_for(league: League, home: Team) -> Dictionary:
	var network: Dictionary = Networks.regional(league.teams, Networks.read(league.pack)["regional"]).get(home.id, {})
	return Networks.usual() if network.is_empty() else {"network": network, "design": network["design"][0]}


func setup(view: Node3D, on_tv := {}) -> void:
	_view = view
	_sim = view.sim
	_on_tv = on_tv if not on_tv.is_empty() else Networks.usual()
	Networks.on_air = _on_tv["network"]
	book = LiveTvBook.new(_sim)
	_period = _sim.period
	var layer := CanvasLayer.new()
	add_child(layer)
	bug = Scorebug.create(_on_tv, _sim._teams[0], _sim._teams[1])
	layer.add_child(bug)
	third = LowerThird.make(_on_tv, _sim._teams[0], _sim._teams[1], bug)
	layer.add_child(third)
	_place_row()
	_tell("%s at %s" % [_sim._teams[1].full_name(), _sim._teams[0].full_name()])


func _process(delta: float) -> void:
	if _sim:
		advance(delta, bool(_view._paused), float(_view._speed), _replay("is_showing", false))


## One picture of the match. delta is in real seconds.
func advance(delta: float, paused: bool, speed: float, replaying: bool) -> void:
	if replaying != _is_replay:
		if replaying:
			_begin_replay()
		else:
			_end_replay(speed)
	var real := 0.0 if paused else delta
	third.advance(delta, 0.0 if paused else 1.0)
	_age = _age + real if third.is_up() else 0.0
	if replaying:
		return
	var news := book.read()
	_follow_periods()
	for event in news:
		_take(event, speed)
	bug.show_state(_state())
	bug.advance(delta, 0.0 if paused or _sim.is_finished() else minf(speed, NEWS_RATE))
	_run_news(real, speed)
	_direct(real, speed)
	_was = _sim.phase


## The match has gone on a long way unseen: what happened there is no news any more, only that the period is over.
func jump() -> void:
	for event in book.read():
		if event["what"] == "period_end":
			_break = event["period"]
	_period = _sim.period
	_waiting.clear()
	_last_goal = {}
	_forget_delayed()
	_next_news = ""
	bug.jump(_state())
	_news_age = INF
	third.clear()
	_age = 0.0


# --- The score graphic ---

## The match as the score graphic shows it. Between periods it still shows the one that is over.
func _state() -> BugState:
	var state: BugState = book.ask(func() -> BugState: return BugState.read(_sim))
	if state.finished:
		return state
	if _in_shootout():
		state.clock = "SHOOTOUT"
		state.period = ""
		state.share = 0.0
	elif _break > 0:
		state.clock = "END"
		state.period = TvFacts.period_name(_sim, _break)
		state.share = 0.0
	return state


func _in_shootout() -> bool:
	var law: Variant = _sim.live.get("law")
	if not law is Object or not (law as Object).has_method("facts"):
		return false
	var facts: Dictionary = (law as Object).call("facts")
	# Also after the last shot, until the match is over.
	return facts.get("stage", "") == "shootout" or facts.get("decided_in", "") == "SO"


## A line of news, once the last one could be read. Of several that come at once the latest wins.
func _tell(text: String) -> void:
	if _news_age < NEWS_LEAST:
		_next_news = text
		_next_age = 0.0
		return
	bug.tell(text)
	_news_age = 0.0
	_next_news = ""


func _run_news(real: float, speed: float) -> void:
	_news_age += real
	_next_age += real
	if _delayed_in >= 0.0:
		_delayed_in -= real
		if _delayed_in < 0.0 and speed <= MOST_RATE:
			_tell(_delayed)
	if _delayed_ends and (_news_age >= DELAYED_LEAST or not bug._news.begins_with(DELAYED)):
		_delayed_ends = false
		if bug._news.begins_with(DELAYED):
			bug._news_left = 0.0
			_news_age = NEWS_LEAST
	if _next_news != "" and _news_age >= NEWS_LEAST:
		if _next_age < NEWS_OLD:
			_tell(_next_news)
		_next_news = ""


# --- What has happened ---

func _take(event: Dictionary, speed: float) -> void:
	var side: int = event["side"]
	var name := _sim._teams[side].name if side >= 0 else ""
	match event["what"]:
		"goal":
			_calm_down()
			_forget_delayed()
			_last_goal = _goal_words(event)
			_told[_key(event)] = _last_goal
			# Whatever else was about to come is old now.
			_waiting.clear()
			if _last_goal.is_empty():
				_tell("Goal, %s" % name)
			else:
				_queue(_last_goal, GOAL_DELAY, TvDesk.GOAL_TIME)
		"penalty", "fight":
			_calm_down()
			_forget_delayed()
			var words := _penalty_words(event)
			if words.is_empty():
				return
			_told[_key(event)] = words
			if speed > MOST_RATE:
				_tell("%s: %s, %s minutes for %s" % [name, words["short"], event.get("minutes", 5), str(words["brief"]).to_lower()])
			else:
				_queue(words, 0.8, TvDesk.PENALTY_TIME)
		"icing", "offside":
			_tell("%s, %s" % [str(event["what"]).capitalize(), name])
		"delayed":
			_delayed = DELAYED + name
			_delayed_in = DELAYED_WAIT if speed <= MOST_RATE else -1.0
		"goalie_pulled":
			_tell("%s pull their goalie" % name)
		"injury":
			var hurt: Player = _sim._players.get(event["player"])
			if hurt:
				_tell("%s: %s is hurt and won't return" % [name, hurt.last_name])
		"goalie_change":
			var relief: Player = _sim._players.get(event["player"])
			if relief:
				_tell("%s: %s takes over in net" % [name, relief.last_name])
		"shootout_goal", "shootout_miss":
			var who: Player = _sim._players.get(event.get("shooter", event["player"]))
			if who:
				_tell("Shootout: #%d %s %s" % [who.number, who.last_name, "scores" if event["what"] == "shootout_goal" else "is stopped"])
		"period_end":
			_break = event["period"]
		"tell":
			var said := str(event.get("text", ""))
			# The goalie's own event has told that already.
			if not "PULL THEIR GOALIE" in said.to_upper():
				_tell(said)


static func _key(event: Dictionary) -> String:
	return "%s %s %s %s" % [event["what"], event["period"], event["time"], event["player"]]


## The arm has come down: the call is made, or a goal wiped it out.
func _forget_delayed() -> void:
	_delayed_in = -1.0
	if _next_news.begins_with(DELAYED):
		_next_news = ""
	_delayed_ends = bug._news.begins_with(DELAYED) and bug._news_left > 0.0


## No quiet graphic soon after the news.
func _calm_down() -> void:
	_last_quiet = maxf(_last_quiet, book.now() - TvDesk.QUIET_GAP + TvDesk.AFTER_NEWS)


func _goal_words(goal: Dictionary) -> Dictionary:
	if not _sim._players.has(goal["player"]):
		return {}
	var words: Dictionary = book.ask(func() -> Dictionary: return TvFacts.goal(_sim, goal))
	if not _view.is_test:
		return words
	# Nothing of tonight goes into his season, so the season is what the menus say and tonight stands next to it.
	var scorer: Player = _sim._players[goal["player"]]
	words["facts"] = [[str(book.players[scorer.id]["g"]), "TONIGHT"], [str(TvFacts.total(_sim, scorer, "g")), "PLAYOFFS" if TvFacts.is_playoff(_sim) else "SEASON"], words["facts"][-1]]
	var helpers: Array[String] = []
	for id: int in goal["assists"]:
		var helper: Player = _sim._players[id]
		helpers.append("%s (%d)" % [helper.last_name, TvFacts.total(_sim, helper, "a")])
	if not helpers.is_empty():
		words["line"] = "%s: %s" % ["Assist" if helpers.size() == 1 else "Assists", ", ".join(helpers)]
		if helpers.size() == 1:
			words["brief"] = words["line"]
	return words


func _penalty_words(event: Dictionary) -> Dictionary:
	if not _sim._players.has(event["player"]):
		return {}
	var play := event.duplicate()
	if play.has("other") and not _sim._players.has(play["other"]):
		play.erase("other")
	return TvFacts.penalty(_sim, play)


## Notices the end of a period: either the game says so, or it is already in the next one.
func _follow_periods() -> void:
	if _sim.is_finished():
		_break = 0
	elif _sim.period > _period:
		_break = _period
	elif _sim.is_period_over() and _break == 0 and not _in_shootout():
		_break = _sim.period
	elif _sim.phase == MatchDirector.Phase.PLAY:
		_break = 0
	_period = _sim.period


# --- When a lower third comes up ---

func _queue(words: Dictionary, wait: float, stays: float) -> void:
	_waiting.append({"words": words, "wait": wait, "stays": stays})


func _direct(real: float, speed: float) -> void:
	var in_play := _sim.phase == MatchDirector.Phase.PLAY
	if _sim.is_finished():
		if not _is_over:
			_is_over = true
			_waiting.assign(_waiting.filter(_is_goal))
			_queue(_summary(), 1.2, INF)
	else:
		if _break > 0 and _summed_up != _break and not _is_goal_due():
			_summed_up = _break
			if _break >= int(_sim._rules["periods"]) and _sim.goals[0] != _sim.goals[1]:
				# The final score is next.
				return
			if speed > MOST_RATE:
				_tell("End of overtime" if _break > int(_sim._rules["periods"]) else "End of the %s period" % TvFacts.period_name(_sim, _break).to_lower())
			else:
				_queue(_summary(), 0.3, INF)
		elif _was == MatchDirector.Phase.PLAY and not in_play:
			_fill_a_break(speed)
		if (in_play or _drops_soon() or speed > MOST_RATE) and not _is_goal_due():
			# The puck is about to be in play: the picture has to be clear. A goal waits for its replay, however fast the game is.
			_waiting.clear()
			if third.is_up() and _age >= LEAST:
				third.take_off()
			return
	if _waiting.is_empty():
		return
	var next := _waiting[0]
	next["wait"] -= real
	if next["wait"] > 0.0 or (not _is_goal(next) and _is_replay_due()):
		return
	if third.is_up():
		# A goal doesn't wait for anything. The others wait until the last one could be read.
		if not third.is_leaving() and (_is_goal(next) or (third._left == INF and _age >= LEAST)):
			third.take_off()
		return
	_waiting.pop_front()
	third.put(next["words"], next["stays"])
	_age = 0.0


static func _is_goal(next: Dictionary) -> bool:
	return next["words"]["kind"] == "goal"


## A goal whose graphic hasn't come up yet or whose replay is still to come.
func _is_goal_due() -> bool:
	return _is_replay_due() or _waiting.any(_is_goal)


## The replay of a goal is about to start. One of a penalty leaves time to read who goes off.
func _is_replay_due() -> bool:
	return _replay("_starts_in", -1.0) >= 0.0 and _replay("due", "goal") != "penalty"


## The faceoff is about to happen. The linesman waits for those who aren't in their places yet, and so does this.
func _drops_soon() -> bool:
	if _in_shootout():
		# Nobody drops a puck there: the shooter starts when the wait is over.
		return _sim.phase == MatchDirector.Phase.LINE_UP and _sim.live._wait < TvDesk.CLEAR
	return _sim.phase == MatchDirector.Phase.LINE_UP and _sim.time_to_faceoff() < TvDesk.CLEAR and _sim.live._lined_up()


func _summary() -> Dictionary:
	var words: Dictionary = book.ask(func() -> Dictionary: return TvFacts.summary(_sim, book.so_far(), _on_tv))
	if _break > 0 and not _sim.is_finished():
		words["tag"] = "END OF " + ("OVERTIME" if _break > int(_sim._rules["periods"]) else TvFacts.period_name(_sim, _break) + " PERIOD")
	return words


## A player, a goalie or the two teams, if it has been quiet for long enough and there is time to read it.
func _fill_a_break(speed: float) -> void:
	var now := book.now()
	if speed > MOST_RATE or _break > 0 or _in_shootout() or not _waiting.is_empty() or third.is_up() or now - _last_quiet < TvDesk.QUIET_GAP:
		return
	if (_sim.time_to_faceoff() - TvDesk.CLEAR) / maxf(speed, 0.1) - 0.8 < WORTH_IT:
		return
	if _with_teams and _sim.period == 1:
		_with_teams = false
		_last_quiet = now
		_queue(TvFacts.matchup(_sim._teams[0], _sim._teams[1], _on_tv), 0.8, TvDesk.QUIET_TIME)
		return
	var words := TvFacts.someone(_sim, book.so_far(), _turn, _seen)
	_turn += 1
	if words.is_empty():
		return
	if _view.is_test and words["kind"] == "player":
		var who: Player = _sim._players[words["id"]]
		var g := TvFacts.total(_sim, who, "g")
		var a := TvFacts.total(_sim, who, "a")
		words["facts"] = [[str(g), TvFacts._many("GOAL", g)], [str(a), TvFacts._many("ASSIST", a)], [str(g + a), TvFacts._many("POINT", g + a)]]
	_last_quiet = now
	_seen[words["id"]] = true
	_queue(words, 0.8, TvDesk.QUIET_TIME)


# --- Replays ---

## Whatever LiveReplays knows under this name.
func _replay(what: String, otherwise: Variant) -> Variant:
	var replays: Variant = _view.get("_replays")
	var known: Variant = (replays as Object).get(what) if replays is Object else null
	return known if known != null else otherwise


## The graphic of the goal or the penalty stays on through its replay, now with a tag that says so, or comes up with it.
func _begin_replay() -> void:
	_is_replay = true
	_cut_news()
	_waiting.assign(_waiting.filter(func(next: Dictionary) -> bool: return not _is_goal(next)))
	bug.hide()
	bug._goal_side = -1
	var shown: Dictionary = _replay("event", {})
	_replayed = _last_goal if shown.is_empty() else _told.get(_key(shown), {})
	_cut_off = third.c if third.is_up() and not third.is_leaving() and third._left == INF and not third.c["kind"] in ["goal", "penalty"] else {}
	if _replayed.is_empty():
		third.clear()
	else:
		var words := _replayed.duplicate()
		words["replay"] = true
		if third.is_up() and not third.is_leaving() and third.c["kind"] == words["kind"]:
			third.c = words
			third._left = INF
			third.queue_redraw()
		else:
			third.put(words)
			_age = 0.0


## A line of news that a replay cuts off. The rest of one that could be read would only flash up afterwards, so it is
## over. One that couldn't be read yet comes again after the replay, for as long as any other.
func _cut_news() -> void:
	if bug._news_left <= 0.0 and bug._news_shown <= 0.0:
		return
	if _news_age < NEWS_LEAST and _next_news == "" and not bug._news.begins_with(DELAYED):
		_next_news = bug._news
		_next_age = 0.0
	bug._news_left = 0.0
	bug._news_shown = 0.0
	_news_age = NEWS_LEAST


func _end_replay(speed: float) -> void:
	_is_replay = false
	bug.show()
	if not _cut_off.is_empty() and _sim.phase != MatchDirector.Phase.PLAY:
		third.put(_cut_off, INF)
		_age = 0.0
	elif third.is_up() and _age < LEAST and speed <= MOST_RATE and _sim.phase != MatchDirector.Phase.PLAY:
		# Skipped before anybody could read it.
		third.c = _replayed
		third._left = LEAST
		third.queue_redraw()
	else:
		third.clear()


# --- The notice and the buttons ---

## One row that says this is a test and holds the buttons, where the score graphic isn't.
func _place_row() -> void:
	var score: Variant = _view.get("_score")
	if not score is Control:
		return
	(score as Control).hide()
	_row = (score as Control).get_parent()
	var buttons: Control = _row.get_child(1)
	if _view.is_test:
		var notice := Label.new()
		notice.text = TEST_NOTICE
		notice.add_theme_font_size_override("font_size", 14)
		notice.add_theme_color_override("font_color", Scorebug.ALERT)
		buttons.add_child(notice)
		buttons.move_child(notice, 0)
	var where := Control.PRESET_CENTER_BOTTOM
	if bug.is_low():
		where = Control.PRESET_TOP_RIGHT
	elif bug.place == Scorebug.Place.BOTTOM_LEFT:
		where = Control.PRESET_BOTTOM_RIGHT
	_row.grow_horizontal = Control.GROW_DIRECTION_BOTH if where == Control.PRESET_CENTER_BOTTOM else Control.GROW_DIRECTION_BEGIN
	_row.grow_vertical = Control.GROW_DIRECTION_END if bug.is_low() else Control.GROW_DIRECTION_BEGIN
	_row.set_anchors_and_offsets_preset(where, Control.PRESET_MODE_MINSIZE, int(MARGIN))
	_back(_row)


## A dark plate behind something that would be lost over the crowd.
static func _back(what: Control) -> void:
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(0.03, 0.04, 0.07, 0.8)
	plate.set_corner_radius_all(6)
	plate.set_expand_margin_all(6)
	what.draw.connect(func() -> void: what.draw_style_box(plate, Rect2(Vector2.ZERO, what.size)))
	what.queue_redraw()


## For the tests: what the row covers.
func row_area() -> Rect2:
	return _row.get_global_rect().grow(6.0) if _row else Rect2()
