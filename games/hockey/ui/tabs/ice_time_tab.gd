class_name IceTimeTab
extends HubTab
## Who plays how much. Every line and pair has its minutes at even strength and the length of its shifts, the special
## teams have the part of their first unit, or else every player has minutes of his own (see OwnShifts), and the right side shows what that comes to for each player. The price of it,
## tired legs, stands next to every line. The coach decides until something is moved. See IceTime.

const PRESETS := {"balanced": "Balanced", "stars": "Stars", "roll": "Four lines"}
const NAMES: Array[String] = ["First", "Second", "Third", "Fourth"]
## The most minutes of one player that fill his bar.
const MOST := 30.0

var _status: Label
var _auto: Button
var _left: VBoxContainer
var _right: VBoxContainer
var _lineup := {}
var _units := {}
var _plan := {}
## What each slider and its words are, to update without building the page again: { slider, words, kind, unit, legs, bar }.
var _rows: Array[Dictionary] = []
var _players: VBoxContainer
## Minutes for lines, or for every player.
var _by_man := false
## The shares of the men at each place, LW, C, RW, LD, RD, the first line first.
var _men: Array = []
var _is_moving := false
var _was_set := false
var _is_ours := false


func _ready() -> void:
	var bar := _head("Lines")
	UiKit.segments(bar, LinesTab.PARTS, 2, func(index: int) -> void:
		if index != 2:
			office.go_to("Lines", index))
	_status = UiKit.paragraph(bar, "", UiKit.SMALL, UiKit.MUTED)
	_status.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_auto = UiKit.button(bar, "Let my coach decide", func() -> void:
		league.user_team.ice = {}
		changed.emit("Your coach shares the ice time from now on."))
	_auto.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var halves := UiKit.row(self, UiKit.SPACE)
	halves.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_left = UiKit.scroll(halves)
	(_left.get_parent() as Control).size_flags_stretch_ratio = 2.5
	_right = UiKit.scroll(halves)
	for column: Control in [_left, _right]:
		column.size_flags_vertical = Control.SIZE_EXPAND_FILL


func refresh() -> void:
	if _is_moving:
		return
	var team := league.user_team
	_rows.clear()
	for column: Node in [_left, _right]:
		UiKit.clear(column)
	if not team.everyone().any(func(player: Player) -> bool: return player.is_goalie()):
		_status.text = "You have no goalie. Sign or trade for one to see your lines."
		return
	_lineup = team.lineup()
	_units = Lines.special_units(team, _lineup)
	_is_ours = IceTime.is_set(team)
	if not _was_set:
		_by_man = IceTime.by_man(team)
		_was_set = true
	_plan = team.ice.duplicate(true) if _is_ours else IceTime.from_coach(team, Tactics.plan_for(team))
	var starts := UiKit.row(UiKit.panel(_right, "Start from"), 6)
	for key: String in PRESETS:
		var start := UiKit.button(starts, PRESETS[key], func() -> void: _start_from(key))
		start.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		start.clip_text = true
	var ways := UiKit.row(_left, 10)
	UiKit.segments(ways, ["Minutes by line", "Minutes by player"], int(_by_man), func(index: int) -> void:
		_by_man = index == 1
		if not _by_man and IceTime.by_man(team):
			team.ice.erase("men")
			changed.emit("The minutes of the lines count again.")
			return
		refresh.call_deferred())
	var how := UiKit.paragraph(ways, "Everyone goes off when his own shift is up. More for one is less for the others at his position." if _by_man else "Lines and pairs go out together.", UiKit.SMALL, UiKit.MUTED)
	how.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if _by_man:
		_build_men()
	else:
		_build_units("Forward lines", "forwards", "lines", "line_shifts", IceTime.LINE_LIMITS, "line")
		_build_units("Defense pairs", "defense", "pairs", "pair_shifts", IceTime.PAIR_LIMITS, "pair")
	_build_special()
	_players = UiKit.column(UiKit.panel(_right, "Minutes a night"))
	_players.add_theme_constant_override("separation", 3)
	_update()


func _start_from(key: String) -> void:
	league.user_team.ice = IceTime.from_coach(league.user_team, {"ice_time": key})
	changed.emit("Your minutes are saved for every game from now on.")


