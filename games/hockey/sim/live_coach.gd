class_name LiveCoach
extends RefCounted
## Everything behind the benches of a live game: what the coaches, scouts and a day off do for the players, how tired
## legs get, what linemates give each other, who goes out next and for how long, who got hurt, and how both teams have
## been told to play.
##
## The numbers are the older engine's (GameSim, Tactics, SystemFit, Staff, Lines, Shifts), so that a choice in the menus
## is worth the same whether a game is watched or not. What a plan does to the play is up to the ice: here it only tells
## players where to go and what to look for, and it gains and costs what it gains and costs.
##
## It has its own dice, and never rolls the game's.

## Seconds between two looks at the legs and the score.
const LOOK := 1.0
## Rating points that make one step of hockey sense (see Sense.edge).
const SENSE := 20.0
## An average hit hurts this often. A harder one more often and a lighter one less, see HitForce.hurts.
const HURT := 0.0052
const HURT_GOALIE := 0.0020
## How fast a hurt man gets to his bench, in m/s.
const LIMPS := 3.0

var game: LiveGame:
	get:
		return _game.get_ref() if _game else null

var benches: Array[GameSim.Bench] = []
## Goalies who have left the game.
var relieved: Array[LiveGame.Man] = []

var _game: WeakRef
var _rules := {}
var _older := GameSim.new()
var _dice := RandomNumberGenerator.new()
## LiveGame.Man -> the GameSim.Skater he is, and back.
var _skaters := {}
var _men := {}
var _look_at := 0.0
var _injuries := 1.0


## Once everyone is dressed. `rest` is how many days each team has had off, up to 2.
func setup(of: LiveGame, rules: Dictionary, lineups: Array[Dictionary], rest: Array) -> void:
	_game = weakref(of)
	_rules = rules
	_dice.seed = hash([of._rng.seed, "bench"])
	_injuries = float(rules.get("injuries", 1.0))
	_older._rules = rules
	_older._rng = _dice
	_older._shifts.start(_dice)
	for i in 2:
		var team := of.sides[i].team
		var bonus := Staff.lift(team, i == 1, bool(rules.get("endless_overtime", false))) + ProScouting.edge(team, of.sides[1 - i].team)
		var bench := _older._prepare(team, lineups[i], int(rest[i]), bonus)
		benches.append(bench)
		for kind: Array in [[of.sides[i].lines, bench.lines], [of.sides[i].pairs, bench.pairs]]:
			for u: int in (kind[0] as Array).size():
				for p: int in (kind[0][u] as Array).size():
					_skaters[kind[0][u][p]] = kind[1][u][p]
					_men[kind[1][u][p]] = kind[0][u][p]
		_ready_goalie(of.sides[i].goalie, i, _older._goalie_tired(of.sides[i].goalie.player, int(rest[i])))
	Tactics.get_ready(benches, lineups)
	SystemFit.get_ready(benches)
	for i in 2:
		var shares := IceTime.shares(benches[i].team, benches[i].choices)
		benches[i].line_share = shares[0]
		benches[i].pair_share = shares[1]
		OwnShifts.get_ready(benches[i])


func _ready_goalie(man: LiveGame.Man, side: int, tired: float) -> void:
	man.impact = float(_rules.get("goalie_impact", 1.0))
	man.extra = man.night + benches[side].lift - tired


# --- What they are worth right now ---

## Every step of the game while the puck is in play.
func step() -> void:
	var of := game
	for i in 2:
		var tires := benches[i].book.tire
		for man in of.sides[i].on:
			var skater: GameSim.Skater = _skaters.get(man)
			if skater:
				skater.energy = maxf(skater.energy - skater.legs.x * tires * _job_tires(i, man) * LiveGame.STEP, 0.0)
				if is_even(i):
					skater.even += LiveGame.STEP
		for man in of.sides[i].on:
			if man.hurt and man.role != "G" and man.down <= 0.0 and man != of.owner:
				# Up again, and off he goes.
				of._put_on(of.sides[i])
				break
	if of.clock < _look_at:
		return
	_look_at = of.clock + LOOK
	for man: LiveGame.Man in _skaters:
		if not man in of.sides[man.side].on:
			var skater: GameSim.Skater = _skaters[man]
			skater.energy = minf(skater.energy + LOOK / Shifts.REST * skater.legs.y, 1.0)
	if of.period == of.periods and of.law.stage == LiveRules.Stage.REGULATION:
		var goals: Array[int] = [int(of.stats["goals"][0]), int(of.stats["goals"][1])]
		if Tactics.react(benches, goals, of.period_length - of.played):
			for i in 2:
				of._note("tactics", i, null, {"mood": benches[i].book.mood})
	for i in 2:
		settle(i)


