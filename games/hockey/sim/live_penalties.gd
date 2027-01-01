class_name LivePenalties
extends RefCounted
## Penalties in a live game: fouls, the referee's call, the box, and how teams play while somebody is in it.
##
## A foul is a stick or a body that has really touched somebody. This looks at where every stick and body went in the step
## that was just played. A blade between his skates takes his feet away, a stick round his waist slows him down, and he is
## tripped or hooked whether anybody calls it or not. Who does it is mostly a matter of reading the game: a defender who is
## where he should be doesn't have to reach. Whether it is called is a matter of what a referee can see from where he is.
##
## The rules, the names of the fouls and what is kept are the same as in GameSim.

const STEP := LiveGame.STEP
## Every strength in one place.
## How often contact of each kind becomes a foul, for an average player who isn't tired or beaten.
const TRIPS := 0.0056
const HOOKS := 0.011
const HOLDS := 0.02
const SLASHES := 0.002
const INTERFERES := 0.0013
const HIGH_STICKS := 0.0016
const CROSS_CHECKS := 0.012
const ROUGHS := 0.0125
const BOARDS := 0.045
const TOO_MANY := 0.01
## Closer than this he has an arm round him, and that is holding. Further off it is his stick.
const ARMS_LENGTH := 1.3
## A hit on somebody who got rid of the puck this long ago, in seconds, is late, and this much likelier to be a foul.
const LATE_FROM := 0.7
const LATE_UNTIL := 1.8
const LATE := 3.0
## Losing a race to a loose puck, against being beaten by the man who has it.
const RACES := 0.15
## How often a clear from his own end with somebody right on him goes over the glass, for an average passer who keeps
## his head, and how high over it in metres.
const OVER_GLASS := 0.02
const CLEARS_GLASS_BY := 0.9
const OVER_THE_GLASS := "delay of game"
## What makes a player foul more: for each point of defensive IQ (-1.5 to 1.5), discipline and love of contact (-1 to 1),
## for tired legs, and for having been beaten. A team that is a man short is more careful.
const CARE_IQ := 0.5
const CARE_DISCIPLINE := 0.4
const CARE_CONTACT := 0.15
const CARE_TIRED := 0.5
const CARE_BEATEN := 0.6
const CARE_SHORT := 0.7
## How well a referee sees a foul: near him, far away (metres), and through a body in the way.
const SEES := 0.95
const SEES_FAR := 0.6
const FAR := 34.0
const SCREENED := 0.65
## How plain each foul is to see.
const PLAIN := {"tripping": 1.0, "hooking": 0.85, "holding": 0.8, "slashing": 0.8, "interference": 0.85, "high-sticking": 0.95,
	"roughing": 0.9, "cross-checking": 0.75, "boarding": 0.95, "too many men on the ice": 1.0, "delay of game": 1.0}
## The rule book leaves these two to nobody's judgment: no referee lets them go.
const NO_JUDGMENT: Array[String] = ["too many men on the ice", "delay of game"]
## How far apart the strictest and the most lenient referee are: one calls this much more than the average, one this much less.
const REFEREES_DIFFER := 0.2
## How often a high stick draws blood (four minutes), and how hard a hit from behind into the boards has to be for five.
const DRAWS_BLOOD := 0.12
const MAJOR_BOARDING := 9.0
## After somebody has fouled, how long before he can again, and how long two players leave each other alone, in seconds.
const CALMS_DOWN := 6.0
const PAIR_RESTS := 1.6

## How long the whistle takes once the guilty team has the puck, and how long the stoppage lasts, in seconds.
const REACTS := 0.25
const STOPPAGE := 10.5
## Skating to the box, and a goalie to his bench or back to his net, in metres a second.
const TO_BOX := 5.0
const GOALIE_PACE := 6.5
## Shifts of a power play unit and a penalty kill unit, in seconds.
const POWER_SHIFT := 52.0
const KILL_SHIFT := 32.0
## A killer with somebody this near throws it down the ice, and how much harder than an ordinary dump-in.
const CLEARS_IN := 4.0
const CLEARS_WITH := 7.0
## A killer goes after the puck from this near. Otherwise he keeps his place.
const KILL_REACH := 3.4
## A second killer only leaves his place for a loose puck this near.
const HELPS_WITHIN := 3.0
## The second man on a power play goes for a loose puck from this near.
const HUNTS_WITHIN := 7.0

const BENCH_MINOR := "too many men on the ice"


## Somebody in the box, or on his way there.
class Sentence:
	var man: LiveGame.Man
	var side := 0
	## Seconds left, and the minutes he was given.
	var left := 120.0
	var minutes := 2
	var foul := ""
	var seat := 0
	## Whether his team is a man short for it. Not when both teams lose somebody at once with others already off.
	var counts := true
	## A goal ends a minor. It doesn't end a major.
	var is_major := false


## A foul a referee has seen and play hasn't stopped for yet: his arm is up.
class Call:
	var man: LiveGame.Man
	var foul := ""
	var minutes := 2
	var victim: LiveGame.Man
	var spot := Vector2.ZERO
	var time := 0.0
	## Who sits for it, when that isn't who did it.
	var serves: LiveGame.Man


## Skaters a side with nobody in the box. Three in overtime.
var full := 5
## How rough the game is, where 1 is usual and 0 is a game without fouls.
var strict := 1.0
## How many fouls each side's way of playing brings, next to the usual. See LiveCoach.
var plays_hard: Array[float] = [1.0, 1.0]
## How strict each of tonight's two referees is, where 1 is the average: what the one lets go the other calls. Whoever
## assigns referees to a game sets this. Until then every game gets a pair of its own, read off its seed.
var referees: Array[float] = [1.0, 1.0]
var box: Array[Sentence] = []
var pending: Array[Call] = []
## What was called at the last whistle, for whoever shows the game: { man, foul, minutes, spot, side }.
var called: Array[Dictionary] = []
## Whether a goalie is off for an extra man while a call against the others is waiting.
var goalie_off: Array[bool] = [false, false]
var box_score := {}

## For both sides: the special units, which one is next, whether one is out there instead of a regular line, who has
## which place in the shape, and the shapes.
var _power: Array = [[], []]
var _kill: Array = [[], []]
var _turn: Array[int] = [0, 0]
var _is_special: Array[bool] = [false, false]
var _posts: Array[Dictionary] = [{}, {}]
var _shape: Array[String] = ["spread", "spread"]
var _box_shape: Array[String] = ["box", "box"]
## The place everybody plays at five on five.
var _base := {}
## When a pair may next touch in the same way, and when a man last fouled.
var _met := {}
var _fouled := {}
## How long two of them have been leaning on each other in front of a net.
var _held := {}
var _seen_events := 0
## The puck as the referees follow it.
var _watched := Vector2.ZERO
var _whistle_at := -1.0
## Who had the puck last, and when.
var _carrier: LiveGame.Man
var _carried_at := -9.0
## Who has just lifted a clear towards the glass, and when.
var _lifted_by: LiveGame.Man
var _lifted_at := -9.0


func setup(game: LiveGame, index: int, lineup: Dictionary) -> void:
	var side := game.sides[index]
	var found := {}
	for unit: Array in side.lines + side.pairs:
		for man: LiveGame.Man in unit:
			found[man.player.id] = man
			_base[man.player.id] = man.role
	var units := Lines.special_units(side.team, lineup)
	for key: String in ["power", "kill"]:
		for unit: Array in units[key]:
			var men: Array[LiveGame.Man] = []
			for player: Player in unit:
				if player and found.has(player.id):
					men.append(found[player.id])
			(_power if key == "power" else _kill)[index].append(men)
	if index == 1:
		for i in 2:
			# Read off the game's dice without rolling them.
			referees[i] = 1.0 + REFEREES_DIFFER * (float(hash([game._rng.seed, "referee", i]) % 2001) / 1000.0 - 1.0)
		for i in 2:
			var plan := Tactics.plan_for(game.sides[i].team, game.sides[1 - i].team)
			_shape[i] = plan["power_play"] if Systems.POWER_SPOTS.has(plan["power_play"]) else "spread"
			_box_shape[i] = plan["penalty_kill"] if Systems.KILL_SPOTS.has(plan["penalty_kill"]) else "box"
	for key: String in ["pim", "pp", "ppg", "shg"]:
		game.stats[key] = [0, 0]
	for key: String in ["pptoi", "shtoi"]:
		game.stats[key] = [0.0, 0.0]


