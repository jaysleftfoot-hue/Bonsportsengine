class_name BuildCut
extends RefCounted
## How the shared uniform is cut for ball players, and what a big belly does to it. Everything is in metres on the model at rest.
## tests/bake_clothes.gd uses it once and stores the result; nothing of this runs in a game.

## How wide a leg of the trousers is next to the cloth as it was modelled, by height. A thigh isn't a ham, and below the knee the
## cloth hangs instead of clinging to the calf.
const LONG := [[0.08, 1.18], [0.14, 1.20], [0.22, 1.18], [0.32, 1.14], [0.42, 1.06], [0.52, 1.06], [0.62, 1.02], [0.72, 0.93], [0.82, 0.885], [0.92, 0.90], [1.00, 0.95], [1.08, 1.0]]
const SHORT := [[0.30, 1.0], [0.36, 1.02], [0.44, 1.04], [0.52, 1.05], [0.62, 1.02], [0.72, 0.93], [0.82, 0.885], [0.92, 0.90], [1.00, 0.95], [1.08, 1.0]]
const HIP := Vector3(0.115, 1.074, -0.040)
const KNEE := Vector3(0.162, 0.604, -0.022)
const ANKLE := Vector3(0.209, 0.099, -0.036)


static func _row(rows: Array, y: float) -> float:
	for i in range(1, rows.size()):
		if y < rows[i][0] or i == rows.size() - 1:
			return lerpf(rows[i - 1][1], rows[i][1], smoothstep(rows[i - 1][0], rows[i][0], y))
	return 1.0


static func trousers(p: Vector3, long: bool) -> Vector3:
	if p.y > 1.09:
		return p
	var side := signf(p.x) if p.x != 0.0 else 1.0
	var a := HIP
	var b := KNEE
	if p.y < KNEE.y:
		a = KNEE
		b = ANKLE
	var middle := a.lerp(b, clampf((a.y - p.y) / (a.y - b.y), 0.0, 1.2))
	middle.x *= side
	var wide := _row(LONG if long else SHORT, p.y)
	# Up at the hips both legs are one, and only the outside comes in.
	var one := smoothstep(0.88, 0.98, p.y)
	middle.x *= 1.0 - one
	return Vector3(middle.x + (p.x - middle.x) * wide, p.y, middle.z + (p.z - middle.z) * lerpf(wide, 1.0, one * 0.6))


## Where a big belly pushes a place on the clothes, for a full one.
static func belly(p: Vector3, belt := false) -> Vector3:
	var front := smoothstep(-0.075, 0.085, p.z)
	var across := exp(-pow(absf(p.x) / 0.165, 2.6))
	# Fullest a hand above the belt, and it hangs a little over it.
	var up := exp(-pow(absf(p.y - 1.225) / (0.175 if p.y > 1.225 else 0.120), 2.4))
	var out := 0.080 * front * across * up
	# The sides and the back of the waist.
	var round := exp(-pow((p.y - 1.17) / 0.12, 2.0))
	var off := Vector3(p.x, 0, p.z + 0.03)
	var way := off.normalized() if off.length() > 0.02 else Vector3.BACK
	var arm := 1.0 - smoothstep(0.200, 0.235, absf(p.x)) if p.y > 1.12 else 1.0
	var made := Vector3(0, -0.010 * front * across * up, out) + way * (0.020 * round * arm)
	# The belt goes under it.
	var low := exp(-pow((p.y - 1.115) / 0.060, 2.0)) * front * across
	made += Vector3(0, -0.022 * low, 0)
	# The shirt blouses over the belt, and the belt sinks in behind.
	if p.z < 0.0:
		made -= way * (0.012 * exp(-pow((p.y - 1.115) / 0.035, 2.0))) * smoothstep(0.0, -0.06, p.z) * (1.0 if belt else 0.0)
	return made * (arm if not belt else 1.0)


## The shirt is tucked in and hangs a finger over the belt.
static func shirt(p: Vector3) -> Vector3:
	var off := Vector3(p.x, 0, p.z + 0.03)
	return p + off.normalized() * 0.008 * exp(-pow((p.y - 1.168) / 0.024, 2.0))
