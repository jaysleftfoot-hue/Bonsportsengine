class_name Shifts
extends RefCounted
## Line changes. At a whistle a whole unit changes at once. While the puck is in play they go one or two at a time: the tired
## first, then those near the bench, never the one with the puck and never with their own net under attack.
##
## How long a shift is comes from three things: the players' stamina, the plan (an aggressive forecheck or an energy line burns
## more) and the coach, whose tactics and motivation decide how well he picks his moment. A change that goes wrong can leave
## one man too many on the ice.
##
## Shifts have their own luck, so that nothing here depends on whether a game is watched.

## Seconds on the ice that would use up the legs of a usual player, and seconds on the bench that would fill them again.
const WORK := 210.0
const REST := 330.0
## Rating points everyone on the ice would lose with empty legs.
const HEAVY := 14.0
## Seconds on the ice after which legs start to go, and rating points lost for each second after that. This is what makes a
## shift that is too long expensive, and with it a coach who leaves his men out there.
const HOLD := 22.0
const LATE := 0.15
const LATEST := 7.0
## Seconds a usual shift lasts before the coach wants the next unit, and how much luck there is in it.
const FORWARDS := 45.5
const DEFENDERS := 48.0
const SWING := 16.0
## How much of a coach's skill is tactics. The rest is motivation.
const TACTICS := 0.7
## How much shorter his shifts are for each point of timing, how much less luck there is in them, and how much sooner he
## uses a whistle for fresh legs, in seconds.
const SHORTER := 0.1
const STEADIER := 0.45
const SOONER := 5.0
## How much more he gets the line he wants at a whistle, see Lines.pulls().
const MATCHES := 0.6
## The chance that a usual coach changes with the others coming, and how much less each point of timing makes it.
const RISKY := 0.30
const CAREFUL := 0.20
## Seconds between two men: at least, and how much more with bad luck.
const GAP := [1.5, 1.5]
## Rating points a team is short of while it changes with the others coming at it.
const CAUGHT := 6.0
## What all of this costs a usual team when it defends, given back so that as many goals are scored as before.
const USUAL_COST := 2.3
## Seconds after a play before anyone turns for the bench.
const SETTLE := 0.3
## The chance that one man's change ends with too many on the ice. This makes about one call in five or six games, as in the NHL.
const TOO_MANY := 0.00033
const TOO_MANY_FOUL := "too many men on the ice"
## Other fouls are this much rarer to make room, so that teams get as many power plays as before.
const ROOM := 0.95


## The change a team is making.
class Change:
	## How well the coach times things, about -1.3 to 1.3 with 0 for the usual.
	var timing := 0.0
	## Who still has to go off, the most eager first, and who comes on for each of them. Empty when nobody is changing.
	var off: Array[GameSim.Skater] = []
	var on: Array[GameSim.Skater] = []
	## When the next man can go, and whether anyone can now.
	var after := 0.0
	var is_open := false
	## The others are coming while they change.
	var is_risky := false
	var caught := 0.0
	## When the next line or pair should go.
	var due := 0.0
	## What the men on the ice come to with fresh legs: move, create, guard, press. `plain` leaves out what lines get for
	## being together.
	var plain := Vector4.ZERO
	var fresh := Vector4.ZERO
	## Their average energy at time 0 and how much of it each second costs.
	var energy := 1.0
	var drain := 0.0
	## When they came on, on average, and how long their legs hold.
	var since := 0.0
	var lasts := 1.0
	## The line they are changing from, or -1.
	var old_line := -1
	## What the plan and the job of the line and pair cost, for forwards and for defenders.
	var tires := Vector2.ONE
	var is_even := true
	## The stat for time on the ice right now.
	var stat := ""
	## When their legs were last looked at.
	var seen := 0.0

	func stop() -> void:
		old_line = -1
		off.clear()
		on.clear()


## How often it was called, for measuring.
var called := 0
## How many men each team changed with the others coming, for measuring.
var risked := [0, 0]

var _luck := RandomNumberGenerator.new()
## Nothing to do for either team until then.
var _quiet_until := 0.0


func start(rng: RandomNumberGenerator) -> void:
	_luck.seed = hash([rng.seed, rng.state])


## What a coach adds to his team's changes.
static func timing(coach: Coach, learned := 0.0) -> float:
	if coach == null:
		return 0.0
	return clampf((coach.rating("tactics") * TACTICS + coach.rating("motivation") * (1.0 - TACTICS) - Coach.AVERAGE) / 16.0 + learned, -1.3, 1.6)


