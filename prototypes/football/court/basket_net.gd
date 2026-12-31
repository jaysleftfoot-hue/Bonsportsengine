class_name BasketNet
extends MultiMeshInstance3D
## A net of cord that hangs from the rim, and that a ball pushes around and is slowed by. It rests when nothing touches it.

const LOOPS := 12
## How wide the net is on the way down, in meters.
const SHAPE: Array[float] = [0.229, 0.214, 0.192, 0.168, 0.150, 0.141, 0.140, 0.147]
const LONG := 0.43
const CORD := 0.0032
const PULL := 9.8
const KEEP := 0.982

var _now := PackedVector3Array()
var _before := PackedVector3Array()
var _rest := PackedVector3Array()
var _from := PackedInt32Array()
var _to := PackedInt32Array()
var _length := PackedFloat32Array()
var _balls: Array[Ball] = []
var _still := 0


func _ready() -> void:
	for row in SHAPE.size():
		for i in LOOPS:
			var angle := TAU * (i + (0.5 if row % 2 == 1 else 0.0)) / LOOPS
			_rest.append(Vector3(cos(angle) * SHAPE[row], -LONG * row / (SHAPE.size() - 1), sin(angle) * SHAPE[row]))
			if row > 0:
				# Every knot hangs from two in the row above.
				var other := (i + 1) % LOOPS if row % 2 == 1 else (i + LOOPS - 1) % LOOPS
				for above: int in [i, other]:
					_from.append((row - 1) * LOOPS + above)
					_to.append(row * LOOPS + i)
	_now = _rest.duplicate()
	_before = _rest.duplicate()
	for i in _from.size():
		_length.append(_rest[_from[i]].distance_to(_rest[_to[i]]))
	var cord := CylinderMesh.new()
	cord.top_radius = CORD
	cord.bottom_radius = CORD
	cord.height = 1.0
	cord.radial_segments = 6
	cord.rings = 1
	var look := Build.paint(Color(0.97, 0.97, 0.95), 0.85)
	look.backlight_enabled = true
	look.backlight = Color(0.25, 0.25, 0.25)
	cord.material = look
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = cord
	multimesh.instance_count = _from.size()
	custom_aabb = AABB(Vector3(-0.5, -0.8, -0.5), Vector3(1, 1.2, 1))
	_draw_cords()
	var zone := Area3D.new()
	var tube := CylinderShape3D.new()
	tube.radius = 0.36
	tube.height = 0.8
	Build.solid(zone, tube, Vector3(0, -0.25, 0))
	zone.body_entered.connect(func(body: Node3D) -> void:
		if body is Ball:
			_balls.append(body)
			_still = 0)
	zone.body_exited.connect(func(body: Node3D) -> void:
		if body is Ball:
			_balls.erase(body))
	add_child(zone)


func _physics_process(delta: float) -> void:
	if _still > 60 and _balls.is_empty():
		return
	var moved := 0.0
	var pull := Vector3(0, -PULL * delta * delta, 0)
	for i in range(LOOPS, _now.size()):
		var at := _now[i]
		var step := (at - _before[i]) * KEEP
		_before[i] = at
		# Stiff cord always wants a little to go back to its shape.
		_now[i] = at + step + pull + (_rest[i] - at) * 0.012
		moved = maxf(moved, step.length_squared())
	for turn in 5:
		for i in _from.size():
			var a := _from[i]
			var b := _to[i]
			var gap := _now[b] - _now[a]
			var far := gap.length()
			if far <= _length[i]:
				continue
			var fix := gap * ((far - _length[i]) / far)
			if a < LOOPS:
				_now[b] -= fix
			else:
				_now[a] += fix * 0.5
				_now[b] -= fix * 0.5
		if turn >= 3:
			for ball in _balls:
				_push(ball, delta)
	_still = 0 if moved > 0.0000004 else _still + 1
	_draw_cords()


## Knots can't be inside the ball. What pushes them out slows the ball.
func _push(ball: Ball, delta: float) -> void:
	# Where it will be when this is drawn.
	var middle := to_local(ball.global_position + ball.linear_velocity * delta)
	var size := Ball.RADIUS + CORD
	var pushed := Vector3.ZERO
	var off := Vector3(middle.x, 0, middle.z)
	var inside := off.length() < 0.2 and middle.y < 0.06
	for i in range(LOOPS, _now.size()):
		var gap := _now[i] - middle
		if absf(gap.y) >= size:
			continue
		var flat := Vector3(gap.x, 0, gap.z)
		var wide := sqrt(size * size - gap.y * gap.y)
		var way := Vector3(_rest[i].x, 0, _rest[i].z).normalized()
		# With the ball inside, a cord stays on its own side of it. From outside, the ball only presses on it.
		if flat.length() < wide or (inside and flat.dot(way) < 0.0):
			var out := ((flat + way * size * 0.7).normalized() if inside else flat.normalized()) * wide
			pushed += out - flat
			_now[i] += out - flat
	if pushed != Vector3.ZERO:
		var speed := ball.linear_velocity
		if inside:
			ball.apply_central_force(Vector3(-speed.x * 5.0, -minf(speed.y, 0.0) * 1.6, -speed.z * 5.0) - global_basis * off * 70.0)
		else:
			ball.apply_central_impulse(global_basis * (-pushed).limit_length(0.05) * 12.0 * delta)


func _draw_cords() -> void:
	for i in _from.size():
		var a := _now[_from[i]]
		var way := _now[_to[i]] - a
		var turn := Build.along(way)
		turn.y = way
		multimesh.set_instance_transform(i, Transform3D(turn, a + way * 0.5))