## A line with a hard job tires sooner.
func _job_tires(side: int, man: LiveGame.Man) -> float:
	if not is_even(side):
		return 1.0
	var squad := game.sides[side]
	var bench := benches[side]
	return bench.line_units[squad.line].tire if man in squad.lines[squad.line] else (bench.pair_units[squad.pair].tire if man in squad.pairs[squad.pair] else 1.0)


## Works out again what everyone on the ice for this side is worth: after a change, and as their legs go.
func settle(side: int) -> void:
	var of := game
	if benches.size() < 2:
		return
	var squad := of.sides[side]
	var bench := benches[side]
	of.pens.plays_hard[side] = bench.book.fouls if is_even(side) else 1.0
	bench.ice.clear()
	for man in squad.on:
		if _skaters.has(man):
			bench.ice.append(_skaters[man])
	if bench.ice.is_empty():
		return
	bench.mode = "5 even" if is_even(side) else ("5 power" if of.pens.has_power(side) else ("4 kill" if of.pens.is_killing(side) else "4 even"))
	bench.line = squad.line
	bench.pair = squad.pair
	bench.move = 0.0
	bench.create = 0.0
	bench.guard = 0.0
	bench.press = 0.0
	SystemFit.add_bonus(bench)
	Staff.add_bonus(bench, of.period >= of.periods, int(of.stats["goals"][side]) - int(of.stats["goals"][1 - side]))
	if bench.mode == "5 even" and bench.by_man:
		OwnShifts.add_bonus(bench)
	elif bench.mode == "5 even" and squad.line < bench.line_units.size() and squad.pair < bench.pair_units.size():
		# Only linemates who are out there together help each other.
		if (squad.lines[squad.line] as Array).all(func(man: LiveGame.Man) -> bool: return man in squad.on):
			Lines._add_unit(bench, bench.line_units[squad.line])
		if (squad.pairs[squad.pair] as Array).all(func(man: LiveGame.Man) -> bool: return man in squad.on):
			Lines._add_unit(bench, bench.pair_units[squad.pair])
	for man in squad.on:
		var skater: GameSim.Skater = _skaters.get(man)
		if skater:
			# Too long out there costs more every second, as in Shifts.
			var late := minf(maxf(man.shift - IceTime.GRACE * skater.legs.z, 0.0) * Shifts.LATE, Shifts.LATEST)
			man.play_at(bench.lift - bench.tired - late - (1.0 - skater.energy) * Shifts.HEAVY, Vector4(bench.move, bench.create, bench.guard, bench.press))


## Fresh legs after a break.
func new_period() -> void:
	for skater: GameSim.Skater in _skaters.values():
		skater.energy = 1.0
	for i in 2:
		if _injuries > 0.0 and game.period <= game.periods and _dice.randf() < HURT_GOALIE * _injuries * SkillEffects.hurts(game.sides[i].goalie.player):
			hurt_goalie(i)


# --- Who goes out ---

## The next line at even strength: whoever is furthest behind his share of the ice, and at a whistle also who the coach
## wants for this faceoff. `spot` is where it is.
func next_line(side: int, stopped := false, spot := Vector2.ZERO) -> int:
	var squad := game.sides[side]
	var pulls: Array[float] = GameSim.NO_PULLS
	if stopped and squad.lines.size() == 4:
		benches[1 - side].line = game.sides[1 - side].line
		var near := spot.x * game.dir(side)
		pulls = Shifts.sharpen(Lines.pulls(benches[side], benches[1 - side], near < -LiveGame.BLUE, near > LiveGame.BLUE, side == 0), benches[side].change)
	var times: Array[float] = []
	times.assign(game.book._line_time[side])
	return GameSim._next_unit(times, benches[side].line_share, squad.line, pulls)


