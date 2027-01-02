class_name GridBug
extends Control
## What lies over the picture of a watched football game: the score graphic of the network that shows it, the two plays that
## were called once a play is over, the score by quarters, and the buttons. Which network it is comes from Networks, as in every sport. Clubs are counted as in the box
## score here, away first, and the TV graphics have the home team first.

const DARK := Color(0.035, 0.045, 0.065, 0.95)
const SOFT := Color(1, 1, 1, 0.62)
const DOWNS: Array[String] = ["", "1st", "2nd", "3rd", "4th"]

var watch: GridWatch
var score: Array = [0, 0]
var _clubs: Array[Club] = []
var _its := {}
var _clock := 3600.0
var _play_clock := 25.0
var _big := ""
var _told := false
var _again := false
var _since_cut := 9.0
var _idle := 0.0
var _final := false
var _card := {}
var _buttons: Control
var _presses := {}
var _look: Look
var _plan := {}
var _tv: BseScorebug
var _calls: PlayPanel
var _over: Control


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
	# Only the schools have a top 25.
	_plan["ranked"] = watch.world.college
	var x := 1280.0 - 24.0
	for row: Array in [["leave", "Leave", 84], ["finish", "Finish game", 116], ["drive", "Skip drive", 106], ["pace", GridWatch.PACES[watch.pace], 116], ["view", "Camera: " + GridWatch.VIEWS[watch.view], 150], ["speed", "Speed 1x", 92], ["pause", "Pause", 80]]:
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
		"view":
			watch.view = (watch.view + 1) % GridWatch.VIEWS.size()
			_name("view", "Camera: " + GridWatch.VIEWS[watch.view])
		"pace":
			watch.pace = (watch.pace + 1) % GridWatch.PACES.size()
			_name("pace", GridWatch.PACES[watch.pace])
		"drive":
			watch.skip_drive()
		"finish":
			watch.finish_game()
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


func set_up(clubs: Array[Club]) -> void:
	_clubs = clubs
	_tv = FranchiseBug.bug(Sport.FOOTBALL, _plan, watch.game)
	_calls = PlayPanel.make(self, _look)
	_tv.modulate.a = 1.0
	add_child(_tv)
	for one: Control in [_tv, _calls]:
		move_child(one, _over.get_index())
	match _tv.place:
		BseScorebug.Place.TOP: _buttons.position.y = _under_tv()
		BseScorebug.Place.TOP_LEFT: _buttons.position.x = 14
		BseScorebug.Place.TOP_RIGHT: _buttons.position.x = -512


func _under_tv() -> float:
	return _tv.box.y + _tv.sport.panel.y + BseScorebug.EDGE + 22.0


func _process(delta: float) -> void:
	_since_cut += delta
	_idle += delta
	_buttons.modulate.a = move_toward(_buttons.modulate.a, 1.0 if watch.ready_to_show and (_idle < 3.0 or watch.paused or _final) else 0.0, delta * 4.0)
	_buttons.visible = _buttons.modulate.a > 0.01
	if not watch.ready_to_show:
		queue_redraw()
	if _since_cut < 0.6:
		_over.queue_redraw()
	if _tv == null:
		return
	_tv.visible = watch.ready_to_show and not _final and _card.is_empty()
	if not _tv.visible:
		_calls.take_off()
		_calls.modulate.a = 0.0
		_calls.visible = false
		return
	var rate := 0.0 if watch.paused else watch.speed
	_tv.show_state(state())
	_tv.advance(delta, rate)
	_calls.advance(delta, rate)


# ---------------------------------------------------------------- words

func quarter_words(its: Dictionary) -> String:
	return "OT" if int(its["extra"]) > 0 else ["1ST", "2ND", "3RD", "4TH"][mini(its["quarter"], 3)]


func clock_words(left: float) -> String:
	if not _its.is_empty() and int(_its["extra"]) > 0:
		return ""
	var of := fposmod(left, 900.0) if left > 0.0 else 0.0
	if of < 0.5 and left > 1.0:
		of = 900.0
	return "%d:%02d" % [int(of) / 60, int(of) % 60]


