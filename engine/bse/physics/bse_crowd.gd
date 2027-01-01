class_name BseCrowd
extends RefCounted
## Everybody on the field and what they do to each other: solid parts that can't go through each other, hands that hold on, and
## the ground. One tick is cut into short steps; every step moves all, then puts right what overlaps, and what that changed is
## the new speed. So a collision passes on exactly as much push as it takes, and both sides feel the same.

## Hands that hold somebody: { man, hand, on, part, at, most, torn }.
class Hold:
	var man: BseAthlete
	var hand := 0
	var on: BseAthlete
	var part := 0
	var at := 0.5
	## The hardest pull it takes, in newtons, and the pull right now.
	var most := 900.0
	## An arm round him and not only fingers on him: the first jolt doesn't tear it off, it slides off when he keeps pulling.
	var wraps := false
	var pull := 0.0
	## The pull over the last twentieth of a second: fingers slip open, they don't snap at a single jolt.
	var steady := 0.0

## Arms that keep somebody off: { man, on, least, most }. As long as they are strong enough, the two chests stay that far apart.
class Prop:
	var man: BseAthlete
	var on: BseAthlete
	var least := 0.6
	## The hardest push they stand, in newtons.
	var most := 1500.0

const STEPS := 4
const ROUNDS := 2
## How hard bodies in cloth rub on each other, and how long feet and bodies hold on turf.
const RUB := 0.45
## How much thicker a shin is down at the shoe, in metres.
const SHOE := 0.055

var men: Array[BseAthlete] = []
var holds: Array[Hold] = []
## Set anew every tick by whoever props somebody off.
var props: Array[Prop] = []
## Things in hands that weigh something, such as a bat: act(h), hold(h) and settle(h).
var things: Array = []
## Cleats on turf hold more than their load; an estimate. Shoes that turn are not modelled.
var grip := 1.3
## The ground, if it is a real one: grip then depends on where a man stands.
var surface: BseSurface
var rough := 0.75
var now := 0.0
## Newton seconds passed between two men in the last tick: "low id/high id" -> how much.
var pushes := {}
## The strongest single meeting so far.
var hardest := 0.0
var torn := 0
## Parts that could touch, for each man with those after him: man, part, man, part, and so on.
var _found: Array = []
## The same, sorted into groups of men who touch nobody outside their group, so that every group can be worked out on its own.
var _groups: Array[PackedInt32Array] = []
var _pushed: Array = []
var _most: Array = []
# Where the middle of every part is, half its length, and how far a man reaches from his own middle.
var _mids: Array = []
var _halves: Array = []
var _reach: Array = []
var _swings: Array = []
## Whether every man's own work is shared out over the processor's cores. What comes out is the same to the last digit: in those
## parts nobody reads or writes anybody but himself, and whatever two men do to each other stays in one line, in order.
var spreads := true
## From this many men on it is worth the trouble.
const MANY := 6
var _step := 0.0
var _own := PackedInt32Array([6, 0, 7, 0, 10, 11, 6, 7, 6, 8, 7, 9, 8, 9])
## Where the time went, in microseconds: poses, muscles, bones, contacts.
var cost := PackedFloat64Array([0, 0, 0, 0])


func add(man: BseAthlete) -> BseAthlete:
	man.id = men.size()
	men.append(man)
	return man


