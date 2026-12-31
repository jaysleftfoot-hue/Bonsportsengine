class_name Ball
extends RigidBody3D
## A men's ball: size 7, 22 ounces. Dropped from six feet it comes back to about the height the rule book asks for.

const RADIUS := 0.1205
const MASS := 0.62


func _init() -> void:
	mass = MASS
	# Hollow: all of the weight is on the outside.
	inertia = Vector3.ONE * MASS * RADIUS * RADIUS * 0.6
	continuous_cd = true
	linear_damp_mode = DAMP_MODE_REPLACE
	linear_damp = 0.0
	angular_damp_mode = DAMP_MODE_REPLACE
	angular_damp = 0.25
	var rubber := PhysicsMaterial.new()
	rubber.bounce = 0.77
	rubber.friction = 0.65
	physics_material_override = rubber
	var shape := SphereShape3D.new()
	shape.radius = RADIUS
	Build.solid(self, shape, Vector3.ZERO)
	add_child(picture())


## What it looks like, without the physics: for a ball in somebody's hands.
static func picture() -> MeshInstance3D:
	var round := SphereMesh.new()
	round.radius = RADIUS
	round.height = RADIUS * 2.0
	round.radial_segments = 64
	round.rings = 32
	var look := ShaderMaterial.new()
	look.shader = load("res://watch/court/ball.gdshader")
	var made := MeshInstance3D.new()
	made.mesh = round
	made.material_override = look
	return made


## Lets it go from here with this speed and a shooter's backspin.
func throw(from: Vector3, speed: Vector3, spin := 2.0) -> void:
	freeze = false
	global_position = from
	linear_velocity = speed
	angular_velocity = Vector3(speed.x, 0, speed.z).normalized().cross(Vector3.UP) * TAU * spin
	reset_physics_interpolation()
