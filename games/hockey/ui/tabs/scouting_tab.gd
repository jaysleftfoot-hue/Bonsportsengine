class_name ScoutingTab
extends HubTab
## The two scouting departments. Pro scouts find out how opponents play and how to beat them, see ProScouting.
## Amateur scouts look for prospects, see Scouting and AmateurScouts, and the GM decides what they learn.

const PARTS: Array[String] = ["Opponents", "Prospects", "Scout skills"]
const SPEND: Array[String] = ["0", "50", "100", "200"]

var _part := 0
var _tools: HBoxContainer
var _body: HBoxContainer
var _points: Label
var _table_view: StatTable
var _report: VBoxContainer
var _team: Team
## The scout whose skills are shown, and the kind of skills on the right.
var _scout: Scout
var _kind := ""


func _ready() -> void:
	var bar := _head("Scouting")
	_tools = UiKit.row(bar, 14)
	_tools.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body = UiKit.row(self, UiKit.SPACE)
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL


## Opens the report on a team, or the scouts who look for prospects.
func open(about: Variant) -> void:
	if about is Team and about != league.user_team:
		_part = 0
		_team = about
	elif about is String:
		_part = maxi(PARTS.find(about), 0)


func refresh() -> void:
	UiKit.clear(_tools)
	UiKit.clear(_body)
	var parts := UiKit.segments(_tools, PARTS, _part, func(index: int) -> void:
		_part = index
		refresh.call_deferred())
	parts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_points = UiKit.short_label(_tools, "", UiKit.BODY)
	_points.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_points.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _part == 0:
		_build_opponents()
	elif _part == 1:
		_build_prospects()
	else:
		_build_skills()


# --- Opponents ---

func _build_opponents() -> void:
	if not ProScouting.is_on(league):
		UiKit.paragraph(_body, "This league has no pro scouts. Everybody knows everything about everyone.", UiKit.BODY, UiKit.MUTED)
		return
	var next := ProScouting.coming(league, 40)
	if _team == null or _team == league.user_team:
		_team = next[0] if not next.is_empty() else league.teams.filter(func(team: Team) -> bool: return team != league.user_team)[0]
	_table_view = _table(_body, [
		StatTable.col("Team", 150, {"left": true, "grow": 1.0, "short": true, "fixed": true}), StatTable.col("Next", 112, {"left": true, "tip": "When you play them next", "fixed": true}),
		StatTable.col("Known", 76, {"tip": "How much of a full report your pro scouts have. It fades, because teams change.", "fixed": true}),
		StatTable.col("Points", 58, {"tip": "What they spend on this team every week. Click to change it.", "fixed": true})])
	_table_view.size_flags_stretch_ratio = 0.82
	_table_view.row_chosen.connect(func(team: Variant) -> void:
		if team is Team:
			_team = team
			_fill_opponents()
			_build_report())
	_table_view.team_opened.disconnect(_table_view.team_opened.get_connections()[0]["callable"])
	_table_view.team_opened.connect(func(team: Team) -> void:
		_team = team
		_fill_opponents()
		_build_report())
	_report = UiKit.column(_body, UiKit.SPACE)
	_report.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_report.size_flags_stretch_ratio = 2.0
	_fill_opponents()
	_build_report()