func tick(step: float, extra := Callable()) -> void:
	var t := Time.get_ticks_usec()
	pushes.clear()
	for man in men:
		man.tied = [false, false]
	for hold in holds:
		if hold.part >= 8:
			hold.on.tied[hold.part % 2] = true
	_step = step
	_each(_poses)
	_find(step)
	var h := step / STEPS
	_step = h
	cost[0] += Time.get_ticks_usec() - t
	for s in STEPS:
		t = Time.get_ticks_usec()
		_each(_acts)
		for thing in things:
			thing.act(h)
		cost[1] += Time.get_ticks_usec() - t
		t = Time.get_ticks_usec()
		_each(_joints)
		cost[2] += Time.get_ticks_usec() - t
		for r in ROUNDS:
			t = Time.get_ticks_usec()
			for thing in things:
				thing.hold(h)
			cost[2] += Time.get_ticks_usec() - t
			t = Time.get_ticks_usec()
			for hold in holds:
				_keep(hold, h)
			for prop in props:
				_props(prop, h)
			_each(_meets, _groups.size())
			_each(_lands)
			cost[3] += Time.get_ticks_usec() - t
		# Nothing solid is inside anything solid: that has the last word, after ground and joints.
		t = Time.get_ticks_usec()
		_each(_meets, _groups.size())
		_each(_settles)
		cost[3] += Time.get_ticks_usec() - t
		for thing in things:
			thing.settle(h)
		for i in range(holds.size() - 1, -1, -1):
			holds[i].steady = lerpf(holds[i].steady, minf(holds[i].pull, holds[i].most * 1.5) if holds[i].wraps else holds[i].pull, minf(h * (WRAPS_GIVE if holds[i].wraps else 20.0), 1.0))
			if holds[i].steady > holds[i].most:
				holds.remove_at(i)
				torn += 1
		if extra.is_valid():
			extra.call(h)
	for g in _groups.size():
		pushes.merge(_pushed[g], true)
		hardest = maxf(hardest, _most[g])
	props.clear()
	now += step
	for man in men:
		man.left_alone += step
	for hold in holds:
		hold.man.left_alone = 0.0
		hold.on.left_alone = 0.0
	for two: int in pushes:
		for id: int in [two / 100, two % 100]:
			if id < men.size():
				men[id].left_alone = 0.0
	for man in men:
		man.check_fall(now, step)
		man.breathe(step)
	for i in range(holds.size() - 1, -1, -1):
		if holds[i].man.limp and holds[i].man.down_at < now - 4.0:
			holds.remove_at(i)


## Does one man's part of the work for everybody.
func _each(what: Callable, times := -1) -> void:
	var many := men.size() if times < 0 else times
	if not spreads or men.size() < MANY or many < 2:
		for i in many:
			what.call(i)
		return
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(what, many, -1, true))


func _poses(i: int) -> void:
	men[i].make_pose(_step)


func _acts(i: int) -> void:
	men[i].act(_step, surface.holds(men[i].middle.x, men[i].middle.z) if surface else grip)
	men[i].move(_step)


func _joints(i: int) -> void:
	men[i].hold()
	men[i].limit()


## His own parts against each other, then the ground, then his joints again for the next round.
func _lands(i: int) -> void:
	_own_parts(men[i])
	men[i].land(rough, _step)
	men[i].hold()
	men[i].limit()


func _settles(i: int) -> void:
	men[i].settle(_step)


func _own_parts(man: BseAthlete) -> void:
	for k in range(0, _own.size(), 2):
		_meet(man, _own[k], man, _own[k + 1], _step)


## Parts that could touch within this tick, and who belongs together because of that.
func _find(step: float) -> void:
	var many := men.size()
	for list: Array in [_found, _mids, _halves, _reach, _swings]:
		list.resize(many)
	_step = step
	_each(_measure)
	_each(_find_for)
	var belongs := PackedInt32Array(range(many))
	for i in many:
		var pairs: PackedInt32Array = _found[i]
		for n in range(2, pairs.size(), 4):
			var one := _first(belongs, i)
			var two := _first(belongs, pairs[n])
			if one != two:
				belongs[maxi(one, two)] = mini(one, two)
	_groups.clear()
	var place := {}
	for i in many:
		if _found[i].is_empty():
			continue
		var first := _first(belongs, i)
		if not place.has(first):
			place[first] = _groups.size()
			_groups.append(PackedInt32Array())
		_groups[place[first]].append_array(_found[i])
	_pushed.resize(_groups.size())
	_most.resize(_groups.size())
	for g in _groups.size():
		_pushed[g] = {}
		_most[g] = 0.0


func _first(belongs: PackedInt32Array, i: int) -> int:
	while belongs[i] != i:
		i = belongs[i]
	return i


func _measure(i: int) -> void:
	var man := men[i]
	var mids := PackedVector3Array()
	var halves := PackedFloat64Array()
	var reach := 0.0
	var swings := PackedFloat64Array()
	for a in BseAthlete.THICK.size():
		var from := man.x[BseAthlete.PARTS[a * 2]]
		var to := man.x[BseAthlete.PARTS[a * 2 + 1]]
		mids.append((from + to) * 0.5)
		# How far the part itself can swing within this tick, besides the way he goes: an arm is faster than the man.
		swings.append(maxf((man.v[BseAthlete.PARTS[a * 2]] - man.speed).length(), (man.v[BseAthlete.PARTS[a * 2 + 1]] - man.speed).length()) * _step)
		halves.append(from.distance_to(to) * 0.5)
		reach = maxf(reach, mids[a].distance_to(man.middle) + halves[a] + man.thick[a])
	_swings[i] = swings
	_mids[i] = mids
	_halves[i] = halves
	_reach[i] = reach + 0.001


