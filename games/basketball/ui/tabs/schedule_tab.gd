class_name ScheduleTab
extends HubTab
## Every game of a team on a calendar or as a list, or all games of one day.

var _team: Team
var _view := 0
var _day := -1
## A day of the month on show, or -1 for the month it is now.
var _month := -1
var _page: VBoxContainer
var _side: VBoxContainer
var _months: MonthView
var _bar: HBoxContainer
var _table_view: StatTable


func _ready() -> void:
	_bar = _head("Schedule")
	_page = UiKit.panel(self)
	(_page.get_parent() as Control).size_flags_vertical = Control.SIZE_EXPAND_FILL
	var parts := UiKit.row(_page, 14)
	parts.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_side = UiKit.column(parts, 6)
	_side.custom_minimum_size.x = 190
	_side.size_flags_horizontal = Control.SIZE_FILL
	_side.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_months = MonthView.make(parts, league)
	_months.game_chosen.connect(func(fixture: Fixture) -> void:
		if fixture.result:
			game_opened.emit(fixture)
		else:
			team_opened.emit(fixture.other(_team)))
	_months.month_turned.connect(_turn_month)
	_table_view = _table(self, [])
	_table_view.row_chosen.connect(func(fixture: Fixture) -> void:
		if fixture.result:
			game_opened.emit(fixture))


func refresh() -> void:
	if _team == null or league.team_by_id(_team.id) == null:
		_team = league.user_team
	if _day < 0 or _view < 2:
		_day = maxi(league.day - 1, 0)
	while _bar.get_child_count() > 1:
		var old := _bar.get_child(-1)
		_bar.remove_child(old)
		old.queue_free()
	UiKit.segments(_bar, ["Calendar", "List", "One day"], _view, func(index: int) -> void:
		_view = index
		refresh())
	(_page.get_parent() as Control).visible = _view == 0
	_table_view.visible = _view > 0
	heading = "Calendar" if _view == 0 else "Schedule"
	UiKit.spacer(_bar).size_flags_vertical = Control.SIZE_FILL
	if _view == 2:
		UiKit.icon_button(_bar, "back", "The day before", _turn.bind(-1))
		UiKit.headline(_bar, UiKit.date(league, _day), UiKit.HEADING).size_flags_vertical = Control.SIZE_SHRINK_CENTER
		UiKit.icon_button(_bar, "forward", "The day after", _turn.bind(1))
		_show_day()
	else:
		_conference_choice(_bar, _team.conference, func(id: String) -> void:
			_team = league.table(id)[0]
			refresh())
		_team_choice(_bar, _team.conference, _team, func(team: Team) -> void:
			_team = team
			refresh())
		if _view == 0:
			_show_months()
		else:
			_show_team()


func mood() -> Color:
	return mood_of(_team) if _view < 2 else Backdrop.NIGHT


## The team and the month on the left, the days on the right.
func _show_months() -> void:
	var games := league.games_of(_team)
	if _month < 0:
		_month = league.day if not games.is_empty() else 0
		if not games.is_empty():
			_month = clampi(_month, games[0].day, games[-1].day)
	UiKit.clear(_side)
	var turn := UiKit.row(_side, 4)
	UiKit.icon_button(turn, "back", "The month before", _turn_month.bind(-1))
	var name := UiKit.short_label(turn, MonthView.title_of(league, _month).get_slice(" ", 0).to_upper(), UiKit.TITLE, UiKit.VALUE)
	name.add_theme_font_override("font", UiKit.head_font)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.icon_button(turn, "forward", "The month after", _turn_month.bind(1))
	UiKit.spacer(_side)
	var crest := UiKit.picture(_side, UiKit.team_picture(_team, 160), 150)
	crest.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for line: Array in [[_team.school.to_upper(), UiKit.HEADING, UiKit.TEXT], [_team.name.to_upper(), UiKit.TITLE, UiKit.TEXT], ["(%s)" % _team.record_text(), UiKit.HEADING, UiKit.VALUE]]:
		var words := UiKit.short_label(_side, line[0], line[1], line[2])
		words.add_theme_font_override("font", UiKit.head_font)
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.spacer(_side)
	for fact: Array in [["Conference", _team.conference_record()], ["Home", "%d-%d" % [_team.home_wins, _team.home_losses]], ["Streak", TeamForm.streak(_team.results)], ["Rank", "#%d" % _team.rank if _team.rank > 0 else "-"]]:
		var row := UiKit.row(_side, 8)
		UiKit.label(row, fact[0], UiKit.BODY).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiKit.headline(row, fact[1], UiKit.TITLE, UiKit.VALUE)
	_months.show_month(_team, _month)


