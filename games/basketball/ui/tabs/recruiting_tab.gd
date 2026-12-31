class_name RecruitingTab
extends HubTab
## Finding recruits and winning them over: the board, everybody else, the battles, the states and the classes. A list on the left,
## and everything about the chosen one on the right. Only what the user has found out is shown.

const PAGES: Array[String] = ["My board", "Find recruits", "Battles", "Pipelines", "Classes"]
const POSITIONS: Array[String] = ["All", "PG", "SG", "SF", "PF", "C"]
const KINDS: Array[String] = ["Everybody open", "Likes you", "From your states", "In the portal", "Wavering", "Said yes to you"]
const STAGES: Array[String] = ["Open", "Top 8", "Top 5", "Top 3", "Committed", "Signed"]
const LEVELS: Array[String] = ["Nothing", "In touch", "Calls", "All in"]
const LOOKS: Array[String] = ["Off", "Glance", "Watch", "All in"]
const MOST_ROWS := 400

var _facts: HBoxContainer
var _pages: HBoxContainer
var _places: HBoxContainer
var _kinds: OptionButton
var _parts: HBoxContainer
var _left: VBoxContainer
var _table_view: StatTable
var _side: VBoxContainer
var _page := 0
var _position := 0
var _kind := 0
var _chosen: Recruit
## What the card shows under the facts: "Your move", "Ratings" or "Schools".
var _sheet := "Your move"
var _state := ""
var _school := ""
var _told := false


func _ready() -> void:
	var bar := _head("Recruiting")
	_facts = UiKit.row(bar, 26)
	UiKit.spacer(bar).size_flags_vertical = Control.SIZE_FILL
	UiKit.button(bar, "Staff: suggest names", func() -> void:
		league.trail.fill_board()
		_show_page(0)
		changed.emit("Your staff filled the board and had a look at the names on it." if league.trail.before_season() else "Your staff filled the board and planned the week.")).tooltip_text = "Your coaches add recruits you can really get at the positions you need, and plan the week"
	UiKit.button(bar, "Staff: plan the week", func() -> void:
		league.trail.share_out()
		changed.emit("Your staff used the scouting points on your board." if league.trail.before_season() else "Your staff shared out the week over your board.")).tooltip_text = "Offers, calls, scouting and visits for those on your board. Sponsor deals and promises stay with you."
	var filters := UiKit.row(self, 14)
	_pages = UiKit.segments(filters, PAGES, 0, _show_page)
	_places = UiKit.segments(filters, POSITIONS, 0, func(index: int) -> void:
		_position = index
		refresh())
	_kinds = UiKit.option(filters, KINDS, func(index: int) -> void:
		_kind = index
		refresh())
	_parts = UiKit.row(self, UiKit.SPACE)
	_parts.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_left = UiKit.column(_parts, UiKit.SPACE)
	_left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_left.size_flags_stretch_ratio = 2.1
	_side = UiKit.scroll(_parts)
	(_side.get_parent() as Control).custom_minimum_size.x = 436


func open(about: Variant) -> void:
	if about is Recruit:
		_chosen = about
		if _page > 1:
			_page = 1
	elif league.board.is_empty() and _page == 0:
		_page = 1


func _show_page(index: int) -> void:
	_page = index
	refresh()


func refresh() -> void:
	for i in PAGES.size():
		(_pages.get_child(i) as Button).set_pressed_no_signal(i == _page)
	_places.visible = _page < 2
	_kinds.visible = _page == 1
	_show_facts()
	UiKit.clear(_left)
	_table_view = null
	if _chosen != null and not _chosen in league.recruits:
		_chosen = null
	match _page:
		0, 1:
			_build_list()
		2:
			_build_battles()
		3:
			_build_states()
		4:
			_build_classes()


func _show_facts() -> void:
	UiKit.clear(_facts)
	var trail := league.trail
	var me := league.user_team.id
	var place := trail.class_place(me)
	if trail.before_season():
		for fact: Array in [["Scholarships", "%d open" % maxi(trail.room(me), 0)], ["Scouting points", "%d of %d" % [trail.looks_left(), trail.host.looks()]], ["On your board", str(trail.board().size())]]:
			UiKit.fact(_facts, fact[0], fact[1], UiKit.TEXT, UiKit.TITLE + 3)
		return
	for fact: Array in [["Scholarships", "%d open" % maxi(trail.room(me), 0)], ["Points", "%d of %d" % [maxi(trail.points_left(), 0), trail.host.points()]], ["Visits left", str(trail.visits_left)], ["Sponsor money", money(trail.money_left(me))], ["Your class", "#%d" % place if place > 0 else "-"]]:
		UiKit.fact(_facts, fact[0], fact[1], UiKit.TEXT, UiKit.TITLE + 3)