func _fill_opponents() -> void:
	var planned := ProScouting.planned(league)
	_points.text = "%d of %d points a week are planned. The rest goes to your next opponents." % [planned, ProScouting.points(league)]
	var when := {}
	for fixture in league.fixtures:
		if fixture.result == null and fixture.involves(league.user_team):
			var other := fixture.away if fixture.home == league.user_team else fixture.home
			if not when.has(other):
				when[other] = fixture.day
	var teams := league.teams.filter(func(team: Team) -> bool: return team != league.user_team)
	teams.sort_custom(func(a: Team, b: Team) -> bool: return when.get(a, 9999) < when.get(b, 9999) if when.get(a, 9999) != when.get(b, 9999) else a.full_name() < b.full_name())
	var rows: Array[StatTable.Row] = []
	for team: Team in teams:
		var known := ProScouting.share(league.user_team, team)
		var amount := int(league.pro_board.get(team.id, 0))
		rows.append(StatTable.row([team, {"text": UiKit.date(league, when[team]) if when.has(team) else "", "sort": when.get(team, 9999), "color": UiKit.MUTED},
			{"bar": known, "sort": known, "color": UiKit.GOOD if known >= 1.0 else UiKit.ACCENT, "tip": "%d%% known" % roundi(known * 100.0)},
			{"text": str(amount) if amount > 0 else "+", "sort": amount, "color": UiKit.TEXT if amount > 0 else UiKit.MUTED, "press": func() -> void: _spend_more(team)}], team, team == _team))
	_table_view.set_rows(rows)


func _spend_more(team: Team) -> void:
	var before := int(league.pro_board.get(team.id, 0))
	var problem := ""
	var spent := false
	for amount in ProScouting.STEPS:
		if amount > before:
			problem = ProScouting.plan(league, team, amount)
			spent = problem == ""
			break
	if not spent and before > 0:
		ProScouting.plan(league, team, 0)
		problem = ""
	_team = team
	_fill_opponents()
	_build_report()
	if problem != "":
		_points.text = problem


func _build_report() -> void:
	UiKit.clear(_report)
	var known := ProScouting.share(league.user_team, _team)
	var hero := TeamHero.make(_report, 96, 18, 8)
	hero.show_teams([_team], _team)
	var row := UiKit.row(hero.body, 22)
	var names := UiKit.column(row, 0)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	UiKit.caption(names, "Scouting report", Color(1, 1, 1, 0.85))
	UiKit.big_name(names, _team.full_name(), func() -> void: team_opened.emit(_team), 34)
	_white_fact(row, "Record", _team.record_text())
	_white_fact(row, "Overall", str(_team.overall()))
	_white_fact(row, "Known", "%d%%" % roundi(known * 100.0))
	var spend := UiKit.column(row, 3)
	spend.alignment = BoxContainer.ALIGNMENT_CENTER
	UiKit.caption(spend, "Points a week", Color(1, 1, 1, 0.85))
	UiKit.segments(spend, SPEND, maxi(ProScouting.STEPS.find(int(league.pro_board.get(_team.id, 0))), 0), func(index: int) -> void:
		var problem := ProScouting.plan(league, _team, ProScouting.STEPS[index])
		_fill_opponents()
		_build_report.call_deferred()
		if problem != "":
			_points.text = problem)
	var halves := UiKit.row(_report, UiKit.SPACE)
	halves.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left := UiKit.scroll(halves)
	var right := UiKit.scroll(halves)
	(right.get_parent() as Control).size_flags_stretch_ratio = 1.25
	for box: VBoxContainer in [left, right]:
		box.add_theme_constant_override("separation", UiKit.SPACE)
	_build_systems(left, known)
	_build_areas(left, known)
	_build_answers(right, known)
	_build_stars(right)


func _white_fact(parent: Node, title: String, value: String) -> void:
	var both := UiKit.fact(parent, title, value, Color.WHITE).get_parent()
	(both as Control).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	(both.get_child(0) as Label).add_theme_color_override("font_color", Color(1, 1, 1, 0.85))


## Says what is missing, for a part of the report that isn't in yet.
func _locked(box: Node, from: float, what: String) -> void:
	var row := UiKit.row(box, 8)
	UiKit.picture(row, Icons.of("lock", 16), 16).modulate = UiKit.MUTED
	UiKit.paragraph(row, "%s at %d%%" % [what, roundi(from * 100.0)], UiKit.SMALL, UiKit.MUTED)