func next_pair(side: int) -> int:
	var times: Array[float] = []
	times.assign(game.book._pair_time[side])
	return GameSim._next_unit(times, benches[side].pair_share, game.sides[side].pair)


## Whether every man of this side has minutes of his own. See OwnShifts.
func by_man(side: int) -> bool:
	return side < benches.size() and benches[side].by_man


## Then this sends on whoever's turn it is, and returns whether anybody changes.
func turn(side: int, stopped := false) -> bool:
	var bench := benches[side]
	var squad := game.sides[side]
	var out_for: Array[float] = []
	var can_go: Array[bool] = []
	for skater in bench.posts:
		var man: LiveGame.Man = _men[skater]
		var is_out := man in squad.on and not man.leaving
		out_for.append(man.shift if is_out else 0.0)
		# Never the one with the puck, nor somebody who is getting a new stick.
		can_go.append(stopped or (man != game.owner and not (man.bare or game.clock - man.new_stick_at < LiveSticks.BACK_IN)))
	var changed := OwnShifts.turn(bench, out_for, can_go, _can_come, stopped)
	squad.line = bench.line
	squad.pair = bench.pair
	return changed


func _can_come(skater: GameSim.Skater) -> bool:
	var man: LiveGame.Man = _men[skater]
	return not man.hurt and not game.pens.is_out(man) and not man.leaving


## The five for an ordinary shift.
func five(side: int) -> Array:
	var squad := game.sides[side]
	if by_man(side):
		return benches[side].posts.map(func(skater: GameSim.Skater) -> LiveGame.Man: return _men[skater])
	return (squad.lines[squad.line] as Array) + (squad.pairs[squad.pair] as Array)


## He has the puck and stays out, whoever's turn it is.
func hold(side: int, man: LiveGame.Man) -> void:
	if by_man(side) and _skaters.has(man):
		OwnShifts.hold(benches[side], _skaters[man])


## Seconds a shift of these men lasts tonight.
func shift_length(side: int, defenders: bool) -> float:
	var bench := benches[side]
	var squad := game.sides[side]
	var unit: Array = squad.pairs[squad.pair] if defenders else squad.lines[squad.line]
	var lasts := 0.0
	for man: LiveGame.Man in unit:
		lasts += (_skaters[man] as GameSim.Skater).legs.z / unit.size()
	var custom := IceTime.length(bench.team, defenders, squad.pair if defenders else squad.line)
	return LiveGame.SHIFT * (1.15 if defenders else 1.0) * lasts * pow(bench.book.tire, -0.9) * (1.0 - Shifts.SHORTER * bench.change.timing) * custom


## How long the men of a unit have been out there. Nobody of it on the ice: long enough.
func shift_of(side: int, unit: Array) -> float:
	for man: LiveGame.Man in unit:
		if man in game.sides[side].on and not man.leaving:
			return man.shift
	return LiveGame.SHIFT * 3.0


## The same men, with somebody else for each who is hurt or in the box.
func healthy(side: int, unit: Array) -> Array:
	var all := unit.duplicate()
	for i in all.size():
		var man: LiveGame.Man = all[i]
		if man.hurt:
			var other := _stands_in(side, man, all)
			if other:
				other.role = man.role
			all[i] = other
	return all.filter(func(man: LiveGame.Man) -> bool: return man != null)


## The freshest one who plays the same position.
func _stands_in(side: int, gone: LiveGame.Man, taken: Array) -> LiveGame.Man:
	var best: LiveGame.Man
	var most := -INF
	var is_defender := (_skaters[gone] as GameSim.Skater).is_defender
	for man: LiveGame.Man in _skaters:
		if man.side != side or man.hurt or man in taken or game.pens.is_barred(man):
			continue
		var skater: GameSim.Skater = _skaters[man]
		var worth := skater.energy + (0.0 if skater.is_defender == is_defender else -9.0)
		if worth > most:
			most = worth
			best = man
	return best


