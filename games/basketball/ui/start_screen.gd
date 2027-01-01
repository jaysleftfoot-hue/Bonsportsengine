class_name StartScreen
extends Control
## The main menu with a school in the spotlight, and behind "New league" the choice of a league pack, a conference and a school.

signal league_ready(league: League)
signal continue_pressed
signal settings_pressed
signal mods_pressed

const SIDE_WIDTH := 270
const PICTURE := 170
## Seconds a school stays in the spotlight.
const SPOTLIGHT := 7.0
const TIPS: Array[String] = [
	"Before the season you can only scout. Offers, calls and visits open in week one, so know who you want by then.",
	"A small school in a state full of talent can beat a big name there. Work on your pipelines.",
	"Your assistants pick their own skills. Hire the ones who are good at what you are not.",
	"Smart players know when to help, when to pass and when to leave the shot alone. Look at the IQ first.",
	"A gem is better than his stars say. A bust is not. Only scouting tells them apart.",
	"Freshmen who never play look for another school in spring. Talk to them before the portal opens.",
	"A fast plan needs a deep bench. Count your good players before you press for forty minutes."]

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
var _card: VBoxContainer
var _hero: TeamHero
var _grid: GridContainer
var _start: Button
## Whether the new league gets sandbox mode. Before it starts this can go back and forth.
var _sandbox: CheckButton
var _error: Label
var _frame: TopFrame
var _menu: Control
var _pick: Control
var _spot: TeamHero
var _tip: Label
var _clock := 0.0


func _ready() -> void:
	var page := UiKit.framed(self, "Main menu")
	_frame = get_meta("frame")
	_menu = UiKit.column(page, 12)
	_pick = UiKit.column(page, 10)
	for part: Control in [_menu, _pick]:
		part.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_build_pick(_pick)
	_build_menu(_menu)
	_find_packs()
	_show(not rosters.is_empty())


## Shows the main menu or the choice of a school.
func _show(picking: bool) -> void:
	_menu.visible = not picking
	_pick.visible = picking
	_frame.name_page("New league" if picking else "Main menu")
	UiKit.clear(_frame.strip)
	if picking:
		KeyCap.make(_frame.strip, "ESC", "Back to the main menu", _show.bind(false))
		UiKit.headline(_frame.strip, "Back", UiKit.BODY + 1).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	else:
		_next_spotlight()
	set_process(not picking)


func _process(delta: float) -> void:
	_clock += delta
	if _clock >= SPOTLIGHT:
		_next_spotlight()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and _pick.visible:
		get_viewport().set_input_as_handled()
		_show(false)


func _build_menu(page: VBoxContainer) -> void:
	var parts := UiKit.row(page, 22)
	parts.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var stack := MenuStack.new()
	stack.custom_minimum_size.x = 330
	stack.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	stack.add_theme_constant_override("separation", 9)
	parts.add_child(stack)
	var entries: Array = [["New league", "ball", _show.bind(true)], ["Mods and rosters", "folder", func() -> void: mods_pressed.emit()], ["Settings", "settings", func() -> void: settings_pressed.emit()], ["Quit", "leave", func() -> void: get_tree().quit()]]
	if can_continue:
		entries.push_front(["Continue", "forward", func() -> void: continue_pressed.emit()])
	var actions := {}
	for entry: Array in entries:
		var bar := stack.add_bar(entry[0], entry[1])
		bar.custom_minimum_size.y = 60
		bar.add_theme_font_override("font", UiKit.title_font)
		bar.add_theme_font_size_override("font_size", 25)
		actions[entry[0]] = entry[2]
		if actions.size() == 1:
			bar.grab_focus.call_deferred()
	stack.chosen.connect(func(title: String) -> void: actions[title].call())
	var right := UiKit.column(parts, 12)
	_spot = TeamHero.make(right, 330, 0, 0)
	_spot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_spot.crest_spots = [0.62]
	_spot.crest_strength = 0.3
	_tip = UiKit.paragraph(UiKit.panel(right, "From the coach's notebook"), "", UiKit.BODY + 2, UiKit.VALUE)
	_tip.custom_minimum_size.y = 46