# --- What others ask ---

func _counting(side: int) -> int:
	var count := 0
	for each in box:
		if each.side == side and each.counts:
			count += 1
	return count


## How many skaters a side may have. With few skaters to begin with the other team gets another one instead.
func skaters(side: int) -> int:
	var short := mini(_counting(side), 2)
	if full >= 5:
		return full - short
	return clampi(full + mini(_counting(1 - side), 2) - short, full, 5)


func is_killing(side: int) -> bool:
	return skaters(side) < skaters(1 - side)


func has_power(side: int) -> bool:
	return skaters(side) > skaters(1 - side)


## Seconds until the numbers on the ice change next, and 0 when nobody is short.
func seconds_left() -> float:
	var soonest := INF
	for side in 2:
		# With three in the box the first one out makes no difference.
		var makes_no_difference := _counting(side) > 2
		var last := 0.0
		for each in _running(side):
			last = maxf(last, each.left)
			if not makes_no_difference:
				soonest = minf(soonest, each.left)
		if makes_no_difference:
			soonest = minf(soonest, last)
	return 0.0 if soonest == INF else maxf(soonest, 0.0)


## As in MatchDirector.strength.
func strength(game: LiveGame) -> Dictionary:
	var empty: Array[bool] = [true, true]
	var counts: Array[int] = [skaters(0), skaters(1)]
	for side in 2:
		empty[side] = not game.sides[side].goalie in game.sides[side].on
	return {"skaters": counts, "left": seconds_left(), "empty": empty}


## Where he sits: { side, seat, left }, or nothing when he isn't in the box.
func seat_of(player: Player) -> Dictionary:
	for each in box:
		if each.man.player == player:
			return {"side": each.side, "seat": each.seat, "left": each.left}
	return {}


func strength_of_goal(side: int) -> String:
	return "PP" if has_power(side) else ("SH" if is_killing(side) else "EV")


## Which side has a call against it that play hasn't stopped for, or -1.
func waiting_for() -> int:
	return pending[0].man.side if not pending.is_empty() else -1


## The two at most whose time runs. A third one waits until one of them is out.
func _running(side: int) -> Array[Sentence]:
	var found: Array[Sentence] = []
	for each in box:
		if each.side == side and each.counts and found.size() < 2:
			found.append(each)
	return found


## Not there to play: in the box, or hurt.
func is_out(man: LiveGame.Man) -> bool:
	return man.hurt or is_barred(man)


func is_barred(man: LiveGame.Man) -> bool:
	for each in box:
		if each.man == man:
			return true
	return false


func _tally(man: LiveGame.Man, key: String, by: float) -> void:
	if not box_score.has(man.player.id):
		box_score[man.player.id] = {"pim": 0, "pptoi": 0.0, "shtoi": 0.0, "ppg": 0, "shg": 0}
	box_score[man.player.id][key] += by


# --- Once a step ---

func step(game: LiveGame) -> void:
	if game.phase != LiveGame.Phase.PLAY:
		return
	_watched = _watched.lerp(game.puck_at(), 1.0 - exp(-3.0 * STEP))
	for side in 2:
		# Out for a moment and back in is not coming in again.
		if game._zone * game.dir(side) > 0.0:
			_out_since[side] = -1.0
		elif _out_since[side] < 0.0:
			_out_since[side] = game.clock
		elif game.clock - _out_since[side] > 1.5:
			_outside_at[side] = game.clock
	if game.owner and game.owner.leaving:
		# On his way off, he leaves it.
		game.owner = null
	if game.owner and game.owner.role != "G":
		_carrier = game.owner
		_carried_at = game.clock
	_serve(game)
	_read_events(game)
	_look_for_fouls(game)
	_over_glass(game)
	_delay(game)


## The clock of everybody in the box, and out he comes.
func _serve(game: LiveGame) -> void:
	if box.is_empty():
		return
	for side in 2:
		if skaters(0) != skaters(1):
			var key := "pptoi" if has_power(side) else "shtoi"
			game.stats[key][side] += STEP
			for man in game.sides[side].on:
				_tally(man, key, STEP)
	var running: Array[Sentence] = _running(0) + _running(1)
	for each: Sentence in box.duplicate():
		if each in running or not each.counts:
			each.left -= STEP
		if each.left <= 0.001 and each.counts:
			_let_out(game, each, true)


## Who comes out of the box gets this many seconds to join the play before his team changes: otherwise the tired killers went off in the
## very moment he stepped out, and he with them.
const JOINS_FOR := 6.0
var _joined_at: Array[float] = [-99.0, -99.0]


## Out of the box. In play he joins his team if it may have one more, and otherwise he skates across to his bench.
func _let_out(game: LiveGame, sentence: Sentence, joins: bool) -> void:
	var before := skaters(sentence.side)
	var others := skaters(1 - sentence.side)
	box.erase(sentence)
	var man := sentence.man
	var side := game.sides[sentence.side]
	game._note("penalty_over", sentence.side, man)
	if man in game.men:
		# He never got as far as the box.
		game.men.erase(man)
	else:
		_place(game, man, Benches.box_gate(man.side), -1.0)
	game.men.append(man)
	man.leaving = true
	if joins and skaters(sentence.side) > before:
		man.leaving = false
		man.role = _missing_role(side)
		side.on.append(man)
		_joined_at[sentence.side] = game.clock
	if joins and skaters(1 - sentence.side) < others:
		# Overtime: the other team has a man too many now. The one furthest from the puck goes off, and never the centre or
		# whoever has it: a whole new unit in the middle of play took the puck to the bench with it.
		var theirs := game.sides[1 - sentence.side]
		var off: LiveGame.Man = null
		var puck := game.puck_at()
		for each in theirs.on:
			if each.role in ["G", "X", "C"] or each == game.owner:
				continue
			if off == null or each.pos.distance_to(puck) > off.pos.distance_to(puck):
				off = each
		if off:
			theirs.on.erase(off)
			off.leaving = true
			off.doing = ""
		else:
			game._put_on(theirs)


func _missing_role(side: LiveGame.Squad) -> String:
	for role: String in ["C", "LW", "RW", "LD", "RD"]:
		if not side.on.any(func(man: LiveGame.Man) -> bool: return man.role == role):
			return role
	return "LW"


## Through a gate and onto the ice.
func _place(game: LiveGame, man: LiveGame.Man, gate: Vector2, inwards: float) -> void:
	man.pos = Vector2(gate.x, gate.y + inwards * 0.5)
	man.vel = Vector2(0, inwards * 2.0)
	man.accel = Vector2.ZERO
	man.facing = Vector2(0, inwards)
	man.spin = 0.0
	man.shift = 0.0
	man.doing = ""
	man.reach = Vector2.ZERO
	man.reach_vel = Vector2.ZERO
	man.stagger = 0.0
	man.down = 0.0
	man.follow_until = 0.0
	man.busy_until = game.clock + 0.3
	man.think_at = game.clock
	man.looks_at = game.clock
	man.marks = null
	man.stick = game._blade(man)


func _read_events(game: LiveGame) -> void:
	while _seen_events < game.events.size():
		var event := game.events[_seen_events]
		_seen_events += 1
		match event["what"]:
			"hit":
				_after_hit(game, event)
			"has":
				_count_men(game, _find(game, event["player"]))
				if waiting_for() == int(event["side"]) and _whistle_at < 0.0:
					_whistle_at = game.clock + REACTS
			"pass", "dump":
				# Their goalie has played it.
				var man := _find(game, event["player"])
				if man and event["what"] == "pass":
					_fed_by[man.side] = man
				if man and man.role == "G" and waiting_for() == man.side and _whistle_at < 0.0:
					_whistle_at = game.clock + REACTS
				if man and event["what"] == "dump":
					_lifts(game, man)