func down_words(its: Dictionary) -> String:
	if int(its["down"]) < 0:
		return "EXTRA PT"
	return "%s & %s" % [DOWNS[clampi(its["down"], 1, 4)].to_upper(), "GOAL" if _to_goal(its) else str(its["need"])]


func _to_goal(its: Dictionary) -> bool:
	return int(its["spot"]) + int(its["need"]) >= 100


func state() -> BseBugState:
	var made := BseBugState.new()
	if _its.is_empty():
		return made
	made.points.assign([score[1], score[0]])
	made.period = quarter_words(_its)
	made.clock = clock_words(_clock)
	made.share = fposmod(_clock, 900.0) / 900.0
	made.ball = 1 - int(_its["side"])
	var near: Club = _clubs[_its["side"]] if int(_its["spot"]) <= 50 else _clubs[1 - int(_its["side"])]
	made.extra = {"down": clampi(_its["down"], 1, 4) if int(_its["down"]) > 0 else -1, "to_go": 0 if _to_goal(_its) else int(_its["need"]), "spot": "%s %d" % [near.id.to_upper().left(3), int(_its["spot"]) if int(_its["spot"]) <= 50 else 100 - int(_its["spot"])], "play_clock": int(_play_clock)}
	made.big = _big
	return made


# ---------------------------------------------------------------- what happens

## Something that has no picture at this pace: only the numbers go on.
func passes(told: Dictionary) -> void:
	if told["play"] == null and told["now"]["what"] == "play" and told["points"] == 0:
		score = told["score"]


func begin(scene: Dictionary) -> void:
	var told: Dictionary = scene["told"]
	var again: bool = scene["kind"] == "replay"
	if again or _again:
		_since_cut = 0.0
	_again = again
	_its = scene.get("its", told["now"])
	_waits = {}
	_card = {}
	_over.queue_redraw()
	queue_redraw()
	if scene["kind"] == "card":
		if scene.get("waits", false):
			var quarter := "%s  %s" % [quarter_words(_its), clock_words(told["clock"])]
			score = told["score"]
			_card = {"title": quarter, "line": "Coming up: the next play", "side": 0}
			return
		_kick(told)
		return
	if again:
		return
	if scene["kind"] == "referee":
		_since_cut = 0.0
		_clock = told["clock"]
		if told["flag"].get("to", {}).get("safety", false) and told["flag"]["voids"]:
			score = (told["score"] as Array).duplicate()
		_tell_flag(told)
		return
	score = (_its["score"] as Array).duplicate()
	_clock = _its["clock"]
	_play_clock = 9.0
	_big = ""
	_told = false
	_tv._news_left = 0.0
	_calls.take_off()


func tick(scene: Dictionary, delta: float) -> void:
	if scene["kind"] != "play":
		return
	var told: Dictionary = scene["told"]
	if float(scene["pre"]) > 0.0 and scene["at"] < 0.9:
		_play_clock = maxf(_play_clock - delta, 1.0)
		if told["now"]["what"] == "flag" and told["flag"]["key"] == "delay":
			_play_clock = minf(_play_clock, 1.0 + float(scene["pre"]))
		return
	if scene["at"] > 1.0 and scene["at"] < scene["whistle"]:
		# No time goes by on an extra point.
		_clock = maxf(float(_its["clock"]) - (float(scene["at"]) - 1.0), float(told["clock"]))
	if scene["at"] >= scene["whistle"] and not _told:
		_told = true
		if scene.has("film"):
			_tell_kick(told, scene["film"])
		else:
			_tell(told)
		if scene.get("its", told["now"]) == told["now"] and told.has("flag"):
			_tv.tell("FLAG")
	if scene["at"] < scene["whistle"] and told["now"]["what"] == "flag" and scene["at"] > 1.0:
		_clock = float(_its["clock"])
	if not _waits.is_empty() and scene["at"] >= scene["whistle"] + NAMES_HIM:
		_third.put(_waits)
		_waits = {}