func _build_units(title: String, kind: String, shares: String, shifts: String, limits: Vector2, word: String) -> void:
	var box := UiKit.panel(_left, title)
	(box.get_parent() as Control).size_flags_vertical = Control.SIZE_EXPAND_FILL
	(box.get_parent() as Control).size_flags_stretch_ratio = (_lineup[kind] as Array).size()
	box.add_theme_constant_override("separation", 1)
	var heads := UiKit.row(box, 14)
	for head: Array in [["", 2.2], ["MINUTES AT EVEN STRENGTH", 3.0], ["LENGTH OF A SHIFT", 2.4], ["LEGS", 1.1]]:
		var words := UiKit.short_label(heads, head[0], UiKit.TINY, UiKit.MUTED)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.size_flags_stretch_ratio = head[1]
	for unit: int in (_lineup[kind] as Array).size():
		if unit >= (_plan[shares] as Array).size():
			break
		var there: Array = (_lineup[kind][unit] as Array).filter(func(player: Player) -> bool: return player != null)
		var row := UiKit.row(box, 14)
		row.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var who := UiKit.column(row, -3)
		who.alignment = BoxContainer.ALIGNMENT_CENTER
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		who.size_flags_stretch_ratio = 2.2
		UiKit.as_name(UiKit.short_label(who, "%s %s" % [NAMES[unit], word], UiKit.TITLE), UiKit.TITLE)
		UiKit.short_label(who, ", ".join(there.map(func(player: Player) -> String: return player.last_name)), UiKit.TINY, UiKit.MUTED)
		var minutes := _slider(row, 3.0, limits.x * IceTime.EVEN_MINUTES, limits.y * IceTime.EVEN_MINUTES, 0.25, "%s %s, minutes" % [NAMES[unit], word])
		var seconds := _slider(row, 2.4, IceTime.SHIFT_LIMITS.x, IceTime.SHIFT_LIMITS.y, 1.0, "%s %s, seconds in a shift" % [NAMES[unit], word])
		var legs := UiKit.short_label(row, "", UiKit.BODY)
		legs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		legs.size_flags_stretch_ratio = 1.1
		legs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		legs.mouse_filter = Control.MOUSE_FILTER_PASS
		_rows.append({"minutes": minutes, "seconds": seconds, "legs": legs, "shares": shares, "shifts": shifts, "unit": unit, "players": there})
		(minutes["slider"] as HSlider).value_changed.connect(func(value: float) -> void:
			_plan[shares] = IceTime.give(_plan[shares], unit, value / IceTime.EVEN_MINUTES, limits)
			_moved())
		(seconds["slider"] as HSlider).value_changed.connect(func(value: float) -> void:
			_plan[shifts][unit] = value
			_moved())


## A card for every player with his own slider, laid out like the lines.
func _build_men() -> void:
	_men.clear()
	for kind: Array in [["Forwards", "forwards", Team.FORWARD_SLOTS, "lines"], ["Defense", "defense", Team.DEFENSE_SLOTS, "pairs"]]:
		var units: Array = _lineup[kind[1]]
		var box := UiKit.panel(_left, kind[0])
		(box.get_parent() as Control).size_flags_vertical = Control.SIZE_EXPAND_FILL
		(box.get_parent() as Control).size_flags_stretch_ratio = units.size()
		var across := UiKit.row(box, 22)
		across.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var slots: Array = kind[2]
		for slot: int in slots.size():
			var place := _men.size()
			var players: Array = units.map(func(unit: Array) -> Player: return unit[slot])
			_men.append(IceTime.man_shares(league.user_team, players, kind[1] == "defense", _plan[kind[3]]))
			var column := UiKit.column(across, 4)
			column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			UiKit.short_label(column, (Positions.NAMES[slots[slot]] as String).to_upper(), UiKit.TINY, UiKit.MUTED)
			for i: int in players.size():
				if players[i]:
					_build_man(column, players[i], place, i, kind[1] == "defense")


