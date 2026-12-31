class_name FootballPlan
extends RefCounted
## The measurements of a professional field. The middle of the field is the origin and it runs along x. Plans are in feet.

const FOOT := 0.3048
const YARD := 0.9144
## Half of the space inside the wall, and how round its corners are.
const HALF := Vector2(216, 126)
const CORNER := 78.0

## The wall in metres on the ground, from the end with the video board clockwise seen from above, evenly spaced and closed.
static var wall := PackedVector2Array()
static var out := PackedVector2Array()


## A place in yards: along the field from the 50, and across it.
static func at(along: float, across: float, high := 0.0) -> Vector3:
	return Vector3(along * YARD, high, across * YARD)


static func make() -> void:
	if not wall.is_empty():
		return
	var straight := (HALF - Vector2(CORNER, CORNER)) * FOOT
	var round := CORNER * FOOT
	var lengths: Array[float] = [straight.y, round * PI / 2.0, straight.x * 2.0, round * PI / 2.0, straight.y * 2.0, round * PI / 2.0, straight.x * 2.0, round * PI / 2.0, straight.y]
	var total := 0.0
	for long in lengths:
		total += long
	var count := roundi(total / 1.5 / 7.0) * 7
	for i in count:
		var walked := total * i / count
		var part := 0
		while walked > lengths[part]:
			walked -= lengths[part]
			part += 1
		var middle: Vector2
		var way: Vector2
		if part % 2:
			var turn := (part / 2) * PI / 2.0 + walked / round
			way = Vector2.from_angle(turn)
			middle = straight * [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)][part / 2]
			wall.append(middle + way * round)
		else:
			way = [Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1), Vector2(1, 0)][part / 2]
			var ahead := way.orthogonal() * -1.0
			var from: Vector2 = [Vector2(straight.x, 0), Vector2(straight.x, straight.y), Vector2(-straight.x, straight.y), Vector2(-straight.x, -straight.y), Vector2(straight.x, -straight.y)][part / 2]
			wall.append(from + way * round + ahead * walked)
		out.append(way)


static func nearest(spot: Vector2) -> int:
	var best := 0
	for i in wall.size():
		if wall[i].distance_squared_to(spot) < wall[best].distance_squared_to(spot):
			best = i
	return best
