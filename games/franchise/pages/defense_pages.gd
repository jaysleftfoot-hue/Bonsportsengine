class_name DefensePages
extends RefCounted
## The defensive coordinator's playbook: his fronts and every call that is played from them, drawn out with who covers what and who comes.

const RUSH := Color("ff6b52")
const MAN := Color("7fd4ff")
const ZONE := Color("ffd75e")
const DEEP := Color("9fe08a")
const SPOTS := ["E", "T", "T", "E", "M", "S", "W", "C", "SS", "C", "FS"]
## Where the offense stands in a drawing: [yards behind the ball, yards to the side], by the numbers the calls use.
const OURS := [[0.5, -4.0], [0.5, -2.0], [0.5, 0.0], [0.5, 2.0], [0.5, 4.0], [0.6, 5.8], [5.0, 0.0], [5.6, -2.4], [0.5, -21.0], [1.2, -12.0], [0.5, 21.0]]


static func book(on: Canvas) -> void:
	var look := on.look
	var shown: Array[String] = [on.app.get_meta("front", "4-3 Over")]
	var one := DefenseBook.of(on.club)
	var has: Dictionary = one["calls"]
	var count := {}
	for name: String in has:
		count[GridCalls.CALLS[name]["front"]] = int(count.get(GridCalls.CALLS[name]["front"], 0)) + 1
	var fronts := GridCalls.FRONTS.keys().filter(func(front: String) -> bool: return count.has(front))
	fronts.sort_custom(func(a: String, b: String) -> bool: return one["fronts"][a] > one["fronts"][b])
	if not shown[0] in fronts:
		shown[0] = fronts[0]
	on.paint(func(to: Canvas) -> void:
		var room := look.panel(to, Rect2(24, 104, 266, 572), "%s's defense" % str(on.club.staff[2]["name"]).get_slice(" ", 1))
		look.say(to, Rect2(room.position.x, room.position.y - 2, room.size.x, 32), (one["name"] as String).to_upper(), look.head, 21, look.ink)
		look.say(to, Rect2(room.position.x, room.position.y + 28, room.size.x, 20), one["style"], look.strong, 15, look.mark)
		look.say(to, Rect2(room.position.x, room.position.y + 28, room.size.x, 20), "%d calls" % has.size(), look.label, 14, look.quiet, HORIZONTAL_ALIGNMENT_RIGHT)
		look.tell(to, Rect2(room.position.x, room.position.y + 52, room.size.x, 44), one["about"], 14, look.quiet)
		look.say(to, Rect2(room.position.x, room.position.y + 392, room.size.x, 22), "Who is on the field", look.strong, 15, look.mark)
		look.tell(to, Rect2(room.position.x, room.position.y + 416, room.size.x, 84), "%s. %s." % [_who(shown[0]), GridCalls.FRONTS[shown[0]]["about"]], 14, look.ink))
	var middle := on.sheet(Rect2(302, 104, 462, 572))
	var side := on.sheet(Rect2(776, 104, 480, 572))
	var show := func(front: String) -> void:
		shown[0] = front
		on.app.set_meta("front", front)
		on.queue_redraw()
		middle.wipe()
		var names: Array = GridCalls.CALLS.keys().filter(func(name: String) -> bool: return GridCalls.CALLS[name]["front"] == front and has.has(name))
		middle.paint(func(to: Canvas) -> void: look.panel(to, Rect2(Vector2.ZERO, middle.size), front, "%d calls" % names.size()))
		var calls := DataTable.make(middle, Rect2(8, 40, 446, 524), [["Call", 2.3, "strong", func(name: String) -> String: return GridCalls.CALLS[name]["idea"]], ["Plays", 1.2, "text", func(name: String) -> String: return _sort(name)], ["Rush", 0.7, "num", func(name: String) -> int: return GridCalls.rushers(name)], ["Deep", 0.7, "num", func(name: String) -> int: return GridCalls.idea(name)["cover"]]], names, 30)
		calls.chosen.connect(func(name: String) -> void: 
			on.app.set_meta("call", name)
			_card(on, side, name))
		calls.pick(maxi(names.find(on.app.get_meta("call", "")), 0))
	var table := DataTable.make(on, Rect2(30, 296, 254, 236), [["Front", 2, "strong", func(name: String) -> String: return name], ["Calls", 0.8, "num", func(name: String) -> int: return count[name]]], fronts, 30)
	table.chosen.connect(show)
	Press.make(on, Rect2(38, 254, 238, 38), "Coordinators for hire", func() -> void: on.app.dive(BookPages.hire.bind(2), "Defensive coordinators"), "main")
	table.pick(maxi(fronts.find(shown[0]), 0))


static func _sort(name: String) -> String:
	var its := GridCalls.idea(name)
	var plays: String = {"man": "Man", "zone": "Zone", "match": "Match"}[its["plays"]]
	return plays + " blitz" if its.get("blitz", false) else plays


## "4 linemen, 3 linebackers, 4 backs".
static func _who(front: String) -> String:
	var many := [0, 0, 0]
	for place: String in GridCalls.people(front + " " + str(GridCalls.BOOK[front][0]) if front != "Goal Line" else str(GridCalls.BOOK[front][0])):
		many[0 if place in ["LE", "RE", "DT"] else 1 if place.ends_with("LB") else 2] += 1
	return "%d linemen, %d linebackers, %d defensive backs" % many


