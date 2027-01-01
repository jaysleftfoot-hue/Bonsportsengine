class_name BseCoachBoard
extends Control
## The page on which a coach learns his skills: his card on the left, a web of the kinds of coaching in the middle with a badge
## at every end, and the skills of the chosen kind on the right. The game that shows it says how it draws words, boxes,
## buttons, pictures and faces, so it looks like that game.

## Something was learned, opened or given back, and the page has to be shown again.
signal changed(words: String)
signal coach_chosen(at: int)
## The user wants to see who can be hired for this job, or is done looking.
signal market(open: bool)
signal hired(coach: Dictionary)

const LEFT := 292.0
const RIGHT := 372.0
const GAP := 12.0

var tree: BseCoachTree
var staff: Array = []
var at := 0
var chosen := ""
## Whether the points of the coach shown are the user's to spend.
var may := false
## Who can be hired for this job, while the user is looking, and who of them is shown.
var others: Array = []
var looking := false
var pick := 0
## What a coach costs in words, and why he can't be hired ("" if he can): (coach) -> String.
var cost: Callable
var refuses: Callable
## More about an assistant, if the game has any: (coach) -> [[what, words], ...].
var also: Callable
## The facts on the card, if the game has its own: (coach) -> [[what, words], ...].
var facts_of: Callable
## Who is who on the buttons, if it isn't the jobs of the tree.
var names: Array = []
## Whether the first one is the boss of the others. Without one nobody is, and everybody's card says what he is like.
var has_boss := true
## Where the page is very low: everything on the left closer together.
var low := false
## What is left to spend, in words.
var purse := ""
## Lines under the card: [words, how many, of how many].
var goals: Array = []

# What the game brings.
## (on, place, words, how: "head" | "strong" | "label" | "body", size, color, alignment)
var say: Callable
## (on, place, title) -> the room inside
var panel: Callable
## (parent, place, words, does, main: bool) -> BaseButton
var press: Callable
## (on, name, place, color)
var icon: Callable
## (parent, coach, place)
var face: Callable
## (on, middle, radius): what is under the web. Empty for nothing.
var ground: Callable
## "hexagon", "plate" or "ball"
var shape := "hexagon"
var ink := Color.WHITE
var quiet := Color(1, 1, 1, 0.65)
var mark := Color("ffcf4a")
var good := Color("66d98f")
var faint := Color(1, 1, 1, 0.14)
var small := 14

var _web: Control
var _skills: Control
## Little height, so everything moves closer together.
var _tight := false
## How far the web is drawn right now, by kind. It grows to what the coach can do.
var _shown := {}
var _spots := {}


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_tight = size.y < 500
	looking = looking and at > 0 and not others.is_empty()
	pick = clampi(pick, 0, maxi(others.size() - 1, 0))
	if looking or chosen == "" or tree.kind(chosen).is_empty():
		chosen = tree.main_kind(coach())
	if chosen == "":
		chosen = tree.kinds[0]["id"]
	_card()
	_draw_web()
	if looking:
		_offers()
	else:
		_list()


func coach() -> Dictionary:
	return others[pick] if looking else staff[at]


func _sheet(place: Rect2) -> Control:
	var made := Control.new()
	made.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(made)
	made.position = place.position
	made.size = place.size
	return made


# The coach

