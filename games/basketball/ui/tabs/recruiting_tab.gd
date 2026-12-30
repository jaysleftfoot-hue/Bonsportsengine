class_name RecruitingTab
extends HubTab
## Finding recruits and winning them over. The list on the left, everything about the chosen one on the right.

const POSITIONS: Array[String] = ["All", "PG", "SG", "SF", "PF", "C"]
const MOST_ROWS := 400

var _facts: HBoxContainer
var _table_view: StatTable
var _side: VBoxContainer
var _lists: HBoxContainer
var _list := 0
var _position := 0
var _chosen: Recruit


func _ready() -> void:
	var bar := _head("Recruiting")
	_facts = UiKit.row(bar, 24)
	UiKit.spacer(bar).size_flags_vertical = Control.SIZE_FILL
	UiKit.button(bar, "Staff: fill my board", func() -> void:
		Recruiting.fill_board(league)
		_show_list(0)
		changed.emit("Your staff filled the board and shared out the points.")).tooltip_text = "Your coaches add recruits you can really get at the positions you need, and share out the points"
	UiKit.button(bar, "Share out points", func() -> void:
		Recruiting.spread_points(league)
		changed.emit("The points are shared out over your board.")).tooltip_text = "Uses all weekly points on the board you have"
	var filters := UiKit.row(self, 14)
	_lists = UiKit.segments(filters, ["My board", "High school", "Portal", "Committed to us"], 0, _show_list)
	UiKit.segments(filters, POSITIONS, 0, func(index: int) -> void:
		_position = index
		_table_view.scroll_to_top()
		refresh())
	var parts := UiKit.row(self, UiKit.SPACE)
	parts.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_table_view = _table(parts, [
		StatTable.col("#", 40, {"tip": "His place in the national ranking"}), StatTable.col("Recruit", 150, {"left": true, "grow": 2.0}), StatTable.col("Pos", 40, {"left": true}),
		StatTable.col("Stars", 92, {"left": true, "tip": "What the recruiting services think. They can be wrong."}), StatTable.col("Now", 50, {"kind": "rating", "tip": ProspectGrade.TIP}),
		StatTable.col("POT", 50, {"always": true, "tip": PotentialGrade.TIP}), StatTable.col("From", 120, {"left": true, "grow": 1.0, "always": true, "extra": true}), StatTable.col("Points", 56, {"tip": "Recruiting points you spend on him every week"}),
		StatTable.col("Interest", 92, {"left": true, "tip": "How close he is to choosing you. When a bar is full he decides."}), StatTable.col("Likes most", 92, {"left": true, "tip": "The school that is first with him now"})])
	_table_view.size_flags_stretch_ratio = 2.3
	_table_view.keeps_selection = true
	_table_view.row_chosen.connect(func(recruit: Recruit) -> void:
		_chosen = recruit
		_refresh_side())
	_side = UiKit.scroll(parts)
	(_side.get_parent() as Control).custom_minimum_size.x = 350


func open(about: Variant) -> void:
	if about is Recruit:
		_chosen = about
	elif league.phase == League.PORTAL and league.board.is_empty():
		_show_list(1)
	elif league.board.is_empty():
		_show_list(1)


func _show_list(index: int) -> void:
	_list = index
	(_lists.get_child(index) as Button).set_pressed_no_signal(true)
	_table_view.scroll_to_top()
	refresh()


func _shown() -> Array:
	var found: Array = []
	var team := league.user_team
	match _list:
		0:
			found = league.board.map(func(id: int) -> Recruit: return league.recruit(id)).filter(func(one: Recruit) -> bool: return one != null)
		1:
			found = league.recruits.filter(func(one: Recruit) -> bool: return one.from == "" and one.is_open())
		2:
			found = league.recruits.filter(func(one: Recruit) -> bool: return one.from != "" and one.is_open())
		3:
			found = league.commits_of(team).duplicate()
	if _position > 0:
		found = found.filter(func(one: Recruit) -> bool: return one.player.position == POSITIONS[_position])
	found.sort_custom(func(a: Recruit, b: Recruit) -> bool: return a.place < b.place)
	return found.slice(0, MOST_ROWS)


