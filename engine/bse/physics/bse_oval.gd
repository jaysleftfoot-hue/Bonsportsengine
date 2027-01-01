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

## The ground it falls on, if it is a real one.
var surface: BseSurface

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
		bump(at + low, Vector3.UP, deep, Vector3.ZERO, 0.0, surface.bounce if surface else BOUNCE, surface.rub if surface else RUB)
		if fast < -1.0:
			bounces += 1
		touched_ground = true
		# Grass takes a little of its rolling every moment.
		turning *= 0.985
		var rolls := 0.995 if not surface else surface.rolls
		speed.x *= rolls
		speed.z *= rolls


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


## A held ball is as solid as a loose one: whoever comes against it gives way, a little every step.
func parts_from(man: BseAthlete) -> void:
	if man.middle.distance_squared_to(at) > 1.7:
		return
	for part in BseAthlete.THICK.size():
		var i := BseAthlete.PARTS[part * 2]
		var k := BseAthlete.PARTS[part * 2 + 1]
		var a := man.x[i]
		var b := man.x[k]
		var thick := man.thick[part] + (PADS if part in AGAINST else 0.0) + (FOLDED if man.limp else 0.0)
		var u := clampf((at - a).dot(b - a) / maxf((b - a).length_squared(), 0.0001), 0, 1)
		var way := a.lerp(b, u) - at
		var far := way.length()
		if far > LONG + thick or far < 0.0001:
			continue
		way /= far
		var deep := thick - (far - edge(way).dot(way))
		if deep <= 0.0:
			continue
		if part in AGAINST and holder:
			# Chest against the ball is chest against whoever holds it: it keeps both apart.
			var half := way * minf(deep * 0.5, 0.006)
			for q in BseAthlete.POINTS:
				holder.x[q] -= half
			at -= half
			deep *= 0.5
		var by := way * (minf(deep, 0.012) / (u * u + (1.0 - u) * (1.0 - u)))
		man.x[i] += by * (1.0 - u)
		man.x[k] += by * u


## A ball is drawn in within a tenth of a second, it doesn't jump into its place.
var _settles := 0.0
## While his hand is still taking it to its place under his arm.
var _led := false
var _off := Vector3.ZERO


var _turned := Quaternion.IDENTITY
## Under his arm: which of its ends is ahead, and how far it is rolled about its long axis.
var _nose := 1.0
var _roll := 0.0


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
	if way == 1:
		_takes_sides(holder)
		return
	_led = way == 0
	_nose = 1.0
	_roll = 0.0
	if way == 0:
		# Its other end will do as well, and it isn't rolled over on the way.
		var nose := tucked(holder, arm)[1]
		_nose = -1.0 if nose.dot(turn.y) < 0.0 else 1.0
		nose *= _nose
		var plain := nose.cross(Vector3(0.1, 0.9, 0.4)).normalized()
		_roll = plain.signed_angle_to((Basis(Quaternion(turn.y, nose)) * turn).x.slide(nose).normalized(), nose)
	carried(0.0)
	_off = before - at
	_settles = 1.0
	_led = way == 0
	at = before
	turn = Basis(_turned)


## He draws it in under his arm no faster than an arm moves. True once it is near enough to lie there;
## what is lent him counts as near too, for when an arm is caught under him.
func pulled_in(lent := 0.0, quick := DRAWS_IN) -> bool:
	var way := tucked(holder, arm)[0] - at
	if way.length() < minf(NEARLY + lent, MOST_NEARLY):
		return true
	var by := way.limit_length(quick)
	_drawn = Vector3.ZERO
	_draws(holder, 8, by)
	if how == 1:
		_draws(holder, 7, by)
	for i in BseAthlete.POINTS:
		holder.x[i] -= _drawn
	return false


