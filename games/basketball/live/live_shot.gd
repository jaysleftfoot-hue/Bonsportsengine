class_name LiveShot
extends RefCounted
## The way a man shoots. He steps into it, the ball dips with his knees and comes up as they straighten, stops at the set point as
## he leaves the floor, and goes off his fingers on the way up. Everybody has his own form, and keeps it all his life. The form is
## how it looks and how long it takes, not how well he shoots: that is ratings.

class Form:
	extends RefCounted
	## Where the ball stops before he pushes it: above his chin, and in front of his face, in metres for a man of 1.95 m.
	var set_up := 0.20
	var set_ahead := 0.20
	## How far to the side of his shooting hand the ball is, so that the elbow is under it.
	var set_aside := 0.12
	## How low the ball goes first, from 0 (straight up from the chest) to 1 (to the belt).
	var dip := 0.5
	## How far a foot is from the middle in his stance, and in the air.
	var stance := 0.24
	var legs := 0.13
	## The feet swing forward as he jumps, or hang under him.
	var swing := 0.05
	## The foot on the side of his shooting hand is in front by this much.
	var lead := 0.08
	## His hips and shoulders are turned a little.
	var turned := 0.14
	## He lets go while he still rises this fast. A high number is a quick shot, a low one is at the top.
	var early := 1.0
	## How long the arms stay up.
	var holds := 0.55
	## Longer or shorter than other men's.
	var pace := 1.0


static func _own(player: Player, which: int) -> float:
	# Every part on its own: with one number for all of them, men a few places apart shot alike.
	return float(hash(Vector2i(player.id, which)) % 10007) / 10007.0


static func form_of(player: Player) -> Form:
	var form := Form.new()
	var skill := clampf((maxf(player.rating("three_point"), player.rating("mid_range")) - 40.0) / 50.0, 0.0, 1.0)
	form.set_up = lerpf(0.17, 0.34, _own(player, 0))
	form.set_ahead = lerpf(0.21, 0.30, _own(player, 1))
	form.set_aside = lerpf(0.09, 0.15, _own(player, 11))
	form.dip = _own(player, 2)
	form.stance = lerpf(0.17, 0.30, _own(player, 3))
	form.legs = lerpf(0.09, 0.19, _own(player, 4))
	form.swing = lerpf(-0.04, 0.16, _own(player, 5))
	form.lead = lerpf(0.03, 0.13, _own(player, 6))
	form.turned = lerpf(0.02, 0.26, _own(player, 7))
	form.early = lerpf(0.75, 1.40, _own(player, 8))
	form.holds = lerpf(0.42, 0.62, _own(player, 9)) + 0.08 * skill
	form.pace = lerpf(0.94, 1.06, _own(player, 10))
	return form


## How deep his knees are at this part of the shot, from 0 to 1: down with the ball, and straight again as he leaves the floor.
static func knees(share: float) -> float:
	const LOWEST := 0.40
	const STRAIGHT := 0.90
	if share < LOWEST:
		return sin(share / LOWEST * PI * 0.5)
	return 0.5 + 0.5 * cos(minf((share - LOWEST) / (STRAIGHT - LOWEST), 1.0) * PI)


## How far the ball is on its way up at this part of the shot: where it is ahead of him and up, before he jumps.
static func ball_place(form: Form, man: LiveMan, share: float, free: bool) -> Vector2:
	var size := man.tall / 1.95
	var chest := man.tall * 0.62
	var low := chest - (0.04 + 0.20 * form.dip) * size
	var set_point := Vector2(form.set_ahead * size, man.tall * 0.87 + form.set_up * size - (0.02 if free else 0.0))
	# Far enough in front of him that the hand across has room before his stomach.
	var gathered := Vector2(lerpf(0.34, 0.42, smoothstep(0.0, 0.25, share)) * size, lerpf(chest, low, smoothstep(0.0, 0.30, share)))
	# Up past the face, close to the body.
	var up := smoothstep(0.24, 0.82, share)
	var at := gathered.lerp(set_point, up)
	at.x += 0.05 * size * sin(PI * up)
	return at
