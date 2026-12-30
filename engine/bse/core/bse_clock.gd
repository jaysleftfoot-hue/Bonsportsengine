class_name BseClock
extends RefCounted
## Turns the uneven time between pictures into even steps of a simulation. The simulation decides how long a step is, and the
## picture is drawn somewhere between the last two of them. How fast one watches changes how many steps there are in a
## picture, never what happens in a step.
##
##   var passed := clock.add(delta, speed)
##   while clock.due():
##       clock.take()
##       game.step()
##       clock.done()
##   draw(clock.share())

## After every step, once the simulation has done it.
signal stepped(tick: int)

## A picture that took longer than this counts as this long, so that a hitch doesn't turn into a burst, in seconds.
const LONGEST := 0.1

## How long a step is, in seconds of the game.
var step := 0.05
var paused := false
## Steps so far.
var tick := 0
## Time that hasn't been used for a step yet, in seconds of the game.
var left := 0.0
var _once := 0


func _init(step_length := 0.05) -> void:
	step = step_length


## Time has passed on the screen. Returns how much that is in the game.
func add(delta: float, rate := 1.0) -> float:
	var passed := minf(delta, LONGEST) * rate
	if paused:
		# Only the steps that were asked for one by one.
		passed = _once * step
		_once = 0
	left += passed
	return passed


## Whether there is time for another step.
func due() -> bool:
	return left >= step


## Uses up the time of one step.
func take() -> void:
	left -= step


func done() -> void:
	tick += 1
	stepped.emit(tick)


## One step while everything else stands still.
func single_step() -> void:
	if paused:
		_once += 1


## How far the picture is between the last two steps, from 0 to 1.
func share() -> float:
	return clampf(left / step, 0.0, 1.0)
