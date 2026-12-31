class_name GridironShape
extends BodyShape
## The build of a football player, made to fit his body in the physics: the same bones, as long as they are there. Weight goes on
## the way it does in football: a lineman's belly, hips and thighs, and a back's or receiver's thighs and shoulders.

const FOOTBALL := {
	"pelvis": Vector2(0.020, 0.020), "spine": Vector2(0.0, 0.0), "chest": Vector2(0.090, 0.075), "clavicle": Vector2(0.12, 0.12), "upper": Vector2(0.185, 0.185),
	"forearm": Vector2(0.085, 0.085), "thigh": Vector2(0.165, 0.165), "shin": Vector2(0.125, 0.125),
}

## What each job adds to that. Linemen carry a belly and wear big pads; who runs and catches is narrow at the waist and wears small ones.
const JOBS := {
	"line": {"pelvis": Vector2(0.06, 0.09), "spine": Vector2(0.16, 0.24), "chest": Vector2(0.05, 0.10), "upper": Vector2(0.08, 0.08), "forearm": Vector2(0.06, 0.06), "thigh": Vector2(0.03, 0.03)},
	"end": {"spine": Vector2(-0.02, -0.02), "upper": Vector2(0.03, 0.03), "thigh": Vector2(-0.05, -0.05)},
	"backer": {"spine": Vector2(-0.04, -0.03), "chest": Vector2(-0.02, -0.02), "upper": Vector2(0.02, 0.02), "thigh": Vector2(-0.07, -0.07)},
	"back": {"pelvis": Vector2(-0.04, 0.0), "spine": Vector2(-0.08, -0.06), "chest": Vector2(-0.07, -0.05), "clavicle": Vector2(-0.08, -0.08), "thigh": Vector2(-0.04, -0.04), "shin": Vector2(0.0, 0.0)},
	"wide": {"pelvis": Vector2(-0.09, -0.07), "spine": Vector2(-0.12, -0.09), "chest": Vector2(-0.14, -0.10), "clavicle": Vector2(-0.16, -0.16), "upper": Vector2(-0.11, -0.11), "thigh": Vector2(-0.18, -0.18), "shin": Vector2(-0.08, -0.08)},
	"cover": {"pelvis": Vector2(-0.08, -0.05), "spine": Vector2(-0.11, -0.08), "chest": Vector2(-0.12, -0.09), "clavicle": Vector2(-0.14, -0.14), "upper": Vector2(-0.08, -0.08), "thigh": Vector2(-0.15, -0.15), "shin": Vector2(-0.06, -0.06)},
	"passer": {"pelvis": Vector2(-0.07, -0.05), "spine": Vector2(-0.08, -0.06), "chest": Vector2(-0.11, -0.08), "clavicle": Vector2(-0.13, -0.13), "upper": Vector2(-0.12, -0.12), "thigh": Vector2(-0.16, -0.16), "shin": Vector2(-0.07, -0.07)},
}
## How far the pads and shoulders of each job reach out from the usual, in metres.
const OUT := {"line": 0.010, "back": -0.010, "wide": -0.024, "cover": -0.021, "passer": -0.021}

## How far forward his belly hangs, in metres.
var belly := 0.0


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
	belly = 0.036 * clampf(heavy - 1.6, 0.0, 1.6) if job == "line" else 0.0


func fitted(skin: Skin) -> Skin:
	var fitting := super(skin)
	if belly > 0.0:
		for i in fitting.get_bind_count():
			var share: float = {"spine": 1.0, "pelvis": 0.35, "chest": 0.25}.get(str(fitting.get_bind_name(i)), 0.0)
			if share > 0.0:
				fitting.set_bind_pose(i, fitting.get_bind_pose(i) * Transform3D(Basis(), Vector3(0, 0, belly * share)))
	return fitting
