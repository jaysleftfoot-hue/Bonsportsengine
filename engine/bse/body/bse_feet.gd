class_name BseFeet
extends RefCounted
## Two feet in shoes that stay where they are while they are down. It says where each foot is on the floor, which one is up and how far
## it is on its way, for somebody who stands, walks or runs; BseLimb bends the legs to them. Bodies move, feet follow in steps, and a foot
## on the floor never slides. Skates and wheels glide, so they are not for this.
## Either set `at`, `speed` and `face` before every step, or write a class of your own that answers where() and goes() itself.

class Foot:
	var at := Vector2.ZERO
	var from := Vector2.ZERO
	var yaw := 0.0
	var from_yaw := 0.0
	var is_down := true
	## In the air: how far it is, from 0 to 1, and how long the whole way takes.
	var share := 0.0
	var takes := 0.24


## How far the hips get from a foot that stays where it is, for somebody of 1.95 m.
const REACH := 0.62

## Left and right.
var feet: Array[Foot] = [Foot.new(), Foot.new()]
var at := Vector2.ZERO
var speed := Vector2.ZERO
var face := Vector2(0, 1)
## How low he stands, from 0 to 1, and how tall he is in metres.
var low := 0.0
var tall := 1.95
## Seconds in a step of the clock.
var tick := 1.0 / 60.0
## The way his hips point, and how far he is in a double step (it starts as the left foot lands).
var hips := 0.0
var phase := 0.0

var _gait := false
var _stand := 0.5


func where() -> Vector2:
	return at


func goes() -> Vector2:
	return speed


func height() -> float:
	return tall


func lowers() -> float:
	return low


## Nobody knows yet where the feet were, so they are where they belong.
func place(wide := 0.15) -> void:
	hips = yaw_of(face)
	_gait = false
	for i in 2:
		feet[i].at = home(i, wide)
		feet[i].yaw = hips
		feet[i].is_down = true


## One step of the clock for somebody who only stands and runs.
func follow() -> void:
	hips = lerp_angle(hips, hips_to(face, goes()), 0.42)
	var fast := goes().length()
	if fast < 0.45:
		_gait = false
		for i in 2:
			settle(i, home(i, lerpf(0.13, 0.27, lowers())), hips + (0.17 if i == 0 else -0.17) * (1.0 + lowers()), 0.24)
	else:
		run(fast)


## He is on his way somewhere, one step after the other, and not standing.
func walks() -> bool:
	return _gait


func reach() -> float:
	return REACH * height() / 1.95


static func yaw_of(way: Vector2) -> float:
	return atan2(way.x, way.y)


## The way hips point for somebody who looks one way and runs another.
static func hips_to(looks: Vector2, runs: Vector2) -> float:
	var to := yaw_of(looks)
	var fast := runs.length()
	if fast > 1.6:
		var off := angle_difference(to, yaw_of(runs))
		if absf(off) < 2.0:
			to += clampf(off, -1.05, 1.05) * smoothstep(1.6, 3.6, fast)
	return to


## The place beside him where a foot belongs.
func home(foot: int, wide: float, ahead := 0.0) -> Vector2:
	var forward := Vector2(sin(hips), cos(hips))
	var left := Vector2(forward.y, -forward.x)
	return where() + left * wide * (1.0 if foot == 0 else -1.0) + forward * ahead


## Lifts a foot. It takes so long to its next place.
func lift(i: int, takes: float) -> void:
	var foot := feet[i]
	foot.is_down = false
	foot.from = foot.at
	foot.from_yaw = foot.yaw
	foot.share = 0.0
	foot.takes = takes


## Moves a foot in the air on. True as it comes down.
func swing(i: int, to: Vector2, yaw: float) -> bool:
	var foot := feet[i]
	foot.share = minf(foot.share + tick / maxf(foot.takes, 0.03), 1.0)
	var u := foot.share
	foot.at = foot.from.lerp(to, u * u * (3.0 - 2.0 * u))
	foot.yaw = lerp_angle(foot.from_yaw, yaw, minf(u * 1.3, 1.0))
	if u >= 1.0:
		foot.is_down = true
		return true
	return false


## How long a foot in the air still takes.
func left(i: int) -> float:
	return (1.0 - feet[i].share) * feet[i].takes


## A foot of somebody who stands: it only moves when it is no longer where it belongs, and one goes at a time. `quick` lets it come up
## while the other one is nearly down.
func settle(i: int, to: Vector2, yaw: float, takes: float, quick := false) -> void:
	var foot := feet[i]
	if foot.is_down:
		var other := feet[1 - i]
		var off := foot.at.distance_to(to) > 0.13 or absf(angle_difference(foot.yaw, yaw)) > 0.55
		if not off or not (other.is_down or (quick and other.share > 0.55)):
			return
		lift(i, takes)
	foot.takes = takes
	swing(i, to, yaw)


## Steps a second, how much of one a foot is down and how far ahead it lands. The numbers are those of recordings of real people.
func pace(fast: float) -> float:
	var runs := smoothstep(1.7, 3.5, fast)
	_stand = lerpf(0.53, 0.35, runs)
	return lerpf(0.96 * clampf(sqrt(fast / 1.3), 0.65, 1.45), 1.58 * clampf(sqrt(fast / 3.9), 0.65, 1.45), runs) / sqrt(height() / 1.95)


## A step of the clock of a walk or a run.
func run(fast: float) -> void:
	var often := pace(fast)
	var far := reach()
	_stand = minf(_stand, far * 1.5 * often / fast)
	if not _gait:
		_gait = true
		if feet[0].is_down == feet[1].is_down:
			# The foot that is further behind goes first.
			var behind := 0 if feet[0].at.dot(goes()) < feet[1].at.dot(goes()) else 1
			phase = fposmod(_stand * 0.97 + 0.5 * behind, 1.0)
		else:
			var i := 0 if not feet[0].is_down else 1
			phase = fposmod(_stand + feet[i].share * (1.0 - _stand) + 0.5 * i, 1.0)
	phase = fposmod(phase + often * tick, 1.0)
	var wide := 0.10 + 0.06 * lowers()
	for i in 2:
		var foot := feet[i]
		var q := fposmod(phase - 0.5 * i, 1.0)
		if q < _stand:
			foot.is_down = true
			var gap := foot.at - home(i, wide)
			if gap.length() > far + 0.06:
				foot.at = home(i, wide) + gap.limit_length(far + 0.06)
			continue
		if foot.is_down:
			lift(i, (1.0 - _stand) / often)
		foot.share = (q - _stand) / (1.0 - _stand)
		foot.takes = (1.0 - _stand) / often
		var u := foot.share
		var rest := (1.0 - u) * foot.takes
		var to := home(i, wide) + goes() * (rest + _stand / often * lerpf(0.38, 0.22, smoothstep(1.7, 3.5, fast)))
		foot.at = foot.from.lerp(to, u * u * (3.0 - 2.0 * u))
		foot.at = home(i, wide) + (foot.at - home(i, wide)).limit_length(far + 0.10)
		foot.yaw = lerp_angle(foot.from_yaw, hips, minf(u * 1.4, 1.0))
