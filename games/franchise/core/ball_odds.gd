class_name BallOdds
extends RefCounted
## What every moment of a baseball game is worth: the runs still to come from any bases and outs, and the home club's
## chance to win from any inning and score. Worked out once from the sim's own average rates, never from dice.

const LONG := 11
const WIDE := 10

## What really comes out of a season: strikeouts, walks, homers, and hits among the other balls. The spread of the ratings
## moves these a little from the rates BallSim starts with. deep_tests.gd checks that they still fit.
const RATES := {false: [0.213, 0.0765, 0.0299, 0.302], true: [0.207, 0.0975, 0.0338, 0.3405]}

static var _made := {}
static var _lock := Mutex.new()

## Runs still to come this half inning, by outs * 8 + bases (1 first, 2 second, 4 third).
var runs := PackedFloat64Array()
## The home club's chance, and how much is at stake (1 is an ordinary moment). See at().
var wins := PackedFloat64Array()
var stake := PackedFloat64Array()
## Runs each kind of play is worth on average: out, bb, 1b, 2b, 3b, hr.
var worth := {}

# For every state: [chance, next state (24 is three outs), runs, kind]
var _ways: Array = []
var _spread: Array = []


static func of(college: bool) -> BallOdds:
	_lock.lock()
	if not _made.has(college):
		var one := BallOdds.new()
		one._make(college)
		_made[college] = one
	var found: BallOdds = _made[college]
	_lock.unlock()
	return found


static func bases(on: Array) -> int:
	return int(on[0] != null) + 2 * int(on[1] != null) + 4 * int(on[2] != null)


## Where a moment stands in wins and stake. ahead is the home club's lead.
static func at(inning: int, side: int, ahead: int, outs: int, on: int) -> int:
	return (((mini(inning, 9) - 1) * 2 + side) * (WIDE * 2 + 1) + clampi(ahead, -WIDE, WIDE) + WIDE) * 24 + outs * 8 + on


## The home club's chance, also when the half inning or the game has just ended.
func home_wins(inning: int, side: int, ahead: int, outs: int, on: int) -> float:
	if side == 1 and inning >= 9 and ahead > 0:
		return 1.0
	if outs < 3:
		return wins[at(inning, side, ahead, outs, on)]
	if inning >= 9:
		if side == 1:
			return 0.5 if ahead == 0 else 0.0
		if ahead > 0:
			return 1.0
	return wins[at(inning + side, 1 - side, ahead, 0, 0)]


func _make(college: bool) -> void:
	for state in 24:
		_ways.append(_from(state, college))
	# How many runs come in from each state, as chances of 0, 1, 2...
	for state in 24:
		var row := PackedFloat64Array()
		row.resize(LONG)
		_spread.append(row)
	for turn in 30:
		for state in 24:
			var row := PackedFloat64Array()
			row.resize(LONG)
			for way: Array in _ways[state]:
				for k in LONG:
					var chance: float = way[0] * ((1.0 if k == 0 else 0.0) if way[1] == 24 else _spread[way[1]][k])
					row[mini(k + int(way[2]), LONG - 1)] += chance
			_spread[state] = row
	for state in 24:
		var sum := 0.0
		for k in LONG:
			sum += k * _spread[state][k]
		runs.append(sum)
	wins.resize(9 * 2 * (WIDE * 2 + 1) * 24)
	stake.resize(wins.size())
	for inning in range(9, 0, -1):
		for side: int in [1, 0]:
			for ahead in range(-WIDE, WIDE + 1):
				for state in 24:
					var sum := 0.0
					for k in LONG:
						sum += _spread[state][k] * home_wins(inning, side, ahead + (k if side == 1 else -k), 3, 0)
					wins[at(inning, side, ahead, 0, 0) + state] = sum
	_weigh()
	_stakes()


## How often each state comes up in a half inning.
func _visits() -> PackedFloat64Array:
	var seen := PackedFloat64Array()
	seen.resize(24)
	var now := seen.duplicate()
	now[0] = 1.0
	for turn in 40:
		var next := PackedFloat64Array()
		next.resize(24)
		for state in 24:
			seen[state] += now[state]
			for way: Array in _ways[state]:
				if way[1] < 24:
					next[way[1]] += now[state] * way[0]
		now = next
	return seen


