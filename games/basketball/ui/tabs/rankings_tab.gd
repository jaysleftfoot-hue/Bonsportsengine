class_name RankingsTab
extends HubTab
## The Top 25 poll, the power rating of everybody, and who would get into the playoffs today.

var _view := 0
var _note: Label
var _table_view: StatTable


func _ready() -> void:
	var bar := _head("Rankings")
	UiKit.segments(bar, ["Top 25", "Power rating", "Who gets in"], 0, func(index: int) -> void:
		_view = index
		_table_view.scroll_to_top()
		refresh())
	_note = UiKit.paragraph(self, "", UiKit.SMALL, UiKit.MUTED)
	_table_view = _table(self, [
		StatTable.col("", 40, {"fixed": true}), StatTable.col("Team", 200, {"left": true, "grow": 2.0, "fixed": true}), StatTable.col("Move", 56, {"fixed": true, "tip": "Places up or down since last week"}), StatTable.col("Conference", 150, {"left": true, "grow": 1.0, "fixed": true}),
		StatTable.col("Record", 66, {"fixed": true}), StatTable.col("Conf", 60, {"fixed": true, "tip": "Record in the conference"}), StatTable.col("Margin", 66, {"fixed": true, "kind": "one", "tip": "Average points won or lost by"}), StatTable.col("Last 5", 96, {"fixed": true})])


func refresh() -> void:
	var rows: Array[StatTable.Row] = []
	match _view:
		0:
			_note.text = "Voted every week. The voters look at how good a team is, at its record, and at where it was last week."
			var ranked := league.teams.filter(func(team: Team) -> bool: return team.rank > 0)
			ranked.sort_custom(func(a: Team, b: Team) -> bool: return a.rank < b.rank)
			for team: Team in ranked:
				var move: Variant = {"text": "new", "color": UiKit.ACCENT} if team.last_rank == 0 else null
				if team.last_rank > 0 and team.last_rank != team.rank:
					move = {"text": "%+d" % (team.last_rank - team.rank), "color": UiKit.GOOD if team.rank < team.last_rank else UiKit.BAD}
				rows.append(_row(team.rank, team, move))
		1:
			_note.text = "Who would win on a neutral court: points won and lost by, corrected for the opponents and the home court."
			for team in Rankings.by_power(league):
				rows.append(_row(rows.size() + 1, team, null))
		2:
			_show_field(rows)
	_table_view.set_rows(rows, "The first poll comes out soon.")


func _row(place: Variant, team: Team, move: Variant) -> StatTable.Row:
	return StatTable.row([place, {"text": team.school, "icon": UiKit.team_picture(team), "in_color": true, "link": team}, move, str(league.conference(team.conference)["short"]), team.record_text(), team.conference_record(), team.margin(), team.results.slice(-5)], null, team == league.user_team)


## Everybody who would be in if the season ended today, in the order the committee has them.
func _show_field(rows: Array[StatTable.Row]) -> void:
	if league.national:
		_note.text = "The field is set. The bracket is on its own screen."
	else:
		_note.text = "If it all ended today: the first of every conference is in, and %d more are invited. The last eight of those play in The Bubble." % (League.PLACES_IN_FIELD - league.conferences.size())
	var champions: Array[Team] = []
	for entry in league.conferences:
		champions.append(league.table(entry["id"])[0])
	var invited := Rankings.invited(league, champions, League.PLACES_IN_FIELD - league.conferences.size() + 8)
	var count := League.PLACES_IN_FIELD - league.conferences.size()
	for part: Array in [["Invited", 0, count - 8], ["The Bubble: eight teams for four places", count - 8, count], ["First eight out", count, count + 8]]:
		rows.append(StatTable.heading(part[0]))
		for i in range(part[1], mini(part[2], invited.size())):
			rows.append(_row(i + 1, invited[i], null))
	rows.append(StatTable.heading("In as the first of their conference"))
	champions.sort_custom(func(a: Team, b: Team) -> bool: return a.power > b.power)
	for team in champions:
		rows.append(_row(null, team, null))
