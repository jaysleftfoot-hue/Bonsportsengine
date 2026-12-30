class_name BseContact
extends RefCounted
## Two bodies that run into each other. Weight and speed decide what it does to them, on ice as on a wooden floor. What the
## sport makes of it (a check, a foul, a fall) is the sport's own business.


## What a meeting does to the velocity of each, in m/s: [change of the first, change of the second]. `way` points from the
## first to the second and has the length 1. The weights are in kilograms, or whatever counts as weight where they stand.
## `bounce` is the share of the closing speed that comes back. Bodies that already move apart are left alone.
static func changes(one: Vector2, two: Vector2, weight_one: float, weight_two: float, way: Vector2, bounce: float) -> Array[Vector2]:
	var closing := (one - two).dot(way)
	if closing <= 0.0:
		return [Vector2.ZERO, Vector2.ZERO]
	var push := way * closing * (1.0 + bounce) / (1.0 / weight_one + 1.0 / weight_two)
	return [-push / weight_one, push / weight_two]
