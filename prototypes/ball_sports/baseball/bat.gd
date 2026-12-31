class_name Bat
extends RefCounted
## A wooden bat as two heavy points that weigh and turn exactly like the real one, held by two hands that pull it. The hands
## go first and the wrists turn it; nothing puts the barrel anywhere.

const LONG := 0.838
const WEIGHT := 0.88
## A 33 inch 35 ounce R161 turns with 0.0460 kg m2 about its middle (Penn State); this one has 31 ounces.
const INERTIA := 0.0408
## Its balance point and where the first heavy point is, from the knob.
const BALANCE := 0.56
const FIRST := 0.06
const REACH := 0.50
const PAST := INERTIA / (WEIGHT * REACH)
## Where the ball comes off best, from the knob: about 6 inches from the end.
const SWEET := LONG - 0.15
const GRIPS: Array[float] = [0.05, 0.145]

var man: Man
var x := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var prev := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var v := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var light := PackedFloat32Array([(REACH + PAST) / (WEIGHT * PAST), (REACH + PAST) / (WEIGHT * REACH)])
var held := true
## The top hand comes off after the ball rather than reach round his own body.
var both := true
var swinging := false
## What the wrists want: a direction and a turning speed about an axis.
var way := Vector3.UP
var turn := Vector3.ZERO
## The strongest twist of both hands, in newton metres. An estimate: see FINDINGS.md.
var wrists := 60.0
var pull := 0.0
## Where the hands take it and how fast that place moves; the strongest pull of both arms and trunk, in newtons (an estimate).
var hands_at := Vector3.INF
var hands_go := Vector3.ZERO
var arms := 1700.0
const GRIP := 0.0975


func place(knob: Vector3, dir: Vector3) -> void:
	x[0] = knob + dir * FIRST
	x[1] = knob + dir * (FIRST + REACH + PAST)
	prev = x.duplicate()
	way = dir


func dir() -> Vector3:
	return (x[1] - x[0]).normalized()


## A point of it, in metres from the knob, and how fast that moves.
func spot(from_knob: float) -> Vector3:
	return x[0].lerp(x[1], (from_knob - FIRST) / (REACH + PAST))


func spot_before(from_knob: float) -> Vector3:
	return prev[0].lerp(prev[1], (from_knob - FIRST) / (REACH + PAST))


func spot_speed(from_knob: float) -> Vector3:
	return v[0].lerp(v[1], (from_knob - FIRST) / (REACH + PAST))


## Half of how thick it is there: handle, taper, barrel.
static func thick(from_knob: float) -> float:
	return lerpf(0.0125, 0.0331, smoothstep(0.33, 0.62, from_knob))


func act(h: float) -> void:
	if held:
		var now := dir()
		var spins := now.cross(v[1] - v[0]) / (REACH + PAST)
		var want := turn + now.cross(way) * (24.0 if turn == Vector3.ZERO else 18.0)
		var change := (want - spins)
		change -= now * change.dot(now)
		change = (change * 0.6).limit_length(wrists / INERTIA * h)
		_turn(change)
		if hands_at.is_finite():
			hands_at += hands_go * h
			var u := (GRIP - FIRST) / (REACH + PAST)
			var free := (1.0 - u) * (1.0 - u) * light[0] + u * u * light[1]
			var push := (((hands_at - spot(GRIP)) * 30.0 + hands_go - spot_speed(GRIP)) * (0.7 / free)).limit_length(arms * h)
			v[0] += push * ((1.0 - u) * light[0])
			v[1] += push * (u * light[1])
		# The other end of the twist goes through him into his feet, which stand far apart. Without feet he turns the other way.
		if not man.on_feet:
			var back := man._eased * (change * -INERTIA)
			for i in Man.POINTS:
				man.v[i] += back.cross(man.x[i] - man.middle)
	for i in 2:
		v[i].y -= Man.G * h
		prev[i] = x[i]
		x[i] += v[i] * h


func _turn(change: Vector3) -> void:
	var middle := x[0].lerp(x[1], REACH / (REACH + PAST))
	for i in 2:
		v[i] += change.cross(x[i] - middle)


func hold(h: float) -> void:
	for round in 3:
		if held:
			for k in (2 if both else 1):
				# The left hand is at the knob of somebody who bats right.
				var i := 7 + k
				var u := (GRIPS[k] - FIRST) / (REACH + PAST)
				var gap := man.x[i] - x[0].lerp(x[1], u)
				var by := gap * (0.2 if k == 1 and swinging else 1.0) / (man.light[i] + (1.0 - u) * (1.0 - u) * light[0] + u * u * light[1])
				man.x[i] -= by * man.light[i]
				x[0] += by * ((1.0 - u) * light[0])
				x[1] += by * (u * light[1])
				pull = by.length() / (h * h)
		var line := x[1] - x[0]
		var by_long := line * ((line.length() - REACH - PAST) / (line.length() * (light[0] + light[1])))
		x[0] += by_long * light[0]
		x[1] -= by_long * light[1]
	_off_bodies()
	if not held:
		for i in 2:
			if x[i].y < 0.03:
				x[i].y = 0.03
				x[i] = Vector3(lerpf(x[i].x, prev[i].x, 0.2), 0.03, lerpf(x[i].z, prev[i].z, 0.2))


