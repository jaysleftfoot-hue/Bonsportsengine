class_name BallBug
extends Control
## What lies over the picture of a watched baseball game: the score graphic and the lower third of the network that shows it,
## the line score between innings, and the buttons for speed and leaving. Which network it is comes from Networks. Clubs are
## counted as in the box score here, away first, and the TV graphics have the home team first.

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
## How long the speed of the last pitch has been there. After a while the pitcher and his count are back.
var _speed_age := 0.0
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
## What is on TV, see Networks.plan().
var _plan := {}
var _tv: BseScorebug
var _third: BseLowerThird
## The replay sign and the sweep before and after one, over everything but the buttons.
var _over: Control
## What was painted last, so that it isn't painted again until something changes.
var _painted: Array = []
var _painted_over: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	_look = Look.now
	_buttons = Control.new()
	_buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over = Control.new()
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.draw.connect(_paint_over)
	add_child(_over)
	add_child(_buttons)
	_buttons.size = Vector2(1280, 720)
	_plan = Networks.plan(watch.world, watch.game)
	var x := 1280.0 - 24.0
	for row: Array in [["leave", "Leave", 84], ["finish", "Finish game", 116], ["half", "Skip half inning", 142], ["pace", "At-bats", 116], ["speed", "Speed 1x", 92], ["pause", "Pause", 80]]:
		x -= row[2]
		_presses[row[0]] = Press.make(_buttons, Rect2(x, 20, row[2] - 6, 34), row[1], _press.bind(row[0]))
	Volume.make(_buttons, Rect2(1106, 60, 150, 34))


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
	var now: Array = [watch.ready_to_show, watch.loading, _final, _break.is_empty(), _score, _lines, _hits, _wrong]
	if now != _painted:
		# With copies, because the watched game goes on writing into its lists.
		_painted = now.duplicate(true)
		queue_redraw()
	var over: Array = [_again, _since_cut < 0.45, now]
	if over != _painted_over or _since_cut < 0.45:
		_painted_over = over.duplicate(true)
		_over.queue_redraw()
	if _tv:
		_go_on(delta)


func set_up(clubs: Array[Club], _teams: Array[Team]) -> void:
	_clubs = clubs
	_tv = FranchiseBug.bug(Sport.BASEBALL, _plan, watch.game)
	if _tv.place == BseScorebug.Place.BOTTOM:
		# The plate is in the middle at the bottom when the batter is seen from close.
		_tv.place = BseScorebug.Place.BOTTOM_LEFT
	_third = FranchiseBug.third(Sport.BASEBALL, _plan, watch.game, _tv)
	for one: Control in [_tv, _third]:
		one.modulate.a = 1.0
		add_child(one)
		move_child(one, _over.get_index())
	# The buttons go below a score graphic in the middle at the top, and to the other side of one in a corner.
	match _tv.place:
		BseScorebug.Place.TOP: _buttons.position.y = _under_tv()
		BseScorebug.Place.TOP_LEFT: _buttons.position.x = 14
		BseScorebug.Place.TOP_RIGHT: _buttons.position.x = -602


## Where there is room below a score graphic at the top, with its panel and its news.
func _under_tv() -> float:
	return _tv.box.y + _tv.sport.panel.y + BseScorebug.EDGE + 22.0


## The TV graphics as things are now. They are only painted again if that has changed.
func _go_on(delta: float) -> void:
	var on := watch.ready_to_show and not _final and _break.is_empty()
	_tv.visible = on
	if not on:
		_third.clear()
		return
	var rate := 0.0 if watch.paused else watch.speed
	_speed_age += delta * rate
	_tv.show_state(state())
	_tv.advance(delta, rate)
	_third.advance(delta, rate)


## What the score graphic shows.
func state() -> BseBugState:
	var now := BseBugState.new()
	now.points.assign([_score[1], _score[0]])
	if _hits.size() == 2:
		now.stat.assign([_hits[1], _hits[0]])
	now.period = "TOP" if _side == 0 else "BOT"
	now.clock = World.ordinal(_inning).to_upper()
	now.share = 1.0 - _outs / 3.0
	now.ball = 1 - _side
	now.big = str(_said[0]).to_upper() if not _said.is_empty() and str(_said[0]) in ["Home run", "Grand slam"] else ""
	now.extra = {"on": _on.duplicate(), "count": _count.duplicate(), "outs": _outs, "pitcher": _pitcher.last if _pitcher else "", "thrown": _thrown + _count[0] + _count[1], "speed": _speed if _speed_age < 4.0 and not _again else "", "pitch": _speed_name}
	return now