# --- Hurt ---

## After a check. Most of the time nothing is wrong.
func was_hit(man: LiveGame.Man, hit: HitForce) -> void:
	if man.hurt or man.role == "G" or _injuries <= 0.0:
		return
	if _dice.randf() < HURT * hit.hurts * _injuries * SkillEffects.hurts(man.player):
		hurt(man, hit.severity)


## He won't be back tonight. How bad it is follows from how hard he was hit, where a hit did it.
func hurt(man: LiveGame.Man, severity := -1.0) -> void:
	man.hurt = true
	if _skaters.has(man):
		(_skaters[man] as GameSim.Skater).hurt = true
	game.book.result.injuries.append(Injuries.roll(man.player, _dice, severity))
	game._note("injury", man.side, man)


## The goalie can't go on, and the other one takes over. Only between periods.
func hurt_goalie(side: int) -> void:
	var squad := game.sides[side]
	for player in squad.team.depth("G"):
		if player == squad.goalie.player or not player.is_healthy():
			continue
		hurt(squad.goalie)
		relieved.append(squad.goalie)
		squad.goalie = game._man(player, "G", side)
		_ready_goalie(squad.goalie, side, 0.0)
		game._note("goalie_change", side, squad.goalie)
		return


# --- How they have been told to play ---

## This side's choices at this moment.
func now(side: int) -> Dictionary:
	return benches[side].book.now


## Five on each side and nobody in the box: when the plans count.
func is_even(side: int) -> bool:
	var of := game
	return of.pens.full >= 5 and not of.pens.is_killing(side) and not of.pens.has_power(side) and not of.law.goalie_out[side] and of.pens.skaters(side) >= 5


func _is_forward(man: LiveGame.Man) -> bool:
	return man.role in ["C", "LW", "RW"]


## Without the puck. True when the plan has told him where to go.
func directs(man: LiveGame.Man, attacking: bool, presser: LiveGame.Man, helper: LiveGame.Man) -> bool:
	var of := game
	# A pass on its way is still theirs: nobody forgets the plan while it is in the air.
	var carrier := of.owner if of.owner else of._passer
	if attacking or carrier == null or carrier.side == man.side or man == helper or not _is_forward(man) or not is_even(man.side):
		return false
	var plan := now(man.side)
	var out := of.dir(man.side)
	var net := of.net_of(man.side)
	# How far the puck is from their own goal line.
	var deep := (of.puck_at().x - net.x) * out
	if man == presser:
		if plan["forecheck"] == "trap" and deep > LiveGame.GOAL_LINE + LiveGame.BLUE + 4.0 and of._room(of.owner) > 2.5:
			# He steers the carrier to one side and waits for him to come.
			var steer := of.owner.pos + Vector2(-out * 5.0, -signf(of.owner.pos.y + 0.01) * 2.0)
			of._go(man, MatchDirector.inside_rink(steer, 1.0), man.top() * 0.8)
			man.look = of.owner.pos - man.pos
			return true
		return false
	if deep > LiveGame.GOAL_LINE + LiveGame.BLUE - 1.0:
		if plan["forecheck"] == "aggressive" and _is_nearest_of_rest(man, presser):
			# The second man in takes away the nearest way out.
			var outlet: LiveGame.Man
			var nearest := 16.0
			for other in of.sides[1 - man.side].on:
				if other != carrier and other.role != "G" and other.pos.distance_to(carrier.pos) < nearest:
					nearest = other.pos.distance_to(carrier.pos)
					outlet = other
			var spot := outlet.pos + outlet.vel * 0.3 + outlet.pos.direction_to(of.puck_at()) * 1.6 if outlet else carrier.pos + carrier.pos.direction_to(net) * 3.0
			of._go(man, MatchDirector.inside_rink(spot, 0.8), man.top())
			man.look = of.puck_at() - man.pos
			return true
		if plan["forecheck"] == "trap":
			return _in_the_wall(man, net, out)
		if plan["forecheck"] == "balanced" and deep > LiveGame.GOAL_LINE + LiveGame.BLUE + 3.0:
			return _waits_behind(man, presser, net, out)
	if plan["backcheck"] == "hard" and deep > 20.0 and deep <= LiveGame.GOAL_LINE + LiveGame.BLUE - 1.0 and (man.pos.x - net.x) * out > deep - 5.0:
		# All of them race back, until they are well on the right side of the puck.
		of._go(man, Vector2(net.x + out * maxf(deep - 10.0, 8.0), man.pos.y * 0.7), man.top(), false)
		man.look = of.puck_at() - man.pos
		return true
	if plan["backcheck"] == "high" and deep <= LiveGame.GOAL_LINE + 2.0 and _is_highest(man, presser):
		# He stays up the ice, ready for a long pass.
		of._go(man, Vector2(net.x + out * (LiveGame.GOAL_LINE - 1.5), -signf(of.puck_at().y + 0.01) * 4.0), man.top() * 0.8)
		man.look = of.puck_at() - man.pos
		return true
	return false