func _card() -> void:
	var one := coach()
	var sheet := _sheet(Rect2(0, 0, LEFT, size.y))
	var names_: Array = names if not names.is_empty() else tree.jobs
	var tall := 26.0 if low else 32.0
	for i in names_.size():
		var button: BaseButton = press.call(sheet, Rect2(0, i * (tall + 4), LEFT, tall), names_[i], func() -> void: coach_chosen.emit(i), i == at)
		button.tooltip_text = staff[i]["name"]
	var top := names_.size() * (tall + 4) + 4
	var level := tree.level_of(one)
	var free := tree.points(one)
	sheet.draw.connect(func() -> void:
		var room: Rect2 = panel.call(sheet, Rect2(0, top, LEFT, size.y - top), "")
		var y := room.position.y
		# His level in a thick ring, with the way to the next one around it.
		var middle := Vector2(room.end.x - 52, y + (46 if low else 62))
		sheet.draw_circle(middle, 50, Color(0, 0, 0, 0.35), true, -1, true)
		sheet.draw_arc(middle, 42, 0, TAU, 72, faint, 13, true)
		sheet.draw_arc(middle, 42, -PI / 2, -PI / 2 + TAU * maxf(tree.progress_of(one), 0.01), 72, mark, 11, true)
		say.call(sheet, Rect2(middle - Vector2(40, 26), Vector2(80, 36)), str(level), "head", small + 18, ink, HORIZONTAL_ALIGNMENT_CENTER)
		say.call(sheet, Rect2(middle + Vector2(-40, 8), Vector2(80, 16)), "LEVEL", "label", small - 2, quiet, HORIZONTAL_ALIGNMENT_CENTER)
		y += 94 if low else (112 if _tight else 132)
		say.call(sheet, Rect2(room.position.x, y, room.size.x, 30), one["name"], "head", small + 9, ink, HORIZONTAL_ALIGNMENT_LEFT)
		y += 26 if low else 30
		var main := tree.main_kind(one)
		say.call(sheet, Rect2(room.position.x, y, room.size.x, 22), "%s, age %d" % [tree.kind(main)["name"] if main != "" else "No style yet", int(one["age"])], "strong", small + 1, Color(str(tree.kind(main)["color"])).lightened(0.25) if main != "" else quiet, HORIZONTAL_ALIGNMENT_LEFT)
		y += 24 if low else 28
		var points_ := 27.0 if _tight else 46.0
		sheet.draw_rect(Rect2(room.position.x, y, room.size.x, points_), Color(mark, 0.16 if free > 0 else 0.0))
		sheet.draw_rect(Rect2(room.position.x, y, 4, points_), mark if free > 0 else faint)
		say.call(sheet, Rect2(room.position.x + 14, y, 64, points_), str(free), "head", small + (10 if _tight else 16), mark if free > 0 else quiet, HORIZONTAL_ALIGNMENT_LEFT)
		say.call(sheet, Rect2(room.position.x + 74, y, room.size.x - 78, points_), ("point" if free == 1 else "points") + (" to spend" if may else " he saves up"), "strong", small + 1, ink, HORIZONTAL_ALIGNMENT_LEFT)
		y += points_ + (4 if _tight else 8)
		var facts: Array = [["Record", "%d-%d" % [int(one["won"]), int(one["beaten"])]]] if at == 0 else [["Years with you", str(int(one["years"]))] if not looking else ["Now", str(one.get("was", "Free"))]]
		if facts_of.is_valid():
			facts = facts_of.call(one)
		elif at > 0 and cost.is_valid():
			facts.append(["A year", cost.call(one)])
		facts.append(["Next level", "%d of %d XP" % [int(one["xp"]) - tree.need(level), tree.need(level + 1) - tree.need(level)] if level < BseCoachTree.TOP else "The top"])
		if _tight and at > 0 and not facts_of.is_valid():
			facts.remove_at(1)
		if at > 0 and also.is_valid():
			facts.append_array(also.call(one))
		for fact: Array in facts:
			say.call(sheet, Rect2(room.position.x, y, room.size.x, 22), fact[0], "label", small, quiet, HORIZONTAL_ALIGNMENT_LEFT)
			say.call(sheet, Rect2(room.position.x, y, room.size.x, 22), fact[1], "strong", small, ink, HORIZONTAL_ALIGNMENT_RIGHT)
			y += 20 if _tight else 22
		y += 2 if _tight else 8
		if at > 0 or not has_boss:
			var like := tree.nature(one)
			if not like.is_empty():
				say.call(sheet, Rect2(room.position.x, y, room.size.x, 22), like["name"], "strong", small + 2, mark, HORIZONTAL_ALIGNMENT_LEFT)
				say.call(sheet, Rect2(room.position.x, y + 22, room.size.x, 62), like["words"], "body", small, ink, HORIZONTAL_ALIGNMENT_LEFT)
			return
		if goals.is_empty():
			return
		say.call(sheet, Rect2(room.position.x, y, room.size.x, 22), "Season goals", "strong", small + 1, ink, HORIZONTAL_ALIGNMENT_LEFT)
		y += 21 if _tight else 24
		# All of them always fit: closer together, and without the bars where the page is full.
		var step := clampf((room.end.y - y) / goals.size(), 17.0, 33.0)
		for goal: Array in goals:
			var done: bool = goal[1] >= goal[2]
			say.call(sheet, Rect2(room.position.x, y, room.size.x, 20), goal[0], "label", small, ink if not done else good, HORIZONTAL_ALIGNMENT_LEFT)
			say.call(sheet, Rect2(room.position.x, y, room.size.x, 20), "Done" if done else "%d of %d" % [goal[1], goal[2]], "strong", small, good if done else quiet, HORIZONTAL_ALIGNMENT_RIGHT)
			if step >= 27.0:
				_bar(sheet, Rect2(room.position.x, y + 21, room.size.x, 5), goal[1] / maxf(goal[2], 1.0), good if done else mark)
			y += step)
	if face.is_valid():
		face.call(sheet, one, Rect2(10, top + 6, 118 if low else (140 if _tight else 158), 98 if low else (117 if _tight else 132)))


