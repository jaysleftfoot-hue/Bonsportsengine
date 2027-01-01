class_name BseOval
extends RefCounted
## An oval ball: a rigid spheroid with its real weight and its real two moments of inertia, so that it spirals, wobbles and
## bounces the wrong way. The long axis is its own +y.

const WEIGHT := 0.411
## Half of its length and of its width.
const LONG := 0.141
const WIDE := 0.086
## Measured with a torsion pendulum (Brody), kg m2: end over end, and round the long axis.
const TUMBLE := 0.00321
const ROLL := 0.00194
const AIR := 1.2
## Drag with the nose ahead: tunnels gave 0.05 to 0.3. Broadside is an estimate; nobody published it.
const DRAG_NOSE := 0.12
const DRAG_SIDE := 0.55
## How hard the air turns the nose away, as a share of what an ideal fluid would. An estimate.
const LIFTS_NOSE := 0.30
## How much of its speed it gets back from turf, and how it rubs. Estimates.
const BOUNCE := 0.62
const RUB := 0.55

var at := Vector3.ZERO
var speed := Vector3.ZERO
var turn := Basis.IDENTITY
## Angular momentum in the world.
var turning := Vector3.ZERO
var holder: BseAthlete
## 0 tucked under the right arm, 1 between both hands, 2 in the right hand.
var how := 0
## In the right hand: which way the ball lies from the palm, which way its nose points and where the laces are. INF: as the arm goes.
var grips := Vector3.INF
var points := Vector3.INF
var laces := Vector3.INF
## Which way the fingers of that hand go, or INF when nobody says.
var fingers := Vector3.INF
## How far his palm is from the middle of it towards the tail, in metres.
var tailwards := 0.0
## How much further up his fingers than the middle of his palm it lies, in metres: then there is air between it and the palm.
var raised := 0.0
## From the middle of a palm to the middle of the ball.
const PALM := 0.100
var last_touch: BseAthlete
var touched_ground := false
var bounces := 0
var hits: Array[String] = []
var deepest := 0.0


func axis() -> Vector3:
	return turn.y


func spin() -> Vector3:
	var along := turn.y * turning.dot(turn.y)
	return along / ROLL + (turning - along) / TUMBLE


func throw_it(from: Vector3, with: Vector3, rounds: float, wobble := Vector3.ZERO) -> void:
	holder = null
	at = from
	speed = with
	var y := with.normalized()
	var x := y.cross(Vector3.UP).normalized()
	turn = Basis(x, y, x.cross(y))
	turning = y * (rounds / 60.0 * TAU * ROLL) + wobble * TUMBLE
	touched_ground = false
	bounces = 0


## The point of the ball furthest towards `way`, from its middle.
func edge(way: Vector3) -> Vector3:
	var own := way * turn
	var big := Vector3(own.x * WIDE * WIDE, own.y * LONG * LONG, own.z * WIDE * WIDE)
	return turn * (big / sqrt(maxf(own.dot(big), 0.0000001)))


## About how far a point of the world is outside its skin, in metres; less than 0 inside.
func outside(spot: Vector3) -> float:
	var own := (spot - at) * turn
	var on := Vector3(own.x / WIDE, own.y / LONG, own.z / WIDE)
	var far := on.length()
	# Along the way out of it, not along the line from its middle.
	return far * (far - 1.0) / maxf(Vector3(on.x / WIDE, on.y / LONG, on.z / WIDE).length(), 0.001)


func fly(h: float) -> void:
	var fast := speed.length()
	var push := Vector3(0, -BseAthlete.G, 0)
	if fast > 0.1:
		var way := speed / fast
		var nose := absf(way.dot(turn.y))
		var press := 0.5 * AIR * fast * fast
		var side_on := sqrt(maxf(1.0 - nose * nose, 0.0))
		var area := PI * WIDE * lerpf(WIDE, LONG, side_on)
		push -= way * (press * area * lerpf(DRAG_NOSE, DRAG_SIDE, side_on * side_on) / WEIGHT)
		# The air pushes a tilted nose further off; the spin makes that a slow turn after the path instead of a tumble.
		var volume := 4.0 / 3.0 * PI * LONG * WIDE * WIDE
		var y := turn.y * signf(way.dot(turn.y) + 0.000001)
		turning += way.cross(y) * (2.0 * press * volume * LIFTS_NOSE * nose * h)
		var across := turning - turn.y * turning.dot(turn.y)
		turning -= across * minf(1.4 * h, 1.0)
	speed += push * h
	at += speed * h
	var whirl := spin()
	var rate := whirl.length()
	if rate > 0.001:
		turn = (Basis(whirl / rate, rate * h) * turn).orthonormalized()