## In the hands of whoever has it. A held ball goes where his hands go: hands first.
func carried(h := 1.0 / 240) -> void:
	var man := holder
	_drawn = Vector3.ZERO
	_folded = move_toward(_folded, float(man.limp), FOLDS_BY * h)
	var right := man.x[8]
	match how:
		1:
			_between(man, h)
		3:
			_offers(man, h)
		2:
			if grips.is_finite():
				# On the palm, with room between hand and ball, not in the middle of his fist.
				at = right + from_hand()
				_point(points)
			else:
				at = right + (right - man.x[6]).normalized() * 0.075
				_point((man.ahead() + Vector3(0, 0.35, 0)).normalized())
		_:
			# Under his arm: it lies against his ribs, and his arm goes round it, not the other way about.
			_hugs(man)
			var nest := tucked(man, arm)
			at = nest[0]
			_point(nest[1] * _nose)
			var lags := man.x[7 + arm] - nest[3]
			var far := lags.length()
			if far > SLACK * 4.0:
				# Somebody pulled his arm away: the ball goes with his hand.
				if not _led:
					_moves_on(-lags / far * (far - SLACK * 0.5))
					_astray = far
				_led = true
			if _led:
				# His hand takes it there: it is never ahead of the hand.
				if far > SLACK * 1.5:
					# And however it is pulled at, he works it back under his arm.
					_astray = maxf(_astray - COMES_HOME * h, 0.0)
					at += lags / far * maxf(minf(far, _astray) - SLACK * 0.5, 0.0)
				else:
					_led = false
					_moves_on(lags / maxf(far, 0.001) * maxf(far - SLACK * 0.5, 0.0))
			_keeps(man, nest[3])
	_settles = maxf(_settles - h * 6.0, 0.0)
	at += _off * _settles
	if how == 0:
		for round in 3:
			_seat(man)
			if not _lies_on_turf():
				break
		if _led or _settles > 0.0:
			_steadies(man)
	if how == 1 or how == 3 or how == 2 and man.limp:
		# Between two hands, or in one as he falls, it is as solid: it lies against his chest and on the turf, and his hands stay on it.
		var was := at
		for round in 3:
			_seat(man)
			if not _lies_on_turf():
				break
		var gives := (at - was).limit_length(GRIPS)
		if gives.length_squared() > 0.000001:
			if how == 1:
				_draws(man, 7, gives)
			_draws(man, 8, gives)
		if how == 1:
			# Forearms lie beside it, never in it.
			for i in 2:
				_wards(man, 5 + i, 7 + i, 0.0, 0.72, man.thick[6 + i] * DRAWN, SLIMMER / DRAWN, false)
	else:
		_wards_off(man)
	for i in BseAthlete.POINTS:
		man.x[i] -= _drawn
	at -= _drawn
	if how == 1:
		_stays(man)
	speed = man.v[7 + arm] if how == 0 else man.v[8]


## Where it lies under his arm, from the middle between his shoulders: outwards, up and ahead. Then which way its nose points, and where
## the forearm round it lies, seen from it.
static var NEST := Vector3(0.205, -0.170, 0.205)
static var NOSE := Vector3(0.02, 0.35, 1.00)
static var ROUND := Vector3(1.00, -0.25, 0.22)


## Under which arm it is, 0 left and 1 right.
var arm := 1


## The ball under one of his arms: [its middle, its nose, which way the forearm is, the place of his palm, the way from his shoulder to his elbow].
static func tucked(man: BseAthlete, under := 1) -> Array[Vector3]:
	var aside := (man.x[3 + under] - man.x[4 - under]).normalized()
	var up := man.facing.y.slide(aside).normalized()
	var own := Basis(aside, up, up.cross(aside))
	if own.z.dot(man.facing.z) < 0.0:
		own.z = -own.z
	var middle := man.chest() + own * NEST * man.size
	var nose := (own * NOSE).normalized()
	var outer := (own * ROUND).slide(nose).normalized()
	# His palm is over the front of it from outside, his forearm runs back along it.
	var on := (nose * 0.75 + outer * 0.66).normalized()
	var skin := 1.0 / sqrt(pow(on.dot(nose) / LONG, 2) + (1.0 - pow(on.dot(nose), 2)) / (WIDE * WIDE))
	var palm := middle + on * (skin + 0.025)
	var along := middle + outer * (WIDE + man.thick[6 + under]) - nose * 0.06
	var elbow := palm + (along - palm).normalized() * man.long[17 + under]
	return [middle, nose, outer, palm, (elbow - man.x[3 + under]).normalized()]