func _bar(on: CanvasItem, place: Rect2, share: float, color: Color) -> void:
	on.draw_rect(place, faint)
	on.draw_rect(Rect2(place.position, Vector2(place.size.x * clampf(share, 0.0, 1.0), place.size.y)), color)


# The web

func _draw_web() -> void:
	var place := Rect2(LEFT + GAP, 0, size.x - LEFT - RIGHT - GAP * 2, size.y)
	_web = _sheet(place)
	var many := tree.kinds.size()
	var middle := place.size / 2 + Vector2(0, -4)
	var reach := Vector2(place.size.x / 2 - 66, place.size.y / 2 - 62)
	var radius := minf(reach.x, reach.y) - 34
	for i in many:
		var kind: Dictionary = tree.kinds[i]
		var turn := Vector2.from_angle(-PI / 2 + TAU * i / many)
		_spots[kind["id"]] = middle + Vector2(turn.x * minf(reach.x, radius + 78), turn.y * minf(reach.y, radius + 58))
		var button := Button.new()
		button.flat = true
		button.accessibility_name = kind["name"]
		button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		for state: String in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
			button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		_web.add_child(button)
		button.size = Vector2(112, 88)
		button.position = _spots[kind["id"]] - Vector2(56, 38)
		button.pressed.connect(func() -> void:
			chosen = kind["id"]
			_web.queue_redraw()
			if not looking:
				_list())
		for change: Signal in [button.mouse_entered, button.mouse_exited, button.focus_entered, button.focus_exited]:
			change.connect(_web.queue_redraw)
		button.set_meta("kind", kind["id"])
		_shown[kind["id"]] = 0.0
	_web.draw.connect(func() -> void: _paint_web(middle, radius))
	if DisplayServer.get_name() == "headless":
		_grow(1.0)
		return
	var tween := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_method(_grow, 0.0, 1.0, 0.7)


func _grow(share: float) -> void:
	for kind: String in _shown:
		_shown[kind] = tree.strength(coach(), kind) * share
	_web.queue_redraw()


