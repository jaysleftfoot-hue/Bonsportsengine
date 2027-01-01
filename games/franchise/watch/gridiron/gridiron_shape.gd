class_name GridironShape
extends BodyShape
## The build of a football player, made to fit his body in the physics: the same bones, as long as they are there. Weight goes on
## the way it does in football: a lineman's belly, hips and thighs, and a back's or receiver's thighs and shoulders.

const FOOTBALL := {
	"pelvis": Vector2(-0.005, 0.010), "spine": Vector2(0.0, 0.0), "chest": Vector2(0.030, 0.035), "clavicle": Vector2(0.030, 0.030), "upper": Vector2(0.075, 0.075),
	"forearm": Vector2(0.060, 0.060), "thigh": Vector2(0.030, 0.030), "shin": Vector2(0.030, 0.030),
}

## What each job adds to that. How a belly hangs and where the muscles lie is sewn into the clothes, which each build has its own of.
const JOBS := {
	"line": {"pelvis": Vector2(0.02, 0.03), "spine": Vector2(0.02, 0.01), "chest": Vector2(0.02, 0.03), "upper": Vector2(0.05, 0.05), "forearm": Vector2(0.05, 0.05), "thigh": Vector2(-0.02, -0.02), "shin": Vector2(-0.02, -0.02)},
	"end": {"spine": Vector2(-0.02, -0.02), "upper": Vector2(0.03, 0.03), "forearm": Vector2(0.03, 0.03), "thigh": Vector2(-0.02, -0.02)},
	"backer": {"spine": Vector2(-0.01, 0.0), "upper": Vector2(0.03, 0.03), "forearm": Vector2(0.03, 0.03), "thigh": Vector2(-0.01, -0.01)},
	"back": {"spine": Vector2(-0.02, -0.02), "upper": Vector2(0.04, 0.04), "thigh": Vector2(0.03, 0.03), "shin": Vector2(0.03, 0.03)},
	"wide": {"pelvis": Vector2(-0.04, -0.03), "spine": Vector2(-0.04, -0.03), "chest": Vector2(-0.05, -0.04), "clavicle": Vector2(-0.03, -0.03), "upper": Vector2(-0.05, -0.05), "forearm": Vector2(-0.03, -0.03), "thigh": Vector2(-0.05, -0.05), "shin": Vector2(-0.04, -0.04)},
	"cover": {"pelvis": Vector2(-0.02, -0.01), "spine": Vector2(-0.03, -0.02), "chest": Vector2(-0.03, -0.02), "clavicle": Vector2(-0.02, -0.02), "upper": Vector2(-0.01, -0.01), "thigh": Vector2(-0.01, -0.01)},
	"passer": {"spine": Vector2(-0.01, 0.0), "chest": Vector2(-0.04, -0.03), "clavicle": Vector2(-0.03, -0.03), "upper": Vector2(-0.05, -0.05), "forearm": Vector2(-0.03, -0.03), "thigh": Vector2(-0.05, -0.05), "shin": Vector2(-0.03, -0.03)},
}
## How far the pads and shoulders of each job reach out from the usual, in metres.
const OUT := {"line": 0.010, "back": -0.010, "wide": -0.024, "cover": -0.021, "passer": -0.021}

## How far forward his belly hangs, in metres.
var hangs := 0.0


func _init(player: Player, job := "") -> void:
	super(player)
	frame = FOOTBALL.duplicate()
	for kind: String in JOBS.get(job, {}):
		frame[kind] = (frame.get(kind, Vector2.ZERO) as Vector2) + (JOBS[job][kind] as Vector2)
	hips_in = 0.0
	var size := player.height * 0.0254 / 1.93
	legs = size / even * 0.988
	arms = size / even
	upper_arms = arms
	forearms = arms
	trunk = size / even
	heavy = clampf((sqrt(player.weight / 200.0 / (player.height / MODEL_HEIGHT)) - 1.0) / HEAVY_BUILD, -1.2, 3.6)
	shoulders = 0.012 + 0.004 * heavy + SHOULDER * (size / even - 1.0) + float(OUT.get(job, 0.0))
	hangs = 0.005 * clampf(heavy - 1.6, 0.0, 1.6) if job == "line" else 0.0


