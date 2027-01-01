class_name BseBugState
extends RefCounted
## What a score graphic shows at one moment. Side 0 is the home team and 1 the away team. What only one sport has, such as
## who is on base, belongs in `extra`, or in a class of the game that extends this one and also compares it in is_same().

var points: Array[int] = [0, 0]
## The one number per team that this sport shows next to the score, such as shots or fouls. See BseBugSport.stat_name.
var stat: Array[int] = [0, 0]
## Timeouts left. A number below 0 means that nobody knows, and then none are drawn.
var timeouts: Array[int] = [-1, -1]
## Such as "1ST", "OT" or "2OT". Empty when the clock says it all.
var period := "1ST"
## The time left, or a word such as "END" or "FINAL".
var clock := "20:00"
## How much of the period is left, from 0 to 1.
var share := 1.0
## The side with the ball, or -1.
var ball := -1
## Seconds, or -1 when it is off.
var shot_clock := -1
var finished := false
var winner := -1
## What just happened to be celebrated, or "".
var big := ""
## What the sport's own panel shows. See BseBugSport.paint_panel().
var extra := {}


## Whether a graphic would look the same. What is celebrated doesn't count.
func is_same(other: BseBugState) -> bool:
	return clock == other.clock and points == other.points and stat == other.stat and timeouts == other.timeouts and period == other.period \
		and ball == other.ball and shot_clock == other.shot_clock and finished == other.finished and extra == other.extra