## One is in after the puck. The other two wait at their blue line, one on each side, and can still get back.
func _waits_behind(man: LiveGame.Man, presser: LiveGame.Man, net: Vector2, out: float) -> bool:
	var of := game
	var side := signf(man.pos.y + 0.001)
	for mate in of.sides[man.side].on:
		if mate != man and mate != presser and _is_forward(mate):
			side = 1.0 if man.pos.y > mate.pos.y or man.pos.y == mate.pos.y and man.role == "LW" else -1.0
	# With a hard backcheck they don't even go that far.
	var far := LiveGame.GOAL_LINE + LiveGame.BLUE + (-3.0 if now(man.side)["backcheck"] == "hard" else 0.5)
	var spot := Vector2(net.x + out * far, side * 5.0 + of.puck_at().y * 0.3) + of._misplaced(man)
	of._go(man, MatchDirector.inside_rink(spot, 1.0), man.top() * 0.9)
	man.look = of.puck_at() - man.pos
	return true


## A line across the middle, shifted to the side the puck is on.
func _in_the_wall(man: LiveGame.Man, net: Vector2, out: float) -> bool:
	var of := game
	var lane: float = {"LW": 7.5, "C": 0.0, "RW": -7.5}[man.role] * -out
	var back: float = 3.0 if man.role == "C" else 0.0
	of._go(man, MatchDirector.inside_rink(Vector2(net.x + out * (LiveGame.GOAL_LINE + 3.5 - back), lane * 0.75 + of.puck_at().y * 0.35), 1.0), man.top() * 0.9)
	man.look = of.puck_at() - man.pos
	return true


func _is_nearest_of_rest(man: LiveGame.Man, presser: LiveGame.Man) -> bool:
	for mate in game.sides[man.side].on:
		if mate != man and mate != presser and _is_forward(mate) and mate.pos.distance_squared_to(game.puck_at()) < man.pos.distance_squared_to(game.puck_at()):
			return false
	return true


func _is_highest(man: LiveGame.Man, presser: LiveGame.Man) -> bool:
	var out := game.dir(man.side)
	for mate in game.sides[man.side].on:
		if mate != man and mate != presser and _is_forward(mate) and mate.pos.x * out > man.pos.x * out:
			return false
	return true


## Where he covers his man from. `off` is how far on the side of the net he usually stays.
func covers_from(man: LiveGame.Man, off: float) -> float:
	if not is_even(man.side):
		return off
	return off * (0.6 if now(man.side)["defense"] == "pressure" else 1.0)


## In their own end, the last word on where he covers.
func covers(man: LiveGame.Man, whom: LiveGame.Man, spot: Vector2, deep: float) -> Vector2:
	if not is_even(man.side):
		return spot
	var net := game.net_of(man.side)
	if deep <= 20.0 and now(man.side)["defense"] == "collapse" and whom.pos.distance_to(net) > 9.0:
		# He lets his man have the outside, and stands in the way in front.
		return spot.lerp(net + net.direction_to(whom.pos) * 6.5, 0.55)
	return spot


