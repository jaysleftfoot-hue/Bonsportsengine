class_name BseBall
extends RefCounted
## A round ball with a weight, a size and a spin, for sports in which the air matters: it drags, the spin bends its way, and
## what it meets on that way is met, however fast it is. The sport says what kind of ball it is.

var weight := 0.145
var radius := 0.0366
## Where its weight is, as in BseFlight.off_spinning: 0.4 for a solid ball, 2/3 for a skin.
var heavy_rim := 0.4
## Its drag in the air, and what 1,000 turns a minute add.
var drag := 0.3
var drag_spin := 0.0
## How spin bends its way: lift * s / (lift_starts + lift_ends * s), with s the speed of its skin as a share of its own. 0 for not at all.
var lift := 0.0
var lift_starts := 1.0
var lift_ends := 0.0
## The weight of the air in kg/m³, and in how many seconds most of its spin is gone.
var air := 1.2
var spins_for := 20.0

var at := Vector3.ZERO
## Where it was before its last step.
var was := Vector3.ZERO
var speed := Vector3.ZERO
## Radians a second.
var spin := Vector3.ZERO


## What pulls and pushes it now, in m/s².
func push() -> Vector3:
	var fast := speed.length()
	if fast < 0.05:
		return Vector3(0, -BseFlight.PULL, 0)
	var way := speed / fast
	var across := spin - way * spin.dot(way)
	var rate := across.length()
	var press := 0.5 * air * (PI * radius * radius) * fast * fast / weight
	var made := Vector3(0, -BseFlight.PULL, 0) - way * (press * (drag + drag_spin * spin.length() / TAU * 60.0 / 1000.0))
	if rate > 0.1 and lift != 0.0:
		var s := rate * radius / fast
		made += (across / rate).cross(way) * (press * lift * s / (lift_starts + lift_ends * s))
	return made


func fly(time: float) -> void:
	was = at
	var by := push()
	var half := speed + by * (time * 0.5)
	at += half * time
	speed += by * time
	spin *= 1.0 - time / spins_for


## It meets something with `out` pointing out of it, that moves with `its` speed and gives way by `its_light` (one part of its
## weight in kilograms, 0 for the ground). The push on the ball in newton seconds; the other gets the opposite.
func meet(out: Vector3, its: Vector3, its_light: float, keep: float, rubs: float) -> Vector3:
	var into := (speed - its).dot(out)
	if into >= 0.0:
		return Vector3.ZERO
	var push_out := -(1.0 + keep) * into / (1.0 / weight + its_light)
	var skin := speed - its + spin.cross(-out * radius)
	skin -= out * skin.dot(out)
	var slides := skin.length()
	var total := out * push_out
	if slides > 0.0001:
		total -= skin / slides * minf(rubs * push_out, slides / ((1.0 + 1.0 / heavy_rim) / weight + its_light))
	speed += total / weight
	spin += (-out * radius).cross(total) / (heavy_rim * weight * radius * radius)
	return total


## When in its last step it met a capsule that went from `a0`-`b0` to `a`-`b`: the share of the step, or -1.
func reaches(a0: Vector3, b0: Vector3, a: Vector3, b: Vector3, thick: float) -> float:
	return BseSolid.meets(was, at, a0, b0, a, b, thick + radius)