## What the referee says, under the name of whoever did it.
func _tell_flag(told: Dictionary) -> void:
	var flag: Dictionary = told["flag"]
	var words := GridFlags.says(flag, told["now"])
	var man: Man = flag.get("man")
	_tv._news_left = 0.0
	if man == null or flag["ruling"] == "offset":
		_third.put({"tag": "OFFSETTING FOULS" if flag["ruling"] == "offset" else str(flag["name"]).to_upper(), "line": words[1], "big": ["", ""], "rows": [[str(told["flags"][0][0]), "FLAGS", str(told["flags"][1][0])], [str(told["flags"][0][1]), "YARDS", str(told["flags"][1][1])]]})
		return
	_third.put({"kind": "player", "side": 0 if man.club == _clubs[1] else 1, "tag": str(flag["name"]).to_upper(), "note": "", "number": man.number, "name": man.full(), "first": man.first, "last": man.last, "short": man.short(), "line": words[1], "facts": told["pens"]})


## The result at the whistle: the numbers, and under whose name it goes.
func _tell(told: Dictionary) -> void:
	var end: Dictionary = told["end"]
	var side: int = _its["side"]
	if told["points"] >= 6:
		score[side] += 6
	elif told["safety"] and not told.get("flag", {}).get("voids", false) or told.has("six"):
		score[1 - side] += 2 if told["safety"] else 6
	if told["now"]["what"] == "flag":
		return
	var flag: Dictionary = told.get("flag", {})
	var gain: int = end["gain"]
	var yards := "%d yard%s" % [absi(gain), "" if absi(gain) == 1 else "s"]
	var what := "Incomplete"
	match end["how"]:
		"run":
			what = ("%s runs for %s" % [end["carrier"].short(), yards]) if gain > 0 else ("No gain for %s" % end["carrier"].short() if gain == 0 else "%s loses %s" % [end["carrier"].short(), yards])
		"caught":
			what = ("%s to %s for %s" if gain >= 0 else "%s to %s, loss of %s") % [end["thrower"].short(), end["target"].short(), yards]
		"sack":
			var by: Man = end.get("tackler")
			what = ("%s sacks %s, loss of %s" % [by.short(), end["thrower"].short(), yards]) if by and by != end["thrower"] else "%s sacked, loss of %s" % [end["thrower"].short(), yards]
		"stolen":
			what = ("%s picks off %s" % [end["thief"].short(), end["thrower"].short()]) if end.get("thief") else "%s is picked off" % end["thrower"].short()
		"missed":
			if end.get("defended"):
				what = "%s breaks up the pass" % end["defended"].short()
			else:
				if end.get("dropped"):
					what = "%s drops it" % end["dropped"].short()
				_tv.tell("DROPPED BY %s" % end["dropped"].last.to_upper() if end.get("dropped") else "INCOMPLETE")
	var tag := "TOUCHDOWN" if told["points"] >= 6 or told.has("six") else "" if not flag.is_empty() and flag["ruling"] != "declined" else "SAFETY" if told["safety"] else "INTERCEPTION" if end["how"] == "stolen" else "FUMBLE" if end["lost"] else "SACK" if end["how"] == "sack" else "FIRST DOWN" if told["first"] else ""
	var play: GridPlay = told["play"]
	if play and _its.has("card"):
		var card: Dictionary = _its["card"]
		var add: String = {"TOUCHDOWN": "Touchdown!", "SAFETY": "Safety!", "FUMBLE": "Fumble!"}.get(tag, "First down" if told["first"] else "")
		_calls.put({"club": _clubs[side], "play": card["play"], "formation": card["formation"]}, {"club": _clubs[1 - side], "call": play.coverage.name}, what + (". " + add if add != "" else ""), bool(told["first"]) or told["points"] >= 6 or (gain >= 4 and not end["lost"] and end["how"] in ["run", "caught"]))
	elif man:
		var sums: Dictionary = told["sums"]
		_waits = ({"kind": "player", "side": 0 if man.club == _clubs[1] else 1, "tag": tag if tag != "" else "%s & %d" % [DOWNS[clampi(_its["down"], 1, 4)].to_upper(), _its["need"]], "note": (told["play"] as GridPlay).coverage.name if told["play"] else "", "number": man.number, "name": man.full(), "first": man.first, "last": man.last, "short": man.short(), "line": what, "facts": sums.get(man, [[man.tall(), "HT"], [str(man.weight), "WT"], [str(man.age), "YRS"]])})
	if tag in ["SAFETY", "FUMBLE", "INTERCEPTION"]:
		_tv.tell(tag)


