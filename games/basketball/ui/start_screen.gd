class_name StartScreen
extends Control
## Choose a league pack, a conference and a school, or continue a save.

signal league_ready(league: League)
signal continue_pressed
signal settings_pressed
signal mods_pressed

const SIDE_WIDTH := 330
const PICTURE := 170

var can_continue := false

## Rosters from a file for the new league: team id -> { players, reserves }.
var rosters := {}

var _packs: Array[String] = []
var _league: League
var _team: Team
var _conference := ""
var _pack_select: OptionButton
var _conference_select: OptionButton
var _slogan: Label
var _hero: TeamHero
var _grid: GridContainer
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
	UiKit.short_label(bar, "CHOOSE YOUR SCHOOL", UiKit.TITLE + 2).add_theme_font_override("font", UiKit.head_font)
	_conference_select = UiKit.option(bar, [], func(index: int) -> void:
		_conference = _conference_select.get_item_metadata(index)
		_team = null
		_list_teams())
	_conference_select.custom_minimum_size.x = 290
	_conference_select.clip_text = true
	UiKit.button(bar, "Surprise me", _surprise).tooltip_text = "A random school anywhere in the country"
	_slogan = UiKit.short_label(main, "", UiKit.BODY, UiKit.MUTED)
	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.add_theme_constant_override("h_separation", UiKit.SPACE)
	_grid.add_theme_constant_override("v_separation", UiKit.SPACE)
	_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main.add_child(_grid)
	_find_packs()


func _build_side(side: VBoxContainer) -> void:
	var title := UiKit.column(side, -12)
	for line: Array in [["BonSports", 52, UiKit.TEXT], ["College Basketball", 31, UiKit.ACCENT], ["General manager", 24, UiKit.MUTED]]:
		var words := UiKit.headline(title, str(line[0]).to_upper(), line[1], line[2])
		words.add_theme_font_override("font", UiKit.title_font)
	UiKit.row(side, 0)
	if can_continue:
		var resume := UiKit.button(side, "CONTINUE SAVED LEAGUE", func() -> void: continue_pressed.emit())
		resume.theme_type_variation = "GoButton"
		resume.add_theme_font_override("font", UiKit.head_font)
		resume.add_theme_font_size_override("font_size", UiKit.TITLE + 3)
		resume.custom_minimum_size.y = 52
		resume.grab_focus.call_deferred()
	var box := UiKit.panel(side, "New league")
	_pack_select = UiKit.option(box, [], _load_pack)
	_pack_select.clip_text = true
	_start = UiKit.main_button(UiKit.margin(box, 5, 0), "START LEAGUE", _on_start)
	_start.add_theme_font_override("font", UiKit.head_font)
	_start.custom_minimum_size.y = 44
	_start.add_theme_font_size_override("font_size", UiKit.TITLE)
	if rosters.is_empty():
		UiKit.button(box, "New players", func() -> void: _load_pack(_pack_select.selected)).tooltip_text = "Make up new players for every school"
	else:
		UiKit.paragraph(box, "With the players from your file for %s." % UiKit.plural(rosters.size(), "school"), UiKit.SMALL, UiKit.GOOD)
		_pack_select.disabled = true
	_error = UiKit.paragraph(side, "", UiKit.SMALL, UiKit.BAD)
	UiKit.spacer(side)
	for tool: Array in [["folder", "Mods and rosters", func() -> void: mods_pressed.emit()], ["settings", "Settings", func() -> void: settings_pressed.emit()]]:
		var button := UiKit.button(side, tool[1], tool[2])
		button.icon = Icons.of(tool[0], 18)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT


func _find_packs() -> void:
	_packs = LeagueLoader.packs()
	for pack in _packs:
		var title := str(LeagueLoader.new().read(pack, "league.json").get("name", pack.get_file()))
		_pack_select.add_item(BseMods.title(pack, title))
	var first := maxi(_packs.find(LeagueLoader.in_use), 0)
	_pack_select.select(first)
	_load_pack(first)


func show_error(text: String) -> void:
	_error.text = text


