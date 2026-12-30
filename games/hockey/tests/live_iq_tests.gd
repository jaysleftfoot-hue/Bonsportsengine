extends "res://tests/test_base.gd"
## IQ in the live engine: clever players choose better, the others make the same mistakes more often, and nobody gets
## anything else for it. See LiveSense.
## Godot --headless --path . --script res://tests/live_iq_tests.gd [-- part ...]
## Parts: puck, support, jobs, rush, alone, honest, games.

const PARTS: Array[String] = ["puck", "support", "jobs", "rush", "alone", "honest", "games"]
const TRIES := 400
const GAMES := 24

var _league: League


func _initialize() -> void:
	_league = _new_league(1)
	var wanted: Array = Array(OS.get_cmdline_user_args())
	for part in PARTS:
		if wanted.is_empty() or part in wanted:
			print("--- ", part)
			call("_test_" + part)
	_finish()


## A game under way with everybody out of the road, for setting up a moment by hand. The home team attacks to the right.
func _stage(seed_ := 3) -> LiveGame:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var game := LiveGame.new(_league.teams[0], _league.teams[1], _league.rules, rng)
	while game.phase != LiveGame.Phase.PLAY or game.owner == null or game.owner.role == "G" or not game.coach.is_even(0):
		game.step()
	for i in 2:
		var row := 0
		for man in game.sides[i].on:
			man.vel = Vector2.ZERO
			if man.role != "G":
				_put(game, man, Vector2(-20.0 - row * 1.5, 11.0 if i == 0 else -11.0))
				row += 1
	return game


func _man(game: LiveGame, side: int, role: String) -> LiveGame.Man:
	for man in game.sides[side].on:
		if man.role == role:
			return man
	return null


## x counts toward the net the home team attacks.
func _put(game: LiveGame, man: LiveGame.Man, spot: Vector2, vel := Vector2.ZERO) -> void:
	man.pos = Vector2(spot.x * game.dir(0), spot.y)
	man.vel = Vector2(vel.x * game.dir(0), vel.y)


## Gives him the puck.
func _give(game: LiveGame, man: LiveGame.Man) -> void:
	game.owner = man
	game.puck.pos = Vector3(man.pos.x, 0.0, man.pos.y)
	game.puck.vel = Vector3(man.vel.x, 0.0, man.vel.y)


func _think_like(man: LiveGame.Man, iq: float) -> void:
	man.decides = iq
	man.places = iq
	man.defends = iq
	man.reads = iq


## How often something happens, for a poor and for a very good head.
func _often(man: LiveGame.Man, what: Callable) -> Array[float]:
	var result: Array[float] = []
	for iq: float in [-0.8, 0.0, 0.9]:
		_think_like(man, iq)
		var sum := 0.0
		for i in TRIES:
			sum += float(what.call())
		result.append(sum / TRIES)
	return result


func _test_puck() -> void:
	var game := _stage()
	var man := _man(game, 0, "LW")
	var mate := _man(game, 0, "C")
	var checker := _man(game, 1, "LD")
	_put(game, man, Vector2(18, 7))
	_give(game, man)
	_put(game, mate, Vector2(21, -3))
	# Somebody in the way of his shot, and a mate alone in front.
	_put(game, checker, Vector2(20.2, 5.3))
	var seen := _often(man, func() -> bool: return LiveSense.better_than_shot(game, man) == mate)
	print("sees the free man instead of shooting into shin pads: ", seen)
	_check(seen[2] > 0.75 and seen[0] < 0.45 and seen[1] > seen[0] and seen[1] < seen[2], "with a man open and a body in the way, clever players give it to him (%.2f) and poor ones often don't see him (%.2f)" % [seen[2], seen[0]])
	var wish := func(iq: float, open: float, odds: float) -> float:
		_think_like(man, iq)
		return LiveSense.holds_shot(game, man, open, odds)
	_check(wish.call(0.9, 0.2, 0.065) < 0.45 and wish.call(-0.8, 0.2, 0.065) > 0.8, "clever players hold on to a shot that would hit somebody")
	_check(wish.call(0.9, 0.9, 0.12) > wish.call(0.9, 0.9, 0.02) * 1.8 and wish.call(-0.8, 0.9, 0.12) < wish.call(-0.8, 0.9, 0.02), "and pick their spots, while poor ones shoot from anywhere")
	# A checker who isn't in the line yet, but will be.
	_put(game, checker, Vector2(21.2, 4.0), Vector2(-7.0, -1.0))
	var open := _often(man, func() -> float: return LiveSense.lane(game, man, mate.pos))
	print("how open a closing line looks: ", open)
	_check(open[2] < open[0] - 0.15, "a good passer sees that somebody is about to step into the line (%.2f against %.2f)" % [open[2], open[0]])


