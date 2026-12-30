class_name Goaltending
extends RefCounted
## What each of a goalie's ratings is worth against each kind of shot. Every set adds up to 1, so an average goalie stops as
## many as ever, and together they come to about what Player.OVERALL_WEIGHTS says, so equally good goalies win as often.
## Goalie IQ does more than this: it is also most of his reads, decisions and post play, see Sense.

## From the point and from outside he has time: whoever stays on his feet covers the top corners and follows the puck.
const FAR := {"goalie_iq": 0.20, "stand_up": 0.32, "positioning": 0.28, "reflexes": 0.10, "butterfly": 0.10}
## From the slot and in close most shots are low: down on his pads, and quick.
const CLOSE := {"goalie_iq": 0.20, "butterfly": 0.27, "reflexes": 0.28, "positioning": 0.19, "stand_up": 0.06}
## Someone carrying the puck around him: whoever drops too soon is beaten.
const AROUND := {"goalie_iq": 0.20, "reflexes": 0.45, "stand_up": 0.20, "positioning": 0.10, "butterfly": 0.05}
## A shooter alone in a shootout.
const ALONE := {"goalie_iq": 0.20, "reflexes": 0.28, "positioning": 0.22, "butterfly": 0.18, "stand_up": 0.12}


static func skill(goalie: Player, parts: Dictionary) -> float:
	var total := 0.0
	for key: String in parts:
		total += goalie.rating(key) * float(parts[key])
	return total