static func prepare(skater: GameSim.Skater) -> void:
	var stamina := Stamina.of(skater.player)
	skater.legs = Vector3(Stamina.tires(stamina) * (1.0 + StyleEffects.TIRING * skater.habits[StyleEffects.CHASE]) / WORK, Stamina.recovers(stamina), Stamina.lasts(stamina))
	skater.sum = Vector4(skater.move, skater.create, skater.guard, skater.press)


## Looks up what only depends on the line, the pair and the plan.
static func get_ready(side: GameSim.Bench) -> void:
	var change := side.change
	change.is_even = side.mode.ends_with("even")
	change.stat = "pptoi" if side.mode.ends_with("power") else ("shtoi" if side.mode.ends_with("kill") else "")
	change.tires = Vector2.ONE * side.book.tire
	if change.is_even:
		change.tires *= Vector2(side.line_units[side.line].tire, side.pair_units[side.pair].tire)


# --- Legs ---

## Notes what the men on the ice add up to, after someone came or went.
static func settle(side: GameSim.Bench, now: float) -> void:
	var change := side.change
	change.plain = Vector4(side.move, side.create, side.guard, side.press)
	change.energy = 0.0
	change.drain = 0.0
	change.since = 0.0
	change.lasts = 0.0
	for skater in side.ice:
		change.since += skater.on_since
		change.lasts += skater.legs.z
		change.energy += skater.energy + skater.drain * skater.on_since
		change.drain += skater.drain
	change.energy /= side.ice.size()
	change.drain /= side.ice.size()
	change.since /= side.ice.size()
	change.lasts /= side.ice.size()
	_refresh(side, now)


static func _refresh(side: GameSim.Bench, now: float) -> void:
	var change := side.change
	change.fresh = change.plain
	if change.is_even:
		side.move = change.plain.x
		side.create = change.plain.y
		side.guard = change.plain.z
		side.press = change.plain.w
		if side.by_man:
			OwnShifts.add_bonus(side)
		else:
			Lines.add_bonus(side)
		if not side.by_man and not change.off.is_empty():
			_add_parts(side)
		change.fresh = Vector4(side.move, side.create, side.guard, side.press)
	tire(side, now)


## Linemates who are still out there, or already, go on helping each other while the others change.
static func _add_parts(side: GameSim.Bench) -> void:
	for unit: Lines.Unit in [side.line_units[side.line], side.line_units[side.change.old_line] if side.change.old_line >= 0 else null]:
		if unit == null:
			continue
		var out := 0
		for skater: GameSim.Skater in unit.skaters:
			out += 1 if skater.is_on else 0
		if out < 2 or out == unit.skaters.size():
			continue
		var share := float(out) / side.ice.size()
		side.move += unit.bonus[0] * share
		side.create += unit.bonus[1] * share
		side.guard += unit.bonus[2] * share
		side.press += unit.bonus[3] * share


## Legs get heavier with every second of a shift, and quickly once it's too long.
static func tire(side: GameSim.Bench, now: float) -> void:
	var change := side.change
	change.seen = now
	var heavy := (1.0 - maxf(change.energy - change.drain * now, 0.0)) * HEAVY + clampf((now - change.since - HOLD * change.lasts) * LATE, 0.0, LATEST)
	side.move = change.fresh.x - heavy
	side.create = change.fresh.y - heavy
	side.guard = change.fresh.z - heavy - change.caught + USUAL_COST
	side.press = change.fresh.w - heavy - change.caught + USUAL_COST


# --- When to change ---

## Starts the clock for whoever just came on. A change that is still going on counts when it is done.
func clock(sim: GameSim, side: GameSim.Bench, forwards: bool, defenders: bool) -> void:
	_quiet_until = 0.0
	if side.ice.is_empty() or not side.change.off.is_empty():
		return
	var since := Vector2.ZERO
	var count := Vector2.ZERO
	var lasts := Vector2.ZERO
	for skater in side.ice:
		var group := 1 if skater.is_defender else 0
		since[group] += skater.on_since
		lasts[group] += skater.legs.z
		count[group] += 1.0
	side.forwards_since = since.x / count.x if count.x > 0.0 else sim._now
	side.defenders_since = since.y / count.y if count.y > 0.0 else sim._now
	if forwards:
		side.forward_shift = _length(side, FORWARDS, lasts.x / maxf(count.x, 1.0), false)
	if forwards or defenders:
		side.defender_shift = _length(side, DEFENDERS, lasts.y / count.y if count.y > 0.0 else 1.0, true)
	if side.by_man and side.change.is_even:
		# The first one whose own shift is up.
		var first := INF
		for skater in side.ice:
			first = minf(first, skater.on_since + OwnShifts.length(side, skater))
		side.forward_shift = first - side.forwards_since
		side.defender_shift = first - side.defenders_since
	side.change.due = minf(side.forwards_since + side.forward_shift, side.defenders_since + side.defender_shift)


