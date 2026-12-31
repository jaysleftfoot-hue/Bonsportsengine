class_name Crowd
extends RefCounted
## Everybody on the field and what they do to each other: solid parts that can't go through each other, hands that hold on, and
## the ground. One tick is cut into short steps; every step moves all, then puts right what overlaps, and what that changed is
## the new speed. So a collision passes on exactly as much push as it takes, and both sides feel the same.

## Hands that hold somebody: { man, hand, on, part, at, most, torn }.
class Hold:
	var man: Man
	var hand := 0
	var on: Man
	var part := 0
	var at := 0.5
	## The hardest pull it takes, in newtons, and the pull right now.
	var most := 900.0
	var pull := 0.0
	## The pull over the last twentieth of a second: fingers slip open, they don't snap at a single jolt.
	var steady := 0.0

const STEPS := 4
const ROUNDS := 2
## How hard bodies in cloth rub on each other, and how long feet and bodies hold on turf.
const RUB := 0.45

var men: Array[Man] = []
var holds: Array[Hold] = []
## Things in hands that weigh something, such as a bat: act(h), hold(h) and settle(h).
var things: Array = []
## Cleats on turf hold more than their load; an estimate. Shoes that turn are not modelled.
var grip := 1.3
var rough := 0.75
var now := 0.0
## Newton seconds passed between two men in the last tick: "low id/high id" -> how much.
var pushes := {}
## The strongest single meeting so far.
var hardest := 0.0
var torn := 0
var _pairs: Array[PackedInt32Array] = []
var _own := PackedInt32Array([6, 0, 7, 0, 10, 11, 6, 7, 6, 8, 7, 9, 8, 9])
## Where the time went, in microseconds: poses, muscles, bones, contacts.
var cost := PackedFloat64Array([0, 0, 0, 0])


func add(man: Man) -> Man:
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
	for man in men:
		man.make_pose(step)
	_find(step)
	var h := step / STEPS
	cost[0] += Time.get_ticks_usec() - t
	for s in STEPS:
		t = Time.get_ticks_usec()
		for man in men:
			man.act(h, grip)
			man.move(h)
		for thing in things:
			thing.act(h)
		cost[1] += Time.get_ticks_usec() - t
		for r in ROUNDS:
			t = Time.get_ticks_usec()
			for man in men:
				man.hold()
				man.limit()
			for thing in things:
				thing.hold(h)
			cost[2] += Time.get_ticks_usec() - t
			t = Time.get_ticks_usec()
			for hold in holds:
				_keep(hold, h)
			_part(h)
			for man in men:
				man.land(rough)
			cost[3] += Time.get_ticks_usec() - t
		for man in men:
			man.settle(h)
		for thing in things:
			thing.settle(h)
		for i in range(holds.size() - 1, -1, -1):
			holds[i].steady = lerpf(holds[i].steady, holds[i].pull, minf(h * 20.0, 1.0))
			if holds[i].steady > holds[i].most:
				holds.remove_at(i)
				torn += 1
		if extra.is_valid():
			extra.call(h)
	now += step
	for man in men:
		man.check_fall(now, step)
	for i in range(holds.size() - 1, -1, -1):
		if holds[i].man.limp and holds[i].man.down_at < now - 4.0:
			holds.remove_at(i)


## Parts that could touch within this tick.
func _find(step: float) -> void:
	_pairs.clear()
	for i in men.size():
		for k in range(i + 1, men.size()):
			var one := men[i]
			var two := men[k]
			var near := one.middle.distance_to(two.middle)
			if near > 2.6 * (one.size + two.size) * 0.5 + (one.speed - two.speed).length() * step:
				continue
			var margin := 0.05 + (one.speed - two.speed).length() * step
			for a in Man.THICK.size():
				var a1 := one.x[Man.PARTS[a * 2]]
				var a2 := one.x[Man.PARTS[a * 2 + 1]]
				var am := (a1 + a2) * 0.5
				var ar := a1.distance_to(a2) * 0.5 + one.thick[a] + margin
				for b in Man.THICK.size():
					var b1 := two.x[Man.PARTS[b * 2]]
					var b2 := two.x[Man.PARTS[b * 2 + 1]]
					var most := ar + b1.distance_to(b2) * 0.5 + two.thick[b]
					if am.distance_squared_to((b1 + b2) * 0.5) < most * most:
						_pairs.append(PackedInt32Array([i, a, k, b]))