func _build_systems(parent: Node, known: float) -> void:
	var box := UiKit.panel(parent, "How they play")
	box.add_theme_constant_override("separation", 2)
	if known < ProScouting.SYSTEMS:
		_locked(box, ProScouting.SYSTEMS, "Their systems come in")
		return
	var habits := Tactics.plan_for(_team)
	for topic: String in ["forecheck", "backcheck", "defense", "breakout", "attack", "offense", "power_play", "penalty_kill"]:
		var special := topic in ["power_play", "penalty_kill"]
		var row := UiKit.row(box, 8)
		UiKit.label(row, TacticsTab.TITLES[topic], UiKit.SMALL, UiKit.MUTED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if special and known < ProScouting.SPECIAL_TEAMS:
			UiKit.label(row, "?", UiKit.SMALL, UiKit.MUTED).tooltip_text = "Known at %d%%" % roundi(ProScouting.SPECIAL_TEAMS * 100.0)
		else:
			UiKit.label(row, TacticsTab._word(topic, habits[topic]), UiKit.BODY).add_theme_font_override("font", UiKit.bold_font)


func _build_areas(parent: Node, known: float) -> void:
	var box := UiKit.panel(parent, "Strengths and weaknesses")
	box.add_theme_constant_override("separation", 5)
	if known < ProScouting.SPECIAL_TEAMS:
		_locked(box, ProScouting.SPECIAL_TEAMS, "What they are good and bad at comes in")
		return
	# Being about average is worth no line.
	var areas := ProScouting.areas(league, _team).filter(func(area: Dictionary) -> bool: return area["far"] >= 0.3)
	if areas.is_empty():
		UiKit.paragraph(box, "Nothing stands out. They are average at everything.", UiKit.SMALL)
	var shown := areas.filter(func(area: Dictionary) -> bool: return area["good"]).slice(0, 2) + areas.filter(func(area: Dictionary) -> bool: return not area["good"]).slice(0, 2)
	for area: Dictionary in shown:
		var both := UiKit.column(box, -1)
		var row := UiKit.row(both, 8)
		var title := UiKit.short_label(row, area["what"], UiKit.BODY, UiKit.WARNING if area["good"] else UiKit.GOOD)
		title.add_theme_font_override("font", UiKit.bold_font)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiKit.label(row, "%s of %d" % [Owner.ordinal(area["place"]), league.teams.size()], UiKit.SMALL, UiKit.MUTED)
		UiKit.paragraph(both, area["how"], UiKit.SMALL)


func _build_answers(parent: Node, known: float) -> void:
	var box := UiKit.panel(parent, "How to beat them")
	box.add_theme_constant_override("separation", 5)
	if known < ProScouting.PLAN:
		_locked(box, ProScouting.PLAN, "The game plan is ready")
		return
	var answers := ProScouting.answers(_team)
	if answers.is_empty():
		UiKit.paragraph(box, "They do nothing special, so there is nothing special to stop. Play your own game.", UiKit.SMALL)
		return
	for answer in answers.slice(0, 4):
		var both := UiKit.column(box, -1)
		var title := UiKit.short_label(both, "%s: %s" % [TacticsTab.TITLES[answer["topic"]], TacticsTab._word(answer["topic"], answer["choice"])], UiKit.BODY)
		title.add_theme_font_override("font", UiKit.bold_font)
		UiKit.paragraph(both, answer["why"], UiKit.SMALL, UiKit.MUTED)
	UiKit.paragraph(box, "This doesn't look at your own players. See on the Tactics screen whether it suits them.", UiKit.TINY, UiKit.MUTED)
	UiKit.button(box, "Go to tactics", func() -> void: tab_wanted.emit("Tactics"))


func _build_stars(parent: Node) -> void:
	var box := UiKit.panel(parent, "Players to watch")
	box.add_theme_constant_override("separation", 7)
	var full := ProScouting.seen(league, _team) >= ProScouting.PLAYERS
	if not full:
		_locked(box, ProScouting.PLAYERS, "What to do about them comes in")
	var usual := {}
	for player in ProScouting.key_players(_team, 5):
		var row := UiKit.row(box, 10)
		RatingBadge.make(row, str(player.overall()), player.overall(), "", UiKit.TITLE).size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		var words := UiKit.column(row, -1)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var title := UiKit.row(words, 8)
		_player_link(title, player)
		UiKit.short_label(title, "%s, %s" % [Positions.natural(player), player.style().to_lower()], UiKit.SMALL, UiKit.MUTED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if not full:
			continue
		if not usual.has(player.position):
			usual[player.position] = Attributes.usual(league, player.position)
		var report := ProScouting.player_report(league, player, usual[player.position])
		for kind: String in ["good", "bad"]:
			if not (report[kind] as Array).is_empty():
				var entry: Array = report[kind][0]
				var line := UiKit.row(words, 6)
				UiKit.label(line, ("Strong: %s." if kind == "good" else "Weak: %s.") % str(entry[0]).to_lower().replace("iq", "IQ"), UiKit.SMALL, UiKit.WARNING if kind == "good" else UiKit.GOOD)
				UiKit.short_label(line, entry[1], UiKit.SMALL).size_flags_horizontal = Control.SIZE_EXPAND_FILL


# --- Prospects ---

func _build_prospects() -> void:
	var draft := league.draft
	_points.text = "%d of %d points a week are planned on your draft board" % [Scouting.planned(league), Scouting.points(league)]
	_points.tooltip_text = _where_points_come_from()
	_points.mouse_filter = Control.MOUSE_FILTER_PASS
	UiKit.button(_tools, "Open the draft board", func() -> void: tab_wanted.emit("Draft")).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if draft == null or Draft.rounds(league) == 0:
		UiKit.paragraph(_body, "This league has no draft.", UiKit.BODY, UiKit.MUTED)
		return
	var left := UiKit.scroll(_body)
	(left.get_parent() as Control).size_flags_stretch_ratio = 1.0
	var box := UiKit.panel(left, "Your amateur scouts")
	box.add_theme_constant_override("separation", 9)
	UiKit.paragraph(box, "%s Send them where the prospects you like are playing. They work faster in their home region and with the players they know best." % _where_points_come_from(), UiKit.SMALL, UiKit.MUTED)
	for scout in league.scouts:
		_build_scout(box, scout)
	var free := _free_points()
	var open := UiKit.main_button if free > 0 and not league.scouts_decide else UiKit.button
	open.call(box, "Scout skills" + (", %s to spend" % UiKit.plural(free, "point") if free > 0 and not league.scouts_decide else ""), func() -> void:
		_part = 2
		refresh.call_deferred())
	_build_regions(left)
	var right := UiKit.column(_body, UiKit.SPACE)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_stretch_ratio = 1.5
	_build_workouts(right)


func _free_points() -> int:
	return league.scouts.reduce(func(sum: int, scout: Scout) -> int: return sum + SkillTree.points(scout), 0)


func _where_points_come_from() -> String:
	var skills := AmateurScouts.extra_points(league) - AmateurScouts.points_for_levels(league)
	return "%d points a week: %d, plus %d for levels and %d for skills." % [Scouting.points(league), int(league.rules["scouting_points"]), AmateurScouts.points_for_levels(league), skills]


func _build_scout(parent: Node, scout: Scout) -> void:
	var row := UiKit.row(parent, 10)
	var badge := UiKit.column(row, 0)
	badge.custom_minimum_size.x = 78
	badge.size_flags_horizontal = Control.SIZE_FILL
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.tooltip_text = "A better scout brings more points, works faster and is closer to the truth. " + _level_tip(scout)
	var level := UiKit.label(badge, "Level %d" % Staff.level(scout), UiKit.TITLE)
	level.add_theme_font_override("font", UiKit.head_font)
	Meter.make(badge, Staff.progress(scout), 1.0, UiKit.TEAM_MARK, 6.0)
	var words := UiKit.column(row, -1)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiKit.short_label(words, scout.name, UiKit.BODY).add_theme_font_override("font", UiKit.bold_font)
	UiKit.short_label(words, "%d, from %s. Best with %s." % [scout.age, AmateurScouts.REGIONS[scout.home][0], AmateurScouts.GROUPS[scout.knack]], UiKit.SMALL, UiKit.MUTED)
	var regions := AmateurScouts.REGIONS.keys()
	var titles: Array[String] = []
	for region: String in regions:
		titles.append(AmateurScouts.REGIONS[region][0])
	var choice := UiKit.option(row, titles, func(index: int) -> void:
		scout.region = regions[index]
		changed.emit.call_deferred("%s goes to %s." % [scout.name, titles[index]]))
	choice.select(regions.find(scout.region))
	choice.custom_minimum_size.x = 150
	choice.size_flags_vertical = Control.SIZE_SHRINK_CENTER


## Where this year's prospects are, and who is there.
func _build_regions(parent: Node) -> void:
	var box := UiKit.panel(parent, "Where this class plays")
	box.add_theme_constant_override("separation", 3)
	var counts := {}
	var order: Array[Player] = league.draft.prospects.duplicate()
	Draft.sort_by_scouts(league, order)
	for i in order.size():
		var region := AmateurScouts.region_of(order[i])
		var entry: Array = counts.get_or_add(region, [0, 0])
		entry[0] += 1
		entry[1] += 1 if i < league.teams.size() else 0
	for region: String in AmateurScouts.REGIONS:
		var entry: Array = counts.get(region, [0, 0])
		var there := league.scouts.filter(func(scout: Scout) -> bool: return scout.region == region).size()
		var row := UiKit.row(box, 8)
		UiKit.short_label(row, AmateurScouts.REGIONS[region][0], UiKit.SMALL).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiKit.label(row, "%d prospects, %d in the top %d" % [entry[0], entry[1], league.teams.size()], UiKit.SMALL, UiKit.MUTED)
		var who := UiKit.label(row, UiKit.plural(there, "scout") if there > 0 else "Nobody there", UiKit.SMALL, UiKit.TEXT if there > 0 else UiKit.WARNING)
		who.custom_minimum_size.x = 92
		who.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


## The prospects the scouts know best, with what is in their reports, and who could come for a workout.
func _build_workouts(parent: Node) -> void:
	var left := AmateurScouts.workouts_left(league)
	UiKit.paragraph(parent, "Private workouts: %d of %d left. A prospect who is at least half scouted can show you more, which takes away much of the doubt about him." % [left, AmateurScouts.workouts(league)], UiKit.SMALL, UiKit.MUTED)
	var table := _table(parent, [
		StatTable.col("Prospect", 160, {"left": true, "grow": 1.0, "fixed": true}), StatTable.col("Pos", 66, {"left": true, "fixed": true}), StatTable.col("Now", 54, {"tip": ProspectGrade.TIP, "fixed": true}), StatTable.col("Potential", 78, {"tip": PotentialGrade.TIP, "fixed": true}),
		StatTable.col("Scouted", 70, {"fixed": true}), StatTable.col("Ready", 78, {"tip": "Years until he could be a regular", "fixed": true}), StatTable.col("Workout", 84, {"tip": "Click to bring him in", "fixed": true})])
	table.size_flags_vertical = Control.SIZE_EXPAND_FILL
	table.row_chosen.connect(func(player: Player) -> void: player_opened.emit(player))
	var players: Array[Player] = league.draft.prospects.filter(func(player: Player) -> bool: return player.scouted > 0)
	Draft.sort_by_scouts(league, players, true)
	# Those who could come for a workout first. Sorting again would mix them up.
	var known := func(player: Player) -> bool: return Scouting.share(player) >= AmateurScouts.WORKOUT_FROM
	players = players.filter(known) + players.filter(func(player: Player) -> bool: return not known.call(player))
	var rows: Array[StatTable.Row] = []
	for player in players.slice(0, 40):
		var share := Scouting.share(player)
		var years := AmateurScouts.years_away(league, player)
		var problem := AmateurScouts.workout_problem(league, player)
		var cell: Variant = {"text": "Done" if player.id in league.workouts else "", "color": UiKit.MUTED}
		if problem == "":
			cell = {"text": "Bring him in", "color": UiKit.go_ink(), "press": func() -> void:
				AmateurScouts.work_out(league, player)
				changed.emit.call_deferred("%s came for a workout. Your scouts are surer about him now." % player.full_name())}
		rows.append(StatTable.row([StatTable.name_cell(player), Positions.text(player), StatTable.overall(player), StatTable.potential(player),
			{"bar": share, "sort": share, "color": UiKit.GOOD if share >= 1.0 else UiKit.ACCENT, "tip": "%d%% scouted" % roundi(share * 100.0)},
			{"text": "?" if share < AmateurScouts.WORKOUT_FROM else ("Never?" if years < 0 else ("Now" if years == 0 else UiKit.plural(years, "year"))), "sort": 99 if years < 0 or share < AmateurScouts.WORKOUT_FROM else years}, cell], player))
	table.set_rows(rows, "Your scouts have only just started on this class. Put prospects on your board to hear more about them.")


# --- What the scouts learn ---

func _build_skills() -> void:
	SkillTree.use(league.pack)
	_points.text = _where_points_come_from()
	UiKit.label(_tools, "Skill points", UiKit.SMALL, UiKit.MUTED).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var choice := UiKit.segments(_tools, ["I spend them", "They decide"], 1 if league.scouts_decide else 0, func(index: int) -> void:
		league.scouts_decide = index == 1
		if league.scouts_decide:
			for scout in league.scouts:
				SkillTree.spend_own(scout)
		changed.emit.call_deferred("Your scouts pick their own skills from now on." if league.scouts_decide else "You spend your scouts' skill points from now on."))
	choice.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if league.scouts.is_empty():
		UiKit.paragraph(_body, "You have no scouts.", UiKit.BODY, UiKit.MUTED)
		return
	if not _scout in league.scouts:
		_scout = league.scouts[0]
	var room := Control.new()
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	room.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(room)
	room.resized.connect(_show_board.bind(room), CONNECT_DEFERRED)


## The page of one scout, as big as the room there is.
func _show_board(room: Control) -> void:
	if room.is_queued_for_deletion() or not room.is_inside_tree() or room.size.x < 700.0:
		return
	UiKit.clear(room)
	var board := CoachPage.make("scout", league.scouts, league.scouts.find(_scout), _kind, league.user_team)
	board.has_boss = false
	board.may = not league.scouts_decide
	board.names = league.scouts.map(func(scout: Scout) -> String: return scout.name)
	board.facts_of = func(book: Dictionary) -> Array:
		for scout in league.scouts:
			if is_same(scout.book, book):
				return [["Works in", AmateurScouts.REGIONS[scout.region][0]], ["Best with", AmateurScouts.GROUPS[scout.knack]]]
		return []
	board.changed.connect(func(words: String) -> void:
		_kind = board.chosen
		changed.emit.call_deferred(words))
	board.coach_chosen.connect(func(which: int) -> void:
		_scout = league.scouts[which]
		_kind = ""
		refresh.call_deferred())
	board.size = room.size
	room.add_child(board)


static func _level_tip(scout: Scout) -> String:
	var now := Staff.level(scout)
	if now >= Staff.TOP_LEVEL:
		return "He is as good as it gets."
	return "%d more experience to level %d. Most scouts start around level %d, and level %d is for the Hall of Fame." % [Staff.xp_for(now + 1) - scout.xp, now + 1, AmateurScouts.NEW_LEVEL, Staff.TOP_LEVEL]