func refresh() -> void:
	UiKit.clear(_facts)
	var team := league.user_team
	for fact: Array in [["Scholarships open", str(maxi(Recruiting.openings(league, team), 0))], ["Points left", str(Recruiting.points_left(league))], ["Board", "%d of %d" % [league.board.size(), Recruiting.BOARD]], ["Visits left", str(league.visits_left)]]:
		UiKit.fact(_facts, fact[0], fact[1], UiKit.TEXT, UiKit.TITLE + 2)
	var shown := _shown()
	var rows: Array[StatTable.Row] = []
	for one: Recruit in shown:
		var player := one.player
		var name := StatTable.name_cell(player)
		name.erase("link")
		name["player"] = player
		name["note"] = "offer" if team.id in one.offers else ""
		rows.append(StatTable.row([one.place, name, player.position, {"text": "★".repeat(player.stars), "sort": player.stars, "color": UiKit.WARNING}, StatTable.overall(player), StatTable.potential(player), player.from_text() if one.from == "" else league.team_by_id(one.from).school,
			one.points if one.points > 0 else null, _interest_cell(one), _leader_cell(one)], one, one.player.id in league.board and _list != 0))
	_table_view.set_rows(rows, ["Nobody is on your board yet. Add recruits from the lists, or let the staff fill it.", "Nobody is left.", "The portal opens after the season.", "Nobody has committed to you yet."][_list])
	if _chosen == null or not _chosen in league.recruits:
		_chosen = shown[0] if not shown.is_empty() else null
	_table_view.choose(_chosen)
	_refresh_side()


func _interest_cell(one: Recruit) -> Dictionary:
	if one.committed != "":
		return {"text": "Committed", "sort": 101.0, "color": UiKit.GOOD if one.committed == league.user_team.id else UiKit.MUTED}
	var share := clampf(float(one.interest.get(league.user_team.id, 0.0)) / maxf(one.bar, 1.0), 0.0, 1.0)
	return {"text": "", "sort": share, "bar": share, "color": UiKit.GOOD}


func _leader_cell(one: Recruit) -> Variant:
	if one.committed != "":
		return league.team_by_id(one.committed)
	var first := one.leaders(1)
	if first.is_empty():
		return {"text": "Nobody yet", "sort": "", "color": UiKit.MUTED}
	var team := league.team_by_id(first[0])
	return {"text": "You" if team == league.user_team else team.id, "sort": team.id, "icon": UiKit.team_picture(team), "in_color": true, "color": UiKit.GOOD if team == league.user_team else UiKit.TEXT, "tip": team.school}


func _do(text: String, done: String) -> void:
	if text != "":
		UiKit.tell(self, "That isn't possible", text)
	else:
		changed.emit(done)


func _refresh_side() -> void:
	UiKit.clear(_side)
	if _chosen == null:
		UiKit.paragraph(UiKit.panel(_side, "How it works"), "Every week you share out %d points. The more a recruit gets, the better you know him and the more he likes you, if what you tell him about is something he cares about." % int(league.rules.get("recruiting_points", 500)))
		return
	var one := _chosen
	var player := one.player
	var team := league.user_team
	var box := UiKit.panel(_side)
	var head := UiKit.row(box, 10)
	FaceView.make(head, player, league.team_by_id(one.from), 126, 84)
	var words := UiKit.column(head, 0)
	UiKit.name_link(words, player.full_name(), func() -> void: player_opened.emit(player), UiKit.HEADING - 2)
	UiKit.label(words, "%s, %s, %d lb" % [Player.POSITION_NAMES[player.position], player.height_text(), player.weight], UiKit.SMALL)
	UiKit.label(words, player.from_text() if one.from == "" else "%s, leaving %s" % [player.year_name(), league.team_by_id(one.from).school], UiKit.SMALL, UiKit.MUTED)
	if player.freak != "":
		UiKit.as_tag(UiKit.label(words, "FREAK ATHLETE: %s" % Freaks.title(player).to_upper(), UiKit.SMALL, UiKit.WARNING))
	UiKit.label(words, "★".repeat(player.stars) + "   " + player.style(), UiKit.SMALL, UiKit.WARNING)
	var dials := UiKit.row(box, 14)
	RatingDial.overall(dials, player, 78)
	RatingDial.make(dials, player.potential_text(), player.potential_level(), "Potential", 78).tooltip_text = PotentialGrade.TIP
	var known := UiKit.column(dials, 3)
	known.alignment = BoxContainer.ALIGNMENT_CENTER
	UiKit.caption(known, "How well you know him")
	Meter.make(known, player.scouted * 100.0, 100.0, UiKit.ACCENT)
	if player.verdict != "" and player.scouted >= 0.6:
		var verdict := UiKit.row(known, 6)
		UiKit.picture(verdict, Icons.verdict(player.verdict, 20), 20)
		UiKit.label(verdict, "Better than people think" if player.verdict == "gem" else "Not as good as people think", UiKit.SMALL, UiKit.GOOD if player.verdict == "gem" else UiKit.BAD)
	if one.committed != "":
		UiKit.paragraph(box, "He has chosen %s." % league.team_by_id(one.committed).full_name(), UiKit.BODY, UiKit.GOOD if one.committed == team.id else UiKit.MUTED)
	else:
		_build_actions(UiKit.panel(_side, "What you do"), one)
	_build_cares(UiKit.panel(_side, "What he cares about"), one)
	_build_race(UiKit.panel(_side, "Who he likes"), one)