func _paint_web(middle: Vector2, radius: float) -> void:
	if ground.is_valid():
		ground.call(_web, middle, radius)
	var many := tree.kinds.size()
	var ends := PackedVector2Array()
	for i in many:
		ends.append(Vector2.from_angle(-PI / 2 + TAU * i / many))
	for ring in range(1, 5):
		var line := PackedVector2Array()
		for i in many + 1:
			line.append(middle + ends[i % many] * radius * ring / 4.0)
		if shape == "hexagon":
			_web.draw_polyline(line, Color(ink, 0.30 if ring == 4 else 0.13), 2.0 if ring == 4 else 1.2, true)
		else:
			_web.draw_arc(middle, radius * ring / 4.0, 0, TAU, 96, Color(ink, 0.30 if ring == 4 else 0.13), 2.0 if ring == 4 else 1.2, true)
	for end in ends:
		_web.draw_line(middle, middle + end * radius, Color(ink, 0.13), 1.2, true)
	# What the whole staff can do, behind what this coach can do.
	var all := PackedVector2Array()
	var own := PackedVector2Array()
	for i in many:
		var id: String = tree.kinds[i]["id"]
		var sum := 0.0
		for k in staff.size():
			sum += tree.strength(staff[k], id) * tree.share(k, id)
		all.append(middle + ends[i] * radius * (0.05 + 0.95 * minf(sum, 1.0)))
		own.append(middle + ends[i] * radius * (0.05 + 0.95 * _shown[id]))
	_fill(middle, all, Color(ink, 0.10))
	_fill(middle, own, Color(mark, 0.42))
	own.append(own[0])
	_web.draw_polyline(own, mark, 3.0, true)
	for i in many:
		_web.draw_circle(own[i], 4.5, mark.lightened(0.4), true, -1, true)
	for button: Node in _web.get_children():
		if button.has_meta("kind"):
			_badge(button.get_meta("kind"), (button as Button).is_hovered() or (button as Button).has_focus())


## In slices from the middle, because a web can be any shape.
func _fill(middle: Vector2, points: PackedVector2Array, color: Color) -> void:
	for i in points.size():
		var next := points[(i + 1) % points.size()]
		if absf((points[i] - middle).cross(next - middle)) > 1.0:
			_web.draw_colored_polygon(PackedVector2Array([middle, points[i], next]), color)


func _badge(id: String, hot: bool) -> void:
	var kind := tree.kind(id)
	var spot: Vector2 = _spots[id]
	var open := tree.is_open(coach(), id)
	var lit := id == chosen
	var size_ := 30.0 if lit or hot else 27.0
	badge(_web, spot, size_, kind, open, lit or hot)
	var done := 0
	for skill: Dictionary in kind["skills"]:
		done += BseCoachTree.step_of(coach(), skill["id"])
	say.call(_web, Rect2(spot + Vector2(-66, 28), Vector2(132, 20)), kind["name"], "strong", small + (1 if lit else 0), ink if lit or hot else (quiet if not open else Color(ink, 0.88)), HORIZONTAL_ALIGNMENT_CENTER)
	if done > 0:
		var from := spot + Vector2(20, -22)
		_web.draw_circle(from, 11, mark, true, -1, true)
		say.call(_web, Rect2(from - Vector2(11, 10), Vector2(22, 20)), str(done), "strong", small - 1, Color("0b0d11"), HORIZONTAL_ALIGNMENT_CENTER)