## A kick that was seen: the numbers, and the kicker or the man who brought it back.
func _tell_kick(told: Dictionary, kick: GridKick) -> void:
	score = (told["score"] as Array).duplicate()
	var foot: Man = _its["foot"]
	var man := foot
	var tag := "GOOD" if kick.good else "NO GOOD"
	var what := ""
	var facts: Array = told["sums"].get(foot, [])
	if kick.kicks == "goal":
		if _its["what"] == "extra":
			what = "Extra point is good" if kick.good else ("Extra point hits the post" if kick.hit_post else "Misses the extra point")
		else:
			what = "Field goal from %d yards" % _its["far"] if kick.good else ("Off the post from %d yards" if kick.hit_post else "Misses from %d yards") % _its["far"]
		_tv.tell(("EXTRA POINT" if _its["what"] == "extra" else "FIELD GOAL") + (" IS GOOD" if kick.good else " IS NO GOOD"))
	else:
		var end: Dictionary = told["end"]
		tag = "PUNT"
		what = "%d-yard punt, %s" % [end["gross"], {"fair catch": "fair catch", "downed": "downed at the %d" % end["to"], "touchback": "touchback", "out of bounds": "out of bounds"}.get(end["ends"], "touchback" if end["touchback"] else "no return")]
		facts = [[str(end["gross"]), "YARDS"], ["%.1f" % end["hangs"], "HANG TIME"]]
		if end["back"] >= 5:
			man = end["returner"]
			tag = "RETURN"
			what = "Brings it back %d yards" % end["back"]
			facts = [[str(end["back"]), "YARDS"], [man.tall(), "HT"], [str(man.weight), "WT"]]
	_third.put({"kind": "player", "side": 0 if man.club == _clubs[1] else 1, "tag": tag, "note": "", "number": man.number, "name": man.full(), "first": man.first, "last": man.last, "short": man.short(), "line": what, "facts": facts})


func _kick(told: Dictionary) -> void:
	score = told["score"]
	_clock = told["clock"]
	var end: Dictionary = told["end"]
	var title := ""
	var line := ""
	match end["how"]:
		"good": title = "FIELD GOAL IS GOOD"; line = "%s from %d yards" % [_its["foot"].full(), _its["far"]]
		"wide": title = "NO GOOD"; line = "%s misses from %d yards" % [_its["foot"].full(), _its["far"]]
		"punt": title = "PUNT"; line = "%s kicks it away" % _its["foot"].full()
		_:
			if told["safety"]:
				title = "SAFETY"; line = "Two points for %s" % _clubs[1 - int(_its["side"])].city
			elif told.get("two", false):
				title = "TWO POINTS ARE GOOD" if told["after"] == 2 else "THE TRY FOR TWO FAILS"; line = _clubs[_its["side"]].full()
			else:
				title = "EXTRA POINT IS GOOD" if told["after"] == 1 else "EXTRA POINT IS NO GOOD"; line = _clubs[_its["side"]].full()
	_card = {"title": title, "line": line, "side": _its["side"]}
	queue_redraw()


func final() -> void:
	_final = true
	_card = {}
	score = watch.play.score
	for key: String in ["pause", "speed", "pace", "drive", "finish", "view"]:
		(_presses[key] as Press).visible = false
	queue_redraw()


# ---------------------------------------------------------------- painting

func _draw() -> void:
	if _look == null:
		return
	if not watch.ready_to_show:
		_waiting()
	elif _final or not _card.is_empty():
		_table()


