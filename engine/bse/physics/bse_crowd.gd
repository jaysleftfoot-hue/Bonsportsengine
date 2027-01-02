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
	## An arm that only lies round him, of two who are on the ground together: it gives way to a pull and stays where it is.
	var rests := false
	var pull := 0.0
	## The pull over the last twentieth of a second: fingers slip open, they don't snap at a single jolt.
	var steady := 0.0
	## What this hand has pulled already within this short step, and the hardest it really pulled in the last tick, in newtons.
	## How much of its pull goes into lifting him. Less than one for arms that only hang on.
	var lifts := 1.0
	var spent := 0.0
	var real := 0.0

## Arms that keep somebody off: { man, on, least, most }. As long as they are strong enough, the two chests stay that far apart.
class Prop:
	var man: BseAthlete
	var on: BseAthlete
	var least := 0.6
	## The hardest push they stand, in newtons.
	var most := 1500.0

## Arms round somebody that bend: they pull the chest of who holds to what he holds, no harder than `most`, and him to the chest.
class Clinch:
	var man: BseAthlete
	var on: BseAthlete
	var part := 2
	var at := 0.5
	var most := 1000.0
	var spent := 0.0
	## Both have lost their feet: his arms pull his chest down onto the other one, and his back tips over with it.
	var bows := false

const STEPS := 4
const ROUNDS := 2
## How hard bodies in cloth rub on each other, and how long feet and bodies hold on turf.
const RUB := 0.45
## How much thicker a shin is down at the shoe, in metres.
const SHOE := 0.055
## How much further out the flesh of somebody lying there goes than his solid parts do, in metres, in the order of the parts: he is no stick
## that fits beside another one. Measured on the drawn body. It comes in over this time in seconds, and throws nobody.
const FLESH: Array[float] = [0.03, 0.015, 0.03, 0.01, 0.01, 0.01, 0.005, 0.005, 0.025, 0.025, 0.01, 0.01]
const FLESH_IN := 0.35
## Shoes are two more parts, from the ankle to the toes, and only between men of whom one is down. How thick.
const SHOES := 12
const SHOE_THICK := 0.045

var men: Array[BseAthlete] = []
var holds: Array[Hold] = []
## Set anew every tick by whoever props somebody off.
var props: Array[Prop] = []
## The same for who pulls himself to somebody.
var clinches: Array[Clinch] = []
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
## The share of that which went from body to body, without the arms: same numbers, newton seconds of the last tick.
var bodies := {}
var torn := 0
## Parts that could touch, for each man with those after him: man, part, man, part, and so on.
var _found: Array = []
## The same, sorted into groups of men who touch nobody outside their group, so that every group can be worked out on its own.
var _groups: Array[PackedInt32Array] = []
var _pushed: Array = []
var _most: Array = []
var _bodied: Array = []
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
var _own := PackedInt32Array([6, 0, 7, 0, 10, 11, 6, 7, 6, 8, 7, 9, 8, 9, 10, 0, 11, 0])
## Where the time went, in microseconds: poses, muscles, bones, contacts.
var cost := PackedFloat64Array([0, 0, 0, 0])


func add(man: BseAthlete) -> BseAthlete:
	man.id = men.size()
	men.append(man)
	return man


