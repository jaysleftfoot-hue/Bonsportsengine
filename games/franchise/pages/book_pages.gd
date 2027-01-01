class_name BookPages
extends RefCounted
## The football playbook: its formations, every play drawn out, and the coordinators who can be hired with the books they bring.

## Where a route goes from where the man lines up: yards towards the ball, then yards up the field.
const ROUTES := {
	"go": [[0, 15]], "seam": [[0.6, 14]], "post": [[0, 9], [4, 15]], "corner": [[0, 9], [-4, 14.5]], "out": [[0, 7], [-5.5, 7]], "dig": [[0, 9], [9, 9]], "in": [[0, 7], [8, 7]],
	"slant": [[0, 2], [6, 7]], "hitch": [[0, 5.5], [0.8, 4.4]], "curl": [[0, 9.5], [1.8, 7.8]], "comeback": [[0, 11], [-2.4, 9]], "flat": [[-1.5, 1.2], [-6, 2.2]], "drag": [[0.5, 1.6], [14, 3.2]],
	"wheel": [[-4, 0.8], [-5.5, 3.5], [-5.5, 13]], "cross": [[0, 4], [15, 10]], "choice": [[0, 7]], "glance": [[0, 5], [3, 11]], "snag": [[4, 4.4], [3, 4.4]], "stick": [[0, 5], [-2, 5]], "sit": [[0.8, 5]],
	"bubble": [[-2.5, -1.8], [-4, -0.6]], "tunnel": [[1, 1], [4.5, -0.8]], "screen": [[-3, -0.4], [-4.5, 1.6]], "leak": [[1, 1], [0.4, 2.2], [-3, 12]], "under": [[5, 3.4]],
	"swing": [[-4, -0.6], [-7, 2]], "angle": [[-3, 5], [1.5, 8.5]], "fake": [[0.4, 3.4]],
}
const WAYS := {
	"inside": [[0.8, 3.6], [1.2, 9]], "cut": [[-1, 3], [2.4, 5], [2.8, 10]], "off": [[3, 4], [4.2, 10]], "wide": [[8, 3.4], [10, 9.5]], "dive": [[0.4, 9]], "toss": [[9, 1], [12, 8]],
	"jet": [[0, 1]], "read": [[1.5, 3], [2.4, 9]], "option": [[6, 1.8], [8, 8.5]],
}


## Draws a play in a frame.
static func diagram(to: Canvas, place: Rect2, play: String, formation: String, big := false) -> void:
	var one: Dictionary = Playbook.data["plays"][play]
	var set_up: Dictionary = Playbook.data["formations"][formation]
	to.draw_rect(place, Color("1f5133"))
	var wide := 27.0
	var yard := place.size.x / (wide * 2.0)
	var line := place.position.y + place.size.y * 0.60
	var at := func(x: float, y: float) -> Vector2: return Vector2(clampf(place.get_center().x + x * yard, place.position.x + 3, place.end.x - 3), clampf(line - y * yard * (place.size.y / place.size.x) * 1.55, place.position.y + 3, place.end.y - 3))
	for i in 4:
		var y: float = (at.call(0, i * 5.0) as Vector2).y
		to.draw_rect(Rect2(place.position.x, y, place.size.x, 1), Color(1, 1, 1, 0.42 if i == 0 else 0.14))
	var thick := 2.6 if big else 1.7
	var dot := 5.5 if big else 3.3
	var ran := one.has("run")
	var men: Array = set_up["men"]
	var order := range(men.size())
	order.sort_custom(func(a: int, b: int) -> bool: return absf(men[a][1]) > absf(men[b][1]) if absf(absf(men[a][1]) - absf(men[b][1])) > 0.01 else a < b)
	var quarterback := Vector2(set_up["quarterback"][0], set_up["quarterback"][1])
	var carrier := -1
	if ran and one["who"] != "QB":
		for i: int in order:
			if men[i][0] == one["who"]:
				carrier = i
		if carrier < 0:
			for i: int in order:
				if men[i][0] == "HB":
					carrier = i
	var receiver := 0
	var back := 0
	for i: int in order:
		var spot := Vector2(men[i][1], men[i][2])
		var behind: bool = men[i][0] in ["HB", "FB"] or spot.y < -2.5
		var way: Array = []
		var color := Color("ffd75e")
		if ran:
			if i == carrier:
				if one["run"] == "jet":
					way = [[-spot.x * 0.6, -3.4], [-spot.x - signf(spot.x) * 9.0, 0.5], [-spot.x - signf(spot.x) * 12.0, 8]]
				else:
					way = WAYS[one["run"]].map(func(step: Array) -> Array: return [step[0] - spot.x * 0.5, step[1] - (spot.y if step == WAYS[one["run"]][-1] else spot.y * 0.6)])
				color = Color("ff8a4c")
			else:
				_block(to, at, spot, thick)
		else:
			var route := ""
			if behind:
				route = one["backs"][mini(back, one["backs"].size() - 1)]
				back += 1
			else:
				route = one["catchers"][mini(receiver, 4)]
				receiver += 1
			if route == "block" or not ROUTES.has(route):
				_block(to, at, spot, thick)
			else:
				var side := -1.0 if spot.x > 0.0 or spot.x == 0.0 and i % 2 == 0 else 1.0
				way = ROUTES[route].map(func(step: Array) -> Array: return [step[0] * side, step[1]])
				if behind:
					color = Color("7fd4ff")
		_way(to, at, spot, way, color, thick)
		_man(to, at.call(spot.x, spot.y), dot, color if i == carrier else Color.WHITE)
	if ran and one["who"] == "QB":
		_way(to, at, quarterback, WAYS[one["run"]].map(func(step: Array) -> Array: return [step[0], step[1] - (quarterback.y if step == WAYS[one["run"]][-1] else quarterback.y * 0.6)]), Color("ff8a4c"), thick)
	for i in 5:
		var spot: Vector2 = at.call((i - 2) * 2.3, 0)
		to.draw_rect(Rect2(spot - Vector2(dot, dot) * 0.85, Vector2(dot, dot) * 1.7), Color("dfe5ea"))
	_man(to, at.call(quarterback.x, quarterback.y - 0.6), dot, Color("ff8a4c") if ran and one["who"] == "QB" else Color("9fe08a"))