## Bat and bodies are solid to each other: his own trunk, head and legs, and whoever stands near.
var men: Array[BseAthlete] = []
var where := ""
var _parts: Array[int] = [0, 1, 2, 3, 8, 9, 10, 11]


func _off_bodies() -> void:
	for one in men:
		if one.middle.distance_squared_to(x[0]) > 5.0:
			continue
		for part in Man.THICK.size():
			if one == man and part not in _parts:
				continue
			var i := Man.PARTS[part * 2]
			var k := Man.PARTS[part * 2 + 1]
			var a := spot(0.0)
			var b := spot(LONG - 0.03)
			var at := BseSolid.nearest(a, b, one.x[i], one.x[k])
			var from_knob := at.x * (LONG - 0.03)
			var way := a.lerp(b, at.x) - one.x[i].lerp(one.x[k], at.y)
			var far := way.length()
			var deep := thick(from_knob) + one.thick[part] - far
			if deep <= 0.0 or far < 0.0001:
				continue
			way /= far
			var u := (from_knob - FIRST) / (REACH + PAST)
			var w := at.y
			var by := deep / ((1.0 - u) * (1.0 - u) * light[0] + u * u * light[1] + (1.0 - w) * (1.0 - w) * one.light[i] + w * w * one.light[k])
			x[0] += way * (by * (1.0 - u) * light[0])
			x[1] += way * (by * u * light[1])
			one.x[i] -= way * (by * (1.0 - w) * one.light[i])
			one.x[k] -= way * (by * w * one.light[k])


## How deep it is inside somebody, for the measurements.
func deep_in(one: Man) -> float:
	var most := 0.0
	if one.middle.distance_squared_to(x[0]) > 5.0:
		return most
	for part in Man.THICK.size():
		if one == man and part not in _parts:
			continue
		var p := one.x[Man.PARTS[part * 2]]
		var q := one.x[Man.PARTS[part * 2 + 1]]
		var at := BseSolid.nearest(spot(0.0), spot(LONG - 0.03), p, q)
		var deep := thick(at.x * (LONG - 0.03)) + one.thick[part] - spot(at.x * (LONG - 0.03)).distance_to(p.lerp(q, at.y))
		if deep > most:
			most = deep
			where = Man.PART_NAMES[part]
	return most


func settle(h: float) -> void:
	for i in 2:
		v[i] = (x[i] - prev[i]) / h


## The ball against the bat within this step, swept. Returns what came of it, or {}.
func meet(ball: Baseball, h: float) -> Dictionary:
	# Handle and barrel are not equally thick: three pieces.
	for piece: Array in [[0.0, 0.36], [0.36, 0.56], [0.56, LONG - 0.02]]:
		var wide := thick((piece[0] + piece[1]) * 0.5 if piece[0] > 0.0 else 0.1)
		if piece[0] > 0.5:
			wide = thick(0.8)
		var a0 := spot_before(piece[0])
		var b0 := spot_before(piece[1])
		var a := spot(piece[0])
		var b := spot(piece[1])
		var share := ball.reaches(a0, b0, a, b, wide)
		if share < 0.0:
			continue
		var p := ball.was.lerp(ball.at, share)
		var a1 := a0.lerp(a, share)
		var b1 := b0.lerp(b, share)
		var u := clampf((p - a1).dot(b1 - a1) / (b1 - a1).length_squared(), 0, 1)
		var from_knob := lerpf(piece[0], piece[1], u)
		var out := (p - a1.lerp(b1, u)).normalized()
		var its := spot_speed(from_knob)
		var w := (from_knob - FIRST) / (REACH + PAST)
		var free := (1.0 - w) * (1.0 - w) * light[0] + w * w * light[1]
		var into := -(ball.speed - its).dot(out)
		if into <= 0.0:
			continue
		var came := ball.speed
		# Measured on wooden bats: 0.54 at 60 mph, 1/895 less for each mph more (arXiv 0803.4357).
		var back := clampf(0.54 - (into * 2.237 - 60.0) / 895.0, 0.35, 0.6)
		var push := ball.meet(out, its, free, back, 0.55)
		ball.at = p + out * 0.001 + ball.speed * (h * (1.0 - share))
		v[0] -= push * ((1.0 - w) * light[0])
		v[1] -= push * (w * light[1])
		return {"from_knob": from_knob, "bat": its.length(), "came": came.length(), "left": ball.speed, "spin": ball.spin.length() / TAU * 60.0, "under": rad_to_deg(asin(clampf(out.y, -1, 1))), "push": push.length()}
	return {}