static func money(thousands: float) -> String:
	return "$%.1f M" % (thousands / 1000.0) if absf(thousands) >= 1000.0 else "$%d K" % roundi(maxf(thousands, 0.0))


static func stars(many: int) -> Dictionary:
	return {"stars": many, "text": "", "sort": many, "tip": UiKit.plural(many, "star")}


# --- The lists ---

func _shown() -> Array:
	var trail := league.trail
	var me := league.user_team.id
	var found: Array = []
	if _page == 0:
		found = trail.board().map(func(one: BseRace) -> Recruit: return league.recruit(one.id))
	else:
		found = league.recruits.filter(func(one: Recruit) -> bool:
			match _kind:
				1: return one.is_open() and one.race.is_in(me) and float(one.race.sides[me]["like"]) > 3.0
				2: return one.is_open() and trail.road(me, one.race.region) >= 45.0
				3: return one.is_open() and one.from != ""
				4: return one.race.wavers and one.committed != me
				5: return one.committed == me
			return one.is_open())
	if _position > 0:
		found = found.filter(func(one: Recruit) -> bool: return one.player.position == POSITIONS[_position])
	found.sort_custom(func(a: Recruit, b: Recruit) -> bool: return a.place < b.place)
	return found.slice(0, MOST_ROWS)


func _build_list() -> void:
	var shown := _shown()
	var early := league.trail.before_season()
	var keys: Array = Player.KEYS[POSITIONS[_position]] if _position > 0 else []
	var columns: Array[Dictionary] = [StatTable.col("#", 40, {"tip": "His place in the national ranking"}), StatTable.col("Recruit", 150, {"left": true, "grow": 2.0}), StatTable.col("Pos", 40, {"left": true}), StatTable.col("Stars", 86, {"left": true, "tip": "What the recruiting services think. They can be wrong."})]
	for key: String in keys:
		columns.append(StatTable.col({"offensive_iq": "OIQ", "defensive_iq": "DIQ", "ball_handle": "HNDL", "three_point": "3PT", "perimeter_defense": "PERD", "driving_layup": "LAY", "defensive_rebound": "DREB", "close_shot": "CLSE", "interior_defense": "INTD", "post_control": "POST", "block": "BLK"}[key], 48, {"always": true, "tip": Player.TITLES[key]}))
	if keys.is_empty():
		columns.append(StatTable.col("Best at", 160, {"left": true, "grow": 1.0, "always": true, "tip": "The best of what you know about him. Pick a position to see his four key stats."}))
	columns.append(StatTable.col("Scouted", 78, {"always": true, "tip": "How much you know about him"}))
	columns.append(StatTable.col("From", 100, {"left": true, "grow": 0.8, "always": true, "extra": true}))
	if _page == 0 and not early:
		columns.append(StatTable.col("Week", 70, {"left": true, "tip": "What you do for him every week"}))
	columns.append(StatTable.col("Interest", 124, {"left": true, "tip": "Where you stand with him"}))
	columns.append(StatTable.col("Ahead", 80, {"left": true, "tip": "The school that is first with him now"}))
	if not early:
		columns.append(StatTable.col("List", 86, {"left": true, "tip": "How far he is with choosing"}))
	_table_view = _table(_left, columns)
	_table_view.keeps_selection = true
	_table_view.row_chosen.connect(func(recruit: Recruit) -> void:
		_chosen = recruit
		_show_recruit())
	var rows: Array[StatTable.Row] = []
	for one: Recruit in shown:
		var player := one.player
		var name := {"text": player.full_name(), "sort": player.last_name + player.first_name, "player": player}
		if player.verdict != "" and player.year == 0:
			name.merge({"icon": Icons.verdict(player.verdict, 22), "in_color": true, "tip": "A gem: better than people think" if player.verdict == "gem" else "A bust: not as good as people think"})
		var cells: Array = [one.place, name, player.position, stars(one.race.stars)]
		if keys.is_empty():
			var best := _best_key(player)
			cells.append({"text": "%s  %s" % [ProspectGrade.of(player, best) if player.year == 0 else str(player.rating(best)), Player.TITLES[best]], "sort": key_level(player, best), "color": UiKit.VALUE} if best != "" else {"text": ProspectGrade.HIDDEN, "sort": 0, "color": UiKit.MUTED})
		for key: String in keys:
			var level := key_level(player, key)
			cells.append({"text": ProspectGrade.of(player, key) if player.year == 0 else str(player.rating(key)), "sort": level, "color": UiKit.rating_color(level) if level > 0 else UiKit.MUTED})
		var seen := 1.0 if player.year > 0 else player.scouted
		cells.append({"text": "%d%%" % roundi(seen * 100.0), "sort": seen, "color": UiKit.VALUE if seen > 0.0 else UiKit.MUTED})
		cells.append(player.from_text() if one.from == "" else "%d, %s" % [player.overall(), league.team_by_id(one.from).school])
		if _page == 0 and not early:
			cells.append({"text": LEVELS[one.race.effort] + (" +" if one.race.scouting > 0 else ""), "sort": one.race.effort, "color": UiKit.TEXT if one.race.effort > 0 else UiKit.MUTED})
		cells.append(_outlook_cell(one.race))
		cells.append(_leader_cell(one.race))
		if not early:
			cells.append({"text": _stage(one.race), "sort": one.race.stage + (0.5 if one.race.next_week else 0.0), "color": UiKit.WARNING if one.race.next_week or one.race.wavers else UiKit.TEXT})
		rows.append(StatTable.row(cells, one, _page == 1 and league.trail.mine(one.race)))
	_table_view.set_rows(rows, "Nobody is on your board. Your staff can suggest names, or take some from Find recruits." if _page == 0 else "Nobody like that right now.")
	if _chosen == null or _page == 0 and not _chosen in shown:
		_chosen = shown[0] if not shown.is_empty() else null
	if _chosen in shown:
		_table_view.choose(_chosen)
	_show_recruit()


