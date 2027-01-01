extends "res://tests/test_base.gd"
## Penalties in the live engine: the foul, the arm, the whistle, the box, special teams and back to full strength.
## Godot --headless --path . --script res://tests/live_penalty_tests.gd [-- part ...]
## Parts: delay, serve, goals, numbers, shapes, habits, referees, glass, games, view. The last line only comes after all of them.

const PARTS: Array[String] = ["delay", "serve", "goals", "numbers", "shapes", "habits", "referees", "glass", "games", "view"]

var _league: League


func _initialize() -> void:
	_league = _new_league(1)
	var wanted: Array = Array(OS.get_cmdline_user_args())
	for part in PARTS:
		if wanted.is_empty() or part in wanted:
			print("--- ", part)
			call("_test_" + part)
			print("--- done with ", part)
	_finish()


## A game under way in which nobody fouls by himself.
func _game(seed_: int, strict := 0.0, rules: Dictionary = _league.rules) -> LiveGame:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var game := LiveGame.new(_league.teams[seed_ * 2 % 32], _league.teams[(seed_ * 2 + 1) % 32], rules, rng)
	game.pens.strict = strict
	return game


## Plays on until something is so. Returns whether it came to that.
func _until(game: LiveGame, so: Callable, most := 900.0) -> bool:
	var left := most
	while left > 0.0 and not game.is_over():
		if so.call():
			return true
		game.step()
		left -= LiveGame.STEP
	return so.call()


func _with_puck(game: LiveGame, side: int, room := 0.0) -> bool:
	return game.phase == LiveGame.Phase.PLAY and game.owner != null and game.owner.role != "G" and game.owner.side == side and game._room(game.owner) > room


func _skaters(game: LiveGame, side: int) -> int:
	return game.sides[side].on.filter(func(man: LiveGame.Man) -> bool: return man.role != "G").size()


func _one(game: LiveGame, side: int, role := "LW") -> LiveGame.Man:
	for man in game.sides[side].on:
		if man.role == role:
			return man
	return game.sides[side].on[0]


## A minor against this side, already being served, with play going on.
func _short(game: LiveGame, side: int, minutes := 2) -> LiveGame.Man:
	_until(game, func() -> bool: return _with_puck(game, 1 - side))
	var man := _one(game, side)
	game.pens.call_on(game, man, "hooking", _one(game, 1 - side), minutes)
	game._whistle(game.puck_at())
	_until(game, func() -> bool: return game.phase == LiveGame.Phase.PLAY)
	return man


func _test_delay() -> void:
	var pulled := 0
	var played_on := 0
	var ended := 0
	var right := 0
	var back := 0
	for i in 8:
		var game := _game(20 + i)
		_until(game, func() -> bool: return _with_puck(game, 0, 3.0) and game.owner.pos.x * game.dir(0) > -10.0)
		game.pens.call_on(game, _one(game, 1), "tripping", _one(game, 0))
		played_on += 1 if game.phase == LiveGame.Phase.PLAY and game.pens.waiting_for() == 1 else 0
		var off := {}
		var first_touch := {"at": -1.0}
		var seen := game.events.size()
		while game.phase == LiveGame.Phase.PLAY:
			game.step()
			if game.pens.goalie_off[0]:
				off["yes"] = _skaters(game, 0) == 6
			while seen < game.events.size():
				if game.events[seen]["what"] == "has" and game.events[seen]["side"] == 1 and first_touch["at"] < 0.0:
					first_touch["at"] = game.clock
				seen += 1
		pulled += 1 if off.get("yes", false) else 0
		if first_touch["at"] >= 0.0:
			ended += 1
			right += 1 if game.clock - float(first_touch["at"]) < 0.5 else 0
		_until(game, func() -> bool: return game.phase == LiveGame.Phase.PLAY)
		back += 1 if game.sides[0].goalie in game.sides[0].on and game.sides[0].goalie.pos.distance_to(game.net_of(0)) < 3.0 else 0
	_check(played_on == 8, "play goes on while the arm is up (%d of 8)" % played_on)
	_check(pulled >= 3, "the other team's goalie goes off for a sixth skater when there is time (%d of 8)" % pulled)
	_check(ended >= 4 and right == ended, "the whistle goes as soon as the guilty team has the puck (%d of %d)" % [right, ended])
	_check(back == 8, "he is back in his net for the faceoff (%d of 8)" % back)
	var own := _game(40)
	_until(own, func() -> bool: return _with_puck(own, 1))
	own.pens.call_on(own, own.owner, "interference", _one(own, 0))
	var from := own.clock
	_until(own, func() -> bool: return own.phase != LiveGame.Phase.PLAY)
	_check(own.clock - from < 0.8, "a foul by the team with the puck is whistled at once (%.2f s)" % (own.clock - from))


