class_name HomeTab
extends HubTab
## The desk: what comes next across the top, the games around it, what needs attention, the best players, the conference and the news.

const NEWS_LINES := 40
const HELP: Array[String] = [
	"Set your recruiting board, your lineup and your tactics. You can also redshirt players who won't play: they sit out and keep the year.",
	"", "", "",
	"The season is over. Seniors are done, some leave for the pros, and the unhappy ones want to transfer. Talk to them before the portal opens.",
	"High school seniors and players in the portal are choosing schools. Every week here counts double. After the last one, everybody left signs somewhere.",
]

var _hero: TeamHero
var _strip: ScheduleStrip
var _left: VBoxContainer
var _players: StatTable
var _standings: StatTable
var _news: RichTextLabel
var _only_mine := false


func _ready() -> void:
	var both := UiKit.row(self, UiKit.SPACE + 4)
	both.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_build_menu(both)
	var page := UiKit.column(both, UiKit.SPACE)
	_hero = TeamHero.make(page, 210, 0, 0)
	_strip = ScheduleStrip.new()
	_strip.league = league
	_strip.game_chosen.connect(func(fixture: Fixture) -> void: game_opened.emit(fixture))
	_strip.team_chosen.connect(func(team: Team) -> void: team_opened.emit(team))
	page.add_child(_strip)
	var parts := UiKit.row(page, UiKit.SPACE)
	parts.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_left = UiKit.scroll(parts)
	var box := _tall_panel(parts, 1.1)
	var places := UiKit.panel_title(box, "Top players")
	var first := UiKit.column(box, 0)
	first.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var second := UiKit.column(box, 0)
	second.size_flags_vertical = Control.SIZE_EXPAND_FILL
	second.visible = false
	box = first
	_players = _table(box, [
		StatTable.col("Player", 110, {"grow": 1.0, "left": true, "fixed": true}), StatTable.col("Pos", 44, {"left": true, "fixed": true}),
		StatTable.col("OVR", 48, {"kind": "rating", "tip": "Overall", "fixed": true}), StatTable.col("PTS", 44, {"tip": "Points a game", "fixed": true, "kind": "one", "always": true}),
		StatTable.col("REB", 40, {"tip": "Rebounds a game", "fixed": true, "kind": "one", "always": true}), StatTable.col("AST", 40, {"tip": "Assists a game", "fixed": true, "kind": "one", "always": true})])
	box = second
	_standings = _table(box, [
		StatTable.col("", 26, {"fixed": true}), StatTable.col("Team", 96, {"grow": 1.0, "left": true, "fixed": true}),
		StatTable.col("Conf", 50, {"fixed": true, "key": true, "tip": "Record in the conference"}), StatTable.col("All", 50, {"fixed": true, "tip": "Record in all games"})])
	var heading := places.get_child(1) as Label
	UiKit.segments(places, ["Players", "Standings"], 0, func(index: int) -> void:
		first.visible = index == 0
		second.visible = index == 1
		heading.text = "TOP PLAYERS" if index == 0 else str(league.conference(league.user_team.conference)["short"]).to_upper())
	box = _tall_panel(parts, 1.0)
	UiKit.segments(UiKit.panel_title(box, "News"), ["League", "My team"], 0, func(index: int) -> void:
		_only_mine = index == 1
		_refresh_news())
	_news = RichTextLabel.new()
	_news.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_news.focus_mode = Control.FOCUS_ALL
	box.add_child(_news)
	resized.connect(func() -> void: _hero.custom_minimum_size.y = clampf(size.y * 0.35, 210, 320))


## The main menu down the left side, with every screen.
func _build_menu(parent: Node) -> void:
	var stack := MenuStack.new()
	stack.custom_minimum_size.x = 196
	parent.add_child(stack)
	stack.chosen.connect(func(title: String) -> void:
		if title == "Visit the gym":
			office.gym_pressed.emit()
		else:
			tab_wanted.emit(title))
	var screens := HubScreen.screens_of(league)
	for group: String in screens:
		if group != "":
			stack.add_group(screens[group])
	stack.add_group({"Visit the gym": [null, "ball"]})


static func _tall_panel(parent: Node, share: float) -> VBoxContainer:
	var box := UiKit.panel(parent)
	var outside: Control = box.get_parent()
	outside.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outside.size_flags_stretch_ratio = share
	return box


func refresh() -> void:
	UiKit.clear(_left)
	_refresh_hero()
	_strip.visible = not league.fixtures.is_empty()
	_strip.refresh()
	_build_to_do()
	_build_director()
	_refresh_players()
	_refresh_standings()
	_refresh_news()


