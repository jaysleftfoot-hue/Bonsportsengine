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


## most is the hardest it may speed up or brake, per second and per second.
func step(target: Vector3, time: float, most: float) -> Vector3:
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
		wanted += behind / far * minf(far / time, sqrt(1.4 * most * far))
	speed += (wanted - speed).limit_length(most * time)
	at += speed * time
	_was = target
	return at