## How far his palm may be from its place on the ball, and how fast it comes back, in metres a step.
const SLACK := 0.06
const GRIPS := 0.02
## From the middle of a palm point to the skin of the ball when the hand lies on it, and how fast two hands turn the ball, in radians a second.
const ON_SKIN := 0.022
const TWO_TURN := 9.0
## The nearer hand is never further from its place on the ball than this, in metres.
const FURTHEST := 0.06
## Which side of the ball his left hand is on, as the ball sees it. His right hand is opposite.
var _side := Vector3.RIGHT


## Two hands close on a ball they just caught: each goes to its own side of it, across from the other, and the ball waits for them where it
## is. From then on it only goes and turns as they do.
func _takes_sides(man: BseAthlete) -> void:
	var across := ((man.x[7] - man.x[8]).normalized() * turn) * Vector3(1, 0, 1)
	for way: Vector3 in [man.facing.x, man.facing.z]:
		if across.length() > 0.35:
			break
		across = (way * turn) * Vector3(1, 0, 1)
	_side = across.normalized()
	_stays(man)


## Where it is before his chest, until the next step.
var _own := Transform3D.IDENTITY


func _stays(man: BseAthlete) -> void:
	_own = Transform3D(man.facing.transposed() * turn, man.facing.transposed() * (at - man.chest()))


## Between two hands: where the left one (0) or the right one (1) belongs.
func place_of(hand: int) -> Vector3:
	return at + turn * _side * ((WIDE + ON_SKIN) * (1.0 - 2.0 * hand))


## Held out to another man in his right hand alone: which way he holds it out, which way its long axis should lie, and where on the ball his
## palm is, as the ball sees it.
## Held out in one hand: the palm beside its rear end, the fingers spread ahead along its outer side, the thumb over the top of it.
## How far its nose lies from where the fingers go, how far the palm is behind its middle and how far up in the fingers it lies.
static var OUT_NOSE := deg_to_rad(25.0)
static var OUT_REAR := 0.075
static var OUT_RAISED := 0.0
## Which way the thumb of that hand goes, in his own space: to his left, up and ahead.
static var OUT_THUMB := Vector3(0.25, 1.00, 0.0)


func offers() -> void:
	if how == 3:
		return
	grips = (at - holder.x[8]).normalized()
	fingers = holder.x[6].direction_to(holder.x[8])
	points = turn.y
	_nose = 1.0
	_out_grip(holder, 1.0)
	# Both its ends are alike: the nearer one goes where the nose belongs.
	if points.dot(turn.y) < 0.0:
		_nose = -1.0
	points = turn.y * _nose
	regrip_as_is(3)


## Another way of holding it that starts from just how it lies.
func regrip_as_is(way: int) -> void:
	var before := at
	how = way
	_off = Vector3.ZERO
	at = holder.x[8] + from_hand()
	_off = before - at
	_settles = 1.0
	at = before


func _out_grip(man: BseAthlete, into: float) -> void:
	var along := man.x[6].direction_to(man.x[8])
	var thumb := (man.facing * OUT_THUMB).slide(along).normalized()
	fingers = along
	grips = grips.lerp(thumb.cross(along), into).normalized()
	points = (along * cos(OUT_NOSE) - thumb * sin(OUT_NOSE)).normalized()
	tailwards = OUT_REAR
	raised = OUT_RAISED


func _offers(man: BseAthlete, h: float) -> void:
	_out_grip(man, 1.0)
	var nose := points * _nose
	var angle := turn.y.angle_to(nose)
	if angle > 0.001:
		turn = (Basis(turn.y.cross(nose).normalized(), minf(angle, TWO_TURN * h)) * turn).orthonormalized()
	# The hand is where it lies on the ball now, not where it will be once it has turned.
	points = turn.y * _nose
	at = man.x[8] + from_hand()
	turning = Vector3.ZERO