func _test_serve() -> void:
	var game := _game(4)
	_until(game, func() -> bool: return _with_puck(game, 0))
	var man := _one(game, 1)
	game.pens.call_on(game, man, "hooking", _one(game, 0))
	game._whistle(Vector2(2.0, 5.0))
	_check(game.pens.is_barred(man) and man.leaving and not man in game.sides[1].on, "he is off the ice and on his way to the box")
	_check(is_equal_approx(game._spot.x, game.net_of(1).x / absf(game.net_of(1).x) * MatchDirector.END_DOT.x), "the faceoff is in his own team's end")
	var nearest := {"gap": 99.0}
	_until(game, func() -> bool:
		if man in game.men:
			nearest["gap"] = minf(nearest["gap"], man.pos.distance_to(Benches.box_gate(1)))
		return game.phase == LiveGame.Phase.PLAY)
	_check(float(nearest["gap"]) < 1.4 and not man in game.men, "he goes in through the gate of the box (%.1f m)" % nearest["gap"])
	_check(_skaters(game, 0) == 5 and _skaters(game, 1) == 4, "it is five on four")
	_check(game.stats["pim"][1] == 2 and game.stats["pp"][0] == 1 and int(game.pens.box_score[man.player.id]["pim"]) == 2, "two minutes, one power play")
	var began := game.clock
	var had_goal := {}
	var unread := {"from": game.events.size()}
	_until(game, func() -> bool:
		# Not just the last event: a power play goal is followed at once by the end of the penalty.
		for i in range(int(unread["from"]), game.events.size()):
			if game.events[i]["what"] == "goal":
				had_goal["yes"] = true
		unread["from"] = game.events.size()
		return game.pens.box.is_empty())
	if had_goal.is_empty():
		_check(absf(game.clock - began - 120.0) < 0.2, "he sits for two minutes of play (%.1f s)" % (game.clock - began))
		_check(man in game.sides[1].on and _skaters(game, 1) == 5 and man.pos.distance_to(Benches.box_gate(1)) < 1.5, "and comes back out of the box, not off the bench")
	else:
		_check(true, "(a goal ended it)")
	var after := game.clock
	_until(game, func() -> bool: return not game.pens._is_special[0] and not game.pens._is_special[1] and game.sides[0].swaps.is_empty() and game.sides[1].swaps.is_empty(), 200.0)
	_check(game.clock - after < 60.0, "the regular lines are back soon after (%.0f s)" % (game.clock - after))
	var right := true
	for side in 2:
		for one in game.sides[side].on:
			right = right and (one.role == "G" or one.role == game.pens._base[one.player.id])
	_check(right, "everybody in his own place again")


