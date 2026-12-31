class_name BseSolid
extends RefCounted
## Solid things don't go through solid things. Bodies, arms, sticks and posts are all lines with a thickness (capsules), and
## these are the only sums about them: how near two of them are, how deep in each other, and when a thing on its way meets one.
## What that does to them is for BseContact, BseFlight and the sport.


## How far along the line from `a` to `b` the nearest place to `spot` is, from 0 to 1.
static func along(spot: Vector3, a: Vector3, b: Vector3) -> float:
	return clampf((spot - a).dot(b - a) / maxf((b - a).length_squared(), 0.000001), 0.0, 1.0)


## How far a place is from the line from `a` to `b`, in metres.
static func gap(spot: Vector3, a: Vector3, b: Vector3) -> float:
	return spot.distance_to(a.lerp(b, along(spot, a, b)))


## Where two lines come nearest: how far along the first (x) and along the second (y), from 0 to 1.
static func nearest(p: Vector3, q: Vector3, r: Vector3, s: Vector3) -> Vector2:
	var d1 := q - p
	var d2 := s - r
	var c := p - r
	var a := d1.dot(d1)
	var e := d2.dot(d2)
	var f := d2.dot(c)
	if a < 0.000001:
		return Vector2(0, clampf(f / e, 0, 1) if e > 0.000001 else 0.0)
	var g := d1.dot(c)
	if e < 0.000001:
		return Vector2(clampf(-g / a, 0, 1), 0)
	var b := d1.dot(d2)
	var den := a * e - b * b
	var u := clampf((b * f - g * e) / den, 0, 1) if den > 0.0000001 else 0.5
	var w := (b * u + f) / e
	if w < 0.0:
		w = 0.0
		u = clampf(-g / a, 0, 1)
	elif w > 1.0:
		w = 1.0
		u = clampf((b - g) / a, 0, 1)
	return Vector2(u, w)


## How deep two capsules are in each other, in metres. Below nothing they are that far apart. `room` is both thicknesses.
static func deep(p: Vector3, q: Vector3, r: Vector3, s: Vector3, room: float) -> float:
	var near := Geometry3D.get_closest_points_between_segments(p, q, r, s)
	return room - near[0].distance_to(near[1])


## How deep a round thing is in a capsule. `room` is the thickness of both.
static func ball_deep(spot: Vector3, a: Vector3, b: Vector3, room: float) -> float:
	return room - spot.distance_to(Geometry3D.get_closest_point_to_segment(spot, a, b))


## How thick a part that runs from `a` to `b` is at a place on it: `thick` holds both ends.
static func thickness(spot: Vector3, a: Vector3, b: Vector3, thick: Vector2) -> float:
	return lerpf(thick.x, thick.y, spot.distance_to(a) / maxf(a.distance_to(b), 0.01))


## How deep an even line is in a part that is thicker at one end. `thin` is the line's own thickness.
static func deep_in_part(p: Vector3, q: Vector3, a: Vector3, b: Vector3, thick: Vector2, thin: float) -> float:
	var near := Geometry3D.get_closest_points_between_segments(p, q, a, b)
	return thickness(near[1], a, b, thick) + thin - near[0].distance_to(near[1])


## Something that goes from one place to another, seen from the middle of a round thing: how far along its way (0 to 1) it first
## comes that near, or -1 when it never does. For two that both move, take one's places away from the other's.
static func comes_within(from: Vector2, to: Vector2, near: float) -> float:
	if from.length() <= near:
		return 0.0
	var way := to - from
	var length := way.length_squared()
	if length < 0.000001:
		return -1.0
	var half := from.dot(way)
	var inside := half * half - length * (from.length_squared() - near * near)
	if inside < 0.0 or half >= 0.0:
		return -1.0
	var share := (-half - sqrt(inside)) / length
	return share if share <= 1.0 else -1.0


## The same in space, for a ball and a capsule that both move: from `was` to `at`, and from `a0`-`b0` to `a`-`b`. The whole way is
## looked at and not only where they end up, so however fast it is, nothing gets to the other side unseen. `room` is the thickness
## of both. The share of the way at which they meet, or -1.
static func meets(was: Vector3, at: Vector3, a0: Vector3, b0: Vector3, a: Vector3, b: Vector3, room: float) -> float:
	# The most that any part of it can come nearer in all that time.
	var most := (at - was - (a - a0)).length() + (b - b0 - (a - a0)).length()
	if gap(at, a, b) > room + most:
		return -1.0
	var now := 0.0
	for round in 24:
		var left := gap(was.lerp(at, now), a0.lerp(a, now), b0.lerp(b, now)) - room
		if left < 0.0002:
			return now
		now += left / maxf(most, 0.000001)
		if now > 1.0:
			return -1.0
	# They go along each other, or one turns round a place near the other. The rest of the way is looked at bit by bit.
	var clear := now
	for i in 16:
		var then := lerpf(now, 1.0, (i + 1) / 16.0)
		if gap(was.lerp(at, then), a0.lerp(a, then), b0.lerp(b, then)) < room:
			for round in 12:
				var middle := (clear + then) * 0.5
				if gap(was.lerp(at, middle), a0.lerp(a, middle), b0.lerp(b, middle)) < room:
					then = middle
				else:
					clear = middle
			return then
		clear = then
	return -1.0
