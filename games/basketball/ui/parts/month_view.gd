class_name MonthView
extends Control
## A month of the schedule on the wall: the days in a grid, with the opponent's crest on game days and a big W or L over it.

signal game_chosen(fixture: Fixture)
signal month_turned(by: int)

const DAYS: Array[String] = ["MON", "TUE", "WED", "THU", "FRI", "SAT", "SUN"]
const MONTHS: Array[String] = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
const TOP := 30.0

var league: League
var team: Team
## The first day of the month, counted from the start of the schedule.
var first := 0
var _many := 30
var _lead := 0
var _games := {}
var _hover := -1


static func make(parent: Node, new_league: League) -> MonthView:
	var view := MonthView.new()
	view.league = new_league
	view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	view.focus_mode = Control.FOCUS_ALL
	view.mouse_exited.connect(func() -> void:
		view._hover = -1
		view.queue_redraw())
	parent.add_child(view)
	return view


## The month a day is in, as the first day of it.
static func month_of(league: League, day: int) -> int:
	return day - int(when(league, day)["day"]) + 1


static func when(league: League, day: int) -> Dictionary:
	return Time.get_datetime_dict_from_unix_time(Time.get_unix_time_from_datetime_string("%d-%s" % [league.year, league.start_date.substr(5)]) + day * 86400)


static func title_of(league: League, day: int) -> String:
	var date := when(league, day)
	return "%s %d" % [MONTHS[date["month"] - 1], date["year"]]


## The first day of the month before or after.
static func turned(league: League, day: int, by: int) -> int:
	return month_of(league, day - 1 if by < 0 else day + 32)


func show_month(new_team: Team, day: int) -> void:
	team = new_team
	first = month_of(league, day)
	_many = turned(league, first, 1) - first
	_lead = (league.weekday(first) + 6) % 7
	_games.clear()
	for fixture in league.games_of(team):
		if fixture.day >= first and fixture.day < first + _many:
			_games[fixture.day - first] = fixture
	queue_redraw()


func _cell(at: int) -> Rect2:
	var rows := ceili((_lead + _many) / 7.0)
	var box := Vector2(size.x / 7.0, (size.y - TOP) / rows)
	var spot := at + _lead
	return Rect2(Vector2(spot % 7 * box.x, TOP + spot / 7 * box.y), box).grow(-3)


func _draw() -> void:
	if team == null:
		return
	# The team's own crest, huge and faint, behind the month.
	var wide := size.y * 0.95
	draw_texture_rect(UiKit.team_picture(team, 512), Rect2(size.x * 0.5 - wide / 2, TOP + (size.y - TOP - wide) / 2, wide, wide), false, Color(1, 1, 1, 0.13))
	UiKit.section_bar(self, Rect2(0, 0, size.x, TOP - 4))
	for i in 7:
		draw_string(UiKit.head_font, Vector2(size.x * i / 7.0, 19), DAYS[i], HORIZONTAL_ALIGNMENT_CENTER, size.x / 7.0, 16, Color.WHITE)
	var next := league.next_game()
	for at in _many:
		var area := _cell(at)
		var fixture: Fixture = _games.get(at)
		var today := first + at == league.day
		draw_style_box(_box(Color(0, 0, 0, 0.42) if fixture == null else Color(0.03, 0.05, 0.11, 0.85), Color(1, 1, 1, 0.10) if fixture == null else (Color.WHITE if at == _hover else (UiKit.VALUE if fixture == next else Color("b3221c")))), area)
		if fixture:
			_draw_game(area, fixture)
		var ink := UiKit.VALUE if today else (Color.WHITE if fixture else UiKit.MUTED)
		draw_string_outline(UiKit.head_font, area.position + Vector2(7, 19), str(at + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 5, Color(0, 0, 0, 0.8))
		draw_string(UiKit.head_font, area.position + Vector2(7, 19), str(at + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, ink)


func _draw_game(area: Rect2, fixture: Fixture) -> void:
	var other := fixture.other(team)
	var here := fixture.neutral or fixture.home == team
	var tall := area.size.y
	var crest := minf(tall - 30.0, area.size.x * 0.55)
	var middle := area.position + Vector2(area.size.x * 0.5, 4 + crest / 2)
	draw_texture_rect(UiKit.team_picture(other, 96), Rect2(middle - Vector2.ONE * crest / 2, Vector2.ONE * crest), false, Color(1, 1, 1, 0.75 if fixture.result else 1.0))
	draw_string(UiKit.bold_font, area.position + Vector2(area.size.x - 38, 17), "vs" if here else "at", HORIZONTAL_ALIGNMENT_RIGHT, 32, 13, UiKit.MUTED)
	var line := area.end.y - 8
	var name := "%s%s" % ["#%d " % other.rank if other.rank > 0 else "", other.school]
	if fixture.result:
		var won := fixture.winner() == team
		var letter := "W" if won else "L"
		var letters := int(crest * 0.86)
		var wide := UiKit.title_font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x
		var spot := Vector2(middle.x - wide / 2, middle.y + letters * 0.34)
		draw_string_outline(UiKit.title_font, spot, letter, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, 7, Color.WHITE)
		draw_string(UiKit.title_font, spot, letter, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, Color("c4211b") if won else Color("1f45a3"))
		name = "%s  %s" % [other.id, TeamForm.score(fixture, team)]
	var small := 14
	while small > 11 and UiKit.bold_font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x > area.size.x - 8:
		small -= 1
	if UiKit.bold_font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x > area.size.x - 8:
		name = other.id
	draw_string_outline(UiKit.bold_font, Vector2(area.position.x + 4, line), name, HORIZONTAL_ALIGNMENT_CENTER, area.size.x - 8, small, 4, Color(0, 0, 0, 0.85))
	draw_string(UiKit.bold_font, Vector2(area.position.x + 4, line), name, HORIZONTAL_ALIGNMENT_CENTER, area.size.x - 8, small, Color.WHITE)


static func _box(fill: Color, rim: Color) -> StyleBoxFlat:
	var box := UiKit.box(fill, 0, 0, 7)
	box.border_color = rim
	box.set_border_width_all(2)
	return box


func _find(at: Vector2) -> int:
	for day: int in _games:
		if _cell(day).has_point(at):
			return day
	return -1


func _get_tooltip(at: Vector2) -> String:
	var day := _find(at)
	if day < 0:
		return ""
	var fixture: Fixture = _games[day]
	return "%s, %s %s (%s)%s" % [league.date_text(fixture.day), "vs" if fixture.neutral or fixture.home == team else "at", fixture.other(team).ranked_name(), fixture.other(team).record_text(), ". Click for the box score." if fixture.result else ""]


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var day := _find(event.position)
		if day != _hover:
			_hover = day
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if day >= 0 else Control.CURSOR_ARROW
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT and _find(event.position) >= 0:
			game_chosen.emit(_games[_find(event.position)])
		elif event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			month_turned.emit(-1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		month_turned.emit(-1 if event.is_action_pressed("ui_left") else 1)
		accept_event()
