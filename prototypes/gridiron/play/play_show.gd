class_name PlayShow
extends Node3D
## Plays a football play of the physics with the real models, live. After "--": play run|pass [seed=N] [slow=N] [side|wide|close|behind|low|game] [seconds=N] [follow=WR] [measure]

var _snap: Snap
var _crew: PlayCrew
var _clock := BseClock.new(1.0 / 60)
var _slow := 1.0
var _from := Vector3.ZERO
var _hold := Vector3.ZERO
var _view := "side"
var _ends := 1e9
var _since := 0.0
var _look := Vector3(1, 1, 0)
var _camera := Camera3D.new()
var _near := 0.0
var _physics := PackedFloat64Array()
var _picture := PackedFloat64Array()
var _frames := PackedFloat64Array()
var _last := 0
var _measure := false
## The camera runs beside this man instead of the ball.
var _follow := ""
var _later := []
var _over := 0.0


func _init(words: PackedStringArray) -> void:
	var kind := "run"
	var number := 1
	# So many inside runs out of the same formation before it, which the defenders remember. They are only worked out, not shown.
	var runs := -1
	for text in words:
		if text in ["run", "pass", "fake"]: kind = text
		elif text.begins_with("after="): runs = int(text.trim_prefix("after="))
		elif text in ["side", "wide", "close", "behind", "low", "game", "backers"]: _view = text
		elif text.begins_with("seed="): number = int(text.trim_prefix("seed="))
		elif text.begins_with("slow="): _slow = float(text.trim_prefix("slow="))
		elif text.begins_with("seconds="): _ends = float(text.trim_prefix("seconds="))
		elif text.begins_with("from="):
			# Slow only from this moment of the play on.
			_later = [_slow, float(text.trim_prefix("from="))]
			_slow = 1.0
		elif text.begins_with("follow="): _follow = text.trim_prefix("follow=")
		elif text == "measure": _measure = true
	if runs < 0:
		_snap = Snap.new(number, kind)
	else:
		var drive := Drive.new(number)
		var call := {"formation": "back behind", "strong": 1.0, "gap": 0.9}
		for k in runs:
			var before := drive.snap("run", call)
			while before.time < 9.0 and before.over < 0.0:
				before.step()
			drive.watched(before)
		_snap = drive.snap(kind, call)
	_crew = PlayCrew.new(_snap)
	add_child(_crew)
	_camera.near = 0.1
	_camera.far = 1500.0
	add_child(_camera)


func _ready() -> void:
	_camera.current = true
	if _measure:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)


