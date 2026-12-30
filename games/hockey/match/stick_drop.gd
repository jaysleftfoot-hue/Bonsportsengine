class_name StickDrop
extends RefCounted
## Draws a stick on its way out of somebody's hands and back into them. It leaves from the place
## it was drawn at, turns over onto the ice as it falls, and is nowhere but on or above the ice and out of everybody's body.
## When he picks it up it swings up round the fist that has hold of its end. Where it lies is up to the game: see
## DroppedSticks. One for each loose stick, see LooseSticks.

## It takes at least this long to come down, in seconds.
const LEAST := 0.4
## How far its lowest point stays above the ice, in metres, and how thick the shaft is.
const ABOVE := 0.012
const THICK := 0.013
## A stick that somebody lies on is moved out from under him: this fast and this far at most, in m/s and metres.
const PUSHED := 12.0
const MOST := 1.7
const COMES_BACK := 1.5
## How often it looks again whether it is out of everybody.
const TRIES := 4
## A stick that he picks up turns this fast at most, in radians a second.
const TURNS := 11.0

## How it was drawn last.
var _was := Transform3D()
## Falling: how long already and in all, and what it was off at first.
var _time := INF
var _falls := LEAST
var _off := Vector3.ZERO
var _turned := Vector3.ZERO
var _aside := Vector3.ZERO
## Where the game had it last.
var _there := Vector3.INF
## Coming up: how it lay from the fist that took it.
var _took := Transform3D()
var _lifts := false


static func _middle(place: Transform3D, half: float) -> Vector3:
	return place * Vector3(0, half, 0)


static func _around(turn: Quaternion) -> Vector3:
	if turn.w < 0.0:
		turn = -turn
	return turn.get_axis() * turn.get_angle() if turn.get_angle() > 0.0001 else Vector3.ZERO


static func _turn(by: Vector3) -> Quaternion:
	return Quaternion(by.normalized(), by.length()) if by.length() > 0.0001 else Quaternion.IDENTITY


## His hands have let go of it at `from`, and the game has it at `to`. `air` is how long it still flies.
func lets_go(from: Transform3D, to: Transform3D, half: float, air: float) -> void:
	_lifts = false
	_was = from
	_time = 0.0
	_there = Vector3.INF
	_falls = maxf(air, LEAST)
	_aside = Vector3.ZERO
	_off = _middle(from, half) - _middle(to, half)
	_turned = _around((from.basis.orthonormalized() * to.basis.orthonormalized().inverse()).get_rotation_quaternion())


## Where to draw it, when the game has it at `to`.
func falls(to: Transform3D, half: float, blade: float, figures: Array, speed: Vector3, time: float) -> Transform3D:
	var place := to
	# The game moves it out of somebody's way from one step to the next. The picture does that bit by bit.
	var middle := _middle(to, half)
	middle.y = 0.0
	if _there != Vector3.INF:
		_aside -= middle - _there - speed * time
	_there = middle
	if _time < _falls:
		_time += time
		var s := clampf(_time / _falls, 0.0, 1.0)
		var stays := 1.0 + s * s * (2.0 * s - 3.0)
		var turn := _turn(_turned * stays)
		var size := to.basis.get_scale().y
		place.basis = Basis(turn * to.basis.orthonormalized().get_rotation_quaternion()).scaled(Vector3.ONE * size)
		place.origin = _middle(to, half) + _off * stays - place.basis.y * half
	place.origin.y += _sunk(place, half, blade)
	var before := _aside
	_aside *= exp(-COMES_BACK * time)
	for i in TRIES:
		var at := place.translated(_aside)
		var out := _push(at, half, figures)
		var ends := _flat(at, half)
		var off := DroppedSticks.out_of_net(ends[0], ends[1])
		for end in ends:
			off += MatchDirector.inside_rink(end + off, 0.03) - end - off
		out += Vector3(off.x, 0, off.y)
		if out == Vector3.ZERO:
			break
		_aside = (_aside + out).limit_length(MOST)
	_aside = before.move_toward(_aside, PUSHED * time)
	place.origin += _aside
	_was = place
	return place


static func _flat(place: Transform3D, half: float) -> Array[Vector2]:
	var end := place * Vector3(0, half * 2.0, 0)
	return [Vector2(place.origin.x, place.origin.z), Vector2(end.x, end.z)]


static func _sunk(place: Transform3D, half: float, blade: float) -> float:
	var low := minf(place.origin.y, (place * Vector3(0, half * 2.0, 0)).y - blade * maxf(place.basis.orthonormalized().x.y, 0.0))
	return maxf(ABOVE - low, 0.0)


## How far it has to go, along the ice, to be out of the one it is deepest in.
func _push(place: Transform3D, half: float, figures: Array) -> Vector3:
	var from := place.origin
	var to := place * Vector3(0, half * 2.0, 0)
	var was_from := _was.origin
	var was_to := _was * Vector3(0, half * 2.0, 0)
	var middle := (from + to) * 0.5
	var most := 0.0
	var out := Vector3.ZERO
	for figure: SkaterFigure in figures:
		if not figure.visible or figure.position.distance_squared_to(Vector3(middle.x, figure.position.y, middle.z)) > 4.0:
			continue
		var there := figure.skeleton().global_transform
		for part: Array in figure._outline:
			# Where they are by the time it is drawn, going on the way they went.
			var a: Vector3 = there * (part[0] + part[3])
			var b: Vector3 = there * (part[1] + part[4])
			var near := Geometry3D.get_closest_points_between_segments(from, to, a, b)
			var before := Geometry3D.get_closest_points_between_segments(was_from, was_to, there * (part[0] as Vector3), there * (part[1] as Vector3))
			var came := before[0] - before[1]
			var goes := near[0] - near[1]
			if came.dot(goes) < 0.0 and goes.length() < 0.35 and came.length() < 0.35 and came.length() > 0.02:
				# It would have come out on his other side: back to where it was.
				var back := Vector3(came.x, 0, came.z).normalized()
				var by := goes.length() + 0.08
				if by > most:
					most = by
					out = back
				continue
			var thick: Vector2 = part[2]
			var deep := lerpf(thick.x, thick.y, near[1].distance_to(a) / maxf(a.distance_to(b), 0.01)) * SolidBodies.FIRM + THICK - near[0].distance_to(near[1])
			if deep > most:
				most = deep
				var way := near[0] - near[1]
				way.y = 0.0
				if way.length() < 0.02:
					way = middle - there.origin
					way.y = 0.0
				out = way.normalized()
	return out * most