func _test_goals() -> void:
	var game := _game(5)
	_short(game, 1)
	game.pens.scored(game, 0, _one(game, 0))
	_check(game.pens.box.is_empty() and game.stats["ppg"][0] == 1, "a power play goal ends a minor")
	game = _game(5)
	_short(game, 1, 5)
	game.pens.scored(game, 0, _one(game, 0))
	_check(game.pens.box.size() == 1 and game.stats["ppg"][0] == 1, "it doesn't end a major")
	game = _game(5)
	_short(game, 1, 4)
	game.pens.scored(game, 0, _one(game, 0))
	_check(game.pens.box.size() == 1 and is_equal_approx(game.pens.box[0].left, 120.0), "it ends the first half of a double minor")
	game = _game(5)
	_short(game, 1)
	game.pens.scored(game, 1, _one(game, 1))
	_check(game.pens.box.size() == 1 and game.stats["shg"][1] == 1, "a short-handed goal ends nothing")
	game = _game(6)
	_until(game, func() -> bool: return _with_puck(game, 0))
	game.pens.call_on(game, _one(game, 1), "slashing", _one(game, 0))
	game._last = game.owner
	game.puck.pos.x = 27.0 * game.dir(0)
	game._goal()
	_check(game.pens.box.is_empty() and game.stats["pim"][1] == 0 and game.stats["ppg"][0] == 0 and game._spot == Vector2.ZERO, "a goal while the arm is up wipes out the minor, and doesn't count as a power play goal")
	_check(game.events.any(func(event: Dictionary) -> bool: return event["what"] == "goal" and event["strength"] == "EV"), "the goal says at what strength it was")


func _sentence(game: LiveGame, side: int, role: String, foul := "hooking", minutes := 2) -> void:
	game.pens.call_on(game, _one(game, side, role), foul, null, minutes)


func _test_numbers() -> void:
	var game := _game(7)
	_until(game, func() -> bool: return game.phase == LiveGame.Phase.PLAY)
	_sentence(game, 0, "C")
	_sentence(game, 0, "LD")
	_sentence(game, 0, "RW")
	game._whistle(Vector2.ZERO + Vector2(1, 1))
	_check(game.pens.skaters(0) == 3 and game.pens.skaters(1) == 5 and _skaters(game, 0) == 3, "never fewer than three: five on three with three in the box")
	_until(game, func() -> bool: return game.phase == LiveGame.Phase.PLAY)
	game.step()
	_check(game.pens.box[0].left < 120.0 and game.pens.box[1].left < 120.0 and game.pens.box[2].left == 120.0, "the third one waits for his time to start")
	game.pens.box[0].left = 0.01
	game.step()
	_check(game.pens.box.size() == 2 and _skaters(game, 0) == 3, "when the first is out the third starts, and they are still three")
	game.pens.box[0].left = 0.01
	game.step()
	_check(_skaters(game, 0) == 4 and game.pens.skaters(1) == 5, "then five on four")
	_check(game.sides[0].on.filter(func(man: LiveGame.Man) -> bool: return man.role == "C").size() == 1, "there is always one centre")

	game = _game(8)
	_until(game, func() -> bool: return game.phase == LiveGame.Phase.PLAY)
	_sentence(game, 0, "LW", "roughing")
	_sentence(game, 1, "LW", "roughing")
	game._whistle(Vector2(1, 1))
	_check(_skaters(game, 0) == 4 and _skaters(game, 1) == 4 and game.stats["pp"] == [0, 0], "one each: four on four")
	_until(game, func() -> bool: return game.phase == LiveGame.Phase.PLAY)
	_sentence(game, 0, "C")
	game._whistle(Vector2(1, 1))
	_check(_skaters(game, 0) == 3 and _skaters(game, 1) == 4 and game.pens.has_power(1), "and another one: four on three")
	_until(game, func() -> bool: return game.phase == LiveGame.Phase.PLAY)
	var was := [_skaters(game, 0), _skaters(game, 1)]
	_sentence(game, 0, "LD", "roughing")
	_sentence(game, 1, "LD", "roughing")
	game._whistle(Vector2(1, 1))
	_check([_skaters(game, 0), _skaters(game, 1)] == was, "one each with others off already: nobody is any shorter")

	game = _game(9)
	_until(game, func() -> bool: return game.phase == LiveGame.Phase.PLAY)
	_sentence(game, 0, "LW", "roughing", 5)
	_sentence(game, 1, "LW", "roughing", 5)
	game._whistle(Vector2(1, 1))
	_check(_skaters(game, 0) == 5 and _skaters(game, 1) == 5 and game.pens.box.size() == 2, "a major each: still five on five")
	_until(game, func() -> bool: return game.phase == LiveGame.Phase.PLAY)
	for each in game.pens.box:
		each.left = 0.02
	game.step()
	game.step()
	_check(game.pens.box.size() == 2, "they wait for a whistle to come out")
	game._whistle(Vector2(1, 1))
	_check(game.pens.box.is_empty(), "and come out at the next one")

	game = _game(10)
	_until(game, func() -> bool: return game.phase == LiveGame.Phase.PLAY)
	game.pens.full = 3
	game.pens.box.append(_made(game, 0))
	_check(game.pens.skaters(0) == 3 and game.pens.skaters(1) == 4, "three on three: a penalty gives the other team a fourth man")

	var bench := _game(11)
	_until(bench, func() -> bool: return bench.phase == LiveGame.Phase.PLAY)
	bench.pens.call_on(bench, _one(bench, 0, "LD"), LivePenalties.BENCH_MINOR, null)
	bench._whistle(Vector2(1, 1))
	_check(bench.stats["pim"][0] == 2 and bench.pens.box_score.is_empty() and not bench.pens._is_back(bench.pens.box[0].man), "too many men: two minutes for the bench, and a forward sits for it")


