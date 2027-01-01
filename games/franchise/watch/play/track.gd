class_name ManTrack
extends RefCounted
## Where one man is and what he does all through a play, so that it can be shown again from anywhere and at any speed.

const PUSH := 6.0
const STOP := 7.0
## A slide: over how much ground, how fast he still is when his foot gets to the bag, and how far his legs give then.
const SLIDE := 3.6
const SLIDE_IN := 3.4
const GIVES := 0.40
## A dive: the ground he covers from the last step until he has the ball.
const DIVES := 1.5

var home := Vector3.ZERO
## Ways he goes: { from, to (times), points, far (lengths), fast, at_first, stops, keeps (looks where he looked) }.
var legs: Array[Dictionary] = []
## What he does: { at, move, glove, ball_from, legs }.
var acts: Array[Dictionary] = []
## Where he turns: [time, a spot, or INF for the ball].
var faces: Array = []
## How he stands: [time, name of a still].
var stands: Array = []
var hidden := false
## Steps aside for somebody: [begins, is there, stays until, is back, how far]. A new way starts where he
## stands by then, so it ends the step: [..., over at].
var asides: Array[Array] = []
## Jumps up: [when he leaves the ground, how high his body goes].
var leaps: Array[float] = []
## No longer there from this time on.
var gone := INF


func _init(place := Vector3.ZERO, still := "stand", face := Vector3.INF) -> void:
	home = place
	stands = [[-INF, still]]
	faces = [[-INF, face]]


static func time_for(far: float, fast: float, stops := true, first := 0.0) -> float:
	var up := maxf(fast * fast - first * first, 0.0) / (2.0 * PUSH)
	var down := fast * fast / (2.0 * STOP) if stops else 0.0
	if up + down <= far:
		return (far - up - down) / fast + maxf(fast - first, 0.0) / PUSH + (fast / STOP if stops else 0.0)
	if not stops:
		return (-first + sqrt(first * first + 2.0 * PUSH * far)) / PUSH
	var top := sqrt((2.0 * far * PUSH * STOP + first * first * STOP) / (PUSH + STOP))
	return maxf(top - first, 0.0) / PUSH + top / STOP


## The parts of a way that ends in a slide: how far he runs, how fast he is then, how long that takes, and how long the slide.
static func _slide(far: float, fast: float, first: float, over := SLIDE) -> Array[float]:
	var slides := minf(over, (far - GIVES) * 0.7)
	var runs := maxf(far - GIVES - slides, 0.0)
	var top := minf(fast, sqrt(first * first + 2.0 * PUSH * runs))
	return [runs, top, time_for(runs, fast, false, minf(first, fast)), 2.0 * slides / (top + SLIDE_IN), slides]


func _gone(leg: Dictionary, time: float) -> float:
	var far: float = leg["far"][-1]
	# He doesn't brake before a slide.
	var stops: bool = leg["stops"] and not leg.has("slides")
	if leg.has("slides"):
		var row: Array[float] = leg["slides"]
		if time > row[2]:
			time -= row[2]
			if time < row[3]:
				return row[0] + row[1] * time + 0.5 * (SLIDE_IN - row[1]) / row[3] * time * time
			time = minf(time - row[3], 2.0 * GIVES / SLIDE_IN)
			return far - GIVES + SLIDE_IN * time - 0.5 * SLIDE_IN * SLIDE_IN / (2.0 * GIVES) * time * time
		far = row[0]
	var fast: float = leg["fast"]
	var first: float = minf(leg["first"], fast)
	var down := fast * fast / (2.0 * STOP) if stops else 0.0
	var up := (fast * fast - first * first) / (2.0 * PUSH)
	if up + down > far and stops:
		fast = maxf(sqrt((2.0 * far * PUSH * STOP + first * first * STOP) / (PUSH + STOP)), first)
		up = (fast * fast - first * first) / (2.0 * PUSH)
		down = far - up
	var t_up := (fast - first) / PUSH
	if time < t_up:
		return minf(first * time + 0.5 * PUSH * time * time, far)
	var flat := maxf(far - up - down, 0.0) / fast
	time -= t_up
	if time < flat or not stops:
		return minf(up + fast * time, far)
	time = minf(time - flat, fast / STOP)
	return minf(up + flat * fast + fast * time - 0.5 * STOP * time * time, far)


func _leg_at(time: float) -> Dictionary:
	for i in range(legs.size() - 1, -1, -1):
		if legs[i]["from"] <= time:
			return legs[i]
	return {}


func place(time: float) -> Vector3:
	return _way(time) + _aside(time)


func _aside(time: float) -> Vector3:
	var off := Vector3.ZERO
	for row in asides:
		if time > row[0] and time < row[3] and (row.size() < 6 or time < row[5]):
			off += (row[4] as Vector3) * (smoothstep(row[0], row[1], time) - smoothstep(row[2], row[3], time))
	return off


func _way(time: float) -> Vector3:
	var leg := _leg_at(time)
	if leg.is_empty():
		return home
	return _along(leg, _gone(leg, time - float(leg["from"])))


static func _along(leg: Dictionary, far: float) -> Vector3:
	var lengths: PackedFloat32Array = leg["far"]
	var points: PackedVector3Array = leg["points"]
	var i := clampi(lengths.bsearch(far), 1, lengths.size() - 1)
	return points[i - 1].lerp(points[i], clampf((far - lengths[i - 1]) / maxf(lengths[i] - lengths[i - 1], 0.0001), 0, 1))


func pace(time: float) -> Vector3:
	var step := Vector3.ZERO if asides.is_empty() else (_aside(time + 0.02) - _aside(time - 0.02)) / 0.04
	return _pace(time) + step


