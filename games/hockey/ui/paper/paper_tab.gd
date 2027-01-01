class_name PaperTab
extends HubTab
## The newspaper: the latest edition, and the ones before it from the list at the top, the big board and the mock draft.
## open() takes a game to show its paper, an edition, "board" or "mock", or nothing for the newest one.

const VIEWS: Array[String] = ["News", "Big board", "Mock draft"]

## A game whose paper should open as soon as the office is back, such as one that was just watched.
static var waiting: Fixture

## Which of VIEWS is open, and their buttons.
var _view := 0
var _views: HBoxContainer
## What only belongs to the news.
var _news_only: Array[Control] = []
var _choice: OptionButton
var _area: ScrollContainer
var _holder: CenterContainer
var _status: Label
var _report: Button
var _shown := {}
var _built_for := ""
var _wanted := {}
## How long the last page took to build, in milliseconds. For measuring.
var build_msec := 0.0


func _ready() -> void:
	var bar := _head("Newspaper")
	_views = UiKit.segments(bar, VIEWS, 0, func(index: int) -> void:
		_view = index
		_built_for = ""
		refresh())
	_choice = UiKit.option(bar, [], func(index: int) -> void: _show(_choice.get_item_metadata(index)))
	_choice.custom_minimum_size.x = 380
	_choice.clip_text = true
	_choice.fit_to_longest_item = false
	_choice.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_news_only.assign([_choice, UiKit.icon_button(bar, "back", "Older edition", _step.bind(1)), UiKit.icon_button(bar, "forward", "Newer edition", _step.bind(-1))])
	for button in _news_only:
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_report = UiKit.button(bar, "Game report", func() -> void:
		var fixture := _fixture_of(_shown)
		if fixture:
			game_opened.emit(fixture))
	_report.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_status = UiKit.short_label(bar, "", UiKit.SMALL, UiKit.MUTED)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_area = ScrollContainer.new()
	_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_area.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_area)
	_holder = CenterContainer.new()
	_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_area.add_child(_holder)
	resized.connect(func() -> void:
		if is_visible_in_tree() and (_view > 0 or not _shown.is_empty()) and absf(_sheet_width() - _built_width) > 24.0:
			_built_for = ""
			if _view > 0:
				_show_draft()
			else:
				_show(_shown))


var _built_width := 0.0


func open(about: Variant) -> void:
	_wanted = {}
	var before := _view
	_view = ["", "board", "mock"].find(about) if about is String and about in ["board", "mock"] else (0 if about else _view)
	if before != _view:
		_built_for = ""
	if about is Fixture:
		_wanted = league.paper.edition_for(about, league.year)
	elif about is Dictionary:
		_wanted = about


func refresh() -> void:
	_views.visible = DraftDesk.is_on(league)
	if not _views.visible:
		_view = 0
	for index in _views.get_child_count():
		(_views.get_child(index) as Button).set_pressed_no_signal(index == _view)
	for one in _news_only:
		one.visible = _view == 0
	if _view > 0:
		_show_draft()
		return
	var editions := league.paper.editions
	_choice.clear()
	for index in range(editions.size() - 1, -1, -1):
		_choice.add_item(_title(editions[index]))
		_choice.set_item_metadata(-1, editions[index])
	if _wanted.is_empty() and (_shown.is_empty() or not editions.has(_shown)):
		_wanted = league.paper.latest()
	_show(_wanted if not _wanted.is_empty() else _shown)
	_wanted = {}


## What the list calls an edition.
func _title(edition: Dictionary) -> String:
	var facts: Dictionary = edition["facts"]
	if edition["kind"] == "week":
		return "Weekly, week %d  (%s to %s)" % [int(facts["week"]), facts["from_date"], facts["to_date"]]
	var teams: Array = facts["teams"]
	var extra: String = {"OT": " (OT)", "SO": " (SO)"}.get(str(facts["decided"]), "")
	return "%s:  %s %d, %s %d%s" % [PaperText.short_date(str(facts["iso"])), teams[1]["name"], int(facts["goals"][1]), teams[0]["name"], int(facts["goals"][0]), extra]


func _sheet_width() -> float:
	return minf(size.x - 40.0, PaperLook.WIDEST)


func _show(edition: Dictionary) -> void:
	_choice.select(-1)
	for index in _choice.item_count:
		if not edition.is_empty() and str((_choice.get_item_metadata(index) as Dictionary).get("key", "")) == str(edition.get("key", "-")):
			_choice.select(index)
	if _choice.selected < 0 and not edition.is_empty():
		# An edition that is no longer in the archive still gets its line.
		_choice.add_item(_title(edition))
		_choice.set_item_metadata(-1, edition)
		_choice.select(_choice.item_count - 1)
	_report.visible = not edition.is_empty() and edition["kind"] == "game" and _fixture_of(edition) != null
	if edition.is_empty():
		_shown = {}
		UiKit.clear(_holder)
		_status.text = ""
		var empty := UiKit.paragraph(_holder, "No paper has come out yet. The first one is printed after your team's first game, and a weekly edition follows every seven days.", UiKit.BODY, UiKit.MUTED)
		empty.custom_minimum_size.x = 520
		_built_for = ""
		return
	var words := league.paper.read(edition)
	var key := "%s/%s" % [edition["key"], words.get("by", "")]
	_shown = edition
	if key != _built_for:
		_built_for = key
		var start := Time.get_ticks_usec()
		UiKit.clear(_holder)
		_built_width = _sheet_width()
		_holder.add_child(PaperSheet.make(league, edition, words, _built_width))
		_area.scroll_vertical = 0
		build_msec = (Time.get_ticks_usec() - start) / 1000.0