## Another good team, and another note of the coach.
func _next_spotlight() -> void:
	_clock = 0.0
	if _league == null:
		return
	var best := _league.teams.filter(func(team: Team) -> bool: return team.preseason_rank <= 40)
	var team: Team = best[randi() % best.size()]
	_spot.show_teams([team], team)
	UiKit.clear(_spot.body)
	var row := UiKit.row(_spot.body, 0)
	Headshot.make(row, HomeTab.star_of(team), team)
	var words := UiKit.column(UiKit.margin(row, 22, 0), 2)
	(words.get_parent() as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	UiKit.caption(words, "Preseason number %d" % team.preseason_rank, UiKit.VALUE)
	var title := UiKit.big_name(words, team.school, func() -> void: pass, 48)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.focus_mode = Control.FOCUS_NONE
	UiKit.headline(words, team.name.to_upper(), UiKit.HEADING + 4)
	UiKit.short_label(words, str(_league.conference(team.conference)["name"]), UiKit.BODY + 1, Color(1, 1, 1, 0.9))
	UiKit.short_label(words, "Coach %s" % team.coach.name, UiKit.BODY + 1, Color(1, 1, 1, 0.9))
	_tip.text = TIPS[randi() % TIPS.size()]
	if UiKit.motion:
		for part: Control in [_spot, _tip]:
			part.create_tween().tween_property(part, "modulate:a", 1.0, 0.45).from(0.0)
		words.create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC).tween_property(words, "position:x", words.position.x, 0.5).from(words.position.x + 60.0)


func _build_pick(page: VBoxContainer) -> void:
	var whole := UiKit.row(page, 14)
	whole.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var side := UiKit.column(whole, 12)
	side.custom_minimum_size.x = SIDE_WIDTH
	side.size_flags_horizontal = Control.SIZE_FILL
	_build_side(side)
	var main := UiKit.column(whole, UiKit.SPACE)
	_hero = TeamHero.make(main, 206, 0, 0)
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
	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.add_theme_constant_override("h_separation", UiKit.SPACE)
	_grid.add_theme_constant_override("v_separation", UiKit.SPACE)
	_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main.add_child(_grid)


func _build_side(side: VBoxContainer) -> void:
	var box := UiKit.panel(side, "League")
	_pack_select = UiKit.option(box, [], _load_pack)
	_pack_select.clip_text = true
	if rosters.is_empty():
		UiKit.button(box, "New players", func() -> void: _load_pack(_pack_select.selected)).tooltip_text = "Make up new players for every school"
	else:
		UiKit.paragraph(box, "With the players from your file for %s." % UiKit.plural(rosters.size(), "school"), UiKit.SMALL, UiKit.GOOD)
		_pack_select.disabled = true
	_build_sandbox(box)
	_card = UiKit.panel(side)
	(_card.get_parent() as Control).size_flags_vertical = Control.SIZE_EXPAND_FILL
	_error = UiKit.paragraph(side, "", UiKit.SMALL, UiKit.BAD)
	_start = UiKit.button(side, "START LEAGUE", _on_start)
	_start.theme_type_variation = "GoButton"
	_start.add_theme_font_override("font", UiKit.head_font)
	_start.custom_minimum_size.y = 52
	_start.add_theme_font_size_override("font_size", UiKit.TITLE + 3)


## The switch for sandbox mode, which holds for whatever league is started here.
func _build_sandbox(box: VBoxContainer) -> void:
	_sandbox = CheckButton.new()
	_sandbox.text = "%s: off" % BseSandbox.NAME
	_sandbox.toggled.connect(func(on: bool) -> void: _sandbox.text = "%s: %s" % [BseSandbox.NAME, "on" if on else "off"])
	_sandbox.tooltip_text = BseSandbox.ABOUT
	box.add_child(_sandbox)
	UiKit.paragraph(box, "Change anything in the league. It can't be turned off later.", UiKit.SMALL, UiKit.MUTED)


## The conference on show: its mark, where its schools are and what it says about itself.
func _show_card() -> void:
	UiKit.clear(_card)
	var mark := ConferenceMark.make(_card, _league, _conference, 170)
	mark.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var name := UiKit.paragraph(_card, str(_league.conference(_conference)["name"]).to_upper(), UiKit.TITLE)
	name.add_theme_font_override("font", UiKit.head_font)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_slogan = UiKit.paragraph(_card, str(_league.conference(_conference).get("slogan", "")), UiKit.BODY, UiKit.VALUE)
	_slogan.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var map := RegionMap.make(_card, Vector2(200, 100))
	for team in _league.teams_in(_conference):
		map.marked[team.state] = ConferenceMark.color_of(_league, _conference).lightened(0.12)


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
	_show_card()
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
	_league.sandbox = _sandbox.button_pressed
	league_ready.emit(_league)
