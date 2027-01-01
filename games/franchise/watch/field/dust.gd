class_name DirtCloud
extends CPUParticles3D
## The dirt that flies when somebody slides or dives. It stays in the air where it was thrown up and thins out.

static var _soft: Texture2D

var _rests := 9.0


func _init() -> void:
	top_level = true
	local_coords = false
	emitting = false
	amount = 96
	lifetime = 1.15
	randomness = 0.6
	explosiveness = 0.0
	emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	emission_box_extents = Vector3(0.24, 0.03, 0.42)
	direction = Vector3(0, 0.75, 0.6)
	spread = 48.0
	initial_velocity_min = 0.35
	initial_velocity_max = 1.7
	gravity = Vector3(0.12, -0.55, 0.0)
	damping_min = 1.0
	damping_max = 2.2
	angle_min = -180.0
	angle_max = 180.0
	angular_velocity_min = -40.0
	angular_velocity_max = 40.0
	scale_amount_min = 0.7
	scale_amount_max = 1.5
	var grows := Curve.new()
	grows.add_point(Vector2(0, 0.28))
	grows.add_point(Vector2(0.35, 0.75))
	grows.add_point(Vector2(1, 1.0))
	scale_amount_curve = grows
	var fades := Gradient.new()
	fades.offsets = PackedFloat32Array([0.0, 0.08, 0.35, 1.0])
	fades.colors = PackedColorArray([Color(0.62, 0.43, 0.30, 0.0), Color(0.76, 0.57, 0.43, 0.55), Color(0.82, 0.66, 0.53, 0.30), Color(0.86, 0.73, 0.62, 0.0)])
	color_ramp = fades
	var puff := QuadMesh.new()
	puff.size = Vector2(0.42, 0.42)
	mesh = puff
	var look := StandardMaterial3D.new()
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.vertex_color_use_as_albedo = true
	look.vertex_color_is_srgb = true
	look.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	look.billboard_keep_scale = true
	look.albedo_texture = _puff()
	look.disable_receive_shadows = true
	material_override = look
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_aabb = AABB(Vector3(-5, -1, -5), Vector3(10, 4, 10))


## A soft, uneven spot.
static func _puff() -> Texture2D:
	if _soft != null:
		return _soft
	var noise := FastNoiseLite.new()
	noise.seed = 4
	noise.frequency = 0.045
	noise.fractal_octaves = 3
	var made := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var off := Vector2(x - 31.5, y - 31.5).length() / 31.5
			var thick := clampf(1.0 - off - noise.get_noise_2d(x, y) * 0.55, 0.0, 1.0) * smoothstep(1.0, 0.7, off)
			made.set_pixel(x, y, Color(1, 1, 1, smoothstep(0.0, 0.85, thick)))
	made.generate_mipmaps()
	_soft = ImageTexture.create_from_image(made)
	return _soft


## Where it comes from now, which way he goes, and how much there is.
func throws(spot: Vector3, way: float, share: float, rate: float) -> void:
	speed_scale = rate
	if share <= 0.02:
		if emitting:
			emitting = false
			_rests = 0.0
		_rests += get_process_delta_time() * rate
		# What has thinned out is not drawn any more.
		visible = _rests < lifetime
		return
	visible = true
	global_transform = Transform3D(Basis(Vector3.UP, way), spot + Vector3(0, 0.03, 0))
	color = Color(1, 1, 1, clampf(share, 0.0, 1.0))
	emitting = true
