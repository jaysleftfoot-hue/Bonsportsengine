class_name BseTurn
extends RefCounted
## Turns a direction after another one without ever changing how fast it turns harder than a muscle can, always the short way round:
## BseFollow for an upper arm, a forearm or anything else that swings from a joint. Directions have a length of one.

var at := Vector3.ZERO
## The axis it turns round, as long as it is fast, in radians per second.
var speed := Vector3.ZERO
var _was := Vector3.ZERO


## It starts anew, wherever the next target is.
func reset() -> void:
	at = Vector3.ZERO


## most is the hardest it may speed up or brake, in radians per second and per second.
func step(target: Vector3, time: float, most: float) -> Vector3:
	if at == Vector3.ZERO:
		at = target
		_was = target
		speed = Vector3.ZERO
		return at
	if time <= 0.0:
		return at
	var behind := _between(at, _was)
	var far := behind.length()
	var wanted := _between(_was, target) / time
	if far > 0.00001:
		wanted += behind / far * minf(far / time, sqrt(1.4 * most * far))
	speed += (wanted - speed).limit_length(most * time)
	var turns := speed.length() * time
	if turns > 0.000001:
		at = at.rotated(speed.normalized(), turns).normalized()
	_was = target
	return at


## The axis from one direction to another, as long as the angle.
static func _between(from: Vector3, to: Vector3) -> Vector3:
	var axis := from.cross(to)
	var long := axis.length()
	if long < 0.000001:
		return Vector3.ZERO
	return axis / long * atan2(long, from.dot(to))
