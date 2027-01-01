extends BseScorebug
## XYZ Sports: a friendly white capsule in one row, with round chips for the teams and small letters.

const HIGH := 38.0


func _init() -> void:
	box = Vector2(612, HIGH)
	place = Place.TOP_LEFT


## How much shorter it is without the numbers between the teams.
var _less := 0.0


func _close_up() -> void:
	_less = 98.0
	box.x -= _less


func _paint() -> void:
	shadow(Rect2(Vector2.ZERO, box), HIGH / 2.0, 0.34)
	alert_tab(1, rounded(Rect2(96, HIGH - 12, 152, 33), 10.5), "bold", 14, false, 12.0, _soft(1))
	alert_tab(0, rounded(Rect2(352 - _less, HIGH - 12, 152, 33), 10.5), "bold", 14, false, 12.0, _soft(0))
	alert_tab(2, rounded(Rect2(250 - _less / 2.0, HIGH - 12, 100, 33), 10.5), "bold", 14, false, 12.0, _soft(2))
	plate(rounded(Rect2(Vector2.ZERO, box), HIGH / 2.0), Color.WHITE, Color("e9edf2"))
	mark(Rect2(14, 5, 72, 28), [main, accent, Color.WHITE])
	_paint_chip(1, 96)
	if _less == 0.0:
		label(Rect2(250, 0, 28, HIGH), str(state.stat[1]), "bold", 19, main)
		label(Rect2(279, 0, 42, HIGH), sport.stat_name.capitalize(), "plain", 15, Color("3a424d"))
		label(Rect2(322, 0, 28, HIGH), str(state.stat[0]), "bold", 19, main)
	_paint_chip(0, 352 - _less)
	if state.period == "":
		label(Rect2(512 - _less, 0, 90, HIGH), state.clock.capitalize(), "bold", 21, main)
	else:
		label(Rect2(508 - _less, 0, 34, HIGH), state.period.to_lower() if state.period[0].is_valid_int() and not state.period.ends_with("OT") else state.period, "plain", 17, fresh(main))
		draw_line(Vector2(544 - _less, 11), Vector2(544 - _less, HIGH - 11), Color("b9c1cb"), 1.0)
		label(Rect2(546 - _less, 0, 58, HIGH), state.clock if state.clock != "FINAL" else "Final", "clock", 20, main)


## The text of a tab in small letters, as this network likes it.
func _soft(which: int) -> String:
	var text := _tab_texts[which]
	return text.to_lower() if text == "" or text[0].is_valid_int() else text.capitalize()


func _paint_chip(side: int, x: float) -> void:
	var look := looks[side]
	var area := Rect2(x, 4, 152, HIGH - 8)
	plate(rounded(area, 15), look["fill"], look["deep"])
	crest(side, Rect2(x + 7, 6, 26, 26))
	team_label(side, Rect2(x + 37, 4, 70, HIGH - 8), "wide", 20, look["ink"])
	timeouts(side, Rect2(x + 41, 29.5, 62, 2.0), look["ink"])
	var circle := Rect2(x + 113, 4, 35, HIGH - 8)
	plate(rounded(circle.grow_individual(4, -2, 2, -2), 15), Color.WHITE, Color("f1f4f7"))
	if is_goal(side):
		flood(rounded(area, 15), 0.0)
		spaced(Rect2(x, 4, 116, HIGH - 8), big_word("pill"), "wide", 21, Color(look["ink"], goal_words()), lerpf(1.0, 7.0, _ease((_goal_age - 0.2) / 1.2)))
		plate(rounded(circle.grow_individual(4, -2, 2, -2), 15), Color.WHITE, Color.WHITE)
		var ring := goal_beat(0.75)
		arc(circle.get_center() + Vector2(-1, 0), 16.0 + ring * 12.0, 0, TAU, 40, Color(accent, (1.0 - ring) * goal_cover()), 3.0)
	score(side, circle.grow_individual(2, 0, 0, 0), "wide", 23, main)


## A capsule of its own below the first.
func _paint_panel() -> void:
	var wide := sport.panel.x + 28.0
	var area := Rect2((box.x - wide) / 2.0, HIGH + 4.0, wide, sport.panel.y)
	shadow(area, area.size.y / 2.0, 0.3)
	plate(rounded(area, area.size.y / 2.0), Color.WHITE, Color("e9edf2"))
	sport.paint_panel(self, Rect2(area.position + Vector2(14, 0), sport.panel), Color.WHITE, main, Color("b88a00"))


func panel_room() -> float:
	return super() + 1.0 if sport.has_panel(state) else 0.0


func _paint_news(text: String, shown: float) -> void:
	var top := HIGH + GAP + 21.0 * maxf(tabs_out(), tabs_out(true)) + panel_room()
	var wide := minf(width_of(text, "bold", 15), 640.0) + 34.0
	var area := Rect2(0, top, maxf(wide * shown, 26.0), 26)
	shadow(area, 13, 0.25)
	plate(rounded(area, 13), main.lightened(0.08), main)
	disc(area.position + Vector2(13, 13), 4.0, accent)
	label(Rect2(area.position + Vector2(24, 0), Vector2(wide - 34, 26)), text, "bold", 15, Color(1, 1, 1, clampf(shown * 5.0 - 4.0, 0.0, 1.0)), HORIZONTAL_ALIGNMENT_LEFT)
