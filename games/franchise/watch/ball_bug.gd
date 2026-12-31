class_name BallBug
extends Control
## What lies over the picture of a watched baseball game: the score, the count, the men on base, names and results, and the
## buttons for speed and leaving.

const DARK := Color(0.035, 0.045, 0.065, 0.95)
const SOFT := Color(1, 1, 1, 0.62)

var watch: BallWatch
var _clubs: Array[Club] = []
var _score: Array[int] = [0, 0]
var _inning := 1
var _side := 0
var _outs := 0
var _on := [false, false, false]
var _count := [0, 0]
var _pitcher: Man
var _thrown := 0
var _speed := ""
var _speed_name := ""
var _card := ""
var _card_man: Man
var _card_line := ""
var _said: Array = []
var _again := false
var _break := {}
var _lines: Array = []
var _hits: Array = []
var _wrong: Array = []
var _final := false
var _counted := false
var _since_cut := 9.0
var _idle := 0.0
var _buttons: Control
var _presses := {}
var _look: Look


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	_look = Look.now
	_buttons = Control.new()
	_buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_buttons)
	_buttons.size = Vector2(1280, 720)
	var x := 1280.0 - 24.0
	for row: Array in [["leave", "Leave", 84], ["finish", "Finish game", 116], ["half", "Skip half inning", 142], ["pace", "At-bats", 116], ["speed", "Speed 1x", 92], ["pause", "Pause", 80]]:
		x -= row[2]
		_presses[row[0]] = Press.make(_buttons, Rect2(x, 20, row[2] - 6, 34), row[1], _press.bind(row[0]))


func _press(what: String) -> void:
	if not watch.ready_to_show and what != "leave":
		return
	match what:
		"pause":
			watch.paused = not watch.paused
			_name("pause", "Play" if watch.paused else "Pause")
		"speed":
			watch.speed = 1.0 if watch.speed > 3.0 else watch.speed * 2.0
			_name("speed", "Speed %dx" % int(watch.speed))
		"pace":
			watch.pace = (watch.pace + 1) % 3
			_name("pace", BallWatch.PACES[watch.pace])
		"half":
			watch.skip_half()
		"finish":
			watch.finish_game()
			watch._scenes.clear()
			watch._made.clear()
			watch._end()
		"leave":
			watch.finish_game()
			watch.over.emit()


func _name(what: String, words: String) -> void:
	var press: Press = _presses[what]
	press.title = words
	press.accessibility_name = words
	press.queue_redraw()


func _input(event: InputEvent) -> void:
	if event is InputEventMouse or event is InputEventKey:
		_idle = 0.0
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE and watch.ready_to_show and get_viewport().gui_get_focus_owner() == null:
		_press("pause")


func _process(delta: float) -> void:
	_since_cut += delta
	_idle += delta
	var shown := watch.ready_to_show and (_idle < 3.0 or watch.paused or _final)
	_buttons.modulate.a = move_toward(_buttons.modulate.a, 1.0 if shown else 0.0, delta * 4.0)
	_buttons.visible = _buttons.modulate.a > 0.01
	queue_redraw()


func set_up(clubs: Array[Club], _teams: Array[Team]) -> void:
	_clubs = clubs


func situation(step: Dictionary, plan: PlayPlan, count: Array, thrown: int, _today: Dictionary) -> void:
	_inning = step["inning"]
	_side = step["side"]
	_outs = step["outs"]
	_count = count
	_counted = false
	_pitcher = plan.who["P"]
	_thrown = thrown
	_on = [plan.who.get("R1") != null, plan.who.get("R2") != null, plan.who.get("R3") != null]
	_said = []
	_speed = ""


