class_name StartScreen
extends Control
## A new league: choose the league pack, how hard it is, and a team.

signal league_ready(league: League)
signal back_pressed
## `pack` is the league pack chosen at that moment.
signal mods_pressed(pack: String)

const SIDE_WIDTH := 330
const ORDERS: Array[String] = ["As listed", "Strongest", "Youngest"]
## How wide the picture of the chosen team's best player always is. The writing beside it gives way, not he.
const PICTURE := 170

## A league with imported rosters that only needs a team, or null.
var ready_league: League
## The league pack to start with, or "" for the first.
var pack := ""

var _packs: Array[String] = []
var _league: League
var _team: Team
var _pack_select: OptionButton
## The team that is chosen, large, and all of them under it.
var _hero: TeamHero
var _grid: GridContainer
var _order := 0
## Holds the choice about loans, which starts with what the pack says.
var _loans: VBoxContainer
## What the user chose there, or null.
var _loan_choice: Variant
## Whether the new league gets sandbox mode.
var _sandbox := false
## Holds the choice of difficulty, which starts with what the pack says, and what the user chose there, or null.
var _level: VBoxContainer
var _level_choice: Variant
var _start: Button
var _error: Label


func _ready() -> void:
	var whole := UiKit.row(UiKit.page(self), 20)
	whole.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var side := UiKit.column(whole, 12)
	side.custom_minimum_size.x = SIDE_WIDTH
	side.size_flags_horizontal = Control.SIZE_FILL
	_build_side(side)
	var main := UiKit.column(whole, UiKit.SPACE)
	_hero = TeamHero.make(main, 236, 0, 0)
	_hero.crest_spots = [0.5]
	_hero.crest_strength = 0.2
	var bar := UiKit.row(main, 14)
	UiKit.short_label(bar, "CHOOSE THE TEAM YOU'LL MANAGE", UiKit.TITLE + 2).add_theme_font_override("font", UiKit.head_font)
	UiKit.segments(bar, ORDERS, _order, func(index: int) -> void:
		_order = index
		_list_teams())
	_grid = GridContainer.new()
	_grid.add_theme_constant_override("h_separation", UiKit.SPACE)
	_grid.add_theme_constant_override("v_separation", UiKit.SPACE)
	_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var area := UiKit.scroll(main)
	area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	area.add_child(_grid)
	if ready_league:
		_league = ready_league
		_show_level()
		_show_loans()
		_list_teams()
		var notes := RosterImport.cap_notes(_league)
		if not notes.is_empty():
			_error.add_theme_color_override("font_color", UiKit.WARNING)
			show_error(notes[0])
	else:
		_find_packs()


func _build_side(side: VBoxContainer) -> void:
	var header := UiKit.row(side)
	UiKit.icon_button(header, "back", "Main menu (Esc)", func() -> void: back_pressed.emit())
	UiKit.page_title(header, "New league")
	var box := UiKit.panel(side, "League" if ready_league == null else "Your imported rosters")
	_pack_select = UiKit.option(box, [], _load_pack)
	_pack_select.clip_text = true
	_pack_select.visible = ready_league == null
	_level = UiKit.column(box, 4)
	_loans = UiKit.column(box, 4)
	_add_sandbox(UiKit.column(box, 4))
	# A little in from the sides, so that its slanted ends stay inside the panel.
	_start = UiKit.main_button(UiKit.margin(box, 5, 0), "START LEAGUE", _on_start)
	_start.add_theme_font_override("font", UiKit.head_font)
	_start.custom_minimum_size.y = 44
	_start.add_theme_font_size_override("font_size", UiKit.TITLE)
	if ready_league:
		UiKit.button(box, "Cancel", func() -> void:
			ready_league = null
			UiKit.clear(self)
			_ready())
	else:
		UiKit.button(box, "New players", func() -> void: _load_pack(_pack_select.selected)).tooltip_text = "Make up new players for teams without a roster of their own"
	_error = UiKit.paragraph(side, "", UiKit.SMALL, UiKit.BAD)
	if not UiKit.palette.problems.is_empty():
		UiKit.paragraph(side, UiKit.palette.problems[0], UiKit.SMALL, UiKit.WARNING)
	UiKit.spacer(side)
	if ready_league:
		return
	var mods := UiKit.button(side, "Mods and rosters", func() -> void: mods_pressed.emit(_packs[_pack_select.selected] if not _packs.is_empty() else ""))
	mods.icon = Icons.of("folder", 18)
	mods.alignment = HORIZONTAL_ALIGNMENT_LEFT


func _find_packs() -> void:
	LeagueLoader.prepare_mods_folder()
	_packs = LeagueLoader.find_packs()
	for path in _packs:
		_pack_select.add_item(LeagueLoader.title_of(path))
	if _packs.is_empty():
		show_error("No league packs found.")
		_start.disabled = true
	else:
		var first := maxi(_packs.find(pack), 0)
		_pack_select.select(first)
		_load_pack(first)


func show_error(text: String) -> void:
	_error.text = text


func _load_pack(index: int) -> void:
	var loader := LeagueLoader.new()
	_league = loader.load_pack(_packs[index], randi())
	show_error(loader.error)
	_start.disabled = _league == null
	_show_level()
	_show_loans()
	if _league:
		_list_teams()
	else:
		UiKit.clear(_grid)
		UiKit.clear(_hero.body)
		_hero.show_teams([], null)
		_team = null


