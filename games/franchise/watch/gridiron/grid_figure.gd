class_name GridFigure
extends GridironFigure
## A football player of a franchise club: the helmet is in the club's own colors, without the marks of the two first teams.

func _helmet_of(club: Team) -> void:
	super(club)
	for part: MeshInstance3D in _on("head").find_children("*", "MeshInstance3D", true, false):
		var paint := part.material_override as ShaderMaterial
		if paint and paint.shader == preload("res://watch/gridiron/helmet.gdshader"):
			paint.set_shader_parameter("mark", 0)
			# One of the club's two colors, whichever goes with its shirts.
			var light := absi(hash(club.id)) % 3 == 0 and club.secondary.get_luminance() > 0.15
			paint.set_shader_parameter("color", club.secondary if light else club.primary)
			paint.set_shader_parameter("stripe", club.primary if light else club.secondary)