func situation(step: Dictionary, plan: PlayPlan, count: Array, thrown: int, _today: Dictionary) -> void:
	if _third and not _said.is_empty():
		_third.take_off()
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
		if _third and _said.is_empty():
			_third.take_off()
		return
	_card_man = plan.who["P" if which == "pitcher" else "B"]
	var stats := _card_man.stats
	var facts: Array = []
	if which == "pitcher":
		_card_line = "%s  •  %s" % [Sport.long_name(Sport.BASEBALL, _card_man.place), "Throws left" if _card_man.hand == "L" else "Throws right"]
		facts = [[str(stats.get("W-L", "0-0")), "W-L"], ["%.2f" % float(stats.get("ERA", 0.0)), "ERA"], [str(int(stats.get("K", 0))), "K"]]
	else:
		var row: Array = today.get(_card_man, [0, 0, 0])
		_card_line = "%s  •  %s" % [Sport.long_name(Sport.BASEBALL, _card_man.place), "Bats %s" % {"L": "left", "R": "right"}.get(_card_man.bats, "both")] if row[0] == 0 else "Today %d for %d" % [row[1], row[0]]
		facts = _build(_card_man)
		if int(stats.get("AB", 0)) > 0:
			facts = [[("%.3f" % float(stats.get("AVG", 0.0))).trim_prefix("0"), "AVG"], [str(int(stats.get("HR", 0))), "HR"], [str(int(stats.get("RBI", 0))), "RBI"]]
	if _third:
		_third.put(_person(_card_man, "NOW PITCHING" if which == "pitcher" else "NOW BATTING", _card_line, facts))


## For a man without numbers yet.
static func _build(man: Man) -> Array:
	return [[man.tall(), "HT"], [str(man.weight), "WT"], [str(man.age), "YRS"]]


## What the lower third says about a man, see BseLowerThird.
func _person(man: Man, tag: String, line: String, facts: Array) -> Dictionary:
	return {"kind": "player", "side": 0 if man.club == _clubs[1] else 1, "tag": tag, "note": "", "number": man.number, "name": man.full(), "first": man.first, "last": man.last, "short": man.short(), "line": line, "facts": facts}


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
		_speed_age = 0.0
	if scene.has("card") and time > plan.starts + 0.2:
		if _card != "" and _third:
			_third.take_off()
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
		_tell(scene)


## The result: under the batter's name if he has one, else as news next to the score.
func _tell(scene: Dictionary) -> void:
	if _tv == null:
		return
	if not scene.has("after"):
		_tv.tell(str(_said[0]).to_upper())
		return
	var man: Man = scene["step"]["man"]
	var line := str(_said[1])
	if line == "":
		line = "%s, %s" % [Sport.long_name(Sport.BASEBALL, man.place), man.club.name]
	_third.put(_person(man, str(_said[0]).to_upper(), line, _build(man) if man.stats.get("AB", 0) == 0 else [[("%.3f" % float(man.stats["AVG"])).trim_prefix("0"), "AVG"], [str(int(man.stats["HR"])), "HR"], [str(int(man.stats["RBI"])), "RBI"]]), 4.5)


func _draw() -> void:
	if _look == null:
		return
	if not watch.ready_to_show:
		_waiting()
	elif _final or not _break.is_empty():
		_table()


## The replay sign, and the sweep over the picture when one starts or ends.
func _paint_over() -> void:
	if _look == null or not watch.ready_to_show or _final or not _break.is_empty():
		return
	if _again:
		var high := 20.0
		if _tv and _tv.place in [BseScorebug.Place.TOP, BseScorebug.Place.TOP_LEFT]:
			high = _under_tv() + 12.0
		elif _tv and _tv.place == BseScorebug.Place.TOP_RIGHT:
			high = 66.0
		var plate := Rect2(24, high, 118, 34)
		Look.slab(_over, plate, Color("b3131f"), 0.25)
		_look.say(_over, plate, "REPLAY", _look.head_tilted, 22, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	if _since_cut < 0.45 and not _clubs.is_empty():
		# A stripe in the home colors goes over the picture.
		var x := lerpf(-900, 1500, _since_cut / 0.45)
		for row: Array in [[0.0, _clubs[1].primary, 520.0], [90.0, _clubs[1].secondary, 60.0]]:
			_over.draw_colored_polygon(PackedVector2Array([Vector2(x + row[0] + 200, 0), Vector2(x + row[0] + 200 + row[2], 0), Vector2(x + row[0] + row[2], 720), Vector2(x + row[0], 720)]), row[1])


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
	_sign(Vector2(640, 128))
	var title := Networks.title(_plan)
	_look.say(self, Rect2(240, 152, 800, 30), title if title != "" else str(_plan["network"]["slogan"]), _look.label, 22, SOFT, HORIZONTAL_ALIGNMENT_CENTER)
	Look.bar(self, Rect2(440, 520, 400, 6), watch.loading, Color.WHITE)
	_look.say(self, Rect2(440, 536, 400, 30), "Players are taking the field", _look.label, 20, SOFT, HORIZONTAL_ALIGNMENT_CENTER)


## The line score between innings and at the end.
func _table() -> void:
	var many := maxi(9, (_lines[0] as Array).size())
	var wide := 330.0 + many * 44.0 + 180.0
	var at := Vector2((1280 - wide) / 2.0, 470)
	_sign(Vector2(at.x + wide / 2.0, at.y - 22))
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


## The network's logo on its own color, around a point.
func _sign(middle: Vector2) -> void:
	FranchiseBug.sign_on(self, Sport.BASEBALL, _plan["network"], middle, 44)
