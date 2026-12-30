class_name LiveBook
extends RefCounted
## The scorer's table of a game played live. It watches, writes down who did what and makes the same GameResult of it that
## GameSim makes. It changes nothing in the game and nothing outside it: a result only counts if somebody records it.
##
## Not in it: what GameSim counts for dekes ("dk", "dkw") and carry-ins ("ent"). Nobody shows those.

## Whoever loses the puck has given it away when the other side has it within this many seconds, and whoever knocked it off him
## has taken it when he has it himself that soon.
const SOON := 1.0
const FORM_NIGHT := 2.2

var result := GameResult.new()
## Goals and shots of each period: { period: [[home, away] goals, [home, away] shots] }
var periods := {}

var game: LiveGame:
	get:
		return _game.get_ref() if _game else null

var _game: WeakRef
var _seen := 0
var _time := {}
var _pptime := {}
var _shtime := {}
var _plus := {}
var _for := {}
var _against := {}
var _line_time: Array = [[], []]
var _pair_time: Array = [[], []]
## Who has had the puck since the other side last did, latest last.
var _touches: Array[LiveGame.Man] = []
var _side := -1
var _taker: LiveGame.Man
var _took_at := -9.0
var _passer: LiveGame.Man
var _passed_at := -9.0
var _finished := false


func setup(of: LiveGame) -> void:
	_game = weakref(of)
	for side in 2:
		result.team_stats.append({"attempts": 0, "xg": 0.0, "hits": 0, "blocks": 0, "faceoffs": 0, "pim": 0, "pp": 0, "ppg": 0, "rushes": 0})
		for i in of.sides[side].lines.size():
			_line_time[side].append(0.0)
		for i in of.sides[side].pairs.size():
			_pair_time[side].append(0.0)


## After every step of the game.
func read(was_playing: bool) -> void:
	var law := game.law
	if law.in_shootout():
		_seen = game.events.size()
		return
	if was_playing and law.stage != LiveRules.Stage.OVER:
		for side in 2:
			var squad := game.sides[side]
			var short := law.is_short_handed(side)
			var up := law.is_short_handed(1 - side)
			for man in squad.on:
				_time[man] = float(_time.get(man, 0.0)) + LiveGame.STEP
				if short and not up:
					_shtime[man] = float(_shtime.get(man, 0.0)) + LiveGame.STEP
				elif up and not short:
					_pptime[man] = float(_pptime.get(man, 0.0)) + LiveGame.STEP
			if not law.is_threes() and not short and not up:
				_line_time[side][squad.line] += LiveGame.STEP
				_pair_time[side][squad.pair] += LiveGame.STEP
	while _seen < game.events.size():
		var event := game.events[_seen]
		_seen += 1
		_write(event)


func _write(event: Dictionary) -> void:
	var side := int(event["side"])
	if side < 0:
		return
	var man := game.law._man_of(event)
	var stats: Dictionary = result.team_stats[side]
	match event["what"]:
		"penalty":
			penalty(side, null if event.get("bench", false) else man.player, int(event["minutes"]))
		"faceoff":
			_touches.assign([man])
			_side = side
			_taker = null
			_passer = null
			stats["faceoffs"] += 1
			result.add(man.player, "fow", 1)
			for other in game.sides[1 - side].on:
				if other.role == "C":
					result.add(other.player, "fol", 1)
					break
		"has":
			_has(man)
		"pass", "dump":
			if man.role == "G":
				_has(man)
			_passer = man if event["what"] == "pass" else null
			_passed_at = game.clock
		"poke":
			_taker = man
			_took_at = game.clock
		"hit":
			stats["hits"] += 1
			result.add(man.player, "hit", 1)
		"block":
			stats["blocks"] += 1
			result.add(man.player, "blk", 1)
		"shot":
			stats["attempts"] += 1
			stats["xg"] += float(event.get("odds", 0.0))
			result.add(man.player, "att", 1)
			result.add(man.player, "xg", float(event.get("odds", 0.0)))
			if not game.law.net_empty(1 - side):
				result.add(game.sides[1 - side].goalie.player, "xga", float(event.get("odds", 0.0)))
			if game.sides[0].on.size() == game.sides[1].on.size():
				for i in 2:
					for each in game.sides[i].on:
						if each.role != "G":
							var kept := _for if i == side else _against
							kept[each] = int(kept.get(each, 0)) + 1
		"tip":
			# The attempt is his who turned it, as the NHL has it.
			var first: LiveGame.Man = game.law._men[side].get(int(event["by"]))
			if first:
				result.add(first.player, "att", -1)
				result.add(man.player, "att", 1)
		"save":
			var shooter: LiveGame.Man = game.law._men[1 - side].get(int(event["by"]))
			if shooter:
				result.add_shot(1 - side, shooter.player, man.player, false)
				_period_line()[1][1 - side] += 1


## He has it now.
func _has(man: LiveGame.Man) -> void:
	if man.side != _side:
		if _taker == man and game.clock - _took_at < SOON:
			result.add(man.player, "take", 1)
		elif _passer and _passer.side != man.side and game.clock - _passed_at < SOON and _passer.role != "G" and _passer.pos.x * game.dir(_passer.side) < LiveGame.BLUE:
			# Right onto the other side's stick, where it hurts.
			result.add(_passer.player, "give", 1)
		_touches.clear()
		_side = man.side
	_passer = null
	_taker = null
	if _touches.is_empty() or _touches[-1] != man:
		_touches.erase(man)
		_touches.append(man)