func tick(step: float, extra := Callable()) -> void:
	var t := Time.get_ticks_usec()
	pushes.clear()
	bodies.clear()
	for hold in holds:
		hold.real = 0.0
	for man in men:
		man.tied = [false, false]
	for hold in holds:
		if hold.part >= 8:
			hold.on.tied[hold.part % 2] = hold.on.tied[hold.part % 2] or hold.most > PLUCKS.y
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
		for hold in holds:
			hold.spent = 0.0
		for clinch in clinches:
			clinch.spent = 0.0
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
			for clinch in clinches:
				_pulls_in(clinch, h)
			_each(_meets, _groups.size())
			_each(_lands)
			cost[3] += Time.get_ticks_usec() - t
		# Nothing solid is inside anything solid: that has the last word, after ground and joints.
		t = Time.get_ticks_usec()
		# Before it, the joints of everybody who is down: a pile may press him flat, but it bends no limb further than a body lets it.
		_each(_last_joints)
		_each(_meets, _groups.size())
		_each(_settles)
		cost[3] += Time.get_ticks_usec() - t
		for thing in things:
			thing.settle(h)
		for i in range(holds.size() - 1, -1, -1):
			holds[i].steady = lerpf(holds[i].steady, minf(holds[i].pull, holds[i].most * 1.5) if holds[i].wraps else holds[i].pull, minf(h * (WRAPS_GIVE if holds[i].wraps else 20.0), 1.0))
			holds[i].real = maxf(holds[i].real, holds[i].spent / (h * h))
			if holds[i].steady > holds[i].most and not holds[i].rests or _out_of_reach(holds[i]):
				holds.remove_at(i)
				torn += 1
		if extra.is_valid():
			extra.call(h)
	for g in _groups.size():
		pushes.merge(_pushed[g], true)
		bodies.merge(_bodied[g], true)
		hardest = maxf(hardest, _most[g])
	props.clear()
	clinches.clear()
	now += step
	for man in men:
		man.left_alone += step
		man.steadied += step
	for hold in holds:
		hold.man.left_alone = 0.0
		hold.on.left_alone = 0.0
		hold.man.steadied = 0.0
		# Fingers that only brush along him don't take his balance: what does is how hard they pull.
		hold.on.steadied = minf(hold.on.steadied, FEET_LEFT * (1.0 - smoothstep(PLUCKS.x, PLUCKS.y, hold.steady)))
	for two: int in pushes:
		for id: int in [two / 100, two % 100]:
			if id < men.size():
				men[id].left_alone = 0.0
				men[id].steadied = minf(men[id].steadied, 0.35 * (1.0 - smoothstep(JOLTS.x, JOLTS.y, pushes[two] / men[id].weight)))
	for man in men:
		man.check_fall(now, step)
		man.breathe(step)
	for i in range(holds.size() - 1, -1, -1):
		if holds[i].man.limp and holds[i].man.down_at < now - 4.0 or _out_of_reach(holds[i]):
			holds.remove_at(i)


## How hard a hand has to pull to take a man's balance from him, in newtons: below the first number not at all, above the second wholly.
## And how long after a touch that took none he is, in seconds.
const PLUCKS := Vector2(150.0, 450.0)
const FEET_LEFT := 0.18


## How hard a push within one tick has to be to take a man's balance from him, in m/s: below the first number not at all, above the
## second wholly. Brushing past somebody throws nobody over. Estimates.
const JOLTS := Vector2(0.25, 1.0)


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


func _last_joints(i: int) -> void:
	if men[i].limp and men[i].rises < 0:
		for r in LAST_ROUNDS:
			men[i].hold()
			men[i].limit()


## How often the joints of a fallen man are put right at the end of a short step.
const LAST_ROUNDS := 3


func _settles(i: int) -> void:
	men[i].settle(_step)


