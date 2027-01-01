class_name GamePage
extends HubTab
## A finished game: the network's score graphic, the box score of both teams, and what happened. Clicking a play shows the
## score graphic as it was then.

var _fixture: Fixture
var _title: Label
var _top: HBoxContainer
var _bug_place: Control
var _bug: BseScorebug
var _tables: Array[StatTable] = []
var _heads: Array[Label] = []
var _plays: StatTable
var _plays_box: VBoxContainer
var _compare: VBoxContainer
var _view := 0
var _views: Array[Control] = []


func _ready() -> void:
	var bar := _head("Game")
	_title = UiKit.short_label(bar, "", UiKit.BODY, UiKit.MUTED)
	UiKit.segments(bar, ["Box score", "Play by play", "Compare"], 0, func(index: int) -> void:
		_view = index
		for i in 3:
			_views[i].visible = i == index)
	_top = UiKit.row(self, UiKit.SPACE)
	_bug_place = Control.new()
	_bug_place.clip_contents = true
	_top.add_child(_bug_place)
	var boxes := UiKit.row(self, UiKit.SPACE)
	boxes.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_views.append(boxes)
	for side in 2:
		var column := UiKit.column(boxes, 4)
		var head := UiKit.short_label(column, "", UiKit.HEADING - 2)
		head.add_theme_font_override("font", UiKit.head_font)
		_heads.append(head)
		var columns: Array[Dictionary] = [StatTable.col("Player", 128, {"left": true, "grow": 1.0}), StatTable.col("POS", 44, {"always": true})]
		for entry: Array in [["MIN", "Minutes"], ["PTS", "Points"], ["REB", "Rebounds"], ["AST", "Assists"], ["FG", "Field goals made and tried"], ["3P", "Threes made and tried"], ["FT", "Free throws made and tried"], ["S", "Steals"], ["B", "Blocks"], ["TO", "Turnovers"], ["PF", "Fouls"]]:
			columns.append(StatTable.col(entry[0], 48 if entry[0] in ["FG", "3P", "FT"] else (42 if entry[0] in ["MIN", "PTS", "REB", "AST"] else 32), {"tip": entry[1], "always": true, "extra": entry[0] in ["TO", "B", "S"]}))
		var table := _table(column, columns)
		table.portraits = false
		table.row_chosen.connect(func(player: Player) -> void: player_opened.emit(player))
		_tables.append(table)
	_plays_box = UiKit.column(self, 4)
	_plays_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_views.append(_plays_box)
	_plays = _table(_plays_box, [StatTable.col("Time", 84, {"left": true, "fixed": true}), StatTable.col("Team", 60, {"left": true, "fixed": true, "short": true}), StatTable.col("What happened", 300, {"left": true, "grow": 1.0, "fixed": true}), StatTable.col("Score", 90, {"fixed": true, "tip": "Away and home"})])
	_plays.keeps_selection = true
	_plays.portraits = false
	_plays.row_chosen.connect(func(index: int) -> void:
		if _bug and _fixture.result:
			_bug.jump(BugState.from_log(_fixture.result, index)))
	_compare = UiKit.scroll(self)
	_views.append(_compare.get_parent())
	for i in 3:
		_views[i].visible = i == 0


func open(about: Variant) -> void:
	_fixture = about


func refresh() -> void:
	if _fixture == null or _fixture.result == null:
		return
	var result := _fixture.result
	var teams: Array[Team] = [_fixture.home, _fixture.away]
	var plan := Networks.plan(league, _fixture)
	_title.text = "%s   %s   %s   on %s" % [UiKit.date(league, _fixture.day, true), _fixture.event if _fixture.event != "" else (_fixture.title if _fixture.title != "" else ("Conference game" if _fixture.kind == Fixture.Kind.CONFERENCE else "Regular season")), "Neutral court" if _fixture.neutral else "at " + _fixture.home.school, plan["network"]["name"]]
	_build_top(plan, teams)
	for side in 2:
		# The away team on the left, like on the score graphic.
		var team := teams[1 - side]
		_heads[side].text = "%s  %d" % [team.ranked_name().to_upper(), result.score[1 - side]]
		_heads[side].add_theme_color_override("font_color", UiKit.TEXT if _fixture.winner() == team else UiKit.MUTED)
		var lines: Array = []
		for id: String in result.box:
			if int(result.box[id]["side"]) == 1 - side:
				lines.append([int(id), result.box[id]])
		# The starters from point guard to center, and then the bench by minutes.
		var place := func(line: Dictionary) -> float: return float(Team.SPOTS.find(str(line["pos"]))) if line["gs"] else 10000.0 - float(line["sec"])
		lines.sort_custom(func(a: Array, b: Array) -> bool: return place.call(a[1]) < place.call(b[1]))
		var rows: Array[StatTable.Row] = []
		for line: Array in lines:
			if rows.size() == 5:
				rows.append(StatTable.heading("Bench"))
			var player := league.find_player(line[0])
			var name: Variant = {"text": player.short_name(), "sort": player.last_name, "link": player} if player else str(line[1]["name"])
			rows.append(StatTable.row([name, str(line[1]["pos"])] + _line(line[1]), player))
		if not lines.is_empty():
			rows.append(StatTable.row(["Team", null] + _line(result.totals[1 - side]), null, true))
		_tables[side].set_rows(rows, "The box score of this game was not kept.")
	var plays: Array[StatTable.Row] = []
	for i in result.log.size():
		var entry: Array = result.log[i]
		plays.append(StatTable.row(["%s  %s" % [BugState.period_text(entry[0]), BugState.clock_text(entry[1])], teams[entry[2]] if entry[2] >= 0 else null, {"text": entry[3], "color": UiKit.TEXT if entry[10] != "" else UiKit.TEXT.lerp(UiKit.MUTED, 0.5)}, "%d-%d" % [entry[5], entry[4]]], i))
	_plays.set_rows(plays, "Only your own games keep every play.")
	_build_compare(teams)