static func _man(to: Canvas, at: Vector2, dot: float, color: Color) -> void:
	to.draw_circle(at, dot + 1.2, Color("0c2416"), true, -1, true)
	to.draw_circle(at, dot, color, true, -1, true)


static func _block(to: Canvas, at: Callable, spot: Vector2, thick: float) -> void:
	var end: Vector2 = at.call(spot.x, spot.y + 2.6)
	to.draw_line(at.call(spot.x, spot.y), end, Color(1, 1, 1, 0.6), thick, true)
	to.draw_line(end - Vector2(thick * 2.2, 0), end + Vector2(thick * 2.2, 0), Color(1, 1, 1, 0.6), thick, true)


static func _way(to: Canvas, at: Callable, spot: Vector2, way: Array, color: Color, thick: float) -> void:
	if way.is_empty():
		return
	var points := PackedVector2Array([at.call(spot.x, spot.y)])
	for step: Array in way:
		points.append(at.call(spot.x + step[0], spot.y + step[1]))
	to.draw_polyline(points, color, thick, true)
	var end := points[-1]
	var ahead := (end - points[-2]).normalized()
	if ahead != Vector2.ZERO:
		var side := ahead.orthogonal() * thick * 2.0
		to.draw_colored_polygon(PackedVector2Array([end + ahead * thick * 2.6, end + side, end - side]), color)


static func _made_for(play: Dictionary) -> String:
	return {"man": "Best against man coverage", "zone": "Best against zone coverage", "blitz": "Best against a blitz"}.get(play["beats"], "Works against everything")


static func _mix_bar(to: Canvas, place: Rect2, one: Dictionary) -> void:
	var look := to.look
	var run := roundi(one["run"] * 100.0)
	to.draw_rect(place, Color("3f7fc4"))
	to.draw_rect(Rect2(place.position, Vector2(place.size.x * one["run"], place.size.y)), Color("c4682f"))
	look.say(to, place.grow_individual(-8, 0, 0, 0), "Run %d%%" % run, look.strong, 13, Color.WHITE)
	look.say(to, place.grow_individual(0, 0, -8, 0), "Pass %d%%" % (100 - run), look.strong, 13, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)


static func _good(value: int) -> Color:
	return Look.GOOD if value >= 60 else (Look.BAD if value < 40 else Look.WARN)