## A solid in the way: `spot` on it, `way` out of it, `deep` how far the ball is in it, and how fast it moves there.
## Returns the push on the ball in newton seconds; the solid gets the opposite.
func bump(spot: Vector3, way: Vector3, deep: float, its_speed: Vector3, its_light: float, bounce: float, rub: float) -> Vector3:
	at += way * deep
	deepest = maxf(deepest, deep)
	var r := spot + way * deep - at
	var whirl := spin()
	var closing := speed + whirl.cross(r) - its_speed
	var into := closing.dot(way)
	if into >= 0.0:
		return Vector3.ZERO
	var free := 1.0 / WEIGHT + its_light + _give(r.cross(way)).cross(r).dot(way)
	var push := way * (-(1.0 + (bounce if into < -0.8 else 0.0)) * into / free)
	var slides := closing - way * into
	var slide := slides.length()
	if slide > 0.001:
		var t := slides / slide
		var free_t := 1.0 / WEIGHT + its_light + _give(r.cross(t)).cross(r).dot(t)
		push -= t * minf(slide / free_t, rub * push.length())
	speed += push / WEIGHT
	turning += r.cross(push)
	return push


func _give(twist: Vector3) -> Vector3:
	var along := turn.y * twist.dot(turn.y)
	return along / ROLL + (twist - along) / TUMBLE


func ground() -> void:
	var low := edge(Vector3.DOWN)
	var deep := -(at.y + low.y)
	if deep > 0.0:
		var fast := speed.y
		bump(at + low, Vector3.UP, deep, Vector3.ZERO, 0.0, BOUNCE, RUB)
		if fast < -1.0:
			bounces += 1
		touched_ground = true
		# Grass takes a little of its rolling every moment.
		turning *= 0.985
		speed.x *= 0.995
		speed.z *= 0.995


func meet(man: BseAthlete, h: float) -> void:
	if man.middle.distance_squared_to(at) > 2.2:
		return
	for part in BseAthlete.THICK.size():
		var i := BseAthlete.PARTS[part * 2]
		var k := BseAthlete.PARTS[part * 2 + 1]
		var a := man.x[i]
		var b := man.x[k]
		var u := clampf((at - a).dot(b - a) / maxf((b - a).length_squared(), 0.0001), 0, 1)
		var from := a.lerp(b, u)
		var way := at - from
		var far := way.length()
		if far > LONG + man.thick[part] or far < 0.0001:
			continue
		way /= far
		var rim := edge(-way)
		var deep := man.thick[part] - (far + rim.dot(way))
		if deep <= 0.0:
			continue
		var light := (1.0 - u) * (1.0 - u) * man.light[i] + u * u * man.light[k]
		var push := bump(at + rim, way, deep, man.v[i].lerp(man.v[k], u), light, 0.25, 0.5)
		man.v[i] -= push * ((1.0 - u) * man.light[i])
		man.v[k] -= push * (u * man.light[k])
		if push.length() > 0.05:
			last_touch = man
			hits.append("%s %s" % [man.place, BseAthlete.PART_NAMES[part]])


## A ball is drawn in within a tenth of a second, it doesn't jump into its place.
var _settles := 0.0
var _off := Vector3.ZERO


var _turned := Quaternion.IDENTITY


func taken_by(man: BseAthlete, way: int) -> void:
	var before := at
	holder = man
	how = way
	grips = Vector3.INF
	points = Vector3.INF
	laces = Vector3.INF
	fingers = Vector3.INF
	tailwards = 0.0
	raised = 0.0
	regrip(way)


## Another way of holding it: it goes there over a moment, not at once.
func regrip(way: int) -> void:
	var before := at
	_turned = turn.get_rotation_quaternion()
	how = way
	_off = Vector3.ZERO
	_settles = 0.0
	carried(0.0)
	_off = before - at
	_settles = 1.0
	at = before
	turn = Basis(_turned)


## In the hands of whoever has it. A held ball goes where his hands go: hands first.
func carried(h := 1.0 / 240) -> void:
	var man := holder
	var right := man.x[8]
	match how:
		1:
			at = (man.x[7] + right) * 0.5
			var across := (man.x[7] - right).normalized()
			_point(man.facing.y.lerp(man.facing.z, 0.3).slide(across).normalized())
		2:
			if grips.is_finite():
				# On the palm, with room between hand and ball, not in the middle of his fist.
				at = right + from_hand()
				_point(points)
			else:
				at = right + (right - man.x[6]).normalized() * 0.075
				_point((man.ahead() + Vector3(0, 0.35, 0)).normalized())
		_:
			var arm := (right - man.x[6]).normalized()
			# In the crook of the arm: on the inside of the forearm and a little above it, against his ribs, the nose in his hand.
			var inside := (man.facing * CROOK).slide(arm).normalized()
			at = man.x[6].lerp(right, 0.70) + inside * (WIDE + man.thick[7])
			_point(arm)
	_settles = maxf(_settles - h * 6.0, 0.0)
	at += _off * _settles
	if how == 0:
		_seat(man)
	if how != 1:
		_wards_off(man)
	speed = man.v[8]