## His head sits this much lower on his shoulders than a basketball player's, in metres: the neck is short, and the helmet is close above
## the pads. It brings the head to where it is in the physics.
const NECK_SHORTER := 0.022


func apply(model: Node3D, skeleton: Skeleton3D, rest: Dictionary) -> void:
	super(model, skeleton, rest)
	var head := skeleton.find_bone("head")
	var own := skeleton.get_bone_rest(head)
	own.origin *= 1.0 - NECK_SHORTER / own.origin.length()
	skeleton.set_bone_rest(head, own)
	skeleton.set_bone_pose_position(head, own.origin)


## Big men in this sport are firm: what they weigh is spread over hips, back and chest, and doesn't hang over the belt.
func _weighs(kind: String) -> float:
	var more := maxf(heavy - SOLID, 0.0)
	return heavy - more + more * float({"pelvis": 0.70, "spine": 0.55, "chest": 0.80, "thigh": 0.6}.get(kind, 0.3))


func fitted(skin: Skin) -> Skin:
	var fitting := super(skin)
	_fold(fitting, skin)
	_lap(fitting, skin)
	if hangs > 0.0:
		for i in fitting.get_bind_count():
			var share: float = {"spine": 1.0, "pelvis": 0.35, "hip_fold_L": 0.18, "hip_fold_R": 0.18, "chest": 0.25}.get(str(fitting.get_bind_name(i)), 0.0)
			if share > 0.0:
				fitting.set_bind_pose(i, fitting.get_bind_pose(i) * Transform3D(Basis(), Vector3(0, 0, hangs * share)))
	return fitting


## The spots on the front of his shirt are as thick and long as what they hang on.
static func _lap(fitting: Skin, skin: Skin) -> void:
	var sizes := {}
	for i in skin.get_bind_count():
		var bone := str(skin.get_bind_name(i))
		if bone in ["pelvis", "spine", "chest"]:
			sizes[bone] = (skin.get_bind_pose(i).affine_inverse() * fitting.get_bind_pose(i)).basis
	for i in skin.get_bind_count():
		var name := str(skin.get_bind_name(i))
		if not name.begins_with("lap_"):
			continue
		var row: Dictionary = GridironWearer.LAPS[name.substr(4, 1).to_int()]
		var size := Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO)
		for bone: String in row:
			for k in 3:
				size[k] += (sizes[bone] as Basis)[k] * float(row[bone])
		var start := skin.get_bind_pose(i).affine_inverse().origin
		fitting.set_bind_pose(i, skin.get_bind_pose(i) * Transform3D(size, start - size * start))


## The bones in the folds of his clothes are as thick and long as the two beside them, on average.
static func _fold(fitting: Skin, skin: Skin) -> void:
	var at := {}
	for i in skin.get_bind_count():
		at[str(skin.get_bind_name(i))] = i
	for name: String in GridironWearer.HALF:
		for side in BseWearer.SIDES:
			if not at.has(name + side):
				continue
			var i: int = at[name + side]
			var below: String = GridironWearer.HALF[name] + side
			var above: String = {"knee_fold": "thigh" + side, "hip_fold": "pelvis", "arm_fold": "clavicle" + side}[name]
			var start := skin.get_bind_pose(i).affine_inverse().origin
			var sizes: Array[Basis] = []
			for bone: String in [above, below]:
				sizes.append((skin.get_bind_pose(at[bone]).affine_inverse() * fitting.get_bind_pose(at[bone])).basis)
			var size := Basis((sizes[0].x + sizes[1].x) * 0.5, (sizes[0].y + sizes[1].y) * 0.5, (sizes[0].z + sizes[1].z) * 0.5)
			fitting.set_bind_pose(i, skin.get_bind_pose(i) * Transform3D(size, start - size * start))
