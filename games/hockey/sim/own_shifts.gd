class_name OwnShifts
extends RefCounted
## When the GM gives every player minutes of his own instead of every line. Each place on the ice, such as left wing, is
## shared by the men who play there, and each of them goes off when his own shift is up. Whoever is furthest behind the
## minutes he was promised comes on. Linemates still go out together when it comes to the same.
##
## Both engines use it. `posts` of a GameSim.Bench are the five men who should be out there: LW, C, RW, LD, RD.

## Below the usual shift a man isn't sent off just because others go. As parts of his own shift.
const NEARLY := 0.88
const AT_WHISTLE := 0.55
## How much sooner somebody goes when linemates of his are out there, and how much later with tired legs.
const TOGETHER := 0.88
const TIRED := 0.3


## After the shares of the lines are set.
static func get_ready(bench: GameSim.Bench) -> void:
	bench.by_man = false
	bench.posts.clear()
	if not IceTime.by_man(bench.team) or bench.lines.is_empty() or bench.pairs.is_empty():
		return
	for unit: Array in bench.lines + bench.pairs:
		if unit.size() != (3 if unit in bench.lines else 2):
			return
	bench.by_man = true
	for slot in 5:
		var column := column_of(bench, slot)
		var players: Array = column.map(func(skater: GameSim.Skater) -> Player: return skater.player)
		var shares := IceTime.man_shares(bench.team, players, slot >= 3, bench.pair_share if slot >= 3 else bench.line_share)
		for i in column.size():
			column[i].share = shares[i]
			column[i].own_shift = IceTime.man_shift(shares[i], column.size()) / IceTime.USUAL_SHIFT
		bench.posts.append(column[0])


## Everyone who plays this place, the first line first.
static func column_of(bench: GameSim.Bench, slot: int) -> Array[GameSim.Skater]:
	var column: Array[GameSim.Skater] = []
	for unit: Array in (bench.pairs if slot >= 3 else bench.lines):
		column.append(unit[slot - 3 if slot >= 3 else slot])
	return column


## Seconds he should stay out.
static func length(bench: GameSim.Bench, skater: GameSim.Skater) -> float:
	var usual := Shifts.DEFENDERS if skater.is_defender else Shifts.FORWARDS
	return usual * skater.own_shift * skater.legs.z * pow(bench.change.tires.y if skater.is_defender else bench.change.tires.x, -0.9) * (1.0 - Shifts.SHORTER * bench.change.timing)


## Changes `posts` for everyone whose shift is up. `out_for` has the seconds each of the five has been out, `can_go` whether
## he can be missed right now, and `can_come` takes a Skater. Returns whether anything changed.
static func turn(bench: GameSim.Bench, out_for: Array[float], can_go: Array[bool], can_come: Callable, stopped: bool) -> bool:
	var changed := false
	var least := AT_WHISTLE if stopped else NEARLY
	for slot in 5:
		var now := bench.posts[slot]
		if can_come.call(now) and (not can_go[slot] or out_for[slot] < length(bench, now) * least):
			continue
		var best: GameSim.Skater = null
		var lowest := INF
		for skater in column_of(bench, slot):
			if skater == now or skater in bench.posts or not can_come.call(skater):
				continue
			var score := (skater.even + 20.0) / skater.share * (1.0 + (1.0 - skater.energy) * TIRED)
			for mates: Array in bench.lines + bench.pairs:
				if skater in mates and mates.any(func(mate: GameSim.Skater) -> bool: return mate != skater and mate in bench.posts):
					score *= TOGETHER
			if score < lowest:
				lowest = score
				best = skater
		if best:
			bench.posts[slot] = best
			changed = true
	_name_units(bench)
	return changed


## Which line and pair this counts as: the center's and the left defender's.
static func _name_units(bench: GameSim.Bench) -> void:
	for i in bench.lines.size():
		if bench.posts[1] in bench.lines[i]:
			bench.line = i
	for i in bench.pairs.size():
		if bench.posts[3] in bench.pairs[i]:
			bench.pair = i


## Puts him in his place in the five, because he has the puck and stays out.
static func hold(bench: GameSim.Bench, skater: GameSim.Skater) -> void:
	for slot in 5:
		if skater in column_of(bench, slot):
			bench.posts[slot] = skater
	_name_units(bench)


## Linemates help each other as long as two of them are out there. See Lines.
static func add_bonus(bench: GameSim.Bench) -> void:
	for unit: Lines.Unit in bench.line_units + bench.pair_units:
		var out := 0
		for skater: GameSim.Skater in unit.skaters:
			out += 1 if skater in bench.ice else 0
		if out < 2:
			continue
		var share := float(out) / bench.ice.size()
		bench.move += unit.bonus[0] * share
		bench.create += unit.bonus[1] * share
		bench.guard += unit.bonus[2] * share
		bench.press += unit.bonus[3] * share
