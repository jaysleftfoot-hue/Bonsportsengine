class_name RosterTab
extends HubTab
## A team's page: how it is doing and all its players, by their stats or their ratings.

## The pages of the ratings: the main ones, a page for the parts of each, and the goalies'. Each has its button and its columns.
const RATING_PAGES := {
	"ALL": ["Main", {"offensive_iq": "Off IQ", "defensive_iq": "Def IQ", "shooting": "Shooting", "playmaking": "Playmaking", "agility": "Agility",
		"physical": "Physical", "defending": "Defense", "faceoffs": "Faceoffs"}],
	"OFFENSIVE IQ": ["Offensive IQ", {"pass_vision": "Pass vision", "shot_vision": "Shot vision", "shot_decisions": "Decisions", "offensive_positioning": "Positioning", "offensive_stick": "Stick"}],
	"DEFENSIVE IQ": ["Defensive IQ", {"takeaways": "Takeaways", "defensive_stick": "Stick", "defensive_pass_vision": "Pass vision", "defensive_positioning": "Positioning", "gap_control": "Gap control", "discipline": "Discipline"}],
	"SHOOTING": ["Shooting", {"wrist_power": "Wrist power", "wrist_accuracy": "Wrist acc.", "slap_power": "Slap power", "slap_accuracy": "Slap acc.", "quick_release": "Release"}],
	"PLAYMAKING": ["Playmaking", {"pass_accuracy": "Pass acc.", "pass_power": "Pass power", "deking": "Deking", "puck_control": "Control", "puck_protection": "Protection"}],
	"AGILITY": ["Agility", {"skating": "Speed", "acceleration": "Accel.", "stamina": "Stamina", "edge_work": "Edge work"}],
	"PHYSICAL": ["Physical", {"strength": "Strength", "toughness": "Toughness", "balance": "Balance", "durability": "Durability"}],
	"DEFENSE": ["Defense", {"checking_accuracy": "Check acc.", "checking_power": "Check power", "stick_checking": "Stick check", "shot_blocking": "Blocking"}],
	"GOALIES": ["Goalies", {"goalie_iq": "Goalie IQ", "reflexes": "Reflexes", "positioning": "Position", "butterfly": "Butterfly", "stand_up": "Stand-up", "rebounds": "Rebounds", "durability": "Durability"}],
}

var _choice: OptionButton
var _hero: TeamHero
var _facts: HBoxContainer
var _spotlight: Spotlight
var _table_view: StatTable
var _hint: Label
var _name: Button
var _by_ratings := false
var _pages: HBoxContainer


func _ready() -> void:
	_hero = TeamHero.make(self, 124, 16, 12)
	_hero.crest_spots = [0.8]
	var column := UiKit.column(_hero.body, 6)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	var bar := UiKit.row(column, 14)
	_name = UiKit.big_name(bar, "", func() -> void: pass, 34)
	_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name.focus_mode = Control.FOCUS_NONE
	_choice = _team_choice(bar, func(index: int) -> void: team_opened.emit(_choice.get_item_metadata(index)))
	UiKit.segments(bar, ["Stats", "Ratings"], 0, func(index: int) -> void:
		_by_ratings = index == 1
		_set_columns()
		refresh())
	_facts = UiKit.row(column, 24)
	_pages = UiKit.segments(self, RATING_PAGES.values().map(func(about: Array) -> String: return about[0]), 0, func(index: int) -> void: _table_view.show_page(RATING_PAGES.keys()[index]))
	_pages.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var row := UiKit.row(self, UiKit.SPACE)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_table_view = _table(row, [])
	_table_view.row_chosen.connect(func(player: Player) -> void: player_opened.emit(player))
	_table_view.page_turned.connect(_mark_page)
	_spotlight = Spotlight.make(row, league, _table_view)
	_hint = UiKit.paragraph(self, "", UiKit.TINY, UiKit.MUTED)
	_set_columns()


