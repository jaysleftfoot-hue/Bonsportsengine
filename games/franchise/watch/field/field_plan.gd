class_name FieldPlan
extends RefCounted
## The measurements of the field, from the MLB rules. Home plate is the origin, center field is -z and first base is at +x -z.
## Plans are in feet as (x, y) with y towards center field.

const FOOT := 0.3048
const BASE := 90.0
const RUBBER := 60.5
const MOUND_MIDDLE := 59.0
const MOUND_RADIUS := 9.0
const MOUND_HIGH := 10.0 / 12.0
## The fence of the right side from center field to the pole, then the wall along the foul line to the backstop.
const RIGHT: Array[Vector2] = [Vector2(78, 400), Vector2(146, 352), Vector2(196, 287), Vector2(229.8, 229.8), Vector2(231, 205), Vector2(190, 150), Vector2(140, 90), Vector2(98, 36), Vector2(62, -14), Vector2(32, -44)]
const LEFT: Array[Vector2] = [Vector2(-74, 399), Vector2(-142, 346), Vector2(-198, 290), Vector2(-233.3, 233.3), Vector2(-234, 208), Vector2(-190, 150), Vector2(-140, 90), Vector2(-98, 36), Vector2(-62, -14), Vector2(-32, -44)]
const STEPS := 14

## The whole wall in metres on the ground, from center field clockwise seen from above, evenly spaced, and closed.
static var wall := PackedVector2Array()
## Outwards at every point of it.
static var out := PackedVector2Array()
## Where each named spot is in it.
static var marks := {}


static func at(plan: Vector2, high := 0.0) -> Vector3:
	return Vector3(plan.x * FOOT, high, -plan.y * FOOT)


static func make() -> void:
	if not wall.is_empty():
		return
	var points: Array[Vector2] = [Vector2(0, 405)]
	points.append_array(RIGHT)
	points.append(Vector2(0, -55))
	for i in range(LEFT.size() - 1, -1, -1):
		points.append(LEFT[i])
	var fine := PackedVector2Array()
	for i in points.size():
		var a := points[(i - 1 + points.size()) % points.size()]
		var b := points[i]
		var c := points[(i + 1) % points.size()]
		var d := points[(i + 2) % points.size()]
		for k in STEPS:
			var p := b.cubic_interpolate(c, a, d, float(k) / STEPS)
			fine.append(Vector2(p.x, -p.y) * FOOT)
	# Even steps of about two metres.
	var total := 0.0
	for i in fine.size():
		total += fine[i].distance_to(fine[(i + 1) % fine.size()])
	var count := roundi(total / 1.5)
	var each := total / count
	var walked := 0.0
	for i in fine.size():
		var a := fine[i]
		var b := fine[(i + 1) % fine.size()]
		var long := a.distance_to(b)
		while walked < long and wall.size() < count:
			wall.append(a.lerp(b, walked / long))
			walked += each
		walked -= long
	for i in count:
		var along := wall[(i + 3) % count] - wall[(i - 3 + count) % count]
		out.append(Vector2(-along.y, along.x).normalized() * -1.0)
	if out[0].dot(wall[0]) < 0.0:
		for i in count:
			out[i] = -out[i]
	for name: String in {"center": 1, "right pole": 1, "back": 1, "left pole": 1}:
		var spot: Vector2 = {"center": Vector2(0, 405), "right pole": Vector2(229.8, 229.8), "back": Vector2(0, -55), "left pole": Vector2(-233.3, 233.3)}[name]
		marks[name] = nearest(Vector2(spot.x, -spot.y) * FOOT)


## The spot itself, or the last one in front of the wall where a man has room.
static func inside(spot: Vector3, room := 0.7) -> Vector3:
	var flat := Vector2(spot.x, spot.z)
	if flat.length() < 60.0 or wall.is_empty():
		return spot
	var at := wall[nearest(flat)]
	var out := at.normalized()
	var over := (flat - at).dot(out) + room
	return spot - Vector3(out.x, 0, out.y) * maxf(over, 0.0)


static func nearest(spot: Vector2) -> int:
	var best := 0
	for i in wall.size():
		if wall[i].distance_squared_to(spot) < wall[best].distance_squared_to(spot):
			best = i
	return best


## How far every spot is from the wall, for the shader: red is metres, below 0 outside. Covers `size` metres round `middle`.
static func distances(middle: Vector2, size: float, pixels: int) -> ImageTexture:
	var image := Image.create(pixels, pixels, false, Image.FORMAT_RF)
	for y in pixels:
		var within := false
		for x in pixels:
			var spot := middle + (Vector2(x + 0.5, y + 0.5) / pixels - Vector2(0.5, 0.5)) * size
			var best := 1e9
			var of := 0
			for i in range(0, wall.size(), 3):
				var far := wall[i].distance_squared_to(spot)
				if far < best:
					best = far
					of = i
			best = 1e9
			for k in range(-3, 4):
				var a := wall[(of + k + wall.size()) % wall.size()]
				var b := wall[(of + k + 1 + wall.size()) % wall.size()]
				var near := Geometry2D.get_closest_point_to_segment(spot, a, b)
				best = minf(best, near.distance_to(spot))
			# So far from the wall he is on the same side as the spot before. Asked about every one, it is wrong now and then, and that
			# was a hole in the ground next to first base.
			if x == 0 or best < size / pixels * 1.5:
				within = Geometry2D.is_point_in_polygon(spot, wall)
			image.set_pixel(x, y, Color(best if within else -best, 0, 0))
	return ImageTexture.create_from_image(image)


## How high the mound is this far from its middle, in feet. The front slopes an inch for every foot.
static func mound(spot: Vector2) -> float:
	var off := spot - Vector2(0, MOUND_MIDDLE)
	var far := off.length()
	return MOUND_HIGH * (1.0 - smoothstep(0.0, 1.0, clampf((far - 2.6) / (MOUND_RADIUS - 2.6), 0.0, 1.0)))
