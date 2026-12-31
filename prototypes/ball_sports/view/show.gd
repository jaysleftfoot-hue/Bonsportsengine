class_name Show
extends Node3D
## Shows a play or a pitch of the physics as it is worked out, with nothing prepared. Command line after "--":
## run|pass|baseball [seed=N] [slow=N] [side|wide|close] [seconds=N] [measure] [ends]

var kind := "run"
var number := 1
var slow := 1.0
var view := "side"
var ends := 12.0
var clock := BseClock.new(1.0 / 60)
var game: Object
var solids: Solids
var park: Ballpark
var _kept: Man
var _kept_since := 0.0
var recorder: BseRecorder
var _camera := Camera3D.new()
var _ball := MeshInstance3D.new()
var _words := Label.new()
var _look := Vector3.ZERO
var _ball_from := Transform3D()
var _since := 0.0
var _spent := PackedFloat64Array()
var _frames := PackedFloat64Array()
var _measure := false
var _last := 0


func _ready() -> void:
	for text in OS.get_cmdline_user_args():
		if text in ["run", "pass", "baseball"]: kind = text
		elif text in ["side", "wide", "close", "behind"]: view = text
		elif text.begins_with("seed="): number = int(text.trim_prefix("seed="))
		elif text.begins_with("slow="): slow = float(text.trim_prefix("slow="))
		elif text.begins_with("seconds="): ends = float(text.trim_prefix("seconds="))
		elif text == "measure":
			_measure = true
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_light()
	_make()
	_camera.current = true
	_camera.near = 0.1
	_camera.far = 900
	add_child(_camera)
	var layer := CanvasLayer.new()
	add_child(layer)
	_words.position = Vector2(28, 20)
	_words.add_theme_font_size_override("font_size", 24)
	_words.add_theme_constant_override("outline_size", 7)
	_words.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	layer.add_child(_words)


func _light() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.95, 0.6, 0)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90
	add_child(sun)
	var air := WorldEnvironment.new()
	var how := Environment.new()
	how.background_mode = Environment.BG_COLOR
	how.background_color = Color("9fb9cf")
	how.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	how.ambient_light_color = Color("cfdcea")
	how.ambient_light_energy = 0.55
	how.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	how.ssao_enabled = true
	air.environment = how
	add_child(air)


func _make() -> void:
	if kind == "baseball":
		var play := AtBat.new(number)
		game = play
		solids = Solids.new(play.crowd)
		recorder = BseRecorder.new(AtBatReader.new())
		park = Ballpark.new(play)
		add_child(park)
		add_child(solids)
		recorder.note(game)
		_look = Vector3(1, 1, 0)
		return
	var snap := Snap.new(number, kind)
	game = snap
	solids = Solids.new(snap.crowd)
	recorder = BseRecorder.new(SnapReader.new())
	add_child(FootballField.new())
	_ball.mesh = FootballField.ball()
	add_child(solids)
	add_child(_ball)
	recorder.note(game)
	_ball_from = _ball_now()
	_look = Vector3(1, 1, 0)


func _ball_now() -> Transform3D:
	var ball: OvalBall = (game as Snap).ball
	return Transform3D(ball.turn, ball.at)


func _process(delta: float) -> void:
	var now := Time.get_ticks_usec()
	if _measure and _last > 0 and _since > 1.0:
		_frames.append((now - _last) / 1000.0)
	_last = now
	_since += delta
	clock.add(delta, 1.0 / slow)
	while clock.due():
		clock.take()
		solids.remember()
		if park != null: park.remember()
		else: _ball_from = _ball_now()
		var t := Time.get_ticks_usec()
		game.step()
		_spent.append((Time.get_ticks_usec() - t) / 1000.0)
		recorder.note(game)
		clock.done()
	var share := clock.share()
	solids.draw(share)
	if park != null:
		park.draw(share)
		_ball.position = park.ball_at(share)
	else:
		_ball.transform = _ball_from.interpolate_with(_ball_now(), share)
	_film(delta)
	var said := ""
	for one: Dictionary in game.log:
		said = one["what"]
	_words.text = "BSE BALL SPORTS PHYSICS PROTOTYPE   |   %s, seed %d%s\n%s" % [{"run": "inside run", "pass": "pass", "baseball": "pitch"}[kind], number, "" if slow == 1.0 else ", %d times slower" % roundi(slow), said]
	if _since >= ends:
		print("SHOW %s %d: %s after %d steps, print %08x" % [kind, number, game.result, recorder.prints.size() - 1, recorder.total()])
		for one: Array in [["physics step", _spent], ["whole frame", _frames]]:
			var all: PackedFloat64Array = one[1]
			if all.size() > 5:
				all.sort()
				var sum := 0.0
				for x in all: sum += x
				print("MS %s: mean %.2f, 95 of 100 under %.2f, worst %.2f" % [one[0], sum / all.size(), all[int(all.size() * 0.95)], all[-1]])
		if _measure:
			print("drawing orders %d, %s, %s" % [Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_video_adapter_name(), OS.get_processor_name()])
		get_tree().quit()


func _film(delta: float) -> void:
	if park != null:
		_film_park(delta)
		return
	var to := _ball.position
	to.y = 0.9 + maxf(to.y - 3.0, 0.0) * 0.5
	_look = _look.lerp(to, 1.0 - exp(-delta * 4.5))
	match view:
		"side":
			_camera.fov = 38
			_camera.position = _look + Vector3(-2.0, 4.2, 14.0)
		"wide":
			_camera.fov = 42
			_camera.position = _look + Vector3(-16, 13, 20)
		"close":
			_camera.fov = 34
			_camera.position = _look + Vector3(3.5, 1.4, 7.0)
		"behind":
			_camera.fov = 45
			_camera.position = _look + Vector3(-13, 5.0, 0.01)
	_camera.look_at(_look)


## The camera stays with one man for a second and a half, also while others judge the ball too.
func _follow(goes: Man) -> Man:
	if _kept == null or _since > _kept_since + 1.5:
		_kept = goes
		_kept_since = _since
	return _kept


## Until the hit the camera stands at the plate, then it goes along with the ball or with whoever fields it.
func _film_park(delta: float) -> void:
	var play := game as AtBat
	var at := _ball.position
	var soft := 1.0 - exp(-delta * 5.0)
	if view == "wide":
		# High behind home plate, as on television: only the lens moves.
		var to := Vector3(9, 1, 0) if play.hit_at < 0.0 else at
		_look = _look.lerp(to, soft)
		_camera.position = Vector3(-24, 11, 3)
		_camera.fov = lerpf(_camera.fov, clampf(rad_to_deg(2.0 * atan(6.5 / _camera.position.distance_to(_look))), 6.0, 26.0), soft)
	else:
		var to := Vector3(0.6, 1.0, -0.5)
		var from := Vector3(4.5, 1.7, 5.0) if view == "side" else Vector3(-4.5, 1.9, 2.6)
		if play.hit_at > 0.0 and play.time > play.hit_at + 0.12:
			var who: Man = play.holder if play.holder != null else _follow(play._goes)
			if play._thrown > play.hit_at and play.holder == null or who == null:
				to = at
			else:
				to = who.middle.lerp(at, 0.25 if at.distance_to(who.middle) < 12.0 else 0.0)
			to.y = maxf(to.y, 0.9)
			from = to + Vector3(-7.5, 2.2, 5.5)
			soft = 1.0 - exp(-delta * 7.0)
		_look = _look.lerp(to, soft)
		_camera.position = _camera.position.lerp(from, soft) if _since > 0.1 else from
		_camera.fov = 40
	_camera.look_at(_look)