func _process(delta: float) -> void:
	var now := Time.get_ticks_usec()
	if _last > 0 and _since > 1.5:
		_frames.append((now - _last) / 1000.0)
	_last = now
	_since += delta
	if _later and _snap.time >= _later[1]:
		_slow = _later[0]
		_later = []
	_clock.add(delta, 1.0 / _slow)
	while _clock.due():
		_clock.take()
		_crew.remember()
		var t := Time.get_ticks_usec()
		_snap.step()
		_physics.append((Time.get_ticks_usec() - t) / 1000.0)
		_clock.done()
	var u := Time.get_ticks_usec()
	_crew.draw(_clock.share(), delta / _slow)
	_picture.append((Time.get_ticks_usec() - u) / 1000.0)
	var to := _crew.ball.position
	to.y = 0.9 + maxf(to.y - 3.0, 0.0) * 0.5
	_look = _look.lerp(to, 1.0 - exp(-delta * 4.5 / minf(_slow, 2.0)))
	var from: Array = {"side": [38.0, Vector3(-2.0, 4.2, 14.0)], "wide": [42.0, Vector3(-16, 13, 20)], "close": [34.0, Vector3(3.5, 1.4, 7.0)], "behind": [45.0, Vector3(-13, 5, 0.01)], "low": [30.0, Vector3(6.5, 0.7, 4.0)],
		"game": [38.0, Vector3(-15, 6.6, 0.01)], "backers": [38.0, Vector3(-14.5, 6.2, 2.0)]}[_view]
	if _view == "game":
		# The way a football game is watched: from behind the offense, closing in and coming down as the play develops.
		_near = lerpf(_near, 1.0 if _snap.ball.holder and _snap.time > 1.0 or _snap.over >= 0.0 else 0.0, 1.0 - exp(-delta * 1.1 / _slow))
		from[1] = Vector3(lerpf(-16.0, -8.5, _near), lerpf(7.0, 3.6, _near), 0.01)
	if _view == "backers":
		# High behind the offense: both lines and those behind them, whoever has the ball.
		_look = Vector3(clampf(_look.x, 1.5, 40.0), 0.9, _look.z)
	_camera.fov = from[0]
	_camera.position = _look + (from[1] as Vector3)
	_camera.look_at(_look + (Vector3(3.0, 0.0, 0) if _view == "game" else Vector3.ZERO))
	if _follow:
		var man: Man = _snap.man_at(_follow)
		var at := man.hips() * Vector3(1, 0, 1) + Vector3.UP * 0.95
		_camera.fov = 32.0 if not "zoom" in OS.get_cmdline_user_args() else 11.0
		# Somebody between him and the camera, now or in a moment: it goes up and looks over him.
		var blocked := 0.0
		for other: Man in _snap.crowd.men:
			if other != man:
				var by := other.hips() - at + (other.speed - man.speed) * 0.35
				if absf(by.x - 0.6) < 1.5 and by.z > 0.9 and by.z < 6.5:
					blocked = 1.0
		_over = lerpf(_over, blocked, 1.0 - exp(-delta * 4.0 / _slow))
		_camera.position = at + Vector3(1.2, 0.25 + 3.3 * _over, 5.2)
		_camera.look_at(at + (Vector3.UP * 0.45 if "zoom" in OS.get_cmdline_user_args() else Vector3.ZERO))
		if "hold" in OS.get_cmdline_user_args():
			# The ball and the arm round it, from the side he carries it on and a little ahead of him.
			var side := -1.0 if man.tucks == 1 else 1.0
			var ahead := man.ahead()
			var out := Vector3.UP.cross(ahead) * side
			_hold = _hold.lerp((out * 1.5 + ahead * 1.3).normalized(), 1.0 - exp(-delta * 3.0 / _slow)) if _hold != Vector3.ZERO else (out * 1.5 + ahead * 1.3).normalized()
			_camera.fov = 26.0
			_camera.position = man.chest() + _hold * 2.9 + Vector3(0, 0.1, 0)
			_camera.look_at(man.chest() + Vector3(0, -0.12, 0))
		if "catch" in OS.get_cmdline_user_args():
			# Beside him and a little ahead, near enough to see the hands.
			if _hold == Vector3.ZERO or _later:
				var ahead := man.ahead()
				_hold = ahead * 1.7 + Vector3.UP.cross(ahead) * 2.9 * (1.0 if "left" in OS.get_cmdline_user_args() else -1.0) + Vector3.UP * 0.35
			_camera.fov = 34.0
			_camera.position = at + _hold
			_camera.look_at(at + Vector3.UP * 0.3)
		if "give" in OS.get_cmdline_user_args():
			# The hand-off: from ahead of him and from the side the quarterback isn't on.
			var away := signf(at.z - _snap.man_at("QB").hips().z)
			if _hold == Vector3.ZERO or _snap.time < 0.8:
				_hold = Vector3(2.5, 0.45, 2.5 * away)
			_camera.fov = 30.0
			_camera.position = at + _hold
			_camera.look_at(at + Vector3(0.2, 0.15, 0))
		if "gives" in OS.get_cmdline_user_args():
			# The same from beside the quarterback's giving arm; then it stays there and only looks after the ball.
			var qb := _snap.man_at("QB")
			if _snap._hand_off < 0.0:
				var to_him := signf(man.hips().z - qb.hips().z)
				if _hold == Vector3.ZERO:
					_hold = Vector3(-3.0 * to_him, 0, 0.5 * to_him)
				_look = qb.hips() * Vector3(1, 0, 1) + Vector3(0, 0.95, 0.45 * to_him)
				_from = _look + _hold + Vector3.UP * 0.35
			else:
				_look = _look.lerp(at + Vector3.UP * 0.1, 1.0 - exp(-delta * 4.0 / _slow))
			_camera.fov = 34.0
			_camera.position = _from
			_camera.look_at(_look)
		for turn: String in ["front", "target", "back", "rear"]:
			# His throwing hand up close, seen from his front, from his man, from behind him or from where the ball is taken back to.
			if "hand=" + turn in OS.get_cmdline_user_args():
				_camera.fov = 34.0
				_camera.position = man.x[7 + man.tucks] + Vector3(0, 0.15, 0) + ({"front": Vector3(0, 0, 5), "target": Vector3(5, 0, 0), "back": Vector3(0, 0, -5), "rear": Vector3(-5, 0, 0)}[turn] as Vector3) * 0.26
				_camera.look_at(man.x[7 + man.tucks] + Vector3(0, 0.02, 0))
	if _since >= _ends:
		for one: Array in [["physics step", _physics], ["models", _picture], ["whole frame", _frames]]:
			var all: PackedFloat64Array = one[1]
			if all.size() > 5:
				all.sort()
				var sum := 0.0
				for x in all: sum += x
				print("MS %s: mean %.2f, 95 of 100 under %.2f, worst %.2f" % [one[0], sum / all.size(), all[int(all.size() * 0.95)], all[-1]])
		print("SHOW %s | triangles %d, drawing orders %d" % [_snap.result, Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
		get_tree().quit()
