class_name LiveTvBook
extends RefCounted
## Keeps the official scoring of a live game from what its LiveGame writes down: who scored, who gets the assists, shots
## and saves. TvFacts and the score graphic read it like the recording of a watched game. It changes nothing in the game.

## The game so far, as far as the graphics ask for it: goals, shots, scoring and how it was decided. A shot on goal is
## one that was saved or went in. LiveGame.stats also counts one that beat the goalie and then slid past the post.
var result := GameResult.new()
## By player id what he has done so far { g, a, s, sv, ga }, see TvFacts.someone().
var players := {}
var goalies: Array[int] = [0, 0]
var pp: Array[int] = [0, 0]
var ppg: Array[int] = [0, 0]
## Who won, if the game said so, or -2.
var winner := -2

var _sim: LiveDirector
var _seen := 0
var _is_shootout := false
## Who had the puck since the last faceoff, as [side, player], the latest at the end. Only one side is ever in it.
var _touches: Array[Array] = []
## When each penalty that leaves a side short is over, in seconds since the game began.
var _minors: Array[Array] = [[], []]


func _init(sim: LiveDirector) -> void:
	_sim = sim
	for side in 2:
		for player: Player in sim.dressed[side]:
			if player.position == "G" and goalies[side] == 0:
				goalies[side] = player.id


## Reads what has happened since the last time. Returns what somebody watching would want to be told, in order. A goal
## has who assisted, and everything else TvFacts.goal() asks for.
func read() -> Array[Dictionary]:
	var news: Array[Dictionary] = []
	var events := _sim.live.events
	while _seen < events.size():
		var event := events[_seen]
		_seen += 1
		var side: int = event["side"]
		match event["what"]:
			"has", "shot", "pass", "dump", "faceoff":
				if event["what"] == "faceoff":
					_touches.clear()
				_touch(side, event["player"])
			"save":
				if not _is_shootout:
					_add(event.get("by", 0), "s")
					_add(event["player"], "sv")
					result.shots[1 - side] += 1
			"shootout":
				# Nothing in it counts towards the shots and saves.
				_is_shootout = true
			"goal":
				news.append(_goal(event))
			"penalty", "fight":
				_penalty(event)
				news.append(event)
			"icing", "offside", "tell", "delayed", "goalie_pulled", "period_end", "shootout_goal", "shootout_miss":
				news.append(event)
			"final":
				result.decided_in = str(event.get("decided_in", "REG" if int(event["period"]) <= int(_sim._rules["periods"]) else "OT"))
				winner = int(event.get("winner", -2))
	result.goals.assign(_sim.goals)
	return news


## The game so far: { players (see above), goalies (who is in net, per side), pp, ppg (per side: power plays and goals on them) }.
func so_far() -> Dictionary:
	var known: Dictionary = _sim.live.stats
	return {"players": players, "goalies": goalies, "pp": known.get("pp", pp), "ppg": known.get("ppg", ppg)}


## Runs something that asks the match for its result. A LiveDirector has the one of another game, which nobody sees.
func ask(what: Callable) -> Variant:
	var other := _sim.result
	var goals := result.goals.duplicate()
	if winner >= 0 and goals[0] == goals[1]:
		# Won in a shootout without a goal more on the board.
		result.goals[winner] += 1
	_sim.result = result
	var shots := _sim.shots
	_sim.shots = result.shots
	var answer: Variant = what.call()
	_sim.result = other
	_sim.shots = shots
	result.goals.assign(goals)
	return answer


## Seconds of play since the game began, now or at a time in a period.
func now(period := 0, time := 0.0) -> float:
	var number := period if period > 0 else _sim.period
	var gone := time if period > 0 else length_of(number) - _sim.clock
	for before in range(1, number):
		gone += length_of(before)
	return gone


func length_of(period: int) -> float:
	return float(_sim._rules["overtime_minutes" if period > int(_sim._rules["periods"]) else "period_minutes"]) * 60.0


func _touch(side: int, id: int) -> void:
	if id == 0:
		return
	if not _touches.is_empty() and _touches[-1][0] != side:
		_touches.clear()
	if _touches.is_empty() or _touches[-1][1] != id:
		_touches.append([side, id])


func _add(id: int, key: String) -> void:
	if id == 0:
		return
	var own: Dictionary = players.get_or_add(id, {})
	own[key] = int(own.get(key, 0)) + 1


## The assists go to the last two of his side who had it before him, unless the other side had it in between.
func _goal(event: Dictionary) -> Dictionary:
	var side: int = event["side"]
	var goal := event.duplicate()
	goal["play"] = "goal"
	var scorer: int = event["player"]
	if _side_of(scorer) != side:
		# Put in by the other side: the last one who had it for this side gets it.
		scorer = _touches[-1][1] if not _touches.is_empty() and _touches[-1][0] == side else _nearest(side)
	goal["player"] = scorer
	var assists: Array[int] = []
	var kept := _in_the_book(event)
	if event.has("assists") or kept.has("assists"):
		assists.assign(event.get("assists", kept.get("assists")))
	elif scorer != 0 and not _touches.is_empty() and _touches[-1][0] == side:
		for i in range(_touches.size() - 1, -1, -1):
			var id: int = _touches[i][1]
			if id != scorer and not id in assists and assists.size() < 2:
				assists.append(id)
	goal["assists"] = assists
	goal["empty_net"] = bool(event.get("empty_net", kept.get("empty_net", _sim.strength()["empty"][1 - side])))
	goal["strength"] = str(event.get("strength", kept.get("strength", "EV")))
	_add(scorer, "g")
	_add(scorer, "s")
	result.shots[side] += 1
	for id in assists:
		_add(id, "a")
	if not goal["empty_net"]:
		_add(goalies[1 - side], "ga")
	if goal["strength"] == "PP":
		ppg[side] += 1
		_minors[1 - side].pop_front()
	result.scoring.append({"period": goal["period"], "time": goal["time"], "side": side, "scorer": scorer, "assists": assists, "strength": goal["strength"], "empty_net": goal["empty_net"]})
	_touches.clear()
	return goal


## The same goal in the scorer's own book, if the game keeps one (LiveGame.book, see LiveBook).
func _in_the_book(event: Dictionary) -> Dictionary:
	var keeper: Variant = _sim.live.get("book")
	var official: Variant = (keeper as Object).get("result") if keeper is Object else null
	if official is GameResult:
		for entry in (official as GameResult).scoring:
			if entry["side"] == event["side"] and entry["period"] == event["period"] and is_equal_approx(entry["time"], event["time"]):
				return entry
	return {}


func _penalty(event: Dictionary) -> void:
	if event.has("other") or event["what"] == "fight":
		return
	var side: int = event["side"]
	var from := now(event["period"], event["time"])
	for each in 2:
		_minors[each] = _minors[each].filter(func(end: float) -> bool: return end > from)
	var halves := int(event.get("minutes", 2)) / 2
	if halves < 1 or halves > 2:
		return
	for half in halves:
		_minors[side].append(from + 120.0 * (half + 1))
	_minors[side].sort()
	if _minors[side].size() > _minors[1 - side].size():
		pp[1 - side] += halves


## Whoever of a side is nearest to the puck, for one that went in off the others without anybody having touched it.
func _nearest(side: int) -> int:
	var best := 0
	var least := INF
	for man in _sim.live.sides[side].on:
		var away: float = man.pos.distance_to(_sim.live.puck_at())
		if man.role != "G" and away < least:
			least = away
			best = man.player.id
	return best


func _side_of(id: int) -> int:
	for side in 2:
		for player: Player in _sim.dressed[side]:
			if player.id == id:
				return side
	return -1
