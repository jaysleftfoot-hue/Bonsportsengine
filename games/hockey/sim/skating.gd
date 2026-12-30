class_name Skating
extends RefCounted
## What a player's legs and edges can do: how quickly he speeds up, stops and turns at the speed he has. Pure maths.
##
## Nobody measured all of this. Top speeds and leans come from the NHL footage study, speeding up fits sprint tests (about
## 7 m/s after 2 seconds), and stopping is an estimate from how far hockey stops take.

## BSE: what skating is worth is a curve that can be edited.
const TOP: BseCurve = preload("res://bse_sport/curves/top_speed.tres")
## What edge work is worth in a turn and in a stop.
const EDGE_TURN: BseCurve = preload("res://bse_sport/curves/edge_turn.tres")
const EDGE_STOP: BseCurve = preload("res://bse_sport/curves/edge_stop.tres")
const STEP := 0.05
const GRAVITY := 9.81
## Speeding up from a standstill, stopping and turning, in m/s², for someone whose skating is average.
const PUSH := 6.4
const BRAKE := 8.0
const EDGE := 8.6
## What a rating of 99 adds to those, or one of 41 takes away.
const SKILL := 0.12
## What an acceleration rating of 99 adds to his push and his stops when it is given on its own, or one of 41 takes away.
const QUICK := 0.22
## Going backwards the legs have this much less.
const BACKWARD := 0.7
## How quickly a push, a stop or a turn builds up and fades, in m/s³. Nobody goes from gliding to a full stop at once.
const BUILD_UP := 75.0
## How firmly he goes for the exact speed he wants, per second. More makes him twitch, less makes him drift.
const SETTLE := 7.0
## How fast the body can turn, in radians a second, and how quickly it gets there.
const SPIN := 8.5
const SPIN_GAIN := 60.0


## Top speed in m/s.
static func top_speed(rating: float) -> float:
	return TOP.at(rating)


static func _skill(rating: float) -> float:
	return 1.0 + clampf((rating - 70.0) / 29.0, -1.0, 1.0) * SKILL


## The velocity after one step for someone who wants to go `wanted`. `control` is below 1 for a player who is off balance.
## `quick` is his acceleration rating where that is told apart from his speed; left out, `rating` stands for both.
## `edges` is his edge work, for turns and stops. Left out, the other two stand for it. `body` is what
## his size makes of his push, his stops and his turns, see BodyPlay.
static func change(vel: Vector2, wanted: Vector2, facing: Vector2, rating: float, control := 1.0, quick := -1.0, edges := -1.0, body := Vector3.ONE) -> Vector2:
	var limits := limits_at(vel, facing, rating, quick, edges) * body * control
	var speed := vel.length()
	var gap := wanted - vel
	if speed < 0.6:
		# Hardly moving, he can step any way he likes.
		return vel + gap.limit_length(limits.x * STEP)
	var way := vel / speed
	var turning := limits.z
	# Someone who has to go nearly the other way digs in and slows down while he turns, or he would swing out wide.
	var most := turning * STEP * (0.8 if gap.dot(way) < -0.4 * speed else 1.0)
	var across := clampf(way.cross(gap), -most, most)
	# Pushing or braking and turning share the grip of the same two skates.
	var spare := sqrt(1.0 - pow(across / maxf(turning * STEP, 0.0001), 2.0))
	var along := clampf(gap.dot(way), -limits.y * STEP * spare, limits.x * STEP * maxf(spare, 0.3))
	return vel + way * along - way.orthogonal() * across


## What his legs do next, in m/s²: from `accel`, towards what it takes to change his speed by `gap`. It eases off in time to
## end up at the speed he wants.
static func build_up(accel: Vector2, change_now: Vector2, gap: Vector2) -> Vector2:
	var asked := (change_now / STEP).limit_length(minf(sqrt(2.0 * BUILD_UP * gap.length()) * 0.8, gap.length() * SETTLE))
	return accel.move_toward(asked, BUILD_UP * STEP)


## The most he can do right now, in m/s²: (speeding up, stopping, turning).
static func limits_at(vel: Vector2, facing: Vector2, rating: float, quick := -1.0, edges := -1.0) -> Vector3:
	var skill := _skill(rating)
	var speed := vel.length()
	var legs := BACKWARD if speed > 0.6 and vel.dot(facing) < -0.3 * speed else 1.0
	var top := top_speed(rating) * legs
	if quick >= 0.0:
		# Top speed is one thing and getting there another: the first is `rating`, the push and the stop are `quick`,
		# and his edges are a bit of both.
		var burst := 1.0 + clampf((quick - 70.0) / 29.0, -1.0, 1.0) * QUICK
		if edges >= 0.0:
			return Vector3(PUSH * burst * legs * clampf(1.0 - speed / top, 0.0, 1.0), EDGE_STOP.at(edges), EDGE_TURN.at(edges))
		return Vector3(PUSH * burst * legs * clampf(1.0 - speed / top, 0.0, 1.0), BRAKE * burst, EDGE * (skill + burst) * 0.5)
	return Vector3(PUSH * skill * legs * clampf(1.0 - speed / top, 0.0, 1.0), BRAKE * skill, EDGE * skill)