func _build_man(parent: Node, player: Player, place: int, at: int, defenders: bool) -> void:
	var card := UiKit.column(parent, -2)
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.alignment = BoxContainer.ALIGNMENT_CENTER
	var top := UiKit.row(card, 6)
	var link := _player_link(top, player, UiKit.BODY)
	link.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	link.clip_text = true
	var shifts := UiKit.label(top, "", UiKit.SMALL, UiKit.MUTED)
	shifts.tooltip_text = "How his minutes turn into shifts on a usual night."
	shifts.mouse_filter = Control.MOUSE_FILTER_PASS
	var limits := IceTime.BACK_LIMITS if defenders else IceTime.MAN_LIMITS
	var minutes := _slider(card, 1.0, limits.x * IceTime.EVEN_MINUTES, limits.y * IceTime.EVEN_MINUTES, 0.25, "%s, minutes at even strength" % player.full_name())
	((minutes["slider"] as HSlider).get_parent() as Control).size_flags_vertical = Control.SIZE_FILL
	var legs := UiKit.short_label((minutes["slider"] as HSlider).get_parent(), "", UiKit.SMALL)
	legs.custom_minimum_size.x = 58
	legs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	legs.mouse_filter = Control.MOUSE_FILTER_PASS
	_rows.append({"minutes": minutes, "legs": legs, "shifts_label": shifts, "place": place, "unit": at, "player": player})
	(minutes["slider"] as HSlider).value_changed.connect(func(value: float) -> void:
		_men[place] = IceTime.give_man(_men[place], at, value / IceTime.EVEN_MINUTES, defenders)
		var men := {}
		for row in _rows:
			if row.has("player"):
				men[str((row["player"] as Player).id)] = _men[row["place"]][row["unit"]]
		_plan["men"] = men
		_moved())


## Who gets most of the power plays and penalty kills.
func _build_special() -> void:
	var box := UiKit.panel(_left, "Special teams")
	for kind: Array in [["power", "Power play"], ["kill", "Penalty kill"]]:
		var row := UiKit.row(box, 14)
		var who := UiKit.label(row, kind[1], UiKit.BODY)
		UiKit.as_name(who, UiKit.TITLE)
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		who.size_flags_stretch_ratio = 2.2
		var part := _slider(row, 5.4, IceTime.FIRST_LIMITS.x * 100.0, IceTime.FIRST_LIMITS.y * 100.0, 1.0, "%s, part of the first unit" % kind[1])
		var rest := UiKit.short_label(row, "", UiKit.SMALL, UiKit.MUTED)
		rest.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rest.size_flags_stretch_ratio = 1.1
		rest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_rows.append({"minutes": part, "special": kind[0], "legs": rest})
		(part["slider"] as HSlider).value_changed.connect(func(value: float) -> void:
			_plan[kind[0]] = value / 100.0
			_moved())


## A thick slider with its value in front of it: { slider, words }.
func _slider(parent: Node, wide: float, least: float, most: float, step: float, title: String) -> Dictionary:
	var both := UiKit.row(parent, 8)
	both.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	both.size_flags_stretch_ratio = wide
	both.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var words := UiKit.headline(both, "", UiKit.HEADING)
	words.custom_minimum_size.x = 58
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var slider := HSlider.new()
	slider.min_value = least
	slider.max_value = most
	slider.step = step
	slider.custom_minimum_size = Vector2(80, 26)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.accessibility_name = title
	slider.scrollable = false
	for part: Array in [["slider", UiKit.RAISED], ["grabber_area", UiKit.ACCENT], ["grabber_area_highlight", UiKit.ACCENT.lightened(0.15)]]:
		var look := StyleBoxFlat.new()
		look.bg_color = part[1]
		look.set_corner_radius_all(8)
		look.content_margin_top = 6
		look.content_margin_bottom = 6
		slider.add_theme_stylebox_override(part[0], look)
	both.add_child(slider)
	slider.drag_started.connect(func() -> void: _is_moving = true)
	slider.drag_ended.connect(func(_has_moved: bool) -> void:
		_is_moving = false
		_save())
	return {"slider": slider, "words": words}


## Something was moved. While he drags, only the numbers follow. With the keyboard every step counts at once.
func _moved() -> void:
	_is_ours = true
	_update()
	if not _is_moving:
		_save()


