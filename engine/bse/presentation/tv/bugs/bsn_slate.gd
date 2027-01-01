extends "res://bse/presentation/tv/bugs/bsn.gd"
## BonSportsNetwork, the first rounds: a small dark slate in the corner, in silver.


func _init() -> void:
	box = Vector2(268, 104)
	place = Place.TOP_LEFT


func _close_up() -> void:
	box.y -= 19.0


func _paint() -> void:
	for side: int in [1, 0]:
		alert_tab(side, cut(_tab(side), 0, 0, 6, 6), "tall", 16, false, 6.0)
	alert_tab(2, cut(_tab(2), 0, 0, 6, 6), "tall", 16, false, 6.0)
	frame(Rect2(Vector2.ZERO, box), 9, SILVER)
	mark(Rect2(12, 5, 56, 20))
	draw_line(Vector2(80, 7), Vector2(80, 23), Color(SILVER, 0.4), 1.0)
	if state.period == "":
		label(Rect2(86, 2, 172, 27), state.clock, "tall", 23, ink)
	else:
		label(Rect2(86, 2, 66, 27), state.period, "narrow", 19, fresh(SILVER))
		label(Rect2(160, 2, 96, 27), state.clock, "clock_tall", 25, ink)
	for side: int in [1, 0]:
		_paint_team(side, 2.0 if side == 1 else 135.0)
	if sport.stat_name != "":
		label(Rect2(10, 64, 40, 18), str(state.stat[1]), "tall", 18, ink)
		label(Rect2(60, 64, 148, 18), sport.stat_long, "narrow", 16, SILVER)
		label(Rect2(218, 64, 40, 18), str(state.stat[0]), "tall", 18, ink)
		draw_line(Vector2(10, 83), Vector2(box.x - 10, 83), Color(SILVER, 0.3), 1.0)
	label(Rect2(12, box.y - 19, box.x - 24, 16), story() if story() != "" or not sport.is_all_series else str(network["name"]).to_upper(), "narrow", 17, ink)


func _tab(which: int) -> Rect2:
	var x: float
	var wide: float
	if sport.has_long_tabs:
		x = [135.0, 10.0, 68.0][which]
		wide = 132.0 if which == 2 else 123.0
	else:
		x = [172.0, 8.0, 98.0][which]
		wide = 72.0 if which == 2 else 88.0
	return Rect2(x, box.y - 6, wide, 28)


func panel_metal() -> Color:
	return SILVER


func _paint_team(side: int, x: float) -> void:
	var look := looks[side]
	var area := Rect2(x, 30, 131, 33)
	plate(rect_points(area), look["fill"], look["deep"])
	draw_rect(Rect2(x, 30, 131, 2), look["trim"])
	if is_goal(side):
		flood(rect_points(area), 12.0)
		label(Rect2(x + 6, 31, 84, 32), big_word(), "tall", 27, Color(look["ink"], goal_words()))
		gleam(rect_points(area), SILVER)
	else:
		crest(side, Rect2(x + 5, 33, 28, 28))
		team_label(side, Rect2(x + 36, 31, 52, 32), "tall", 26, look["ink"])
	if not is_goal(side):
		timeouts(side, Rect2(x + 38, 59, 48, 2.0), look["ink"])
	score(side, Rect2(x + 90, 31, 38, 32), "tall", 33, look["ink"])