func _find(game: LiveGame, id: int) -> LiveGame.Man:
	for man in game.men:
		if man.player.id == id:
			return man
	return null


# --- Fouls ---

## How ready he is to do something he shouldn't, where 1 is an average player who is fresh and in position.
func temptation(man: LiveGame.Man, beaten := 0.0) -> float:
	var tired := clampf((man.shift - 25.0) / 50.0, 0.0, 1.0)
	var player := man.player
	return strict * plays_hard[man.side] * exp(-CARE_IQ * man.defends - CARE_DISCIPLINE * player.tendency("discipline") + CARE_CONTACT * player.tendency("physical")
			+ CARE_TIRED * tired + CARE_BEATEN * beaten) * (CARE_SHORT if is_killing(man.side) else 1.0)


## Whether these two may meet in this way now. They get one chance and then leave each other alone for a moment.
func _may(game: LiveGame, man: LiveGame.Man, other: LiveGame.Man, how: String, rest := PAIR_RESTS) -> bool:
	var key := [how, man.player.id, other.player.id]
	if game.clock < float(_met.get(key, -9.0)):
		return false
	_met[key] = game.clock + rest
	return game.clock > float(_fouled.get(man.player.id, -99.0)) + CALMS_DOWN


func _look_for_fouls(game: LiveGame) -> void:
	for man in game.men:
		if man.role == "G" or man.leaving or man.down > 0.0:
			continue
		for other in game.sides[1 - man.side].on:
			var gap := man.pos.distance_to(other.pos)
			if gap > 2.3 or other.down > 0.0:
				continue
			if other.role == "G":
				_run_goalie(game, man, other, gap)
			elif not _stick_on(game, man, other, gap) and not _holds_up(game, man, other, gap):
				_body_on(game, man, other, gap)


## His stick and somebody else's legs, hands or face. Returns whether it was a foul.
func _stick_on(game: LiveGame, man: LiveGame.Man, other: LiveGame.Man, gap: float) -> bool:
	var hands := man.pos + man.facing * 0.3
	var near := Geometry2D.get_closest_point_to_segment(other.pos, hands, man.stick)
	var off := near.distance_to(other.pos)
	var at := game.puck_at()
	var carries := other == game.owner or (other == _carrier and game.clock - _carried_at < 0.5)
	var speed := other.vel.length()
	var low := hands.distance_to(near) / maxf(hands.distance_to(man.stick), 0.1)
	var works := man.reach.length() > 0.35 and man.busy_until <= game.clock
	var won := game._stripped_by == man and game.clock - _carried_at < 0.4
	var beaten := _beaten(game, man, other)
	# The low half of the shaft or the blade in between his skates while he goes for the puck.
	if works and off < 0.3 and low > 0.55 and speed > 3.0 and (carries or other.pos.distance_to(at) < 2.0) and not won:
		if _may(game, man, other, "feet") and game._rng.randf() < TRIPS * temptation(man, beaten) * clampf((other.vel - man.vel).length() / 4.0, 0.4, 1.6):
			_fall(game, other, man)
			_foul(game, man, "tripping", other)
			return true
	# Beaten: he gets his stick or an arm round him from behind, and hangs on.
	if carries and beaten > 0.0 and speed > 3.5 and gap > 0.85 and gap < 2.1:
		var arm := gap < ARMS_LENGTH
		if _may(game, man, other, "beaten", 2.5) and game._rng.randf() < (HOLDS if arm else HOOKS) * beaten * temptation(man) * _danger(game, other):
			man.sweep = (other.pos + other.facing * 0.1 - game._blade(man)).limit_length(LiveGame.STICK_REACH)
			man.sweep_until = game.clock + 0.55
			var pull := other.vel * (0.35 if arm else 0.28)
			other.vel -= pull
			other.knock -= pull
			other.stagger = maxf(other.stagger, 0.35)
			man.vel += pull * 0.4
			_foul(game, man, "holding" if arm else "hooking", other, 2, "beaten")
			return true
	# Swinging at the puck and getting his hands or his stick.
	var fast := (man.stick_vel - man.vel).length()
	if works and carries and fast > 3.0 and not won:
		var gloves := other.pos + other.facing * 0.45
		if gloves.distance_to(man.stick) < 0.35 and man.stick.distance_to(at) > LiveGame.MEETS + 0.05:
			if _may(game, man, other, "hands") and game._rng.randf() < SLASHES * temptation(man, beaten) * clampf(fast / 5.0, 0.6, 1.6):
				other.stagger = maxf(other.stagger, 0.2)
				if other == game.owner and game._rng.randf() < 0.4:
					game._release(other, 0.4)
				_foul(game, man, "slashing", other)
				return true
	# Sticks come up when two of them work for the same puck.
	if gap < 1.35 and fast > 2.5 and man.pos.distance_to(at) < 2.2 and other.pos.distance_to(man.stick) < 0.4:
		if _may(game, man, other, "face", 3.0) and game._rng.randf() < HIGH_STICKS * temptation(man):
			other.stagger = maxf(other.stagger, 0.6)
			if other == game.owner:
				game._release(other, 0.6)
			_foul(game, man, "high-sticking", other, 4 if game._rng.randf() < DRAWS_BLOOD else 2)
			return true
	return false


## Beaten to a loose puck: the other man is a step ahead of him and going to get there first, so he gets an arm or a stick
## on him and holds him up. Returns whether it was a foul.
func _holds_up(game: LiveGame, man: LiveGame.Man, other: LiveGame.Man, gap: float) -> bool:
	if game.owner != null or gap < 0.85 or gap > 2.1:
		return false
	var at := game.puck_at()
	var theirs := other.pos.distance_to(at)
	var behind := man.pos.distance_to(at) - theirs
	if theirs > 9.0 or theirs < 1.2 or behind < 0.5 or other.vel.dot(other.pos.direction_to(at)) < 3.5 or man.vel.dot(man.pos.direction_to(at)) < 2.0:
		return false
	var arm := gap < ARMS_LENGTH
	if not _may(game, man, other, "race", 2.5) or game._rng.randf() >= (HOLDS if arm else HOOKS) * RACES * clampf(behind / 1.5, 0.3, 1.0) * temptation(man) * _danger(game, other):
		return false
	man.sweep = (other.pos + other.facing * 0.1 - game._blade(man)).limit_length(LiveGame.STICK_REACH)
	man.sweep_until = game.clock + 0.55
	var pull := other.vel * (0.35 if arm else 0.28)
	other.vel -= pull
	other.knock -= pull
	other.stagger = maxf(other.stagger, 0.35)
	man.vel += pull * 0.4
	# Keeping a man from a puck he hasn't got is interference, with whatever it is done.
	_foul(game, man, "holding" if arm else "interference", other, 2, "race")
	return true


## How badly the other man has got past him: 0 while he is between him and the net, up to 1.
func _beaten(game: LiveGame, man: LiveGame.Man, other: LiveGame.Man) -> float:
	var home := other.pos.direction_to(game.net_of(man.side))
	var behind := (other.pos - man.pos).dot(home)
	if behind < 0.25 or other.vel.dot(home) < 1.5:
		return 0.0
	var leaves := (other.vel - man.vel).dot(other.vel.normalized())
	return clampf(behind / 1.2, 0.2, 1.0) * clampf(0.4 + leaves * 0.3, 0.2, 1.0)


## How much worse it gets if he lets him go.
func _danger(game: LiveGame, other: LiveGame.Man) -> float:
	return 0.5 + clampf(1.0 - other.pos.distance_to(game.net_of(1 - other.side)) / 40.0, 0.0, 1.0)


