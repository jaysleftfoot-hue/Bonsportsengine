class_name BseTrial
extends RefCounted
## One measured trial of a few athletes. It says where each of them has to go, the sport's own movement gets him there, and
## what comes of it is measured from the positions the game reports. Nothing here moves anybody.

enum Kind {
	## A straight line, everybody in his own lane.
	SPRINT,
	## Out and back twice, turning on a line.
	SHUTTLE,
	## Two and two run into each other.
	MEET,
	## Laps round one circle, as fast as his turning lets him. They start evenly spread, so whoever is faster closes in.
	CIRCLE,
}

const MARKS: Array[float] = [5.0, 10.0, 20.0]
## Before anybody may move, in seconds.
const READY := 1.0
const LAPS := 3
## How far ahead on the circle he aims, in radians.
const AHEAD := 0.7

var title := ""
var about := ""
var kind := Kind.SPRINT
var athletes: Array[BseAttributes] = []
## The ratings worth reading next to the result.
var shows: Array[String] = []
var length := 20.0
var lanes := 2.4
var seconds := 7.0
var time := 0.0
## Of each athlete, in their order.
var notes: Array[Dictionary] = []


func begin() -> void:
	time = 0.0
	notes.clear()
	for i in athletes.size():
		notes.append({"top": 0.0, "marks": {}, "leg": 0, "done": -1.0, "change": 0.0, "was": Vector2.ZERO, "round": 0.0, "angle": _begins(i)})


func is_over() -> bool:
	return time >= seconds or kind in [Kind.SHUTTLE, Kind.CIRCLE] and not notes.is_empty() and notes.all(func(own: Dictionary) -> bool: return own["done"] > 0.0)


## Where he starts.
func start(i: int) -> Vector2:
	if kind == Kind.MEET:
		var pair := i / 2
		return Vector2(-length / 2.0 if i % 2 == 0 else length / 2.0, _lane(pair, athletes.size() / 2))
	if kind == Kind.CIRCLE:
		return Vector2.from_angle(_begins(i)) * length
	return Vector2(-length / 2.0, _lane(i, athletes.size()))


## Where he is told to go now, or where he stands before the start. The sport decides how.
func goal(i: int) -> Vector2:
	var from := start(i)
	if time < READY:
		return from
	match kind:
		Kind.SHUTTLE:
			return Vector2(length / 2.0 if int(notes[i]["leg"]) % 2 == 0 else -length / 2.0, from.y) if int(notes[i]["leg"]) < 4 else from
		Kind.MEET:
			return Vector2(-from.x, from.y)
		Kind.CIRCLE:
			return Vector2.from_angle(float(notes[i]["angle"]) + AHEAD) * length
	return Vector2(length / 2.0, from.y)


## Whether he should go through the place at full speed instead of stopping there.
func runs_through(_i: int) -> bool:
	return kind != Kind.SPRINT or time >= READY


## After each step, for each athlete: where he is and how fast he goes.
func note(i: int, at: Vector2, speed: Vector2) -> void:
	var own := notes[i]
	var since := time - READY
	if since < 0.0:
		return
	own["top"] = maxf(own["top"], speed.length())
	var went := absf(at.x - start(i).x)
	for mark in MARKS:
		if kind == Kind.SPRINT and went >= mark and not own["marks"].has(mark):
			own["marks"][mark] = since
	if kind == Kind.SHUTTLE and int(own["leg"]) < 4:
		var turn := length / 2.0 - 0.4
		if at.x > turn if int(own["leg"]) % 2 == 0 else at.x < -turn:
			own["leg"] += 1
			if int(own["leg"]) == 4:
				own["done"] = since
	if kind == Kind.CIRCLE and own["done"] < 0.0:
		var angle := at.angle()
		own["round"] += angle_difference(own["angle"], angle)
		own["angle"] = angle
		if own["round"] >= LAPS * TAU:
			own["done"] = since
	if kind == Kind.MEET:
		own["change"] = maxf(own["change"], (speed - (own["was"] as Vector2)).length())
	own["was"] = speed


## What was measured, in words with units.
func result(i: int) -> String:
	var own := notes[i]
	match kind:
		Kind.SHUTTLE:
			return "%.2f s for 4 x %d m" % [own["done"], roundi(length)] if own["done"] > 0.0 else "running"
		Kind.CIRCLE:
			return "%.2f s for %d laps, top %.2f m/s" % [own["done"], LAPS, own["top"]] if own["done"] > 0.0 else "running"
		Kind.MEET:
			return "thrown off by %.1f m/s" % own["change"]
	var parts: Array[String] = []
	for mark in MARKS:
		if own["marks"].has(mark):
			parts.append("%d m %.2f s" % [roundi(mark), own["marks"][mark]])
	parts.append("top %.2f m/s" % own["top"])
	return "   ".join(parts)


## Where on the circle, whose radius is `length`.
func _begins(i: int) -> float:
	return -PI / 2.0 + TAU * i / athletes.size()


func _lane(i: int, count: int) -> float:
	return (i - (count - 1) / 2.0) * lanes
