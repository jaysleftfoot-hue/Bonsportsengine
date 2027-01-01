class_name PlayerPage
extends HubTab
## Everything about one player: his ratings in their groups, his numbers, and who he is. Recruits only show grades.

var _player: Player
var _hero: TeamHero
var _ratings: GridContainer
var _side: VBoxContainer


func _ready() -> void:
	_hero = TeamHero.make(self, 176, 0, 0)
	_hero.crest_spots = [0.7]
	_hero.crest_strength = 0.18
	var parts := UiKit.row(self, UiKit.SPACE)
	parts.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left := UiKit.scroll(parts)
	(left.get_parent() as Control).size_flags_stretch_ratio = 1.9
	_ratings = GridContainer.new()
	_ratings.columns = 4
	_ratings.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ratings.add_theme_constant_override("h_separation", UiKit.SPACE)
	_ratings.add_theme_constant_override("v_separation", UiKit.SPACE)
	left.add_child(_ratings)
	_side = UiKit.scroll(parts)


func open(about: Variant) -> void:
	_player = about
	heading = "Recruit card" if ProspectGrade.hides(_player) else "Player card"


func mood() -> Color:
	return mood_of(_uniform_of(_player)) if _player else Backdrop.NIGHT


func refresh() -> void:
	if _player == null:
		return
	var team := _uniform_of(_player)
	var one := league.recruit(_player.id)
	# Nobody has numbers for a recruit, only a few things his staff looks at.
	var hidden := ProspectGrade.hides(_player)
	_build_hero(team, one)
	UiKit.clear(_ratings)
	if hidden:
		_build_prospect()
		UiKit.clear(_side)
		_build_who(one)
		return
	_ratings.columns = 4
	# Mental first: it counts most. Then the columns fill from left to right.
	var columns: Array[VBoxContainer] = []
	for i in 4:
		var column := UiKit.column(_ratings, UiKit.SPACE)
		column.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		columns.append(column)
	var spots := {"Mental": 0, "Defense": 0, "Finishing": 1, "Rebounding": 1, "Shooting": 2, "Playmaking": 2, "Physicals": 3}
	for title: String in Player.GROUPS:
		var box := UiKit.panel(columns[spots[title]])
		var head := UiKit.panel_title(box, title)
		var whole: Variant = StatTable.group(_player, title)
		var level: int = whole["sort"] if whole is Dictionary else whole
		UiKit.headline(head, str(whole["text"]) if whole is Dictionary else str(whole), UiKit.HEADING, UiKit.rating_color(level))
		for key: String in Player.GROUPS[title]:
			var value := _player.rating(key)
			var line := UiKit.row(box, 6)
			UiKit.short_label(line, Player.TITLES[key], UiKit.SMALL).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			UiKit.headline(line, str(value), UiKit.TITLE, UiKit.rating_color(value))
			Meter.make(box, value, 99, UiKit.rating_color(value), 10)
	UiKit.clear(_side)
	_build_stats()
	_build_who(one)


## A recruit: the ten ratings his scouting report is about, as far as they are known.
func _build_prospect() -> void:
	_ratings.columns = 1
	var box := UiKit.panel(_ratings, "Scouting report")
	(box.get_parent() as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 34)
	grid.add_theme_constant_override("v_separation", 10)
	box.add_child(grid)
	for key: String in ProspectGrade.report(_player.position):
		var level := ProspectGrade.level(_player, key)
		var known := ProspectGrade.knows(_player, key)
		var line := UiKit.row(grid, 12)
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var words := UiKit.column(line, 1)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiKit.headline(words, Player.TITLES[key], UiKit.TITLE)
		Meter.make(words, level, 99, UiKit.VALUE, 10)
		var letter := UiKit.headline(line, ProspectGrade.of(_player, key), 32, UiKit.VALUE if known else UiKit.MUTED)
		letter.custom_minimum_size.x = 54
		letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _build_hero(team: Team, one: Recruit) -> void:
	UiKit.clear(_hero.body)
	var colors := team if team else league.user_team
	_hero.show_teams([colors], colors)
	var row := UiKit.row(_hero.body, 18)
	Headshot.make(row, _player, team)
	var words := UiKit.column(row, 2)
	words.size_flags_stretch_ratio = 2.4
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var title := UiKit.big_name(words, _player.full_name(), func() -> void: pass, 44)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.focus_mode = Control.FOCUS_NONE
	UiKit.short_label(words, "%s   %s   %s" % [Player.POSITION_NAMES[_player.position], _player.year_name(), _player.style()], UiKit.TITLE, Color.WHITE)
	UiKit.short_label(words, "%s, %d lb, wingspan %d'%d\"   from %s" % [_player.height_text(), _player.weight, _player.wingspan / 12, _player.wingspan % 12, _player.from_text()], UiKit.BODY, Color(1, 1, 1, 0.9))
	var buttons := UiKit.row(words, 8)
	if league.team_of(_player):
		UiKit.button(buttons, team.school, func() -> void: team_opened.emit(team)).icon = UiKit.team_picture(team, 18)
	UiKit.button(buttons, "See him in 3D", func() -> void: office.go_to("Uniforms", _player))
	if one:
		UiKit.button(buttons, "Open in Recruiting", func() -> void: office.go_to("Recruiting", one))
	if _player in league.unhappy() and league.phase == League.LEAVING:
		UiKit.button(buttons, "Talk to him about staying", func() -> void: tab_wanted.emit("Portal"))
	if ProspectGrade.hides(_player):
		var facts := UiKit.column(row, 6)
		facts.alignment = BoxContainer.ALIGNMENT_CENTER
		facts.size_flags_horizontal = Control.SIZE_SHRINK_END
		UiKit.headline(facts, "★".repeat(_player.stars), UiKit.HEADING, UiKit.WARNING)
		UiKit.fact(facts, "Development", _player.tier_hint(), Color.WHITE, UiKit.TITLE + 2)
		UiKit.fact(facts, "Scouted", "%d%%" % roundi(_player.scouted * 100.0), Color.WHITE, UiKit.TITLE + 2)
	else:
		RatingDial.overall(row, _player, 112)
		RatingDial.make(row, _player.potential_text(), _player.potential_level(), "Potential", 112).tooltip_text = PotentialGrade.explain(_player)
	UiKit.margin(row, 4, 0)