func _own_parts(man: BseAthlete) -> void:
	for k in range(0, _own.size(), 2):
		_meet(man, _own[k], man, _own[k + 1], _step)
	if man.limp and man.rises < 0 or man.thick[3] > BseAthlete.THICK[3] + 0.01:
		# Nobody at home holds his arms clear of his head either, and a helmet is in the way of whoever wears one.
		_meet(man, 6, man, 3, _step)
		_meet(man, 7, man, 3, _step)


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
	_bodied.resize(_groups.size())
	for g in _groups.size():
		_pushed[g] = {}
		_bodied[g] = {}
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
	for k in 2:
		var toe := man.toe(k)
		mids.append(man.x[13 + k] + toe * 0.5)
		swings.append(swings[10 + k])
		halves.append(toe.length() * 0.5)
		reach = maxf(reach, mids[SHOES + k].distance_to(man.middle) + halves[SHOES + k] + SHOE_THICK)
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
		var margin := (0.05 if not one.limp and not two.limp else 0.05 + SHOE + 0.06) + (one.speed - two.speed).length() * _step
		var reach: float = _reach[k]
		if near > _reach[i] + reach + margin + 0.2:
			continue
		var others: PackedVector3Array = _mids[k]
		var other_halves: PackedFloat64Array = _halves[k]
		var other_swings: PackedFloat64Array = _swings[k]
		var parts := SHOES + 2 if one.limp or two.limp else SHOES
		for a in parts:
			var am := mids[a]
			var ar := halves[a] + (one.thick[a] if a < SHOES else SHOE_THICK) + margin
			if am.distance_to(two.middle) > ar + reach + swings[a] + 0.2:
				continue
			for b in parts:
				var most := ar + other_halves[b] + (two.thick[b] if b < SHOES else SHOE_THICK) + swings[a] + other_swings[b]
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
	var i := BseAthlete.PARTS[a * 2] if a < SHOES else 1 + a
	var j := BseAthlete.PARTS[a * 2 + 1] if a < SHOES else i
	var k := BseAthlete.PARTS[b * 2] if b < SHOES else 1 + b
	var l := BseAthlete.PARTS[b * 2 + 1] if b < SHOES else k
	var p := one.x[i]
	var q := one.x[j] if a < SHOES else p + one.toe(a - SHOES)
	var r := two.x[k]
	var s := two.x[l] if b < SHOES else r + two.toe(b - SHOES)
	var at := BseSolid.nearest(p, q, r, s)
	var u := at.x
	var w := at.y
	var way := r.lerp(s, w) - p.lerp(q, u)
	var far := way.length()
	var deep := (one.thick[a] if a < SHOES else SHOE_THICK) + (two.thick[b] if b < SHOES else SHOE_THICK) - far
	if one != two and (one.limp or two.limp):
		# A shin ends in a shoe: nobody stands with his foot in somebody who lies there.
		deep += (SHOE * u if a == 10 or a == 11 else 0.0) + (SHOE * w if b == 10 or b == 11 else 0.0)
		deep += ((FLESH[a] if a < SHOES else 0.0) + (FLESH[b] if b < SHOES else 0.0)) * smoothstep(0.0, FLESH_IN, maxf(one.fallen_for(), two.fallen_for()))
	if deep <= 0.0 or far < 0.00001:
		return
	# A shoe goes where its ankle goes.
	if a >= SHOES:
		u = 0.0
		q = p
	if b >= SHOES:
		w = 0.0
		s = r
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
		one.struck = one.struck or not two.limp
		two.struck = two.struck or not one.limp
		var key := one.id * 100 + two.id
		var sum: float = pushed.get(key, 0.0) + push / h
		pushed[key] = sum
		_most[group] = maxf(_most[group], sum)
		if (a < 4 or a > 7) and (b < 4 or b > 7):
			var all: Dictionary = _bodied[group]
			all[key] = all.get(key, 0.0) + push / h


# --- Holding on ---

## How far from its middle a part can be held: on the flesh of whoever lies there.
static func skin_of(on: BseAthlete, part: int) -> float:
	return on.thick[part] + FLESH[part] * smoothstep(0.0, FLESH_IN, on.fallen_for())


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
		var gap := spot.distance_to(a.lerp(b, share)) - skin_of(on, part) - 0.045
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


## A hand that slides along somebody gets from one part of him to the next: from one thigh round the other one. It holds what it lies on.
func slides_on(hold: Hold, parts: Array[int]) -> void:
	var spot := hold.man.x[7 + hold.hand]
	var on := hold.on
	var best := spot.distance_to(on.x[BseAthlete.PARTS[hold.part * 2]].lerp(on.x[BseAthlete.PARTS[hold.part * 2 + 1]], hold.at)) - skin_of(on, hold.part) - 0.01
	for part in parts:
		if part == hold.part:
			continue
		var a := on.x[BseAthlete.PARTS[part * 2]]
		var b := on.x[BseAthlete.PARTS[part * 2 + 1]]
		var share := clampf((spot - a).dot(b - a) / maxf((b - a).length_squared(), 0.0001), 0, 1)
		var gap := spot.distance_to(a.lerp(b, share)) - skin_of(on, part)
		if gap < best:
			best = gap
			hold.part = part
			hold.at = share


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