func _load_pack(index: int) -> void:
	var loader := LeagueLoader.new()
	_league = loader.load_league(_packs[index], -1, rosters)
	show_error(loader.error)
	_start.disabled = _league == null
	_conference_select.clear()
	UiKit.clear(_grid)
	if _league == null:
		return
	if _league.conference(_conference).is_empty():
		_conference = _league.conferences[0]["id"]
	_show_conferences()
	_list_teams()


func _show_conferences() -> void:
	_conference_select.clear()
	for entry in _league.conferences:
		_conference_select.add_item(entry["name"])
		_conference_select.set_item_metadata(-1, entry["id"])
		if entry["id"] == _conference:
			_conference_select.select(_conference_select.item_count - 1)


func _list_teams() -> void:
	var teams := _league.teams_in(_conference)
	teams.sort_custom(func(a: Team, b: Team) -> bool: return a.overall() > b.overall())
	_slogan.text = str(_league.conference(_conference).get("slogan", ""))
	UiKit.clear(_grid)
	_grid.remove_meta("name_sizes")
	for team in teams:
		TeamTile.make(_grid, team, _choose.bind(team))
	_choose(_team if _team in teams else teams[0])


func _surprise() -> void:
	_team = _league.teams[randi() % _league.teams.size()]
	_conference = _team.conference
	_show_conferences()
	_list_teams()


## Shows the school that was clicked, with its best players.
func _choose(team: Team) -> void:
	_team = team
	for tile in _grid.get_children():
		if tile is TeamTile:
			tile.is_chosen = tile.team == team
	_hero.show_teams([team], team)
	UiKit.clear(_hero.body)
	var players := team.roster.duplicate()
	players.sort_custom(func(a: Player, b: Player) -> bool: return a.overall() > b.overall())
	var row := UiKit.row(_hero.body, 12)
	var picture := Headshot.make(row, players[0], team)
	picture.custom_minimum_size.x = PICTURE
	picture.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var words := UiKit.column(row, 0)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var title := UiKit.big_name(words, team.school, func() -> void: pass, 46)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.focus_mode = Control.FOCUS_NONE
	UiKit.as_name(UiKit.short_label(words, team.name, UiKit.HEADING, Color(1, 1, 1, 0.92)), UiKit.HEADING)
	var facts := UiKit.row(words, 14)
	for fact: Array in [["Preseason rank", "%d of %d" % [team.preseason_rank, _league.teams.size()]], ["Prestige", str(roundi(team.prestige))], ["Facilities", str(team.facilities)]]:
		var value := UiKit.fact(facts, fact[0], fact[1], Color.WHITE, UiKit.HEADING - 3)
		(value.get_parent().get_child(0) as Label).add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
	UiKit.as_detail(UiKit.short_label(words, "Coach %s   %s" % [team.coach.name, _league.conference(team.conference)["name"]], UiKit.SMALL, Color(1, 1, 1, 0.92)))
	RatingDial.make(row, str(team.overall()), team.overall(), "Overall", 96)
	var plate := PanelContainer.new()
	plate.add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.BACKGROUND, 0.6), 13, 10, 0))
	plate.custom_minimum_size.x = 226
	row.add_child(plate)
	var best := UiKit.column(plate, 2)
	best.alignment = BoxContainer.ALIGNMENT_CENTER
	UiKit.caption(best, "Best players", Color(1, 1, 1, 0.85))
	for player: Player in players.slice(0, 5):
		var line := UiKit.row(best, 6)
		UiKit.headline(line, str(player.overall()), UiKit.TITLE + 1, UiKit.rating_color(player.overall())).custom_minimum_size.x = 24
		var name := UiKit.short_label(line, player.full_name(), UiKit.BODY)
		UiKit.as_name(name, UiKit.BODY + 2)
		UiKit.shorten_label(name, player.short_name(), player.full_name().to_upper())
		UiKit.as_detail(UiKit.label(line, "%s, %s" % [player.position, player.year_text()], UiKit.SMALL, UiKit.MUTED))


func _on_start() -> void:
	if _league == null or _team == null:
		return
	_league.take_over(_team)
	league_ready.emit(_league)