func _made(game: LiveGame, side: int) -> LivePenalties.Sentence:
	var sentence := LivePenalties.Sentence.new()
	sentence.man = _one(game, side)
	sentence.side = side
	return sentence


func _test_shapes() -> void:
	var near := 0.0
	var tight := 0.0
	var samples := 0
	var clears := 0
	var units := 0
	var passes := 0
	var moved := 0
	var held := 0.0
	var kept := 0.0
	# Fifteen power plays: five were too few to tell a good unit from a lucky one.
	for i in 15:
		var game := _game(50 + i)
		_short(game, 1)
		var wanted: Array = game.pens._power[0][0]
		if game.sides[0].on.filter(func(man: LiveGame.Man) -> bool: return man in wanted).size() == 5:
			units += 1
		var settled := 0.0
		var seen := game.events.size()
		var had: Dictionary = {}
		while not game.pens.box.is_empty():
			game.step()
			while seen < game.events.size():
				clears += 1 if game.events[seen]["what"] == "dump" and game.events[seen]["side"] == 1 else 0
				passes += 1 if game.events[seen]["what"] == "pass" and game.events[seen]["side"] == 0 and settled > 0.0 else 0
				seen += 1
			# Once they are set up: how often somebody is given another place than the one he had.
			var places: Dictionary = game.pens._posts[0]
			if settled > 0.0:
				held += 0.05
			if settled >= 2.5:
				kept += 0.05
				for id: int in places:
					moved += 1 if had.has(id) and had[id] != places[id] else 0
			had = places.duplicate()
			# Set up from when they hold the zone until they lose it: a pass on its way doesn't start it over.
			if game._zone * game.dir(0) <= 0.0 or game.phase != LiveGame.Phase.PLAY or (game.owner and game.owner.side == 1) or not game.sides[0].swaps.is_empty():
				# Nor is a unit set up while part of it is still on its way to the bench.
				settled = 0.0
			elif settled > 0.0 or game.owner:
				settled += 0.05
			if settled < 2.5 or game.owner == null:
				continue
			samples += 1
			for man in game.sides[0].on:
				if man.role != "G" and man != game.owner:
					near += man.pos.distance_to(game.pens._post_of(game, man)) / 4.0
			var middle := Vector2.ZERO
			for man in game.sides[1].on:
				if man.role != "G":
					middle += man.pos / 4.0
			for man in game.sides[1].on:
				if man.role != "G":
					tight += man.pos.distance_to(middle) / 4.0
	_check(units >= 12, "the coach's first power play unit starts it (%d of 15)" % units)
	_check(samples > 300, "the power play sets up (%.0f s in 15 power plays)" % (samples * 0.05))
	_check(near / maxf(samples, 1) < 3.0, "set up, its men are in their places (%.1f m off)" % (near / maxf(samples, 1)))
	_check(moved / maxf(kept, 1.0) < 0.25, "once set up they keep the places they have (%d changes of place in %.0f s)" % [moved, kept])
	_check(passes / maxf(held, 1.0) > 0.15, "and move the puck between them (%d passes in %.0f s in the zone)" % [passes, held])
	_check(tight / maxf(samples, 1) < 6.5, "the killers keep a tight box (%.1f m from its middle)" % (tight / maxf(samples, 1)))
	_check(clears >= 15, "they throw it down the ice (%d times in 15 kills)" % clears)