static func book(on: Canvas) -> void:
	var look := on.look
	var world := on.world
	var club := on.club
	var one := Playbook.of(club)
	var pages: Dictionary = one["pages"]
	var names := pages.keys()
	var shown: Array[String] = [on.app.get_meta("formation", names[0])]
	if not shown[0] in names:
		shown[0] = names[0]
	var fits := Playbook.fit(world, club, one)
	on.paint(func(to: Canvas) -> void:
		var room := look.panel(to, Rect2(24, 104, 266, 572), "%s's playbook" % str(club.staff[1]["name"]).get_slice(" ", 1))
		look.say(to, Rect2(room.position.x, room.position.y - 2, room.size.x, 32), (one["name"] as String).to_upper(), look.head, 21, look.ink)
		look.say(to, Rect2(room.position.x, room.position.y + 28, room.size.x, 20), one["style"], look.strong, 15, look.mark)
		look.say(to, Rect2(room.position.x, room.position.y + 28, room.size.x, 20), "%d plays" % one["many"], look.label, 14, look.quiet, HORIZONTAL_ALIGNMENT_RIGHT)
		_mix_bar(to, Rect2(room.position.x, room.position.y + 54, room.size.x, 22), one)
		var lines: Array = [["Fits your players", fits, _good(fits)], ["Players know it", roundi(club.known), _good(roundi(club.known) - 15)]]
		for i in 2:
			var y := room.position.y + 84 + i * 36
			look.say(to, Rect2(room.position.x, y, room.size.x, 20), lines[i][0], look.label, 14, look.quiet)
			look.say(to, Rect2(room.position.x, y, room.size.x, 20), "%d%%" % lines[i][1], look.strong, 15, look.ink, HORIZONTAL_ALIGNMENT_RIGHT)
			Look.bar(to, Rect2(room.position.x, y + 22, room.size.x, 7), lines[i][1] / 100.0, lines[i][2]))
	Press.make(on, Rect2(38, 302, 238, 38), "Coordinators for hire", func() -> void: on.app.dive(hire.bind(1), "Offensive coordinators"), "main")
	var middle := on.sheet(Rect2(302, 104, 622, 572))
	var side := on.sheet(Rect2(936, 104, 320, 572))
	var build: Array[Callable] = [Callable()]
	build[0] = func(wanted: String) -> void:
		middle.wipe()
		var plays: Array = pages[shown[0]]
		var first: String = wanted if wanted in plays else plays[0]
		var across := 3 if plays.size() <= 9 else 4
		var down := ceili(plays.size() / float(across))
		var cell := Vector2(606.0 / across, minf(526.0 / down, 176.0))
		var at: Array[String] = [first]
		middle.paint(func(to: Canvas) -> void:
			look.panel(to, Rect2(Vector2.ZERO, middle.size), shown[0], "%d plays" % plays.size())
			for i in plays.size():
				var place := Rect2(Vector2(10, 40) + Vector2(i % across, i / across) * cell, cell - Vector2(6, 6))
				to.draw_rect(place, Color("eef1f4") if plays[i] == at[0] else Color(0.02, 0.03, 0.045, 0.9))
				diagram(to, Rect2(place.position + Vector2(3, 3), place.size - Vector2(6, 27)), plays[i], shown[0])
				var starred: bool = plays[i] in one["signature"]
				look.say(to, Rect2(place.position + Vector2(8, place.size.y - 23), Vector2(place.size.x - (30 if starred else 12), 22)), plays[i], look.strong, 13, Color("0a0d12") if plays[i] == at[0] else look.ink)
				if starred:
					Look.icon(to, "star", Rect2(place.end - Vector2(22, 20), Vector2(16, 16)), Color("e0a100")))
		var tell := func(play: String) -> void:
			at[0] = play
			middle.queue_redraw()
			_play_card(on, side, play, shown[0])
		for i in plays.size():
			var place := Rect2(Vector2(10, 40) + Vector2(i % across, i / across) * cell, cell - Vector2(6, 6))
			Press.make(middle, place, plays[i], tell.bind(plays[i]), "bare")
		tell.call(first)
	var table := DataTable.make(on, Rect2(30, 346, 254, 324), [["Formation", 3, "strong", func(name: String) -> String: return name], ["Plays", 0.8, "num", func(name: String) -> int: return (pages[name] as Array).size()]], names, 27)
	table.chosen.connect(func(name: String) -> void:
		shown[0] = name
		on.app.set_meta("formation", name)
		build[0].call(""))
	table.pick(names.find(shown[0]))