func _weigh() -> void:
	var seen := _visits()
	var many := {}
	for state in 24:
		for way: Array in _ways[state]:
			var chance: float = seen[state] * way[0]
			worth[way[3]] = float(worth.get(way[3], 0.0)) + chance * (way[2] + (runs[way[1]] if way[1] < 24 else 0.0) - runs[state])
			many[way[3]] = float(many.get(way[3], 0.0)) + chance
	for kind: String in worth:
		worth[kind] /= many[kind]


func _stakes() -> void:
	var seen := _visits()
	var sum := 0.0
	var many := 0.0
	# How often each score comes up at the start of a half inning.
	var scores := PackedFloat64Array()
	scores.resize(WIDE * 2 + 1)
	scores[WIDE] = 1.0
	for inning in range(1, 10):
		for side in 2:
			var next := PackedFloat64Array()
			next.resize(scores.size())
			for ahead in range(-WIDE, WIDE + 1):
				for k in LONG:
					next[clampi(ahead + (k if side == 1 else -k), -WIDE, WIDE) + WIDE] += scores[ahead + WIDE] * _spread[0][k]
				if side == 1 and inning == 9 and ahead > 0:
					continue
				for state in 24:
					var place := at(inning, side, ahead, 0, 0) + state
					var moves := 0.0
					for way: Array in _ways[state]:
						var there: int = ahead + (way[2] if side == 1 else -way[2])
						var to: int = way[1]
						moves += way[0] * absf(home_wins(inning, side, there, 3 if to == 24 else to / 8, 0 if to == 24 else to % 8) - wins[place])
					stake[place] = moves
					var often := scores[ahead + WIDE] * seen[state]
					sum += often * moves
					many += often
			scores = next
	for i in stake.size():
		stake[i] = stake[i] * many / sum


## Everything that can happen from a state, at the rates of an ordinary season.
func _from(state: int, college: bool) -> Array:
	var outs := state / 8
	var one := state & 1
	var two := (state >> 1) & 1
	var three := (state >> 2) & 1
	var ways: Array = []
	var add := func(chance: float, new_outs: int, a: int, b: int, c: int, scored: int, kind: String) -> void:
		if chance > 0:
			ways.append([chance, 24 if new_outs >= 3 else new_outs * 8 + a + 2 * b + 4 * c, scored, kind])
	var strikes: float = RATES[college][0]
	var free: float = RATES[college][1]
	var deep: float = RATES[college][2]
	var grass: float = RATES[college][3]
	add.call(strikes, outs + 1, one, two, three, 0, "out")
	add.call(free, outs, 1, one | two, (one & two) | three, one & two & three, "bb")
	add.call(deep, outs, 0, 0, 0, one + two + three + 1, "hr")
	var played := 1.0 - strikes - free - deep
	var hit := played * grass
	add.call(hit * 0.215 * (0.45 if one else 1.0), outs, 0, 1, 0, one + two + three, "2b")
	if one:
		add.call(hit * 0.215 * 0.55, outs, 0, 1, 1, two + three, "2b")
	add.call(hit * 0.020, outs, 0, 0, 1, one + two + three, "3b")
	# A single: the man on second scores or stops at third, the man on first goes one or two bases, the hitter may steal.
	for home: int in [1, 0] if two else [0]:
		var part := hit * 0.765 * ((0.6 if home else 0.4) if two else 1.0)
		var held := two - home
		for far: int in [1, 0] if one and not held else [0]:
			var share := part * ((0.28 if far else 0.72) if one and not held else 1.0)
			var second := one - far
			var third := held | far
			if second:
				add.call(share, outs, 1, 1, third, three + home, "1b")
			else:
				add.call(share * 0.875, outs, 1, 0, third, three + home, "1b")
				add.call(share * 0.125 * 0.77, outs, 0, 1, third, three + home, "1b")
				add.call(share * 0.125 * 0.23, outs + 1, 0, 0, third, three + home, "1b")
	var miss := played * (1.0 - grass)
	add.call(miss * 0.02, outs, 1, one, two, three, "err")
	var out := miss * 0.98
	var double := 0.13 if one and outs < 2 else 0.0
	add.call(out * double, outs + 2, 0, two, three, 0, "out")
	out *= 1.0 - double
	var fly := 0.4 if three and outs < 2 else 0.0
	add.call(out * fly, outs + 1, one, two, 0, 1, "out")
	out *= 1.0 - fly
	var on := 0.25 if two and not three and outs < 2 else 0.0
	add.call(out * on, outs + 1, one, 0, 1, 0, "out")
	add.call(out * (1.0 - on), outs + 1, one, two, three, 0, "out")
	return ways
