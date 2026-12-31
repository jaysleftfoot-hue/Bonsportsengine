class_name BallFlight
extends RefCounted
## The ball of a live game: where it is, how fast it goes and how it spins. It falls, bounces off the floor, the glass, the rim
## and bodies, and is slowed by the net. Nothing here knows who shot it or whether it should go in.
## BSE: the sums are the engine's (BseFlight), the same ones hockey uses. What is here is the ball and the basket.

const R := Ball.RADIUS
const PULL := BseFlight.PULL
const RING := Basket.RIM + Basket.STEEL
const RIM_Y := Basket.HEIGHT - Basket.STEEL
const HOOP_X := Court.LONG / 2.0 - Court.HOOP_IN
const GLASS_X := HOOP_X + Basket.GLASS
## How much of the speed comes back from the floor, the rim and the glass.
const FLOOR := 0.785
const IRON := 0.52
const BOARD := 0.66
## How well the ball grips what it hits.
const GRIP := 0.35
## Rolling on the floor, in m/s².
const ROLL := 0.6
const FINE := 1.0 / 240.0
## Everything within this distance of a hoop is worked out in finer steps.
const NEAR := 1.6

var at := Vector3(0, 1, 0)
var speed := Vector3.ZERO
var spin := Vector3.ZERO
## What it touched in the last step: "floor", "rim", "glass", and "in" with the side of the hoop it fell through (0 is at -x).
var touched: Array[String] = []
var through := -1
var _above: Array[bool] = [false, false]


func move(time: float) -> void:
	touched.clear()
	through = -1
	var close := absf(absf(at.x) - HOOP_X) < NEAR + absf(speed.x) * time and absf(at.z) < NEAR + absf(speed.z) * time and at.y + absf(speed.y) * time > 2.0
	var steps := ceili(time / FINE) if close else 1
	for i in steps:
		_step(time / steps, close)


func _step(time: float, close: bool) -> void:
	at = BseFlight.path(at, speed, time)
	speed.y -= PULL * time
	if at.y < R and speed.y < 0.0:
		_floor()
	if close:
		for side in 2:
			_hoop(side, time)


func _floor() -> void:
	var down := -speed.y
	var under := R - at.y
	at.y = R
	if down < 0.45:
		speed.y = 0.0
		var flat := Vector2(speed.x, speed.z)
		flat = flat.move_toward(Vector2.ZERO, ROLL * 0.033)
		speed = Vector3(flat.x, 0, flat.y)
		spin = Vector3(speed.z, 0, -speed.x) / R
		return
	_bounce(Vector3.UP, FLOOR)
	var up := BseFlight.off_ground(down, under, FLOOR, R)
	at.y = up.x
	speed.y = up.y
	_touch("floor")


func _touch(what: String) -> void:
	if not what in touched:
		touched.append(what)


## Turns the ball's speed round at a surface that points along `out`. The spin changes with it, as on a real ball.
func _bounce(out: Vector3, back: float) -> void:
	# It stops sliding once two and a half parts of the slide are gone, as a ball with nothing in it does.
	var after := BseFlight.off_spinning(speed, spin, out, back, GRIP, R, 0.6, 2.5)
	speed = after[0]
	spin = after[1]


func _hoop(side: int, time: float) -> void:
	var way := -1.0 if side == 0 else 1.0
	var x := at.x * way
	# The glass, from the front or the back, with its edges.
	var low := Basket.HEIGHT - 6 * Build.INCH
	var near := Vector3(clampf(x, GLASS_X, GLASS_X + 0.05), clampf(at.y, low, low + Basket.BOARD.y), clampf(at.z, -Basket.BOARD.x / 2.0, Basket.BOARD.x / 2.0))
	var gap := Vector3(x, at.y, at.z) - near
	var far := gap.length()
	if far < R and far > 0.0001:
		var out := gap / far
		out.x *= way
		at += out * (R - far)
		if speed.dot(out) < 0.0:
			_bounce(out, BOARD)
			_touch("glass")
	# The rim is a ring of steel.
	var off := Vector3(at.x - HOOP_X * way, at.y - RIM_Y, at.z)
	var flat := Vector2(off.x, off.z)
	var wide := flat.length()
	if wide > 0.0001 and absf(off.y) < 0.2 and wide < 0.45:
		var ring := Vector3(flat.x / wide * RING, 0, flat.y / wide * RING)
		var from := off - ring
		var deep := from.length()
		if deep < R + Basket.STEEL:
			var out := from / deep
			at += out * (R + Basket.STEEL - deep)
			if speed.dot(out) < 0.0:
				_bounce(out, IRON)
				_touch("rim")
	# The net slows it and keeps it in the middle.
	if wide < RING and off.y < -0.05 and off.y > -0.5:
		speed.x -= (speed.x * 8.0 + off.x * 60.0) * time
		speed.z -= (speed.z * 8.0 + off.z * 60.0) * time
		speed.y -= minf(speed.y, 0.0) * 2.6 * time
	if off.y > 0.0 and wide < RING:
		_above[side] = true
	elif wide > RING + 0.05 and off.y < 0.0:
		_above[side] = false
	elif off.y < -0.1 and wide < RING and _above[side]:
		_above[side] = false
		through = side
		_touch("in")


## The speed that takes a ball from one place to another at this angle, in radians.
static func throw(from: Vector3, to: Vector3, angle: float) -> Vector3:
	return BseFlight.throw(from, to, angle)


## The speed that takes it there in this time.
static func throw_in(from: Vector3, to: Vector3, time: float) -> Vector3:
	return BseFlight.throw_in(from, to, time)


static func hoop(side: int) -> Vector3:
	return Vector3(HOOP_X * (-1.0 if side == 0 else 1.0), Basket.HEIGHT, 0)


## Where a ball that nobody touches will be after this long, without its bounces off the rim.
func ahead(time: float) -> Vector3:
	var place := at + speed * time
	place.y -= 0.5 * PULL * time * time
	if place.y >= R:
		return place
	# After one bounce.
	var fall := BseFlight.up_time(speed.y, at.y - R)
	var up := absf(speed.y - PULL * fall) * FLOOR
	var rest := time - fall
	place.y = maxf(R + up * rest - 0.5 * PULL * rest * rest, R)
	return place
