class_name Baseball
extends RefCounted
## A baseball: drag, the push of its spin, a bounce that turns spin into speed, and a path that is swept, so that it can't be
## on both sides of a bat or a glove without having met it.

const WEIGHT := 0.145
const ROUND := 0.0366
const AIR := 1.2
const AREA := PI * ROUND * ROUND
## Turf and dirt: how much comes back at 25 degrees and 40 m/s, measured on infields 0.4 to 0.6, dirt more than grass.
const BACK_GRASS := 0.45
const BACK_DIRT := 0.54
## How it rubs, and how much rolling costs, as a share of its weight. Estimates.
const RUB := 0.45
const ROLL_GRASS := 0.16
const ROLL_DIRT := 0.09

var at := Vector3.ZERO
var was := Vector3.ZERO
var speed := Vector3.ZERO
## Radians a second.
var spin := Vector3.ZERO
var bounces := 0
var landed := Vector3.INF
var rolls := false
## For the measurements: whether meetings are swept or only looked at where the ball ends up.
var swept := true
var hits: Array[String] = []


func throw_it(from: Vector3, with: Vector3, whirl: Vector3) -> void:
	at = from
	was = from
	speed = with
	spin = whirl
	bounces = 0
	landed = Vector3.INF
	rolls = false


## Drag and lift as Nathan's trajectory calculator has them, from memory: Cd 0.297 + 0.0292 for 1000 rpm, Cl 1.12 S / (0.583 + 2.333 S).
func push() -> Vector3:
	var fast := speed.length()
	if fast < 0.05:
		return Vector3(0, -Man.G, 0)
	var way := speed / fast
	var across := spin - way * spin.dot(way)
	var rate := across.length()
	var press := 0.5 * AIR * AREA * fast * fast / WEIGHT
	var made := Vector3(0, -Man.G, 0) - way * (press * (0.297 + 0.0292 * spin.length() / TAU * 60.0 / 1000.0))
	if rate > 0.1:
		var s := rate * ROUND / fast
		made += (across / rate).cross(way) * (press * 1.12 * s / (0.583 + 2.333 * s))
	return made


func fly(h: float) -> void:
	was = at
	var a := push()
	var half := speed + a * (h * 0.5)
	at += half * h
	speed += a * h
	spin *= 1.0 - h / 20.0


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
		_meet(Vector3.UP, Vector3.ZERO, 0.0, BACK_DIRT if on_dirt else BACK_GRASS, RUB)
		return
	# It rolls: grass and dirt hold it back a little.
	speed.y = 0.0
	rolls = true
	var flat := speed.length()
	speed = speed.move_toward(Vector3.ZERO, (ROLL_DIRT if on_dirt else ROLL_GRASS) * Man.G * h + flat * 0.10 * h)
	spin = Vector3.UP.cross(speed) / ROUND


## A hard surface with this way out of it, moving with `its` speed. Friction acts at the skin of the ball until it grips.
func _meet(way: Vector3, its: Vector3, its_light: float, back: float, rub: float) -> Vector3:
	var into := (speed - its).dot(way)
	if into >= 0.0:
		return Vector3.ZERO
	var free := 1.0 / WEIGHT + its_light
	var push_out := -(1.0 + back) * into / free
	var skin := speed - its + spin.cross(-way * ROUND)
	skin -= way * skin.dot(way)
	var slides := skin.length()
	var total := way * push_out
	if slides > 0.0001:
		# A ball of 0.4 m r2 grips when two sevenths of the slide are gone.
		total -= skin / slides * minf(rub * push_out, slides / (3.5 / WEIGHT + its_light))
	speed += total / WEIGHT
	spin += (-way * ROUND).cross(total) / (0.4 * WEIGHT * ROUND * ROUND)
	return total


## Whether the ball met a solid stick from `a` to `b` this step, which moved there from `a0` and `b0`. Returns the share of the
## step at which it did, or -1.
func reaches(a0: Vector3, b0: Vector3, a: Vector3, b: Vector3, thick: float) -> float:
	var least := thick + ROUND
	if not swept:
		return 1.0 if _gap(at, a, b) < least else -1.0
	# The most any of them moves towards each other in this step tells how finely one has to look.
	var most := (at - was - (a - a0)).length() + (b - b0 - (a - a0)).length()
	if _gap(at, a, b) > least + most:
		return -1.0
	var now := 0.0
	for round in 24:
		var gap := _gap(was.lerp(at, now), a0.lerp(a, now), b0.lerp(b, now)) - least
		if gap < 0.0002:
			return now
		now += gap / maxf(most, 0.000001)
		if now > 1.0:
			return -1.0
	return now


static func _gap(p: Vector3, a: Vector3, b: Vector3) -> float:
	var u := clampf((p - a).dot(b - a) / maxf((b - a).length_squared(), 0.000001), 0, 1)
	return p.distance_to(a.lerp(b, u))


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
		var u := clampf((p - a).dot(b - a) / maxf((b - a).length_squared(), 0.000001), 0, 1)
		var way := (p - a.lerp(b, u)).normalized()
		var light := (1.0 - u) * (1.0 - u) * man.light[i] + u * u * man.light[k]
		var push_out := _meet(way, man.v[i].lerp(man.v[k], u), light, 0.25, 0.4)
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
