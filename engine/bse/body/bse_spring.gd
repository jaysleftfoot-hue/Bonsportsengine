class_name BseSpring
extends RefCounted
## A weight on a spring with a damper: a back that is thrown and swings upright, knees that give, arms that come late. It is worked
## out exactly and not in small steps, so it does the same at any number of pictures a second and never runs away.

var at := Vector3.ZERO
var speed := Vector3.ZERO


func reset() -> void:
	at = Vector3.ZERO
	speed = Vector3.ZERO


## stiff is the pull for every metre it is off (per second, per second), damp what every metre per second loses (per second).
func step(target: Vector3, time: float, stiff: float, damp: float) -> Vector3:
	if time <= 0.0 or (speed == Vector3.ZERO and at == target):
		return at
	var half := damp * 0.5
	var off := at - target
	var inside := stiff - half * half
	var fades := exp(-half * time)
	# How it swings (cosine and sine), or creeps when the damper is stronger than the spring.
	var turns := 1.0
	var over := time
	if inside > 0.0001:
		var swings := sqrt(inside)
		turns = cos(swings * time)
		over = sin(swings * time) / swings
	elif inside < -0.0001:
		var creeps := minf(sqrt(-inside), 300.0 / time)
		turns = cosh(creeps * time)
		over = sinh(creeps * time) / creeps
	at = target + (off * turns + (speed + off * half) * over) * fades
	speed = (speed * turns - (speed * half + off * stiff) * over) * fades
	return at


## No further than this from the middle. What it still had that way is gone.
func hold_within(most: float) -> void:
	if at.length() > most:
		var way := at.normalized()
		at = way * most
		speed -= way * maxf(speed.dot(way), 0.0)
