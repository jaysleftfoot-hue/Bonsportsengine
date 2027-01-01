extends "res://bse/presentation/tv/bugs/bsn.gd"
## BonSportsNetwork, the second stage: a long rail across the top with silver score plates, a first line of gold, and the
## round or the series hanging below it.


func _init() -> void:
	box = Vector2(684, 42)
	place = Place.TOP


## How much shorter it is without the numbers in the middle.
var _less := 0.0


func _close_up() -> void:
	_less = 70.0
	box.x -= _less


func _paint() -> void:
	alert_tab(1, cut(Rect2(94, box.y - 6, 126, 28), 0, 0, 6, 6), "tall", 16, false, 6.0)
	alert_tab(0, cut(Rect2(434 - _less, box.y - 6, 126, 28), 0, 0, 6, 6), "tall", 16, false, 6.0)
	alert_tab(2, cut(Rect2(564 - _less, box.y - 6, 110, 28), 0, 0, 6, 6), "tall", 16, false, 6.0)
	_paint_story()
	frame(Rect2(Vector2.ZERO, box), 10, SILVER)
	thread(Vector2(8, box.y - 2), Vector2(box.x - 8, box.y - 2), accent, 2.0)
	mark(Rect2(14, 9, 68, 24))
	_paint_team(1)
	if _less == 0.0:
		label(Rect2(290, 3, 74, 14), sport.stat_name, "narrow", 15, SILVER)
		label(Rect2(290, 16, 36, 22), str(state.stat[1]), "tall", 20, ink)
		label(Rect2(328, 16, 36, 22), str(state.stat[0]), "tall", 20, ink)
		draw_line(Vector2(327, 19), Vector2(327, 36), Color(SILVER, 0.4), 1.0)
	_paint_team(0)
	if state.period == "":
		label(Rect2(566 - _less, 0, 110, box.y), state.clock, "tall", 25, ink)
	else:
		label(Rect2(564 - _less, 0, 42, box.y), state.period, "tall", 20, fresh(accent))
		label(Rect2(608 - _less, 0, 70, box.y), state.clock, "clock_tall", 28, ink)


func _paint_team(side: int) -> void:
	var look := looks[side]
	var left := 94.0 if side == 1 else 364.0 - _less
	var area := Rect2(left, 4, 196, 34)
	var plate_x := left + 150.0 if side == 1 else left
	var words_x := left if side == 1 else left + 46.0
	plate(rect_points(area), look["fill"], look["deep"])
	if is_goal(side):
		flood(rect_points(area), 14.0 if side == 1 else -14.0, side == 0)
		spaced(Rect2(words_x, 4, 150, 34), big_word(), "tall", 28, Color(look["ink"], goal_words()), lerpf(2.0, 12.0, _ease(_goal_age / 1.6)))
		gleam(rect_points(area), accent)
	else:
		crest(side, Rect2(words_x + (6.0 if side == 1 else 90.0), 5.5, 54, 31))
		team_label(side, Rect2(words_x + (68.0 if side == 1 else 8.0), 4, 74, 34), "tall", 29, look["ink"])
	if not is_goal(side):
		timeouts(side, Rect2(words_x + (76.0 if side == 1 else 16.0), 34, 58, 2.0), look["ink"])
	plate(rect_points(Rect2(plate_x, 4, 46, 34)), Color.WHITE, Color("bcc6d5"))
	score(side, Rect2(plate_x, 4, 46, 34), "tall", 33, dark)


func _paint_story() -> void:
	var line := story()
	if line == "":
		return
	# In the middle, or to the left of the panel if there is one.
	var area := Rect2((226 if not sport.has_panel(state) else 124) - _less / 2.0, box.y - 2, 202, 24)
	plate(cut(area, 0, 0, 8, 8), accent.lightened(0.2), accent.darkened(0.3))
	plate(cut(area.grow_individual(-1.5, 0, -1.5, -1.5), 0, 0, 7.4, 7.4), main, dark)
	label(area.grow_individual(-10, -2, -10, 0), line, "narrow", 17, ink)


## Right of the round, where the clock is.
func _paint_panel() -> void:
	_framed_panel(Rect2(box.x - 10.0 - sport.panel.x - 24.0, box.y - 6.0, sport.panel.x + 24.0, sport.panel.y + 9.0))


func news_top() -> float:
	return box.y + GAP + TAB * (1.0 if story() != "" or not sport.is_all_series else maxf(tabs_out(), tabs_out(true)))