func _test_habits() -> void:
	var game := _game(12, 1.0)
	var men: Array[LiveGame.Man] = []
	for side in game.sides:
		for unit: Array in side.lines + side.pairs:
			men.append_array(unit)
	var man := men[0]
	man.shift = 0.0
	var was := man.defends
	man.defends = 1.0
	var smart := game.pens.temptation(man)
	man.defends = -1.0
	var poor := game.pens.temptation(man)
	man.defends = was
	_check(poor > smart * 2.0, "who reads the game badly fouls more (%.1f times)" % (poor / smart))
	var fresh := game.pens.temptation(man)
	man.shift = 80.0
	_check(game.pens.temptation(man) > fresh * 1.3, "so does a tired man")
	man.shift = 0.0
	_check(game.pens.temptation(man, 1.0) > fresh * 1.4, "and one who has been beaten")
	var rules := _league.rules.duplicate()
	rules["penalties"] = 0.0
	var quiet := LiveGame.new(_league.teams[0], _league.teams[1], rules, RandomNumberGenerator.new())
	_check(quiet.pens.strict == 0.0 and game.pens.strict == 1.0, "the league's setting for penalties counts here too")
	var none := _game(13)
	none.run()
	# Too many men on the ice is a bad change, not a foul, so it can still be called.
	var fouls := 0
	var minutes: Array[int] = [0, 0]
	for event: Dictionary in none.events:
		if event["what"] == "foul":
			if event["foul"] != LivePenalties.BENCH_MINOR:
				fouls += 1
		if event["what"] == "penalty":
			minutes[event["side"]] += int(event["minutes"])
			if event["foul"] != LivePenalties.BENCH_MINOR:
				fouls += 1
	_check(fouls == 0 and none.stats["pim"][0] == minutes[0] and none.stats["pim"][1] == minutes[1], "no fouls, no penalties but for too many men (%d fouls, %s min)" % [fouls, none.stats["pim"]])


func _test_referees() -> void:
	var game := _game(14)
	game.pens._watched = Vector2(20, 5)
	var posts := game.pens.referee_posts()
	_check(posts[0].distance_to(posts[1]) > 15.0 and signf(posts[0].y) != signf(posts[1].y), "two referees, far apart and across from each other")
	for man in game.men:
		man.pos = Vector2(-25, 0)
	var man := game.sides[0].on[0]
	var other := game.sides[1].on[0]
	var close := game.pens.sight(game, posts[1] + Vector2(-2, -2), man, other)
	var far := game.pens.sight(game, Vector2(-24, -11), man, other)
	_check(close > far and far > 0.3, "they see less from further off (%.2f and %.2f)" % [close, far])
	var spot := Vector2(12, 0)
	var clear := game.pens.sight(game, spot, man, other)
	game.sides[0].on[1].pos = posts[1].lerp(spot, 0.5)
	game.sides[0].on[2].pos = posts[0].lerp(spot, 0.5)
	_check(game.pens.sight(game, spot, man, other) < clear, "and less through a body in the way")
	game.pens.referees = [1.2, 1.2]
	var strict := game.pens.sight(game, spot, man, other, 0.7, true)
	var plain := game.pens.sight(game, spot, man, other, 0.7, false)
	game.pens.referees = [0.8, 0.8]
	var lenient := game.pens.sight(game, spot, man, other, 0.7, true)
	_check(strict > lenient + 0.03, "a strict pair of referees calls what a lenient pair lets go (%.2f and %.2f)" % [strict, lenient])
	_check(is_equal_approx(plain, game.pens.sight(game, spot, man, other, 0.7, false)), "but nobody has a view on too many men or a puck over the glass")
	var pairs := {}
	for i in 12:
		var one := _game(200 + i)
		pairs[snappedf(one.pens.referees[0], 0.01)] = true
		if one.pens.referees.any(func(each: float) -> bool: return each < 0.79 or each > 1.21):
			pairs["out of range"] = true
	_check(pairs.size() > 6 and not pairs.has("out of range"), "every game has referees of its own (%d kinds in 12 games)" % pairs.size())