func _period_line() -> Array:
	if not periods.has(game.period):
		periods[game.period] = [[0, 0], [0, 0]]
	return periods[game.period]


## Called the moment it goes in, while everybody is still on the ice. Returns what the graphics want to know about it.
func goal(side: int, by: LiveGame.Man) -> Dictionary:
	read(false)
	var law := game.law
	var scorer := by
	if scorer == null or scorer.side != side:
		# Off one of their own: the last one on the scoring side who played it, or whoever is nearest.
		scorer = null
		for man in _touches:
			if man.side == side:
				scorer = man
		if scorer == null:
			for man in game.sides[side].on:
				if man.role != "G" and (scorer == null or man.pos.distance_to(game.puck_at()) < scorer.pos.distance_to(game.puck_at())):
					scorer = man
	var helpers: Array[Player] = []
	if _side == side:
		for i in range(_touches.size() - 1, -1, -1):
			if helpers.size() < 2 and _touches[i] != scorer:
				helpers.append(_touches[i].player)
	var empty := law.net_empty(1 - side)
	var strength := law.strength_of_goal(side)
	if empty:
		result.shots[side] += 1
		result.add(scorer.player, "s", 1)
	else:
		result.add_shot(side, scorer.player, game.sides[1 - side].goalie.player, true)
	# Every goal is a shot, also the one that went in off a skate or a pass.
	game.stats["shots"][side] = result.shots[side]
	result.add_goal(side, game.period, game.played, scorer.player, helpers, strength, empty)
	var told := {"strength": strength, "empty_net": empty, "assists": helpers.map(func(player: Player) -> int: return player.id), "scorer": scorer.player.id}
	_period_line()[0][side] += 1
	_period_line()[1][side] += 1
	if strength == "PP":
		result.team_stats[side]["ppg"] += 1
		for player: Player in [scorer.player] + helpers:
			result.add(player, "ppp", 1)
		result.add(scorer.player, "ppg", 1)
		return told
	if strength == "SH":
		result.add(scorer.player, "shg", 1)
	for i in 2:
		for man in game.sides[i].on:
			if man.role != "G":
				_plus[man] = int(_plus.get(man, 0)) + (1 if i == side else -1)
	return told


## For whoever calls the penalties. `is_minor` is whether the other side gets a power play for it.
func penalty(side: int, player: Player, minutes: int, is_minor := true) -> void:
	if player:
		result.add(player, "pim", minutes)
	result.team_stats[side]["pim"] += minutes
	if is_minor:
		result.team_stats[1 - side]["pp"] += 1


## Adds everything up, once, when it is over.
func finish() -> void:
	if _finished:
		return
	_finished = true
	var law := game.law
	result.decided_in = law.decided_in
	if game.stats.get("pp") is Array:
		# Whoever calls the penalties knows how many chances they came to.
		for side in 2:
			result.team_stats[side]["pp"] = int(game.stats["pp"][side])
	for side in 2:
		result.goals[side] = int(game.stats["goals"][side])
	for man: LiveGame.Man in _time:
		if man.role != "G":
			result.add(man.player, "pm", int(_plus.get(man, 0)))
			result.add(man.player, "cf", int(_for.get(man, 0)))
			result.add(man.player, "ca", int(_against.get(man, 0)))
		result.add(man.player, "toi", roundf(_time[man]))
		if _pptime.has(man):
			result.add(man.player, "pptoi", roundf(_pptime[man]))
		if _shtime.has(man):
			result.add(man.player, "shtoi", roundf(_shtime[man]))
	for side in 2:
		var squad := game.sides[side]
		# The goal that decides a shootout doesn't count against a goalie.
		if _starter(side) == squad.goalie.player and result.goals[1 - side] == (1 if result.decided_in == "SO" and result.winner() == 1 - side else 0):
			result.add(squad.goalie.player, "so", 1)
		for player in squad.team.everyone():
			if player.is_goalie():
				result.starts[player.id] = player.starts_in_row + 1 if player == _starter(side) else 0
		for man: LiveGame.Man in law._men[side].values() + [squad.goalie] + game.coach.relieved.filter(func(goalie: LiveGame.Man) -> bool: return goalie.side == side):
			_write_form(man)
		var bench := GameSim.Bench.new()
		bench.lines = squad.lines
		bench.pairs = squad.pairs
		bench.line_time.assign(_line_time[side])
		bench.pair_time.assign(_pair_time[side])
		result.together.append(Lines.time_together(bench))
		result.team_stats[side]["xg"] = snappedf(result.team_stats[side]["xg"], 1.0 / 1024.0)
	result.finish([game.sides[0].goalie.player, game.sides[1].goalie.player])
	for id: int in result.box:
		var line: Dictionary = result.box[id]
		for key: String in ["xg", "xga"]:
			if line.has(key):
				line[key] = snappedf(line[key], 1.0 / 1024.0)


## Whoever was in net at the start.
func _starter(side: int) -> Player:
	for goalie in game.coach.relieved:
		if goalie.side == side:
			return goalie.player
	return game.sides[side].goalie.player


## How hot or cold he is after tonight, from the night he had. The same sum as in GameSim.
func _write_form(man: LiveGame.Man) -> void:
	var player := man.player
	var night := man.luck / FORM_NIGHT
	var left := GameSim.GOALIE_FORM_LEFT if player.is_goalie() else GameSim.FORM_LEFT
	var change := GameSim.GOALIE_FORM_CHANGE if player.is_goalie() else GameSim.FORM_CHANGE
	result.form[player.id] = snappedf(player.form * left + night * change, 1.0 / 1024.0)
