class_name IceTime
extends RefCounted
## How the GM wants the ice time shared, line by line, and how long each unit stays out. Kept in Team.ice, which is empty
## as long as the coach decides: then the "ice_time" choice of Tactics counts. Both engines read it here.
##
## Playing somebody more is not free. Legs tire with every second of a shift, faster once it is too long, and only come
## back on the bench. See Shifts.

## Minutes of even strength in a usual game, only to show shares as minutes.
const EVEN_MINUTES := 49.0
## The least and the most of the ice a line or a pair can get.
const LINE_LIMITS := Vector2(0.10, 0.42)
const PAIR_LIMITS := Vector2(0.18, 0.50)
## Seconds of a usual shift, and what a GM can ask for.
const USUAL_SHIFT := 45.0
const SHIFT_LIMITS := Vector2(30.0, 70.0)
## The part of a power play or a penalty kill the first unit can get.
const FIRST_LIMITS := Vector2(0.35, 0.80)
## Seconds of a shift that cost nothing extra, for usual legs. Every second after that hurts, see Shifts.LATE.
const GRACE := 50.0
## Minutes of a power play and of a penalty kill in a usual game.
const POWER_MINUTES := 5.0
const KILL_MINUTES := 5.0


## The least and the most of a place on the ice one man can get, when every player has minutes of his own.
const MAN_LIMITS := Vector2(0.06, 0.48)
const BACK_LIMITS := Vector2(0.10, 0.56)
## How much more of the ice becomes longer shifts. The rest becomes more of them.
const LONGER := 0.4


## Gives one man this share of his place. The others there give up or get the difference.
static func give_man(shares: Array, index: int, wanted: float, defenders: bool) -> Array:
	return give(shares, index, wanted, BACK_LIMITS if defenders else MAN_LIMITS)


static func is_set(team: Team) -> bool:
	return not team.ice.is_empty()


## Whether players have minutes of their own. See OwnShifts.
static func by_man(team: Team) -> bool:
	return not (team.ice.get("men", {}) as Dictionary).is_empty()


## The shares of the men who play one place, the first line first. Whoever has nothing of his own gets his line's.
static func man_shares(team: Team, players: Array, defenders: bool, units: Array) -> Array:
	var men: Dictionary = team.ice.get("men", {})
	var limits := BACK_LIMITS if defenders else MAN_LIMITS
	var found: Array = []
	for i in players.size():
		var usual := float(units[i]) if i < units.size() else 1.0 / players.size()
		found.append(clampf(float(men.get(str((players[i] as Player).id), usual)) if players[i] else usual, limits.x, limits.y))
	return _whole(found)


## The seconds a man stays out who plays this much of his place, out of `men` who share it.
static func man_shift(share: float, men: int) -> float:
	return clampf(USUAL_SHIFT * pow(share * men, LONGER), SHIFT_LIMITS.x, SHIFT_LIMITS.y)


## What the coach would do, as something to start from.
static func from_coach(team: Team, choices: Dictionary) -> Dictionary:
	var plan := str(choices.get("ice_time", "balanced"))
	return {
		"lines": (Tactics.LINE_SHARE[plan] as Array).duplicate(), "pairs": (Tactics.PAIR_SHARE[plan] as Array).duplicate(),
		"line_shifts": [USUAL_SHIFT, USUAL_SHIFT, USUAL_SHIFT, USUAL_SHIFT], "pair_shifts": [USUAL_SHIFT, USUAL_SHIFT, USUAL_SHIFT],
		"power": 0.5, "kill": 0.5,
	}