## A hand that far from what it held, in metres beyond its reach, holds nothing any more.
const LETS_GO := 0.08
func _out_of_reach(hold: Hold) -> bool:
	var a := hold.on.x[BseAthlete.PARTS[hold.part * 2]]
	var b := hold.on.x[BseAthlete.PARTS[hold.part * 2 + 1]]
	return hold.man.x[7 + hold.hand].distance_to(a.lerp(b, hold.at)) > skin_of(hold.on, hold.part) + 0.06 + LETS_GO


func _keep(hold: Hold, h: float) -> void:
	var i := 7 + hold.hand
	var k := BseAthlete.PARTS[hold.part * 2]
	var l := BseAthlete.PARTS[hold.part * 2 + 1]
	var u := hold.at
	var man := hold.man
	var on := hold.on
	var way := on.x[k].lerp(on.x[l], u) - man.x[i]
	var far := way.length()
	var most := skin_of(on, hold.part) + 0.06
	hold.pull = 0.0
	if far <= most:
		return
	var free := man.light[i] + (1.0 - u) * (1.0 - u) * on.light[k] + u * u * on.light[l]
	var by := (far - most) / free
	hold.pull = by / (h * h)
	# What a hand can pull it can pull once within a step, however often the sums go round.
	by = minf(by, maxf(hold.most * h * h - hold.spent, 0.0))
	hold.spent += by
	var push := way / far * by
	if push.y < 0.0:
		push.y *= hold.lifts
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


## Who has his arms round somebody bends them: his shoulders come to the part he holds, and that part to them.
func pull_in(man: BseAthlete, on: BseAthlete, part: int, most: float, bows := false) -> void:
	var clinch := Clinch.new()
	clinch.bows = bows
	clinch.man = man
	clinch.on = on
	clinch.part = part
	clinch.most = most
	var a := on.x[BseAthlete.PARTS[part * 2]]
	var b := on.x[BseAthlete.PARTS[part * 2 + 1]]
	clinch.at = clampf((man.x[1] - a).dot(b - a) / maxf((b - a).length_squared(), 0.0001), 0.0, 1.0)
	clinches.append(clinch)


func _pulls_in(clinch: Clinch, h: float) -> void:
	var man := clinch.man
	var on := clinch.on
	var k := BseAthlete.PARTS[clinch.part * 2]
	var l := BseAthlete.PARTS[clinch.part * 2 + 1]
	var u := clinch.at
	var way := on.x[k].lerp(on.x[l], u) - man.x[1]
	var far := way.length()
	var near := on.thick[clinch.part] + man.thick[0]
	if far <= near:
		return
	# The whole trunk comes along, chest and hips, so that it pulls him and not only bends him.
	var mine := man.light[1] if clinch.bows else (man.light[1] + man.light[9] * 0.25 + man.light[10] * 0.25) / 2.25
	var free := mine + (1.0 - u) * (1.0 - u) * on.light[k] + u * u * on.light[l]
	var by := minf((far - near) * PULLS_BY * h / free, maxf(clinch.most * h * h - clinch.spent, 0.0))
	clinch.spent += by
	var push := way / far * by
	# Squeezing brings two men together, it doesn't carry one of them.
	if clinch.bows:
		man.x[1] += push * man.light[1]
		# What pulls the one down on him doesn't hold the other one up: he already lies on him with the rest of his weight.
		push.y = maxf(push.y, 0.0)
		on.x[k] -= push * ((1.0 - u) * on.light[k])
		on.x[l] -= push * (u * on.light[l])
		return
	push.y = maxf(push.y, 0.0)
	man.x[1] += push * 0.5 * man.light[1]
	man.x[9] += push * 0.25 * man.light[9]
	man.x[10] += push * 0.25 * man.light[10]
	on.x[k] -= push * ((1.0 - u) * on.light[k])
	on.x[l] -= push * (u * on.light[l])


## How fast arms close, as a share of the gap a second; an estimate.
const PULLS_BY := 12.0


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
