class_name FootballBug
extends FranchiseBug
## Football: yards next to the points, timeouts, a line below whoever has the ball, and a panel with down and distance, where
## the ball is and the play clock. In BseBugState.extra: down, to_go (0 is goal to go), spot (such as "BOS 35"), play_clock.

const DOWNS: Array[String] = ["", "1ST", "2ND", "3RD", "4TH"]


func _init() -> void:
	stat_name = "YARDS"
	stat_tile = "YDS %d"
	stat_long = "TOTAL YARDS"
	word = "TOUCHDOWN"
	most_timeouts = 3
	panel = Vector2(256, 28)


func read_box(state: BseBugState, game: Dictionary) -> void:
	var total: Array = game["box"]["total"]
	for side in 2:
		state.stat[side] = int(total[1 - side]["pass"]) + int(total[1 - side]["run"])
	if game["box"]["extra"]:
		state.period = "OT"


func paint_panel(bug: BseScorebug, area: Rect2, behind: Color, ink: Color, accent: Color) -> void:
	var now := bug.state.extra
	if now.is_empty():
		return
	var down := int(now["down"])
	var words := "KICKOFF" if down == 0 else "%s & %s" % [DOWNS[down], "GOAL" if int(now["to_go"]) <= 0 else str(now["to_go"])]
	bug.label(Rect2(area.position.x + 6, area.position.y, 98, area.size.y), words, "bold", 19, ink)
	bug.draw_rect(Rect2(area.position.x + 109, area.position.y + 5, 1, area.size.y - 10), Color(ink, 0.3))
	bug.label(Rect2(area.position.x + 115, area.position.y, 86, area.size.y), str(now["spot"]), "narrow", 18, ink)
	var left := int(now["play_clock"])
	var clock := Rect2(area.end.x - 48, area.position.y + 3, 42, area.size.y - 6)
	var hot := left <= 5
	bug.plate(BseScorebug.rect_points(clock), BseScorebug.HURRY if hot else accent, BseScorebug.HURRY if hot else accent)
	bug.label(clock, ":%02d" % left, "clock", 17, BseInk.ink_on(BseScorebug.HURRY if hot else accent))


## The Bon Bowl trophy: a ball standing on its tip.
func trophy(color: String) -> String:
	return "<path d='M21.500 2C25 8 22 17 14.500 20 9.500 14 13.500 5 21.500 2zM15.200 14.600l1.100.9 4.300-6.200-1.100-.9zM16 9.800l3.800 2.800.7-1-3.800-2.800zM14.700 11.900l3.800 2.800.7-1-3.800-2.800zM12.500 20.500h5.500l2.500 5H24V29H8v-3.500h2.500z' fill='%s' fill-rule='evenodd'/>" % color