func _find_for(i: int) -> void:
	var pairs := PackedInt32Array()
	var one := men[i]
	var mids: PackedVector3Array = _mids[i]
	var halves: PackedFloat64Array = _halves[i]
	var swings: PackedFloat64Array = _swings[i]
	for k in range(i + 1, men.size()):
		var two := men[k]
		var near := one.middle.distance_to(two.middle)
		if near > 2.6 * (one.size + two.size) * 0.5 + (one.speed - two.speed).length() * _step:
			continue
		var margin := (0.05 if not one.limp and not two.limp else 0.05 + SHOE) + (one.speed - two.speed).length() * _step
		var reach: float = _reach[k]
		if near > _reach[i] + reach + margin + 0.2:
			continue
		var others: PackedVector3Array = _mids[k]
		var other_halves: PackedFloat64Array = _halves[k]
		var other_swings: PackedFloat64Array = _swings[k]
		for a in mids.size():
			var am := mids[a]
			var ar := halves[a] + one.thick[a] + margin
			if am.distance_to(two.middle) > ar + reach + swings[a] + 0.2:
				continue
			for b in others.size():
				var most := ar + other_halves[b] + two.thick[b] + swings[a] + other_swings[b]
				if am.distance_squared_to(others[b]) < most * most:
					pairs.append(i)
					pairs.append(a)
					pairs.append(k)
					pairs.append(b)
	_found[i] = pairs


## Everything that touches in one group, in order.
func _meets(g: int) -> void:
	var pairs := _groups[g]
	var pushed: Dictionary = _pushed[g]
	for n in range(0, pairs.size(), 4):
		_meet(men[pairs[n]], pairs[n + 1], men[pairs[n + 2]], pairs[n + 3], _step, g, pushed)


func _meet(one: BseAthlete, a: int, two: BseAthlete, b: int, h: float, group := 0, pushed := {}) -> void:
	var i := BseAthlete.PARTS[a * 2]
	var j := BseAthlete.PARTS[a * 2 + 1]
	var k := BseAthlete.PARTS[b * 2]
	var l := BseAthlete.PARTS[b * 2 + 1]
	var p := one.x[i]
	var q := one.x[j]
	var r := two.x[k]
	var s := two.x[l]
	var at := BseSolid.nearest(p, q, r, s)
	var u := at.x
	var w := at.y
	var way := r.lerp(s, w) - p.lerp(q, u)
	var far := way.length()
	var deep := one.thick[a] + two.thick[b] - far
	if one != two and (one.limp or two.limp):
		# A shin ends in a shoe: nobody stands with his foot in somebody who lies there.
		deep += (SHOE * u if a >= 10 else 0.0) + (SHOE * w if b >= 10 else 0.0)
	if deep <= 0.0 or far < 0.00001:
		return
	var n := way / far
	var mi := one.light[i]
	var mj := one.light[j]
	var mk := two.light[k]
	var ml := two.light[l]
	var free := (1.0 - u) * (1.0 - u) * mi + u * u * mj + (1.0 - w) * (1.0 - w) * mk + w * w * ml
	var push := deep / free
	# Rubbing: what slid along since the last step is held back, as far as the push allows.
	var slid := ((r - two.prev[k]) * (1.0 - w) + (s - two.prev[l]) * w) - ((p - one.prev[i]) * (1.0 - u) + (q - one.prev[j]) * u)
	slid -= n * slid.dot(n)
	var by := n * push
	var slides := slid.length()
	if slides > 0.00001:
		by -= slid * (minf(RUB * deep / slides, 1.0) / free)
	one.x[i] = p - by * ((1.0 - u) * mi)
	one.x[j] = one.x[j] - by * (u * mj)
	two.x[k] = r + by * ((1.0 - w) * mk)
	two.x[l] = two.x[l] + by * (w * ml)
	if one != two:
		var key := one.id * 100 + two.id
		var sum: float = pushed.get(key, 0.0) + push / h
		pushed[key] = sum
		_most[group] = maxf(_most[group], sum)


# --- Holding on ---

## How fast an arm that is round somebody slides off under a pull it can't hold, a second: about 0.15 s at most.
const WRAPS_GIVE := 7.0


