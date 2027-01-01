class_name StandingsTab
extends HubTab
## The table of a conference, or how the conferences compare.

var _conference := ""
var _bar: HBoxContainer
var _slogan: Label
var _table_view: StatTable
var _card: VBoxContainer


func _ready() -> void:
	_bar = _head("Standings")
	_slogan = UiKit.short_label(self, "", UiKit.BODY, UiKit.MUTED)
	var parts := UiKit.row(self, UiKit.SPACE)
	parts.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_card = UiKit.panel(parts)
	(_card.get_parent() as Control).size_flags_vertical = Control.SIZE_EXPAND_FILL
	(_card.get_parent() as Control).size_flags_horizontal = Control.SIZE_FILL
	(_card.get_parent() as Control).custom_minimum_size.x = 424
	_table_view = _table(parts, [])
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
	(_card.get_parent() as Control).visible = _conference != "all"
	if _conference == "all":
		heading = "Conferences"
		_show_all()
		return
	heading = "Conference standings"
	_show_card()
	_slogan.text = str(league.conference(_conference)["slogan"])
	_table_view.set_columns([
		StatTable.col("", 34, {"fixed": true}), StatTable.col("Team", 190, {"left": true, "grow": 2.0}), StatTable.col("Conf", 60, {"key": true, "tip": "Record in the conference"}), StatTable.col("All", 60, {"tip": "Record in all games"}),
		StatTable.col("Home", 60, {"extra": true}), StatTable.col("For", 60, {"extra": true, "kind": "one", "tip": "Points scored a game"}), StatTable.col("Agst", 60, {"extra": true, "kind": "one", "tip": "Points allowed a game"}), StatTable.col("Streak", 78), StatTable.col("Rating", 60, {"tip": "Place in the country by the power rating"}), StatTable.col("Last 5", 96, {"fixed": true})])
	var rows: Array[StatTable.Row] = []
	for team in league.table(_conference):
		var games := maxf(team.games(), 1.0)
		rows.append(StatTable.row([rows.size() + 1, {"text": team.ranked_name(), "icon": UiKit.team_picture(team), "in_color": true, "link": team}, {"text": team.conference_record(), "sort": team.conference_wins - team.conference_losses}, {"text": team.record_text(), "sort": team.win_share()},
			{"text": "%d-%d" % [team.home_wins, team.home_losses], "sort": team.home_wins - team.home_losses}, team.scored / games, team.allowed / games, TeamForm.streak(team.results), team.power_rank if team.games() > 0 else team.preseason_rank, team.results.slice(-5)], null, team == league.user_team))
	_table_view.set_rows(rows)


func mood() -> Color:
	return Backdrop.tint_of(ConferenceMark.color_of(league, _conference), Color.WHITE) if _conference != "all" and _conference != "" else Backdrop.NIGHT


## The conference: its mark, its schools, where they are, and what they have won since the league began.
func _show_card() -> void:
	UiKit.clear(_card)
	var entry := league.conference(_conference)
	var color := ConferenceMark.color_of(league, _conference)
	var teams := league.table(_conference)
	NamePlate.make(_card, entry["name"]).with_note(str(_rank()), "RANK", color.darkened(0.15))
	var top := UiKit.row(_card, 10)
	ConferenceMark.make(top, league, _conference, 138)
	var crests := HFlowContainer.new()
	crests.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	crests.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	crests.add_theme_constant_override("h_separation", 4)
	crests.add_theme_constant_override("v_separation", 4)
	top.add_child(crests)
	var wide := 38 if teams.size() <= 12 else 31
	for team in teams:
		var crest := UiKit.icon_button(crests, "ball", team.full_name(), func() -> void: team_opened.emit(team), "QuietButton")
		crest.icon = UiKit.team_picture(team, wide)
		crest.custom_minimum_size = Vector2(wide + 4, wide + 4)
		crest.expand_icon = true
		for state: String in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
			crest.add_theme_color_override(state, Color.WHITE)
	UiKit.panel_title(_card, "Information")
	var map := RegionMap.make(_card, Vector2(300, 150))
	for team in teams:
		map.marked[team.state] = color.lightened(0.12)
	var titles := 0
	var last := "-"
	var finals := 0
	for season: Dictionary in league.history:
		for key: String in ["champion_id", "runner_up_id"]:
			var team := league.team_by_id(str(season.get(key, "")))
			if team and team.conference == _conference:
				finals += 1
				if key == "champion_id":
					titles += 1
					last = team.school
	var facts := GridContainer.new()
	facts.columns = 2
	facts.add_theme_constant_override("h_separation", 24)
	facts.add_theme_constant_override("v_separation", 0)
	_card.add_child(facts)
	var out: Array = teams.reduce(func(sum: Array, team: Team) -> Array: return [sum[0] + team.wins - team.conference_wins, sum[1] + team.losses - team.conference_losses], [0, 0])
	for fact: Array in [["Members", str(teams.size())], ["In the Top 25", str(teams.filter(func(team: Team) -> bool: return team.rank > 0).size())], ["Other games", "%d-%d" % out], ["Titles", str(titles)], ["Title games", str(finals)], ["Last title", last]]:
		var row := UiKit.row(facts, 8)
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiKit.label(row, fact[0], UiKit.BODY).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiKit.shorten_label(UiKit.headline(row, fact[1], UiKit.TITLE, UiKit.VALUE), str(fact[1]).left(12), fact[1])


## Its place among the conferences by the average rating of its teams.
func _rank() -> int:
	var mine := _average(league.table(_conference))
	return 1 + league.conferences.filter(func(entry: Dictionary) -> bool: return _average(league.table(entry["id"])) < mine).size()


static func _average(teams: Array[Team]) -> float:
	var total := 0.0
	for team in teams:
		total += team.power_rank if team.games() > 0 else team.preseason_rank
	return total / maxf(teams.size(), 1.0)


func _show_all() -> void:
	_slogan.text = "All %d conferences by the average rating of their teams. Click one to see its table." % league.conferences.size()
	_table_view.set_columns([
		StatTable.col("", 34, {"fixed": true}), StatTable.col("Conference", 240, {"left": true, "grow": 2.0}), StatTable.col("First", 170, {"left": true, "grow": 1.0}), StatTable.col("Ranked", 66, {"tip": "Teams in the Top 25"}), StatTable.col("Average rank", 100, {"key": true})])
	var all: Array = []
	for entry in league.conferences:
		var teams := league.table(entry["id"])
		all.append([_average(teams), entry, teams])
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var rows: Array[StatTable.Row] = []
	for part: Array in all:
		var first: Team = part[2][0]
		rows.append(StatTable.row([rows.size() + 1, part[1]["name"], {"text": first.school, "icon": UiKit.team_picture(first), "in_color": true, "link": first}, part[2].filter(func(team: Team) -> bool: return team.rank > 0).size(), roundi(part[0])], part[1]["id"], part[1]["id"] == league.user_team.conference))
	_table_view.set_rows(rows)