## A clear over the glass from his own end.
func _test_glass() -> void:
	for over: bool in [true, false]:
		var game := _game(16)
		_until(game, func() -> bool: return _with_puck(game, 1) and game.owner.pos.x * game.dir(1) < -LiveGame.BLUE - 2.0 and absf(game.owner.pos.y) < 9.0)
		var man := game.owner
		var from := game.puck_at()
		game._release(man, 0.4)
		game.puck.launch(Vector3(from.x, 0.1, from.y), Vector3(game.dir(1) * 3.0, 9.5 if over else 2.0, 15.0))
		game.puck.may_leave = true
		game.pens._lifted_by = man
		game.pens._lifted_at = game.clock
		var began := game.clock
		_until(game, func() -> bool: return game.phase != LiveGame.Phase.PLAY, 6.0)
		if over:
			_check(game.phase == LiveGame.Phase.WAIT and game.clock - began < 2.5 and game.stats["pim"][1] == 2 and game.pens.is_barred(man), "a clear over the glass from his own end: a whistle and two minutes for him (%.1f s)" % (game.clock - began))
			_check(game.events.any(func(event: Dictionary) -> bool: return event["what"] == "penalty" and event["foul"] == "delay of game"), "for delay of game")
			_check(is_equal_approx(game._spot.x, signf(game.net_of(1).x) * MatchDirector.END_DOT.x), "and the faceoff in his end")
		else:
			_check(game.stats["pim"][1] == 0 and game.pens._lifted_by == null, "one that stays in is nothing")