func _test_support() -> void:
	var game := _stage()
	var man := _man(game, 0, "LD")
	var mate := _man(game, 0, "C")
	var checker := _man(game, 1, "C")
	_put(game, man, Vector2(-15, 4))
	_give(game, man)
	_put(game, mate, Vector2(-6, -2))
	_put(game, checker, man.pos.lerp(mate.pos, 0.55) * Vector2(game.dir(0), 1))
	var spot := mate.pos
	var before := game._lane(game.puck_at(), spot, 0)
	var open := _often(mate, func() -> float: return game._lane(game.puck_at(), LiveSense.supports(game, mate, spot), 0))
	print("line to him where he waits: ", before, " -> ", open)
	_check(open[2] > before + 0.25 and open[0] < open[2] - 0.1, "covered, he steps out to where he can be reached (%.2f to %.2f), poor ones less often (%.2f)" % [before, open[2], open[0]])
	# In trouble: the nearest one comes.
	_put(game, checker, Vector2(-14, 5))
	_put(game, mate, Vector2(-10, -1))
	_think_like(mate, 0.9)
	var there := Vector2(6.0 * game.dir(0), -2.0)
	var comes := LiveSense.supports(game, mate, there)
	_check(comes.distance_to(man.pos) < there.distance_to(man.pos) - 6.0, "the nearest mate comes to help a puck carrier in trouble")


func _test_jobs() -> void:
	var game := _stage()
	# The away team in the home end, set up. x counts from the home side.
	var spots := {"C": Vector2(-21, 3), "LW": Vector2(-25, 9), "RW": Vector2(-20, -6), "LD": Vector2(-10, 7), "RD": Vector2(-10, -6)}
	for role: String in spots:
		_put(game, _man(game, 1, role), spots[role])
	var ours := {"LD": Vector2(-24, 7), "RD": Vector2(-23, -1), "C": Vector2(-19, 2), "LW": Vector2(-15, 5), "RW": Vector2(-15, -5)}
	for role: String in ours:
		_put(game, _man(game, 0, role), ours[role])
	_give(game, _man(game, 1, "LW"))
	var presser := _man(game, 0, "LD")
	var jobs := LiveSense.jobs(game, 0, presser, null, null)
	var taken := jobs.values().filter(func(one: Variant) -> bool: return one != null)
	var once := {}
	for one: LiveGame.Man in taken:
		once[one] = true
	print("jobs: ", jobs.keys().map(func(man: LiveGame.Man) -> String: return man.role + " takes " + (jobs[man].role if jobs[man] else "the net")))
	_check(jobs.size() == 4 and not jobs.has(presser) and once.size() == taken.size(), "everybody but the one at the puck has a job, and no two have the same man")
	_check(_man(game, 1, "C") in taken and _man(game, 1, "RW") in taken, "the men in the slot are taken before the ones at the blue line")
	_check(jobs.has(_man(game, 0, "RD")) and (jobs[_man(game, 0, "RD")] == null or jobs[_man(game, 0, "RD")].role in ["C", "RW"]) \
			and (jobs[_man(game, 0, "LW")] == null or jobs[_man(game, 0, "LW")].role in ["LD", "RD"]), "a defenseman stays in front, forwards go to the points")
	var same := LiveSense.jobs(game, 0, presser, null, null)
	_check(same == jobs, "they keep their men from one moment to the next")
	_check(LiveSense.jobs(game, 1, null, null, null).is_empty(), "no jobs in their own end for the team with the puck")
	var man := _man(game, 0, "C")
	var clock := game.clock
	var knows := _often(man, func() -> bool:
		game.clock += LiveSense.WRONG_FOR
		return LiveSense.knows_job(game, man))
	game.clock = clock
	var watches := _often(man, func() -> bool:
		man.watches_until = -1.0
		return LiveSense.watches_puck(game, man, 1.0))
	print("goes to his man: ", knows, "  only has eyes for the puck, each second: ", watches)
	_check(knows[2] > 0.93 and knows[0] < 0.75 and knows[1] < knows[2], "clever defenders go to the right man (%.2f) more often than poor ones (%.2f)" % [knows[2], knows[0]])
	_check(watches[0] > 0.08 and watches[2] < 0.02, "poor ones get caught watching the puck, the best don't")


