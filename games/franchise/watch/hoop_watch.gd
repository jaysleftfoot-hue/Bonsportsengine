class_name HoopWatch
extends Node3D
## A pro basketball game to watch. The college game plays and shows it in its own window (see HoopGuest), and this one waits behind it
## until it is over.

signal over

const WAITS := 12000

var world: World
var game: Dictionary
var by_odds := false
var _its := -1
var _asked := false
var _told := false
var _settled := false
var _looks := 0.0
var _sheet: Control
var _slow := [false, 0]


static func make(w: World, its_game: Dictionary) -> HoopWatch:
	var made := HoopWatch.new()
	made.world = w
	made.game = its_game
	return made


func _ready() -> void:
	_show()
	var folder := HoopGuest.folder()
	if folder == "" or HoopGuest.write(world, game, by_odds) != OK:
		return
	var words := PackedStringArray(["--path", folder])
	if DisplayServer.get_name() == "headless":
		words.append("--headless")
	else:
		words.append_array(_same_window())
	words.append_array(["--", "guest=" + ProjectSettings.globalize_path(HoopGuest.FILE)])
	_its = OS.create_process(OS.get_executable_path(), words)
	# This window has nothing to do, and the other one needs the computer.
	_slow = [OS.low_processor_usage_mode, Engine.max_fps]
	OS.low_processor_usage_mode = true
	Engine.max_fps = 12


func _exit_tree() -> void:
	if _its >= 0:
		OS.low_processor_usage_mode = _slow[0]
		Engine.max_fps = _slow[1]


## The other window comes up right over this one.
func _same_window() -> PackedStringArray:
	var window := get_window()
	if window.mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]:
		return ["--fullscreen", "--screen", str(window.current_screen)]
	if window.mode == Window.MODE_MAXIMIZED:
		return ["--maximized", "--screen", str(window.current_screen)]
	return ["--position", "%d,%d" % [window.position.x, window.position.y], "--resolution", "%dx%d" % [window.size.x, window.size.y]]


func _process(delta: float) -> void:
	_looks += delta
	if _told or _looks < 0.2:
		return
	_looks = 0.0
	if _its < 0 or not OS.is_process_running(_its):
		_told = true
		if DisplayServer.get_name() != "headless":
			get_window().grab_focus()
		over.emit()


## The rest is played by the odds over there, and its window closes.
func leave() -> void:
	if not _asked:
		_asked = true
		FileAccess.open(HoopGuest.FILE + HoopGuest.STOP, FileAccess.WRITE)
		_sheet.queue_redraw()


## Called once, also when somebody leaves in the middle.
func finish_game() -> void:
	if _settled:
		return
	_settled = true
	if _its >= 0 and OS.is_process_running(_its):
		leave()
		var until := Time.get_ticks_msec() + WAITS
		while OS.is_process_running(_its) and Time.get_ticks_msec() < until:
			OS.delay_msec(50)
		if OS.is_process_running(_its):
			OS.kill(_its)
	if not HoopGuest.settle(world, game):
		HoopSim.play(world, game, true)
	HoopGuest.clear()


func _show() -> void:
	var over_it := CanvasLayer.new()
	add_child(over_it)
	_sheet = Control.new()
	over_it.add_child(_sheet)
	_sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var look := Look.worn()
	_sheet.draw.connect(func() -> void:
		var room := _sheet.size
		_sheet.draw_rect(Rect2(Vector2.ZERO, room), Color("0b0c10"))
		var middle := room / 2.0
		for i in 2:
			var club: Club = game["away" if i == 0 else "home"]
			var at := middle + Vector2(-290 if i == 0 else 110, -190)
			Emblem.draw(_sheet, club, Rect2(at, Vector2(180, 180)))
			look.say(_sheet, Rect2(at + Vector2(-60, 190), Vector2(300, 34)), club.full().to_upper(), look.head_tilted, 22, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		look.say(_sheet, Rect2(middle.x - 60, middle.y - 130, 120, 60), "AT", look.head_tilted, 36, Color(1, 1, 1, 0.6), HORIZONTAL_ALIGNMENT_CENTER)
		look.say(_sheet, Rect2(middle.x - 400, middle.y + 70, 800, 30), "Playing the rest..." if _asked else "The game is on in its own window. The box score comes up here when it is over.", look.body, 18, Color(1, 1, 1, 0.8), HORIZONTAL_ALIGNMENT_CENTER))
	var place := Control.new()
	_sheet.add_child(place)
	place.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	Press.make(place, Rect2(-110, 120, 220, 46), "Stop watching", leave, "main")
