class_name PlayerStage
extends SubViewport
## A little photo studio of its own, with lights and a camera, for pictures of players in the menus.

var camera: Camera3D


func _init() -> void:
	own_world_3d = true
	transparent_bg = true
	msaa_3d = Viewport.MSAA_4X
	camera = Camera3D.new()
	add_child(camera)
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color(0.70, 0.76, 0.9)
	air.environment.ambient_light_energy = 0.30
	air.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(air)
	# A warm light from the front, a weak one from the other side, and a cold rim from behind.
	for light: Array in [[Vector3(-32, -32, 0), 1.0, Color(1.0, 0.96, 0.90), true], [Vector3(-8, 55, 0), 0.30, Color(0.7, 0.82, 1.0), false],
			[Vector3(-24, -125, 0), 0.9, Color(0.8, 0.9, 1.0), false], [Vector3(-24, 130, 0), 1.0, Color(0.8, 0.9, 1.0), false]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = light[0]
		sun.light_energy = light[1]
		sun.light_color = light[2]
		sun.shadow_enabled = light[3]
		sun.directional_shadow_max_distance = 9.0
		sun.shadow_normal_bias = 3.0
		add_child(sun)


## Aims the camera from one spot at another. wide is how much it sees, in degrees from top to bottom.
func aim(from: Vector3, to: Vector3, wide: float) -> void:
	camera.fov = wide
	camera.look_at_from_position(from, to)


## Where the middle of a figure's head is.
static func head_of(figure: PlayerFigure) -> Vector3:
	return (figure.skeleton.global_transform * figure.skeleton.get_bone_global_pose(figure.skeleton.find_bone("head"))).origin
