class_name BracketTab
extends HubTab
## The bracket of the national playoffs, a region at a time or the last four, and the conference tournaments.

const LINE := 25.0
const GAP := 34.0

var _bar: HBoxContainer
var _hero: TeamHero
var _note: Label
var _area: ScrollContainer
var _drawing: Control
var _wide := 232.0
## 0 to 3 for a region, 4 for the end, 5 for the games for the last places, 6 for a conference.
var _part := -1
var _conference := ""


func _ready() -> void:
	_bar = _head("Bracket")
	_hero = TeamHero.make(self, 138, 0, 0)
	_hero.crest_spots = [0.66]
	_hero.crest_strength = 0.24
	_note = UiKit.paragraph(self, "", UiKit.BODY, UiKit.MUTED)
	_area = ScrollContainer.new()
	_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(_area)
	_drawing = Control.new()
	_drawing.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_drawing.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_area.add_child(_drawing)


func refresh() -> void:
	while _bar.get_child_count() > 1:
		var old := _bar.get_child(-1)
		_bar.remove_child(old)
		old.queue_free()
	UiKit.clear(_drawing)
	_drawing.custom_minimum_size = Vector2.ZERO
	_hero.visible = false
	var national := league.national
	if _conference == "":
		_conference = league.user_team.conference
	if _part < 0 or (national == null and _part != 6) or (national and _part == 6 and league.phase == League.PLAYOFFS and not has_meta("wants_conference")):
		_part = 6 if national == null else _user_part()
	if national:
		var names: Array = national.regions + [national.round_names[5], national.round_names[0], "Conferences"]
		UiKit.segments(_bar, names, _part, func(index: int) -> void:
			_part = index
			set_meta("wants_conference", index == 6)
			refresh())
	if _part == 6:
		UiKit.spacer(_bar).size_flags_vertical = Control.SIZE_FILL
		_conference_choice(_bar, _conference, func(id: String) -> void:
			_conference = id
			refresh())
	_note.visible = true
	if _part == 6:
		_show_conference()
	else:
		_note.text = "%s   %s" % [national.title, league.tournament_name.get("slogan", "")]
		if national.champion != "":
			_build_champion(national)
		if _part < 4:
			_draw_rounds(national, [0, 1, 2, 3], [_part * 8, _part * 4, _part * 2, _part])
		elif _part == 4:
			_draw_rounds(national, [4, 5], [0, 0])
		else:
			_draw_extra(national)


func _user_part() -> int:
	if league.national.champion != "" or league.national.rounds[4][0]["a"] != "":
		return 4
	for i in (league.national.rounds[0] as Array).size():
		var entry: Dictionary = league.national.rounds[0][i]
		if league.user_team.id in [entry["a"], entry["b"]]:
			return i / 8
	return 0


func _show_conference() -> void:
	var bracket: Bracket = league.conference_brackets.get(_conference)
	if bracket == null:
		_note.text = "The conference tournaments start on %s. The best ten teams play: the winner goes to %s, whatever its record. After that, %d more teams are invited." % [UiKit.date(league, League.CONFERENCE_WEEK_START), league.playoffs_nickname(), League.PLACES_IN_FIELD - league.conferences.size()]
		bracket = Bracket.conference(str(league.conference(_conference)["name"]), league.table(_conference), League.CONFERENCE_WEEK_START)
	else:
		_note.text = "%s tournament. The winner goes to %s." % [league.conference(_conference)["name"], league.playoffs_nickname()]
	_draw_rounds(bracket, [-1, 0, 1, 2], [0, 0, 0, 0])


func _build_champion(national: Bracket) -> void:
	var team := league.team_by_id(national.champion)
	_hero.visible = true
	UiKit.clear(_hero.body)
	_hero.show_teams([team], team)
	var row := UiKit.row(_hero.body, 16)
	UiKit.picture(UiKit.margin(row, 22, 0), UiKit.team_picture(team, 100), 100)
	var words := UiKit.column(row, 0)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	UiKit.caption(words, "%s national champions" % league.season_text(), Color(1, 1, 1, 0.9))
	UiKit.big_name(words, team.full_name(), func() -> void: team_opened.emit(team), 44)
	UiKit.label(words, "They climb %s." % league.tournament_name["trophy"], UiKit.BODY + 1, Color.WHITE)
	Headshot.make(row, HomeTab.star_of(team), team)


