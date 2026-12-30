class_name StickRoom
extends RefCounted
## Where a stick can be: on this side of the boards and the glass, and in a net only through its mouth. The game holds the
## blades to it and so do the figures.

## The netting at both sides of the goal and behind it.
const SIDE := PuckMotion.GOAL_HALF_WIDTH
const BACK := PuckMotion.GOAL_LINE + PuckMotion.GOAL_DEPTH


## The nearest place to `spot` a blade can be, for somebody with his hands there, and as far off the boards and the netting
## as `room`, in metres.
static func inside(hands: Vector2, spot: Vector2, room: float) -> Vector2:
	return off_net(hands, MatchDirector.inside_rink(spot, room), room)


## The same for the nets alone: back to the side of the netting his hands are on.
static func off_net(hands: Vector2, spot: Vector2, room: float) -> Vector2:
	if absf(spot.x) < PuckMotion.GOAL_LINE - 0.5 and absf(hands.x) < PuckMotion.GOAL_LINE - 0.5 or minf(absf(spot.y), absf(hands.y)) > SIDE + room:
		return spot
	var end := signf(spot.x + hands.x)
	var from := Vector2(hands.x * end, hands.y)
	var to := Vector2(spot.x * end, spot.y)
	for again in 2:
		var first := INF
		var goes := to
		var way := to - from
		for side: float in [-1.0, 1.0]:
			var wall := SIDE * side
			# On either side of it a stick stays on that side.
			var here := signf(from.y - wall) if absf(from.y - wall) > 0.001 else side
			if (to.y - wall) * here < room and absf(way.y) > 0.0001:
				var share := (wall + room * here - from.y) / way.y
				var x := from.x + way.x * share
				if share > -0.2 and share < first and x > PuckMotion.GOAL_LINE - room and x < BACK + room:
					first = share
					goes = Vector2(to.x, wall + room * here)
		var behind := signf(from.x - BACK) if absf(from.x - BACK) > 0.001 else 1.0
		if (to.x - BACK) * behind < room and absf(way.x) > 0.0001:
			var share := (BACK + room * behind - from.x) / way.x
			var y := from.y + way.y * share
			if share > -0.2 and share < first and absf(y) < SIDE + room:
				first = share
				goes = Vector2(BACK + room * behind, to.y)
		if first == INF:
			break
		to = goes
	return Vector2(to.x * end, to.y)