func card(which: String, plan: PlayPlan, today: Dictionary) -> void:
	_card = which
	if which == "":
		return
	_card_man = plan.who["P" if which == "pitcher" else "B"]
	var stats := _card_man.stats
	if which == "pitcher":
		_card_line = "Now pitching   ·   %s   ·   ERA %.2f   ·   K %d" % [stats.get("W-L", "0-0"), stats.get("ERA", 0.0), stats.get("K", 0)]
	else:
		var row: Array = today.get(_card_man, [0, 0, 0])
		if int(stats.get("AB", 0)) == 0:
			_card_line = "Bats %s   ·   %s   ·   %d lb   ·   Age %d" % [{"L": "left", "R": "right"}.get(_card_man.bats, "both"), "%d'%d\"" % [_card_man.height / 12, _card_man.height % 12], _card_man.weight, _card_man.age]
		else:
			_card_line = "AVG %s   ·   HR %d   ·   RBI %d" % [("%.3f" % float(stats.get("AVG", 0.0))).trim_prefix("0"), stats.get("HR", 0), stats.get("RBI", 0)]
		if row[0] > 0:
			_card_line += "   ·   Today %d for %d" % [row[1], row[0]]


func replaying(on: bool) -> void:
	if on != _again:
		_since_cut = 0.0
	_again = on


func interlude(step: Dictionary, lines: Array, hits: Array, wrong: Array) -> void:
	_break = step
	_lines = lines
	_hits = hits
	_wrong = wrong


func settled(step: Dictionary, _line: Array) -> void:
	_score = [step["score_after"][0], step["score_after"][1]]
	_outs = step["outs_after"]
	for k in 3:
		_on[k] = step["after"][k] != null


func final(_sim: BallSim, lines: Array, hits: Array, wrong: Array) -> void:
	_final = true
	_lines = lines
	_hits = hits
	_wrong = wrong
	_score = [_sim.score[0], _sim.score[1]]
	for key: String in ["pause", "speed", "pace", "half", "finish"]:
		(_presses[key] as Press).visible = false


## Called with the time of the play.
func tick(time: float, scene: Dictionary) -> void:
	var plan: PlayPlan = scene["plan"]
	if scene.has("replay"):
		return
	if time > 0.25 and _speed == "":
		_speed = "%d" % roundi(plan.pitch["mph"])
		_speed_name = plan.pitch["name"]
	if scene.has("card") and time > plan.starts + 0.2:
		_card = ""
	if time > 0.7 and not _counted and not scene.has("after"):
		_counted = true
		_count = [_count[0] + (1 if plan.pitch["what"] in ["ball", "wild"] else 0), mini(_count[1] + (1 if plan.pitch["what"] in ["strike", "miss", "foul"] else 0), 2)]
	if scene.has("say") and time > float(scene["say_at"]) and _said.is_empty():
		var say: Variant = scene["say"]
		_said = say if say is Array else [say, "", ""]
		var step: Dictionary = scene["step"]
		if scene.has("after") or scene.has("after_steal"):
			settled(step, [])
			if scene.get("parts", false):
				_outs = int(step["outs_after"]) - (1 if int(step["steal"]) < 0 else 0)
				for k in 3:
					_on[k] = step["on_hit"][k] != null
		elif scene.has("after_wild"):
			_score[_side] = int(step["score"][_side]) + (step["wild_scored"] as Array).size()
			for k in 3:
				_on[k] = step["wild_on"][k] != null


static func _short(club: Club) -> String:
	return club.id.to_upper().left(3) if club.id.length() <= 4 else club.city.to_upper().left(3)


