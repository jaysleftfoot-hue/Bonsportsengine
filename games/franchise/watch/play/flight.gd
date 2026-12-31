class_name BallFlight
extends RefCounted
## A baseball in the air and on the ground: drag, the push of its spin, bounces that turn spin into speed, the wall.

const G := 9.81
const WEIGHT := 0.145
const ROUND := 0.0366
const AIR := 1.2
const AREA := PI * ROUND * ROUND
const STEP := 1.0 / 60.0
const BACK_GRASS := 0.45
const BACK_DIRT := 0.54
const RUB := 0.45
const ROLL_GRASS := 0.16
const ROLL_DIRT := 0.09
const FENCE := 2.6

var at := Vector3.ZERO
var speed := Vector3.ZERO
## Radians a second.
var spin := Vector3.ZERO


func _init(from := Vector3.ZERO, with := Vector3.ZERO, whirls := Vector3.ZERO) -> void:
	at = from
	speed = with
	spin = whirls


## Drag and lift: Cd 0.297 + 0.0292 for every 1000 rpm, Cl 1.12 S / (0.583 + 2.333 S).
func _push() -> Vector3:
	var fast := speed.length()
	if fast < 0.05:
		return Vector3(0, -G, 0)
	var way := speed / fast
	var across := spin - way * spin.dot(way)
	var rate := across.length()
	var press := 0.5 * AIR * AREA * fast * fast / WEIGHT
	var made := Vector3(0, -G, 0) - way * (press * (0.297 + 0.279 * spin.length() / 1000.0))
	if rate > 0.1:
		var s := rate * ROUND / fast
		made += (across / rate).cross(way) * (press * 1.12 * s / (0.583 + 2.333 * s))
	return made


func fly(h := STEP) -> void:
	var a := _push()
	var half := speed + a * (h * 0.5)
	at += half * h
	speed += a * h
	spin *= 1.0 - h / 20.0


static func high(spot: Vector3) -> float:
	if absf(spot.x) > 3.0 or absf(spot.z + 17.98) > 3.0:
		return 0.0
	return FieldPlan.mound(Vector2(spot.x, -spot.z) / FieldPlan.FOOT) * FieldPlan.FOOT


static func on_dirt(spot: Vector3) -> bool:
	return Vector2(spot.x, spot.z + 18.4).length() < 28.9 and (absf(spot.x) + absf(spot.z + 19.4) > 18.5 or spot.length() < 4.0)


func _ground(h: float) -> bool:
	var least := high(at) + ROUND
	if at.y > least:
		return false
	var dirt := on_dirt(at)
	at.y = least
	var down := -speed.y
	if down > 0.35:
		var out := (1.0 + (BACK_DIRT if dirt else BACK_GRASS)) * down
		var skin := speed + spin.cross(Vector3(0, -ROUND, 0))
		skin.y = 0.0
		var slides := skin.length()
		var turn := Vector3(0, out, 0)
		if slides > 0.0001:
			turn -= skin / slides * minf(RUB * out, slides / 3.5)
		speed += turn
		spin += Vector3(0, -ROUND, 0).cross(turn) / (0.4 * ROUND * ROUND)
		return true
	speed.y = 0.0
	speed = speed.move_toward(Vector3.ZERO, (ROLL_DIRT if dirt else ROLL_GRASS) * G * h + speed.length() * 0.10 * h)
	spin = Vector3.UP.cross(speed) / ROUND
	return false


## Which stretch of the wall is nearest, looking on from the last one.
static func _wall_near(spot: Vector2, from: int) -> int:
	var many := FieldPlan.wall.size()
	var best := from
	for k in range(-6, 7):
		var i := posmod(from + k, many)
		if FieldPlan.wall[i].distance_squared_to(spot) < FieldPlan.wall[best].distance_squared_to(spot):
			best = i
	return best


## The whole way of a hit ball: { points, lands (index of the first bounce or -1), wall (index), gone (over the fence), fair }.
static func hit(from: Vector3, with: Vector3, whirls: Vector3, long := 7.0) -> Dictionary:
	var ball := BallFlight.new(from, with, whirls)
	var points := PackedVector3Array([from])
	var made := {"lands": -1, "wall": -1, "gone": false}
	var near := -1
	for i in int(long / STEP):
		ball.fly()
		if ball._ground(STEP) and made["lands"] < 0:
			made["lands"] = i + 1
		var spot := Vector2(ball.at.x, ball.at.z)
		if spot.length_squared() > 4900.0 and not made["gone"]:
			near = FieldPlan.nearest(spot) if near < 0 else _wall_near(spot, near)
			var out := FieldPlan.out[near]
			var over := (spot - FieldPlan.wall[near]).dot(out)
			if over > -0.15:
				if ball.at.y > FENCE:
					made["gone"] = true
					made["wall"] = i + 1
				else:
					# Off the pads.
					if made["wall"] < 0:
						made["wall"] = i + 1
					var side := Vector3(out.x, 0, out.y)
					var into := ball.speed.dot(side)
					ball.at -= side * (over + 0.15)
					if into > 0.0:
						ball.speed -= side * into * 1.35
						ball.speed *= 0.8
						ball.spin = Vector3.ZERO
		points.append(ball.at)
		if made["gone"] and ball.at.y < 3.5 or ball.speed.length_squared() < 0.02 and ball.at.y < 0.4:
			break
	made["points"] = points
	made["fair"] = _fair(points, made["lands"], made["gone"])
	return made


static func _fair(points: PackedVector3Array, lands: int, gone: bool) -> bool:
	var spot := points[lands if lands >= 0 and not gone else points.size() - 1]
	if spot.length() < 27.0:
		# Short of the bases what counts is where it passes them.
		for p in points:
			if p.length() > 27.0:
				spot = p
				break
			spot = p
	return -spot.z > absf(spot.x)


## How to throw it so that it passes `to`: { points, time }.
static func thrown(from: Vector3, to: Vector3, fast: float, rpm := 1500.0, side := 0.0) -> Dictionary:
	var made := (to - from).normalized() * fast
	var far := from.distance_to(to)
	var line := (to - from) / far
	var points := PackedVector3Array()
	var time := 0.0
	for round in 6:
		var ball := BallFlight.new(from, made, whirl(made, rpm, side))
		points = PackedVector3Array([from])
		var before := 0.0
		time = 0.0
		while time < 6.0:
			ball.fly()
			var now := (ball.at - from).dot(line)
			if now >= far or ball.at.y < -12.0:
				var share := (far - before) / maxf(now - before, 0.0001)
				time += STEP * clampf(share, 0, 1)
				points.append(ball.at)
				break
			before = now
			time += STEP
			points.append(ball.at)
		var ends := place(points, time)
		if ends.distance_to(to) < 0.01:
			break
		made = (made - (ends - to) / maxf(time, 0.02)).normalized() * fast
	return {"points": points, "time": time}


static func whirl(with: Vector3, rpm: float, side := 0.0) -> Vector3:
	var way := with.normalized()
	return way.cross(Vector3.UP).normalized().rotated(way, side) * (rpm / 60.0 * TAU)


## Where a ball on this way is after so many seconds.
static func place(points: PackedVector3Array, time: float) -> Vector3:
	var step := clampf(time / STEP, 0.0, points.size() - 1.0)
	var i := int(step)
	return points[i] if i >= points.size() - 1 else points[i].lerp(points[i + 1], step - i)