static func _line(s: Dictionary) -> Array:
	return [roundi(s.get("sec", 0) / 60.0), int(s["pts"]), int(s["orb"]) + int(s["drb"]), int(s["ast"]), {"text": "%d-%d" % [s["fgm"], s["fga"]], "sort": s["fgm"]}, {"text": "%d-%d" % [s["tpm"], s["tpa"]], "sort": s["tpm"]}, {"text": "%d-%d" % [s["ftm"], s["fta"]], "sort": s["ftm"]}, int(s["stl"]), int(s["blk"]), int(s["tov"]), int(s["pf"])]


func _build_top(plan: Dictionary, teams: Array[Team]) -> void:
	UiKit.clear(_bug_place)
	while _top.get_child_count() > 1:
		var old := _top.get_child(-1)
		_top.remove_child(old)
		old.queue_free()
	_bug = Scorebug.create(plan, teams[0], teams[1])
	_bug_place.add_child(_bug)
	_bug.place = Scorebug.Place.TOP_LEFT
	_bug.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_bug.jump(BugState.final(_fixture.result, BugState.from_log(_fixture.result, _fixture.result.log.size() - 1) if not _fixture.result.log.is_empty() else null))
	# Some networks go across the whole screen. Here they shrink to fit beside the rest.
	var small := minf(720.0 / (_bug.box.x + 44.0), 1.0)
	_bug.scale = Vector2(small, small)
	_bug.size = _bug.box + Vector2(44, 62)
	_bug_place.custom_minimum_size = _bug.size * small
	var words := UiKit.panel(_top)
	var row := UiKit.row(words, 18)
	var line := GridContainer.new()
	var periods := _fixture.result.periods
	line.columns = periods.size() + 2
	line.add_theme_constant_override("h_separation", 18)
	row.add_child(line)
	UiKit.label(line, "", UiKit.SMALL)
	for i in periods.size():
		UiKit.label(line, BugState.period_text(i + 1), UiKit.SMALL, UiKit.MUTED)
	UiKit.label(line, "T", UiKit.SMALL, UiKit.MUTED)
	for side: int in [1, 0]:
		UiKit.label(line, teams[side].id, UiKit.BODY)
		for part: Array in periods:
			UiKit.label(line, str(part[side]), UiKit.BODY)
		UiKit.headline(line, str(_fixture.result.score[side]), UiKit.TITLE)
	var best := _best()
	if best:
		var team := teams[int(_fixture.result.box[str(best.id)]["side"])]
		var s: Dictionary = _fixture.result.box[str(best.id)]
		StarCard.make(row, best, team, "Best player", "%d pts" % s["pts"], func() -> void: player_opened.emit(best)).tooltip_text = "%d points, %d rebounds, %d assists" % [s["pts"], int(s["orb"]) + int(s["drb"]), s["ast"]]


## Whoever did most for the winner.
func _best() -> Player:
	var found: Player = null
	var most := -100.0
	for id: String in _fixture.result.box:
		var s: Dictionary = _fixture.result.box[id]
		if int(s["side"]) != _fixture.result.winner():
			continue
		var worth: float = float(s["pts"]) + 1.1 * (s["orb"] + s["drb"]) + 1.5 * s["ast"] + 2.0 * (s["stl"] + s["blk"]) - s["tov"] - 0.6 * (s["fga"] - s["fgm"])
		var player := league.find_player(int(id))
		if worth > most and player:
			most = worth
			found = player
	return found


func _build_compare(teams: Array[Team]) -> void:
	UiKit.clear(_compare)
	var totals := _fixture.result.totals
	if (totals[0] as Dictionary).is_empty():
		UiKit.paragraph(_compare, "The numbers of this game were not kept.", UiKit.BODY, UiKit.MUTED)
		return
	var box := UiKit.panel(_compare)
	var share := func(side: int, made: String, tried: String) -> float: return maxf(Player.share(totals[side], made, tried), 0.0) * 100.0
	var values: Array = [["Field goal %", share.call(1, "fgm", "fga"), share.call(0, "fgm", "fga"), true], ["Three-point %", share.call(1, "tpm", "tpa"), share.call(0, "tpm", "tpa"), true], ["Free throw %", share.call(1, "ftm", "fta"), share.call(0, "ftm", "fta"), true]]
	for part: Array in [["Threes made", "tpm"], ["Offensive rebounds", "orb"], ["Defensive rebounds", "drb"], ["Assists", "ast"], ["Steals", "stl"], ["Blocks", "blk"], ["Turnovers", "tov"], ["Fouls", "pf"]]:
		values.append([part[0], float(totals[1][part[1]]), float(totals[0][part[1]]), false])
	for part: Array in values:
		var row := UiKit.row(box, 12)
		for i in 3:
			var words := UiKit.headline(row, ("%.1f" if part[3] else "%.0f") % part[1 if i == 0 else 2], UiKit.TITLE + 2) if i != 1 else UiKit.label(row, part[0], UiKit.BODY, UiKit.MUTED)
			words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			words.horizontal_alignment = [HORIZONTAL_ALIGNMENT_LEFT, HORIZONTAL_ALIGNMENT_CENTER, HORIZONTAL_ALIGNMENT_RIGHT][i]
		VersusBar.make(box, part[1], part[2], teams[1], teams[0])