## Columns of games with lines between them. `rounds` holds the places in bracket.rounds (-1 for the extra games), `from` the first game of each.
func _draw_rounds(bracket: Bracket, rounds: Array, from: Array) -> void:
	var is_conference: bool = rounds[0] == -1
	var most := 8 if rounds[0] == 0 else (4 if is_conference else 2)
	var tall := LINE * 2 + (12.0 if most == 8 else 26.0)
	var gap := GAP
	_wide = clampf(((_area.size.x if _area.size.x > 400.0 else size.x) - 16.0) / 4.0 - gap, 214.0, 340.0)
	_drawing.custom_minimum_size = Vector2(rounds.size() * (_wide + gap), most * tall + 34)
	var spots := {}
	var lines := PackedVector2Array()
	for i in rounds.size():
		var games: Array = bracket.extra if rounds[i] == -1 else bracket.rounds[rounds[i]]
		var x := i * (_wide + gap)
		var stage: int = rounds[i] + 1
		var head := UiKit.short_label(_drawing, str(bracket.round_names[stage]).to_upper(), UiKit.TITLE)
		head.add_theme_font_override("font", UiKit.head_font)
		head.position = Vector2(x, 0)
		head.size = Vector2(_wide, 26)
		var count := 2 if rounds[i] == -1 else (most >> (i - 1 if is_conference else i))
		for j in count:
			var entry: Dictionary = games[from[i] + j]
			var y := 34.0 + (j + 0.5) * most * tall / count - LINE - 2
			if rounds[i] == -1:
				# Next to the first and the last quarterfinal, whose teams come from here.
				y = 34.0 + (0.5 if j == 0 else 3.5) * tall - LINE - 2
			elif i > 0 and spots.has([i - 1, j * 2 + 1]) and not (is_conference and i == 1):
				y = (float(spots[[i - 1, j * 2]]) + float(spots[[i - 1, j * 2 + 1]])) / 2.0
			spots[[i, j]] = y
			_game(entry, Vector2(x, y))
			var before: Array = [j * 2, j * 2 + 1]
			if is_conference and i == 1:
				before = [0] if j == 0 else ([1] if j == 3 else [])
			for k: int in before:
				if spots.has([i - 1, k]):
					var start := Vector2(x - gap, float(spots[[i - 1, k]]) + LINE)
					var end := Vector2(x, y + LINE)
					var middle := x - gap / 2
					lines.append_array([start, Vector2(middle, start.y), Vector2(middle, start.y), Vector2(middle, end.y), Vector2(middle, end.y), end])
	var drawn := Control.new()
	drawn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drawn.set_anchors_preset(Control.PRESET_FULL_RECT)
	drawn.draw.connect(func() -> void:
		if not lines.is_empty():
			drawn.draw_multiline(lines, Color(UiKit.MUTED, 0.6), 1.5))
	_drawing.add_child(drawn)
	_drawing.move_child(drawn, 0)


func _draw_extra(bracket: Bracket) -> void:
	_note.text = "Eight teams play for the last four places in the round of 64."
	_wide = 300.0
	for i in bracket.extra.size():
		_game(bracket.extra[i], Vector2(i % 2 * (_wide + 60), 20 + i / 2 * (LINE * 2 + 40)))


func _game(entry: Dictionary, at: Vector2) -> void:
	var fixture := league.fixture_by_id(int(entry["fixture"])) if int(entry["fixture"]) > 0 else null
	var box := Panel.new()
	box.position = at
	box.size = Vector2(_wide, LINE * 2)
	var frame := UiKit.box(Color(UiKit.PANEL, 0.94), 0, 0, 3)
	if league.user_team.id in [entry["a"], entry["b"]] or (fixture and fixture.event != ""):
		frame.border_color = UiKit.TEAM_MARK
		frame.set_border_width_all(2)
	box.add_theme_stylebox_override("panel", frame)
	if fixture and fixture.event != "":
		box.tooltip_text = fixture.event
	_drawing.add_child(box)
	for side in 2:
		var key: String = ["a", "b"][side]
		var row := UiKit.row(box, 6)
		row.position = Vector2(6, side * LINE)
		row.size = Vector2(_wide - 12, LINE)
		if entry[key] == "":
			UiKit.label(row, "Winner of the first round" if entry.has(key + "_from") else "", UiKit.SMALL, UiKit.MUTED)
			continue
		var team := league.team_by_id(entry[key])
		var lost: bool = entry["winner"] != "" and entry["winner"] != team.id
		UiKit.label(row, str(entry["seed_" + key]), UiKit.TINY, UiKit.MUTED).custom_minimum_size.x = 16
		UiKit.picture(row, UiKit.team_picture(team), 18)
		var name := UiKit.link(row, team.school, func() -> void: team_opened.emit(team), UiKit.BODY)
		name.clip_text = true
		name.alignment = HORIZONTAL_ALIGNMENT_LEFT
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if lost:
			name.add_theme_color_override("font_color", UiKit.MUTED)
		if fixture and fixture.result:
			var points := UiKit.link(row, str(fixture.result.score[0 if fixture.home == team else 1]), func() -> void: game_opened.emit(fixture), UiKit.TITLE)
			points.size_flags_horizontal = Control.SIZE_SHRINK_END
			points.add_theme_color_override("font_color", UiKit.MUTED if lost else UiKit.TEXT)
		elif fixture and side == 0:
			UiKit.label(row, UiKit.date(league, fixture.day).get_slice(", ", 1), UiKit.TINY, UiKit.MUTED)