func _draw() -> void:
	if _look == null:
		return
	if not watch.ready_to_show:
		_waiting()
		return
	if _final or not _break.is_empty():
		_table()
		return
	_bug()
	if _card != "":
		_lower()
	elif not _said.is_empty():
		_result()
	if _again:
		var plate := Rect2(24, 20, 118, 34)
		Look.slab(self, plate, Color("b3131f"), 0.25)
		_look.say(self, plate, "REPLAY", _look.head_tilted, 22, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	if _since_cut < 0.45 and not _clubs.is_empty():
		# A stripe in the home colors goes over the picture.
		var x := lerpf(-900, 1500, _since_cut / 0.45)
		for row: Array in [[0.0, _clubs[1].primary, 520.0], [90.0, _clubs[1].secondary, 60.0]]:
			draw_colored_polygon(PackedVector2Array([Vector2(x + row[0] + 200, 0), Vector2(x + row[0] + 200 + row[2], 0), Vector2(x + row[0] + row[2], 720), Vector2(x + row[0], 720)]), row[1])


func _waiting() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color("0b0f16"))
	var home: Club = watch.game["home"]
	var away: Club = watch.game["away"]
	for k in 2:
		var club: Club = [away, home][k]
		var x := 0.0 if k == 0 else 640.0
		draw_colored_polygon(PackedVector2Array([Vector2(x + (0 if k == 0 else 40), 200), Vector2(x + 680 - (0 if k == 0 else 40), 200), Vector2(x + 600 + (0 if k == 0 else 40), 440), Vector2(x - (0 if k == 0 else 40), 440)]), Look.dark_enough(club.primary, 4.5))
		_look.say(self, Rect2(x + 60, 262, 520, 40), club.city.to_upper(), _look.label, 28, Color(1, 1, 1, 0.8), HORIZONTAL_ALIGNMENT_CENTER)
		_look.say(self, Rect2(x + 60, 300, 520, 70), club.name.to_upper(), _look.head_tilted, 60, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		_look.say(self, Rect2(x + 60, 372, 520, 30), club.record(), _look.label, 24, Color(1, 1, 1, 0.8), HORIZONTAL_ALIGNMENT_CENTER)
	Look.bar(self, Rect2(440, 520, 400, 6), watch.loading, Color.WHITE)
	_look.say(self, Rect2(440, 536, 400, 30), "Players are taking the field", _look.label, 20, SOFT, HORIZONTAL_ALIGNMENT_CENTER)


func _bug() -> void:
	var at := Vector2(24, 604)
	var all := Rect2(at, Vector2(372, 84))
	draw_rect(all, DARK)
	draw_rect(Rect2(at.x, at.y - 18, 372, 18), Color(0.0, 0.0, 0.0, 0.88))
	_look.say(self, Rect2(at.x + 10, at.y - 18, 200, 18), "BONSPORTS NETWORK", _look.label, 14, Color(1, 1, 1, 0.78))
	if _pitcher:
		_look.say(self, Rect2(at.x + 180, at.y - 18, 182, 18), "P: %s   %d" % [_pitcher.last, _thrown], _look.label, 14, Color(1, 1, 1, 0.92), HORIZONTAL_ALIGNMENT_RIGHT)
	for k in 2:
		var club := _clubs[k]
		var row := Rect2(at.x, at.y + k * 42, 170, 42)
		draw_rect(row, Look.dark_enough(club.primary, 4.5))
		draw_rect(Rect2(row.position, Vector2(6, 42)), club.secondary)
		_look.say(self, Rect2(row.position.x + 16, row.position.y, 90, 42), _short(club), _look.head, 30, Color.WHITE)
		_look.say(self, Rect2(row.position.x + 108, row.position.y, 54, 42), str(_score[k]), _look.head, 34, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	draw_rect(Rect2(at.x, at.y + 41.5, 170, 1), Color(0, 0, 0, 0.5))
	# The bases.
	var middle := at + Vector2(214, 40)
	for k in 3:
		var spot := middle + ([Vector2(19, 0), Vector2(0, -19), Vector2(-19, 0)][k] as Vector2)
		var shape := PackedVector2Array([spot + Vector2(0, -12), spot + Vector2(12, 0), spot + Vector2(0, 12), spot + Vector2(-12, 0)])
		draw_colored_polygon(shape, Color("ffcf4a") if _on[k] else Color(1, 1, 1, 0.16))
	# Inning.
	var x := at.x + 268
	var up := _side == 0
	var tip := Vector2(x + 13, at.y + (15 if up else 27))
	draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-8, 12 if up else -12), tip + Vector2(8, 12 if up else -12)]), Color("ffcf4a"))
	_look.say(self, Rect2(x + 26, at.y, 30, 42), str(_inning), _look.head, 28, Color.WHITE)
	_look.say(self, Rect2(at.x + 322, at.y, 44, 42), "%d-%d" % _count, _look.head, 28, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	for k in 3:
		draw_circle(Vector2(at.x + 286 + k * 20, at.y + 62), 6.5, Color("ffcf4a") if k < _outs else Color(1, 1, 1, 0.18), true, -1.0, true)
	_look.say(self, Rect2(at.x + 338, at.y + 48, 32, 28), "OUT", _look.label, 15, SOFT)
	if _speed != "" and _card == "" and not _again:
		var plate := Rect2(at.x + 380, at.y + 42, 176, 42)
		draw_rect(plate, DARK)
		_look.say(self, Rect2(plate.position.x + 10, plate.position.y, 40, 42), _speed, _look.head, 30, Color("ffcf4a"))
		_look.say(self, Rect2(plate.position.x + 50, plate.position.y, 122, 42), "MPH  " + _speed_name, _look.label, 19, Color.WHITE)


func _lower() -> void:
	var club := _clubs[_side if _card == "batter" else 1 - _side]
	var plate := Rect2(420, 610, 640, 78)
	draw_rect(plate, DARK)
	draw_rect(Rect2(plate.position, Vector2(640, 46)), Look.dark_enough(club.primary, 4.5))
	draw_rect(Rect2(plate.position, Vector2(7, 78)), club.secondary)
	var wide := _look.say(self, Rect2(plate.position.x + 22, plate.position.y, 470, 46), "%s %s" % [_card_man.first, _card_man.last.to_upper()], _look.head, 34, Color.WHITE)
	_look.say(self, Rect2(plate.position.x + 34 + wide, plate.position.y + 2, 60, 46), "#%d" % _card_man.number, _look.label, 24, Color(1, 1, 1, 0.75))
	_look.say(self, Rect2(plate.end.x - 82, plate.position.y, 70, 46), _card_man.place, _look.head, 28, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	_look.say(self, Rect2(plate.position.x + 22, plate.position.y + 46, 610, 32), _card_line, _look.label, 21, Color(1, 1, 1, 0.92))


func _result() -> void:
	var plate := Rect2(600, 628, 460, 60)
	var club := _clubs[_side]
	draw_rect(plate, DARK)
	draw_rect(Rect2(plate.position, Vector2(7, 60)), club.secondary)
	var words: String = _said[0]
	var under: String = _said[1]
	if under == "":
		_look.say(self, Rect2(plate.position.x + 22, plate.position.y, 420, 60), words.to_upper(), _look.head, 32, Color.WHITE)
	else:
		_look.say(self, Rect2(plate.position.x + 22, plate.position.y + 2, 420, 34), words.to_upper(), _look.head, 28, Color.WHITE)
		_look.say(self, Rect2(plate.position.x + 22, plate.position.y + 33, 420, 24), under, _look.label, 19, Color("ffcf4a"))


## The line score between innings and at the end.
func _table() -> void:
	var many := maxi(9, (_lines[0] as Array).size())
	var wide := 330.0 + many * 44.0 + 180.0
	var at := Vector2((1280 - wide) / 2.0, 470)
	draw_rect(Rect2(at, Vector2(wide, 176)), DARK)
	draw_rect(Rect2(at, Vector2(wide, 44)), Color(0, 0, 0, 0.6))
	var title := "Final" if _final else ("Middle" if int(_break["side"]) == 0 else "End") + " of the " + World.ordinal(int(_break["inning"]))
	_look.say(self, Rect2(at.x + 20, at.y, 300, 44), title.to_upper(), _look.head, 26, Color("ffcf4a"))
	for i in many:
		_look.say(self, Rect2(at.x + 330 + i * 44, at.y, 44, 44), str(i + 1), _look.label, 20, SOFT, HORIZONTAL_ALIGNMENT_CENTER)
	for i in 3:
		_look.say(self, Rect2(at.x + 330 + many * 44 + 10 + i * 54, at.y, 54, 44), "RHE"[i], _look.label, 20, SOFT, HORIZONTAL_ALIGNMENT_CENTER)
	for k in 2:
		var club := _clubs[k]
		var y := at.y + 44 + k * 66
		draw_rect(Rect2(at.x, y, 320, 66), Look.dark_enough(club.primary, 4.5))
		draw_rect(Rect2(at.x, y, 7, 66), club.secondary)
		_look.say(self, Rect2(at.x + 22, y, 290, 66), club.city.to_upper(), _look.head, 30, Color.WHITE)
		for i in (_lines[k] as Array).size():
			_look.say(self, Rect2(at.x + 330 + i * 44, y, 44, 66), str(_lines[k][i]), _look.label, 24, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		for i in 3:
			_look.say(self, Rect2(at.x + 330 + many * 44 + 10 + i * 54, y, 54, 66), str([_score[k], _hits[k], _wrong[k]][i]), _look.head, 28, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