func _length(side: GameSim.Bench, usual: float, lasts: float, defenders: bool) -> float:
	var skill := side.change.timing
	var custom := 1.0
	if IceTime.is_set(side.team):
		if side.change.is_even:
			custom = IceTime.length(side.team, defenders, side.pair if defenders else side.line)
		elif side.mode.ends_with("power") or side.mode.ends_with("kill"):
			custom = IceTime.special_length(side.team, "power" if side.mode.ends_with("power") else "kill", side.special)
	return usual * custom * lasts * pow(side.change.tires.y if defenders else side.change.tires.x, -0.9) * (1.0 - SHORTER * skill) + SWING * (1.0 - STEADIER * skill) * (_luck.randf() - 0.5)


## Everyone may change while play is stopped. Whoever was in the middle of it finishes.
func at_whistle(sim: GameSim, side: GameSim.Bench, i: int) -> void:
	var change := side.change
	var was_changing := not change.off.is_empty()
	change.stop()
	change.caught = 0.0
	if side.ice.is_empty():
		sim._change(side, i, true, true, true)
		return
	var forwards := sim._now - side.forwards_since > 22.0 - SOONER * change.timing and not was_changing
	var defenders := sim._now - side.defenders_since > 26.0 - SOONER * change.timing and not was_changing
	if forwards or defenders:
		sim._change(side, i, forwards, defenders, true)
	elif was_changing:
		sim._set_units(side)
	else:
		tire(side, sim._now)


## A possession has just gone by, since `since`. Sends whoever could change in that time over the boards, and returns true
## when that ended in a penalty.
func on_the_fly(sim: GameSim, since: float) -> bool:
	if sim._now < _quiet_until:
		return false
	var anyone := false
	for i in 2:
		var side := sim._sides[i]
		var change := side.change
		# Whoever was caught changing chases the play until the puck comes out again.
		if change.caught > 0.0 and (sim._with == i or sim._zone != GameSim.ATTACK):
			change.caught = 0.0
			change.seen = 0.0
		change.is_open = false
		if sim._now > change.due or not change.off.is_empty():
			_look(sim, side, i, since)
			anyone = anyone or change.is_open
	while anyone:
		var first := -1
		var when := sim._now
		for i in 2:
			var change := sim._sides[i].change
			if change.is_open and not change.off.is_empty() and maxf(change.after, since + SETTLE) <= when:
				first = i
				when = maxf(change.after, since + SETTLE)
		if first == -1:
			break
		if _swap(sim, first, when):
			return true
	for side in sim._sides:
		if side.change.seen < sim._now - 6.0:
			if side.change.seen == -INF:
				_refresh(side, sim._now)
			else:
				tire(side, sim._now)
	_quiet_until = INF
	for side in sim._sides:
		var change := side.change
		_quiet_until = minf(_quiet_until, minf(change.due, change.seen + 6.0) if change.off.is_empty() and change.caught == 0.0 else 0.0)
	return false


## Decides whether anyone can go off now, and whether it's time for the next line or pair.
func _look(sim: GameSim, side: GameSim.Bench, i: int, since: float) -> void:
	var change := side.change
	var ours := sim._with == i
	if sim._zone == (GameSim.OWN if ours else GameSim.ATTACK):
		return
	var late := Vector2(sim._now - side.forwards_since - side.forward_shift, sim._now - side.defenders_since - side.defender_shift)
	var is_changing := not change.off.is_empty()
	if not is_changing and late.x <= 0.0 and late.y <= 0.0:
		return
	# A good coach waits until the others don't have the puck in open ice, unless his men can't go on.
	change.is_risky = not ours and sim._zone == GameSim.NEUTRAL
	if change.is_risky and _luck.randf() > RISKY - CAREFUL * change.timing + maxf(late.x, late.y) / 60.0:
		return
	change.is_open = true
	if is_changing:
		return
	change.after = since + _luck.randf()
	if side.mode != "5 even" or side.by_man:
		sim._change(side, i, late.x > 0.0, late.y > 0.0, false)
		return
	var line := side.line
	# The usual case, without looking up everything about the units again.
	sim.next_units(side, i, late.x > 0.0, late.y > 0.0, false)
	var next: Array[GameSim.Skater] = []
	for unit: Array in [side.lines[side.line], side.pairs[side.pair]]:
		for skater: GameSim.Skater in unit:
			if skater.hurt or skater.box_until > sim._now:
				sim._set_units(side)
				return
			next.append(skater)
	if next.size() != side.ice.size():
		sim._set_units(side)
		return
	get_ready(side)
	_pair_up(sim, side, side.ice, next)
	if side.line != line:
		change.old_line = line