func _test_games() -> void:
	var wrong := {}
	var called := 0
	var missed := 0
	# Three whole games, and then short ones until everything has come up that changes who is on: a goalie pulled late,
	# three on three and a shootout.
	var short := _league.rules.duplicate()
	short["period_minutes"] = 1.0
	var came := {}
	var games := 0
	for i in 15:
		if i >= 3 and came.size() == 3:
			break
		games += 1
		var game := _game(70 + i, 4.0, _league.rules if i < 3 else short)
		var pim := [0, 0]
		var was_at := Vector2.ZERO
		var still := 0.0
		var seen := 0
		while not game.is_over():
			game.step()
			for side in 2:
				var on := game.sides[side].on
				# Off for a delayed penalty, or late in a game they are losing. One man goes on for him either way.
				var pulled := game.law.pulls_goalie(side)
				var off := game.pens.goalie_off[side] or pulled
				var due := game.pens.skaters(side) + (1 if off else 0)
				if game.law.is_threes() and game.pens.full != 3:
					wrong["five in an overtime for three"] = true
				if game.law.in_shootout():
					# Only the shooter, and both goalies.
					due = 1 if side == game.law.turn else 0
					came["shootout"] = true
				elif game.law.is_threes():
					came["threes"] = true
				if pulled:
					came["pulled"] = true
					if game.law.stage != LiveRules.Stage.REGULATION or game.period < game.periods or game.stats["goals"][side] >= game.stats["goals"][1 - side]:
						wrong["a goalie pulled for nothing"] = true
				var is_won := game.law.stage == LiveRules.Stage.OVER
				if _skaters(game, side) != due and not is_won:
					wrong["number of skaters"] = true
				if (game.sides[side].goalie in on) == off and not is_won:
					wrong["goalie"] = true
				var roles := {}
				for man in on:
					roles[man.role] = true
					if game.pens.is_barred(man):
						wrong["playing while in the box"] = true
				# Everybody has a place of his own, somebody takes the faceoffs, and an extra man is only there for a goalie.
				# When the game is won, a whole bench may be out there.
				if not is_won and (roles.size() != on.size() or (not roles.has("C") and not game.law.in_shootout()) or roles.has("X") != off):
					wrong["roles"] = true
			if game.owner and not game.owner in game.sides[game.owner.side].on:
				wrong["a puck on the bench"] = true
			# Somebody plays the puck all the time, whoever is in the box.
			if game.phase != LiveGame.Phase.PLAY or game.puck_at().distance_to(was_at) > 1.0:
				was_at = game.puck_at()
				still = 0.0
			still += LiveGame.STEP
			if still > 12.0:
				wrong["play that stands still"] = true
			while seen < game.events.size():
				var event := game.events[seen]
				seen += 1
				if event["what"] == "penalty":
					pim[event["side"]] += int(event["minutes"])
				elif event["what"] == "foul" and i < 3:
					called += 1 if event["called"] else 0
					missed += 0 if event["called"] else 1
		if pim != Array(game.stats["pim"]):
			wrong["minutes"] = true
		var by_player := 0
		for id: int in game.pens.box_score:
			by_player += int(game.pens.box_score[id]["pim"])
		if by_player > pim[0] + pim[1]:
			wrong["minutes of players"] = true
	_check(wrong.is_empty(), "three rough games and %d short ones with nothing impossible in them %s" % [games - 3, wrong.keys()])
	_check(came.size() == 3, "among them a pulled goalie, three on three and a shootout: %s" % [came.keys()])
	_check(called > 20 and missed > 2 and missed < called, "most fouls are seen and some are missed (%d and %d)" % [called, missed])
	var one := _game(90, 1.0)
	var two := _game(90, 1.0)
	one.run()
	two.run()
	_check(one.stats["shots"] == two.stats["shots"] and one.stats["pim"] == two.stats["pim"] and one.events.size() == two.events.size(), "the same seed gives the same game")


func _test_view() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var sim := LiveDirector.create(_league.teams[0], _league.teams[1], _league.rules, rng)
	sim.live.pens.strict = 0.0
	var crew := LiveOfficials.new()
	crew.place(sim)
	var step := func() -> void:
		sim.step()
		crew.step(sim)
	while not _with_puck(sim.live, 0, 2.0):
		step.call()
	var man := _one(sim.live, 1)
	sim.live.pens.call_on(sim.live, man, "tripping", _one(sim.live, 0))
	step.call()
	_check(crew.crew.filter(func(one: Officials.Official) -> bool: return one.mood == "arm_up" and one.is_referee).size() == 1, "one referee has his arm up")
	if sim.live.phase == LiveGame.Phase.PLAY:
		sim.live._whistle(sim.live.puck_at())
	var shown := {}
	var beside := 99.0
	while sim.live.phase != LiveGame.Phase.PLAY:
		step.call()
		for one in crew.crew:
			shown[one.mood] = true
			if not one.is_referee and man in sim.live.men:
				beside = minf(beside, one.pos.distance_to(man.pos))
	_check(shown.has("call") and shown.has("tripping"), "he calls it and shows what it was")
	_check(beside < 3.0, "a linesman goes with him (%.1f m)" % beside)
	var place := sim.resting_place(man.player, 1)
	_check(place["in_box"] and (place["spot"] as Vector3).z > 0.0 and not place["standing"], "he sits in the box")
	_check(sim.strength()["skaters"] == [5, 4] and float(sim.strength()["left"]) > 110.0, "the score graphic can say five on four, and how long")
	sim.live.pens.box[0].left = 4.0
	_check(sim.resting_place(man.player, 1)["standing"], "he is on his feet at the gate for the last seconds")
	while not sim.live.pens.box.is_empty():
		step.call()
	step.call()
	_check(sim.skater_for(man.player.id) in sim.skaters, "and he is on the ice again")