func _pace(time: float) -> Vector3:
	var leg := _leg_at(time)
	if leg.is_empty() or leg.has("hop"):
		return Vector3.ZERO
	var gone: float = time - float(leg["from"])
	# Who goes on past the end of this way doesn't slow down for it.
	var on := 0.02
	if not leg["stops"] and gone < float(leg["to"]) - float(leg["from"]):
		on = minf(on, float(leg["to"]) - float(leg["from"]) - gone)
	return (_along(leg, _gone(leg, gone + on)) - _along(leg, _gone(leg, maxf(gone - 0.02, 0.0)))) / maxf(on + minf(gone, 0.02), 0.001)


## A move that carries him on, like a pitch: from now on he stands there. The pose is taken back by as much.
func hop(time: float, by: Vector3) -> void:
	var to := place(time) + by
	legs.append({"from": time, "to": time, "points": PackedVector3Array([to, to + Vector3(0, 0, 0.0001)]), "far": PackedFloat32Array([0.0, 0.0001]), "fast": 1.0, "first": 0.0, "stops": true, "keeps": true, "hop": true})


## Sends him somewhere, over these spots, and tells when he is there.
func go(time: float, over: PackedVector3Array, fast: float, stops := true, keeps := false) -> float:
	var from := place(time)
	var points := PackedVector3Array([from])
	for spot in over:
		points.append(FieldPlan.inside(spot))
	var lengths := PackedFloat32Array([0.0])
	for i in range(1, points.size()):
		lengths.append(lengths[-1] + maxf(points[i].distance_to(points[i - 1]), 0.0001))
	var way := (points[1] - from).normalized()
	var first := clampf(pace(time - 0.03).dot(way), 0.0, fast) if not legs.is_empty() else 0.0
	for row in asides:
		if row[0] < time and time < row[3] and row.size() < 6:
			row.append(time)
	while not legs.is_empty() and legs[-1]["from"] >= time:
		legs.pop_back()
	var took := time_for(lengths[-1], fast, stops, first)
	legs.append({"from": time, "to": time + took, "points": points, "far": lengths, "fast": fast, "first": first, "stops": stops, "keeps": keeps})
	return time + took


## Runs over these spots and slides into the last one. Tells when his foot is there.
## how: "" on his seat, "_pop" up again right away, "_head" with his hands ahead.
func slide(time: float, over: PackedVector3Array, fast: float, how := "") -> float:
	var there := go(time, over, fast, false)
	var leg: Dictionary = legs[-1]
	var row := _slide(leg["far"][-1], fast, leg["first"])
	leg["slides"] = row
	leg["stops"] = true
	there = time + row[2] + row[3]
	leg["to"] = there
	act(there, "slide", {"as": "slide" + how})
	return there


## Runs and dives so that he is there at that moment, as fast as it takes. False when he can't.
func dive(time: float, to: Vector3, fast: float, ready: float) -> bool:
	var far := place(time).distance_to(to)
	var least := fast * 0.5
	var most := fast * 1.12
	var goes := most
	var took := 0.0
	for i in 12:
		var row := _slide(far, goes, 0.0, DIVES)
		took = row[2] + row[3]
		if took > ready - time:
			least = goes
		else:
			most = goes
		goes = (least + most) * 0.5 if i > 0 or took <= ready - time else goes
	if absf(took - (ready - time)) > 0.03 or far < DIVES * 0.8:
		return false
	var there := slide(time, PackedVector3Array([to]), goes)
	acts.pop_back()
	var leg: Dictionary = legs[-1]
	leg["slides"] = _slide(leg["far"][-1], goes, leg["first"], DIVES)
	leg["to"] = time + leg["slides"][2] + leg["slides"][3]
	return there > 0.0


## Goes there without hurry, to be there at that time, or as soon as he can.
func go_by(time: float, to: Vector3, fast: float, ready: float, keeps := false) -> float:
	var far := place(time).distance_to(to)
	if far < 0.15:
		return time
	var low := 0.6
	var high := fast
	for i in 12:
		var mid := (low + high) * 0.5
		if time_for(far, mid) > ready - time:
			low = mid
		else:
			high = mid
	return go(time, PackedVector3Array([to]), high, true, keeps)


func act(at: float, move: String, more := {}) -> void:
	var made := {"at": at, "move": move, "from": Vector3(0, 0, -1)}
	made.merge(more, true)
	acts.append(made)


func face(time: float, spot: Vector3) -> void:
	faces.append([time, spot])


func stand(time: float, still: String) -> void:
	stands.append([time, still])


static func _now(rows: Array, time: float) -> Variant:
	var found: Variant = rows[0][1]
	for row: Array in rows:
		if row[0] <= time:
			found = row[1]
	return found


func still(time: float) -> String:
	return _now(stands, time)


func looks(time: float) -> Vector3:
	return _now(faces, time)


## Runs of bases with rounded corners: from a spot over these bases, the last one the end.
static func bases(from: Vector3, over: Array) -> PackedVector3Array:
	var spots: Array[Vector3] = [from]
	for i in over.size():
		var base: Vector3 = over[i]
		if i < over.size() - 1:
			# He swings out before the bag and cuts its inner corner.
			var into := (base - spots[-1]).normalized()
			var on := ((over[i + 1] as Vector3) - base).normalized()
			spots.append(base - into * 6.0 - on * 1.7)
			spots.append(base)
			spots.append(base + on * 6.0 + into * 1.5)
		else:
			spots.append(base)
	var made := PackedVector3Array()
	for i in range(1, spots.size()):
		var a := spots[maxi(i - 2, 0)]
		var d := spots[mini(i + 1, spots.size() - 1)]
		for k in range(1, 9):
			made.append(spots[i - 1].cubic_interpolate(spots[i], a, d, k / 8.0))
	return made
