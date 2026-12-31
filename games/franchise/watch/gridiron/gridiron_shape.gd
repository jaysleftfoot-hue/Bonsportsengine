class_name GridironShape
extends BodyShape
## The build of a football player, made to fit his body in the physics: the same bones, as long as they are there. Weight goes on
## the way it does in football: a lineman's belly, hips and thighs, and a back's or receiver's thighs and shoulders.

const FOOTBALL := {
	"pelvis": Vector2(0.020, 0.020), "spine": Vector2(0.0, 0.0), "chest": Vector2(0.045, 0.040), "clavicle": Vector2(0.05, 0.05), "upper": Vector2(0.165, 0.165),
	"forearm": Vector2(0.085, 0.085), "thigh": Vector2(0.135, 0.135), "shin": Vector2(0.085, 0.085),
}


func _init(player: Player) -> void:
	super(player)
	frame = FOOTBALL
	hips_in = 0.0
	var size := player.height * 0.0254 / 1.93
	legs = size / even * 0.988
	arms = size / even
	upper_arms = arms
	forearms = arms
	trunk = size / even
	heavy = clampf((sqrt(player.weight / 200.0 / (player.height / MODEL_HEIGHT)) - 1.0) / HEAVY_BUILD, -1.2, 3.6)
	shoulders = 0.012 + 0.004 * heavy + SHOULDER * (size / even - 1.0)
