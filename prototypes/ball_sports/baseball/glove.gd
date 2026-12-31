class_name Glove
extends RefCounted
## A glove as a cup at the end of the left forearm: a ball that comes in through its mouth stays and pushes hand and arm back;
## one that meets the rim or the back of it bounces off.

const MOUTH := 0.115
const RIM := 0.150
const WEIGHT := 0.6
const BEYOND := 0.14

var man: Man
var at := Vector3.ZERO
var way := Vector3.FORWARD
var was := Vector3.ZERO
var was_way := Vector3.FORWARD
var _begun := false


func _init(who: Man) -> void:
	man = who


## Every short step: it sits beyond the wrist and turns towards what he wants to catch as fast as a wrist does.
func follow(to: Vector3, h: float, comes := Vector3.ZERO) -> void:
	was = at
	was_way = way
	at = man.x[7] + (man.x[7] - man.x[5]).normalized() * BEYOND
	if to.is_finite() and to.distance_squared_to(at) > 0.01:
		var want := (to - at).normalized()
		# Open to where the ball comes from, not to where it is this instant: close by that would swing round with it.
		if comes.length() > 3.0 and comes.dot(at - to) > 0.0:
			want = -comes.normalized()
		var off := way.angle_to(want)
		if off > 0.001 and off < 3.1:
			way = way.slerp(want, minf(1.0, 18.0 * h / off)).normalized()
	if not _begun:
		_begun = true
		was = at
		was_way = way


## "" for nothing, "in" for a catch, "rim" or "back" for a bounce.
func meet(ball: Baseball, h: float) -> String:
	# A ball that lies there, or nearly, he picks up.
	if ball.speed.length() < 2.0 and ball.at.distance_to(at) < 0.20:
		return "in"
	var before := (ball.was - was).dot(was_way)
	var after := (ball.at - at).dot(way)
	var from_front := before > 0.0
	var thick := 0.02 if from_front else -0.02 - Baseball.ROUND
	if (before - thick) * (after - thick) > 0.0 or absf(before - after) < 0.000001:
		return ""
	var share := (before - thick) / (before - after)
	var p := ball.was.lerp(ball.at, share)
	var middle := was.lerp(at, share)
	var aside := (p - middle)
	aside -= way * aside.dot(way)
	var r := aside.length()
	if r > RIM:
		return ""
	var hand := 1.0 / man.light[7] + WEIGHT
	if from_front and r < MOUTH:
		var push := (ball.speed - man.v[7]) * (hand * Baseball.WEIGHT / (hand + Baseball.WEIGHT))
		man.v[7] += push / hand
		return "in"
	var out := way * (1.0 if from_front else -1.0)
	if from_front:
		out = (out + aside / maxf(r, 0.001) * 0.7).normalized()
	var gave := ball._meet(out, man.v[7], 1.0 / hand, 0.25, 0.5)
	man.v[7] -= gave / hand
	ball.at = p + out * 0.002 + ball.speed * (h * (1.0 - share))
	return "rim" if from_front else "back"