func _between(man: BseAthlete, h: float) -> void:
	# It goes and turns along with his chest, and with the hands that are on it already.
	at = man.chest() + man.facing * _own.origin
	turn = (man.facing * _own.basis).orthonormalized()
	var out := turn * _side * (WIDE + ON_SKIN)
	var one := man.x[7] - (at + out)
	var two := man.x[8] - (at - out)
	var on := Vector2(1.0 - smoothstep(0.03, 0.12, one.length()), 1.0 - smoothstep(0.03, 0.12, two.length()))
	# Whatever happens to him, it is in at least one of them.
	if one.length() < two.length():
		on.x = maxf(on.x, 0.5)
	else:
		on.y = maxf(on.y, 0.5)
	if on.x + on.y > 0.0:
		at += ((one * on.x + two * on.y) / maxf(on.x + on.y, 1.0)).limit_length(GRIPS)
	# His hands turn it until it stands between them, by the nearer way: both its ends are alike.
	var across := man.x[7] - man.x[8]
	if h > 0.0 and across.length() > 0.08:
		across = across.normalized()
		var up := man.facing.y.lerp(man.facing.z, 0.3).slide(across).normalized()
		if up.dot(turn.y) < 0.0:
			up = -up
		var goal := Basis(across, up, across.cross(up)) * Basis(_side, Vector3.UP, _side.cross(Vector3.UP)).transposed()
		var from := turn.get_rotation_quaternion()
		var to := goal.get_rotation_quaternion()
		turn = Basis(from.slerp(to, minf(TWO_TURN * h * minf(on.x, on.y) / maxf(from.angle_to(to), 0.001), 1.0))).orthonormalized()
		out = turn * _side * (WIDE + ON_SKIN)
	var near := one if one.length() < two.length() else two
	if near.length() > FURTHEST:
		at += near.limit_length(near.length() - FURTHEST)
	_draws(man, 7, (at + out - man.x[7]).limit_length(GRIPS))
	_draws(man, 8, (at - out - man.x[8]).limit_length(GRIPS))
	turning = Vector3.ZERO


## His hand holds on to it: when somebody pulls at his arm it stays on the ball.
func _keeps(man: BseAthlete, palm: Vector3) -> void:
	var off := palm - man.x[7 + arm]
	var far := off.length()
	if far > SLACK:
		_draws(man, 7 + arm, off / far * minf(far - SLACK, GRIPS))


## Where the hand of the arm round it may go, from the middle between his shoulders: outwards, up and ahead, the least and the most.
const HUGS_LEAST := Vector3(0.10, -0.48, 0.04)
const HUGS_MOST := Vector3(0.52, 0.06, 0.60)


## Whoever pulls at him, he keeps that arm at his side and in front of him: it never ends up on his back or over his head with the ball.
func _hugs(man: BseAthlete) -> void:
	var aside := (man.x[3 + arm] - man.x[4 - arm]).normalized()
	var up := man.facing.y.slide(aside).normalized()
	var ahead := up.cross(aside)
	if ahead.dot(man.facing.z) < 0.0:
		ahead = -ahead
	var own := Basis(aside, up, ahead)
	var hand := (man.x[7 + arm] - man.chest()) * own
	var off := hand.clamp(HUGS_LEAST * man.size, HUGS_MOST * man.size) - hand
	if off.length_squared() > 0.000001:
		_draws(man, 7 + arm, own * off.limit_length(GRIPS * 2.0))


## The turf is as solid for a ball under an arm as for a loose one.
func _lies_on_turf() -> bool:
	var low := at.y + edge(Vector3.DOWN).y
	if low > -0.001:
		return false
	at.y -= low
	return true


## How far from its place under his arm it may still be, and how fast he works it back, in m/s.
var _astray := 0.0
## How near its place under the arm a ball is when he can tuck it, and how far he draws it there in a step, in metres.
const NEARLY := 0.16
const DRAWS_IN := 0.010
const MOST_NEARLY := 0.38
const COMES_HOME := 0.5
## What his arms were moved by, as a move of the whole of him.
var _drawn := Vector3.ZERO


## Moves a point of his arms. The rest of him is moved against it: a man can't lift himself by his own hand.
func _draws(man: BseAthlete, i: int, by: Vector3) -> void:
	man.x[i] += by
	_drawn += by * BseAthlete.SHARE[i]


## It goes over from one way of lying to the other, not at once.
func _moves_on(by: Vector3) -> void:
	_off = _off * _settles + by
	_turned = turn.get_rotation_quaternion()
	_settles = 1.0


## Until it lies under his arm his other hand stays on it, if it was there.
func _steadies(man: BseAthlete) -> void:
	var hand := man.x[8 - arm]
	var far := outside(hand) - 0.025
	if far > 0.0 and far < 0.22:
		_draws(man, 8 - arm, (at - hand).normalized() * minf(far, GRIPS))