func _build_stats() -> void:
	var box := UiKit.panel(_side, "Numbers")
	if _player.stats.get("gp", 0) == 0 and _player.career.is_empty():
		UiKit.paragraph(box, "He has not played a college game yet.", UiKit.BODY, UiKit.MUTED)
		return
	var table := _table(box, [
		StatTable.col("Season", 78, {"left": true, "fixed": true}), StatTable.col("Team", 46, {"left": true, "fixed": true}), StatTable.col("GP", 30, {"fixed": true, "always": true}), StatTable.col("MIN", 38, {"kind": "one", "fixed": true, "always": true}),
		StatTable.col("PTS", 40, {"kind": "one", "fixed": true, "always": true}), StatTable.col("REB", 38, {"kind": "one", "fixed": true, "always": true}), StatTable.col("AST", 38, {"kind": "one", "fixed": true, "always": true}), StatTable.col("FG%", 44, {"kind": "share", "fixed": true, "always": true}), StatTable.col("3P%", 44, {"kind": "share", "fixed": true, "always": true})])
	table.fits_rows = true
	table.portraits = false
	var rows: Array[StatTable.Row] = []
	var now := league.team_of(_player)
	if now and _player.stats.get("gp", 0) > 0:
		rows.append(_season_row(league.season_text(), now.id, _player.stats))
	for i in range(_player.career.size() - 1, -1, -1):
		var season: Dictionary = _player.career[i]
		var stats: Dictionary = season["stats"]
		rows.append(StatTable.row([league.season_text(int(season["year"])), season["team_id"], {"text": "redshirt", "color": UiKit.MUTED}]) if season.get("redshirt", false) else _season_row(league.season_text(int(season["year"])), season["team_id"], stats))
	table.set_rows(rows)
	var s := _recent_stats(_player)
	if s.get("gp", 0) > 0:
		var more := UiKit.row(box, 20)
		for fact: Array in [["Steals", "%.1f" % Player.average(s, "stl")], ["Blocks", "%.1f" % Player.average(s, "blk")], ["Turnovers", "%.1f" % Player.average(s, "tov")], ["Fouls", "%.1f" % Player.average(s, "pf")], ["FT%", _share_text(Player.share(s, "ftm", "fta"))]]:
			UiKit.fact(more, fact[0], fact[1], UiKit.TEXT, UiKit.TITLE + 2)


func _season_row(season: String, team_id: String, stats: Dictionary) -> StatTable.Row:
	return StatTable.row([season, team_id, int(stats.get("gp", 0)), Player.average(stats, "min"), Player.average(stats, "pts"), Player.average(stats, "reb"), Player.average(stats, "ast"), Player.share(stats, "fgm", "fga"), Player.share(stats, "tpm", "tpa")])


static func _share_text(value: float) -> String:
	return "-" if value < 0.0 else ("%.3f" % value).trim_prefix("0")


func _build_who(one: Recruit) -> void:
	var box := UiKit.panel(_side, "Who he is")
	if ProspectGrade.hides(_player) and _player.scouted < 0.35:
		UiKit.paragraph(box, "Your staff barely knows him. Scout him to find out more.", UiKit.BODY, UiKit.MUTED)
	else:
		var about := Personality.describe(league, _player)
		UiKit.as_name(UiKit.label(box, about[0], UiKit.TITLE))
		UiKit.paragraph(box, about[1], UiKit.BODY)
	if not ProspectGrade.hides(_player):
		UiKit.paragraph(box, "Development: %s.%s" % [_player.tier_text(), " Sponsors pay him $%d K a year." % _player.pay if _player.pay > 0 else ""], UiKit.BODY)
	if _player.freak != "":
		UiKit.paragraph(box, "Freak athlete, %s: %s" % [Freaks.title(_player).to_lower(), Freaks.about(_player)], UiKit.BODY, UiKit.WARNING)
	UiKit.paragraph(box, "%s: %s" % [_player.style(), Styles.about(_player.style())], UiKit.BODY, UiKit.MUTED)
	if one and one.committed != "":
		UiKit.paragraph(box, "Going to %s." % league.team_by_id(one.committed).full_name(), UiKit.BODY, UiKit.GOOD)
	if _player.transferred:
		UiKit.paragraph(box, "Came here as a transfer.", UiKit.SMALL, UiKit.MUTED)
	if not _player.is_healthy():
		UiKit.paragraph(box, "%s, out for %s." % [_player.injury, UiKit.plural(_player.injury_days, "day")], UiKit.BODY, UiKit.BAD)
	if not _player.awards.is_empty():
		var won := UiKit.panel(_side, "Awards")
		for award: String in _player.awards:
			UiKit.label(won, award, UiKit.BODY, UiKit.WARNING)