func _part(h: float) -> void:
	for pair in _pairs:
		_meet(men[pair[0]], pair[1], men[pair[2]], pair[3], h)
	for man in men:
		for k in range(0, _own.size(), 2):
			_meet(man, _own[k], man, _own[k + 1], h)


func _meet(one: Man, a: int, two: Man, b: int, h: float) -> void:
	var i := Man.PARTS[a * 2]
	var j := Man.PARTS[a * 2 + 1]
	var k := Man.PARTS[b * 2]
	var l := Man.PARTS[b * 2 + 1]
	var p := one.x[i]
	var q := one.x[j]
	var r := two.x[k]
	var s := two.x[l]
	var at := nearest(p, q, r, s)
	var u := at.x
	var w := at.y
	var way := r.lerp(s, w) - p.lerp(q, u)
	var far := way.length()
	var deep := one.thick[a] + two.thick[b] - far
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
		pushes[key] = pushes.get(key, 0.0) + push / h
		hardest = maxf(hardest, pushes[key])


## Where two lines come nearest: the share along the first and along the second.
static func nearest(p: Vector3, q: Vector3, r: Vector3, s: Vector3) -> Vector2:
	var d1 := q - p
	var d2 := s - r
	var c := p - r
	var a := d1.dot(d1)
	var e := d2.dot(d2)
	var f := d2.dot(c)
	if a < 0.000001:
		return Vector2(0, clampf(f / e, 0, 1) if e > 0.000001 else 0.0)
	var g := d1.dot(c)
	if e < 0.000001:
		return Vector2(clampf(-g / a, 0, 1), 0)
	var b := d1.dot(d2)
	var den := a * e - b * b
	var u := clampf((b * f - g * e) / den, 0, 1) if den > 0.0000001 else 0.5
	var w := (b * u + f) / e
	if w < 0.0:
		w = 0.0
		u = clampf(-g / a, 0, 1)
	elif w > 1.0:
		w = 1.0
		u = clampf((b - g) / a, 0, 1)
	return Vector2(u, w)


# --- Holding on ---

## A hand takes hold of a part, if it is there. `most` is how hard one can pull before it comes off, in newtons.
func take_hold(man: Man, hand: int, on: Man, most: float, parts: Array[int], reach := 0.10) -> bool:
	for hold in holds:
		if hold.man == man and hold.hand == hand:
			return true
	var spot := man.x[7 + hand]
	var best := reach
	var found := -1
	var at := 0.0
	for part in parts:
		var a := on.x[Man.PARTS[part * 2]]
		var b := on.x[Man.PARTS[part * 2 + 1]]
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
	holds.append(made)
	return true


func held(man: Man) -> int:
	var count := 0
	for hold in holds:
		count += int(hold.on == man)
	return count


func _keep(hold: Hold, h: float) -> void:
	var i := 7 + hold.hand
	var k := Man.PARTS[hold.part * 2]
	var l := Man.PARTS[hold.part * 2 + 1]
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
			for a in Man.THICK.size():
				for b in Man.THICK.size():
					var p := one.x[Man.PARTS[a * 2]]
					var q := one.x[Man.PARTS[a * 2 + 1]]
					var r := two.x[Man.PARTS[b * 2]]
					var s := two.x[Man.PARTS[b * 2 + 1]]
					var at := nearest(p, q, r, s)
					var deep := one.thick[a] + two.thick[b] - p.lerp(q, at.x).distance_to(r.lerp(s, at.y))
					if deep > worst["deep"]:
						worst = {"deep": deep, "what": "%s %s / %s %s" % [one.place, Man.PART_NAMES[a], two.place, Man.PART_NAMES[b]]}
	return worst


## Total momentum, for checking that nobody is pushed by nothing.
func momentum() -> Vector3:
	var sum := Vector3.ZERO
	for man in men:
		for i in Man.POINTS:
			sum += man.v[i] * man.mass[i]
	return sum