## The badge of a kind: its color and picture in the shape of this sport.
func badge(on: CanvasItem, spot: Vector2, radius: float, kind: Dictionary, open: bool, lit: bool) -> void:
	var color := Color(str(kind["color"])) if open else Color("4a4f57")
	var outside := outline(spot, radius + 4)
	on.draw_colored_polygon(outline(spot + Vector2(0, 3), radius + 5), Color(0, 0, 0, 0.45))
	on.draw_colored_polygon(outside, Color.WHITE if lit else Color("c9ced6") if open else Color("6d737c"))
	on.draw_colored_polygon(outline(spot, radius), color.darkened(0.45))
	# Lighter on top, like enamel.
	var face_ := outline(spot, radius - 1.5)
	var shades := PackedColorArray()
	for point in face_:
		shades.append(color.lightened(0.16).lerp(color.darkened(0.30), clampf((point.y - spot.y) / radius * 0.5 + 0.5, 0.0, 1.0)))
	on.draw_polygon(face_, shades)
	if shape == "ball":
		on.draw_arc(spot, radius * 0.99, 0, TAU, 40, Color(0, 0, 0, 0.28), 1.6, true)
	icon.call(on, kind["icon"] if open else "lock", Rect2(spot - Vector2.ONE * radius * 0.58, Vector2.ONE * radius * 1.16), Color.WHITE)