static func _card(on: Canvas, side: Canvas, name: String) -> void:
	var look := on.look
	var its := GridCalls.idea(name)
	side.wipe()
	side.paint(func(to: Canvas) -> void:
		look.panel(to, Rect2(Vector2.ZERO, side.size), name)
		diagram(to, Rect2(10, 40, 460, 380), name)
		var x := 14.0
		for row: Array in [[RUSH, "Rushes"], [MAN, "Covers a man"], [ZONE, "Short zone"], [DEEP, "Deep zone"]]:
			to.draw_circle(Vector2(x + 6, 436), 5.5, row[0], true, -1, true)
			look.say(to, Rect2(x + 17, 425, 100, 22), row[1], look.label, 13, look.quiet)
			x += 114.0
		look.tell(to, Rect2(14, 454, 452, 44), its["about"], 16, look.ink)
		var best: Array = ["on ordinary downs", "with a yard or two to go", "on long downs", "at the goal line"]
		var much: Array = []
		for i in 4:
			much.append(float(its["for"][i]) * float(GridCalls.front(name)["for"][i]) / [1.0, 1.0, 1.6, 2.0][i])
		look.say(to, Rect2(14, 508, 452, 22), "Called most %s" % best[much.find(much.max())], look.strong, 15, look.mark)
		look.say(to, Rect2(14, 532, 452, 22), "%d rush, %d cover, %d of them deep" % [GridCalls.rushers(name), 11 - GridCalls.rushers(name), its["cover"]], look.label, 14, look.quiet))


## The call from behind the defense's line: the offense below, everybody's job drawn out.
static func diagram(to: Canvas, place: Rect2, name: String, small := false) -> void:
	var rows := stands(name)
	to.draw_rect(place, Color("1f5133"))
	var part := 0.45 if small else 1.0
	var yard := place.size.x / 54.0
	var tall := place.size.y / 36.0
	var line := place.end.y - tall * 8.0
	var at := func(deep: float, aside: float) -> Vector2: return Vector2(clampf(place.get_center().x + aside * yard, place.position.x + 8, place.end.x - 8), clampf(line - deep * tall, place.position.y + 8, place.end.y - 8))
	for k in 6:
		to.draw_rect(Rect2(place.position.x, line - k * 5.0 * tall, place.size.x, 1), Color(1, 1, 1, 0.45 if k == 0 else 0.13))
	# Zones first, so that men and arrows lie on top of them.
	for k in 11:
		var job := GridCalls.job(name, k)
		if not job.begins_with("rush") and not job.begins_with("man"):
			var zone := GridCalls.zone(job)
			var color := DEEP if zone[3] else ZONE
			var spot: Vector2 = at.call(minf(zone[0], 25.0), zone[1])
			var round := PackedVector2Array()
			for a in 33:
				var out := Vector2.from_angle(a * TAU / 32.0) * Vector2(minf(zone[2], 9.0) * yard * 0.8, (3.2 if zone[3] else 2.0) * tall)
				round.append((spot + out).clamp(place.position + Vector2(2, 2), place.end - Vector2(2, 2)))
			to.draw_colored_polygon(round.slice(0, 32), Color(color, 0.22))
			to.draw_polyline(round, Color(color, 0.75), 1.5, true)
			to.draw_line(at.call(rows[k][1], rows[k][2]), spot, Color(color, 0.8), 2.0, true)
	for k in 11:
		var job := GridCalls.job(name, k)
		var from: Vector2 = at.call(rows[k][1], rows[k][2])
		if job.begins_with("rush"):
			var gap := float(job.substr(5))
			_arrow(to, PackedVector2Array([from, at.call(0.2, gap), at.call(-3.6, gap * 0.6)]), RUSH, part)
		elif job.begins_with("man"):
			var his: Array = OURS[int(job.substr(4))]
			to.draw_dashed_line(from, at.call(-his[0], his[1]), MAN, 2.0, 7.0, true, true)
	for k in 11:
		var spot: Vector2 = at.call(-OURS[k][0], OURS[k][1])
		if k < 5:
			to.draw_rect(Rect2(spot - Vector2(5, 5) * part, Vector2(10, 10) * part), Color("dfe5ea"))
		else:
			to.draw_circle(spot, 5.5 * part, Color.WHITE, true, -1, true)
	for k in 11:
		var job := GridCalls.job(name, k)
		var color := RUSH if job.begins_with("rush") else MAN if job.begins_with("man") else DEEP if GridCalls.zone(job)[3] else ZONE
		var spot: Vector2 = at.call(rows[k][1], rows[k][2])
		to.draw_circle(spot, 10.0 * part, Color("0c2416"), true, -1, true)
		to.draw_circle(spot, 8.8 * part, color, true, -1, true)
		if small:
			continue
		to.look.say(to, Rect2(spot - Vector2(10, 10), Vector2(20, 20)), SPOTS[k], to.look.strong, 12 if SPOTS[k].length() == 1 else 10, Color("0a0d12"), HORIZONTAL_ALIGNMENT_CENTER)


## Where the eleven stand for it, in yards, as they do on the field: [place, how deep, how far to the side].
static func stands(name: String) -> Array:
	var rows: Array = []
	for k in 11:
		rows.append([GridCalls.PLACES[k], 1.1, 0.0])
	var luck := RandomNumberGenerator.new()
	luck.seed = 5
	var its := GridCoverage.new()
	its.calls(name)
	its.lines_up(rows, OURS.map(func(row: Array) -> Array: return ["", row[0], row[1]]), 1.0, 0.0, luck, 3.0 if name.begins_with("Goal Line") else 60.0)
	return rows


static func _arrow(to: Canvas, points: PackedVector2Array, color: Color, part := 1.0) -> void:
	to.draw_polyline(points, color, 2.4 * maxf(part, 0.6), true)
	var ahead := (points[-1] - points[-2]).normalized()
	var side := ahead.orthogonal() * 5.0 * part
	to.draw_colored_polygon(PackedVector2Array([points[-1] + ahead * 7.0 * part, points[-1] + side, points[-1] - side]), color)