# --- One man at a time ---

## `next` are the men the coach wants. The right number is out there at once, and the rest change when they can.
func plan(sim: GameSim, side: GameSim.Bench, next: Array[GameSim.Skater]) -> void:
	get_ready(side)
	var ice := side.ice
	var same := true
	for skater in side.ice:
		if skater.hurt or skater.box_until > sim._now:
			same = false
	if not same or ice.size() != next.size():
		ice = side.ice.filter(func(skater: GameSim.Skater) -> bool: return skater.available(sim._now))
	while ice.size() > next.size():
		var first: GameSim.Skater = null
		for skater in ice:
			if not skater in next and (first == null or _eagerness(sim, "", skater) > _eagerness(sim, "", first)):
				first = skater
		ice.erase(first if first else ice[-1])
		same = false
	if ice.size() < next.size():
		same = false
		# A man who just got out of the box is on the ice already.
		for skater in side.forwards + side.defenders:
			if ice.size() < next.size() and skater.box_until > sim._now - 10.0 and skater.available(sim._now) and not skater in ice:
				ice.append(skater)
		for skater in next:
			if ice.size() < next.size() and not skater in ice:
				ice.append(skater)
	_pair_up(sim, side, ice, next)
	if not same:
		sim._put_on(side, ice)


## Decides who comes on for whom, and in which order.
func _pair_up(sim: GameSim, side: GameSim.Bench, ice: Array[GameSim.Skater], next: Array[GameSim.Skater]) -> void:
	var change := side.change
	change.stop()
	var eager: Array[float] = []
	# The wing on the side of the benches.
	var near := "LW" if (side == sim._sides[0]) != _is_long(sim) else "RW"
	for skater in ice:
		if skater in next:
			continue
		var value := _eagerness(sim, near, skater)
		var place := eager.size()
		while place > 0 and eager[place - 1] < value:
			place -= 1
		eager.insert(place, value)
		change.off.insert(place, skater)
	if eager.is_empty():
		return
	var coming: Array[GameSim.Skater] = []
	for skater in next:
		if not skater in ice:
			coming.append(skater)
	for gone in change.off:
		var best := coming[0]
		for skater in coming:
			if skater.is_defender == gone.is_defender and (best.is_defender != gone.is_defender or skater.player.position == gone.player.position):
				best = skater
		coming.erase(best)
		change.on.append(best)


## How much someone should go off before the others: with tired legs, near the bench and far from the puck.
func _eagerness(sim: GameSim, near: String, skater: GameSim.Skater) -> float:
	var value := (sim._now - skater.on_since) * skater.drain - skater.energy
	if skater.player.position == near:
		value += 0.05
	if skater in sim._touches:
		value -= 0.06
	return value


## In the second period, and overtime, the bench is far from our own net.
static func _is_long(sim: GameSim) -> bool:
	return sim._period % 2 == 0


## Sends one man off and his replacement on, or two at once. Returns true when they were too many.
func _swap(sim: GameSim, i: int, when: float) -> bool:
	var side := sim._sides[i]
	var change := side.change
	# Whoever just had the puck stays, and defenders don't leave when the others could be on them before the change is done.
	var stay_back := sim._with != i and sim._zone == GameSim.NEUTRAL and not change.is_risky and _is_long(sim)
	var count := 2 if change.off.size() > 1 and _luck.randf() < 0.2 else 1
	var done := 0
	var turn := 0
	while turn < change.off.size() and done < count:
		var gone := change.off[turn]
		if (sim._with == i and gone in sim._touches) or (stay_back and gone.is_defender):
			turn += 1
			continue
		var joining := change.on[turn]
		if _is_too_many(sim, side, gone, when, count):
			if done > 0:
				# The first of the two got off in time.
				_note_change(sim, side, when)
			_call(sim, i, gone, joining, when)
			return true
		change.off.remove_at(turn)
		change.on.remove_at(turn)
		_trade(sim, side, gone, joining, when)
		done += 1
	if done == 0:
		change.is_open = false
		return false
	if change.is_risky:
		risked[i] += done
		change.caught += CAUGHT / side.ice.size() * done * (1.5 if _is_long(sim) else 1.0)
	if change.off.is_empty():
		clock(sim, side, true, true)
	change.seen = -INF
	_note_change(sim, side, when)
	change.after = when + (GAP[0] + GAP[1] * _luck.randf()) * (1.0 - 0.1 * change.timing)
	return false