## His body and somebody who hasn't got the puck.
func _body_on(game: LiveGame, man: LiveGame.Man, other: LiveGame.Man, gap: float) -> void:
	if other == game.owner or gap > LiveGame.APART + 0.12:
		return
	var way := man.pos.direction_to(other.pos)
	var mine := man.vel_in.dot(way)
	var theirs := -other.vel_in.dot(way)
	var at := game.puck_at()
	var ago := game.clock - _carried_at
	var had := other == _carrier and ago < LATE_FROM
	# He finishes his check on a man who has long since moved it.
	var late := other == _carrier and ago >= LATE_FROM and ago < LATE_UNTIL
	var plays := man.pos.distance_to(at) < 2.0 or other.pos.distance_to(at) < 1.6
	if mine > 2.6 and mine > theirs + 1.0 and not had and (late or not plays):
		if _may(game, man, other, "body", 2.5) and game._rng.randf() < INTERFERES * (LATE if late else 1.0) * temptation(man) * clampf(mine / 4.0, 0.7, 1.8):
			_shove(game, man, other, minf(mine, 5.0) * 0.6)
			_foul(game, man, "interference", other, 2, "late" if late else "pick")
			return
	# Two of them in front of a net, pushing for the same ice.
	if other.pos.distance_to(game.net_of(man.side)) > 4.5:
		return
	var key := [man.player.id, other.player.id]
	var since: Array = _held.get(key, [0.0, -9.0])
	var time := float(since[0]) + STEP if game.clock - float(since[1]) < 0.3 else 0.0
	_held[key] = [time, game.clock]
	if time > 0.4 and _may(game, man, other, "crease", 2.5) and game._rng.randf() < CROSS_CHECKS * temptation(man):
		if other.vel.length() > man.vel.length() + 0.8:
			# He is on his way out of there, and doesn't get to go.
			other.vel *= 0.6
			other.stagger = maxf(other.stagger, 0.3)
			_foul(game, man, "holding", other, 2, "net")
			return
		_shove(game, man, other, 2.4)
		_foul(game, man, "cross-checking", other)


func _shove(game: LiveGame, man: LiveGame.Man, other: LiveGame.Man, speed: float) -> void:
	var push := man.pos.direction_to(other.pos) * speed
	other.vel += push
	other.knock += push
	other.stagger = maxf(other.stagger, 0.5)
	if speed > 2.0 and game._rng.randf() < 0.5:
		_fall(game, other, man)


## Into the goalie at speed, on his own accord.
func _run_goalie(game: LiveGame, man: LiveGame.Man, goalie: LiveGame.Man, gap: float) -> void:
	var way := man.pos.direction_to(goalie.pos)
	if gap > LiveGame.APART + 0.05 or man.vel_in.dot(way) < 2.8 or goalie.leaving:
		return
	for other in game.sides[goalie.side].on:
		if other != goalie and other.pos.distance_to(man.pos) < 1.15:
			# He was pushed.
			return
	if _may(game, man, goalie, "goalie", 3.0) and game._rng.randf() < INTERFERES * temptation(man):
		goalie.stagger = 0.4
		goalie.knock += way * 1.2
		_foul(game, man, "interference", goalie)


## A check on somebody turned to the boards, or one that goes too far.
func _after_hit(game: LiveGame, event: Dictionary) -> void:
	var man := _find(game, event["player"])
	var other := _find(game, event["on"])
	if man == null or other == null or not _may(game, man, other, "hit", 0.5):
		return
	var way := man.pos.direction_to(other.pos)
	var ahead := other.pos + way * Contact.NEAR_BOARDS
	var by_boards := not MatchDirector.inside_rink(ahead, 0.3).is_equal_approx(ahead)
	var hard := (man.vel_in - other.vel_in).dot(way)
	if by_boards and way.dot(other.facing) > 0.6:
		if game._rng.randf() < BOARDS * temptation(man) * clampf(hard / 5.0, 0.4, 1.6):
			_foul(game, man, "boarding", other, 5 if hard > MAJOR_BOARDING else 2)
	elif game._rng.randf() < ROUGHS * temptation(man) * clampf(hard / 4.0, 0.7, 1.8):
		_foul(game, man, "roughing", other)


## He has come on for somebody who is still well out on the ice, and plays the puck.
func _count_men(game: LiveGame, man: LiveGame.Man) -> void:
	if man == null or man.role in ["G", "X"] or man.shift > 3.5 or game.clock - game._dropped_at < 6.0:
		return
	for mate in game.men:
		if mate.side == man.side and mate.leaving and mate.role != "G" and not is_barred(mate) and mate.pos.distance_to(game._bench_spot(mate)) > 3.5:
			if _may(game, man, mate, "change", 20.0) and game._rng.randf() < TOO_MANY * strict: # the league's setting counts for the bench too: at 0 there are no penalties at all, as in GameSim
				_foul(game, man, BENCH_MINOR, null)
			return


func _fall(game: LiveGame, man: LiveGame.Man, by: LiveGame.Man) -> void:
	var fall := Contact.fall_time(man.vel.length(), 3.0, (man.skate + man.checking) * 0.5)
	man.falls += 1
	# A trip, not a blow.
	man.fell_force = 3.0
	man.fell_way = man.vel.normalized()
	man.fell_from = man.vel
	man.down = fall["total"]
	man.down_for = fall["total"]
	man.up_for = fall["up"]
	game.stats["falls"] = int(game.stats.get("falls", 0)) + 1
	if man == game.owner:
		game._stripped_by = by
		game._release(man, float(fall["total"]))


## A clear from his own end with somebody right on him. He gets under it to be rid of it, and now and then it is on its
## way over the glass. Whether it gets there is the puck's business from here on.
func _lifts(game: LiveGame, man: LiveGame.Man) -> void:
	var way := game.dir(man.side)
	if strict <= 0.0 or man.role == "G" or man.pos.x * way > -LiveGame.BLUE or game.puck.pos.y > 0.3:
		return
	var rushed := clampf((5.5 - game._room(man)) / 4.0, 0.1, 1.0)
	var tired := clampf((man.shift - 25.0) / 50.0, 0.0, 1.0)
	if game._rng.randf() >= OVER_GLASS * strict * rushed * exp(-0.5 * man.calm) * clampf(1.7 - man.passing / 85.0, 0.6, 1.5) * (1.0 + CARE_TIRED * tired):
		return
	var from := game.puck_at()
	var along := game.puck_speed()
	var pace := along.length()
	if pace < 8.0:
		return
	# How far it is to the glass the way it is going.
	var reach := 0.0
	while reach < 70.0:
		var there := from + along / pace * (reach + 1.0)
		if not MatchDirector.inside_rink(there, 0.2).is_equal_approx(there):
			break
		reach += 1.0
	var time := maxf((reach + 1.0) / pace, 0.25)
	var height := PuckMotion.GLASS_HEIGHT + CLEARS_GLASS_BY * game._rng.randf_range(0.2, 1.6)
	var up := (height + 0.5 * PuckMotion.GRAVITY * time * time) / time
	if up > 13.0:
		# Too far off to get it that high.
		return
	game.puck.launch(game.puck.pos, Vector3(along.x, up, along.y))
	game.puck.may_leave = true
	_lifted_by = man
	_lifted_at = game.clock


## It is out of play: a whistle, and two minutes for whoever put it there from his own end.
func _over_glass(game: LiveGame) -> void:
	if _lifted_by == null:
		return
	if game.puck.is_out:
		var man := _lifted_by
		_lifted_by = null
		game._note("foul", man.side, man, {"foul": OVER_THE_GLASS, "called": true, "on": 0, "how": "glass"})
		call_on(game, man, OVER_THE_GLASS, null)
		# It flies on into the seats.
		game._slides = true
		game._whistle(man.pos)
	elif game.owner != null or game.clock - _lifted_at > 4.0:
		# It stayed in.
		_lifted_by = null
		game.puck.may_leave = false


## It has happened. Now somebody has to see it.
func _foul(game: LiveGame, man: LiveGame.Man, what: String, victim: LiveGame.Man, minutes := 2, how := "") -> void:
	_fouled[man.player.id] = game.clock
	var spot := victim.pos if victim else man.pos
	var seen := game._rng.randf() < sight(game, spot, man, victim, float(PLAIN.get(what, 0.8)), not what in NO_JUDGMENT)
	game._note("foul", man.side, man, {"foul": what, "called": seen, "on": victim.player.id if victim else 0, "how": how})
	if seen:
		call_on(game, man, what, victim, minutes)