## Anything from a file, made safe. Returns {} when there is nothing in it to use.
static func read(data: Variant) -> Dictionary:
	if not data is Dictionary or (data as Dictionary).is_empty():
		return {}
	var found: Dictionary = data
	var plan := from_coach(null, {})
	for key: String in ["lines", "pairs", "line_shifts", "pair_shifts"]:
		var given: Variant = found.get(key)
		if not given is Array or (given as Array).size() != (plan[key] as Array).size():
			continue
		var limits := SHIFT_LIMITS if key.ends_with("shifts") else (LINE_LIMITS if key == "lines" else PAIR_LIMITS)
		for i: int in (given as Array).size():
			if given[i] is float or given[i] is int:
				plan[key][i] = clampf(float(given[i]), limits.x, limits.y)
	for key: String in ["lines", "pairs"]:
		plan[key] = _whole(plan[key])
	for key: String in ["power", "kill"]:
		if found.get(key) is float or found.get(key) is int:
			plan[key] = clampf(float(found[key]), FIRST_LIMITS.x, FIRST_LIMITS.y)
	var men: Variant = found.get("men")
	if men is Dictionary and not (men as Dictionary).is_empty():
		var own := {}
		for id: Variant in men:
			if str(id).is_valid_int() and (men[id] is float or men[id] is int):
				own[str(id)] = clampf(float(men[id]), MAN_LIMITS.x, BACK_LIMITS.y)
		if not own.is_empty():
			plan["men"] = own
	return plan


## The same proportions, adding up to 1.
static func _whole(shares: Array) -> Array:
	var total := 0.0
	for share: float in shares:
		total += share
	if absf(total - 1.0) < 0.000001:
		return shares
	return shares.map(func(share: float) -> float: return share / total)


## Gives one line or pair this share. The others give up or get the difference, each in proportion to what it has.
static func give(shares: Array, index: int, wanted: float, limits: Vector2) -> Array:
	var result := shares.duplicate()
	result[index] = clampf(wanted, limits.x, limits.y)
	for turn in 8:
		var total := 0.0
		for share: float in result:
			total += share
		var over := total - 1.0
		if absf(over) < 0.0001:
			break
		var room := 0.0
		for i in result.size():
			if i != index:
				room += result[i] - limits.x if over > 0.0 else limits.y - result[i]
		if room <= 0.0001:
			# Nobody else can give or take any more.
			result[index] -= over
			break
		var part := minf(absf(over) / room, 1.0)
		for i in result.size():
			if i != index:
				result[i] += (limits.x - result[i]) * part if over > 0.0 else (limits.y - result[i]) * part
	return result


## [the lines' shares, the pairs' shares] for tonight.
static func shares(team: Team, choices: Dictionary) -> Array:
	if is_set(team):
		return [team.ice["lines"], team.ice["pairs"]]
	return [Tactics.LINE_SHARE[choices["ice_time"]], Tactics.PAIR_SHARE[choices["ice_time"]]]


## How much longer than usual this line or pair stays out.
static func length(team: Team, defenders: bool, index: int) -> float:
	if not is_set(team):
		return 1.0
	var shifts: Array = team.ice["pair_shifts" if defenders else "line_shifts"]
	return float(shifts[index]) / USUAL_SHIFT if index < shifts.size() else 1.0


## The same for a special unit: the first one gets its part by staying out longer than the second.
static func special_length(team: Team, kind: String, unit: int) -> float:
	if not is_set(team) or not team.ice.has(kind) or unit > 1:
		return 1.0
	var first: float = team.ice[kind]
	return 2.0 * (first if unit == 0 else 1.0 - first)


## Rating points this unit loses to tired legs on an average second of its shifts, late in a period. A usual line in a usual
## night is around 1.5. For the menu, so that the price of a plan shows before a game does.
static func tired(players: Array, share: float, shift: float) -> float:
	var drain := 0.0
	var gain := 0.0
	var lasts := 0.0
	for player: Player in players:
		var stamina := Stamina.of(player)
		drain += Stamina.tires(stamina) / Shifts.WORK / players.size()
		gain += Stamina.recovers(stamina) / Shifts.REST / players.size()
		lasts += Stamina.lasts(stamina) / players.size()
	if players.is_empty():
		return 0.0
	var used := shift * drain
	var back := shift * (1.0 - share) / maxf(share, 0.05) * gain
	# What a rest on the bench doesn't bring back adds up over the period.
	var owed := maxf(used - back, 0.0) * 1200.0 * share / shift * 0.75
	var over := maxf(shift - GRACE * lasts, 0.0)
	return (minf(used * 0.5 + owed, 1.0)) * Shifts.HEAVY + minf(over * Shifts.LATE, Shifts.LATEST) * 0.5


## The words for that.
static func tired_word(lost: float) -> String:
	return "Fresh" if lost < 1.4 else ("Fine" if lost < 2.1 else ("Tired" if lost < 3.4 else "Worn out"))