func _note_change(sim: GameSim, side: GameSim.Bench, when: float) -> void:
	if sim._recording:
		var now := sim._now
		sim._now = when
		sim.note_change(side)
		sim._now = now


## The wishes of Lines.pulls(), which a good coach gets more often than a poor one.
static func sharpen(pulls: Array[float], change: Change) -> Array[float]:
	for i in pulls.size():
		if pulls[i] != 1.0:
			pulls[i] = pow(pulls[i], 1.0 + MATCHES * change.timing)
	return pulls


## The same as GameSim._put_on() for one man, without adding everyone up again.
func _trade(sim: GameSim, side: GameSim.Bench, gone: GameSim.Skater, joining: GameSim.Skater, when: float) -> void:
	var change := side.change
	var size := float(side.ice.size())
	var shift := when - gone.on_since
	if gone.on_for != "":
		sim.result.add(gone.player, gone.on_for, shift)
	else:
		gone.even += shift
	gone.is_on = false
	gone.time += shift
	change.energy -= (gone.energy + gone.drain * gone.on_since) / size
	change.drain -= gone.drain / size
	change.since += (when - gone.on_since) / size
	change.lasts += (joining.legs.z - gone.legs.z) / size
	gone.energy = maxf(gone.energy - shift * gone.drain, 0.0)
	gone.off_since = when
	joining.is_on = true
	joining.on_since = when
	joining.on_for = change.stat
	joining.energy = minf(joining.energy + (when - joining.off_since) / REST * joining.legs.y, 1.0)
	joining.drain = joining.legs.x * (change.tires.y if joining.is_defender else change.tires.x)
	change.energy += (joining.energy + joining.drain * when) / size
	change.drain += joining.drain / size
	change.plain += (joining.sum - gone.sum) / size
	side.habits += (joining.habits - gone.habits) / size
	side.grit += (joining.grit - gone.grit) / size
	side.ice[side.ice.find(gone)] = joining


# --- Too many men ---

func _is_too_many(sim: GameSim, side: GameSim.Bench, gone: GameSim.Skater, when: float, count: int) -> bool:
	# The officials need a moment to see it.
	if sim._foul_scale <= 0.0 or when > sim._now - 1.5:
		return false
	var used := (when - gone.on_since) * gone.drain + 1.0 - gone.energy
	var chance := TOO_MANY * sim._foul_scale * exp(-0.4 * side.change.timing) * (0.6 + 1.6 * used)
	return _luck.randf() < chance * (2.0 if side.change.is_risky else 1.0) * (1.5 if count > 1 else 1.0)


## A bench minor. The team gets the minutes, and a teammate who was out there serves them without having them on his own record.
func _call(sim: GameSim, i: int, gone: GameSim.Skater, joining: GameSim.Skater, when: float) -> void:
	var side := sim._sides[i]
	var other := sim._sides[1 - i]
	called += 1
	var now := sim._now
	sim._now = when
	sim._note("too_many", i, {"player": gone.player.id, "other": joining.player.id})
	sim._now = now
	# Someone the penalty kill can do without, and who can do something with the puck when he gets out.
	var server := gone
	var most := -INF
	for skater in side.ice:
		var value := skater.move - (100.0 if skater.is_defender else 0.0) - (50.0 if skater in side.kill[0] else 0.0)
		if value > most:
			most = value
			server = skater
	server.box_until = now + 120.0
	side.mode = ""
	side.totals["pim"] += 2
	side.box.append({"skater": server, "until": now + 120.0})
	side.box.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["until"] < b["until"])
	if side.box.size() > other.box.size():
		other.totals["pp"] += 1
	sim._count_again = true
	sim._note("penalty", i, {"player": server.player.id, "minutes": 2, "foul": TOO_MANY_FOUL, "bench": true, "extra": joining.player.id})
	sim._faceoff(1 - i, GameSim.ATTACK)
