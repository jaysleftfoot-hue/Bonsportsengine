class_name GlovePage
extends RefCounted
## A baseball player's glove, turning, with leather, laces, web and brand to choose for those of the user's own team.

static func show(on: Canvas, man: Man) -> void:
	var look := on.look
	var club := man.club
	var mine := club != null and club == on.world.user
	var given := man.glove
	var team: Color = BallWatch.team_of(club if club else on.world.user, 0, on.world.college).primary
	var stage := Stage.new()
	on.add_child(stage)
	stage.position = Vector2(24, 112)
	stage.size = Vector2(560, 492)
	stage.set_up(man, team)
	on.paint(func(to: Canvas) -> void:
		var room := look.panel(to, Rect2(596, 112, 660, 492), "Glove", man.full())
		look.say(to, Rect2(room.position + Vector2(0, -2), Vector2(room.size.x, 28)), GloveStyle.words(man.glove), look.strong, 19, look.ink)
		var said := GloveStyle.read(man.glove)
		for row in GloveStyle.FIELDS.size():
			var y := 196.0 + row * 48.0
			look.say(to, Rect2(612, y, 130, 36), GloveStyle.FIELDS[row][0], look.label, 19, look.quiet)
			look.say(to, Rect2(806, y, 380, 36), GloveStyle.FIELDS[row][1][said[row]][0], look.strong, 20, look.ink))
	if not mine:
		return
	var change := func(word: String) -> void:
		man.glove = word
		stage.wears(man, team)
		on.queue_redraw()
	for row in GloveStyle.FIELDS.size():
		var y := 196.0 + row * 48.0
		for way: int in [-1, 1]:
			var title := str(GloveStyle.FIELDS[row][0]).to_lower()
			var one := Press.make(on, Rect2(746 if way < 0 else 1192, y, 48, 36), "<" if way < 0 else ">", func() -> void:
				change.call(GloveStyle.with(man.glove, row, GloveStyle.read(man.glove)[row] + way)))
			one.tooltip_text = ("The one before: " if way < 0 else "The next: ") + title
	Press.make(on, Rect2(612, 548, 300, 44), "Random glove", func() -> void: change.call(GloveStyle.make(randi())), "main")
	Press.make(on, Rect2(924, 548, 316, 44), "Back to how it was", func() -> void: change.call(given))


## The glove alone in a good light, with a ball in the pocket.
class Stage extends SubViewportContainer:
	var _port := SubViewport.new()
	var _holder := Node3D.new()
	var _time := 0.0


	func set_up(man: Man, team: Color) -> void:
		stretch = true
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_port)
		_port.own_world_3d = true
		_port.msaa_3d = Viewport.MSAA_4X
		var air := WorldEnvironment.new()
		air.environment = Environment.new()
		air.environment.background_mode = Environment.BG_COLOR
		air.environment.background_color = Color("39424a")
		air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		air.environment.ambient_light_color = Color(0.85, 0.9, 1.0)
		air.environment.ambient_light_energy = 0.7
		air.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
		_port.add_child(air)
		for lamp: Array in [[Vector3(-42, 35, 0), 1.9], [Vector3(-20, -60, 0), 0.7]]:
			var sun := DirectionalLight3D.new()
			sun.rotation_degrees = lamp[0]
			sun.light_energy = lamp[1]
			sun.shadow_enabled = lamp[1] > 1.0
			sun.directional_shadow_max_distance = 3.0
			_port.add_child(sun)
		_port.add_child(_holder)
		var camera := Camera3D.new()
		_port.add_child(camera)
		camera.fov = 20.0
		camera.look_at_from_position(Vector3(0, 0.16, 1.15), Vector3(0, 0.0, 0))
		wears(man, team)


	func wears(man: Man, team: Color) -> void:
		for old in _holder.get_children():
			old.queue_free()
		var role: String = {"C": "catcher", "1B": "first", "2B": "field", "3B": "field", "SS": "field"}.get(man.place, "pitcher" if man.place.ends_with("P") else "outfield")
		var kind := Leather.kind(role, man.glove)
		var made := Leather.make(kind, "L" if man.hand == "R" else "R", man.glove, team)
		made.position = Vector3(0, -0.13, -0.03)
		_holder.add_child(made)


	func _process(dt: float) -> void:
		_time += dt
		_holder.rotation.y = _time * 0.8
