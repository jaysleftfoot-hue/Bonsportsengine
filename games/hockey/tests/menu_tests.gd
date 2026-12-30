extends "res://tests/test_base.gd"
## Checks that the menus stay readable: bars, labels that get shorter instead of being cut off, and the strip of
## screens. Run from the project folder with:
##   godot --headless --path . --script res://tests/menu_tests.gd
## Add -- bars, labels, tiles, strip, colors, options, table, broadcast, headshots, figures, main_menu or trade_bar to run only that part.

var _stage: Control


func _initialize() -> void:
	# The window has to be there before anything can be put in it.
	await process_frame
	root.size = UiKit.SMALLEST
	root.content_scale_size = UiKit.SMALLEST
	await process_frame
	_stage = Control.new()
	_stage.theme = UiKit.make_theme()
	root.add_child(_stage)
	_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var parts := {"bars": _test_bars, "labels": _test_labels, "tiles": _test_tiles, "strip": _test_strip, "colors": _test_colors, "options": _test_options, "table": _test_table, "broadcast": _test_broadcast, "headshots": _test_headshots, "figures": _test_figures, "main_menu": _test_main_menu, "trade_bar": _test_trade_bar}
	var wanted := OS.get_cmdline_user_args()
	for part in wanted:
		_check(parts.has(part), "there is a part called %s" % part)
	for part: String in parts:
		if wanted.is_empty() or part in wanted:
			await (parts[part] as Callable).call()
	_finish()


func _frames(count := 3) -> void:
	for i in count:
		await process_frame


## A player's ratings: a bar and a number for each, with the mark for what is usual, and "?" for what isn't known.
func _test_bars() -> void:
	var league := _new_league()
	var player: Player = league.teams[0].roster[0]
	var box := UiKit.column(_stage)
	var usual := Attributes.usual(league, player.position)
	Attributes.build(box, player, usual)
	var meters := box.find_children("*", "Meter", true, false)
	var keys: Array = Attributes.order(player)
	_check(meters.size() == keys.size(), "every rating has a bar")
	var right := true
	for i in meters.size():
		var meter: Meter = meters[i]
		right = right and is_equal_approx(meter.value, roundi(player.rating(keys[i]))) and is_equal_approx(meter.mark, usual[keys[i]]) and meter.color == UiKit.rating_color(roundi(player.rating(keys[i])))
	_check(right, "the bars show his ratings in their colors, with the mark at what is usual")
	await _frames()
	var numbers := box.find_children("*", "Label", true, false).filter(func(label: Label) -> bool: return label.text.is_valid_int())
	var ends := {}
	for label: Label in numbers:
		ends[roundi(label.get_global_rect().end.x)] = true
	_check(numbers.size() == keys.size() and ends.size() == 1, "the numbers end in one line")
	_check((box.get_child(0) as Control).size.y <= 24.5, "a row is no taller than asked for, %.1f" % (box.get_child(0) as Control).size.y)
	UiKit.clear(box)
	var prospect: Player = league.draft.prospects[0]
	Attributes.build(box, prospect, usual, 24, true)
	var unknown := box.find_children("*", "Label", true, false).filter(func(label: Label) -> bool: return label.text == "?")
	var empty := box.find_children("*", "Meter", true, false).filter(func(meter: Meter) -> bool: return meter.value == 0.0)
	_check(not unknown.is_empty() and unknown.size() == empty.size(), "ratings the scouts don't know are a \"?\" and an empty bar")
	box.queue_free()