## The big board or the mock draft as it is today.
func _show_draft() -> void:
	_report.visible = false
	var key := "draft/%d/%d/%d/%s/%d" % [_view, league.year, league.day, league.phase, league.draft.current]
	if key == _built_for:
		return
	var same := _built_for.begins_with("draft/%d/" % _view)
	_built_for = key
	var start := Time.get_ticks_usec()
	UiKit.clear(_holder)
	_built_width = _sheet_width()
	var page := PaperDraft.make(league, _view == 2, _built_width)
	page.player_chosen.connect(func(player: Player) -> void: player_opened.emit(player))
	_holder.add_child(page)
	if not same:
		_area.scroll_vertical = 0
	build_msec = (Time.get_ticks_usec() - start) / 1000.0


func _step(by: int) -> void:
	var index := _choice.selected + by
	if index >= 0 and index < _choice.item_count:
		_show(_choice.get_item_metadata(index))


func _fixture_of(edition: Dictionary) -> Fixture:
	if edition.is_empty() or edition["kind"] != "game" or int(edition["year"]) != league.year:
		return null
	for fixture in league.fixtures:
		if fixture.day == int(edition["day"]) and fixture.result and league.user_team and fixture.involves(league.user_team) \
				and fixture.home.id == str(edition["facts"]["teams"][0]["id"]):
			return fixture
	return null


func _unhandled_key_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		office.go_back()


# --- The few places where the rest of the game leads here ---

## After a game of the user's team was played: opens its paper if the player wants that.
static func after_game(office_screen: HubScreen, fixture: Fixture) -> void:
	var league_now := office_screen.league
	if fixture and fixture.result and Newsroom.is_on(league_now) and PaperSettings.opens_after_games() and not league_now.paper.edition_for(fixture, league_now.year).is_empty():
		office_screen.go_to("Newspaper", fixture)


## Opens the paper of the game that was just watched, once the office is back.
static func open_waiting(office_screen: HubScreen) -> void:
	var fixture := waiting
	waiting = null
	if fixture:
		after_game(office_screen, fixture)


## A "Read the paper" button for the page of a finished game. Safe to call on every refresh.
static func offer(report: HubTab, fixture: Fixture) -> void:
	var old := report.get_node_or_null("ReadThePaper")
	if old:
		report.remove_child(old)
		old.queue_free()
	if fixture == null or report.league.paper.edition_for(fixture, report.league.year).is_empty():
		return
	var row := UiKit.row(report, 8)
	row.name = "ReadThePaper"
	row.alignment = BoxContainer.ALIGNMENT_END
	report.move_child(row, 1)
	var button := UiKit.button(row, "Read the paper", func() -> void: report.office.go_to("Newspaper", fixture))
	button.icon = Icons.of("open", 14)


## The newest headlines at the top of the Home screen's news, as links to their pages. Safe to call on every refresh.
static func headlines(box: Node, tab: HubTab) -> void:
	var old := box.get_node_or_null("PaperHeadlines")
	if old:
		box.remove_child(old)
		old.queue_free()
	var has_draft := DraftDesk.is_on(tab.league) and not DraftDesk.is_over(tab.league)
	if tab.league.paper.editions.is_empty() and not has_draft:
		return
	var list := UiKit.column(box, 0)
	list.name = "PaperHeadlines"
	box.move_child(list, 1)
	for kind: String in ["game", "week"]:
		var edition := tab.league.paper.latest(kind)
		if edition.is_empty():
			continue
		var words := tab.league.paper.read(edition)
		var link := UiKit.link(list, "%s  %s" % ["LATEST PAPER" if kind == "game" else "WEEKLY PAPER", words["headline"]], func() -> void: tab.office.go_to("Newspaper", edition), UiKit.SMALL)
		link.tooltip_text = "Read the paper: %s" % words["headline"]
	if has_draft:
		var ranked := DraftDesk.board(tab.league)
		if not ranked.is_empty():
			var link := UiKit.link(list, "DRAFT BOARD  %s leads the class of %d" % [(ranked[0]["thing"] as Player).full_name(), tab.league.draft.year], func() -> void: tab.office.go_to("Newspaper", "board"), UiKit.SMALL)
			link.tooltip_text = "The best prospects and a mock draft"
