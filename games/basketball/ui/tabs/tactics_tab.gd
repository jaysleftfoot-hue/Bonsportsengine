class_name TacticsTab
extends HubTab
## How the team plays. Each choice says what it gives and what it costs, and the coach says what he would do.

var _rows: VBoxContainer
var _strengths: VBoxContainer


func _ready() -> void:
	var bar := _head("Tactics")
	UiKit.spacer(bar).size_flags_vertical = Control.SIZE_FILL
	UiKit.button(bar, "Do what the coach says", func() -> void:
		league.user_team.plan = Tactics.advice(league.user_team)
		changed.emit("The coach's plan is in."))
	var parts := UiKit.row(self, UiKit.SPACE)
	parts.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_rows = UiKit.scroll(parts)
	(_rows.get_parent() as Control).size_flags_stretch_ratio = 2.2
	var side := UiKit.scroll(parts)
	_strengths = UiKit.panel(side, "Your players")
	UiKit.paragraph(UiKit.panel(side, "How to choose"), "There is no best plan. A fast, deep team gets more out of pace and pressure, good shooters out of threes, smart and long players out of a zone. Look at who you have, and at who you play next.", UiKit.BODY, UiKit.MUTED)


func refresh() -> void:
	var team := league.user_team
	var advice := Tactics.advice(team)
	UiKit.clear(_rows)
	for key: String in Tactics.CHOICES:
		var about: Dictionary = Tactics.CHOICES[key]
		var box := UiKit.panel(_rows)
		var head := UiKit.panel_title(box, about["title"])
		UiKit.spacer(head).size_flags_vertical = Control.SIZE_FILL
		UiKit.label(head, "The coach would choose: %s" % Tactics.title(key, advice), UiKit.SMALL, UiKit.GOOD if int(advice[key]) == int(team.plan[key]) else UiKit.MUTED)
		UiKit.segments(box, (about["options"] as Array).map(func(option: Array) -> String: return option[0]), int(team.plan[key]), func(index: int) -> void:
			team.plan[key] = index
			changed.emit("%s: %s." % [about["title"], Tactics.title(key, team.plan)])).size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		UiKit.paragraph(box, Tactics.text(key, int(team.plan[key])), UiKit.BODY)
	while _strengths.get_child_count() > 1:
		var old := _strengths.get_child(-1)
		_strengths.remove_child(old)
		old.queue_free()
	for part: Array in [["Speed", "speed"], ["Stamina", "stamina"], ["Three-point shot", "three_point"], ["Close shot", "close_shot"], ["Post control", "post_control"], ["Ball handling", "ball_handle"], ["Offensive IQ", "offensive_iq"], ["Defensive IQ", "defensive_iq"], ["Perimeter defense", "perimeter_defense"], ["Inside defense", "interior_defense"], ["Offensive rebounds", "offensive_rebound"]]:
		var value := roundi(Tactics.level(team, part[1]))
		var line := UiKit.row(_strengths, 8)
		UiKit.label(line, part[0], UiKit.BODY).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiKit.headline(line, str(value), UiKit.TITLE + 2, UiKit.rating_color(value))
		Meter.make(_strengths, value, 99, UiKit.rating_color(value), 8)
	UiKit.paragraph(_strengths, "The average of the eight who play most.", UiKit.TINY, UiKit.MUTED)
