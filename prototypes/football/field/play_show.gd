class_name PlayShow
extends Node3D
## Plays a football play of the physics with the real models, live. After "--": play run|pass [seed=N] [slow=N] [side|wide|close|behind] [seconds=N] [measure]

var _snap: Snap
var _crew: PlayCrew
var _clock := BseClock.new(1.0 / 60)
var _slow := 1.0
var _view := "side"
var _ends := 1e9
var _since := 0.0
var _look := Vector3(1, 1, 0)
var _camera := Camera3D.new()
var _physics := PackedFloat64Array()
var _picture := PackedFloat64Array()
var _frames := PackedFloat64Array()
var _last := 0
var _measure := false


func _init(words: PackedStringArray) -> void:
	var kind := "run"
	var number := 1
	for text in words:
		if text in ["run", "pass"]: kind = text
		elif text in ["side", "wide", "close", "behind", "low"]: _view = text
		elif text.begins_with("seed="): number = int(text.trim_prefix("seed="))
		elif text.begins_with("slow="): _slow = float(text.trim_prefix("slow="))
		elif text.begins_with("seconds="): _ends = float(text.trim_prefix("seconds="))
		elif text == "measure": _measure = true
	_snap = Snap.new(number, kind)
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
	var from: Array = {"side": [38.0, Vector3(-2.0, 4.2, 14.0)], "wide": [42.0, Vector3(-16, 13, 20)], "close": [34.0, Vector3(3.5, 1.4, 7.0)], "behind": [45.0, Vector3(-13, 5, 0.01)], "low": [30.0, Vector3(6.5, 0.7, 4.0)]}[_view]
	_camera.fov = from[0]
	_camera.position = _look + (from[1] as Vector3)
	_camera.look_at(_look)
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
