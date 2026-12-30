class_name StandingsTab
extends HubTab
## The table of a conference, or how the conferences compare.

var _conference := ""
var _bar: HBoxContainer
var _slogan: Label
var _table_view: StatTable


func _ready() -> void:
	_bar = _head("Standings")
	_slogan = UiKit.short_label(self, "", UiKit.BODY, UiKit.MUTED)
	_table_view = _table(self, [])
	_table_view.row_chosen.connect(func(data: Variant) -> void:
		if data is String:
			_conference = data
			refresh())


func refresh() -> void:
	if _conference != "all" and league.conference(_conference).is_empty():
		_conference = league.user_team.conference
	while _bar.get_child_count() > 1:
		var old := _bar.get_child(-1)
		_bar.remove_child(old)
		old.queue_free()
	UiKit.spacer(_bar).size_flags_vertical = Control.SIZE_FILL
	UiKit.button(_bar, "Compare all conferences", func() -> void:
		_conference = "all"
		refresh())
	_conference_choice(_bar, _conference, func(id: String) -> void:
		_conference = id
		refresh()).tooltip_text = "Conference"
	if _conference == "all":
		_show_all()
		return
	_slogan.text = "%s: %s" % [league.conference(_conference)["name"], league.conference(_conference)["slogan"]]
	_table_view.set_columns([
		StatTable.col("", 34, {"fixed": true}), StatTable.col("Team", 190, {"left": true, "grow": 2.0}), StatTable.col("Conf", 60, {"key": true, "tip": "Record in the conference"}), StatTable.col("All", 60, {"tip": "Record in all games"}),
		StatTable.col("Home", 60), StatTable.col("For", 60, {"kind": "one", "tip": "Points scored a game"}), StatTable.col("Against", 66, {"kind": "one", "tip": "Points allowed a game"}), StatTable.col("Streak", 60), StatTable.col("Rating", 60, {"tip": "Place in the country by the power rating"}), StatTable.col("Last 5", 96, {"fixed": true})])
	var rows: Array[StatTable.Row] = []
	for team in league.table(_conference):
		var games := maxf(team.games(), 1.0)
		rows.append(StatTable.row([rows.size() + 1, {"text": team.ranked_name(), "icon": UiKit.team_picture(team), "in_color": true, "link": team}, {"text": team.conference_record(), "sort": team.conference_wins - team.conference_losses}, {"text": team.record_text(), "sort": team.win_share()},
			{"text": "%d-%d" % [team.home_wins, team.home_losses], "sort": team.home_wins - team.home_losses}, team.scored / games, team.allowed / games, TeamForm.streak(team.results), team.power_rank if team.games() > 0 else team.preseason_rank, team.results.slice(-5)], null, team == league.user_team))
	_table_view.set_rows(rows)


func _show_all() -> void:
	_slogan.text = "All %d conferences by the average rating of their teams. Click one to see its table." % league.conferences.size()
	_table_view.set_columns([
		StatTable.col("", 34, {"fixed": true}), StatTable.col("Conference", 240, {"left": true, "grow": 2.0}), StatTable.col("First", 170, {"left": true, "grow": 1.0}), StatTable.col("Ranked", 66, {"tip": "Teams in the Top 25"}), StatTable.col("Average rank", 100, {"key": true})])
	var all: Array = []
	for entry in league.conferences:
		var teams := league.table(entry["id"])
		var total := 0.0
		for team in teams:
			total += team.power_rank if team.games() > 0 else team.preseason_rank
		all.append([total / maxf(teams.size(), 1.0), entry, teams])
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var rows: Array[StatTable.Row] = []
	for part: Array in all:
		var first: Team = part[2][0]
		rows.append(StatTable.row([rows.size() + 1, part[1]["name"], {"text": first.school, "icon": UiKit.team_picture(first), "in_color": true, "link": first}, part[2].filter(func(team: Team) -> bool: return team.rank > 0).size(), roundi(part[0])], part[1]["id"], part[1]["id"] == league.user_team.conference))
	_table_view.set_rows(rows)
