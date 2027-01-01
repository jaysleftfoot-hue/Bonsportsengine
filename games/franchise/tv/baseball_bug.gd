class_name BaseballBug
extends FranchiseBug
## Baseball: hits next to the runs, half innings in place of a clock, and a panel with the bases, the count, the outs and
## the pitcher. While a pitch is on its way in, its speed stands where the pitcher was.
## In BseBugState.extra: on (three bases), count (balls and strikes), outs, pitcher, thrown, speed, pitch.

const DOT := Color("ffc629")


func _init() -> void:
	stat_name = "HITS"
	stat_tile = "HITS %d"
	stat_long = "HITS"
	word = "HOME RUN"
	is_all_series = false
	panel = Vector2(296, 28)


func read_box(state: BseBugState, game: Dictionary) -> void:
	var box: Dictionary = game["box"]
	state.stat.assign([int(box["hits"][1]), int(box["hits"][0])])
	var many := (box["line"][0] as Array).size()
	if many != 9:
		state.period = "%d INN" % many


func shout(said: String, design: String, _team: Object) -> String:
	return said.to_lower().capitalize() + "!" if design == "pill" else said


func paint_panel(bug: BseScorebug, area: Rect2, behind: Color, ink: Color, accent: Color) -> void:
	var now := bug.state.extra
	if now.is_empty():
		return
	var y := area.get_center().y
	var off := ink.lerp(behind, 0.72)
	# First base is on the right, second at the top.
	for k in 3:
		var spot := Vector2(area.position.x + 23, y + 4) + ([Vector2(10.5, 0), Vector2(0, -10.5), Vector2(-10.5, 0)][k] as Vector2)
		var half := 7.0
		bug.plate(PackedVector2Array([spot + Vector2(0, -half), spot + Vector2(half, 0), spot + Vector2(0, half), spot + Vector2(-half, 0)]), accent if now["on"][k] else off, accent if now["on"][k] else off)
	bug.label(Rect2(area.position.x + 46, area.position.y, 40, area.size.y), "%d-%d" % [now["count"][0], now["count"][1]], "clock", 20, ink)
	for k in 3:
		bug.disc(Vector2(area.position.x + 97 + k * 14, y - 4), 4.6, accent if k < int(now["outs"]) else off)
	bug.label(Rect2(area.position.x + 90, y + 2, 42, 11), "OUT" if int(now["outs"]) == 1 else "OUTS", "narrow", 10, ink.lerp(behind, 0.25))
	bug.draw_rect(Rect2(area.position.x + 139, area.position.y + 5, 1, area.size.y - 10), Color(ink, 0.3))
	var right := Rect2(area.position.x + 146, area.position.y, area.size.x - 152, area.size.y)
	if str(now.get("speed", "")) != "":
		bug.label(Rect2(right.position, Vector2(30, right.size.y)), str(now["speed"]), "clock", 21, accent, HORIZONTAL_ALIGNMENT_LEFT)
		bug.label(right.grow_individual(-33, 0, 0, 0), "MPH  " + str(now["pitch"]).to_upper(), "narrow", 16, ink, HORIZONTAL_ALIGNMENT_LEFT)
	else:
		bug.label(right.grow_individual(0, 0, -50, 0), str(now["pitcher"]).to_upper(), "narrow", 17, ink, HORIZONTAL_ALIGNMENT_LEFT)
		bug.label(Rect2(right.end.x - 46, right.position.y, 46, right.size.y), "P %d" % now["thrown"], "narrow", 17, accent, HORIZONTAL_ALIGNMENT_RIGHT)


## The Bon Series trophy: a ball on a flared stand.
func trophy(color: String) -> String:
	return "<path d='M16 2a8.500 8.500 0 1 1 0 17 8.500 8.500 0 0 1 0-17zM10.300 5.800c2.300 2.800 2.300 6.600 0 9.400l1.500 1.200c3-3.500 3-8.300 0-11.800zM21.700 5.800 20.200 4.600c-3 3.500-3 8.300 0 11.800l1.500-1.200c-2.300-2.800-2.300-6.600 0-9.400zM13.200 20h5.600l2.200 5.500h2.500V29h-15v-3.500H11z' fill='%s' fill-rule='evenodd'/>" % color