func _paint_over() -> void:
	if _look == null or not watch.ready_to_show or _final or not _card.is_empty():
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
		var x := lerpf(-900, 1500, _since_cut / 0.45)
		for row: Array in [[0.0, _clubs[1].primary, 520.0], [90.0, _clubs[1].secondary, 60.0]]:
			_over.draw_colored_polygon(PackedVector2Array([Vector2(x + row[0] + 200, 0), Vector2(x + row[0] + 200 + row[2], 0), Vector2(x + row[0] + row[2], 720), Vector2(x + row[0], 720)]), row[1])


func _waiting() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color("0b0f16"))
	for k in 2:
		var club: Club = [watch.game["away"], watch.game["home"]][k]
		var x := 0.0 if k == 0 else 640.0
		var slant := 40.0
		var left := x + (0.0 if k == 0 else slant)
		var right := x + 680.0 - (0.0 if k == 0 else slant)
		draw_colored_polygon(PackedVector2Array([Vector2(left, 200), Vector2(right, 200), Vector2(right - slant * (1 if k == 0 else 0), 440), Vector2(left - slant * (0 if k == 0 else 1), 440)]), Look.dark_enough(club.primary, 4.5))
		_look.say(self, Rect2(x + 60, 262, 520, 40), club.city.to_upper(), _look.label, 28, Color(1, 1, 1, 0.8), HORIZONTAL_ALIGNMENT_CENTER)
		_look.say(self, Rect2(x + 60, 300, 520, 70), club.name.to_upper(), _look.head_tilted, 60, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		_look.say(self, Rect2(x + 60, 372, 520, 30), club.record(), _look.label, 24, Color(1, 1, 1, 0.8), HORIZONTAL_ALIGNMENT_CENTER)
	_sign(Vector2(640, 128))
	var title := Networks.title(_plan)
	_look.say(self, Rect2(240, 152, 800, 30), title if title != "" else str(_plan["network"]["slogan"]), _look.label, 22, SOFT, HORIZONTAL_ALIGNMENT_CENTER)
	Look.bar(self, Rect2(440, 520, 400, 6), watch.loading, Color.WHITE)
	_look.say(self, Rect2(440, 536, 400, 30), "Players are taking the field", _look.label, 20, SOFT, HORIZONTAL_ALIGNMENT_CENTER)


## The score by quarters, with what just happened above it.
func _table() -> void:
	var quarters: Array = watch.play.quarters
	var extra: bool = watch.play.extra > 0 and _final
	var many := 5 if extra else 4
	var wide := 330.0 + many * 60.0 + 90.0
	var at := Vector2((1280 - wide) / 2.0, 480)
	_sign(Vector2(640, at.y - 24))
	draw_rect(Rect2(at, Vector2(wide, 176)), DARK)
	draw_rect(Rect2(at, Vector2(wide, 44)), Color(0, 0, 0, 0.6))
	var title: String = "FINAL" if _final else _card["title"]
	_look.say(self, Rect2(at.x + 20, at.y, wide - 40, 44), title, _look.head, 26, Color("ffcf4a"))
	if not _final:
		_look.say(self, Rect2(at.x + 20, at.y, wide - 40, 44), _card["line"], _look.label, 20, SOFT, HORIZONTAL_ALIGNMENT_RIGHT)
	for k in 2:
		var club := _clubs[k]
		var y := at.y + 44 + k * 66
		draw_rect(Rect2(at.x, y, 320, 66), Look.dark_enough(club.primary, 4.5))
		draw_rect(Rect2(at.x, y, 7, 66), club.secondary)
		_look.say(self, Rect2(at.x + 22, y, 290, 66), club.city.to_upper(), _look.head, 30, Color.WHITE)
		if _final:
			for i in many:
				_look.say(self, Rect2(at.x + 330 + i * 60, y, 60, 66), str(quarters[k][i]), _look.label, 24, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		_look.say(self, Rect2(at.x + wide - 90, y, 80, 66), str(score[k]), _look.head, 40, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)


func _sign(middle: Vector2) -> void:
	FranchiseBug.sign_on(self, Sport.FOOTBALL, _plan["network"], middle, 44)