## Roughly how far he gets in a direction in this time.
static func reach(vel: Vector2, way: Vector2, time: float, rating: float) -> float:
	var top := top_speed(rating) * 0.95
	var pace := top / (PUSH * _skill(rating))
	var start := clampf(vel.dot(way), -top, top)
	# Turning into the right direction costs time as well.
	time = maxf(time - absf(way.cross(vel)) / EDGE * 0.7, 0.01)
	# Someone going the wrong way has to stop first.
	if start < 0.0:
		var stop := -start / BRAKE
		if stop >= time:
			return start * time / 2.0
		return start * stop / 2.0 + reach(Vector2.ZERO, way, time - stop, rating)
	return top * time - (top - start) * pace * (1.0 - exp(-time / pace))


## How many metres he comes short of a place he wants to be at after `time`. For what happens soon it matters most where he is
## already going.
static func short_of(pos: Vector2, vel: Vector2, there: Vector2, time: float, rating: float) -> float:
	var usable := maxf(time - 0.12, 0.0)
	var strayed := (pos + vel * time).distance_to(there) - 2.7 * _skill(rating) * usable * usable
	return maxf(maxf(strayed, pos.distance_to(there) - top_speed(rating) * time), 0.0)


## The speed to go for to cover a distance in time, allowing for what is lost while getting up to it.
static func pace_for(distance: float, time: float, speed: float) -> float:
	var needed := distance / time
	if needed > speed:
		needed += minf((needed - speed) * (needed - speed) / (2.0 * PUSH * 0.6 * time), 3.0)
	return needed


## Turns the body towards `look` as fast as hips and skates allow. Returns the new facing and its turning speed. `agile` is how much
## quicker than usual he gets into a turn, through it and out of it, see BodyPlay.turns.
static func turn(facing: Vector2, spin: float, look: Vector2, control := 1.0, agile := 1.0) -> Array:
	var off := facing.angle_to(look)
	# Starts to slow the turn in time to end it in the right place.
	var wanted := signf(off) * minf(sqrt(2.0 * SPIN_GAIN * agile * 0.5 * absf(off)), SPIN * agile) * control
	if absf(off) < 0.25:
		wanted = off / STEP * 0.35
	spin = move_toward(spin, wanted, SPIN_GAIN * agile * STEP)
	return [facing.rotated(spin * STEP).normalized(), spin]


## The velocity to go for to skate a smooth curve to a place that is `offset` away, slowing down if it's too tight to make.
## `ease` is the share of his grip he cares to use: less when nothing is urgent. `grip` is how hard he can turn, in m/s².
static func curve(vel: Vector2, offset: Vector2, pace: float, ease := 1.0, grip := EDGE) -> Vector2:
	var speed := vel.length()
	var distance := offset.length()
	if speed < 1.0 or distance < 0.3:
		return offset.normalized() * pace
	var way := vel / speed
	var off := way.angle_to(offset)
	if absf(off) > 1.9:
		# It's behind him: round in a tight turn if there's room, or else stop and go back.
		var is_urgent := ease >= 1.0 and (distance <= 8.0 or pace > 5.5)
		return offset.normalized() * pace if is_urgent else way.rotated(signf(off) * minf(grip * ease / speed / SETTLE, 1.2)) * minf(pace, 4.0)
	var bend := 2.0 * sin(absf(off)) / distance
	# As far round as he gets before he has settled into it.
	var turn := minf(absf(off), minf(maxf(bend * speed * 1.3, (2.6 * ease - 0.8) * absf(off)), grip * ease / speed) / SETTLE)
	return way.rotated(signf(off) * turn) * minf(pace, sqrt(grip * 0.85 * ease / maxf(bend, 0.01)))


## How far to lean into a turn, in radians.
static func lean(across: float) -> float:
	return atan(across / GRAVITY)


## The way round the net to a place behind or beside it: the target itself, or a point to pass first.
static func round_net(from: Vector2, to: Vector2, room: float) -> Vector2:
	var net := Vector2(signf(from.x) * (PuckMotion.GOAL_LINE + 0.6), 0)
	var gap := net - from
	if gap.length() > 9.0 or from.distance_squared_to(to) < 0.01:
		return to
	var near := Geometry2D.get_closest_point_to_segment(net, from, to)
	if near.distance_to(net) >= room or near.is_equal_approx(from):
		return to
	var off := from.direction_to(to).cross(gap)
	var side := -signf(off) if off != 0.0 else 1.0
	return net + from.direction_to(to).orthogonal() * -side * (room + 0.25)
