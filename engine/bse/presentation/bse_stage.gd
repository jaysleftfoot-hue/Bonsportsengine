class_name BseStage
extends Node
## Starts what the launcher asked for in one of the games: an exhibition or the trials. Each sport fills in how its own view
## is made. `game` is a whole game with full teams, as it is watched from the menus.
## What comes after "--" on the command line: exhibition|game|lab [seed=N] [trial=N] [facts] [seconds=N] [measure].

var what := "exhibition"
var number := 1
var overlay: BseOverlay
var trials: Array[BseTrial] = []
var at := 0
## Ends after this many seconds, for films and checks. 0 is never.
var ends := 0.0
var _facts := false
var _view: Node
var _camera: BseSideCamera
var _since := 0.0
var _wait := 0.0
## For "measure": milliseconds of each frame after the first five seconds: from start to start, of the drawing
## orders, and of the graphics card.
var _times: Array[PackedFloat64Array] = []
var _drawn := 0.0
var _last := 0


# --- What a sport fills in ---

func heading() -> String:
	return ""


## Makes the view, with its game, and returns it.
func make_view() -> Node:
	return null


func game() -> Object:
	return null


func clock() -> BseClock:
	return null


func reader() -> BseReader:
	return null


## The trial starts now.
func take(_trial: BseTrial) -> void:
	pass


## Where the athletes are, for the camera.
func places() -> Array[Vector2]:
	return []


## Puts away what a trial has no use for, such as the score.
func clear_picture() -> void:
	pass


## A rating's name as the sport writes it.
func title_of(key: String) -> String:
	return key.capitalize()


# --- The same for both ---

func _ready() -> void:
	for text in OS.get_cmdline_user_args():
		var parts := text.split("=")
		match parts[0]:
			"exhibition", "lab", "game":
				what = parts[0]
			"seed":
				number = int(parts[1])
			"trial":
				at = int(parts[1]) - 1
			"seconds":
				ends = float(parts[1])
			"facts":
				_facts = true
			"measure":
				_times = [PackedFloat64Array(), PackedFloat64Array(), PackedFloat64Array()]
				DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
				RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	get_window().title = "%s | %s" % [heading(), Bse.POWERED]
	_begin()


func _begin() -> void:
	if _view:
		_view.queue_free()
		overlay.queue_free()
	_view = make_view()
	add_child(_view)
	overlay = BseOverlay.new()
	add_child(overlay)
	if what == "lab":
		_take()
		_camera = BseSideCamera.new()
		_view.add_child(_camera)
		_camera.make_current()
	overlay.setup(game(), clock(), reader(), number, "%s\n%s" % [heading(), Bse.POWERED])
	overlay.show_facts(_facts)
	overlay.again.connect(_on_again)


func _take() -> void:
	at = posmod(at, trials.size())
	_wait = 0.0
	take(trials[at])


func _on_again(same: bool) -> void:
	_facts = overlay._facts_box.visible
	if what == "lab":
		if not same:
			at += 1
		_take()
		return
	if not same:
		number += 1
	_begin()


func _process(delta: float) -> void:
	_since += delta
	if not _times.is_empty():
		_measure()
	if ends > 0.0 and _since >= ends:
		print("BSE STAGE %s %s: %d steps, fingerprint %08x, out of bounds: %s" % [heading(), what, overlay.recorder.prints.size() - 1, overlay.recorder.prints[-1], "none" if overlay.guard.is_fine() else str(overlay.guard.found)])
		for i in _times.size():
			var all := _times[i]
			all.sort()
			var sum := 0.0
			for one in all:
				sum += one
			print("BSE MS %s %s: mean %.2f, 95 of 100 under %.2f, worst %.2f" % [["whole frame", "processor, drawing only", "graphics card"][i], what, sum / all.size(), all[int(all.size() * 0.95)], all[-1]])
		if not _times.is_empty():
			print("BSE MS drawing orders %.0f, picture %s, %s, %s" % [_drawn / _times[0].size(), get_viewport().get_visible_rect().size if get_window().content_scale_mode == Window.CONTENT_SCALE_MODE_DISABLED else Vector2(get_window().size), RenderingServer.get_video_adapter_name(), OS.get_processor_name()])
		get_tree().quit()
		return
	if what != "lab":
		return
	if not _camera.current:
		_camera.make_current()
	_camera.follow(places(), delta)
	clear_picture()
	var trial := trials[at]
	var rows: Array = [["Player"] + trial.shows.map(title_of) + ["Measured"]]
	for i in trial.athletes.size():
		var one := trial.athletes[i]
		rows.append([one.title] + trial.shows.map(func(key: String) -> String: return str(roundi(one.value(key))) + (" *" if one.changed.has(key) else "")) + [trial.result(i)])
	overlay.show_table("%s  |  Simulation Lab %d of %d\n%s\n%s" % [heading(), at + 1, trials.size(), trial.title, trial.about], rows)
	if trial.is_over():
		if _wait == 0.0:
			for row: Array in rows:
				print("BSE LAB %d: %s" % [at + 1, " | ".join(row)])
		_wait += delta
		if _wait > 2.0:
			at += 1
			_take()


func _measure() -> void:
	var now := Time.get_ticks_usec()
	var took := (now - _last) / 1000.0
	_last = now
	if _since < 5.0:
		return
	var screen := get_viewport().get_viewport_rid()
	_times[0].append(took)
	_times[1].append(RenderingServer.viewport_get_measured_render_time_cpu(screen))
	_times[2].append(RenderingServer.viewport_get_measured_render_time_gpu(screen))
	_drawn += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