## His arm goes up. Play goes on until the guilty team has the puck.
func call_on(game: LiveGame, man: LiveGame.Man, what: String, victim: LiveGame.Man, minutes := 2) -> void:
	if is_barred(man) or pending.any(func(other: Call) -> bool: return other.man == man or other.serves == man):
		return
	var call := Call.new()
	call.man = man
	call.foul = what
	call.minutes = minutes
	call.victim = victim
	call.spot = victim.pos if victim else man.pos
	call.time = game.clock
	if what == BENCH_MINOR:
		call.serves = _server(game, man)
	pending.append(call)
	game._note("delayed", man.side, man, {"foul": what})
	if game.owner and game.owner.side == man.side:
		_whistle_at = game.clock + REACTS * 2.0


## A bench minor: a forward on the ice who won't be missed on the kill.
func _server(game: LiveGame, man: LiveGame.Man) -> LiveGame.Man:
	var best := man
	var least := INF
	for mate in game.sides[man.side].on:
		if mate.role == "G" or _is_back(mate) or is_out(mate):
			continue
		var worth := mate.guard + mate.player.rating("faceoffs") * 0.2
		if worth < least:
			least = worth
			best = mate
	return best


## How likely the referees between them are to call something at a place, from 0 to 1: each has to see it, and then to
## think it worth a penalty. `plain` is how plain the foul is to see, and a strict referee calls what a lenient one lets go.
func sight(game: LiveGame, spot: Vector2, man: LiveGame.Man, victim: LiveGame.Man, plain := 1.0, judged := false) -> float:
	var missed := 1.0
	var posts := referee_posts()
	var strictness := 0.0
	var weight := 0.0
	for i in posts.size():
		var post := posts[i]
		var sees := lerpf(SEES, SEES_FAR, clampf((post.distance_to(spot) - 8.0) / (FAR - 8.0), 0.0, 1.0))
		for other in game.men:
			if other != man and other != victim and other.pos.distance_to(spot) > 0.9 and Geometry2D.get_closest_point_to_segment(other.pos, post, spot).distance_to(other.pos) < 0.45:
				sees *= SCREENED
		missed *= 1.0 - sees
		# Whoever has the better view of it has more of the say.
		strictness += sees * referees[i % referees.size()]
		weight += sees
	if judged and weight > 0.0:
		plain *= strictness / weight
	return (1.0 - missed) * clampf(plain, 0.0, 1.0)


## One of them deep in the end the puck is in, the other trailing it, on opposite sides. See Officials.
func referee_posts() -> Array[Vector2]:
	var found: Array[Vector2] = []
	var path := Officials.REFEREE_PATH
	for end: float in [-1.0, 1.0]:
		var at := _watched.x * end
		var along := path[-1].y
		for i in range(1, path.size()):
			if at < path[i].x:
				along = remap(maxf(at, path[i - 1].x), path[i - 1].x, path[i].x, path[i - 1].y, path[i].y)
				break
		found.append(MatchDirector.inside_rink(Vector2(along * end, 10.4 * end), 0.9))
	return found


# --- The call ---

## While an arm is up: a man for the goalie, and the whistle as soon as the guilty team has the puck.
func _delay(game: LiveGame) -> void:
	if pending.is_empty():
		_whistle_at = -1.0
		return
	var guilty := pending[0].man.side
	if (_whistle_at >= 0.0 and game.clock >= _whistle_at) or pending.any(func(call: Call) -> bool: return call.man.side != guilty):
		game._slides = true
		game._whistle(game.puck_at())
		return
	var others := 1 - guilty
	var owner := game.owner
	if goalie_off[others] or _whistle_at >= 0.0 or owner == null or owner.side != others or owner.role == "G":
		return
	if game.clock - pending[0].time > 0.7 and owner.pos.distance_to(game.net_of(others)) > 14.0 and game._room(owner) > 1.2 and game.sides[others].goalie in game.sides[others].on:
		# The others can't score without a whistle: he can go.
		goalie_off[others] = true
		game._put_on(game.sides[others])


## Play has stopped, for whatever reason, and the next faceoff is at `spot`. What was waiting is called now. Returns
## where the faceoff is and how long until it.
func stopped(game: LiveGame, spot: Vector2, wait: float) -> Array:
	called.clear()
	_whistle_at = -1.0
	_lifted_by = null
	for side in 2:
		goalie_off[side] = false
		if _is_special[side] and _shift(game, side) > 18.0:
			_turn[side] += 1
	for each: Sentence in box.duplicate():
		if not each.counts and each.left <= 0.0:
			_let_out(game, each, false)
	if pending.is_empty():
		_seen_events = game.events.size()
		return [spot, wait]
	var calls := pending.duplicate()
	pending.clear()
	var each_side: Array[int] = [0, 0]
	var before: Array[int] = [skaters(0), skaters(1)]
	var was_empty := box.is_empty()
	var given: Array[Sentence] = []
	for call: Call in calls:
		var sentence := Sentence.new()
		sentence.man = call.serves if call.serves else call.man
		sentence.side = call.man.side
		sentence.minutes = call.minutes
		sentence.left = call.minutes * 60.0
		sentence.foul = call.foul
		sentence.is_major = call.minutes == 5
		sentence.seat = _free_seat(sentence.side)
		box.append(sentence)
		given.append(sentence)
		each_side[sentence.side] += 1
		game.stats["pim"][sentence.side] += call.minutes
		var more := {"foul": call.foul, "minutes": call.minutes, "on": call.victim.player.id if call.victim else 0}
		if call.foul == BENCH_MINOR:
			more["bench"] = true
		else:
			_tally(call.man, "pim", call.minutes)
		game._note("penalty", sentence.side, sentence.man, more)
		called.append({"man": sentence.man, "foul": call.foul, "minutes": call.minutes, "spot": call.spot, "side": sentence.side})
		if not sentence.man in game.men:
			# He had changed in the meantime: back over the boards, and across to the box.
			_place(game, sentence.man, Vector2(Benches.half(sentence.side) * 4.0, -Benches.HALF_WIDTH), 1.0)
			sentence.man.leaving = true
			game.men.append(sentence.man)
	# As many against each: with everybody on the ice it is four on four, and otherwise nobody is short for them.
	var even := mini(each_side[0], each_side[1])
	if even > 0 and (not was_empty or each_side[0] != each_side[1] or given.any(func(one: Sentence) -> bool: return one.is_major)):
		for side in 2:
			var left := even
			for sentence in given:
				if sentence.side == side and left > 0:
					sentence.counts = false
					left -= 1
	for side in 2:
		if skaters(side) - skaters(1 - side) > before[side] - before[1 - side]:
			if has_power(side):
				game.stats["pp"][side] += 1
			if before[0] == before[1]:
				# A new one: the best units first.
				_turn = [0, 0]
	_seen_events = game.events.size()
	# In the end of whoever has it worse. Not after a goal or at the start of a period.
	if each_side[0] != each_side[1] and spot != Vector2.ZERO:
		var worse := 0 if each_side[0] > each_side[1] else 1
		spot = Vector2(signf(game.net_of(worse).x) * MatchDirector.END_DOT.x, (signf(spot.y) if absf(spot.y) > 0.1 else 1.0) * MatchDirector.END_DOT.y)
		var law: Variant = game.get("law")
		if law:
			law.forget_icing()
	return [spot, maxf(wait, STOPPAGE)]


func _free_seat(side: int) -> int:
	var seat := 0
	while box.any(func(other: Sentence) -> bool: return other.side == side and other.seat == seat):
		seat += 1
	return seat


## How long a side has been out there, leaving out the one who has been out longest: he may have stayed on with the puck.
func _shift(game: LiveGame, side: int) -> float:
	var longest := 0.0
	var most := 0.0
	for man in game.sides[side].on:
		if man.role != "G":
			if man.shift > most:
				longest = most
				most = man.shift
			else:
				longest = maxf(longest, man.shift)
	return longest