## How hard the GM's job is. It can be changed later in Settings.
func _show_level() -> void:
	UiKit.clear(_level)
	if _league == null:
		return
	if _level_choice != null:
		Difficulty.set_level(_league, _level_choice)
	UiKit.label(_level, "Difficulty", UiKit.SMALL, UiKit.MUTED)
	var words := Label.new()
	var row := OptionRow.choice(_level, "", Difficulty.LEVELS, Difficulty.level(_league), func(index: int) -> void:
		_level_choice = index
		Difficulty.set_level(_league, index)
		words.text = Difficulty.explain(_league))
	row.fill()
	row.accessibility_name = "Difficulty"
	_level.add_child(words)
	words.text = Difficulty.explain(_league)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_theme_font_size_override("font_size", UiKit.SMALL)
	words.add_theme_color_override("font_color", UiKit.MUTED)


func _show_loans() -> void:
	UiKit.clear(_loans)
	if _league == null or _league.world == null:
		return
	if _loan_choice != null:
		LoanMarket.set_on(_league, _loan_choice)
	UiKit.label(_loans, LoanSetting.TITLE, UiKit.SMALL, UiKit.MUTED)
	LoanSetting.add(_loans, _league, func(every_team: bool) -> void: _loan_choice = every_team)


func _add_sandbox(box: VBoxContainer) -> void:
	OptionRow.toggle(box, BseSandbox.NAME, _sandbox, func(on: bool) -> void: _sandbox = on).narrow(130)
	UiKit.paragraph(box, "%s %s" % [BseSandbox.ABOUT, BseSandbox.WARNING], UiKit.SMALL, UiKit.MUTED)


func _list_teams() -> void:
	var teams := _league.teams.duplicate()
	if _order == 1:
		teams.sort_custom(func(a: Team, b: Team) -> bool: return a.overall() > b.overall())
	elif _order == 2:
		teams.sort_custom(func(a: Team, b: Team) -> bool: return _age(a) < _age(b))
	UiKit.clear(_grid)
	_grid.columns = 4 if teams.size() <= 20 else 5
	for team: Team in teams:
		TeamTile.make(_grid, team, _choose.bind(team))
	_choose(_team if _team in teams else teams[0])


static func _age(team: Team) -> float:
	var total := 0.0
	for player in team.roster:
		total += player.age
	return total / maxi(team.roster.size(), 1)


## Shows the team that was clicked, with its best players.
func _choose(team: Team) -> void:
	_team = team
	for tile: TeamTile in _grid.get_children():
		tile.is_chosen = tile.team == team
	_hero.show_teams([team], team)
	UiKit.clear(_hero.body)
	var players := team.roster.duplicate()
	players.sort_custom(func(a: Player, b: Player) -> bool: return a.overall() > b.overall())
	var row := UiKit.row(_hero.body, 12)
	if not players.is_empty():
		# His head and shoulders in a frame, as on Home.
		var picture := Headshot.make(row, players[0], team)
		picture.custom_minimum_size.x = PICTURE
		picture.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var words := UiKit.column(row, 0)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	UiKit.as_name(UiKit.short_label(words, team.city, UiKit.HEADING, Color(1, 1, 1, 0.92)), UiKit.HEADING)
	var title := UiKit.big_name(words, team.name, func() -> void: pass, 58)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.focus_mode = Control.FOCUS_NONE
	var facts := UiKit.row(words, 10)
	var shown: Array[Array] = [["Plan", team.direction.capitalize()], ["Avg age", "%.1f" % _age(team)], ["Prospects", Owner.ordinal(TeamLevels.prospect_place(_league, team))]]
	if team.level != "":
		shown.push_front(["Level", TeamLevels.TITLES[team.level]])
	for fact in shown:
		var value := UiKit.fact(facts, fact[0], fact[1], Color.WHITE, UiKit.HEADING - 3)
		(value.get_parent().get_child(0) as Label).add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
	if team.level != "":
		UiKit.as_detail(UiKit.paragraph(words, TeamLevels.ABOUT[team.level], UiKit.SMALL, Color(1, 1, 1, 0.92)))
	if team.coach:
		UiKit.as_detail(UiKit.paragraph(words, "Coach: " + team.coach.about(), UiKit.SMALL, Color(1, 1, 1, 0.92)))
	RatingDial.make(row, str(team.overall()), team.overall(), "Overall", 96)
	var plate := PanelContainer.new()
	plate.add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.NIGHT, 0.75) if UiKit.is_light else Color(UiKit.BACKGROUND, 0.6), 13, 10, 0))
	plate.custom_minimum_size.x = 216
	row.add_child(plate)
	var best := UiKit.column(plate, 2)
	best.alignment = BoxContainer.ALIGNMENT_CENTER
	UiKit.caption(best, "Best players", Color(1, 1, 1, 0.85))
	for player: Player in players.slice(0, 5):
		var line := UiKit.row(best, 6)
		UiKit.headline(line, str(player.overall()), UiKit.TITLE + 1, UiKit.on_night(UiKit.rating_color(player.overall()))).custom_minimum_size.x = 24
		var name := UiKit.short_label(line, player.full_name(), UiKit.BODY, Color.WHITE if UiKit.is_light else UiKit.TEXT)
		UiKit.as_name(name, UiKit.BODY + 2)
		UiKit.shorten_label(name, "%s. %s" % [player.first_name.left(1), player.last_name], player.full_name().to_upper())
		UiKit.as_detail(UiKit.label(line, "%s, %d" % [Positions.natural(player), player.age], UiKit.SMALL, UiKit.on_night(UiKit.MUTED)))

func _on_start() -> void:
	if _league == null or _team == null:
		return
	Owner.hire(_league, _team)
	_league.sandbox = _sandbox
	league_ready.emit(_league)


## Before anything else sees the key, or the small text beside the pointer would swallow it. An open list or question is a
## window of its own and still gets it first.
func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		back_pressed.emit()