## How much deeper than usual a forward comes back while the others are on their way, in metres.
func comes_back(man: LiveGame.Man) -> float:
	return 4.0 if is_even(man.side) and _is_forward(man) and now(man.side)["backcheck"] == "hard" else 0.0


## With the puck on their side: where to wait for it. INF for wherever he likes.
func open_spot(man: LiveGame.Man, inside: bool, ahead: float, strong: float) -> Vector2:
	if not is_even(man.side):
		return Vector2.INF
	var plan := now(man.side)
	var forward := game.dir(man.side)
	var left := -forward
	if inside:
		if man.role in ["LW", "RW"]:
			var mine := (left if man.role == "LW" else -left) * strong > 0.0
			match plan["attack"]:
				"cycle":
					# Low, one in the corner and one behind the net's far post.
					return Vector2((LiveGame.GOAL_LINE - (3.5 if mine else 5.0)) * forward, strong * (10.5 if mine else -4.0))
				"points":
					if not mine:
						return Vector2((LiveGame.GOAL_LINE - 2.6) * forward, strong * 1.0)
		return Vector2.INF
	if plan["breakout"] == "stretch" and ahead < -LiveGame.BLUE - 1.0 and man.role in ["LW", "RW"] and (left if man.role == "LW" else -left) * strong < 0.0:
		# The far winger is gone, up to their blue line.
		return Vector2((LiveGame.BLUE - 3.0) * forward, -strong * 6.5)
	if plan["attack"] == "rush" and man.role in ["LD", "RD"] and (left if man.role == "LD" else -left) * strong < 0.0 and ahead > -LiveGame.BLUE:
		# One of them joins in.
		return Vector2(minf(ahead - 2.0, LiveGame.GOAL_LINE - 12.0) * forward, -strong * 5.0)
	return Vector2.INF


## Whether he gets rid of it here because that is how they play. Asked every time he makes up his mind.
func sends_it_in(man: LiveGame.Man, ahead: float, room: float) -> bool:
	if not is_even(man.side):
		return false
	var plan := now(man.side)
	if plan["breakout"] == "safe" and ahead < -LiveGame.BLUE and room < 4.0:
		return game._rng.randf() < 0.16
	if ahead > 0.5 and ahead < LiveGame.BLUE + 1.0:
		var them := now(1 - man.side)
		var likes: float = {"cycle": 0.24, "rush": 0.0}.get(plan["attack"], 0.05)
		if them["forecheck"] == "trap" and plan["attack"] != "rush":
			likes += 0.08
		return room < 6.0 and likes > 0.0 and game._rng.randf() < likes
	return false


## How keen he is on a shot from here.
func shoots(man: LiveGame.Man) -> float:
	if not is_even(man.side):
		return 1.0
	var plan := now(man.side)
	var keen: float = {"shoot": 1.35, "patient": 0.72}.get(plan["offense"], 1.0)
	if plan["attack"] == "points":
		keen *= 1.5 if man.role in ["LD", "RD"] else 0.92
	return keen


## How long he waits for something better, next to the usual.
func waits(man: LiveGame.Man) -> float:
	if not is_even(man.side):
		return 1.0
	var plan := now(man.side)
	return float({"shoot": 0.9, "patient": 1.25}.get(plan["offense"], 1.0)) * (0.92 if plan["attack"] == "rush" else 1.0)


## How much more he likes a pass to this mate, on the scale of LiveGame.chance_from().
func likes_pass(man: LiveGame.Man, to: LiveGame.Man, inside: bool) -> float:
	if not is_even(man.side):
		return 0.0
	var plan := now(man.side)
	if inside and plan["attack"] == "points" and to.role in ["LD", "RD"]:
		return 0.022
	if not inside and plan["breakout"] == "stretch" and (to.pos.x - man.pos.x) * game.dir(man.side) > 14.0:
		return 0.02
	return 0.0