func open(about: Variant) -> void:
	_choose_team(_choice, about if about is Team else league.user_team)
	_table_view.scroll_to_top()


func _mark_page(_group: String) -> void:
	for i in RATING_PAGES.size():
		(_pages.get_child(i) as Button).set_pressed_no_signal(RATING_PAGES.keys()[i] == _table_view._page())


func _set_columns() -> void:
	_pages.visible = _by_ratings
	_table_view.always_pages = _by_ratings
	_table_view.own_pages.assign(RATING_PAGES.keys() if _by_ratings else [])
	var columns: Array[Dictionary] = [
		StatTable.col("#", 34, {"tip": "Number"}), StatTable.col("Player", 150, {"left": true, "grow": 3.0}),
		StatTable.col("Pos", 66, {"left": true, "tip": "Position"}), StatTable.col("Hand", 48, {"left": true, "always": _by_ratings, "tip": "The side a skater shoots from, or the hand a goalie catches with"}),
		StatTable.col("Age", 42, {"always": _by_ratings}), StatTable.col("OVR", 50, {"kind": "rating", "tip": "Overall"}), StatTable.col("POT", 50, {"always": _by_ratings, "tip": PotentialGrade.TIP}),
	]
	if _by_ratings:
		for page: String in RATING_PAGES:
			for key: String in RATING_PAGES[page][1]:
				columns.append(StatTable.col(RATING_PAGES[page][1][key], 92 if key == "playmaking" else 74, {"kind": "score", "page": page, "tip": "%s. %s" % [Player.full_title(key), Attributes.about(key)], "grow": 0.3}))
	else:
		columns.append_array([
			StatTable.col("Salary", 76, {"kind": "money", "grow": 0.5}), StatTable.col("Years", 58, {"tip": "Years left. +3 means a new three-year deal follows"}),
			StatTable.col("GP", 42, {"tip": "Games played"}), StatTable.col("G", 38, {"tip": "Goals"}), StatTable.col("A", 38, {"tip": "Assists"}), StatTable.col("PTS", 44, {"tip": "Points"}),
			StatTable.col("+/-", 44, {"kind": "signed", "extra": true, "tip": "Goals for minus goals against while he was on the ice at even strength"}),
			StatTable.col("TOI", 52, {"extra": true, "tip": "Ice time per game"}),
			StatTable.col("SV%", 52, {"kind": "share", "tip": "Share of shots saved"})])
	_table_view.set_columns(columns)
	_mark_page("")
	_hint.text = "Click a player to see his page, or a heading to sort. " + ("Green is a strength and red a weakness. The buttons above the table show the parts of each rating, and so do Q and E." if _by_ratings else "Between seasons, the stats are last season's.")


func refresh() -> void:
	var team: Team = _choice.get_selected_metadata()
	_build_facts(team)
	var rows: Array[StatTable.Row] = []
	if league.phase == League.RESIGNING:
		var expired := team.everyone().filter(func(player: Player) -> bool: return player.contract_years <= 0)
		if not expired.is_empty():
			rows.append(StatTable.heading("EXPIRED CONTRACTS"))
			for player: Player in expired:
				rows.append(_row(player))
	for list: Array in [team.roster, team.reserves]:
		var limit := int(league.rules["roster_max" if list == team.roster else "reserve_max"])
		rows.append(StatTable.heading("%s  (%d OF %d)" % ["ACTIVE ROSTER" if list == team.roster else "RESERVES", list.size(), limit]))
		for position in Player.POSITIONS:
			for player in Team.sorted_at(list, position):
				if league.phase != League.RESIGNING or player.contract_years > 0:
					rows.append(_row(player))
	_table_view.set_rows(rows)
	var best := team.everyone()
	best.sort_custom(func(a: Player, b: Player) -> bool: return a.overall() > b.overall())
	_spotlight.show_one_of(best)