func _build_actions(box: VBoxContainer, one: Recruit) -> void:
	var team := league.user_team
	var on_board := one.player.id in league.board
	var first := UiKit.row(box, 8)
	var add := UiKit.button(first, "Take off board" if on_board else "Add to board", func() -> void: _do(Recruiting.toggle(league, one), "%s is %s your board." % [one.player.full_name(), "off" if on_board else "on"]))
	if not on_board:
		add.theme_type_variation = "MainButton"
	var has := team.id in one.offers
	var offer := UiKit.button(first, "Withdraw offer" if has else "Offer scholarship", func() -> void: _do(Recruiting.offer(league, one), "%s %s." % ["You withdrew the offer to" if has else "You offered a scholarship to", one.player.full_name()]))
	offer.tooltip_text = "Without an offer he can't choose you."
	if on_board and not has:
		offer.theme_type_variation = "MainButton"
	if on_board:
		UiKit.caption(box, "Points every week")
		UiKit.segments(box, Recruiting.STEPS.map(func(step: int) -> String: return str(step)), Recruiting.STEPS.find(one.points), func(index: int) -> void:
			var wanted := Recruiting.STEPS[index]
			if wanted - one.points > Recruiting.points_left(league):
				UiKit.tell(self, "Not enough points", "You have %d points left this week. Take some from another recruit first." % Recruiting.points_left(league))
				refresh()
				return
			one.points = wanted
			changed.emit("%s gets %d points a week." % [one.player.full_name(), wanted])).size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		UiKit.caption(box, "Tell him about")
		var topics := Team.TOPICS.keys()
		var choice := UiKit.option(box, ["Nothing special"] + Team.TOPICS.values(), func(index: int) -> void:
			one.pitch = "" if index == 0 else topics[index - 1]
			changed.emit("Your staff tells %s about %s." % [one.player.full_name(), "the school in general" if index == 0 else str(Team.TOPICS[topics[index - 1]]).to_lower()]))
		choice.select(topics.find(one.pitch) + 1)
	if one.visited:
		UiKit.label(box, "He has visited campus.", UiKit.SMALL, UiKit.MUTED)
	elif one.visit_day >= 0:
		UiKit.label(box, "Visits on %s." % UiKit.date(league, one.visit_day), UiKit.SMALL, UiKit.GOOD)
	else:
		UiKit.button(box, "Invite to campus", func() -> void: _do(Recruiting.invite(league, one), "%s is coming to campus." % one.player.full_name())).tooltip_text = "He watches your next home game. Win it, best of all against a ranked team. You have %s left." % UiKit.plural(league.visits_left, "visit")


func _build_cares(box: VBoxContainer, one: Recruit) -> void:
	var topics := one.topics()
	for i in mini(one.known, topics.size()):
		var value := Recruiting.grade(league, one, league.user_team, topics[i])
		var row := UiKit.row(box, 8)
		UiKit.label(row, "%d. %s" % [i + 1, Team.TOPICS[topics[i]]], UiKit.BODY).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiKit.headline(row, Recruiting.letter(value), UiKit.TITLE, UiKit.rating_color(roundi(40 + value * 0.55))).tooltip_text = "How good your school is at this, as he sees it"
	if one.known < topics.size():
		UiKit.paragraph(box, "Spend points on him to find out %s." % ("more" if one.known > 0 else "what matters to him"), UiKit.SMALL, UiKit.MUTED)


func _build_race(box: VBoxContainer, one: Recruit) -> void:
	var leaders := one.leaders(5)
	if leaders.is_empty():
		UiKit.paragraph(box, "Nobody has talked to him yet.", UiKit.SMALL, UiKit.MUTED)
	for id: String in leaders:
		var team := league.team_by_id(id)
		var row := UiKit.row(box, 6)
		_team_link(row, team, team.school)
		if id in one.offers:
			UiKit.label(row, "offered", UiKit.TINY, UiKit.GOOD)
		Meter.make(box, float(one.interest[id]), maxf(one.bar, float(one.interest[leaders[0]])), UiKit.TEAM_MARK if team == league.user_team else UiKit.MUTED, 7)