func _save() -> void:
	if not _is_ours:
		return
	league.user_team.ice = IceTime.read(_plan)
	_is_moving = true # The page already shows it.
	changed.emit("Your minutes are saved for every game from now on.")
	_is_moving = false


## Writes the plan next to the sliders and what it comes to for everyone.
func _update() -> void:
	_auto.disabled = not _is_ours
	_status.text = "Your plan, for every game. More minutes for one line are fewer for the others." if _is_ours \
			else "Your coach shares the ice time. Move anything to take over."
	var minutes := {}
	for row in _rows:
		var slider: HSlider = row["minutes"]["slider"]
		var words: Label = row["minutes"]["words"]
		var legs: Label = row["legs"]
		if row.has("special"):
			var first: float = _plan[row["special"]]
			slider.set_value_no_signal(first * 100.0)
			words.text = "%d%%" % roundi(first * 100.0)
			legs.text = "2nd unit %d%%" % (100 - roundi(first * 100.0))
			var whole := IceTime.POWER_MINUTES if row["special"] == "power" else IceTime.KILL_MINUTES
			for unit: int in mini((_units[row["special"]] as Array).size(), 2):
				for player: Player in _units[row["special"]][unit]:
					if player:
						minutes[player] = float(minutes.get(player, 0.0)) + whole * (first if unit == 0 else 1.0 - first)
			continue
		if row.has("player"):
			var one: Player = row["player"]
			var column: Array = _men[row["place"]]
			var part: float = column[row["unit"]]
			var stays := IceTime.man_shift(part, column.size())
			slider.set_value_no_signal(part * IceTime.EVEN_MINUTES)
			words.text = _clock(part * IceTime.EVEN_MINUTES)
			(row["shifts_label"] as Label).text = "%d x %ds" % [roundi(part * IceTime.EVEN_MINUTES * 60.0 / stays), roundi(stays)]
			_show_legs(legs, IceTime.tired([one], part, stays))
			minutes[one] = float(minutes.get(one, 0.0)) + part * IceTime.EVEN_MINUTES
			continue
		var unit: int = row["unit"]
		var share: float = _plan[row["shares"]][unit]
		var shift: float = _plan[row["shifts"]][unit]
		slider.set_value_no_signal(share * IceTime.EVEN_MINUTES)
		words.text = _clock(share * IceTime.EVEN_MINUTES)
		(row["seconds"]["slider"] as HSlider).set_value_no_signal(shift)
		(row["seconds"]["words"] as Label).text = "%ds" % roundi(shift)
		_show_legs(legs, IceTime.tired(row["players"], share, shift))
		for player: Player in row["players"]:
			minutes[player] = float(minutes.get(player, 0.0)) + share * IceTime.EVEN_MINUTES
	_show_players(minutes)


func _show_legs(legs: Label, lost: float) -> void:
	legs.text = IceTime.tired_word(lost)
	legs.add_theme_color_override("font_color", UiKit.GOOD if lost < 1.4 else (UiKit.TEXT if lost < 2.1 else UiKit.WARNING))
	legs.tooltip_text = "Late in a period tired legs cost about %.1f rating points.\nMore stamina, shorter shifts or fewer minutes help." % lost


func _show_players(minutes: Dictionary) -> void:
	var order := minutes.keys()
	order.sort_custom(func(one: Player, two: Player) -> bool: return minutes[one] > minutes[two])
	UiKit.clear(_players)
	for player: Player in order:
		var row := UiKit.row(_players, 8)
		var link := _player_link(row, player, UiKit.SMALL)
		link.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		link.clip_text = true
		UiKit.label(row, Positions.natural(player), UiKit.TINY, UiKit.MUTED).custom_minimum_size.x = 22
		var bar := Meter.make(row, minutes[player], MOST, UiKit.ACCENT, 8.0)
		bar.value = minutes[player]
		var words := UiKit.label(row, _clock(minutes[player]), UiKit.SMALL)
		words.custom_minimum_size.x = 38
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


static func _clock(minutes: float) -> String:
	var seconds := roundi(minutes * 60.0)
	return "%d:%02d" % [seconds / 60, seconds % 60]
