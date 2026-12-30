extends "res://tests/test_base.gd"
## Whether a team's plan can be seen on the ice in the live engine: where everybody stands with it, next to the same team
## playing the balanced one. Power play and penalty kill shapes are in live_penalty_tests.gd.
## Godot --headless --path . --script res://tests/live_tactics_tests.gd [-- part ...]
## Parts: forecheck, defense, backcheck, attack.

const PARTS: Array[String] = ["forecheck", "defense", "backcheck", "attack"]
const GAMES := 3
const EVERY := 4

var _league: League
var _all := {}


func _initialize() -> void:
	_league = _new_league(1)
	var wanted: Array = Array(OS.get_cmdline_user_args())
	for part in PARTS:
		if wanted.is_empty() or part in wanted:
			print("--- ", part)
			call("_test_" + part)
	_finish()


func _twin(team: Team, tactics := {}) -> Team:
	var twin := Team.from_dict(team.to_dict())
	twin.backup_chance = 0.0
	twin.lines = {}
	twin.tactics = Tactics.complete(tactics)
	for player in team.roster:
		twin.roster.append(Player.from_dict(player.to_dict()))
	return twin


## Plays the same short games with each of these plans, and shows what each looked like.
func _measure(plans: Array, games := GAMES) -> void:
	var work: Array = []
	for plan: Dictionary in [{}] + plans:
		if not _all.has(plan):
			_all[plan] = {}
			for i in games:
				work.append([plan, i, _twin(_league.teams[i * 2 % 32], plan), _twin(_league.teams[i * 2 % 32]), {}])
	var rules := _league.rules.duplicate()
	rules["periods"] = 2
	rules["period_minutes"] = 10
	rules["injuries"] = 0.0
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(func(at: int) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 900 + int(work[at][1])
		var game := LiveGame.new(work[at][2], work[at][3], rules, rng)
		var steps := 0
		while not game.is_over() and game.period <= 2:
			game.step()
			steps += 1
			if steps % EVERY == 0:
				_look(game, work[at][4])
		for key: String in ["attempts", "shots"]:
			_add(work[at][4], key, float(game.stats[key][0]) * 3.0)
			_add(work[at][4], key + " against", float(game.stats[key][1]) * 3.0), work.size(), 6))
	for entry: Array in work:
		for key: String in entry[4]:
			if key.begins_with("_"):
				continue
			var sum: Vector2 = _all[entry[0]].get(key, Vector2.ZERO)
			_all[entry[0]][key] = sum + (entry[4][key] as Vector2)
	for plan: Dictionary in [{}] + plans:
		var line := ""
		for key: String in _all[plan]:
			line += "%s %.2f  " % [key, _of(plan, key)]
		print(plan, "\n   ", line)


func _add(seen: Dictionary, key: String, value: float) -> void:
	seen[key] = (seen.get(key, Vector2.ZERO) as Vector2) + Vector2(value, 1.0)


func _of(plan: Dictionary, key: String) -> float:
	var sum: Vector2 = _all[plan].get(key, Vector2.ZERO)
	return sum.x / maxf(sum.y, 1.0)