## He has hold of its end: from here it goes up with his fist, and comes round to how he holds it as `share` goes to 1.
func comes_up(held: Transform3D, fist: Vector3, share: float, figure: SkaterFigure, figures: Array, time: float) -> Transform3D:
	if not _lifts:
		_lifts = true
		_took = Transform3D(_was.basis, _was.origin - fist)
	var eased := smoothstep(0.0, 1.0, share)
	var size := held.basis.get_scale().y
	# Round him with the blade low, and not over his head: which way it goes and how steep it is change each for itself.
	var from := _way(_took.basis.y)
	var to := _way(held.basis.y)
	var round_him := angle_difference(from.x, to.x)
	var himself := figure.position - fist
	if absf(round_him) > 1.0:
		var there := angle_difference(from.x, atan2(himself.x, himself.z))
		if there * round_him > 0.0 and absf(there) < absf(round_him):
			round_him -= TAU * signf(round_him)
	# His hand goes up first, and the blade drags along the ice behind it.
	var slopes := -asin(clampf((fist.y - ABOVE) / LiveSticks.LONG, -0.2, 0.95))
	var frame := _frame(Vector2(from.x + round_him * eased, lerpf(slopes, to.y, eased * eased)))
	var rolls := (_frame(from).inverse() * _took.basis.orthonormalized()).get_rotation_quaternion().slerp((_frame(to).inverse() * held.basis.orthonormalized()).get_rotation_quaternion(), eased)
	var turn := frame * Basis(rolls)
	# What it is off the fist at first is off the end of the stick: the hand closes on it.
	var on_it := (_took.basis.orthonormalized().inverse() * _took.origin).lerp(held.basis.orthonormalized().inverse() * (held.origin - fist), eased)
	var place := Transform3D(turn.scaled(Vector3.ONE * size), fist + turn * on_it)
	var end := place * Vector3(0, LiveSticks.LONG, 0) - fist
	if fist.y + end.y < ABOVE and end.length() > 0.2 and fist.y > ABOVE:
		# The blade stays on the ice until his hand is high enough.
		var flat := Vector3(end.x, 0, end.z)
		if flat.length() < 0.2:
			var was := _was.basis.y
			flat = Vector3(was.x, 0, was.z)
		var goes := flat.normalized() * sqrt(maxf(end.length_squared() - pow(fist.y - ABOVE, 2.0), 0.0)) + Vector3.DOWN * (fist.y - ABOVE)
		place = _swung(place, fist, end, goes)
	# Round himself and not through him, and through nobody and nothing else.
	var tries := place
	var least := INF
	for i in TRIES + 2:
		var out := _push(tries, LiveSticks.LONG * 0.5, figures) * 2.0
		var ends := _flat(tries, LiveSticks.LONG * 0.5)
		var off := MatchDirector.inside_rink(ends[1], 0.05) - ends[1] + DroppedSticks.out_of_net(ends[0], ends[1])
		out += Vector3(off.x, 0, off.y) * 1.2
		if out.length() < least:
			least = out.length()
			place = tries
		if out == Vector3.ZERO:
			break
		end = tries * Vector3(0, LiveSticks.LONG, 0) - fist
		var goes := (end + out).normalized() * end.length()
		if fist.y + goes.y < ABOVE and fist.y > ABOVE:
			# Not into the ice for it.
			var flat := Vector3(goes.x, 0, goes.z).normalized()
			goes = flat * sqrt(maxf(end.length_squared() - pow(fist.y - ABOVE, 2.0), 0.0)) + Vector3.DOWN * (fist.y - ABOVE)
		tries = _swung(tries, fist, end, goes)
	var last := _was.basis.orthonormalized().get_rotation_quaternion()
	var now := place.basis.orthonormalized().get_rotation_quaternion()
	var angle := last.angle_to(now)
	if angle > TURNS * time:
		var by := Basis(last.slerp(now, TURNS * time / angle) * now.inverse())
		place = Transform3D(by * place.basis, fist + by * (place.origin - fist))
	_was = place
	return place


## Turned round his fist, from where its other end is to where that should be.
static func _swung(place: Transform3D, fist: Vector3, end: Vector3, goes: Vector3) -> Transform3D:
	if end.length() < 0.01 or goes.length() < 0.01 or end.normalized().dot(goes.normalized()) < -0.99:
		return place
	var by := Basis(Quaternion(end.normalized(), goes.normalized()))
	return Transform3D(by * place.basis, fist + by * (place.origin - fist))


## Which way something points along the ice, and how steeply up.
static func _way(along: Vector3) -> Vector2:
	return Vector2(atan2(along.x, along.z), atan2(along.y, Vector2(along.x, along.z).length()))


static func _frame(way: Vector2) -> Basis:
	return Basis(Vector3.UP, way.x) * Basis(Vector3.RIGHT, -way.y)
