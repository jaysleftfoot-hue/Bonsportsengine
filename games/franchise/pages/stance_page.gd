class_name StancePage
extends RefCounted
## How a baseball player stands at the plate, moving, with the choices of a creator for those of the user's own team.

static func show(on: Canvas, man: Man) -> void:
	var look := on.look
	var club := man.club
	var mine := club != null and club == on.world.user
	var given := man.stance
	var stage := Stage.new()
	on.add_child(stage)
	stage.position = Vector2(24, 112)
	stage.size = Vector2(560, 492)
	stage.set_up(man, club if club else on.world.user, on.world.college)
	var side := Press.make(on, Rect2(40, 556, 168, 36), "Turn him", func() -> void: stage.turn())
	side.tooltip_text = "From the plate, from the pitcher, from behind"
	on.paint(func(to: Canvas) -> void:
		var room := look.panel(to, Rect2(596, 112, 660, 492), "Batting stance", man.full())
		look.say(to, Rect2(room.position + Vector2(0, -2), Vector2(room.size.x, 28)), BatStance.words(man.stance), look.strong, 19, look.ink)
		if not mine:
			var all := BatStance.about(man.stance)
			var y := room.position.y + 44
			for title: String in all:
				look.say(to, Rect2(room.position.x, y, 150, 34), title, look.label, 19, look.quiet)
				look.say(to, Rect2(room.position.x + 160, y, room.size.x - 160, 34), all[title], look.strong, 19, look.ink)
				y += 40)
	if not mine:
		return
	var rows: Array = []
	var change := func(word: String) -> void:
		man.stance = word
		stage.wears(word)
		for row in rows.size():
			for i in (rows[row] as Array).size():
				var one: Press = rows[row][i]
				one.lit = i == BatStance.chosen(word, row)
				one.queue_redraw()
		on.queue_redraw()
	var top := 186.0
	for row in BatStance.CHOICES.size():
		var title: String = BatStance.CHOICES[row][0]
		var y := top + row * 35.5
		on.paint(func(to: Canvas) -> void: look.say(to, Rect2(612, y, 110, 31), title, look.label, 19, look.quiet))
		rows.append(on.tabs(Rect2(726, y, 514, 31), BatStance.CHOICES[row][1].map(func(one: Array) -> String: return one[0]), BatStance.chosen(man.stance, row), func(i: int) -> void:
			change.call(BatStance.with(man.stance, row, i))))
	Press.make(on, Rect2(612, 548, 300, 44), "Random stance", func() -> void:
		change.call(BatStance.make(randi(), man.height, man.weight)), "main")
	Press.make(on, Rect2(924, 548, 316, 44), "Back to how he was", func() -> void: change.call(given))


## A batter alone in a small ballpark light: he waits, swings, and waits again.
class Stage extends SubViewportContainer:
	const ROUND := 4.6
	const VIEWS: Array[Vector3] = [Vector3(1.9, 1.5, 5.6), Vector3(5.9, 1.5, 0.8), Vector3(-2.6, 1.7, -5.4)]
	const MOUND: Array[Vector3] = [Vector3(-1.6, 1.5, 6.2), Vector3(-6.2, 1.4, 0.3), Vector3(2.0, 1.7, -6.0)]
	var _port := SubViewport.new()
	var _camera := Camera3D.new()
	var _track := ManTrack.new()
	var _actor: BallActor
	var _time := -3.0
	var _view := 0
	var _fresh := true
	## On the mound instead of at the plate.
	var _throws := false


	func set_up(man: Man, club: Club, college: bool, throws := false) -> void:
		_throws = throws
		stretch = true
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_port)
		_port.own_world_3d = true
		_port.msaa_3d = Viewport.MSAA_4X
		var air := WorldEnvironment.new()
		air.environment = Environment.new()
		air.environment.background_mode = Environment.BG_COLOR
		air.environment.background_color = Color("2b3a33")
		air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		air.environment.ambient_light_color = Color(0.75, 0.85, 1.0)
		air.environment.ambient_light_energy = 0.75
		air.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
		_port.add_child(air)
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-48, 35, 0)
		sun.shadow_enabled = true
		sun.light_energy = 2.0
		sun.directional_shadow_max_distance = 15.0
		_port.add_child(sun)
		var ground := PlaneMesh.new()
		ground.size = Vector2(60, 60)
		Build.mesh(_port, ground, Vector3.ZERO, Build.paint(Color(0.42, 0.26, 0.17), 0.95))
		_actor = BallActor.make(man, BallWatch.team_of(club, 0, college), "home", "pitcher" if throws else "field")
		_port.add_child(_actor)
		_actor.dress()
		_actor.wear("field" if throws else "bat")
		_actor.bats_left = man.bats == "L" and not throws
		_track.home = Vector3.ZERO
		_track.stand(-9.0, "address" if throws else "bat")
		_track.act(0.0, "pitch" if throws else "swing", {"as": "windup"} if throws else {})
		if throws:
			_track.hop(PlayPlan.HOP, BallMoves.TRAVEL["pitch"])
		_track.face(-9.0, Vector3(0, 0, 9))
		_port.add_child(_camera)
		_camera.fov = 24.0
		_look()


	func turn() -> void:
		_view = (_view + 1) % VIEWS.size()
		_look()


	func _look() -> void:
		# The pitcher is at the left of a right-hander, so a left-hander is seen from the other side.
		if _throws:
			_camera.look_at_from_position(MOUND[_view] * Vector3(-1.0 if _actor.lefty else 1.0, 1, 1) + Vector3(0, 0, 0.6), Vector3(0, 1.02, 0.6))
			return
		_camera.look_at_from_position(VIEWS[_view] * Vector3(-1.0 if _actor.bats_left else 1.0, 1, 1), Vector3(0, 1.08, 0))


	func wears(word: String) -> void:
		if _throws:
			_actor.take_delivery(word)
		else:
			_actor.take_stance(word)
		_time = -3.0


	func _process(dt: float) -> void:
		_time += dt
		if _time > ROUND - 3.0:
			_time = -3.0
		_actor.show_at(_track, _time, dt, _actor.global_position + (Vector3(0, 0.9, 16.0) if _throws else Vector3(-9.0 if _actor.bats_left else 9.0, 1.6, 0)), _fresh)
		_fresh = false
