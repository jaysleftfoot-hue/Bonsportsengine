class_name TwoHands
extends RefCounted
## Where a skater can have the puck with both hands on his stick. A stick doesn't get shorter: with his top hand in front of his
## hip the blade is about a metre out from that hand, so straight in front of him the puck is further out than beside him on
## his forehand, and furthest of all on his backhand. Nearer than that he has to stand the stick on end or let go of it.

## How far in front of him it is at least with the puck straight ahead, in metres, and how much less for each metre that it
## is out to his forehand.
const AHEAD := 1.3
const NEARER_BESIDE := 0.25
## Somebody who is being pushed off it takes it in closer than is comfortable, by up to this much, in metres.
const TUCKS_IN := 0.16


## The place he means to have the puck, from where he usually holds his blade, moved out to where both hands stay on.
static func keeps(spot: Vector2, usual: Vector2, pressed: float) -> Vector2:
	var beside := (usual.y + spot.y) * signf(usual.y)
	spot.x = maxf(spot.x, AHEAD - NEARER_BESIDE * beside - TUCKS_IN * pressed - usual.x)
	return spot
