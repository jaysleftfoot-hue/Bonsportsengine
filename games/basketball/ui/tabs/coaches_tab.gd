class_name CoachesTab
extends HubTab
## The coaches and what they can learn. The page itself is the engine's BseCoachBoard, this gives it the look of the game.

var _place: Control
var _foot: HBoxContainer
var _job := 0
var _kind := ""
var _market := false
var _asked := false


func _ready() -> void:
	heading = "Coaching staff"
	_place = Control.new()
	_place.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_place.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(_place)
	_foot = UiKit.row(self, 14)
	_foot.custom_minimum_size.y = 34
	_place.resized.connect(_ask)


## A job: 0 is the user.
func open(about: Variant) -> void:
	if about is int:
		_job = about


func refresh() -> void:
	_ask()


func _ask() -> void:
	if not _asked:
		_asked = true
		_build.call_deferred()


func _again(words := "") -> void:
	if words != "":
		changed.emit(words)
	else:
		_ask()


func _build() -> void:
	_asked = false
	if _place.size.x < 700.0:
		return
	for old in _place.get_children():
		_place.remove_child(old)
		old.queue_free()
	var team := league.user_team
	var closed := Bench.closed(league)
	_job = clampi(_job, 0, team.staff.size() - 1)
	var board := BseCoachBoard.new()
	board.tree = Bench.tree(league)
	board.staff = team.staff
	board.at = _job
	board.chosen = _kind
	board.may = _job == 0 and not league.coach_decides
	board.goals = league.coach_goals.map(func(goal: Array) -> Array: return [goal[0], goal[3], goal[2]])
	if _job > 0:
		board.others = league.coach_market[_job] if _job < league.coach_market.size() else []
		board.looking = _market and closed == ""
		board.cost = func(coach: Dictionary) -> String: return Bench.money(board.tree.pay(coach))
		if closed == "":
			board.refuses = func(coach: Dictionary) -> String: return Bench.refuses(league, _job, coach)
		board.purse = "%s a year is free for this job" % Bench.money(maxi(Bench.room_for(league, _job), 0))
	board.shape = "ball"
	board.ink = UiKit.TEXT
	board.quiet = UiKit.MUTED
	board.mark = UiKit.VALUE
	board.good = UiKit.GOOD
	board.small = 15
	board.say = _say
	board.panel = _panel
	board.press = func(parent: Node, place: Rect2, words: String, does: Callable, main: bool) -> BaseButton:
		var button := UiKit.main_button(parent, words, does) if main else UiKit.button(parent, words, does)
		button.position = place.position
		button.size = place.size
		return button
	board.icon = func(on: CanvasItem, name: String, place: Rect2, color: Color) -> void: on.draw_texture_rect(Icons.of(name, 48), place, false, color)
	board.face = func(parent: Node, coach: Dictionary, place: Rect2) -> void: CoachView.make(parent, coach, team, place)
	board.ground = _court
	board.size = _place.size
	_place.add_child(board)
	board.changed.connect(func(words: String) -> void:
		_kind = board.chosen
		Bench.measure(league)
		_again(words))
	board.coach_chosen.connect(func(which: int) -> void:
		_job = which
		_kind = ""
		_market = false
		_again())
	board.market.connect(func(open: bool) -> void:
		_market = open
		_again())
	board.hired.connect(func(coach: Dictionary) -> void:
		var why := Bench.hire(league, _job, coach)
		_market = false
		_kind = ""
		_again(why if why != "" else "%s joins your staff." % coach["name"]))
	UiKit.clear(_foot)
	if _job == 0:
		var own := CheckButton.new()
		own.text = "He picks his own skills"
		own.set_pressed_no_signal(league.coach_decides)
		own.toggled.connect(func(on: bool) -> void:
			league.coach_decides = on
			if on:
				Bench.picks(league, team.staff[0])
				Bench.measure(league)
			_again("Your coach picks his own skills now." if on else "You pick the skills now."))
		_foot.add_child(own)
		UiKit.paragraph(_foot, "Wins, ranked wins, titles, star signings and season goals bring experience. 25 is an average coach, 50 a hall of famer.", UiKit.SMALL, UiKit.MUTED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		UiKit.paragraph(_foot, (closed + " " if closed != "" else "") + "Your assistants spend their own points.", UiKit.SMALL, UiKit.MUTED).size_flags_horizontal = Control.SIZE_EXPAND_FILL


static func _say(on: CanvasItem, place: Rect2, words: String, how: String, letters: int, color: Color, side: int) -> void:
	var font: Font = {"head": UiKit.head_font, "strong": UiKit.bold_font, "label": UiKit.label_font}.get(how, UiKit.plain_font)
	if how == "body":
		on.draw_multiline_string(font, place.position + Vector2(0, font.get_ascent(letters)), words, HORIZONTAL_ALIGNMENT_LEFT, place.size.x, letters, maxi(int(place.size.y / font.get_height(letters)), 1), color)
		return
	while letters > 10 and font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x > place.size.x:
		letters -= 1
	on.draw_string(font, place.position + Vector2(0, (place.size.y + font.get_ascent(letters) - font.get_descent(letters)) / 2), words, side, place.size.x, letters, color)


static func _panel(on: CanvasItem, place: Rect2, title: String) -> Rect2:
	var sheet := Sheet.new()
	sheet.top = Color(UiKit.PANEL, 0.9)
	sheet.bottom = Color(UiKit.PANEL.darkened(0.45), 0.95)
	on.draw_style_box(sheet, place)
	var room := place.grow_individual(-14, -10, -14, -10)
	if title != "":
		UiKit.section_bar(on, Rect2(place.position + Vector2(6, 6), Vector2(place.size.x - 12, 30)))
		_say(on, Rect2(place.position + Vector2(6, 6), Vector2(place.size.x - 12, 30)), title.to_upper(), "head", UiKit.TITLE, UiKit.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
		room = room.grow_side(SIDE_TOP, -32)
	return room


## A court from above, with the web on the center circle.
static func _court(on: Control, middle: Vector2, radius: float) -> void:
	_panel(on, Rect2(Vector2.ZERO, on.size), "")
	var room := Rect2(Vector2.ZERO, on.size).grow(-8)
	var wood := Color("b9834a")
	var planks := 18
	for i in planks:
		on.draw_rect(Rect2(room.position.x, room.position.y + room.size.y * i / planks, room.size.x, room.size.y / planks), Color(wood.darkened(0.08 * float(i * 7 % 5) / 4.0), 0.20))
	var paint := Color(1, 1, 1, 0.16)
	on.draw_rect(room.grow(-6), paint, false, 3.0)
	on.draw_line(Vector2(room.position.x + 6, middle.y), Vector2(room.end.x - 6, middle.y), paint, 3.0)
	on.draw_circle(middle, radius * 1.02, Color(0.04, 0.08, 0.2, 0.62), true, -1, true)
	on.draw_arc(middle, radius * 1.02, 0, TAU, 96, Color(1, 1, 1, 0.35), 3.0, true)
	for end: float in [-1.0, 1.0]:
		var line := middle.y + end * (room.size.y / 2 - 6)
		on.draw_rect(Rect2(Vector2(middle.x - 60, minf(line, line - end * 90)), Vector2(120, 90)), paint, false, 3.0)