## A goal by this side, before the faceoff is set: it wipes out the minor that is waiting, or ends the one that is running.
func scored(game: LiveGame, side: int, by: LiveGame.Man) -> void:
	var how := strength_of_goal(side)
	if how != "EV":
		game.stats["ppg" if how == "PP" else "shg"][side] += 1
		if by and by.side == side:
			_tally(by, "ppg" if how == "PP" else "shg", 1)
	for i in pending.size():
		if pending[i].man.side != side and pending[i].minutes < 5:
			if pending[i].minutes == 4:
				pending[i].minutes = 2
			else:
				pending.remove_at(i)
			break
	if how != "PP":
		return
	for each in _running(1 - side):
		if each.is_major:
			continue
		if each.left > 120.0:
			# The first half of a double minor.
			each.left = 120.0
		else:
			_let_out(game, each, false)
		return


# --- Who is on the ice ---

## Who goes on for a side, without the goalie, or nothing when it is an ordinary shift.
func picks(game: LiveGame, index: int) -> Array[LiveGame.Man]:
	var side := game.sides[index]
	var chosen: Array[LiveGame.Man] = []
	var mine := skaters(index)
	var theirs := skaters(1 - index)
	_posts[index] = {}
	# Nobody goes off with the puck on his stick.
	var keeps: LiveGame.Man = game.owner if game.phase == LiveGame.Phase.PLAY and game.owner and game.owner in side.on and game.owner.role != "G" and not is_barred(game.owner) else null
	if goalie_off[index]:
		# Whoever is out there, and one more.
		for man in side.on:
			if not man.role in ["G", "X"]:
				chosen.append(man)
		var extra := _best(side, chosen, false, func(man: LiveGame.Man) -> float: return man.shooting + man.passing + man.hands - man.shift * 0.5)
		if extra:
			extra.role = "X"
			chosen.append(extra)
		_is_special[index] = true
		return chosen
	if mine == full and theirs == full and (box.is_empty() or full < 5):
		# An ordinary shift. They go back to their own places.
		_is_special[index] = false
		for unit: Array in side.lines + side.pairs:
			for man: LiveGame.Man in unit:
				man.role = _base[man.player.id]
		if keeps:
			# With the one who has the puck, whoever's turn it is.
			for i in side.lines.size():
				if keeps in side.lines[i]:
					side.line = i
			for i in side.pairs.size():
				if keeps in side.pairs[i]:
					side.pair = i
			game.coach.hold(index, keeps)
		return chosen
	var unit: Array = []
	if mine > theirs:
		unit = (_power[index][_turn[index] % 2] as Array).duplicate()
		if mine == 4 and unit.size() == 5:
			unit.remove_at(3)
	elif mine < theirs:
		unit = (_kill[index][_turn[index] % 2] as Array).duplicate()
		if mine == 3 and unit.size() == 4:
			unit.remove_at(1)
	else:
		unit = game.coach.five(index).slice(0, 3)
		if mine < 5 and unit.size() == 3:
			unit.remove_at(1 if unit[0].shooting < unit[2].shooting else 2)
		unit += game.coach.five(index).slice(-2)
		if mine == 3:
			unit.remove_at(unit.size() - 1)
	_is_special[index] = mine < 5 or theirs < 5
	var defenders := 0
	for man: LiveGame.Man in unit:
		if not is_out(man) and not man in chosen and chosen.size() < mine:
			chosen.append(man)
			defenders += 1 if _is_back(man) else 0
	var wants := 1 if mine > theirs or (mine == 3 and theirs == 3) else 2
	while chosen.size() < mine:
		# Somebody of that unit is in the box.
		var back := defenders < wants
		var more := _best(side, chosen, back, func(man: LiveGame.Man) -> float: return (man.guard if mine < theirs else man.shooting + man.passing * 0.5) - man.shift)
		if more == null:
			more = _best(side, chosen, not back, func(man: LiveGame.Man) -> float: return man.guard)
		if more == null:
			break
		chosen.append(more)
		defenders += 1 if back else 0
	if keeps and not keeps in chosen and not chosen.is_empty():
		var swapped := chosen.size() - 1
		for i in chosen.size():
			if _is_back(chosen[i]) == _is_back(keeps):
				swapped = i
		chosen[swapped] = keeps
	_give_roles(chosen)
	return chosen


func _is_back(man: LiveGame.Man) -> bool:
	return _base.get(man.player.id, "") in ["LD", "RD"]


func _best(side: LiveGame.Squad, taken: Array[LiveGame.Man], back: bool, worth: Callable) -> LiveGame.Man:
	var best: LiveGame.Man
	var most := -INF
	for unit: Array in (side.pairs if back else side.lines):
		for man: LiveGame.Man in unit:
			if man in taken or is_out(man):
				continue
			var value: float = worth.call(man)
			if value > most:
				most = value
				best = man
	return best


## Everybody gets a place of his own, near the one he is used to. Somebody always takes the faceoffs.
func _give_roles(chosen: Array[LiveGame.Man]) -> void:
	if chosen.is_empty():
		return
	var free: Array[String] = ["C", "LW", "RW", "LD", "RD"]
	if chosen.size() == 4:
		free = ["C", "LW", "LD", "RD"]
	elif chosen.size() == 3:
		free = ["C", "LD", "RD"]
	var left := chosen.duplicate()
	left.sort_custom(func(a: LiveGame.Man, b: LiveGame.Man) -> bool: return a.player.rating("faceoffs") - (100.0 if _is_back(a) else 0.0) > b.player.rating("faceoffs") - (100.0 if _is_back(b) else 0.0))
	left[0].role = "C"
	left.remove_at(0)
	free.erase("C")
	for man: LiveGame.Man in left.duplicate():
		if _base.get(man.player.id, "") in free:
			man.role = _base[man.player.id]
			free.erase(man.role)
			left.erase(man)
	for man: LiveGame.Man in left:
		var wanted: Array[String] = ["LW", "RW", "LD", "RD"]
		if _is_back(man):
			wanted = ["LD", "RD", "LW", "RW"]
		for role in wanted:
			if role in free:
				man.role = role
				free.erase(role)
				break


## Whether this side's changes are its special units' own. If so it makes them here.
func changes(game: LiveGame, index: int) -> bool:
	if goalie_off[index]:
		return true
	if not _is_special[index]:
		return false
	if not pending.is_empty() or game._passer != null or not game._shot.is_empty() or (game.owner and game.owner.doing != ""):
		return true
	if game.clock - _joined_at[index] < JOINS_FOR:
		return true
	var side := game.sides[index]
	var full_again := skaters(0) == full and skaters(1) == full
	if _shift(game, index) < (8.0 if full_again else (POWER_SHIFT if has_power(index) else KILL_SHIFT) * IceTime.special_length(side.team, "power" if has_power(index) else "kill", _turn[index] % 2)):
		return true
	if game.sticks.plays_on(game, side.on, LiveGame.SHIFT):
		return true
	var ahead := game.puck_at().x * game.dir(index)
	var ours := game.owner != null and game.owner.side == index
	if ours and full < 5:
		# Three on three: the unit that comes on is not built round the man with the puck, so they wait until he has got rid of it.
		return true
	# With the puck far down the ice, or on their own stick and nobody near.
	var safe := ahead > 0.0 and (ours or ahead > LiveGame.BLUE)
	if has_power(index):
		safe = ours and absf(ahead) < LiveGame.BLUE
	if not safe or (ours and game._room(game.owner) < 2.5) or (game.owner == null and game.puck_speed().x * game.dir(index) < -2.0):
		return true
	_turn[index] += 1
	if not has_power(index) and not is_killing(index):
		if game.coach.by_man(index):
			game.coach.turn(index, true)
		else:
			side.line = game.coach.next_line(index)
			side.pair = game.coach.next_pair(index)
	game._change_over(side)
	return true


## Where he goes when he isn't going to the bench: to the box. Infinite for everybody else.
func way_off(man: LiveGame.Man) -> Vector2:
	return Benches.box_gate(man.side) if not box.is_empty() and is_barred(man) else Vector2.INF


## How fast he skates while he isn't playing.
func pace(man: LiveGame.Man, usual: float) -> float:
	if man.role == "G":
		return GOALIE_PACE
	return minf(usual, TO_BOX) if not box.is_empty() and is_barred(man) else usual


# --- The power play and the kill ---