## The best of his ratings that the user knows, or "".
static func _best_key(player: Player) -> String:
	var best := ""
	for key: String in ProspectGrade.report(player.position) if player.year == 0 else Player.KEYS[player.position]:
		if not ProspectGrade.knows(player, key):
			continue
		if best == "" or key_level(player, key) > key_level(player, best):
			best = key
	return best


static func key_level(player: Player, key: String) -> int:
	return ProspectGrade.level(player, key) if player.year == 0 else player.rating(key)


func _stage(race: BseRace) -> String:
	return "Wavers" if race.wavers else ("Next week" if race.next_week else STAGES[race.stage])


func _outlook_cell(race: BseRace) -> Dictionary:
	var text := league.trail.outlook(race)
	var order := {"Signed": 9, "He said yes": 8, "He wavers": 7, "You lead": 6, "Barely ahead": 5, "Right behind": 4, "Far behind": 3, "Wide open": 2, "No offer yet": 1}
	var at: int = order.get(text, 0)
	var warm := interest(race)
	return {"gauge": warm, "text": text, "sort": at * 10.0 + warm, "tip": text}


## How warm he is towards the user's school, from 0 to 1, next to the school he likes best.
func interest(race: BseRace) -> float:
	var me := league.user_team.id
	if race.stage == BseRace.SIGNED or race.school != "":
		return 1.0 if race.school == me or league.recruit(race.id).committed == me else 0.0
	if not race.is_in(me) or race.sides[me].get("out", false):
		return 0.0
	var top := 30.0
	for id: String in race.sides:
		top = maxf(top, race.sides[id]["like"])
	return clampf(race.sides[me]["like"] / top, 0.0, 1.0)


func _leader_cell(race: BseRace) -> Variant:
	var first := league.trail.leaders(race, 1)
	if first.is_empty():
		return {"text": "Nobody", "sort": "", "color": UiKit.MUTED}
	var team := league.team_by_id(first[0])
	return {"text": "You" if team == league.user_team else team.id, "sort": team.id, "icon": UiKit.team_picture(team), "in_color": true, "color": UiKit.GOOD if team == league.user_team else UiKit.TEXT, "tip": team.school}


# --- One recruit ---

func _do(wrong: String, done: String) -> void:
	if wrong != "":
		UiKit.tell(self, "That isn't possible", wrong)
		refresh()
		return
	if not _told and not league.staff_recruits:
		_told = true
		done += " You run recruiting yourself now."
	changed.emit(done)