func _refresh_hero() -> void:
	UiKit.clear(_hero.body)
	var row := UiKit.row(_hero.body, 0)
	var fixture := league.next_game() if league.phase in [League.SEASON, League.CONFERENCE_WEEK, League.PLAYOFFS] else null
	if fixture:
		_hero.crest_spots = [0.12, 0.88]
		_hero.crest_strength = 0.13
		_hero.show_teams([fixture.away, fixture.home], fixture.home)
		_build_side(row, fixture.away, false)
		_build_middle(row, fixture)
		_build_side(row, fixture.home, true)
		return
	_hero.crest_spots = [0.6]
	_hero.crest_strength = 0.2
	_hero.show_teams([league.user_team], league.user_team)
	var words := UiKit.column(UiKit.margin(row, 26, 0), 4)
	(words.get_parent() as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var ways := office.steps()
	UiKit.caption(words, "%s   %s" % [league.season_text(), League.PHASE_TITLES[league.phase]], Color(1, 1, 1, 0.85))
	UiKit.short_label(words, str(ways[0]["text"]).to_upper(), 46, Color.WHITE).add_theme_font_override("font", UiKit.title_font)
	var help := HELP[league.phase]
	if help == "":
		help = "%s have no games left this season. The rest of the country plays on." % league.user_team.full_name()
	UiKit.paragraph(words, help, UiKit.BODY + 1, Color(1, 1, 1, 0.92))
	var buttons := UiKit.row(UiKit.margin(words, 4, 8), 14)
	UiKit.main_button(buttons, ways[0]["text"], ways[0]["action"]).custom_minimum_size.y = 36
	if league.phase in [League.PRESEASON, League.PORTAL]:
		UiKit.button(buttons, "Recruiting", func() -> void: tab_wanted.emit("Recruiting"))
	if league.phase == League.LEAVING:
		UiKit.button(buttons, "Who wants to leave", func() -> void: tab_wanted.emit("Portal"))
	Headshot.make(row, star_of(league.user_team), league.user_team)


static func star_of(team: Team) -> Player:
	var best := team.roster[0]
	for player in team.roster:
		if player.can_play() and (not best.can_play() or player.exact_overall() > best.exact_overall()):
			best = player
	return best


func _build_side(row: HBoxContainer, team: Team, is_right: bool) -> void:
	var face := Headshot.make(row, star_of(team), team)
	var words := UiKit.column(UiKit.margin(row, 10, 0), 0)
	(words.get_parent() as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var rank := UiKit.caption(words, ("#%d" % team.rank if team.rank > 0 else ("Seed %d" % team.seed_number if team.seed_number > 0 else str(league.conference(team.conference)["short"]))), Color(1, 1, 1, 0.88))
	var name := UiKit.big_name(words, team.school, func() -> void: team_opened.emit(team), 32)
	UiKit.shorten_to(name, team.id)
	var record := UiKit.headline(words, team.record_text(), UiKit.HEADING, Color(1, 1, 1, 0.95))
	if is_right:
		row.move_child(face, -1)
		rank.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		record.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		name.alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _build_middle(row: HBoxContainer, fixture: Fixture) -> void:
	var middle := UiKit.column(row, 5)
	middle.custom_minimum_size.x = 270
	middle.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	middle.alignment = BoxContainer.ALIGNMENT_CENTER
	var title := fixture.event if fixture.event != "" else (fixture.title if fixture.title != "" else ("Conference game" if fixture.kind == Fixture.Kind.CONFERENCE else "Next game"))
	for line: Array in [[title.to_upper(), UiKit.TITLE, UiKit.TEAM_MARK if fixture.event != "" else Color.WHITE], ["%s   %s" % [UiKit.date(league, fixture.day), "Neutral court" if fixture.neutral else "at " + fixture.home.school], UiKit.SMALL, Color(1, 1, 1, 0.9)]]:
		var words := UiKit.short_label(middle, line[0], line[1], line[2])
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if line[1] == UiKit.TITLE:
			words.add_theme_font_override("font", UiKit.head_font)
	var shown := Networks.plan(league, fixture)
	var on := UiKit.short_label(middle, "On " + str(shown["network"]["name"]), UiKit.SMALL, Color(1, 1, 1, 0.8))
	on.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var both := UiKit.row(middle, 6)
	both.alignment = BoxContainer.ALIGNMENT_CENTER
	for way: Array in [["WATCH GAME", office.watch_next, "Watch it live in 3D"], ["SIM GAME", func() -> void: office.steps()[0]["action"].call(), "Only see the result"]]:
		var play := UiKit.main_button(both, way[0], way[1])
		play.tooltip_text = way[2]
		play.custom_minimum_size.y = 40
		play.add_theme_font_override("font", UiKit.head_font)
		play.add_theme_font_size_override("font_size", UiKit.TITLE)
	for part: Array in [["Lineup", "Lineup"], ["Tactics", "Tactics"]]:
		if part[0] == "Lineup":
			UiKit.row(middle, 6).alignment = BoxContainer.ALIGNMENT_CENTER
		UiKit.button(middle.get_child(-1), part[0], func() -> void: tab_wanted.emit(part[1]))


## Things only the user can do now, each a button to the right screen.
func _build_to_do() -> void:
	var box := UiKit.panel(_left, "To do")
	var team := league.user_team
	var jobs: Array = []
	var hurt := team.roster.filter(func(player: Player) -> bool: return not player.is_healthy())
	if not hurt.is_empty():
		jobs.append(["%s hurt: %s" % [UiKit.plural(hurt.size(), "player"), ", ".join(hurt.map(func(player: Player) -> String: return "%s (%d d)" % [player.short_name(), player.injury_days]))], "Lineup", "hurt", UiKit.BAD])
	if league.phase == League.LEAVING and not league.unhappy().is_empty():
		jobs.append(["%s to transfer. You have %s left." % [UiKit.plural(league.unhappy().size(), "player") + (" wants" if league.unhappy().size() == 1 else " want"), UiKit.plural(league.talks_left, "talk")], "Portal", "trades", UiKit.WARNING])
	var trail := league.trail
	if not league.staff_recruits and league.phase != League.LEAVING:
		var open := Recruiting.openings(league, team)
		var sure := trail.class_of(team.id).filter(func(one: BseRace) -> bool: return one.wavers).size()
		if sure > 0:
			jobs.append(["%s not sure about you any more. Call them." % (UiKit.plural(sure, "recruit") + (" is" if sure == 1 else " are")), "Recruiting", "signing", UiKit.BAD])
		if open > 0:
			var free := trail.looks_left() if trail.before_season() else Recruiting.points_left(league)
			if trail.by_staff():
				jobs.append(["%s to fill. Your staff works on it until you take over." % UiKit.plural(open, "scholarship"), "Recruiting", "signing", UiKit.ACCENT])
			elif league.board.is_empty():
				jobs.append(["%s for next season and nobody on your board." % UiKit.plural(open, "scholarship"), "Recruiting", "signing", UiKit.WARNING])
			elif free > 0:
				jobs.append(["%d %s points are not used. You have %s to fill." % [free, "scouting" if trail.before_season() else "recruiting", UiKit.plural(open, "scholarship")], "Recruiting", "signing", UiKit.ACCENT])
			else:
				jobs.append(["%s to fill, all points in use." % UiKit.plural(open, "scholarship"), "Recruiting", "signing", UiKit.GOOD])
		else:
			jobs.append(["The class is full: %s committed." % UiKit.plural(league.commits_of(team).size(), "recruit"), "Recruiting", "signing", UiKit.GOOD])
	if league.phase == League.PLAYOFFS:
		jobs.append(["%s is on. See the bracket." % league.playoffs_nickname(), "Bracket", "playoffs", UiKit.TEAM_MARK])
	if jobs.is_empty():
		UiKit.paragraph(box, "Nothing needs you right now.", UiKit.BODY, UiKit.MUTED)
	for job: Array in jobs:
		var line := UiKit.row(box, 8)
		var mark := UiKit.picture(line, Icons.of(job[2], 18), 18)
		mark.modulate = job[3]
		UiKit.paragraph(line, job[0], UiKit.SMALL).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiKit.button(line, "Open", func() -> void: tab_wanted.emit(job[1])).size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _build_director() -> void:
	var box := UiKit.panel(_left, "Athletic director")
	UiKit.paragraph(box, Director.goal_text(league) + ".", UiKit.BODY)
	var trust := float(league.director.get("trust", 60.0))
	Meter.make(box, trust, 100.0, UiKit.rating_color(roundi(40 + trust * 0.5)), 10)
	UiKit.paragraph(box, Director.mood(league) + ".", UiKit.SMALL, UiKit.MUTED)


func _refresh_players() -> void:
	var order := league.user_team.roster.duplicate()
	order.sort_custom(func(a: Player, b: Player) -> bool: return a.exact_overall() > b.exact_overall())
	var rows: Array[StatTable.Row] = []
	for player: Player in order:
		var stats := _recent_stats(player)
		rows.append(StatTable.row([StatTable.name_cell(player), player.position, player.overall()] + ["pts", "reb", "ast"].map(func(key: String) -> Variant: return Player.average(stats, key) if stats.get("gp", 0) > 0 else null)))
	_players.set_rows(rows)


func _refresh_standings() -> void:
	var rows: Array[StatTable.Row] = []
	for team in league.table(league.user_team.conference):
		rows.append(StatTable.row([rows.size() + 1, {"text": team.school, "icon": UiKit.team_picture(team), "in_color": true, "link": team}, team.conference_record(), team.record_text()], null, team == league.user_team))
	_standings.set_rows(rows)


func _refresh_news() -> void:
	_news.clear()
	var shown := 0
	for i in range(league.news.size() - 1, -1, -1):
		var entry: Dictionary = league.news[i]
		var mine: bool = league.user_team.id in entry["teams"]
		if _only_mine and not mine:
			continue
		_news.push_color(UiKit.MUTED)
		_news.push_font_size(UiKit.TINY)
		_news.add_text(UiKit.date(league, int(entry["day"])) + "\n" if int(entry["year"]) == league.year else league.season_text(int(entry["year"])) + "\n")
		_news.pop()
		_news.pop()
		_news.push_color(UiKit.TEXT if not mine else UiKit.TEAM_MARK)
		_news.add_text(str(entry["text"]) + "\n\n")
		_news.pop()
		shown += 1
		if shown >= NEWS_LINES:
			break
	if shown == 0:
		_news.add_text("Nothing yet.")
