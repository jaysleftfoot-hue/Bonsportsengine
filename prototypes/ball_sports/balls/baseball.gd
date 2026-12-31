class_name Baseball
extends BseBall
## A baseball. How it flies, bounces and meets a bat or a glove is the shared engine's (BseBall); its numbers are here.

const WEIGHT := 0.145
const ROUND := 0.0366
## Turf and dirt: how much comes back at 25 degrees and 40 m/s, measured on infields 0.4 to 0.6, dirt more than grass.
const BACK_GRASS := 0.45
const BACK_DIRT := 0.54
## How it rubs, and how much rolling costs, as a share of its weight. Estimates.
const RUB := 0.45
const ROLL_GRASS := 0.16
const ROLL_DIRT := 0.09

var bounces := 0
var landed := Vector3.INF
var rolls := false
## For the measurements: whether meetings are swept or only looked at where the ball ends up.
var swept := true
var hits: Array[String] = []


## Drag and lift as Nathan's trajectory calculator has them, from memory: Cd 0.297 + 0.0292 for 1000 rpm, Cl 1.12 S / (0.583 + 2.333 S).
func _init() -> void:
	weight = WEIGHT
	radius = ROUND
	drag = 0.297
	drag_spin = 0.0292
	lift = 1.12
	lift_starts = 0.583
	lift_ends = 2.333


func throw_it(from: Vector3, with: Vector3, whirl: Vector3) -> void:
	at = from
	was = from
	speed = with
	spin = whirl
	bounces = 0
	landed = Vector3.INF
	rolls = false


## The ground. `dirt` says whether a place is dirt.
func ground(h: float, dirt: Callable) -> void:
	if at.y > ROUND:
		rolls = false
		return
	var on_dirt: bool = dirt.call(at)
	at.y = ROUND
	if not landed.is_finite():
		landed = at
	var down := -speed.y
	if down > 0.35:
		bounces += 1
		meet(Vector3.UP, Vector3.ZERO, 0.0, BACK_DIRT if on_dirt else BACK_GRASS, RUB)
		return
	# It rolls: grass and dirt hold it back a little.
	speed.y = 0.0
	rolls = true
	var flat := speed.length()
	speed = speed.move_toward(Vector3.ZERO, (ROLL_DIRT if on_dirt else ROLL_GRASS) * Man.G * h + flat * 0.10 * h)
	spin = Vector3.UP.cross(speed) / ROUND


## As in the engine, or looked at only where it ends up, to measure what that would miss.
func reaches(a0: Vector3, b0: Vector3, a: Vector3, b: Vector3, thick: float) -> float:
	if not swept:
		return 1.0 if BseSolid.gap(at, a, b) < thick + ROUND else -1.0
	return super(a0, b0, a, b, thick)


## A body in the way: soft, so it comes back slowly, and it feels the push.
func meet_man(man: Man, h: float, but := -1) -> bool:
	if man.middle.distance_squared_to(at) > 4.0:
		return false
	for part in Man.THICK.size():
		if part == but:
			continue
		var i := Man.PARTS[part * 2]
		var k := Man.PARTS[part * 2 + 1]
		var share := reaches(man.prev[i], man.prev[k], man.x[i], man.x[k], man.thick[part])
		if share < 0.0:
			continue
		var p := was.lerp(at, share)
		var a := man.prev[i].lerp(man.x[i], share)
		var b := man.prev[k].lerp(man.x[k], share)
		var u := BseSolid.along(p, a, b)
		var way := (p - a.lerp(b, u)).normalized()
		var light := (1.0 - u) * (1.0 - u) * man.light[i] + u * u * man.light[k]
		var push_out := meet(way, man.v[i].lerp(man.v[k], u), light, 0.25, 0.4)
		at = p + way * 0.001 + speed * (h * (1.0 - share))
		man.v[i] -= push_out * ((1.0 - u) * man.light[i])
		man.v[k] -= push_out * (u * man.light[k])
		hits.append("%s %s" % [man.place, Man.PART_NAMES[part]])
		return true
	return false


## How to throw it so that it passes `to`: { with, time }. The spin goes with the direction.
static func aim(from: Vector3, to: Vector3, fast: float, backspin: float, side := 0.0) -> Dictionary:
	var dir := (to - from).normalized()
	var made := dir * fast
	var tried := Baseball.new()
	var time := 0.0
	for round in 7:
		tried.throw_it(from, made, whirl(made, backspin, side))
		time = 0.0
		var gone := to - from
		var far := gone.length()
		var line := gone / far
		while (tried.at - from).dot(line) < far and time < 6.0 and tried.at.y > -8.0:
			tried.fly(1.0 / 240)
			time += 1.0 / 240
		var over := (tried.at - from).dot(line) - far
		var miss := tried.at - tried.speed.normalized() * over - to
		made = (made - miss / maxf(time, 0.02)).normalized() * fast
	return {"with": made, "time": time}


## Backspin round the level axis across its way, tilted by `side` (radians) towards the thrower's arm.
static func whirl(with: Vector3, rpm: float, side := 0.0) -> Vector3:
	var way := with.normalized()
	var axis := way.cross(Vector3.UP).normalized()
	return axis.rotated(way, side) * (rpm / 60.0 * TAU)