func _test_rush() -> void:
	var game := _stage()
	var man := _man(game, 1, "C")
	_put(game, man, Vector2(-2, 0), Vector2(-7, 0))
	_give(game, man)
	var defender := _man(game, 0, "LD")
	for role: String in ["LD", "RD", "C"]:
		_put(game, _man(game, 0, role), Vector2(-9, 0))
	for role: String in ["LW", "RW", "LD", "RD"]:
		_put(game, _man(game, 1, role), Vector2(15, 0))
	var out := 24.7
	var stands: Array[float] = []
	for iq: float in [-0.8, 0.9]:
		_think_like(defender, iq)
		stands.append(LiveSense.gap(game, defender, out, 7.0, 10.0))
	print("how far out he meets a rush: ", stands)
	_check(stands[1] > stands[0] + 0.5 and stands[1] < out - 4.0, "with enough men back, a clever defenseman meets the rush further out")
	for role: String in ["RD", "C", "LW", "RW"]:
		_put(game, _man(game, 0, role), Vector2(20, 0))
	_put(game, _man(game, 1, "LW"), Vector2(-2, 6))
	_check(LiveSense.gap(game, defender, out, 7.0, 10.0) == 10.0, "outnumbered, he gives them the room he always did")
	var forward := _man(game, 0, "LW")
	_think_like(forward, 0.9)
	var early := LiveSense.turns_back(forward)
	var deep := LiveSense.comes_back(forward, 20.0, 24.0)
	_think_like(forward, -0.8)
	_check(early < LiveSense.turns_back(forward) and deep < LiveSense.comes_back(forward, 20.0, 24.0), "clever forwards turn back sooner and come back further")


## In alone on the goalie, and two against one. See LiveRush.
func _test_alone() -> void:
	LiveRush.without = true
	var old := _rushes(false, 0.0, 120)
	LiveRush.without = false
	var usual := _rushes(false, 0.0, 120)
	var poor := _rushes(false, -0.8, 120)
	var clever := _rushes(false, 0.9, 120)
	print("in alone (shots a try, from how far, goalie moves when it goes in m/s): before ", old, "  now ", usual, "  poor heads ", poor, "  clever ", clever)
	_check(usual[0] > 0.85 and usual[0] > old[0] + 0.05, "a man in alone nearly always gets his shot away (%.2f, before %.2f)" % [usual[0], old[0]])
	_check(clever[1] < poor[1] - 0.6, "clever players go in closer (%.1f m) than poor ones (%.1f m)" % [clever[1], poor[1]])
	_check(usual[2] > old[2] + 0.5, "and he goes across, so the goalie has to follow (%.1f m/s sideways, before %.1f)" % [usual[2], old[2]])
	var pair := _rushes(true, 0.9, 120)
	var dull := _rushes(true, -0.8, 120)
	print("two on one: clever ", pair, "  poor ", dull)
	_check(pair[3] > 0.1, "two against one, some go across to the other man (%.2f)" % pair[3])
	var game := _stage()
	var man := _man(game, 0, "LW")
	_put(game, man, Vector2(24, 3))
	_give(game, man)
	_think_like(man, 0.9)
	var aim := Vector3(game.net_of(1).x, 0.5, 0.6)
	_check(LiveRush.aims(game, man, aim, 1.0) == aim, "any other shot is aimed as before")
	man.rush = {"got": man.got_at, "what": "", "shoots": "deke"}
	var net := game.net_of(1)
	var goalie := game.sides[1].goalie
	goalie.pos = Vector2(net.x - game.dir(0) * 0.9, 0.0)
	var right := 0
	for i in TRIES:
		right += int(LiveRush.aims(game, man, aim, -1.0).z > 0.0)
	_check(right > TRIES * 0.8, "in alone he sees the side the goalie has left open (%.2f)" % (right / float(TRIES)))
	var with := _stage().owner
	_check(with.rush.is_empty() or with.rush.get("what", "") == "", "nothing special in ordinary play")


## Sends one man in alone, or two against one: [shots a try, from how far, speed across when it goes, passes across a try].
func _rushes(two: bool, iq: float, tries: int) -> Array[float]:
	var shots := 0
	var far := 0.0
	var across := 0.0
	var gave := 0
	var luck := RandomNumberGenerator.new()
	luck.seed = 8
	for i in tries:
		var game: LiveGame = _stage(50 + i % 12)
		game._rng.seed = 900 + i
		var man := _man(game, 0, "LW")
		var mate := _man(game, 0, "C")
		_think_like(man, iq)
		_think_like(mate, iq)
		var y := luck.randf_range(-5.0, 5.0)
		if two:
			y = signf(y) * luck.randf_range(3.0, 5.0)
			_put(game, mate, Vector2(1.0, -y), Vector2(7.0, 0.0))
			_put(game, _man(game, 1, "LD"), Vector2(10.0, 0.0), Vector2(5.0, 0.0))
		else:
			_put(game, _man(game, 1, "LD"), Vector2(-9.0, y), Vector2(6.5, 0.0))
		_put(game, man, Vector2(0.0, y), Vector2(7.0, 0.0))
		man.facing = Vector2(game.dir(0), 0)
		mate.facing = man.facing
		_give(game, man)
		game.puck.pos.x += game.dir(0)
		man.got_at = game.clock
		man.doing = ""
		game._shot = {}
		game._passer = null
		game._target = null
		var from := game.events.size()
		var ends := game.clock + 6.0
		while game.clock < ends and game.phase == LiveGame.Phase.PLAY and not (game.owner and game.owner.side == 1):
			game.step()
			var is_done := false
			for k in range(from, game.events.size()):
				var event := game.events[k]
				if event["side"] != 0:
					continue
				if event["what"] == "pass":
					gave += 1
				elif event["what"] == "shot":
					shots += 1
					far += event["distance"]
					across += absf((game._shot["by"] as LiveGame.Man).vel.y) if game._shot.has("by") else 0.0
					is_done = true
			from = game.events.size()
			if is_done:
				break
	return [shots / float(tries), far / maxf(shots, 1), across / maxf(shots, 1), gave / float(tries)]