## A hand takes hold of a part, if it is there. `most` is how hard one can pull before it comes off, in newtons.
func take_hold(man: BseAthlete, hand: int, on: BseAthlete, most: float, parts: Array[int], reach := 0.10, wraps := false) -> bool:
	for hold in holds:
		if hold.man == man and hold.hand == hand:
			return true
	var spot := man.x[7 + hand]
	var best := reach
	var found := -1
	var at := 0.0
	for part in parts:
		var a := on.x[BseAthlete.PARTS[part * 2]]
		var b := on.x[BseAthlete.PARTS[part * 2 + 1]]
		var share := clampf((spot - a).dot(b - a) / maxf((b - a).length_squared(), 0.0001), 0, 1)
		var gap := spot.distance_to(a.lerp(b, share)) - on.thick[part] - 0.045
		if gap < best:
			best = gap
			found = part
			at = share
	if found < 0:
		return false
	var made := Hold.new()
	made.man = man
	made.hand = hand
	made.on = on
	made.part = found
	made.at = at
	made.most = most
	made.wraps = wraps
	holds.append(made)
	return true


func held(man: BseAthlete) -> int:
	var count := 0
	for hold in holds:
		count += int(hold.on == man)
	return count


## How many hands one man has on another.
func hands_on(man: BseAthlete, on: BseAthlete) -> int:
	var count := 0
	for hold in holds:
		count += int(hold.man == man and hold.on == on)
	return count


func _keep(hold: Hold, h: float) -> void:
	var i := 7 + hold.hand
	var k := BseAthlete.PARTS[hold.part * 2]
	var l := BseAthlete.PARTS[hold.part * 2 + 1]
	var u := hold.at
	var man := hold.man
	var on := hold.on
	var way := on.x[k].lerp(on.x[l], u) - man.x[i]
	var far := way.length()
	var most := on.thick[hold.part] + 0.06
	hold.pull = 0.0
	if far <= most:
		return
	var free := man.light[i] + (1.0 - u) * (1.0 - u) * on.light[k] + u * u * on.light[l]
	var by := (far - most) / free
	hold.pull = by / (h * h)
	by = minf(by, hold.most * 1.5 * h * h)
	var push := way / far * by
	man.x[i] += push * man.light[i]
	on.x[k] -= push * ((1.0 - u) * on.light[k])
	on.x[l] -= push * (u * on.light[l])


## Both hands on somebody's chest and the arms at work: the two come no closer than `least`. Nobody's arms jump to that length, they
## push him there, and whoever comes harder than they can stand bends them.
func prop_off(man: BseAthlete, on: BseAthlete, least: float, most: float) -> void:
	var prop := Prop.new()
	prop.man = man
	prop.on = on
	prop.least = minf(least, _between(man, on).length() + 0.02)
	prop.most = most
	props.append(prop)


func _between(man: BseAthlete, on: BseAthlete) -> Vector3:
	var way := on.x[1] - man.x[1]
	way.y = 0.0
	return way


func _props(prop: Prop, h: float) -> void:
	var way := _between(prop.man, prop.on)
	var far := way.length()
	if far >= prop.least or far < 0.01 or prop.man.limp or prop.on.limp:
		return
	var by := minf((prop.least - far) / (prop.man.light[1] + prop.on.light[1]), prop.most * 1.5 * h * h)
	prop.man.x[1] -= way / far * (by * prop.man.light[1])
	prop.on.x[1] += way / far * (by * prop.on.light[1])


# --- Checks ---

## The deepest that two men are inside each other now: { deep, one, two }.
func deepest() -> Dictionary:
	var worst := {"deep": 0.0, "what": ""}
	for i in men.size():
		for k in range(i + 1, men.size()):
			var one := men[i]
			var two := men[k]
			if one.middle.distance_to(two.middle) > 2.6:
				continue
			for a in BseAthlete.THICK.size():
				for b in BseAthlete.THICK.size():
					var p := one.x[BseAthlete.PARTS[a * 2]]
					var q := one.x[BseAthlete.PARTS[a * 2 + 1]]
					var r := two.x[BseAthlete.PARTS[b * 2]]
					var s := two.x[BseAthlete.PARTS[b * 2 + 1]]
					var at := BseSolid.nearest(p, q, r, s)
					var deep := one.thick[a] + two.thick[b] - p.lerp(q, at.x).distance_to(r.lerp(s, at.y))
					if deep > worst["deep"]:
						worst = {"deep": deep, "what": "%s %s / %s %s" % [one.place, BseAthlete.PART_NAMES[a], two.place, BseAthlete.PART_NAMES[b]]}
	return worst


## Total momentum, for checking that nobody is pushed by nothing.
func momentum() -> Vector3:
	var sum := Vector3.ZERO
	for man in men:
		for i in BseAthlete.POINTS:
			sum += man.v[i] * man.mass[i]
	return sum
