class_name LiveCamera
extends Camera3D
## The camera of a broadcast: high at midcourt across from the benches. It turns and zooms with the ball, a little late and never in jerks.

const HIGH := 7.4
## How fast it catches up, and how far the ball may be from the middle of the picture before it does.
const SMOOTH := 3.2
const FREE := 0.7

var back := 19.0
var _focus := Vector3(0, 1.4, 0)
var _pace := Vector3.ZERO
var _wide := 29.0


## Where it stands in a gym with this many rows.
func stand_in(rows: int) -> void:
	back = minf(20.5, Gym.SIDE + rows * Gym.DEEP + 1.0)
	near = 0.3
	far = 90.0


func follow(ball: Vector3, attack: int, way: float, delta: float) -> void:
	# In the half court it shows the whole half: the ball leads, and the basket pulls.
	var x := ball.x
	if attack >= 0 and ball.x * way > 1.0:
		x = lerpf(ball.x, way * 8.6, 0.55)
	elif attack >= 0:
		x = ball.x + way * 1.6
	x = clampf(x, -9.2, 9.2)
	var to := Vector3(x, 0.75 + maxf(ball.y - 3.8, 0.0) * 0.3, ball.z * 0.12)
	var gap := to - _focus
	gap.x = signf(gap.x) * maxf(absf(gap.x) - FREE, 0.0)
	var step := minf(delta, 0.1)
	# A spring that never swings past.
	_pace += (gap * SMOOTH * SMOOTH - _pace * 2.0 * SMOOTH) * step
	_focus += _pace * step
	var far_off := absf(_focus.x)
	_wide = lerpf(_wide, 29.0 - 3.0 * smoothstep(4.0, 9.0, far_off), 1.0 - exp(-step * 1.5))
	place()


func jump(ball: Vector3) -> void:
	_focus = Vector3(clampf(ball.x, -9.0, 9.0), 0.75, 0)
	_pace = Vector3.ZERO
	place()


func place() -> void:
	fov = _wide
	look_at_from_position(Vector3(_focus.x * 0.42, HIGH, back), _focus)


## A replay: low, from beside the basket, the lane or the wing. side is the half of the floor the play was in, so that neither the board
## nor what it hangs on comes between.
func look_again(ball: Vector3, end: float, angle: int, side := 1.0) -> void:
	var from := Vector3(end * 13.0, 2.3, 7.4 * side) if angle == 0 else (Vector3(end * 6.0, 2.2, 8.2 * side) if angle == 1 else Vector3(end * 3.2, 3.1, 4.6 * side))
	var to := Vector3(end * 12.0, 2.2, 0).lerp(Vector3(ball.x, maxf(ball.y, 1.9), ball.z), 0.35)
	fov = 46.0
	look_at_from_position(from, to)