## Nobody skates, shoots or hits any better for being clever.
func _test_honest() -> void:
	var player := Player.from_dict(_league.teams[0].roster[0].to_dict())
	for other: Player in _league.teams[0].roster:
		if not other.is_goalie():
			player = Player.from_dict(other.to_dict())
			break
	var game := _stage()
	var made: Array = []
	for iq: int in [60, 90]:
		player.set_rating("offensive_iq", iq)
		player.set_rating("defensive_iq", iq)
		# The same luck on the night for both.
		game._rng.seed = 5
		var man := game._man(player, "C", 0)
		made.append([man.top(), man.skate, man.quick, man.hands, man.shooting, man.wrist, man.slap, man.checking])
	print("speed, hands, shot and strength with IQ 60 and 90: ", made)
	_check(made[0] == made[1], "IQ doesn't change speed, hands, shot or strength")


## The same team twice, one of them clever.
func _test_games() -> void:
	var seen: Array = []
	seen.resize(GAMES)
	var pairs: Array = []
	for i in 4:
		var clever := _with_iq(_league.teams[i * 3], 90)
		pairs.append([clever, _with_iq(_league.teams[i * 3], 60)])
	var rules := _league.rules.duplicate()
	rules["periods"] = 2
	rules["period_minutes"] = 15
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(func(i: int) -> void:
		var us := i / 4 % 2
		var rng := RandomNumberGenerator.new()
		rng.seed = 70 + i
		var game := LiveGame.new(pairs[i % 4][us], pairs[i % 4][1 - us], rules, rng)
		var watch := PlayWatch.new(game)
		while not game.is_over() and game.period <= 2:
			game.step()
			watch.look()
		seen[i] = [watch.total(us), watch.total(1 - us)], GAMES, 6))
	var share := func(k: int, what: String, of: String) -> float:
		var sum := Vector2.ZERO
		for one: Array in seen:
			sum += Vector2(one[k].get(what, 0.0), one[k].get(of, 0.0))
		return sum.x / maxf(sum.y, 1.0)
	var got := {}
	for what: Array in [["passes_made", "passes"], ["into_pads", "sets_shot"], ["pads_open", "sets_shot"], ["no_outlet", "looks_with"], ["slot_empty", "looks"], ["free_in_slot", "looks"], ["odd_against", "entries_against"]]:
		got[what[0]] = [share.call(0, what[0], what[1]), share.call(1, what[0], what[1])]
		print("%-13s IQ 90 %.3f  IQ 60 %.3f" % [what[0], got[what[0]][0], got[what[0]][1]])
	var more := {}
	for what: String in ["xg", "chances", "goals"]:
		more[what] = [0.0, 0.0]
		for one: Array in seen:
			for k in 2:
				more[what][k] += one[k].get(what, 0.0) / GAMES
		print("%-13s IQ 90 %.2f  IQ 60 %.2f" % [what, more[what][0], more[what][1]])
	_check(got["passes_made"][0] > got["passes_made"][1] + 0.02, "clever teams complete more passes")
	# Not how often a man was open then: clever mates get open more, and poor defenders let them.
	_check(got["into_pads"][0] < got["into_pads"][1] * 0.8, "and shoot into shin pads less")
	_check(got["no_outlet"][0] < got["no_outlet"][1], "their puck carrier has somebody to pass to more often")
	_check(got["odd_against"][0] < got["odd_against"][1] - 0.1, "they allow fewer odd-man rushes")
	_check(got["free_in_slot"][0] < got["free_in_slot"][1], "they leave fewer men alone in the slot")
	_check(more["chances"][0] > more["chances"][1] * 1.3, "and get the better chances (%.1f against %.1f)" % more["chances"])


func _with_iq(team: Team, iq: int) -> Team:
	var twin := Team.from_dict(team.to_dict())
	twin.backup_chance = 0.0
	twin.lines = {}
	for player in team.roster:
		var copy := Player.from_dict(player.to_dict())
		copy.form = 0.0
		if not copy.is_goalie():
			copy.set_rating("offensive_iq", iq)
			copy.set_rating("defensive_iq", iq)
		twin.roster.append(copy)
	return twin