func _show_recruit() -> void:
	UiKit.clear(_side)
	if _chosen == null:
		UiKit.paragraph(UiKit.panel(_side, "How it works"), "Before the season you can only scout: every look costs %d points and shows some of his grades at once. From week one every school has %d points a week. Calls and visits win trust, and it helps most to talk about what he cares about. Scouting shows what that is, how good he really is, and whether he is a gem or a bust. Until you do something yourself, your staff does all of it." % [BseRecruiting.LOOK, league.trail.host.points()])
		return
	var one := _chosen
	var player := one.player
	var race := one.race
	var trail := league.trail
	var team := league.user_team
	var box := UiKit.panel(_side)
	var plate := NamePlate.make(box, player.full_name()).with_stars(race.stars)
	plate.mouse_filter = Control.MOUSE_FILTER_STOP
	plate.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	plate.tooltip_text = "Open his card"
	plate.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			player_opened.emit(player))
	var head := UiKit.row(box, 8)
	FaceView.make(head, player, league.team_by_id(one.from), 122, 118, Rect2())
	var facts := GridContainer.new()
	facts.columns = 2
	facts.add_theme_constant_override("h_separation", 10)
	facts.add_theme_constant_override("v_separation", 0)
	facts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	facts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(facts)
	for fact: Array in [["POS", player.position], ["HT", player.height_text()], ["WT", str(player.weight)], ["CLASS", "HS Sr" if player.year == 0 else player.year_text()], ["RANK", "%d" % one.place]]:
		UiKit.label(facts, fact[0], UiKit.BODY)
		UiKit.headline(facts, fact[1], UiKit.TITLE + 1, UiKit.VALUE)
	var taken := race.school if race.school != "" else (one.committed if race.stage == BseRace.SIGNED else "")
	var stamp := Stamp.make(head, "Unsigned" if taken == "" else ("Signed" if race.stage == BseRace.SIGNED else "Committed"), Color("d8352c") if taken != team.id else Color("46b963"))
	stamp.size_flags_horizontal = Control.SIZE_SHRINK_END
	_fact_line(box, "Hometown" if one.from == "" else "Leaving", player.from_text() if one.from == "" else league.team_by_id(one.from).school, UiKit.VALUE)
	_fact_line(box, "Development", player.tier_hint() if player.year == 0 else player.tier_text(), {"gem": UiKit.GOOD, "bust": UiKit.BAD}.get(player.verdict, UiKit.VALUE))
	if player.freak != "":
		UiKit.as_tag(UiKit.label(box, "FREAK ATHLETE: %s" % Freaks.title(player).to_upper(), UiKit.SMALL, UiKit.WARNING))
	if player.verdict != "" and player.year == 0:
		var verdict := UiKit.row(box, 6)
		UiKit.picture(verdict, Icons.verdict(player.verdict, 20), 20)
		UiKit.label(verdict, "Better than people think" if player.verdict == "gem" else "Not as good as people think", UiKit.BODY, UiKit.GOOD if player.verdict == "gem" else UiKit.BAD)
	var early := trail.before_season()
	var open := race.stage != BseRace.SIGNED and one.from != team.id
	if early and open:
		_build_looks(box, one)
	var pages: Array[String] = ["Ratings", "Schools"]
	if open and not early:
		pages.push_front("Your move")
	if not _sheet in pages:
		_sheet = pages[0]
	UiKit.segments(box, pages, pages.find(_sheet), func(index: int) -> void:
		_sheet = pages[index]
		_show_recruit())
	if _sheet == "Your move":
		_build_actions(UiKit.panel(_side, "Your move"), one)
		return
	if _sheet == "Ratings":
		var grades := UiKit.panel_title(box, "Scouting report" if player.year == 0 else "Ratings")
		if player.year == 0:
			UiKit.label(grades, "%d%% known" % roundi(player.scouted * 100.0), UiKit.BODY, UiKit.VALUE)
		grade_list(box, player)
	if race.stage == BseRace.SIGNED:
		UiKit.paragraph(box, "He signed with %s." % league.team_by_id(one.committed).full_name(), UiKit.BODY, UiKit.GOOD if one.committed == team.id else UiKit.MUTED)
	if _sheet == "Ratings":
		return
	_build_race(UiKit.panel(_side, "Who he likes"), race)
	_build_cares(UiKit.panel(_side, "What he wants, and how good you are at it"), race)
	if not race.story.is_empty():
		var story := UiKit.panel(_side, "So far")
		for i in range(race.story.size() - 1, maxi(race.story.size() - 7, -1), -1):
			UiKit.paragraph(story, "Week %d: %s" % [race.story[i][0], race.story[i][1]], UiKit.SMALL, UiKit.TEXT if i == race.story.size() - 1 else UiKit.MUTED)


## His ratings in two columns, each with a check when it is known and a question mark when it is not.
static func grade_list(box: Node, player: Player) -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 1)
	box.add_child(grid)
	for key: String in ProspectGrade.report(player.position):
		var known := ProspectGrade.knows(player, key)
		var line := UiKit.row(grid, 5)
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiKit.short_label(line, Player.TITLES[key], UiKit.BODY).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var letter := UiKit.headline(line, ProspectGrade.of(player, key) if player.year == 0 else str(player.rating(key)), UiKit.TITLE, UiKit.VALUE if known else UiKit.MUTED)
		letter.custom_minimum_size.x = 28
		letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		UiKit.picture(line, Icons.of("check" if known else "lock", 14), 14).modulate = UiKit.GOOD if known else UiKit.MUTED


