class_name BseCurve
extends Resource
## What a rating is worth in a unit that can be measured. It is edited as a resource, and can have as many bends as it needs.
##
## From each knot on, the worth is what it is at the knot plus so much for every point above it. Below the first knot the
## first line goes on. Nothing is rounded or limited, so a straight line gives to the last digit what the same formula gives.

## The rating this is for, on the scale of its own sport.
@export var rating := ""
## What comes out, such as "m/s" or "m/s²".
@export var unit := ""
@export_multiline var about := ""
@export var knots := PackedFloat64Array()
@export var worths := PackedFloat64Array()
@export var per_point := PackedFloat64Array()


func at(value: float) -> float:
	var i := knots.size() - 1
	while i > 0 and value < knots[i]:
		i -= 1
	return worths[i] + (value - knots[i]) * per_point[i]


## What is wrong with it, or nothing. Lines have to meet at the knots, or a point more would be a jump.
func problem() -> String:
	if knots.is_empty() or worths.size() != knots.size() or per_point.size() != knots.size():
		return "every knot needs a worth and a slope"
	for i in range(1, knots.size()):
		if knots[i] <= knots[i - 1]:
			return "the knots have to go up"
		if absf(worths[i - 1] + (knots[i] - knots[i - 1]) * per_point[i - 1] - worths[i]) > 0.0001:
			return "there is a jump at %s" % knots[i]
	return ""
