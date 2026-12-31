class_name BseFlight
extends RefCounted
## How a loose thing moves: it falls, the air and the ground slow it, and it comes back off whatever it hits. Weight, size, air
## and surfaces are numbers of the sport; the sums are the same for all. Places are (x, height, z) in metres, times in seconds.

const PULL := 9.81


# --- On its way ---

## Where it is after this long, falling, with no air.
static func path(at: Vector3, speed: Vector3, time: float) -> Vector3:
	return at + (speed * time + Vector3(0, -0.5 * PULL * time * time, 0))


## Its speed after this long. `drag` is what the air takes for each (m/s)², `rubs` what the ground takes, in m/s². Without falling.
static func slowed(speed: Vector3, drag: float, rubs: float, time: float) -> Vector3:
	var fast := speed.length()
	if fast <= 0.0:
		return speed
	return speed * maxf(1.0 - (drag * fast + rubs / fast) * time, 0.0)


## How long it is up when it rises this fast from this high.
static func up_time(rise: float, high: float) -> float:
	return (rise + sqrt(maxf(rise * rise + 2.0 * PULL * high, 0.0))) / PULL


# --- Off something ---

## Its speed after it hits something that doesn't move. `out` points out of it, `into` is how fast it went in there, `keep` the
## share that comes back and `rubs` how much it rubs. For things that slide more than they spin.
static func off(speed: Vector3, out: Vector3, into: float, keep: float, rubs: float) -> Vector3:
	speed += out * into * (1.0 + keep)
	var along := speed - out * speed.dot(out)
	var slides := along.length()
	if slides > 0.0:
		speed -= along * minf(rubs * into * (1.0 + keep) / slides, 1.0)
	return speed


## The same for a ball that spins: [speed, spin]. It rubs at its skin, which turns spin into speed and back, until it grips.
## `heavy_rim` says where its weight is: 0.4 for a solid ball, 2/3 for a skin with nothing in it. `grips` is the part of the slide
## that is gone by then; left out it follows from that.
static func off_spinning(speed: Vector3, spin: Vector3, out: Vector3, keep: float, rubs: float, radius: float, heavy_rim: float, grips := 0.0) -> PackedVector3Array:
	var into := speed.dot(out)
	if into >= 0.0:
		return PackedVector3Array([speed, spin])
	if grips <= 0.0:
		grips = 1.0 + 1.0 / heavy_rim
	var along := speed - out * into
	var slide := along + spin.cross(-out * radius)
	var most := rubs * (1.0 + keep) * -into
	var change := (-slide / grips).limit_length(most)
	return PackedVector3Array([along + change - out * into * keep, spin + (-out * radius).cross(change) / (heavy_rim * radius * radius)])


## Off the ground: how high it is (x) and how fast it rises (y) at the end of a step in which it came down at `down` m/s and got
## `under` metres too far. It goes back to the moment it touched, so that slow steps add no height.
static func off_ground(down: float, under: float, keep: float, radius: float) -> Vector2:
	var fell := maxf(down * down - 2.0 * PULL * under, 0.0)
	var made := Vector2(radius + minf(under * keep, 0.1), sqrt(fell) * keep)
	made.y = sqrt(maxf(made.y * made.y - 2.0 * PULL * (made.x - radius), 0.0))
	return made


# --- Working backwards ---

## The speed that takes it from one place to another when it leaves at this angle, in radians.
static func throw(from: Vector3, to: Vector3, angle: float) -> Vector3:
	var gap := to - from
	var flat := Vector3(gap.x, 0, gap.z)
	var far := maxf(flat.length(), 0.01)
	var rise := far * tan(angle) - gap.y
	if rise <= 0.02:
		angle = minf(atan2(gap.y, far) + 0.2, 1.5)
		rise = maxf(far * tan(angle) - gap.y, 0.02)
	var fast := sqrt(PULL * far * far / (2.0 * cos(angle) ** 2 * rise))
	return flat / far * fast * cos(angle) + Vector3(0, fast * sin(angle), 0)


## The speed that takes it there in this time.
static func throw_in(from: Vector3, to: Vector3, time: float) -> Vector3:
	return (to - from) / time + Vector3(0, 0.5 * PULL * time, 0)


## The speed that takes it there in this time against the air, looked at in steps of `part` seconds. Never faster than `most`.
static func throw_against(from: Vector3, to: Vector3, time: float, drag: float, part: float, most: float) -> Vector3:
	var flat := Vector2(to.x - from.x, to.z - from.z)
	var speed := minf((exp(drag * flat.length()) - 1.0) / (drag * time), most)
	# Flying up and down is slowed by the same air. The height at the end grows evenly with the upward speed.
	var ends := Vector2.ZERO
	for i in 2:
		var height := from.y
		var rise := float(i)
		var pace := speed
		var steps := maxi(ceili(time / part), 1)
		var piece := time / steps
		for step in steps:
			var after := rise - (PULL + drag * pace * rise) * piece
			height += (rise + after) / 2.0 * piece
			rise = after
			pace -= drag * pace * pace * piece
		ends[i] = height
	var way := flat.normalized() * speed
	# With hardly any time left, going up counts towards the fastest it may go as well.
	return Vector3(way.x, (to.y - ends[0]) / (ends[1] - ends[0]), way.y).limit_length(most)


## How long it takes through the air.
static func flight_time(distance: float, speed: float, drag: float) -> float:
	return (exp(drag * distance) - 1.0) / (drag * speed)


## How hard to send something sliding or rolling along the ground to cover a distance in this time. Infinite if it can't be done.
static func slide_speed(distance: float, time: float, drag: float, rubs: float) -> float:
	var wave := sqrt(rubs * drag) * time
	var speed := sqrt(rubs / drag) * (exp(drag * distance) - cos(wave)) / sin(wave)
	# Any softer and it would stop on the way.
	return speed if speed >= rubs * time else INF


## How long that takes, or infinity if it stops first.
static func slide_time(distance: float, speed: float, drag: float, rubs: float) -> float:
	var end := (speed * speed + rubs / drag) * exp(-2.0 * drag * distance) - rubs / drag
	if end < 0.0:
		return INF
	var pace := sqrt(drag / rubs)
	return (atan(speed * pace) - atan(sqrt(end) * pace)) / sqrt(rubs * drag)


## And how fast it still is there.
static func slide_end_speed(distance: float, speed: float, drag: float, rubs: float) -> float:
	return sqrt(maxf((speed * speed + rubs / drag) * exp(-2.0 * drag * distance) - rubs / drag, 0.0))
