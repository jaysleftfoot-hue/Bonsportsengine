class_name ShotTouch
extends RefCounted
## How cleanly a player lets go of the ball: how far off, as a share, his aim and his strength usually are. The ball and the rim do
## the rest. Smaller is better. About 0.015 is a decent college shooter without anyone near him.

## A ball let go at the full reach of the arm meets the rim better than one from the forehead, so the hands may be this much worse.
const HIGH := 1.13


static func free_throw(player: Player) -> float:
	return 0.0176 * exp(-(player.rating("free_throw") - 65) * 0.0135)


## `back` is how much farther out the three-point line is than in college. Whoever plays with that line has the strength for it.
static func jumper(player: Player, far: float, back := 0.0) -> float:
	far -= back * smoothstep(4.0, 7.0, far)
	var rating := lerpf(player.rating("mid_range"), player.rating("three_point"), smoothstep(5.4, 6.7, far))
	# Long shots take strength that a close one doesn't.
	var error := lerpf(0.0125, 0.0124, smoothstep(5.4, 6.7, far)) * exp(-(rating - 61) * 0.0085) * (1.0 + maxf(far - 7.2, 0.0) * 0.16)
	return lerpf(finish(player, false) * 0.8, error, smoothstep(2.0, 4.0, far))


## At the rim, where only the hands and the balance count.
static func finish(player: Player, moving: bool) -> float:
	var rating: float = player.rating("driving_layup") if moving else maxf(player.rating("close_shot"), player.rating("post_control"))
	return 0.052 * exp(-(rating - 62) * 0.012)


## What it looks like from where he stands: how often a shot this clean falls from this far. Players decide with it.
static func chance(far: float, error: float) -> float:
	return 1.0 / (1.0 + pow(maxf(far, 1.0) * error / (0.086 if far < 3.0 else 0.0735), 2.2))


## The speed of a layup from here: straight over the front of the rim, or off the glass from the side.
static func lay_up(from: Vector3, way: float, error: float, rng: RandomNumberGenerator) -> Vector3:
	var rim := Vector3(BallFlight.HOOP_X * way, Basket.HEIGHT, 0)
	var flat := Vector2(rim.x - from.x, rim.z - from.z)
	var side_on := absf(flat.y) / maxf(flat.length(), 0.01)
	var to := rim
	if flat.x * way > -0.1 and side_on > 0.42 and side_on < 0.93 and flat.length() < 2.6:
		# Off the glass: aimed at the hoop as the mirror shows it, a little further for what the glass takes.
		var plane := Basket.GLASS - BallFlight.R
		to = rim + Vector3(way * (plane + plane / BallFlight.BOARD), 0.12, 0)
		to.z = from.z + (rim.z - from.z) * (absf(to.x - from.x) / maxf(absf(rim.x - from.x) + 2.0 * plane, 0.05)) * 1.04
	# From right under it only a steep one gets over the iron.
	var angle := deg_to_rad(lerpf(80.0, 60.0, smoothstep(0.35, 1.0, flat.length())) if to == rim else 60.0)
	var go := BallFlight.throw(from, to, angle)
	var shaky := error * 1.35
	return go + Vector3(rng.randfn(0, shaky), rng.randfn(0, shaky), rng.randfn(0, shaky)) * go.length() * 0.5