func _turn_month(by: int) -> void:
	var games := league.games_of(_team)
	var next := MonthView.turned(league, MonthView.month_of(league, _month), by)
	if games.is_empty() or next > games[-1].day or MonthView.turned(league, next, 1) <= games[0].day:
		return
	_month = next
	_show_months()


func _turn(by: int) -> void:
	var days := league.fixtures.map(func(fixture: Fixture) -> int: return fixture.day)
	var next := _day + by
	while next >= 0 and next <= int(days.max()) and not next in days:
		next += by
	if next in days:
		_day = next
	refresh()


func _kind(fixture: Fixture) -> String:
	if fixture.event != "":
		return fixture.event
	return fixture.title if fixture.title != "" else ("Conference" if fixture.kind == Fixture.Kind.CONFERENCE else "")


func _show_team() -> void:
	_table_view.set_columns([
		StatTable.col("Date", 96, {"left": true, "fixed": true}), StatTable.col("", 34, {"left": true, "fixed": true}), StatTable.col("Opponent", 190, {"left": true, "grow": 2.0, "fixed": true}),
		StatTable.col("Record", 70, {"fixed": true, "tip": "The opponent's record now"}), StatTable.col("Game", 170, {"left": true, "grow": 1.0, "fixed": true}), StatTable.col("Result", 130, {"left": true, "fixed": true}), StatTable.col("On", 130, {"left": true, "fixed": true, "extra": true, "tip": "The network that shows it"})])
	_table_view.portraits = false
	var rows: Array[StatTable.Row] = []
	for fixture in league.games_of(_team):
		var other := fixture.other(_team)
		var result: Variant = null
		if fixture.result:
			var won := fixture.winner() == _team
			result = {"text": "%s %s" % ["W" if won else "L", TeamForm.score(fixture, _team)], "color": UiKit.GOOD if won else UiKit.BAD}
		rows.append(StatTable.row([UiKit.date(league, fixture.day), "vs" if fixture.neutral or fixture.home == _team else "at", {"text": other.ranked_name(), "icon": UiKit.team_picture(other), "in_color": true, "link": other}, other.record_text(), _kind(fixture), result, str(Networks.plan(league, fixture)["network"]["name"])], fixture, fixture == league.next_game()))
	_table_view.set_rows(rows, "The schedule is not made yet.")
	_table_view.scroll_to_marked()


func _show_day() -> void:
	_table_view.set_columns([
		StatTable.col("Away", 180, {"left": true, "grow": 1.0, "fixed": true}), StatTable.col("Home", 180, {"left": true, "grow": 1.0, "fixed": true}), StatTable.col("Score", 120, {"left": true, "fixed": true}), StatTable.col("Game", 190, {"left": true, "grow": 1.0, "fixed": true})])
	_table_view.portraits = false
	var games := league.fixtures.filter(func(fixture: Fixture) -> bool: return fixture.day == _day)
	var weight := func(fixture: Fixture) -> int:
		var total := 1000 if fixture.involves(league.user_team) else 0
		for team: Team in [fixture.home, fixture.away]:
			total += 30 - team.rank if team.rank > 0 else 0
			total += 20 if team.conference == league.user_team.conference else 0
		return total
	games.sort_custom(func(a: Fixture, b: Fixture) -> bool: return weight.call(a) > weight.call(b) or (weight.call(a) == weight.call(b) and a.id < b.id))
	var rows: Array[StatTable.Row] = []
	for fixture: Fixture in games:
		var cells: Array = []
		for side in [1, 0]:
			var team: Team = fixture.home if side == 0 else fixture.away
			var cell := {"text": team.ranked_name(), "icon": UiKit.team_picture(team), "in_color": true, "link": team}
			if fixture.result and fixture.winner() != team:
				cell["color"] = UiKit.MUTED
			cells.append(cell)
		cells.append(TeamForm.score(fixture, fixture.away) if fixture.result else "")
		cells.append(_kind(fixture) if _kind(fixture) != "Conference" else str(league.conference(fixture.home.conference)["short"]))
		rows.append(StatTable.row(cells, fixture, fixture.involves(league.user_team)))
	_table_view.set_rows(rows, "No games on this day.")
