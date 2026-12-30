class_name LineupTab
extends HubTab
## Who starts and who comes off the bench, and in preseason who sits out as a redshirt.

const TIP := "He sits out the whole season, keeps practicing, and doesn't lose a year. Each player can do it once. It can only be chosen before the season."

var _list: VBoxContainer
var _auto: CheckButton
var _note: Label


func _ready() -> void:
	var bar := _head("Lineup")
	UiKit.spacer(bar).size_flags_vertical = Control.SIZE_FILL
	_auto = CheckButton.new()
	_auto.text = "The coach sets the lineup"
	_auto.toggled.connect(func(on: bool) -> void:
		league.user_team.auto_order = on
		if on:
			league.user_team.set_order()
		league.user_team.forget()
		changed.emit("The coach sets the lineup now." if on else "You set the lineup now."))
	bar.add_child(_auto)
	_note = UiKit.paragraph(self, "", UiKit.SMALL, UiKit.MUTED)
	_list = UiKit.scroll(self)
	_list.add_theme_constant_override("separation", 4)


func refresh() -> void:
	var team := league.user_team
	_auto.set_pressed_no_signal(team.auto_order)
	_note.text = "The first five start, one at each position. The next four or five come off the bench, and the higher a player stands, the more he plays." + (" You can choose redshirts until the season starts." if league.phase == League.PRESEASON else "")
	UiKit.clear(_list)
	var order := team.rotation()
	var out := team.roster.filter(func(player: Player) -> bool: return not player.can_play())
	UiKit.panel_title(_list, "Starters")
	for i in order.size():
		if i == 5:
			UiKit.panel_title(_list, "Bench")
		if i == 10:
			UiKit.panel_title(_list, "Rarely play")
		_build_player(order[i], i, order)
	if not out.is_empty():
		UiKit.panel_title(_list, "Not playing")
		for player: Player in out:
			_build_player(player, -1, order)


func _build_player(player: Player, at: int, order: Array[Player]) -> void:
	var box := UiKit.panel(_list)
	var frame := UiKit.sheet(10, 2)
	(box.get_parent() as Control).add_theme_stylebox_override("panel", frame)
	var row := UiKit.row(box, 14)
	UiKit.headline(row, ("-" if at < 0 else (Team.SPOTS[at] if at < 5 else str(at + 1))), UiKit.HEADING, UiKit.TEAM_MARK if at >= 0 and at < 5 else UiKit.MUTED).custom_minimum_size.x = 44
	FaceView.make(row, player, league.user_team, 58, 44, StatTable.FACE)
	var name := _player_link(row, player, UiKit.TITLE)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var off := Team.misfit(player, at) if at >= 0 and at < 5 else 0
	var own := UiKit.label(row, player.position, UiKit.TITLE, UiKit.WARNING if off > 1 else UiKit.TEXT)
	own.custom_minimum_size.x = 34
	if off > 0:
		own.tooltip_text = "His own position is %s." % player.position
		own.mouse_filter = Control.MOUSE_FILTER_PASS
	UiKit.label(row, "%s, %s" % [player.year_text(), player.height_text()], UiKit.BODY, UiKit.MUTED).custom_minimum_size.x = 96
	UiKit.short_label(row, player.style(), UiKit.BODY, UiKit.MUTED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var stats := _recent_stats(player)
	UiKit.label(row, "%.1f min, %.1f pts" % [Player.average(stats, "min"), Player.average(stats, "pts")] if stats.get("gp", 0) > 0 else "", UiKit.BODY, UiKit.MUTED).custom_minimum_size.x = 140
	UiKit.headline(row, str(player.overall()), UiKit.HEADING + 2, UiKit.rating_color(player.overall())).custom_minimum_size.x = 38
	if at < 0:
		UiKit.label(row, "Redshirt" if player.redshirting else "%s, %s" % [player.injury, UiKit.plural(player.injury_days, "day")], UiKit.BODY, UiKit.WARNING if player.redshirting else UiKit.BAD)
	if league.phase == League.PRESEASON and (player.redshirting or not player.redshirted) and player.is_healthy():
		UiKit.button(row, "Let him play" if player.redshirting else "Redshirt", _redshirt.bind(player)).tooltip_text = TIP
	if at >= 0:
		for step: Array in [["up", -1], ["down", 1]]:
			var move := UiKit.icon_button(row, step[0], "Move %s" % step[0], _move.bind(at, at + int(step[1]), order))
			move.disabled = at + int(step[1]) < 0 or at + int(step[1]) >= order.size()


func _move(from: int, to: int, order: Array[Player]) -> void:
	var team := league.user_team
	var ids: Array[int] = []
	for player in order:
		ids.append(player.id)
	var kept := ids[from]
	ids[from] = ids[to]
	ids[to] = kept
	team.order = ids
	team.auto_order = false
	team.forget()
	changed.emit("%s moves %s." % [order[from].full_name(), "up" if to < from else "down"])


func _redshirt(player: Player) -> void:
	var team := league.user_team
	if not player.redshirting and team.rotation().size() <= 8:
		UiKit.tell(self, "Not enough players", "You need at least eight players who can play.")
		return
	player.redshirting = not player.redshirting
	if team.auto_order:
		team.set_order()
	else:
		team.order.erase(player.id)
	team.forget()
	changed.emit("%s will %s." % [player.full_name(), "sit out this season as a redshirt" if player.redshirting else "play this season"])