static func _play_card(on: Canvas, side: Canvas, play: String, formation: String) -> void:
	var look := on.look
	var world := on.world
	var one: Dictionary = Playbook.data["plays"][play]
	side.wipe()
	side.paint(func(to: Canvas) -> void:
		look.panel(to, Rect2(Vector2.ZERO, side.size), play)
		diagram(to, Rect2(10, 40, 300, 236), play, formation, true)
		look.say(to, Rect2(14, 282, 292, 24), Playbook.KIND_NAMES[one["kind"]], look.strong, 16, look.mark)
		look.tell(to, Rect2(14, 306, 292, 44), one["about"], 15, look.ink)
		look.say(to, Rect2(14, 354, 292, 22), _made_for(one), look.strong, 14, Look.GOOD if one["beats"] != "" else look.quiet)
		var did: Array = world.calls.get(play, [0, 0, 0])
		look.say(to, Rect2(14, 388, 292, 22), "This season", look.strong, 15, look.mark)
		var numbers: Array = [["Times called", str(did[0])], ["Yards each time", "-" if did[0] == 0 else "%.1f" % (float(did[1]) / did[0])], ["Touchdowns", str(did[2])]]
		for i in 3:
			look.say(to, Rect2(14, 412 + i * 24, 292, 22), numbers[i][0], look.label, 14, look.quiet)
			look.say(to, Rect2(14, 412 + i * 24, 292, 22), numbers[i][1], look.strong, 15, look.ink, HORIZONTAL_ALIGNMENT_RIGHT)
		var his: bool = play in Playbook.of(on.club)["signature"]
		if his:
			Look.icon(to, "star", Rect2(14, 500, 18, 18), Color("e0a100"))
		look.tell(to, Rect2(38 if his else 14, 498, 268 if his else 292, 64), "One of his favorites. He calls it more often." if his else "Your coordinator decides when it is called.", 14, look.quiet))


## The coordinators who can be hired, for the offense (1) or the defense (2), with the book that comes with each of them.
static func hire(on: Canvas, job: int) -> void:
	var look := on.look
	var world := on.world
	var club := on.club
	var mine: Dictionary = club.staff[job]
	var closed := Coaches.closed(world)
	var rows: Array = []
	for coach: Dictionary in [mine] + (world.coach_market[job] if job < world.coach_market.size() else []):
		var its := Coaches.book_of(coach, job)
		var row := {"coach": coach, "book": its, "level": BseCoachTree.level(coach), "pay": Coaches.tree(world).pay(coach)}
		if job == 1:
			row["fit"] = Playbook.fit(world, club, its)
			row["know"] = roundi(Playbook.would_you_know(world, its))
		rows.append(row)
	on.paint(func(to: Canvas) -> void:
		look.box_strip(to, Rect2(24, 104, 850, 572))
		look.say(to, Rect2(40, 110, 820, 30), closed if closed != "" else "He calls the plays, out of his own playbook. You can't change it, so choose with care.", look.strong, 15, look.mark))
	var side := on.sheet(Rect2(886, 104, 370, 572))
	var columns: Array = [["Coordinator", 2.3, "strong", func(row: Dictionary) -> String: return row["coach"]["name"]], ["Level", 0.8, "num", func(row: Dictionary) -> int: return row["level"], func(row: Dictionary) -> int: return row["level"]], ["Playbook", 2.0, "strong", func(row: Dictionary) -> String: return row["book"]["name"], func(row: Dictionary) -> String: return row["book"]["name"]], ["Style", 1.8, "text", func(row: Dictionary) -> String: return row["book"]["style"], func(row: Dictionary) -> String: return row["book"]["style"]]]
	if job == 1:
		columns.append_array([["Fits you", 1.3, "share", func(row: Dictionary) -> int: return row["fit"], func(row: Dictionary) -> int: return row["fit"]], ["Players know", 1.3, "share", func(row: Dictionary) -> int: return row["know"], func(row: Dictionary) -> int: return row["know"]]])
	else:
		columns.append_array([["Blitz", 0.9, "num", func(row: Dictionary) -> String: return "%d%%" % roundi(row["book"]["blitz"] * 100), func(row: Dictionary) -> float: return row["book"]["blitz"]], ["Zone", 0.9, "num", func(row: Dictionary) -> String: return "%d%%" % roundi(row["book"]["zone"] * 100), func(row: Dictionary) -> float: return row["book"]["zone"]]])
	columns.append(["A year", 1.1, "num", func(row: Dictionary) -> String: return Coaches.money(row["pay"]), func(row: Dictionary) -> int: return row["pay"]])
	var table := DataTable.make(on, Rect2(32, 146, 834, 522), columns, rows, 48)
	table.lit = func(row: Dictionary) -> bool: return is_same(row["coach"], mine)
	table.chosen.connect(func(row: Dictionary) -> void:
		var coach: Dictionary = row["coach"]
		var his := is_same(coach, mine)
		side.wipe()
		side.paint(func(to: Canvas) -> void:
			look.panel(to, Rect2(Vector2.ZERO, side.size), row["book"]["name"], row["book"]["style"])
			look.tell(to, Rect2(14, 40, 342, 66), row["book"]["about"], 15, look.ink)
			if job == 1:
				_offense(to, world, club, row["book"])
			else:
				_defense(to, row["book"])
			look.say(to, Rect2(14, 490, 342, 20), "%s works for you now." % coach["name"] if his else "%s. %s" % [coach.get("was", "Free"), "New plays take weeks to learn." if job == 1 else "Level %d." % row["level"]], look.label, 14, look.quiet))
		if his:
			return
		var why := Coaches.refuses(world, job, coach)
		var take := Press.make(side, Rect2(10, 520, 350, 42), "Hire %s" % coach["name"], func() -> void:
			var said := Coaches.hire(world, job, coach)
			on.app.back()
			on.app.say(said if said != "" else "%s is your new coordinator. You now play his %s book." % [coach["name"], row["book"]["name"]]), "main")
		take.disabled = why != ""
		take.tooltip_text = why)
	table.pick(0)


