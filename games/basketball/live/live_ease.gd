class_name LiveEase
extends RefCounted
## Takes the jumps out of a movement without making it late. Whatever changes faster than a muscle can is put aside and fades out.

var out := Vector3.ZERO
var _off := Vector3.ZERO
var _off_speed := Vector3.ZERO
var _was := Vector3.ZERO
var _speed := Vector3.ZERO
var _begun := false


## most is the hardest it may speed up, and quick how fast a jump fades (both per second).
func step(target: Vector3, time: float, most: float, quick: float) -> Vector3:
	if not _begun:
		_begun = true
		_was = target
		out = target
		return out
	if time <= 0.0:
		return out
	var push := (target - _was) / time - _speed
	var can := push.limit_length(most * time)
	_off -= (push - can) * time
	_speed += can
	_was = target
	var pull := _off_speed + _off * quick
	var left := exp(-quick * time)
	_off = (_off + pull * time) * left
	_off_speed = (_off_speed - pull * quick * time) * left
	out = target + _off
	return out
