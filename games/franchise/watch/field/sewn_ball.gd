class_name SewnBall
extends MeshInstance3D
## The ball everybody sees: leather and red stitches, lying in a hand or a glove, turning in the air, rolling on the ground.

## How it lies in a hand that throws it: two fingers across the seam where it is widest apart, so that four seams go round.
const GRIP := Basis(Vector3(-0.70711, 0.70711, 0), Vector3(0.70711, 0.70711, 0), Vector3(0, 0, -1))
const SHADER := preload("res://watch/field/sewn_ball.gdshader")

var _turn := Basis()
## How it lies to who has it.
var _lies := Basis()
var _holder := ""
var _row := {}
## Radians a second in the air.
var _spin := Vector3.ZERO
var _was := Vector3.INF
var _leather := ShaderMaterial.new()


func _init() -> void:
	var round := SphereMesh.new()
	round.radius = BallFlight.ROUND
	round.height = BallFlight.ROUND * 2.0
	round.radial_segments = 40
	round.rings = 20
	mesh = round
	_leather.shader = SHADER
	material_override = _leather


## Somebody has it. frame is how his hand or the leather of his glove is turned, who a name for that hand.
func lies(frame: Basis, who: String, in_hand: bool, dt: float, snap := false) -> void:
	frame = frame.orthonormalized()
	if snap:
		_lies = GRIP
	elif who != _holder:
		_lies = (frame.inverse() * _turn).orthonormalized()
	_holder = who
	_row = {}
	_was = Vector3.INF
	if in_hand:
		# His fingers look for the seam.
		_lies = Basis(_lies.get_rotation_quaternion().slerp(GRIP.get_rotation_quaternion(), 1.0 - exp(-16.0 * dt)))
	_turn = frame * _lies
	_shows(Vector3.ZERO)


## It is on its way. row is its row in the play, tells how it was thrown; slow how fast the picture runs.
func flies(at: Vector3, row: Dictionary, dt: float) -> void:
	var speed := (at - _was) / dt if _was.is_finite() and dt > 0.0 else Vector3.ZERO
	_was = at
	if not is_same(row, _row):
		_row = row
		_holder = ""
		var points: PackedVector3Array = row["points"]
		speed = (points[1] - points[0]) / BallFlight.STEP if points.size() > 1 else Vector3.ZERO
		# Thrown and hit balls turn backwards; the plan says what a pitch does.
		_spin = BallFlight.whirl(speed, row.get("rpm", 1700.0), row.get("side", 0.0)) if speed.length() > 0.5 else Vector3.ZERO
	elif at.y < BallFlight.high(at) + BallFlight.ROUND * 1.3 and speed.length() < 90.0:
		_spin = Vector3.UP.cross(speed) / BallFlight.ROUND
	var angle := _spin.length() * dt
	if angle > 0.0001:
		_turn = (Basis(_spin.normalized(), fmod(angle, TAU)) * _turn).orthonormalized()
	_shows(_turn.inverse() * _spin.normalized() * minf(angle, TAU) if angle > 0.03 else Vector3.ZERO)


func _shows(sweep: Vector3) -> void:
	basis = _turn
	_leather.set_shader_parameter("sweep", sweep)