func _build_facts(team: Team) -> void:
	UiKit.clear(_facts)
	_hero.show_teams([team], team)
	_name.text = team.full_name().to_upper()
	_name.resized.emit()
	RatingBadge.make(_facts, str(team.overall()), team.overall(), "", UiKit.HEADING).tooltip_text = "Team overall"
	var results: Array = TeamForm.everyone(league)[team.id]
	if not results.is_empty():
		_fact("Record", team.record_text())
		_fact("Place", Owner.ordinal(TeamForm.place(league, team)))
		var form := UiKit.column(_facts, 3)
		form.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		UiKit.caption(form, "Last 10", Color(1, 1, 1, 0.85))
		FormStrip.make(form, results)
	_fact("Strength", "%s of %d" % [Owner.ordinal(team.rank + 1), league.teams.size()])
	_fact("Outlook", team.direction.capitalize())
	_fact("Prospects", Owner.ordinal(TeamLevels.prospect_place(league, team)))
	if team.coach:
		_fact("Coach", "Level %d" % Staff.level(team.coach))
		_facts.get_child(-1).tooltip_text = "%s, %d years old, %s. An average head coach is level %d." % [team.coach.name, team.coach.age, Coach.PRAISE[team.coach.best_skill()], Staff.AVERAGE_LEVEL]
	if int(league.rules["salary_cap"]) <= 0:
		return
	var money := UiKit.column(_facts, 5)
	money.alignment = BoxContainer.ALIGNMENT_CENTER
	var space := league.cap_space(team)
	UiKit.short_label(money, "Payroll %s of %s. %s %s." % [UiKit.money(league.payroll(team)), UiKit.money(league.salary_cap()), UiKit.money(absi(space)), "left" if space >= 0 else "over the cap"],
		UiKit.SMALL, Color.WHITE)
	Meter.make(money, league.payroll(team), league.salary_cap(), Color.WHITE if space >= 0 else UiKit.on_night(UiKit.WARNING))


func _fact(title: String, value: String) -> void:
	var number := UiKit.fact(_facts, title, value, Color.WHITE)
	(number.get_parent().get_child(0) as Label).add_theme_color_override("font_color", Color(1, 1, 1, 0.85))


func _row(player: Player) -> StatTable.Row:
	var name := StatTable.name_cell(player)
	var letter := Captains.letter(player, _choice.get_selected_metadata())
	if letter != "" and not name.has("tip"):
		name["tip"] = "%s: %s" % [player.full_name(), Captains.TITLES[letter].to_lower()]
	var cells: Array = [player.number, name, Positions.text(player), player.hand(), player.age, player.overall(), StatTable.potential(player)]
	if _by_ratings:
		for page: String in RATING_PAGES:
			for key: String in RATING_PAGES[page][1]:
				if player.is_goalie() != (page == "GOALIES"):
					cells.append(null)
				else:
					cells.append(roundi(player.rating(key)) if ProScouting.knows(league, player, key) else "?")
		return StatTable.row(cells, player)
	var stats := _recent_stats(player)
	var years := {"text": str(player.contract_years) if player.contract_years > 0 else "0", "sort": player.contract_years}
	if player.contract_years <= 0:
		years["color"] = UiKit.WARNING
	if not player.extension.is_empty():
		years["text"] += "+%d" % int(player.extension["years"])
	var games := int(stats.get("gp", 0))
	cells.append_array([player.salary, years, games])
	if player.is_goalie():
		cells.append_array([null, null, null, null, null, Player.save_percentage(stats) if games > 0 else null])
	else:
		var seconds := int(stats.get("toi", 0)) / maxi(games, 1)
		cells.append_array([int(stats.get("g", 0)), int(stats.get("a", 0)), int(stats.get("g", 0)) + int(stats.get("a", 0)), int(stats.get("pm", 0)),
			{"text": "%d:%02d" % [seconds / 60, seconds % 60], "sort": seconds} if games > 0 else null, null])
	return StatTable.row(cells, player)