func _fact_line(box: Node, title: String, value: String, color := UiKit.TEXT) -> void:
	var line := UiKit.row(box, 8)
	UiKit.short_label(line, title, UiKit.BODY, UiKit.MUTED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiKit.label(line, value, UiKit.BODY, color)


func _build_actions(box: VBoxContainer, one: Recruit) -> void:
	var trail := league.trail
	var race := one.race
	var me := league.user_team.id
	var name := one.player.full_name()
	var side: Dictionary = race.sides.get(me, {})
	if side.get("out", false):
		UiKit.paragraph(box, "He has cut you from his list.", UiKit.BODY, UiKit.BAD)
		return
	if one.player.year == 0 and one.player.scouted < 1.0:
		UiKit.caption(box, "Scouting every week   (%s points)" % ", ".join(BseRecruiting.SCOUTING.map(func(row: Array) -> String: return str(row[1]))))
		UiKit.segments(box, LOOKS, race.scouting, func(level: int) -> void: _do(trail.set_scouting(race, level), "%s: scouting %s." % [name, LOOKS[level].to_lower()]))
		var weeks := trail.scouting_weeks(race, race.scouting)
		UiKit.paragraph(box, "You will know everything in %s." % UiKit.plural(weeks, "week") if race.scouting > 0 and weeks > 0 else "More points a week, faster answers.", UiKit.SMALL, UiKit.MUTED)
	UiKit.caption(box, "Every week   (%s points)" % ", ".join(BseRecruiting.LEVELS.map(func(row: Array) -> String: return str(row[1]))))
	UiKit.segments(box, LEVELS, race.effort, func(level: int) -> void: _do(trail.set_effort(race, level), "%s: %s every week." % [name, LEVELS[level].to_lower()]))
	var talk := UiKit.row(box, 8)
	UiKit.label(talk, "Talk about", UiKit.BODY, UiKit.MUTED)
	var topics := Team.TOPICS.keys()
	var choice := UiKit.option(talk, ["The school in general"] + Team.TOPICS.values(), func(index: int) -> void:
		race.pitch = "" if index == 0 else topics[index - 1]
		trail.hands = true
		_do("", "You talk to %s about %s." % [name, "the school in general" if index == 0 else str(Team.TOPICS[topics[index - 1]]).to_lower()]))
	choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choice.select(topics.find(race.pitch) + 1)
	var first := UiKit.row(box, 8)
	var has: bool = side.get("offer", false)
	if race.school != me:
		var offer := _wide(UiKit.button(first, "Withdraw offer" if has else "Offer scholarship", func() -> void: _do(trail.offer(race), "%s %s." % ["You withdrew the offer to" if has else "You offered a scholarship to", name])))
		offer.tooltip_text = "Without an offer he can't choose you."
		if not has:
			offer.theme_type_variation = "MainButton"
	var second := UiKit.row(box, 8)
	var home := _wide(UiKit.button(second, "Home visited" if side.get("home", false) else "Visit his home (%d)" % BseRecruiting.HOME_VISIT, func() -> void: _do(trail.home_visit(race), "You sat at the kitchen table of %s's family." % name)))
	home.disabled = side.get("home", false)
	var day := int(side.get("visit", -1))
	if side.get("visited", false) or day >= 0:
		_wide(UiKit.button(second, "Visited campus" if day < 0 else "Comes %s" % UiKit.date(league, day), func() -> void: pass)).disabled = true
	else:
		var games := (trail.host as CourtDesk).visit_days(6)
		var invite := UiKit.option(second, ["Invite to a game (%d)" % BseRecruiting.CAMPUS_VISIT] + games.map(func(fixture: Fixture) -> String: return "%s, %s%s" % [UiKit.date(league, fixture.day), fixture.away.ranked_name(), "  (%d coming)" % trail.guests(fixture.day).size() if not trail.guests(fixture.day).is_empty() else ""]), func(index: int) -> void:
			if index > 0:
				_do(trail.invite(race, games[index - 1].day), "%s is coming to campus." % name))
		invite.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		invite.clip_text = true
		invite.disabled = games.is_empty() or trail.visits_left <= 0
		invite.tooltip_text = "He watches a home game. Winning it helps, most of all against a ranked team. Guests at the same position don't like each other's company."
	if has:
		var deal: float = side.get("money", 0.0)
		var step := 50.0
		var line := UiKit.row(box, 8)
		UiKit.label(line, "Sponsor deal", UiKit.BODY, UiKit.MUTED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiKit.button(line, "-", func() -> void: _do(trail.set_money(race, maxf(deal - step, 0.0)), "The deal for %s is %s a year." % [name, money(maxf(deal - step, 0.0))])).disabled = deal <= 0.0
		UiKit.headline(line, money(deal), UiKit.TITLE + 1)
		UiKit.button(line, "+", func() -> void: _do(trail.set_money(race, deal + step), "The deal for %s is %s a year." % [name, money(deal + step)]))
		if trail.knows_price(race) and deal < race.asks:
			UiKit.button(line, "Pay what he asks: %s" % money(race.asks), func() -> void: _do(trail.set_money(race, race.asks), "The deal for %s is %s a year." % [name, money(race.asks)]))
		elif not trail.knows_price(race):
			UiKit.paragraph(box, "Scout him to find out what he asks for.", UiKit.SMALL, UiKit.MUTED)
		var promise := UiKit.button(box, "Playing time promised" if side.get("promise", false) else "Promise playing time", func() -> void: _do(trail.promise(race), "You promised %s that he plays." % name))
		promise.disabled = side.get("promise", false)
		promise.tooltip_text = "At least 12 minutes a game next season. Break it and he may leave, and other recruits hear about it."


## Before the season: only scouting, and who is on the board.
func _build_looks(box: VBoxContainer, one: Recruit) -> void:
	var trail := league.trail
	var race := one.race
	var name := one.player.full_name()
	var listed := trail.mine(race)
	var row := UiKit.row(box, 8)
	if one.player.year == 0 and one.player.scouted < 1.0:
		var enough := trail.looks_left() >= BseRecruiting.LOOK
		var look := _wide(UiKit.main_button(row, "Take a look (%d points)" % BseRecruiting.LOOK if enough else "No points left", func() -> void: _do(trail.look(race), "You had a look at %s." % name)))
		look.disabled = not enough
		look.tooltip_text = "Shows some of his grades at once. Calls, offers and visits open in week one."
	_wide(UiKit.button(row, "Off your board" if listed else "On your board", func() -> void: _do(trail.put(race, not listed), "%s is %s your board." % [name, "off" if listed else "on"]))).tooltip_text = "Your board is the list you work with once the season starts."


static func _wide(button: Button) -> Button:
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return button


func _build_cares(box: VBoxContainer, race: BseRace) -> void:
	var trail := league.trail
	var desk: CourtDesk = trail.host
	var me := league.user_team.id
	var seen := trail.seen_cares(race)
	for topic: String in seen + Team.TOPICS.keys().filter(func(key: String) -> bool: return not key in seen):
		var known := topic in seen
		var row := UiKit.row(box, 8)
		UiKit.short_label(row, Team.TOPICS[topic], UiKit.BODY, UiKit.TEXT if known else UiKit.MUTED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var much := clampi(ceili(float(race.cares[topic]) / 0.09), 1, 4) if known else 0
		UiKit.label(row, "●".repeat(much) + "○".repeat(4 - much) if known else "?", UiKit.SMALL, UiKit.ACCENT if known else UiKit.MUTED).tooltip_text = "How much he cares about it"
		var value := desk.seen_grade(race, me, topic)
		var letter := UiKit.headline(row, Recruiting.letter(value), UiKit.TITLE, UiKit.rating_color(roundi(40 + value * 0.55)))
		letter.custom_minimum_size.x = 34
		letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var breaks := trail.knows_breaker(race) and trail.breaks(race, me)
	_fact_line(box, "A must for him", ("Nothing" if race.breaker == "" else Team.TOPICS[race.breaker]) if trail.knows_breaker(race) else "Not known yet", UiKit.BAD if breaks else UiKit.TEXT)
	_fact_line(box, "How he decides", BseRecruiting.MANNERS[race.manner][0] if trail.knows_manner(race) else "Not known yet")
	var friend := trail.race(race.friend)
	_fact_line(box, "Friend", ("None" if friend == null else desk.name_of(friend)) if trail.host.known(race) >= 0.35 else "Not known yet")
	_fact_line(box, "Your name in %s" % BseStates.full(race.region), BseRecruiting.road_name(trail.road(me, race.region)))


func _build_race(box: VBoxContainer, race: BseRace) -> void:
	var trail := league.trail
	var me := league.user_team.id
	var list := trail.leaders(race, 6)
	if race.is_in(me) and not me in list:
		list.append(me)
	if list.is_empty():
		UiKit.paragraph(box, "No school has caught his eye yet.", UiKit.SMALL, UiKit.MUTED)
		return
	var top := 30.0
	for id: String in list:
		top = maxf(top, race.sides[id]["like"])
	for id: String in list:
		var team := league.team_by_id(id)
		var side: Dictionary = race.sides[id]
		var row := UiKit.row(box, 6)
		_team_link(row, team, team.school)
		if not side["offer"]:
			UiKit.label(row, "no offer", UiKit.TINY, UiKit.MUTED)
		var chance := trail.forecast(race, id)
		if race.school == id:
			UiKit.label(row, "said yes", UiKit.SMALL, UiKit.GOOD)
		elif chance >= 0:
			UiKit.headline(row, "%d%%" % chance, UiKit.TITLE).tooltip_text = "What insiders expect"
		Meter.make(box, side["like"], top, UiKit.TEAM_MARK if id == me else UiKit.MUTED, 8)


# --- Battles ---

func _build_battles() -> void:
	var trail := league.trail
	var hot := trail.races.filter(func(one: BseRace) -> bool: return (one.is_open() and one.stage >= BseRace.TOP_5 or one.wavers) and (one.place <= 60 or trail.mine(one)))
	var worth := func(one: BseRace) -> float: return (200.0 if trail.mine(one) else 0.0) + (100.0 if one.next_week or one.wavers else 0.0) - one.place * 0.5
	hot.sort_custom(func(a: BseRace, b: BseRace) -> bool: return worth.call(a) > worth.call(b))
	var table := _table(_left, [StatTable.col("#", 40), StatTable.col("Recruit", 150, {"left": true, "grow": 2.0}), StatTable.col("Pos", 40, {"left": true}), StatTable.col("Stars", 86, {"left": true}), StatTable.col("Ahead", 110, {"left": true, "grow": 1.0}), StatTable.col("Behind", 110, {"left": true, "grow": 1.0}), StatTable.col("Third", 110, {"left": true, "grow": 1.0, "extra": true}), StatTable.col("When", 92, {"left": true})])
	table.row_chosen.connect(func(one: Recruit) -> void:
		_chosen = one
		_page = 1
		_kind = 0
		_kinds.select(0)
		refresh())
	var rows: Array[StatTable.Row] = []
	for race: BseRace in hot:
		var one := league.recruit(race.id)
		var cells: Array = [race.place, {"text": one.player.full_name(), "sort": one.player.last_name, "player": one.player}, race.position, stars(race.stars)]
		var first := trail.leaders(race, 3)
		for i in 3:
			var team := league.team_by_id(first[i]) if i < first.size() else null
			cells.append({"text": team.school, "icon": UiKit.team_picture(team), "in_color": true, "color": UiKit.GOOD if team == league.user_team else UiKit.TEXT} if team else null)
		cells.append({"text": _stage(race), "sort": race.stage, "color": UiKit.WARNING if race.next_week or race.wavers else UiKit.TEXT})
		rows.append(StatTable.row(cells, one, trail.mine(race)))
	table.set_rows(rows, "The big names keep their lists open. Battles start when they cut them.")
	UiKit.clear(_side)
	var news := UiKit.panel(_side, "Recruiting news")
	if league.wire.is_empty():
		UiKit.paragraph(news, "Nothing yet.", UiKit.BODY, UiKit.MUTED)
	for entry: Dictionary in league.wire.slice(0, 24):
		var line := UiKit.row(news, 8)
		var team := league.team_by_id(entry["team"])
		var picture := UiKit.picture(line, UiKit.team_picture(team) if team else null, 22)
		picture.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		UiKit.paragraph(line, entry["text"], UiKit.SMALL, UiKit.TEXT if team == league.user_team else UiKit.MUTED).size_flags_horizontal = Control.SIZE_EXPAND_FILL


# --- Pipelines ---

func _build_states() -> void:
	var trail := league.trail
	var me := league.user_team.id
	if _state == "":
		_state = league.user_team.state
	var box := UiKit.panel(_left, "Where the talent is")
	(box.get_parent() as Control).size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UiKit.label(box, "Brighter blue is a better name for your school, a bigger ball is more talent. Click a state.", UiKit.SMALL, UiKit.MUTED)
	var map := RegionMap.make(box)
	map.show_trail(trail, _state)
	map.chosen.connect(func(state: String) -> void:
		_state = state
		refresh())
	var foot := UiKit.row(box, 14)
	var works := _state in trail.regions
	UiKit.headline(foot, BseStates.full(_state), UiKit.HEADING)
	UiKit.label(foot, "%s. %s" % [BseRecruiting.road_name(trail.road(me, _state)), "Your staff works here." if works else "A better name here helps every year."], UiKit.BODY, UiKit.MUTED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var button := UiKit.button(foot, "Stop working here" if works else "Work this state (%d a week)" % BseRecruiting.REGION_WORK, func() -> void: _do(trail.toggle_region(_state), "Your staff %s in %s." % ["stops working" if works else "makes friends", BseStates.full(_state)]))
	if not works:
		button.theme_type_variation = "MainButton"
	UiKit.clear(_side)
	var side := UiKit.panel(_side, "Your name around the country")
	var good := {}
	for one in trail.races:
		if one.is_open() and one.stars >= 4:
			good[one.region] = int(good.get(one.region, 0)) + 1
	var order := BseStates.ALL.keys()
	order.sort_custom(func(a: String, b: String) -> bool: return trail.road(me, a) > trail.road(me, b))
	for state: String in order.slice(0, 16):
		var line := UiKit.row(side, 8)
		UiKit.shorten_to(_wide(UiKit.link(line, BseStates.full(state), func() -> void:
			_state = state
			refresh())), state)
		UiKit.label(line, "%d good" % good[state] if good.has(state) else "", UiKit.SMALL, UiKit.WARNING).tooltip_text = "Open recruits with four or five stars"
		UiKit.label(line, BseRecruiting.road_name(trail.road(me, state)) + (", staff there" if state in trail.regions else ""), UiKit.SMALL, UiKit.GOOD if state in trail.regions else UiKit.MUTED)
		Meter.make(side, trail.road(me, state), 100.0, UiKit.TEAM_MARK, 6)


# --- Classes ---

func _build_classes() -> void:
	var trail := league.trail
	var ranking := trail.class_ranking().filter(func(row: Array) -> bool: return row[2] > 0)
	var table := _table(_left, [StatTable.col("#", 44), StatTable.col("School", 160, {"left": true, "grow": 2.0}), StatTable.col("Players", 66), StatTable.col("5 stars", 66), StatTable.col("4 stars up", 80), StatTable.col("Known for", 170, {"left": true, "grow": 1.0})])
	table.keeps_selection = true
	table.row_chosen.connect(func(id: String) -> void:
		_school = id
		_show_class(ranking))
	var rows: Array[StatTable.Row] = []
	for i in ranking.size():
		var id: String = ranking[i][0]
		var team := league.team_by_id(id)
		var signed := trail.class_of(id)
		rows.append(StatTable.row([i + 1, {"text": team.school, "sort": team.school, "icon": UiKit.team_picture(team), "in_color": true}, signed.size(), signed.filter(func(one: BseRace) -> bool: return one.stars >= 5).size(), signed.filter(func(one: BseRace) -> bool: return one.stars >= 4).size(), BseRecruiting.HABITS[BseRecruiting.habit(id)][0]], id, team == league.user_team))
	table.set_rows(rows, "Nobody has chosen a school yet.")
	if _school == "":
		_school = league.user_team.id
	table.choose(_school)
	_show_class(ranking)


func _show_class(ranking: Array) -> void:
	UiKit.clear(_side)
	var trail := league.trail
	var at := ranking.map(func(row: Array) -> String: return row[0]).find(_school)
	var box := UiKit.panel(_side, league.team_by_id(_school).school + (", number %d" % (at + 1) if at >= 0 else ""))
	var signed := trail.class_of(_school).duplicate()
	signed.sort_custom(func(a: BseRace, b: BseRace) -> bool: return a.place < b.place)
	if signed.is_empty():
		UiKit.paragraph(box, "Nobody has said yes yet.", UiKit.BODY, UiKit.MUTED)
	for race: BseRace in signed:
		var one := league.recruit(race.id)
		var line := UiKit.row(box, 8)
		UiKit.label(line, race.position, UiKit.BODY, UiKit.MUTED).custom_minimum_size.x = 30
		_player_link(line, one.player).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiKit.label(line, "wavers" if race.wavers else ("transfer" if race.from != "" else ""), UiKit.SMALL, UiKit.WARNING if race.wavers else UiKit.MUTED)
		UiKit.label(line, "★".repeat(race.stars), UiKit.SMALL, UiKit.WARNING)
	if not trail.record.is_empty():
		var past := UiKit.panel(_side, "Your classes")
		for entry: Dictionary in trail.record.slice(0, 10):
			_fact_line(past, league.season_text(entry["year"]), "#%d, %s" % [entry["place"], UiKit.plural(entry["signed"], "player")])