## Where the home team, which has the plan, is at this moment.
func _look(game: LiveGame, seen: Dictionary) -> void:
	var man := game.owner
	if man == null or man.role == "G" or game.phase != LiveGame.Phase.PLAY or not game.coach.is_even(0) or not game.coach.is_even(1):
		return
	var way := game.dir(0)
	var puck := game.puck_at()
	var forwards: Array = game.sides[0].on.filter(func(one: LiveGame.Man) -> bool: return one.role in ["LW", "C", "RW"])
	var skaters: Array = game.sides[0].on.filter(func(one: LiveGame.Man) -> bool: return one.role != "G")
	if forwards.size() != 3 or skaters.size() != 5:
		return
	var by_puck := forwards.duplicate()
	by_puck.sort_custom(func(one: LiveGame.Man, two: LiveGame.Man) -> bool: return one.pos.distance_squared_to(puck) < two.pos.distance_squared_to(puck))
	var deep := puck.x * way
	# Only once they have had time to get where the plan wants them.
	if seen.get("_had", -1) != man.side or (seen.get("_deep", 0.0) as float) * deep < 0.0:
		seen["_had"] = man.side
		seen["_since"] = game.clock
	seen["_deep"] = deep
	if game.clock - float(seen["_since"]) < 2.0:
		return
	if man.side == 1:
		if deep > LiveGame.BLUE + 4.0:
			_add(seen, "forwards in deep", forwards.filter(func(one: LiveGame.Man) -> bool: return one.pos.x * way > LiveGame.BLUE + 3.5).size())
			_add(seen, "second man from puck", by_puck[1].pos.distance_to(puck))
			# Four or more of them between the blue lines.
			_add(seen, "wall", 1.0 if skaters.filter(func(one: LiveGame.Man) -> bool: return absf(one.pos.x) < LiveGame.BLUE + 1.0).size() >= 4 else 0.0)
			_add(seen, "one and two", 1.0 if by_puck[1].pos.distance_to(puck) > by_puck[0].pos.distance_to(puck) + 4.0 else 0.0)
		elif deep < -LiveGame.BLUE - 2.0:
			var net := game.net_of(0)
			var off := 0.0
			for one: LiveGame.Man in skaters:
				off += one.pos.distance_to(net) / 5.0
			_add(seen, "from own net", off)
			_add(seen, "highest forward", forwards.map(func(one: LiveGame.Man) -> float: return one.pos.x * way).max())
			var cover := 0.0
			for other in game.sides[1].on:
				if other.role != "G" and other != man:
					var near := INF
					for one: LiveGame.Man in skaters:
						near = minf(near, one.pos.distance_to(other.pos))
					cover += near / 4.0
			_add(seen, "off their men", cover)
		elif deep < 4.0:
			var ahead := 0.0
			for one: LiveGame.Man in forwards:
				ahead += (deep - one.pos.x * way) / 3.0
			_add(seen, "forwards back by", ahead)
			_add(seen, "forwards behind puck", forwards.filter(func(one: LiveGame.Man) -> bool: return one.pos.x * way < deep).size())
	else:
		if deep < -LiveGame.BLUE - 2.0:
			_add(seen, "furthest up", forwards.map(func(one: LiveGame.Man) -> float: return one.pos.x * way).max())
			_add(seen, "gets rid of it", 1.0 if man.doing in ["dump", "clear"] else 0.0)
		elif deep > LiveGame.BLUE + 2.0:
			_add(seen, "forwards low", forwards.filter(func(one: LiveGame.Man) -> bool: return one.pos.x * way > LiveGame.GOAL_LINE - 6.0).size())
			if man.doing == "shoot":
				_add(seen, "shots by defense", 1.0 if man.role in ["LD", "RD"] else 0.0)
				_add(seen, "shot from", man.pos.distance_to(game.net_of(1)))
		elif deep > -LiveGame.BLUE:
			_add(seen, "defense up", skaters.filter(func(one: LiveGame.Man) -> bool: return one.role in ["LD", "RD"] and one != man and one.pos.x * way > deep - 4.0).size())
			_add(seen, "shot in", 1.0 if man.doing == "dump" else 0.0)


## Whether this is more with the first plan than with the second, by at least so much.
func _more(what: String, one: Dictionary, two: Dictionary, by: float, text: String) -> void:
	_check(_of(one, what) > _of(two, what) + by, "%s (%s: %.2f against %.2f)" % [text, what, _of(one, what), _of(two, what)])


func _test_forecheck() -> void:
	var trap := {"forecheck": "trap"}
	var aggressive := {"forecheck": "aggressive"}
	_measure([trap, aggressive])
	_check(_of({}, "forwards in deep") < 1.8, "balanced: one goes in after it, the others wait (%.2f in deep)" % _of({}, "forwards in deep"))
	_more("forwards in deep", aggressive, {}, 0.5, "aggressive: a second man goes in deep")
	_more("wall", trap, {}, 0.03, "trap: more often four men across the middle")
	_more("second man from puck", trap, aggressive, 2.0, "trap: the second man stays away from the puck")


func _test_defense() -> void:
	var collapse := {"defense": "collapse"}
	var pressure := {"defense": "pressure"}
	var high := {"backcheck": "high"}
	_measure([collapse, pressure, high])
	_more("from own net", {}, collapse, 0.8, "collapse: all five are closer to their own net")
	_more("off their men", collapse, pressure, 0.7, "pressure: they are closer to their men than with a collapse")
	_more("highest forward", high, {}, 4.0, "high: one forward stays up the ice")


## How far back they are changes a lot from one rush to the next, so this one takes more games.
func _test_backcheck() -> void:
	var hard := {"backcheck": "hard"}
	_all.clear()
	_measure([hard], 24)
	_more("forwards back by", hard, {}, 0.5, "hard: the forwards are further back on the right side of the puck")
	_all.clear()


func _test_attack() -> void:
	var plans := {}
	for what: Array in [["breakout", "stretch"], ["breakout", "safe"], ["attack", "cycle"], ["attack", "points"], ["attack", "rush"], ["offense", "shoot"], ["offense", "patient"]]:
		plans[what[1]] = {what[0]: what[1]}
	_measure(plans.values())
	_more("furthest up", plans["stretch"], {}, 4.0, "stretch: a winger is gone up the ice")
	_more("gets rid of it", plans["safe"], {}, 0.02, "safe: the puck goes off the glass and out")
	_more("forwards low", plans["cycle"], {}, 0.35, "cycle: the wingers work down low")
	_more("forwards low", plans["points"], {}, 0.1, "points: bodies in front")
	_more("defense up", plans["rush"], {}, 0.05, "rush: a defenseman joins in")
	_more("attempts", plans["shoot"], plans["patient"], 4.0, "shoot: more shots than with patience")