func outline(spot: Vector2, radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	match shape:
		"hexagon":
			for i in 6:
				points.append(spot + Vector2.from_angle(PI / 6 + TAU * i / 6) * radius * 1.06)
		"plate":
			# Home plate, point down.
			for corner: Vector2 in [Vector2(-0.92, -0.86), Vector2(0.92, -0.86), Vector2(0.92, 0.22), Vector2(0, 1.12), Vector2(-0.92, 0.22)]:
				points.append(spot + corner * radius)
		_:
			for i in 40:
				points.append(spot + Vector2.from_angle(TAU * i / 40) * radius)
	return points


# The skills

func _list() -> void:
	if _skills:
		_skills.queue_free()
		remove_child(_skills)
	var one := coach()
	var kind := tree.kind(chosen)
	_skills = _sheet(Rect2(size.x - RIGHT, 0, RIGHT, size.y))
	var sheet := _skills
	var open := tree.is_open(one, chosen)
	var list: Array = kind["skills"]
	var top := 114.0 if _tight else 156.0
	var hires := at > 0 and refuses.is_valid()
	var foot := 46.0 if may or hires else 4.0
	var tall := minf((size.y - top - foot - 8) / list.size(), 104.0)
	var perk: Dictionary = kind.get("perk", {})
	var has_perk: bool = tree.main_kind(one) == chosen and not tree.perk(one).is_empty()
	sheet.draw.connect(func() -> void:
		var room: Rect2 = panel.call(sheet, Rect2(0, 0, RIGHT, size.y - foot), "")
		badge(sheet, Vector2(36, 34) if _tight else Vector2(44, 50), 20.0 if _tight else 28.0, kind, open, true)
		say.call(sheet, Rect2(70 if _tight else 88, 16 if _tight else 12, RIGHT - 98, 32), kind["name"], "head", small + 10, ink, HORIZONTAL_ALIGNMENT_LEFT)
		if not _tight:
			say.call(sheet, Rect2(88, 44, RIGHT - 100, 48), kind.get("about", ""), "body", small, quiet, HORIZONTAL_ALIGNMENT_LEFT)
		if not perk.is_empty():
			var line := Rect2(room.position.x, 62 if _tight else 98, room.size.x, 48)
			sheet.draw_rect(line, Color(mark, 0.18) if has_perk else Color(ink, 0.05))
			say.call(sheet, Rect2(line.position + Vector2(10, 3), Vector2(line.size.x - 20, 20)), "Perk is active" if has_perk else "Perk: master a skill of your main style", "label", small - 1, mark if has_perk else quiet, HORIZONTAL_ALIGNMENT_LEFT)
			say.call(sheet, Rect2(line.position + Vector2(10, 22), Vector2(line.size.x - 20, 22)), perk["words"], "strong", small + 1, ink, HORIZONTAL_ALIGNMENT_LEFT)
		if not open:
			var done := tree.deeds(one, chosen)
			var y := top + 14
			icon.call(sheet, "lock", Rect2(RIGHT / 2 - 24, y, 48, 48), quiet)
			say.call(sheet, Rect2(room.position.x, y + 56, room.size.x, 28), done[2], "strong", small + 3, ink, HORIZONTAL_ALIGNMENT_CENTER)
			_bar(sheet, Rect2(room.position.x + 20, y + 92, room.size.x - 40, 14), done[0] / maxf(done[1], 1.0), good if done[0] >= done[1] else mark)
			say.call(sheet, Rect2(room.position.x, y + 110, room.size.x, 24), "%d of %d" % [done[0], done[1]], "strong", small + 1, quiet, HORIZONTAL_ALIGNMENT_CENTER)
			say.call(sheet, Rect2(room.position.x, y + 134, room.size.x, 48), "Then it opens for %d points." % BseCoachTree.OPENING, "label", small, quiet, HORIZONTAL_ALIGNMENT_CENTER)
			return
		for i in list.size():
			var skill: Dictionary = list[i]
			var now := BseCoachTree.step_of(one, skill["id"])
			var line := Rect2(room.position.x, top + i * tall, room.size.x, tall - 6)
			sheet.draw_rect(line, Color(ink, 0.06))
			sheet.draw_rect(Rect2(line.position, Vector2(4, line.size.y)), Color(str(kind["color"])) if now > 0 else faint)
			var step_ := (line.size.y - 4) / 3.0 if _tight else 21.0
			var wide := line.size.x - (118 if may and now < BseCoachTree.STEPS else 24)
			say.call(sheet, Rect2(line.position + Vector2(14, 2 if _tight else 5), Vector2(line.size.x - 120, step_ + 3)), skill["name"], "strong", small + (1 if _tight else 3), ink, HORIZONTAL_ALIGNMENT_LEFT)
			for k in BseCoachTree.STEPS:
				var pip := Rect2(line.end.x - 100 + k * 31, line.position.y + 12, 27, 10)
				sheet.draw_rect(pip, mark if k < now else faint)
			say.call(sheet, Rect2(line.position + Vector2(14, step_ + 2 if _tight else 28.0), Vector2(wide, step_)), skill.get("words", ""), "label", small - (1 if _tight else 0), quiet, HORIZONTAL_ALIGNMENT_LEFT)
			var says := tree.told(skill, now) if now > 0 else ""
			if now < BseCoachTree.STEPS:
				var next := tree.told(skill, now + 1)
				says = "Next: %s" % next if now == 0 else "%s, next %s" % [BseCoachTree.amount(skill, now), next]
			say.call(sheet, Rect2(line.position + Vector2(14, step_ * 2 + 2 if _tight else 47.0), Vector2(wide, step_ if _tight else line.size.y - 49)), says, "strong", small - (1 if _tight else 0), good if now > 0 else ink, HORIZONTAL_ALIGNMENT_LEFT))
	if hires:
		press.call(sheet, Rect2(0, size.y - 38, RIGHT, 38), "Hire somebody else", func() -> void: market.emit(true), true)
	if not may:
		return
	if not open:
		var button: BaseButton = press.call(sheet, Rect2(24, top + 196, RIGHT - 48, 42), "Open for %d points" % BseCoachTree.OPENING, _opens, true)
		button.disabled = tree.shut(one, chosen) != ""
	else:
		for i in list.size():
			var id: String = list[i]["id"]
			var now := BseCoachTree.step_of(one, id)
			if now >= BseCoachTree.STEPS:
				continue
			var button: BaseButton = press.call(sheet, Rect2(RIGHT - 116, top + i * tall + tall - 40, 98, 30), "Learn (%d)" % BseCoachTree.PRICES[now], _learns.bind(id), tree.problem(one, id) == "")
			button.disabled = tree.problem(one, id) != ""
	var again := "Start over (free)" if not one.get("restarted", false) else "Start over (costs %d points)" % BseCoachTree.RESTART
	var reset: BaseButton = press.call(sheet, Rect2(0, size.y - 38, RIGHT, 38), again, func() -> void:
		tree.start_over(coach())
		changed.emit("All points are back. Spend them again."), false)
	reset.disabled = tree.spent(one) <= (one["opened"] as Array).size() * BseCoachTree.OPENING


func _learns(id: String) -> void:
	if tree.learn(coach(), id):
		changed.emit("%s: step %d of %d." % [tree.skill(id)["name"], BseCoachTree.step_of(coach(), id), BseCoachTree.STEPS])


func _opens() -> void:
	if tree.open(coach(), chosen):
		changed.emit("%s is open." % tree.kind(chosen)["name"])


# Hiring

## Everybody who can be had for this job. The one who is picked shows his card and his web.
func _offers() -> void:
	var sheet := _sheet(Rect2(size.x - RIGHT, 0, RIGHT, size.y))
	var top := 58.0
	var foot := 92.0
	var tall := minf((size.y - top - foot) / others.size(), 62.0)
	sheet.draw.connect(func() -> void:
		var room: Rect2 = panel.call(sheet, Rect2(0, 0, RIGHT, size.y - foot + 4), "")
		say.call(sheet, Rect2(room.position.x, 8, room.size.x, 26), tree.jobs[at], "head", small + 6, ink, HORIZONTAL_ALIGNMENT_LEFT)
		say.call(sheet, Rect2(room.position.x, 33, room.size.x, 20), purse, "label", small, quiet, HORIZONTAL_ALIGNMENT_LEFT)
		for i in others.size():
			var one: Dictionary = others[i]
			var line := Rect2(8, top + i * tall, RIGHT - 16, tall - 4)
			var kind := tree.kind(tree.main_kind(one) if tree.main_kind(one) != "" else one["kind"])
			var can: bool = refuses.call(one) == ""
			sheet.draw_rect(line, Color(mark, 0.24) if i == pick else Color(ink, 0.06))
			sheet.draw_rect(Rect2(line.position, Vector2(4, line.size.y)), Color(str(kind["color"])))
			say.call(sheet, Rect2(line.position.x + 10, line.position.y, 38, line.size.y), str(tree.level_of(one)), "head", small + 10, mark if can else quiet, HORIZONTAL_ALIGNMENT_CENTER)
			var half := line.size.y / 2
			say.call(sheet, Rect2(line.position.x + 56, line.position.y + 3, 200, half - 2), one["name"], "strong", small + 1, ink if can else quiet, HORIZONTAL_ALIGNMENT_LEFT)
			say.call(sheet, Rect2(line.position.x + 56, line.position.y + half - 1, 230, half - 2), "%s, %s" % [kind["name"], str(tree.nature(one).get("name", "")).to_lower()], "label", small - 1, quiet, HORIZONTAL_ALIGNMENT_LEFT)
			say.call(sheet, Rect2(line.position.x, line.position.y + 3, line.size.x - 10, half - 2), cost.call(one), "strong", small, ink if can else quiet, HORIZONTAL_ALIGNMENT_RIGHT))
	for i in others.size():
		var button := Button.new()
		button.flat = true
		button.accessibility_name = "%s, level %d" % [others[i]["name"], tree.level_of(others[i])]
		button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		for state: String in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
			button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		sheet.add_child(button)
		button.position = Vector2(8, top + i * tall)
		button.size = Vector2(RIGHT - 16, tall - 4)
		button.pressed.connect(func() -> void:
			pick = i
			_again())
	var why: String = refuses.call(coach())
	var take: BaseButton = press.call(sheet, Rect2(0, size.y - 82, RIGHT, 40), "Hire %s" % coach()["name"], func() -> void: hired.emit(coach()), why == "")
	take.disabled = why != ""
	take.tooltip_text = why
	press.call(sheet, Rect2(0, size.y - 38, RIGHT, 38), "Keep %s" % staff[at]["name"], func() -> void: market.emit(false), false)


func _again() -> void:
	for one in get_children():
		remove_child(one)
		one.queue_free()
	_skills = null
	chosen = ""
	_ready()
