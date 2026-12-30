class_name ScheduleTab
extends HubTab
## Every game of a team, or all games of one day.

var _team: Team
var _by_day := false
var _day := -1
var _bar: HBoxContainer
var _table_view: StatTable


func _ready() -> void:
	_bar = _head("Schedule")
	_table_view = _table(self, [])
	_table_view.row_chosen.connect(func(fixture: Fixture) -> void:
		if fixture.result:
			game_opened.emit(fixture))


func refresh() -> void:
	if _team == null or league.team_by_id(_team.id) == null:
		_team = league.user_team
	if _day < 0 or not _by_day:
		_day = maxi(league.day - 1, 0)
	while _bar.get_child_count() > 1:
		var old := _bar.get_child(-1)
		_bar.remove_child(old)
		old.queue_free()
	UiKit.segments(_bar, ["One team", "One day"], int(_by_day), func(index: int) -> void:
		_by_day = index == 1
		refresh())
	UiKit.spacer(_bar).size_flags_vertical = Control.SIZE_FILL
	if _by_day:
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
		_show_team()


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