func _test_labels() -> void:
	var row := UiKit.row(_stage, 0)
	row.size = Vector2(300, 30)
	var words := UiKit.shorten_label(UiKit.short_label(row, "RIGHT DEFENSE", UiKit.TINY), "RD")
	await _frames()
	_check(words.text == "RIGHT DEFENSE", "a label with room keeps its text")
	row.size.x = 40
	await _frames()
	_check(words.text == "RD", "without room it shows the short one, not dots")
	row.size.x = 300
	await _frames()
	_check(words.text == "RIGHT DEFENSE", "and the long one again when there is room")
	row.queue_free()
	row = UiKit.row(_stage, 0)
	var font := UiKit.label_font
	row.size = Vector2(font.get_string_size("LEFT DEFENSE", HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.TINY).x + 2, 30)
	var left := UiKit.short_label(row, "LEFT DEFENSE", UiKit.TINY)
	left.add_theme_font_override("font", font)
	UiKit.shorten_label(left, "LD", "RIGHT DEFENSE")
	await _frames()
	_check(left.text == "LD", "labels that belong together get short together")
	row.queue_free()
	row = UiKit.row(_stage, 0)
	row.size = Vector2(60, 30)
	var link := UiKit.link(row, "Sidewinders", func() -> void: pass, UiKit.TITLE)
	UiKit.fit_text(link, UiKit.TINY)
	await _frames()
	var letters := link.get_theme_font_size("font_size")
	_check(letters < UiKit.TITLE and letters >= UiKit.TINY, "a name that doesn't fit gets smaller letters, %d" % letters)
	_check(letters == UiKit.TINY or link.get_theme_font("font").get_string_size(link.text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x <= link.size.x, "and then fits")
	row.queue_free()


func _test_tiles() -> void:
	var font := UiKit.head_font
	var whole := TeamTile._fitted("Rigs", font, 20, 200.0)
	var cut := TeamTile._fitted("Juggernauts of the North", font, 20, 80.0)
	_check(whole == "Rigs", "a name that fits is left alone")
	_check(cut.ends_with("…") and font.get_string_size(cut, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x <= 80.0, "a name that doesn't ends in dots and fits: %s" % cut)
	var league := _new_league()
	var grid := GridContainer.new()
	grid.columns = 5
	_stage.add_child(grid)
	grid.size = Vector2(880, 400)
	for team in league.teams:
		TeamTile.make(grid, team, func() -> void: pass)
	await _frames()
	var tile: TeamTile = grid.get_child(0)
	var room := 100.0
	var letters := tile._name_size(room)
	var fits := true
	for team in league.teams:
		fits = fits and (letters == UiKit.SMALL or font.get_string_size(team.name.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x <= room)
	_check(fits and letters <= UiKit.HEADING, "every team's name is written in the same size, %d, and fits" % letters)
	grid.queue_free()


## At the smallest window every screen's button is inside the strip, also when a mod adds screens.
func _test_strip() -> void:
	var league := _new_league()
	Owner.hire(league, league.teams[0])
	for extra in 2:
		if extra == 1:
			HubScreen.SCREENS["Other leagues"]["Scouting trips"] = [HistoryTab, "history"]
		_stage.theme = UiKit.make_theme(league.user_team)
		var hub := HubScreen.new()
		hub.league = league
		_stage.add_child(hub)
		hub.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		await _frames(5)
		print("      window ", root.size, ", strip ", (hub._nav["Home"] as Control).get_parent().get_parent().size.x, " wide for ", (hub._nav["Home"] as Control).get_parent().size.x)
		var last: Button = hub._nav[hub._nav.keys()[-1]]
		var area: Control = last.get_parent().get_parent()
		_check(last.get_global_rect().end.x <= area.get_global_rect().end.x + 0.5, "the last screen, %s, isn't cut off%s (%s)" % [last.text, " with one more screen" if extra == 1 else "", last.theme_type_variation])
		hub.queue_free()
		await _frames(2)
	HubScreen.SCREENS["Other leagues"].erase("Scouting trips")
	HubScreen.SCREENS["Other leagues"].erase("Hall of fame")


## The accents come from both colors of the team. Whatever those are, everything on them must be readable.
func _test_colors() -> void:
	var league := LeagueLoader.new().load_pack(LeagueLoader.DEFAULT_PACK, 1)
	var worst := {"heading": 99.0, "line on plate": 99.0, "line on panel": 99.0, "row": 99.0, "rating on row": 99.0, "focus": 99.0, "plate on page": 99.0, "block": 99.0, "block on row": 99.0, "bar": 99.0, "bar edge": 99.0, "chip": 99.0, "color on bar": 99.0}
	for team in league.teams:
		UiKit.make_theme(team)
		var plate := UiKit.head_plate()
		worst["heading"] = minf(worst["heading"], Palette.contrast(Palette.ink_on(plate), plate))
		worst["line on plate"] = minf(worst["line on plate"], Palette.contrast(UiKit.TEAM_SECOND, plate))
		worst["line on panel"] = minf(worst["line on panel"], Palette.contrast(UiKit.TEAM_SECOND, UiKit.PANEL))
		worst["plate on page"] = minf(worst["plate on page"], Palette.contrast(plate, UiKit.PANEL))
		worst["focus"] = minf(worst["focus"], Palette.contrast(UiKit.TEAM_FOCUS, UiKit.PANEL))
		# The block behind the column that matters, and the light bar of the pointed row.
		worst["block"] = minf(worst["block"], Palette.contrast(Palette.ink_on(UiKit.block_plate()), UiKit.block_plate()))
		worst["block on row"] = minf(worst["block on row"], Palette.contrast(UiKit.block_plate(), UiKit.STRIPE))
		worst["bar"] = minf(worst["bar"], Palette.contrast(UiKit.BACKGROUND, UiKit.TEXT))
		worst["bar edge"] = minf(worst["bar edge"], Palette.contrast(UiKit.TEAM_PLATE, UiKit.TEXT))
		for rating: int in [45, 60, 70, 80, 95]:
			worst["chip"] = minf(worst["chip"], Palette.contrast(UiKit.rating_color(rating), UiKit.PANEL.lerp(UiKit.rating_color(rating), 0.26)))
			worst["color on bar"] = minf(worst["color on bar"], Palette.contrast(UiKit.rating_color(rating).darkened(0.5), UiKit.TEXT))
		for strength: float in [0.45, 0.62]:
			worst["row"] = minf(worst["row"], Palette.contrast(UiKit.TEXT, UiKit.row_plate(strength)))
			for rating: int in [45, 60, 70, 80, 95]:
				worst["rating on row"] = minf(worst["rating on row"], Palette.contrast(UiKit.rating_color(rating), UiKit.row_plate(strength)))
	_check(worst["heading"] >= 4.5, "table headings can be read on every team's plate (worst %.1f)" % worst["heading"])
	_check(worst["line on plate"] >= 1.9 and worst["line on panel"] >= 1.9, "the second color shows on the plate and on a panel (worst %.1f and %.1f)" % [worst["line on plate"], worst["line on panel"]])
	_check(worst["plate on page"] >= 1.3, "a dark team's plate still stands out from the page (worst %.2f)" % worst["plate on page"])
	_check(worst["row"] >= 5.5, "white can be read on a chosen row (worst %.1f)" % worst["row"])
	_check(worst["rating on row"] >= 3.0, "rating colors can be read on a chosen row (worst %.1f)" % worst["rating on row"])
	_check(worst["block"] >= 4.5, "figures can be read on every team's block (worst %.1f)" % worst["block"])
	_check(worst["block on row"] >= 1.45, "and the block stands out from a row (worst %.2f)" % worst["block on row"])
	_check(worst["bar"] >= 7.0 and worst["bar edge"] >= 1.5, "dark writing can be read on the light bar, and the team's edge shows on it (worst %.1f and %.1f)" % [worst["bar"], worst["bar edge"]])
	_check(worst["chip"] >= 3.0, "a rating can be read on its chip, which is the same on the light bar (worst %.1f)" % worst["chip"])
	_check(worst["color on bar"] >= 3.0, "colored figures are deepened enough for the light bar (worst %.1f)" % worst["color on bar"])
	_check(worst["focus"] >= 4.5, "the keyboard frame shows on a panel (worst %.1f)" % worst["focus"])
	var before := UiKit.rating_color(80)
	UiKit.make_theme(league.teams[27])
	_check(UiKit.rating_color(80) == before, "rating colors don't change with the team")
	UiKit.make_theme()


func _test_options() -> void:
	var box := UiKit.column(_stage)
	box.size = Vector2(600, 400)
	var got := [-1, false, 0]
	var size := OptionRow.choice(box, "Size", ["Small", "Normal", "Large"], 1, func(index: int) -> void: got[0] = index, "How big.")
	var motion := OptionRow.toggle(box, "Motion", false, func(on: bool) -> void: got[1] = on, func() -> String: return "now %s" % got[1])
	var folder := OptionRow.action(box, "Folder", func() -> void: got[2] += 1, "Opens it.")
	var board := OptionRow.explainer(box)
	await _frames()
	size.step(1)
	_check(got[0] == 2 and size.chosen == 2, "a step forward picks the next value")
	size.step(1)
	_check(got[0] == 0, "after the last value comes the first")
	size.step(-1)
	_check(got[0] == 2, "and before the first the last")
	motion.step(1)
	_check(got[1] == true and motion.chosen == 1, "a switch goes on")
	_check((board.get_meta("words") as Label).text == "now true" and (board.get_meta("title") as Label).text == "MOTION", "the explainer tells about the line that was changed, with its newest text")
	folder.step(1)
	_check(got[2] == 1 and folder.chosen == 0, "an action is called and keeps its text")
	size.grab_focus()
	_check((board.get_meta("words") as Label).text == "How big.", "the line the keyboard is on is explained")
	_check(size.size.y >= OptionRow.TALL and size.size.x >= 590, "a line is tall and as wide as its list (%s)" % size.size)
	box.queue_free()
	await _frames()


func _test_table() -> void:
	var league := LeagueLoader.new().load_pack(LeagueLoader.DEFAULT_PACK, 1)
	var team := league.teams[0]
	var box := UiKit.column(_stage)
	box.size = Vector2(700, 400)
	var table := StatTable.make(box, [StatTable.col("Player", 200, {"left": true, "grow": 1}), StatTable.col("OVR", 60, {"kind": "rating"})] as Array[Dictionary])
	table.fills = false
	var rows: Array[StatTable.Row] = []
	for player in team.roster:
		rows.append(StatTable.row([StatTable.name_cell(player), player.overall()], player))
	table.set_rows(rows)
	await _frames()
	_check(table.row_rect(team.roster[1]).size.y == StatTable.ROW and StatTable.ROW >= 32.0, "rows are tall enough for a picture")
	await _test_groups(team)
	_check(table._pictured(rows[0].cells[0]) == team.roster[0], "a row about a player has his picture")
	_check(table._pictured(rows[0].cells[1]) == null, "a number has none")
	table.portraits = false
	_check(table._pictured(rows[0].cells[0]) == null, "a table can go without pictures")
	await create_timer(0.4).timeout
	table.queue_redraw()
	await _frames()
	_check(table._asked.size() <= StatTable.AT_ONCE, "only a few pictures are asked for at a time (%d of %d rows)" % [table._asked.size(), rows.size()])
	table.sort_by(1)
	_check((table.shown_data()[0] as Player).overall() >= (table.shown_data()[-1] as Player).overall(), "sorting still works")
	box.queue_free()
	await _frames()


## Groups of columns that take turns, slim headings, capitals and the figures.
func _test_groups(team: Team) -> void:
	var box := UiKit.column(_stage)
	box.position = Vector2(0, 300)
	box.size = Vector2(620, 300)
	var columns: Array[Dictionary] = [StatTable.col("Player", 150, {"left": true, "grow": 1}), StatTable.col("OVR", 50, {"kind": "rating"})]
	for title: String in ["Age", "Salary", "Years", "GP", "G", "A", "PTS", "SV%"]:
		columns.append(StatTable.col(title, 50))
	var table := StatTable.make(box, columns)
	table.fills = false
	table.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var rows: Array[StatTable.Row] = [StatTable.heading("SKATERS")]
	for player in team.roster.slice(0, 5):
		rows.append(StatTable.row([StatTable.name_cell(player), player.overall(), player.age, "$1.00M", 2, 10, 3, 4, 7, ""], player))
	table.set_rows(rows)
	StatTable.page = "STATS"
	table._fit()
	await _frames()
	var shown := func() -> Array:
		var titles := []
		for i in columns.size():
			if table._widths[i] > 0.0:
				titles.append(columns[i]["title"])
		return titles
	_check(table._paged and str(table._groups) == str(["INFO", "STATS", "GOALIES"]), "a table too narrow for all its figures shows them in groups: %s" % [table._groups])
	_check(shown.call() == ["Player", "OVR", "GP", "G", "A", "PTS"], "the stats group shows the skaters' stats: %s" % [shown.call()])
	_check(table._pager.size.x > 40 and table._pager.end.x <= table.size.x, "the switch is in the heading (%s)" % table._pager)
	# A real press of the mouse on the switch.
	for pressed: bool in [true, false]:
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = pressed
		press.position = table.get_global_rect().position + table._pager.get_center()
		press.global_position = press.position
		root.push_input(press)
		await _frames(2)
	_check(StatTable.page == "GOALIES" and shown.call() == ["Player", "OVR", "GP", "SV%"], "a press on the switch shows the goalies' group: %s %s" % [StatTable.page, shown.call()])
	_check(table._sort_column == -1, "and does not sort the table")
	table.grab_focus()
	for code: Key in [KEY_E, KEY_Q, KEY_E]:
		var key := InputEventKey.new()
		key.keycode = code
		key.pressed = true
		root.push_input(key)
		await _frames(2)
	_check(StatTable.page == "INFO" and shown.call() == ["Player", "OVR", "Age", "Salary", "Years"], "E and Q turn the groups with the keyboard: %s %s" % [StatTable.page, shown.call()])
	box.size.x = 1200
	await _frames()
	_check(not table._paged and shown.call().size() == columns.size(), "with room for everything nothing is hidden")
	_check(is_equal_approx(table.row_rect(team.roster[0]).position.y, StatTable.HEADER + StatTable.HEADING_ROW) and StatTable.HEADING_ROW < StatTable.ROW, "a heading between rows is slimmer than a row")
	_check(table._key_column() == 8, "the points get the team's block")
	table.sort_by(4, true)
	_check(table._key_column() == 4, "and the sorted column takes it over")
	StatTable.page = "STATS"
	# Ratings: skaters and goalies take turns when the window is small, so that names keep their room.
	var ratings := StatTable.make(box, [StatTable.col("Player", 150, {"left": true, "grow": 3.0}), StatTable.col("OVR", 50), StatTable.col("Shooting", 300), StatTable.col("Reflexes", 300), StatTable.col("SEN", 48)])
	box.size.x = 700
	ratings.size.x = 700
	ratings._fit()
	var titles := ratings._columns.filter(func(column: Dictionary) -> bool: return ratings._widths[ratings._columns.find(column)] > 0.0).map(func(column: Dictionary) -> String: return column["title"])
	_check(ratings._paged and titles == ["Player", "OVR", "Shooting", "SEN"], "ratings open on the skaters' and leave the goalies' out when there is no room: %s" % [titles])
	# Whoever looks at the goalies' columns finds the goalies at the top of each list.
	var lists: Array[StatTable.Row] = []
	for list: Array in [team.roster, team.reserves]:
		lists.append(StatTable.heading("LIST"))
		for player: Player in list:
			lists.append(StatTable.row([StatTable.name_cell(player), player.overall(), 1, 1, 1], player))
	ratings.set_rows(lists)
	var goalies := team.roster.filter(func(player: Player) -> bool: return player.is_goalie())
	var usual := team.roster + team.reserves
	StatTable.page = "GOALIES"
	ratings._fit()
	var top := ratings.shown_data()
	_check(goalies.size() >= 2 and top.slice(0, goalies.size()) == goalies and top.size() == usual.size() and top.slice(0, team.roster.size()).all(func(player: Player) -> bool: return player in team.roster), "the goalies' group has the %d goalies at the top, and everyone under his own heading" % goalies.size())
	ratings.sort_by(1)
	top = ratings.shown_data()
	_check(top[0].is_goalie() and top[1].is_goalie() and top[0].overall() >= top[1].overall() and top[goalies.size()].overall() >= top[goalies.size() + 1].overall(), "also when sorted, best goalie first")
	ratings._sort_column = -1
	StatTable.page = "RATINGS"
	ratings._fit()
	_check(ratings.shown_data() == usual, "the skaters' group has the usual order again")
	# All ratings at once are too much to read, however wide the window is. 
	ratings.always_pages = true
	ratings.size.x = 3000
	ratings._fit()
	_check(ratings._paged, "the ratings take turns in a wide window too")
	StatTable.page = "STATS"
	ratings.queue_free()
	# Names in capitals keep their accents, and the type has them.
	var capitals := "Řezníček Šťastný Leppänen".to_upper()
	var missing := ""
	for i in capitals.length():
		if not UiKit.head_font.has_char(capitals.unicode_at(i)):
			missing += capitals[i]
	_check(capitals == "ŘEZNÍČEK ŠŤASTNÝ LEPPÄNEN" and missing == "", "names in capitals keep their accents (%s, missing \"%s\")" % [capitals, missing])
	# The figures' face has every sign a figure needs, and its digits are all as wide as each other.
	var face := (UiKit.figure_font as FontVariation).base_font
	var absent := ""
	for sign: String in "0123456789.:-%$+MK".split(""):
		if not face.has_char(sign.unicode_at(0)):
			absent += sign
	_check(face.resource_path.get_file() == "FjallaOne-Regular.ttf" and absent == "", "the figures are in %s, which has every sign they need (missing \"%s\")" % [face.resource_path.get_file(), absent])
	var widths := {}
	for digit in 10:
		widths[UiKit.figure_font.get_string_size(str(digit), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.figure_fit(StatTable.FIGURE)).x] = true
	_check(widths.size() == 1, "the digits of the figures are all as wide as each other (%s)" % [widths.keys()])
	for text: String in ["99", "100"]:
		_check(UiKit.figure_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.figure_fit(StatTable.CHIP)).x <= StatTable.CHIP * 2.3 - 4, "%s fits in the chip of an overall" % text)
	box.queue_free()


## The look of the tables on the cards of the Lines page, on the start screen and in the headings: names are
## capitals in the heavy narrow type, and at the smallest window nothing is cut off.
func _test_broadcast() -> void:
	var league := _new_league()
	Owner.hire(league, league.teams[4])
	_stage.theme = UiKit.make_theme(league.user_team)
	var hub := HubScreen.new()
	hub.league = league
	hub.first_tab = "Lines"
	_stage.add_child(hub)
	hub.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await _frames(8)
	var lines: LinesTab = hub._tabs["Lines"]
	var cards := lines.find_children("*", "Button", true, false).filter(func(card: Button) -> bool: return card.custom_minimum_size.y == LinesTab.CARD_HEIGHT and card.get_child_count() > 0)
	var named := 0
	var detailed := 0
	for card: Button in cards:
		var words := card.find_children("*", "Label", true, false)
		named += 1 if words.any(func(label: Label) -> bool: return label.uppercase and label.get_theme_font("font") == UiKit.head_font and label.text.contains(". ")) else 0
		detailed += 1 if words.filter(func(label: Label) -> bool: return label.get_theme_font("font") == UiKit.number_font and label.get_theme_font_size("font_size") == UiKit.SMALL).size() == 2 else 0
	_check(cards.size() == 19 and named == cards.size(), "every card on Lines has its player's name in capitals in the type of the tables (%d of %d)" % [named, cards.size()])
	_check(detailed == cards.size(), "and two lines of facts in the type of a table's details (%d)" % detailed)
	var bench := lines._bench.find_children("*", "Button", true, false).filter(func(link: Button) -> bool: return link.theme_type_variation == "Link")
	_check(not bench.is_empty() and bench.all(func(link: Button) -> bool: return link.text == link.text.to_upper() and link.get_theme_font("font") == UiKit.head_font), "the players who are not playing are written the same way (%d)" % bench.size())
	var fit_words := lines.find_children("*", "Label", true, false).filter(func(label: Label) -> bool: return label.text.ends_with(" fit"))
	_check(not fit_words.is_empty() and fit_words.all(func(label: Label) -> bool: return label.uppercase and label.get_theme_font("font") == UiKit.head_font), "and so is how well a line fits")
	var cut := _cut_off(hub)
	_check(cut.is_empty(), "nothing on Lines or in the bars above it is cut off at %s: %s" % [root.content_scale_size, cut])
	var strip: Array = hub._nav.values()
	_check(strip.all(func(button: Button) -> bool: return button.text == button.text.to_upper() and button.get_theme_font("font") == UiKit.head_font), "the strip of screens is in heavy capitals")
	_check(hub._record.uppercase and hub._record.get_theme_font("font") == UiKit.number_font and hub._date.uppercase and hub._go_hint.uppercase, "the lines under the team's name and on the button are small capitals")
	var parts := lines.find_children("*", "Button", true, false).filter(func(part: Button) -> bool: return part.theme_type_variation == "Segment")
	_check(parts.size() == 3 and (parts[0] as Button).text == "EVEN STRENGTH" and (parts[0] as Button).get_theme_font("font") == UiKit.head_font, "choices side by side are in heavy capitals")
	# Special teams have the same cards.
	(parts[1] as Button).button_pressed = true
	(parts[1] as Button).pressed.emit()
	await _frames(8)
	cut = _cut_off(hub)
	_check(cut.is_empty(), "nor on the special teams: %s" % [cut])
	hub.queue_free()
	await _frames(2)
	var words := UiKit.column(_stage)
	var value := UiKit.fact(words, "Outlook", "Contending")
	var figure := UiKit.fact(words, "Record", "15-1-0")
	_check(value.uppercase and value.get_theme_font("font") == UiKit.head_font and not figure.uppercase and figure.get_theme_font("font") == UiKit.figure_font, "a word among the figures is in capitals, a figure keeps the type of the figures")
	words.queue_free()
	_stage.theme = UiKit.make_theme()
	var start := StartScreen.new()
	_stage.add_child(start)
	start.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await _frames(8)
	var tiles := start._grid.get_children()
	var whole := 0
	for tile: TeamTile in tiles:
		var room := tile.name_room()
		var fits := tile.shown_name() == tile.team.name.to_upper() and TeamTile._fitted(tile.shown_name(), UiKit.head_font, tile._name_size(room), room) == tile.shown_name()
		fits = fits and TeamTile._fitted(tile.team.city.to_upper(), UiKit.label_font, UiKit.TINY, room) == tile.team.city.to_upper()
		fits = fits and TeamTile._fitted(tile.level_text(), UiKit.label_font, UiKit.TINY, room + 30) == tile.level_text()
		whole += 1 if fits else 0
	_check(tiles.size() >= 30 and whole == tiles.size(), "every team's tile has its name in capitals, and name, city and level are whole (%d of %d, tiles %d wide, letters %d)" % [whole, tiles.size(), (tiles[0] as Control).size.x, (tiles[0] as TeamTile)._name_size((tiles[0] as TeamTile).name_room())])
	var names := start._hero.body.find_children("*", "Label", true, false).filter(func(label: Label) -> bool: return label.uppercase and label.get_theme_font("font") == UiKit.head_font)
	# The city, the level, the plan and the five best players.
	_check(names.size() >= 8, "the chosen team's city, plan and best players are in capitals in the type of the tables (%d)" % names.size())
	var numbers := start._hero.body.find_children("*", "Label", true, false).filter(func(label: Label) -> bool: return label.text.is_valid_int() and label.get_theme_font("font") == UiKit.figure_font)
	_check(numbers.size() >= 5, "and their overalls in the type of the figures (%d)" % numbers.size())
	cut = _cut_off(start)
	_check(cut.is_empty(), "nothing on the start screen is cut off: %s" % [cut])
	# Every team in turn, large at the top.
	var bad: Array[String] = []
	var squeezed: Array[String] = []
	var smallest := Vector2(INF, INF)
	for tile: TeamTile in tiles:
		tile.pressed.emit()
		await _frames(4)
		for found in _cut_off(start._hero):
			bad.append("%s: %s" % [tile.team.name, found])
		# His picture is never squeezed by the writing: whole, inside the banner, and nothing written on it.
		var shots := start._hero.find_children("*", "Headshot", true, false)
		if shots.size() != 1:
			squeezed.append("%s: %d pictures" % [tile.team.name, shots.size()])
			continue
		var shot: Headshot = shots[0]
		var place := shot.get_global_rect()
		var frame := shot.frame()
		smallest = smallest.min(frame.size)
		if place.size.x < StartScreen.PICTURE or frame.size.x < 140 or frame.size.y < 150 or not start._hero.get_global_rect().encloses(place):
			squeezed.append("%s: picture %s, frame %s" % [tile.team.name, place, frame.size])
		for written: Control in start._hero.find_children("*", "Control", true, false):
			if (written is Label or written is Button) and written.is_visible_in_tree() and str(written.get("text")) != "" and written.get_global_rect().intersects(place):
				squeezed.append("%s: \"%s\" is on the picture" % [tile.team.name, written.get("text")])
	_check(bad.is_empty(), "nor with any other team chosen: %s" % [bad])
	_check(squeezed.is_empty() and smallest.x < INF, "every team's best player has a whole picture in the banner, at least %s, with no writing on it: %s" % [smallest, squeezed])
	start.queue_free()
	await _frames(2)


## The labels and links under `screen` whose writing is cut off: wider than their own room, or outside something
## that hides what sticks out of it.
func _cut_off(screen: Control, only: Font = null) -> Array[String]:
	var found: Array[String] = []
	for words: Control in screen.find_children("*", "Control", true, false):
		if not (words is Label or words is Button) or not words.is_visible_in_tree() or str(words.get("text")) == "":
			continue
		if only and words.get_theme_font("font") != only:
			continue
		var text := str(words.get("text"))
		if words.get("uppercase") == true:
			text = text.to_upper()
		var wide := words.get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, words.get_theme_font_size("font_size")).x
		var room := words.size.x
		if words is Button:
			room -= (words as Button).get_theme_stylebox("normal").get_minimum_size().x + ((words as Button).icon.get_width() + 6.0 if (words as Button).icon else 0.0)
		if words is Label and (words as Label).autowrap_mode != TextServer.AUTOWRAP_OFF:
			wide = 0.0
		if wide > room + 1.0:
			found.append("%s (%d wide in %d)" % [text, wide, room])
			continue
		# What holds it must not hide a part of it. A list that scrolls only counts sideways.
		var area := words.get_global_rect()
		var holder := words.get_parent() as Control
		while holder and holder != screen.get_parent():
			var frame := holder.get_global_rect()
			var scrolls := holder is ScrollContainer
			if (holder.clip_contents or scrolls) and (area.position.x < frame.position.x - 1.0 or area.end.x > frame.end.x + 1.0 or (not scrolls and (area.position.y < frame.position.y - 1.0 or area.end.y > frame.end.y + 1.0))):
				# Hidden behind a list that scrolls up and down is not cut off.
				found.append("%s (sticks out of %s by %d across, %d down)" % [text, holder.get_class(), maxf(frame.position.x - area.position.x, area.end.x - frame.end.x), maxf(frame.position.y - area.position.y, area.end.y - frame.end.y)])
				break
			if scrolls and (area.end.y < frame.position.y or area.position.y > frame.end.y):
				break
			holder = holder.get_parent() as Control
	return found


## The banner at the top of Home shows a head and shoulders in a frame for each team, not a whole figure.
func _test_headshots() -> void:
	var league := _new_league()
	Owner.hire(league, league.teams[4])
	for state in 2:
		if state == 1:
			SeasonCycle.let_assistant_handle(league)
			SeasonCycle.advance(league)
		_stage.theme = UiKit.make_theme(league.user_team)
		var hub := HubScreen.new()
		hub.league = league
		_stage.add_child(hub)
		hub.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		await _frames(8)
		var home: HomeTab = hub._tabs["Home"]
		var has_button := home.find_children("*", "Button", true, false).any(func(button: Button) -> bool: return button.text.contains("friendly") and button.is_visible_in_tree())
		var shots := home._hero.find_children("*", "Headshot", true, false)
		var figures := home._hero.find_children("*", "PortraitView", true, false)
		var wanted := 2 if league.next_fixture(league.user_team) and league.phase == League.SEASON else 1
		var what := "with a game next" if wanted == 2 else "with no opponent (%s)" % HubScreen.PHASE_NAMES[league.phase]
		_check(shots.size() == wanted and figures.is_empty(), "Home's banner %s holds %d framed heads and no whole figure (%d, %d)" % [what, wanted, shots.size(), figures.size()])
		_check(has_button or wanted == 1, "    and there is a button to watch a friendly")
		var right := true
		for shot: Headshot in shots:
			var area := shot.frame()
			right = right and shot.player == HomeTab.star_of(shot.team) and area.size.y >= 150.0 and area.size.x >= 150.0 and Rect2(Vector2.ZERO, shot.size).encloses(area) and shot.shown_name() == shot.shown_name().to_upper()
		_check(right, "each is the team's best skater, in a frame at least 150 across and high that lies inside the banner")
		_check(_cut_off(home._hero).is_empty(), "and nothing in the banner is cut off: %s" % [_cut_off(home._hero)])
		hub.queue_free()
		await _frames(2)


## The main menu: what it offers with and without saves, that every league keeps its own file, and that one can always go
## back. It plays the real root of the game, with saves in a folder of their own.
func _test_main_menu() -> void:
	Saves.folder = "user://test_saves_%d" % OS.get_process_id()
	var main: Control = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	# Nothing can be photographed without a screen.
	main.find_children("*", "Portraits", true, false)[0].free()
	await _frames()
	var menu: MainMenu = main._screen
	_check(_plates(menu) == ["New league", "Mods and rosters", "Settings", "Quit"], "without a save there is nothing to continue or load: %s" % [_plates(menu)])
	await _frames(10)
	_check(root.gui_get_focus_owner() == menu.plates[0], "the keyboard starts on the first line")
	_check(_cut_off(menu).is_empty(), "nothing on the menu is cut off: %s" % [_cut_off(menu)])
	# Everything opens, and Esc goes back.
	_press(menu, "New league")
	await _frames()
	_check(main._screen is StartScreen, "New league leads to choosing a team")
	var start: StartScreen = main._screen
	var level: OptionRow = start.find_children("*", "OptionRow", true, false)[0]
	_check(Difficulty.level(start._league) == Difficulty.NORMAL, "a new league starts on Pro")
	level.step(1)
	start._load_pack(start._pack_select.selected)
	_check(Difficulty.level(start._league) == Difficulty.NORMAL + 1, "the difficulty chosen there stays when players are made up again")
	await _frames(8)
	_check(_cut_off(start).is_empty(), "nothing on the screen for a new league is cut off: %s" % [_cut_off(start)])
	start.mods_pressed.emit(start._packs[0])
	await _frames()
	_check(main._screen is SettingsScreen and (main._screen as SettingsScreen).only_mods, "Mods and rosters opens from there")
	await _escape()
	_check(main._screen is StartScreen, "and Esc goes back to the new league")
	await _escape()
	_check(main._screen is MainMenu, "from there Esc goes to the main menu")
	for line: String in ["Mods and rosters", "Settings"]:
		_press(main._screen, line)
		await _frames()
		_check(main._screen is SettingsScreen, "%s opens" % line)
		await _escape()
		_check(main._screen is MainMenu, "    and Esc goes back")
	# Two leagues, each in its own file.
	_press(main._screen, "New league")
	await _frames()
	start = main._screen
	start._choose(start._league.teams[3])
	start._on_start()
	await _frames()
	var first: League = main._league
	first.user_team.record = {"w": 12, "l": 5, "otl": 2}
	first.phase = League.SEASON
	first.day = 40
	(main._screen as HubScreen).save_pressed.emit()
	(main._screen as HubScreen).menu_pressed.emit()
	await _frames()
	var card := Saves.latest()
	menu = main._screen
	_check(_plates(menu).slice(0, 3) == ["Continue", "New league", "Load"], "after saving one can continue or load: %s" % [_plates(menu)])
	var words := menu.plates[0].under
	_check(words.contains(first.user_team.full_name()) and words.contains("12-5-2") and words.contains(UiKit.date(first, 40, true)), "Continue says whose league it is, his record and the date: %s" % words.replace("\n", " / "))
	_check((card["star"] as Player).full_name() == HomeTab.star_of(first.user_team).full_name(), "with the team's best player in the picture")
	# The card is only a copy: without it the same is read from the save.
	DirAccess.remove_absolute(Saves._card_path(card["path"]))
	_check(MainMenu.describe(Saves.card(card["path"])) == words, "a save without a card, such as an old one, shows the same")
	_press(menu, "New league")
	await _frames()
	(main._screen as StartScreen)._on_start()
	await _frames()
	(main._screen as HubScreen).save_pressed.emit()
	_check(Saves.files().size() == 2 and Saves.card(card["path"])["record"] == "12-5-2", "a second league is saved beside the first, not over it")
	(main._screen as HubScreen).menu_pressed.emit()
	await _frames()
	FileAccess.open(Saves.folder.path_join("broken.json"), FileAccess.WRITE).store_string("{ not a league")
	_press(main._screen, "Load")
	await _frames(8)
	var list: LoadScreen = main._screen
	_check(_plates(list).size() == 2 and list.find_children("*", "Button", true, false).filter(func(button: Button) -> bool: return button.text == "Delete").size() == 3, "Load lists both, and says so about a file that is no league")
	_check(_cut_off(list).is_empty(), "nothing on it is cut off: %s" % [_cut_off(list)])
	await _escape()
	_check(main._screen is MainMenu, "Esc goes back from Load")
	_press(main._screen, "Load")
	await _frames()
	(main._screen as LoadScreen).chosen.emit(card["path"])
	await _frames(6)
	_check(main._screen is HubScreen and main._league.user_team.full_name() == first.user_team.full_name() and main._save_path == card["path"], "choosing one opens it, and it is saved to its own file again")
	(main._screen as HubScreen).settings_pressed.emit()
	await _frames()
	await _escape()
	_check(main._screen is HubScreen, "Settings opened in the office goes back to the office")
	_check(Saves.path_for(Saves.folder.path_join(Saves.BACKUP_PREFIX + "x.json")) == Saves.folder.path_join("league_3.json"), "a backup that is played gets a file of its own")
	main.queue_free()
	await _frames()
	for path in Saves.files():
		if FileAccess.file_exists(Saves._card_path(path)):
			DirAccess.remove_absolute(Saves._card_path(path))
		DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(Saves.folder.path_join(Saves.CARDS))
	DirAccess.remove_absolute(Saves.folder)
	Saves.folder = Saves.FOLDER


## The lines of a menu that can be seen, in order.
func _plates(screen: Node) -> Array:
	return screen.find_children("*", "MenuPlate", true, false).filter(func(plate: MenuPlate) -> bool: return plate.visible).map(func(plate: MenuPlate) -> String: return plate.title)


func _press(screen: Node, title: String) -> void:
	for plate: MenuPlate in screen.find_children("*", "MenuPlate", true, false):
		if plate.title == title:
			plate.pressed.emit()
			return
	_check(false, "there is a line called %s" % title)


func _escape() -> void:
	for down: bool in [true, false]:
		var key := InputEventKey.new()
		key.keycode = KEY_ESCAPE
		key.physical_keycode = KEY_ESCAPE
		key.pressed = down
		root.push_input(key)
	await _frames()


## The bar on the Trades screen says yes exactly when the other team does, on every level, and gives nothing away.
func _test_trade_bar() -> void:
	var league := _new_league()
	Owner.hire(league, league.teams[4])
	league.phase = League.SEASON
	_stage.theme = UiKit.make_theme(league.user_team)
	var hub := HubScreen.new()
	hub.league = league
	_stage.add_child(hub)
	hub.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hub.open_tab("Trades")
	await _frames(8)
	var tab: TradeTab = hub._tabs["Trades"]
	_check(tab._bar.high == 0.0 and tab._bar.word == "No offer yet", "without an offer the bar is empty")
	_check(_cut_off(tab).is_empty(), "nothing on Trades is cut off: %s" % [_cut_off(tab)])
	var partner := tab._offer.teams[1]
	var luck := RandomNumberGenerator.new()
	luck.seed = 7
	var wrong: Array[String] = []
	var seen := {}
	var yes := 0
	for level in Difficulty.LEVELS.size():
		Difficulty.set_level(league, level)
		for turn in 120:
			var offer := TradeOffer.new(league.user_team, partner)
			for side in 2:
				var assets := Trades.tradeable_assets(league, offer.teams[side])
				for i in luck.randi_range(0 if turn % 10 == 0 else 1, 3):
					var asset: Variant = assets[luck.randi() % assets.size()]
					if not asset in offer.assets[side]:
						offer.assets[side].append(asset)
			if offer.is_empty():
				continue
			tab._offer = offer
			tab._show_opinion(Trades.closed_reason(league))
			var reply := Trades.answer(league, offer, partner)
			var bar := tab._bar
			var share := minf(reply["share"], 1.999)
			seen[bar.word] = true
			yes += int(reply["accepted"])
			if (bar.low >= 1.0) != reply["accepted"] or (bar.high <= 1.0) == reply["accepted"] or share < bar.low - 0.001 or share > bar.high + 0.001:
				wrong.append("%s: %s from %.2f to %.2f, but %s" % [Difficulty.LEVELS[level], bar.word, bar.low, bar.high, reply])
			if (reply["accepted"] and Trades.rule_problem(league, offer) != "") != (tab._verdict.text == "Yes, but not allowed"):
				wrong.append("%s although %s" % [tab._verdict.text, Trades.rule_problem(league, offer)])
	_check(wrong.is_empty() and yes > 50, "the bar is past the line exactly when they say yes, in 720 offers on six levels (%d of them yes): %s" % [yes, wrong.slice(0, 3)])
	_check(seen.size() >= 6, "and has a word for every kind of offer: %s" % [seen.keys()])
	# A star for many small pieces is a no however much they add up to, and the bar knows it.
	Difficulty.set_level(league, 0)
	var star: Player = null
	for player in partner.everyone():
		if Trades.untradeable_reason(league, player) == "" and (star == null or Trades.value(league, player) > Trades.value(league, star)):
			star = player
	tab._offer = TradeOffer.new(league.user_team, partner)
	tab._offer.assets[1].append(star)
	for asset: Variant in Trades.tradeable_assets(league, league.user_team):
		if Trades._value_to(league, partner, asset, false) < Trades._value_to(league, partner, star, true) * 0.45:
			tab._offer.assets[0].append(asset)
	var reply := Trades.answer(league, tab._offer, partner)
	tab._show_opinion("")
	_check(not reply["accepted"] and tab._bar.high <= 1.0, "a pile of small pieces for a star stays short of the line (%s)" % tab._bar.word)
	# What he will really become must not show: only what all the scouts in the league think.
	var young: Player = null
	for player in partner.everyone():
		if player.age <= 23 and player.potential + player.scout_error > player.overall() + 4 and player.potential < 90 and Trades.untradeable_reason(league, player) == "":
			young = player
	_check(young != null, "there is a young player to try")
	if young:
		Difficulty.set_level(league, Difficulty.NORMAL)
		tab._offer = TradeOffer.new(league.user_team, partner)
		tab._offer.assets[1].append(young)
		tab._offer.assets[0].append(Trades.tradeable_assets(league, league.user_team)[0])
		tab._show_opinion("")
		var before := [tab._bar.low, tab._bar.high, Trades.piece_step(league, partner, young, true)]
		young.potential += 5
		young.scout_error -= 5
		tab._show_opinion("")
		_check(before == [tab._bar.low, tab._bar.high, Trades.piece_step(league, partner, young, true)], "a player's true potential changes nothing on the bar")
		young.potential -= 5
		young.scout_error += 5
	# Clicking builds it live, and proposing says the same.
	tab._start_over()
	tab._toggle(star, 1)
	await _frames()
	_check(tab._bar.word == "Far too little" and tab.find_children("*", "WorthPips", true, false).size() == 1, "asking for a star and offering nothing is far too little, and he has his value beside him")
	tab._on_propose()
	_check(tab._reply.text.contains(Trades.answer(league, tab._offer, partner)["reason"]) or Trades.rule_problem(league, tab._offer) != "", "Propose trade gives the answer the bar was made from")
	for asset: Variant in Trades.tradeable_assets(league, league.user_team).slice(0, 4):
		tab._toggle(asset, 0)
	await _frames(6)
	_check(_cut_off(tab).is_empty(), "nothing is cut off with five pieces in it: %s" % [_cut_off(tab)])
	hub.queue_free()
	await _frames(2)


## Figures are drawn once: only big light ones in labels have a thin dark edge, none a shadow, and none is cut off.
func _test_figures() -> void:
	var table := UiKit.figure_fit(StatTable.FIGURE)
	_check(UiKit.figure_outline(table) == 1 and UiKit.figure_outline(90) == 2 and UiKit.FIGURE_EDGE.get_luminance() < 0.1, "where a figure in a table (%d high) sits on a colour its dark edge is %d thick, and the biggest figures have one of 2" % [table, UiKit.figure_outline(table)])
	_check(UiKit.figure_fit(13) < UiKit.FIGURE_EDGE_FROM and UiKit.figure_fit(StatTable.FIGURE) < UiKit.FIGURE_EDGE_FROM, "small figures in labels have no edge at all (from %d)" % UiKit.FIGURE_EDGE_FROM)
	var league := _new_league()
	Owner.hire(league, league.teams[4])
	SeasonCycle.let_assistant_handle(league)
	SeasonCycle.advance(league)
	league.sim_until(12)
	_stage.theme = UiKit.make_theme(league.user_team)
	var hub := HubScreen.new()
	hub.league = league
	_stage.add_child(hub)
	hub.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await _frames(6)
	for title: String in ["Rosters", "Home", "Player", "Standings", "Draft"]:
		if title == "Player":
			hub.open_player(HomeTab.star_of(league.user_team))
		else:
			hub.go_to(title)
		await _frames(6)
		var page: Control = hub._tabs[title]
		var figures := page.find_children("*", "Label", true, false).filter(func(label: Label) -> bool: return label.is_visible_in_tree() and label.get_theme_font("font") == UiKit.figure_font)
		var bare: Array[String] = []
		for label: Label in figures:
			var letters := label.get_theme_font_size("font_size")
			var wanted := UiKit.figure_outline(letters) * 2 if letters >= UiKit.FIGURE_EDGE_FROM and label.get_theme_color("font_color").get_luminance() >= 0.3 else 0
			if label.get_theme_constant("outline_size") != wanted or label.has_theme_color_override("font_shadow_color") or (wanted > 0 and label.get_theme_color("font_outline_color") != UiKit.FIGURE_EDGE):
				bare.append(label.text)
		_check(not figures.is_empty() and bare.is_empty(), "%s: all %d figures that are labels are written once, the big light ones with the thin dark edge: %s" % [title, figures.size(), bare])
		var cut := _cut_off(page, UiKit.figure_font)
		_check(cut.is_empty(), "%s: no figure is cut off at %s: %s" % [title, root.content_scale_size, cut])
		var others := _cut_off(page)
		if others.size() > cut.size():
			print("      other writing that is cut off on %s: %s" % [title, others])
	hub.queue_free()
	await _frames(2)