## The wall each side's overload is on. It moves over when the puck has been this far across, in metres, on a stick of
## theirs for this long: not each time a pass crosses the middle.
var _wall := [1.0, 1.0]
const SWITCHES := 5.0
const SWITCHES_AFTER := 1.5
var _across_since := [-1.0, -1.0]
## Everybody keeps the place he has. They are only dealt again when that saves this many metres of skating between them
## all, weighed no more often than this, in seconds. The man with the puck counts twice: the shape forms around him.
const DEAL_SAVES := 7.0
const DEALS_EVERY := 1.0
var _weighed_at := [-9.0, -9.0]
## When the puck was last outside their end, and when the places were last dealt from nothing: coming in again, everybody
## takes the place nearest to where he comes in, not the one he had last time.
var _outside_at := [0.0, 0.0]
var _out_since := [0.0, 0.0]
var _dealt_at := [-9.0, -9.0]
## A defender in the slot or at the net is this many metres worse than it looks, and a forward at the point this many:
## the point is a defender's, wherever he is when the others come in.
const OUT_OF_PLACE := 8.0
const POINT_IS_HIS := 20.0
## From this near he skates straight to his place and stops on it. From further off he comes round in a curve.
const ARRIVES_FROM := 6.0
## How far he steps out of his place to give the puck a way to him, and how much he drifts about, in metres.
const STEPS_OUT := 1.3
const DRIFTS := 0.4
var _stepped := {}


func _spots(game: LiveGame, side: int) -> Array:
	var spots: Array = (Systems.POWER_SPOTS[_shape[side]] as Array).duplicate()
	var across := game.puck_at().y
	if absf(across) > SWITCHES and signf(across) != _wall[side] and game.owner and game.owner.side == side:
		if _across_since[side] < 0.0:
			_across_since[side] = game.clock
		elif game.clock - _across_since[side] >= SWITCHES_AFTER:
			_wall[side] = signf(across)
			_across_since[side] = -1.0
			# The places are on the other side now: whoever is nearest to each takes it.
			_weighed_at[side] = -9.0
	elif game.owner == null or game.owner.side != side or absf(across) < SWITCHES - 1.5:
		_across_since[side] = -1.0
	if _shape[side] == "overload" and _wall[side] < 0.0:
		for i in spots.size():
			spots[i] = spots[i] * Vector2(1.0, -1.0)
	var men := 0
	for man in game.sides[side].on:
		men += 0 if man.role == "G" else 1
	if men == 4:
		spots.remove_at(3)
	elif men > 5:
		spots.append(Vector2(24.0, -3.0))
	return spots


## Deals the places out so that there is as little skating to them as can be: a defender at the top, the forwards below
## him. With `anew` everybody gets one. Otherwise they keep what they have unless another deal is a good deal shorter.
func _deal(game: LiveGame, side: int, spots: Array, anew: bool) -> void:
	var posts := _posts[side]
	var way := Vector2(game.dir(side), 1.0)
	var men: Array[LiveGame.Man] = []
	for one in game.sides[side].on:
		if one.role != "G":
			men.append(one)
	if men.is_empty() or spots.is_empty():
		return
	var has_back := men.any(func(one: LiveGame.Man) -> bool: return _is_back(one))
	var costs: Array = []
	for one in men:
		var row: Array[float] = []
		var soon := one.pos + one.vel * 0.4
		for i in spots.size():
			var cost := soon.distance_to(spots[i] * way) * (2.0 if one == game.owner else 1.0)
			if has_back and _is_back(one) and i >= 3:
				cost += OUT_OF_PLACE
			elif has_back and not _is_back(one) and i == 0:
				cost += POINT_IS_HIS
			row.append(cost)
		costs.append(row)
	var now := 0.0
	var taken := {}
	for i in men.size():
		var mine := int(posts.get(men[i].player.id, -1))
		if mine < 0 or mine >= spots.size() or taken.has(mine):
			anew = true
			break
		taken[mine] = true
		now += float(costs[i][mine])
	var found := {"cost": INF, "deal": []}
	_try_deals(costs, [], 0.0, found)
	if not anew and float(found["cost"]) + DEAL_SAVES >= now:
		return
	posts.clear()
	var deal: Array = found["deal"]
	for i in men.size():
		posts[men[i].player.id] = int(deal[i]) if i < deal.size() else spots.size() - 1


## Every way of giving the next man a place nobody has yet. More men than places: the last ones share the last place.
func _try_deals(costs: Array, deal: Array, so_far: float, found: Dictionary) -> void:
	if so_far >= float(found["cost"]):
		return
	var places: int = (costs[0] as Array).size()
	if deal.size() == costs.size() or deal.size() == places:
		found["cost"] = so_far
		found["deal"] = deal.duplicate()
		return
	for i in places:
		if not i in deal:
			deal.append(i)
			_try_deals(costs, deal, so_far + float(costs[deal.size() - 1][i]), found)
			deal.pop_back()


## Everybody's place in the shape.
func _post_of(game: LiveGame, man: LiveGame.Man) -> Vector2:
	var side := man.side
	var posts := _posts[side]
	var anew: bool = not posts.has(man.player.id) or _dealt_at[side] < _outside_at[side]
	if anew and absf(game.puck_at().y) > 1.0:
		# They set up on the side the puck has come in on.
		_wall[side] = signf(game.puck_at().y)
		_across_since[side] = -1.0
	var spots := _spots(game, side)
	if anew:
		_deal(game, side, spots, true)
		_weighed_at[side] = game.clock
		_dealt_at[side] = game.clock
	elif game.clock - _weighed_at[side] >= DEALS_EVERY and game.owner and game.owner.side == side and game.owner.doing == "":
		# The puck has gone somewhere else with whoever has it: the others close up around him.
		_deal(game, side, spots, false)
		_weighed_at[side] = game.clock
	return spots[clampi(int(posts.get(man.player.id, 0)), 0, spots.size() - 1)] * Vector2(game.dir(side), 1.0)


## Where he stands about his place: a step to the side when a killer is in the line from the puck to him. How well he
## finds that step is how well he supports the play.
func _opens(game: LiveGame, man: LiveGame.Man, post: Vector2) -> Vector2:
	var at := game.puck_at()
	var id := float(man.player.id % 97)
	var drift := Vector2(sin(game.clock * 0.7 + id), cos(game.clock * 0.55 + id * 1.7)) * DRIFTS
	var line := post - at
	var was := float(_stepped.get(man.player.id, 0.0))
	if line.length() < 3.0 or game._rng.randf() < clampf(0.25 - 0.25 * man.places, 0.0, 0.6):
		# He doesn't look for it this time.
		return post + line.normalized().orthogonal() * was + drift
	var across := line.normalized().orthogonal()
	var best := 0.0
	var most := -1.0
	for step: float in [0.0, -STEPS_OUT, STEPS_OUT]:
		var there := MatchDirector.inside_rink(post + across * step, 0.9)
		# He would rather stay where he is, and in his place before beside it.
		var open := game._lane(at, there, man.side) + (0.1 if step == was else 0.0) + (0.05 if step == 0.0 else 0.0)
		if open > most:
			most = open
			best = step
	_stepped[man.player.id] = best
	return post + across * best + drift


## To a place and stopping on it, without skating a circle round it. Far off and already going that way he comes round in
## a curve. Otherwise he turns and goes straight there.
func _settle(game: LiveGame, man: LiveGame.Man, spot: Vector2, pace: float) -> void:
	spot = MatchDirector.inside_rink(spot, 0.9)
	var offset := Skating.round_net(man.pos, spot, 1.5) - man.pos
	var gap := offset.length()
	if gap > ARRIVES_FROM and man.vel.length() > 3.0 and absf(man.vel.angle_to(offset)) < 0.7:
		game._go(man, spot, pace)
	elif gap > 0.1:
		man.want = offset / gap * minf(minf(pace, man.top()), minf(gap * 1.8, sqrt(9.0 * gap)))
	else:
		man.want = Vector2.ZERO


## Whether this side sets up in a shape when it has the puck in their end.
func _sets_up(side: int) -> bool:
	return goalie_off[side] or (not box.is_empty() and has_power(side))


