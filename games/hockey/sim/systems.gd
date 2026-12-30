class_name Systems
extends RefCounted
## The places of the special teams, as LiveGame and the drawings on the tactics page use them.

## "strong" ones are drawn for a puck on the right side and flip with it.
const POWER_SPOTS := {
	"umbrella": [Vector2(10.4, 0), Vector2(14.6, -8.6), Vector2(14.6, 8.6), Vector2(22.6, -3.2), Vector2(24.6, 2.4)],
	"overload": [Vector2(10.4, 1.0), Vector2(17.0, 10.2), Vector2(26.4, 7.4), Vector2(19.6, 3.4), Vector2(24.8, -0.6)],
	"spread": [Vector2(10.0, 0), Vector2(17.8, -9.6), Vector2(17.8, 9.6), Vector2(18.2, 0), Vector2(25.0, 0.6)],
}
## The places of each penalty kill in its own end, forwards first.
const KILL_SPOTS := {
	"box": [Vector2(-15.6, -4.2), Vector2(-15.6, 4.2), Vector2(-23.4, -3.2), Vector2(-23.4, 3.2)],
	"diamond": [Vector2(-13.4, 0), Vector2(-18.8, 5.4), Vector2(-19.4, -5.4), Vector2(-24.2, 0)],
	"pressure": [Vector2(-15.0, -4.4), Vector2(-15.0, 4.4), Vector2(-23.0, -3.4), Vector2(-23.0, 3.4)],
}
const TRIANGLE: Array[Vector2] = [Vector2(-15.0, 0), Vector2(-22.8, -3.0), Vector2(-22.8, 3.0)]
