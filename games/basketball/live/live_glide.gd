class_name LiveGlide
extends RefCounted
## One number that goes after another without a kink. It keeps up with something that moves evenly, and is soon on something that jumped.

var at := 0.0
var speed := 0.0
var _goal := 0.0


## Something else moved it here.
func put(here: float) -> void:
	at = here
	speed = 0.0
	_goal = here


## quick: how soon it is there, as one over the seconds. fastest: how fast a goal may move and still be kept up with, per second.
func step(goal: float, time: float, quick: float, fastest := 0.0) -> float:
	if time <= 0.0:
		return at
	var goes := clampf((goal - _goal) / time, -fastest, fastest)
	# What it is off by now, had the goal moved like that all along.
	var off := at - (goal - goes * time)
	var pace := speed - goes
	var push := pace + quick * off
	var fades := exp(-quick * time)
	at = goal + (off + push * time) * fades
	speed = goes + (pace - quick * push * time) * fades
	_goal = goal
	return at
