class_name RosterTab
extends HubTab
## A school's page: how it is doing, its coach, and all its players by their stats or their ratings.

var _team: Team
var _hero: TeamHero
var _choices: HBoxContainer
var _table_view: StatTable
var _coach: HBoxContainer


func _ready() -> void:
	_choices = _head("Roster")
	_hero = TeamHero.make(self, 124, 16, 12)
	_hero.crest_spots = [0.8]
	_table_view = _table(self, [
		StatTable.col("#", 34, {"tip": "Number"}), StatTable.col("Player", 170, {"left": true, "grow": 3.0}), StatTable.col("Pos", 40, {"left": true}),
		StatTable.col("OVR", 50, {"kind": "rating", "tip": "Overall"}),
		StatTable.col("Year", 64, {"left": true}), StatTable.col("Height", 56), StatTable.col("Weight", 56), StatTable.col("POT", 50, {"tip": PotentialGrade.TIP}),
		StatTable.col("Style", 150, {"left": true, "grow": 1.0, "tip": "What he does best"}), StatTable.col("From", 150, {"left": true, "grow": 1.0}),
		StatTable.col("GP", 40, {"tip": "Games played"}), StatTable.col("MIN", 48, {"kind": "one", "tip": "Minutes a game"}), StatTable.col("PTS", 48, {"kind": "one", "tip": "Points a game"}),
		StatTable.col("REB", 46, {"kind": "one", "tip": "Rebounds a game"}), StatTable.col("AST", 46, {"kind": "one", "tip": "Assists a game"}), StatTable.col("STL", 46, {"kind": "one", "tip": "Steals a game"}),
		StatTable.col("BLK", 46, {"kind": "one", "tip": "Blocks a game"}), StatTable.col("FG%", 52, {"kind": "share", "tip": "Field goals made of those tried"}), StatTable.col("3P%", 52, {"kind": "share", "tip": "Threes made of those tried"}),
		StatTable.col("FT%", 52, {"kind": "share", "tip": "Free throws made of those tried"}),
		StatTable.col("Mental", 62, {"kind": "score", "tip": "Offensive and defensive IQ. Discipline is not in it"}), StatTable.col("Finish", 62, {"kind": "score", "tip": "Finishing at the basket"}), StatTable.col("Shoot", 62, {"kind": "score", "tip": "Shooting"}),
		StatTable.col("Playmake", 72, {"kind": "score", "tip": "Passing and dribbling"}), StatTable.col("Defend", 62, {"kind": "score", "tip": "Defense"}), StatTable.col("Rebound", 66, {"kind": "score", "tip": "Rebounding"}), StatTable.col("Physical", 66, {"kind": "score", "tip": "Body and legs"})])
	_table_view.always_pages = true
	_table_view.row_chosen.connect(func(player: Player) -> void: player_opened.emit(player))
	_coach = UiKit.row(self, 22)


func open(about: Variant) -> void:
	_team = about if about is Team else league.user_team
	_table_view.scroll_to_top()


func mood() -> Color:
	return mood_of(_team)


func refresh() -> void:
	if _team == null or league.team_by_id(_team.id) == null:
		_team = league.user_team
	while _choices.get_child_count() > 1:
		var old := _choices.get_child(-1)
		_choices.remove_child(old)
		old.queue_free()
	UiKit.spacer(_choices).size_flags_vertical = Control.SIZE_FILL
	if _team != league.user_team:
		UiKit.button(_choices, "My team", func() -> void: team_opened.emit(league.user_team))
	_conference_choice(_choices, _team.conference, func(id: String) -> void: team_opened.emit(league.table(id)[0]))
	_team_choice(_choices, _team.conference, _team, func(team: Team) -> void: team_opened.emit(team))
	_refresh_hero()
	var rows: Array[StatTable.Row] = []
	var order := _team.roster.duplicate()
	order.sort_custom(func(a: Player, b: Player) -> bool: return a.exact_overall() > b.exact_overall())
	for player: Player in order:
		var stats := _recent_stats(player)
		var cells: Array = [player.number, StatTable.name_cell(player), player.position, player.overall(), player.year_text(), {"text": player.height_text(), "sort": player.height}, player.weight,
			StatTable.potential(player), player.style(), player.from_text(), int(stats.get("gp", 0))]
		for key: String in ["min", "pts", "reb", "ast", "stl", "blk"]:
			cells.append(Player.average(stats, key))
		for pair: Array in [["fgm", "fga"], ["tpm", "tpa"], ["ftm", "fta"]]:
			cells.append(Player.share(stats, pair[0], pair[1]))
		for title: String in Player.GROUPS:
			cells.append(StatTable.group(player, title))
		rows.append(StatTable.row(cells, player))
	_table_view.set_rows(rows)
	UiKit.clear(_coach)
	var coach := _team.coach
	UiKit.as_name(UiKit.label(_coach, "Coach " + coach.name, UiKit.TITLE))
	UiKit.label(_coach, "%d years old, %d-%d%s" % [coach.age, coach.wins + _team.wins, coach.losses + _team.losses, ", " + UiKit.plural(coach.titles, "title") if coach.titles > 0 else ""], UiKit.BODY, UiKit.MUTED)
	for key: String in Coach.RATINGS:
		var value: int = coach.get(key)
		var part := UiKit.row(_coach, 6)
		UiKit.label(part, Coach.RATINGS[key], UiKit.SMALL, UiKit.MUTED)
		UiKit.headline(part, str(value), UiKit.TITLE, UiKit.rating_color(value))


func _refresh_hero() -> void:
	_hero.show_teams([_team], _team)
	UiKit.clear(_hero.body)
	var row := UiKit.row(_hero.body, 20)
	var words := UiKit.column(row, 4)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var title := UiKit.big_name(words, _team.ranked_name(), func() -> void: pass, 34)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.focus_mode = Control.FOCUS_NONE
	UiKit.short_label(words, "%s   %s   %s" % [_team.name, _team.state, league.conference(_team.conference)["name"]], UiKit.BODY, Color(1, 1, 1, 0.92))
	var facts := UiKit.row(row, 26)
	facts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for fact: Array in [["Record", _team.record_text()], ["Conference", _team.conference_record()], ["Rating", "%d of %d" % [_team.power_rank if _team.games() > 0 else _team.preseason_rank, league.teams.size()]], ["Prestige", str(roundi(_team.prestige))], ["Facilities", str(_team.facilities)], ["Campus", str(_team.campus)]]:
		var value := UiKit.fact(facts, fact[0], fact[1], Color.WHITE, UiKit.HEADING)
		(value.get_parent().get_child(0) as Label).add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
	RatingDial.make(row, str(_team.overall()), _team.overall(), "Overall", 92)
