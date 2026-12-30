class_name ShotStyle
extends RefCounted
## How a player goes about shooting, and how he feels about standing in front of somebody else's shot. Both come from
## tendencies he already has, so nothing new is saved: "shoot" and "risk" for his own shots, "block" for other people's.
## Two players with the same ratings and different styles play differently, and a team full of one kind shoots more or
## less than a team full of another.

## For each style:
##   volume   how often he shoots, against the usual
##   lane     how much a body in the way puts him off, from 0 (not at all) to 1
##   pressed  how much he still shoots with a man on him, from 0 to 1
##   floor    the least he will shoot from anywhere in their end, each time he thinks
##   wild     how far his shots stray, against the usual
const STYLES := {
	"Shy": {"volume": 0.6, "lane": 0.95, "pressed": 0.4, "floor": 0.0, "wild": 0.95},
	"Calculated": {"volume": 0.9, "lane": 0.97, "pressed": 0.6, "floor": 0.0, "wild": 0.82},
	"Balanced": {"volume": 1.0, "lane": 0.85, "pressed": 0.7, "floor": 0.0, "wild": 1.0},
	"Fearless": {"volume": 1.3, "lane": 0.45, "pressed": 1.0, "floor": 0.015, "wild": 1.05},
	"Reckless": {"volume": 1.6, "lane": 0.25, "pressed": 0.9, "floor": 0.035, "wild": 1.3},
}


## "Shy", "Calculated", "Balanced", "Fearless" or "Reckless".
static func of(player: Player) -> String:
	var often := player.tendency("shoot")
	var bold := player.tendency("risk")
	if often < -0.3:
		return "Shy"
	if often > 0.15:
		return "Reckless" if bold > 0.25 else "Fearless"
	if bold < -0.2:
		return "Calculated"
	return "Balanced"


static func numbers(player: Player) -> Dictionary:
	return STYLES[of(player)]


## How ready he is to get in front of a shot, from 0.05 to 0.95.
static func blocks(player: Player) -> float:
	return clampf(0.45 + 0.45 * player.tendency("block") + (player.rating("defense") - 60.0) * 0.004, 0.05, 0.95)


## What kind of shot blocker that makes him.
static func blocker(player: Player) -> String:
	var ready := blocks(player)
	if ready < 0.3:
		return "Shy"
	if ready > 0.7:
		return "Reckless" if player.tendency("risk") > 0.2 else "Fearless"
	return "Calculated" if player.tendency("risk") < -0.2 else "Balanced"