static func _offense(to: Canvas, world: World, club: Club, one: Dictionary) -> void:
	var look := to.look
	_mix_bar(to, Rect2(14, 110, 342, 22), one)
	var kinds: Array = (one["mix"] as Dictionary).keys().filter(func(kind: String) -> bool: return one["mix"][kind] >= 1.0)
	kinds.sort_custom(func(a: String, b: String) -> bool: return one["mix"][a] > one["mix"][b])
	look.say(to, Rect2(14, 140, 342, 22), "What he calls", look.strong, 15, look.mark)
	for i in mini(kinds.size(), 6):
		_share(to, 164 + i * 24, Playbook.KIND_NAMES[kinds[i]], one["mix"][kinds[i]] / 100.0, 0.4, Color("c4682f") if kinds[i] in Playbook.RUNS else Color("3f7fc4"))
	look.say(to, Rect2(14, 316, 342, 22), "What it needs", look.strong, 15, look.mark)
	var u := world.unit_z(club)
	var needs := Playbook.needs(one)
	for i in mini(needs.size(), 3):
		var have: float = u[needs[i][0]]
		look.say(to, Rect2(14, 340 + i * 24, 270, 22), Playbook.NEED_NAMES[needs[i][0]], look.label, 14, look.ink)
		look.say(to, Rect2(14, 340 + i * 24, 342, 22), "You have it" if have > 0.45 else ("You don't" if have < -0.45 else "Average"), look.strong, 14, Look.GOOD if have > 0.45 else (Look.BAD if have < -0.45 else look.quiet), HORIZONTAL_ALIGNMENT_RIGHT)
	look.say(to, Rect2(14, 420, 342, 22), "Known for", look.strong, 15, look.mark)
	look.tell(to, Rect2(14, 442, 342, 40), ", ".join(one["signature"]), 14, look.ink)


static func _defense(to: Canvas, one: Dictionary) -> void:
	var look := to.look
	var fronts: Array = (one["fronts"] as Dictionary).keys()
	fronts.sort_custom(func(a: String, b: String) -> bool: return one["fronts"][a] > one["fronts"][b])
	look.say(to, Rect2(14, 112, 342, 22), "What he lines up in", look.strong, 15, look.mark)
	for i in mini(fronts.size(), 5):
		_share(to, 136 + i * 24, fronts[i], one["fronts"][fronts[i]], 0.6, Color("3f7fc4"))
	look.say(to, Rect2(14, 268, 342, 22), "How he covers", look.strong, 15, look.mark)
	_share(to, 292, "Man and match", 1.0 - one["zone"], 1.0, Color("7fd4ff"))
	_share(to, 316, "Zone", one["zone"], 1.0, Color("ffd75e"))
	_share(to, 340, "Blitz", one["blitz"], 1.0, Color("ff6b52"))
	look.say(to, Rect2(14, 376, 342, 22), "In his book", look.strong, 15, look.mark)
	look.say(to, Rect2(14, 400, 342, 22), "%d calls from %d fronts" % [one["calls"].size(), fronts.size()], look.label, 14, look.ink)


static func _share(to: Canvas, y: float, words: String, share: float, most: float, color: Color) -> void:
	var look := to.look
	look.say(to, Rect2(14, y, 160, 22), words, look.label, 14, look.ink)
	Look.bar(to, Rect2(170, y + 7, 140, 8), share / most, color)
	look.say(to, Rect2(310, y, 46, 22), "%d%%" % roundi(share * 100), look.label, 14, look.quiet, HORIZONTAL_ALIGNMENT_RIGHT)