## How much further out his pads and his shirt are than his body.
static var PADS := 0.046
## Somebody folded up on the ground bulges further out of his straight bones than one who stands: so much more, in metres, and how fast
## that comes and goes, as a share a second.
const FOLDED := 0.018
const FOLDS_BY := 4.0
var _folded := 0.0
## The parts of who carries it that it lies against: trunk, shoulders, hips and his head. His arms give way to it.
static var AGAINST: Array[int] = [0, 1, 2, 3]


## His arms go past it and not through it: the other forearm, and under his arm also the two halves of the arm round it.
func _wards_off(man: BseAthlete) -> void:
	var other := 1 - arm if how == 0 else 0
	if how == 0:
		# And his knees come up beside it.
		for side in 2:
			_wards(man, 9 + side, 11 + side, 0.0, 1.0, man.thick[8 + side] + PADS * 0.6 + FOLDED * _folded)
	_wards(man, 5 + other, 7 + other, 0.35, 1.0, man.thick[6 + other])
	if how == 0:
		_lies_along(man)
		_wards(man, 5 + arm, 7 + arm, 0.0, 0.72, man.thick[6 + arm] * DRAWN, SLIMMER / DRAWN)
		_wards(man, 3 + arm, 5 + arm, 0.3, 1.0, man.thick[4 + arm] + 0.006)


## How much of a forearm's thickness is drawn at the elbow and at the wrist, and how fast an elbow closes on the ball, in metres a step.
const DRAWN := 0.85
const SLIMMER := 0.35
const CLOSES := 0.004


## The forearm round it lies on it: with air between them the elbow comes in until they touch.
func _lies_along(man: BseAthlete) -> void:
	var air := INF
	var share := 0.0
	for q in 5:
		var at_share := lerpf(0.0, 0.72, q / 4.0)
		var gap := outside(man.x[5 + arm].lerp(man.x[7 + arm], at_share)) - man.thick[6 + arm] * lerpf(DRAWN, SLIMMER, at_share)
		if gap < air:
			air = gap
			share = at_share
	if air > 0.001 and air < 0.08:
		var spot := man.x[5 + arm].lerp(man.x[7 + arm], share)
		_draws(man, 5 + arm, (at - spot).normalized() * minf(air / maxf(1.0 - share, 0.3), CLOSES))


## How fast a part of a man who lies or falls gives way to the ball, in metres a step: squeezed between the two it mustn't shoot out.
const EASES := 0.003


func _wards(man: BseAthlete, one: int, two: int, from: float, to: float, thick: float, slims := 1.0, hand := true) -> void:
	for q in 5:
		var share := lerpf(from, to, q / 4.0)
		var spot := man.x[one].lerp(man.x[two], share)
		var deep := minf(thick * lerpf(1.0, slims, share) - outside(spot), EASES if man.limp else INF)
		if deep > 0.0:
			var own := (spot - at) * turn
			var way := (turn * Vector3(own.x / (WIDE * WIDE), own.y / (LONG * LONG), own.z / (WIDE * WIDE))).normalized()
			var all := share * share + (1.0 - share) * (1.0 - share)
			if not hand:
				# The hand stays where it is on the ball; only the elbow goes out.
				_draws(man, one, way * deep)
				continue
			_draws(man, two, way * (deep * share / all))
			if one > 4:
				_draws(man, one, way * (deep * (1.0 - share) / all))


## It lies on him and not in him: whatever part it would be in pushes it out.
func _seat(man: BseAthlete) -> void:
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
				var into := man.thick[part] + (PADS + FOLDED * _folded if part < 3 else 0.0) - outside(spot)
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


## From the throwing hand to the middle of the ball.
func from_hand() -> Vector3:
	var nose := points.normalized()
	var up := fingers.slide(nose).slide(grips.slide(nose).normalized()) if fingers.is_finite() else Vector3.ZERO
	var out := PALM if how != 3 else PALM - WIDE + WIDE * sqrt(maxf(1.0 - tailwards * tailwards / (LONG * LONG), 0.1))
	return grips.slide(nose).normalized() * out + nose * tailwards + up.normalized() * raised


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
	elif how == 0:
		x = x.rotated(y, _roll)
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