## Tells somebody without the puck where to go, if that is any different from five on five. Returns whether it did.
func directs(game: LiveGame, man: LiveGame.Man, attacking: bool, is_presser: bool, is_helper: bool) -> bool:
	if box.is_empty() and not goalie_off[man.side]:
		return false
	var way := game.dir(man.side)
	var at := game.puck_at()
	if attacking:
		if _sets_up(man.side) and game._zone * way > 0.0:
			# He keeps his place, and moves about it to where the puck can get to him.
			var post := _post_of(game, man)
			_settle(game, man, _opens(game, man, post), man.top() * (0.95 if man.pos.distance_to(post) > ARRIVES_FROM else 0.85))
			man.look = at - man.pos
			return true
		if man.role == "X" and goalie_off[man.side]:
			# Over the boards for the goalie: up the ice beside the puck, and not over the line before it.
			game._go(man, Vector2(minf(at.x * way + 4.0, LiveGame.BLUE - 2.5) * way, clampf(-at.y * 0.6, -8.0, 8.0)), man.top() * 0.95)
			man.look = at - man.pos
			return true
		return false
	if game.owner == null and _sets_up(man.side) and game._zone * way > 0.0:
		# A loose puck in their end: with a man more, two go for it and the others stay where it can come to them.
		var nearer := 0
		for mate in game.sides[man.side].on:
			if mate != man and mate.role != "G" and mate.down <= 0.0 and mate.pos.distance_to(at) < man.pos.distance_to(at):
				nearer += 1
		if nearer < 2 and man.pos.distance_to(at) < HUNTS_WITHIN and not _is_back(man):
			game._go(man, at + game.puck_speed() * 0.3, man.top() * 0.95)
		else:
			_settle(game, man, _post_of(game, man), man.top() * 0.95)
		man.look = at - man.pos
		return true
	if not is_killing(man.side) or at.x * way > -LiveGame.BLUE - 0.5:
		return false
	# In their own end they keep a shape between the puck and the net, and lean towards it together.
	var men: Array[LiveGame.Man] = []
	for mate in game.sides[man.side].on:
		if mate.role != "G":
			men.append(mate)
	var spots: Array = Systems.KILL_SPOTS[_box_shape[man.side]] if men.size() > 3 else Systems.TRIANGLE
	men.sort_custom(func(a: LiveGame.Man, b: LiveGame.Man) -> bool: return _rank(a) < _rank(b))
	var spot: Vector2 = spots[mini(men.find(man), spots.size() - 1)] * Vector2(way, 1.0) + Vector2(0, clampf(at.y * 0.2, -1.7, 1.7))
	var reach := KILL_REACH + (1.6 if _box_shape[man.side] == "pressure" else 0.0) + 0.6 * man.defends
	if is_presser and spot.distance_to(at) < reach or (is_helper and (game.owner == null or game.owner.side == man.side) and man.pos.distance_to(at) < HELPS_WITHIN):
		return false
	spot = spot.lerp(at, 0.18 if spot.distance_to(at) < 9.0 else 0.0) + game._misplaced(man) * 0.6
	man.want = ((MatchDirector.inside_rink(spot, 0.6) - man.pos) * 2.2).limit_length(man.top() * 0.9)
	man.look = at - man.pos
	return true


## Forwards first: the order of the places in a kill's shape.
func _rank(man: LiveGame.Man) -> int:
	return ["C", "LW", "RW", "X", "LD", "RD"].find(man.role)


## A power play man with the puck and nobody on him keeps his place, and lets it do the work. Infinite otherwise.
func holds_post(game: LiveGame, man: LiveGame.Man, room: float) -> Vector2:
	var way := game.dir(man.side)
	if not _sets_up(man.side) or game._zone * way <= 0.0 or man.pos.x * way < LiveGame.BLUE + 1.5 or room < 1.7:
		return Vector2.INF
	var spot := _post_of(game, man)
	if room > 3.0 and game._shot_lane(man.pos, man.side) > 0.6:
		# A step towards the net when it is open, to pull somebody out of the box.
		spot = spot.lerp(game.net_of(1 - man.side), 0.22)
	return spot


## Working it round. How long a man with time looks before he moves it on, in seconds; what is a look at the net worth
## taking, as the chance of a goal; how long he keeps it when nothing is on; and how often he lets it go anyway.
const LOOKS_FOR := 0.8
const GOOD_LOOK := 0.06
const KEEPS_FOR := 2.6
const SHOOTS_ANYWAY := 0.2
## Within this of his place a man is in it, and with this many in theirs the unit has formed up.
const IN_PLACE := 4.0
const FORMED_WITH := 3
## Who gave it to the man who has it now.
var _fed_by: Array = [null, null]


## A power play man at his place with the puck and time: he doesn't throw it into shin pads. He moves it to the next man
## until somebody has a look at the net, and the better he decides the sooner he sees who that is. Returns whether he
## has made up his mind, so that the usual shot or pass isn't thought about as well.
func moves_it(game: LiveGame, man: LiveGame.Man, room: float) -> bool:
	if box.is_empty() and not goalie_off[man.side]:
		return false
	var way := game.dir(man.side)
	if not _sets_up(man.side) or game._zone * way <= 0.0 or man.pos.x * way < LiveGame.BLUE + 1.0 or room < 1.7:
		return false
	var at := game.puck_at()
	var lane := game._shot_lane(at, man.side)
	var mine := game.chance_from(at, man.side) * lane
	if mine > GOOD_LOOK and game.puck_at().distance_to(man.stick) < 0.6 and game._rng.randf() < clampf(0.7 + 0.25 * man.decides, 0.35, 0.95):
		# That is what they were working for. He doesn't wait for the box to get back in front of him.
		game._set_to(man, "shoot", null, 0.35)
		return true
	if mine > GOOD_LOOK or game._rng.randf() < SHOOTS_ANYWAY * lane:
		# That is a shot, or he thinks it is.
		return false
	var held := game.clock - man.got_at
	# Just in: he lets the others get to their places before he tries anything that isn't a real look at the net.
	var in_place := 0
	for mate in game.sides[man.side].on:
		if mate != man and mate.role != "G" and mate.pos.distance_to(_post_of(game, mate)) < IN_PLACE:
			in_place += 1
	var formed := in_place >= FORMED_WITH
	var best: LiveGame.Man
	var best_look := 0.0
	var most := 0.0
	for mate in game.sides[man.side].on:
		if mate == man or mate.role == "G" or mate.down > 0.0:
			continue
		var to := mate.pos + mate.vel * 0.3
		if to.x * way < LiveGame.BLUE + 0.8:
			continue
		var open := game._lane(at, to, man.side)
		var tight := INF
		for other in game.sides[1 - man.side].on:
			if other.role != "G":
				tight = minf(tight, other.pos.distance_to(to))
		if open < 0.5 or tight < 1.4:
			continue
		var look := game.chance_from(to, man.side) * game._shot_lane(to, man.side)
		# Straight back to where it came from only when that is the play.
		var worth := open * (0.03 + look) * (0.5 if mate == _fed_by[man.side] and look < GOOD_LOOK else 1.0)
		worth *= exp(game._rng.randfn(0.0, 0.35 * exp(-0.6 * man.decides)))
		if worth > most:
			most = worth
			best = mate
			best_look = look
	if best and (best_look > maxf(mine, GOOD_LOOK) or (formed and held > clampf(LOOKS_FOR - 0.3 * man.decides, 0.3, 1.5))):
		game._set_to(man, "pass", best, 0.21)
		return true
	# Nothing yet: he keeps it and keeps looking, but not for ever.
	return held < (KEEPS_FOR if formed else KEEPS_FOR + 1.5)


## Short of a man and somebody coming: he doesn't look for a pass, he gets it out.
func clears(game: LiveGame, man: LiveGame.Man, room: float) -> bool:
	if box.is_empty() or not is_killing(man.side):
		return false
	var ahead := man.pos.x * game.dir(man.side)
	return ahead < 0.0 and (room < CLEARS_IN + (1.5 if ahead < -LiveGame.BLUE else 0.0) or game.clock - man.got_at > 1.6)


## How much harder than usual he sends it down the ice.
func clears_with(man: LiveGame.Man) -> float:
	return CLEARS_WITH if not box.is_empty() and is_killing(man.side) else 0.0
