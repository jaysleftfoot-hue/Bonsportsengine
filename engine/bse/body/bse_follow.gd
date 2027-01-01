class_name BseFollow
extends RefCounted
## Goes after something without ever changing its pace faster than a muscle can. As long as the thing itself moves like a body does it
## is right on it. After a jump it speeds up, brakes in time and is on it again.

var at := Vector3.ZERO
var speed := Vector3.ZERO
var _was := Vector3.ZERO
var _begun := false


## It starts anew, wherever the next target is.
func reset() -> void:
	_begun = false


## most is the hardest it may speed up or brake, per second and per second. Something on a limb `reach` long that begins at `middle`
## brakes before the limb is straight, and doesn't fly on past it. Nor does it cut closer to `middle` than `nearest`: it goes round.
func step(target: Vector3, time: float, most: float, middle := Vector3.ZERO, reach := INF, nearest := 0.0) -> Vector3:
	if not _begun:
		_begun = true
		at = target
		_was = target
		speed = Vector3.ZERO
		return at
	if time <= 0.0:
		return at
	var behind := _was - at
	var far := behind.length()
	var wanted := (target - _was) / time
	if far > 0.00001:
		# What it follows may stop any moment, so it doesn't add that pace to its own in full, or it would fly past.
		var to := behind / far
		var goes := wanted.dot(to)
		var closes := sqrt(1.4 * most * far)
		if goes > 0.0:
			closes = sqrt(goes * goes + closes * closes) - goes
		wanted += to * minf(far / time, closes)
	if reach < INF:
		var out := at - middle
		var room := reach - out.length()
		var way := out.normalized()
		var outward := wanted.dot(way)
		var least := sqrt(1.4 * most * room) if room > 0.0 else maxf(room / time, -sqrt(-1.4 * most * room))
		if outward > least:
			wanted += way * (least - outward)
		room = out.length() - nearest
		least = -sqrt(1.4 * most * room) if room > 0.0 else 0.0
		outward = wanted.dot(way)
		if outward < least:
			wanted += way * (least - outward)
	speed += (wanted - speed).limit_length(most * time)
	at += speed * time
	if nearest > 0.0 and at.distance_to(middle) < nearest:
		var off := (at - middle).normalized()
		at = middle + off * nearest
		speed -= off * minf(speed.dot(off), 0.0)
	_was = target
	return at


## Something solid is in the way: it goes no further than here, and no more against `out`.
func stop_at(here: Vector3, out: Vector3) -> void:
	at = here
	speed -= out * minf(speed.dot(out), 0.0)