## From his forearm to it, in his own space, and how much further out his pads and his shirt are than his body.
static var CROOK := Vector3(0.6, 0.6, 0.6)
static var PADS := 0.035
static var gap := Vector3.ZERO
## The parts of who carries it that it lies against: trunk, shoulders, hips, both upper arms and his right forearm.
const AGAINST: Array[int] = [0, 1, 2, 4, 5, 7]


## The other arm swings past it and not through it.
func _wards_off(man: BseAthlete) -> void:
	for q in 5:
		var share := 0.35 + q * 0.1625
		var spot := man.x[5].lerp(man.x[7], share)
		var deep := man.thick[6] - outside(spot)
		if deep > 0.0:
			var own := (spot - at) * turn
			var way := (turn * Vector3(own.x / (WIDE * WIDE), own.y / (LONG * LONG), own.z / (WIDE * WIDE))).normalized()
			var all := share * share + (1.0 - share) * (1.0 - share)
			man.x[7] += way * (deep * share / all)
			man.x[5] += way * (deep * (1.0 - share) / all)


## It lies on him and not in him: whatever part it would be in pushes it out.
func _seat(man: BseAthlete) -> void:
	var was := at
	for round in 5:
		var clear := true
		for part in AGAINST:
			var a := man.x[BseAthlete.PARTS[part * 2]]
			# The hand itself is round the ball.
			var b := a.lerp(man.x[BseAthlete.PARTS[part * 2 + 1]], 0.75 if part == 7 else 1.0)
			var deep := 0.0
			var way := Vector3.ZERO
			for q in 6:
				var spot := a.lerp(b, q / 5.0)
				var into := man.thick[part] + (PADS if part < 3 else 0.0) - outside(spot)
				if into > deep:
					var own := (at - spot) * turn
					var out := turn * Vector3(own.x / (WIDE * WIDE), own.y / (LONG * LONG), own.z / (WIDE * WIDE))
					if out.length_squared() > 0.0001:
						deep = into
						way = out.normalized()
			if deep > 0.0005:
				at += way * deep
				clear = false
		if clear:
			break
	var moved := (at - was).length()
	gap = Vector3(gap.x + moved, maxf(gap.y, moved), gap.z + 1.0)


## From the throwing hand to the middle of the ball.
func from_hand() -> Vector3:
	var nose := points.normalized()
	var up := fingers.slide(nose).slide(grips.slide(nose).normalized()) if fingers.is_finite() else Vector3.ZERO
	return grips.slide(nose).normalized() * PALM + nose * tailwards + up.normalized() * raised


## The way out of that palm: square to the skin of the ball where it lies, which slopes towards the tail.
func palm_way() -> Vector3:
	var nose := points.normalized()
	var wide := WIDE * sqrt(maxf(1.0 - tailwards * tailwards / (LONG * LONG), 0.1))
	return (grips.slide(nose).normalized() * (wide / (WIDE * WIDE)) + nose * (tailwards / (LONG * LONG))).normalized()


func _point(way: Vector3) -> void:
	var y := way.normalized()
	var x := y.cross(Vector3(0.1, 0.9, 0.4)).normalized()
	if laces.is_finite() and laces.slide(y).length() > 0.1:
		# The laces are on its own -x.
		x = -laces.slide(y).normalized()
	turn = Basis(x, y, x.cross(y))
	if _settles > 0.0:
		turn = Basis(turn.get_rotation_quaternion().slerp(_turned, _settles))
	turning = Vector3.ZERO


## Which way to throw at this speed so that it comes down at `to`: tried out with the same flight. { with, time }.
static func aim(from: Vector3, to: Vector3, fast: float, lob := false) -> Dictionary:
	var flat := Vector3(to.x - from.x, 0, to.z - from.z)
	var far := flat.length()
	var dir := flat / maxf(far, 0.01)
	var low := -0.35
	var high := 0.72
	var time := 0.0
	var tried := BseOval.new()
	for round in 11:
		var up := (low + high) * 0.5
		tried.throw_it(from, dir * (cos(up) * fast) + Vector3(0, sin(up) * fast, 0), 600)
		time = 0.0
		while Vector2(tried.at.x - from.x, tried.at.z - from.z).length() < far and time < 5.0:
			tried.fly(1.0 / 120)
			time += 1.0 / 120
		if tried.at.y > to.y:
			high = up
		else:
			low = up
	var angle := (low + high) * 0.5
	return {"with": dir * (cos(angle) * fast) + Vector3(0, sin(angle) * fast, 0), "time": time, "short": absf(tried.at.y - to.y) > 0.4}
