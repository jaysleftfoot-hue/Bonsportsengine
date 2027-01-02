class_name LiveWrist
extends BseFollow
## A wrist that goes after the swing of its arm and knows where that swing ends. The arm gets there at full pace and stops; without
## this the hand flew on past a ball he brings down, and came back to it a fifth of a second late.

## It may be this much faster, in metres a second: as fast as the place itself moves, which may stop any moment.
const SPARE := 2.0

## Where the hand is going in the end. INF when nobody knows.
var ends := Vector3.INF
## How late it is for that, 0 to 1. A late hand is no stronger: it takes the straight way there and brakes as late as it can.
var late := 0.0
var _ended := Vector3.INF


func reset() -> void:
	super()
	_ended = Vector3.INF


func step(target: Vector3, time: float, most: float, middle := Vector3.ZERO, reach := INF, nearest := 0.0) -> Vector3:
	if time <= 0.0 or not _begun or not ends.is_finite() or not _ended.is_finite():
		_ended = ends
		return super(target, time, most, middle, reach, nearest)
	var ending := (ends - _ended) / time
	_ended = ends
	var had := speed
	super(target, time, most, middle, reach, nearest)
	var to := ends - at
	var far := to.length()
	if far > 0.0001:
		# As fast as it may be and still brake in time, seen from where it is going.
		to /= far
		var fastest := clampf(ending.dot(to), 0.0, SPARE) + sqrt(1.4 * most * far)
		var over := speed.dot(to) - fastest
		if over > 0.0:
			var slower := had + (speed - to * over - had).limit_length(most * time)
			at += (slower - speed) * time
			speed = slower
	if late > 0.0 and far > 0.0001:
		var wanted := ending + to * minf(far / time, sqrt(1.8 * most * far))
		var sooner := had + (wanted - had).limit_length(most * time)
		at += (sooner - speed) * (time * late)
		speed = speed.lerp(sooner, late)
	return at
