class_name AwardPages
extends RefCounted
## League, Awards: who is in front for every award, the best man at every position, and everybody who won before.


static func awards(on: Canvas) -> void:
	var all := Shared._space(on)
	var sheet := on.sheet(Rect2(all.position + Vector2(0, 40), all.size - Vector2(0, 40)))
	on.tabs(Rect2(all.position, Vector2(560, 32)), ["This season", Season.first_team_name(on.world), "Past winners"], 0, func(i: int) -> void:
		sheet.wipe()
		[_race, _team, _past][i].call(sheet))
	_race(sheet)


static func _nothing(on: Canvas, words: String) -> void:
	on.paint(func(to: Canvas) -> void: on.look.say(to, Rect2(Vector2.ZERO, on.size), words, on.look.strong, 20, on.look.quiet, HORIZONTAL_ALIGNMENT_CENTER))


static func _race(on: Canvas) -> void:
	var look := on.look
	var w := on.world
	var ball := w.sport == Sport.BASEBALL
	var over := not w.awards.is_empty()
	# [title, [[man or null, name, club, numbers], ...]]
	var cards: Array = []
	if over:
		var men := {}
		for man: Man in w.everybody():
			men[man.id] = man
		for row: Array in w.awards:
			cards.append([row[0], [[men.get(row[4]), row[1], w.by_id(row[2]), row[3]]]])
	elif w.cursor > 0:
		for one: Array in Season.race(w):
			cards.append([one[0], one[1].map(func(row: Array) -> Array: return [row[0], row[0].full(), row[0].club, Season.award_line(w, one[0], row[0])])])
	if cards.is_empty():
		_nothing(on, "The race starts with the first game.")
		return
	var rows := ceili(cards.size() / 2.0)
	var tall := on.size.y / rows
	for i in cards.size():
		var place := Rect2(i % 2 * (on.size.x / 2 + 4), i / 2 * tall, on.size.x / 2 - 4, tall - 8)
		var best: Array = cards[i][1][0]
		var face := minf(place.size.y - 12, 112)
		var x := place.position.x + face + 26
		on.paint(func(to: Canvas) -> void:
			look.box_strip(to, place)
			var glow := Look.dark_enough(best[2].primary, 3.2) if Look.shine(best[2].primary) > 0.012 else (best[2].primary as Color).lerp(Color("4a5564"), 0.5)
			look.shade(to, Rect2(place.position, Vector2(minf(face + 150, place.size.x), place.size.y)), glow, Color(glow, 0), true)
			if best[2] == w.user:
				to.draw_rect(Rect2(place.position, Vector2(5, place.size.y)), look.mark)
			var y := place.position.y + 8
			look.say(to, Rect2(x, y, 340, 24), (cards[i][0] as String).to_upper(), look.head_tilted if look.sport == Sport.BASKETBALL else look.strong, 18 if ball else 15, look.mark)
			look.say(to, Rect2(x, y + 23, 340, 30), best[1], look.head, 28 if ball else 21, look.ink)
			look.say(to, Rect2(x, y + 52, 380, 22), best[3], look.body, 16 if ball else 15, look.ink)
			Emblem.draw(to, best[2], Rect2(place.end.x - 62, y, 50, 50))
			var under: Array = cards[i][1].slice(1)
			for k in under.size():
				if place.size.y >= 104 + k * 20:
					var spot := Rect2(x, y + 76 + k * 20, 200, 20)
					look.say(to, spot, "%d  %s, %s" % [k + 2, under[k][1], under[k][2].id], look.label, 16 if ball else 13, look.quiet)
					look.say(to, Rect2(x + 204, spot.position.y, place.end.x - x - 214, 20), under[k][3], look.label, 16 if ball else 13, look.quiet, HORIZONTAL_ALIGNMENT_RIGHT)
			if over:
				Look.icon(to, "trophy", Rect2(place.end.x - 104, y + 8, 34, 34), Color("ffcf4a")))
		if best[0]:
			Person.face(on, best[0], Rect2(place.position + Vector2(10, place.size.y - face), Vector2(face * 0.92, face)))
			Press.make(on, place, best[1], func() -> void: on.app.card(best[0]), "bare")


static func _team(on: Canvas) -> void:
	var look := on.look
	var w := on.world
	var rows := w.first_team if not w.first_team.is_empty() else (Season.best_team(w) if w.cursor > 0 else [])
	if rows.is_empty():
		_nothing(on, "Nobody has played yet.")
		return
	var men := {}
	for man: Man in w.everybody():
		men[man.id] = man
	var half := ceili(rows.size() / 2.0) if rows.size() > 6 else rows.size()
	var tall := minf(on.size.y / half, 90)
	for i in rows.size():
		var row: Array = rows[i]
		var man: Man = men.get(row[4])
		var wide := on.size.x / 2 - 4 if half < rows.size() else on.size.x
		var place := Rect2(i / half * (wide + 8), i % half * tall, wide, tall - 5)
		on.paint(func(to: Canvas) -> void:
			var club := w.by_id(row[2])
			look.box_strip(to, place)
			if club == w.user:
				to.draw_rect(Rect2(place.position, Vector2(5, place.size.y)), look.mark)
			look.say(to, Rect2(place.position + Vector2(14, 0), Vector2(58, place.size.y)), row[0], look.head, 20, look.mark)
			look.say(to, Rect2(place.position + Vector2(134, 0), Vector2(190, place.size.y)), row[1], look.strong, 17, look.ink)
			look.say(to, Rect2(place.position + Vector2(326, 0), Vector2(wide - 326 - 58, place.size.y)), row[3], look.label, 16 if look.sport == Sport.BASEBALL else 14, look.quiet, HORIZONTAL_ALIGNMENT_RIGHT)
			var size := minf(place.size.y - 4, 44)
			Emblem.draw(to, club, Rect2(place.end - Vector2(size + 6, place.size.y / 2 + size / 2), Vector2(size, size))))
		if man:
			var high := place.size.y - 2
			Person.face(on, man, Rect2(place.position + Vector2(76, 2), Vector2(minf(high * 0.92, 54), high)))
			Press.make(on, place, row[1], func() -> void: on.app.card(man), "bare")


static func _past(on: Canvas) -> void:
	var w := on.world
	var rows: Array = []
	for year: Dictionary in w.history:
		for row: Array in year.get("awards", []):
			rows.append([year["year"]] + row)
	if rows.is_empty():
		_nothing(on, "Finish a season and its winners show up here.")
		return
	on.paint(func(to: Canvas) -> void: on.look.box_strip(to, Rect2(Vector2.ZERO, on.size)))
	var table := DataTable.make(on, Rect2(8, 8, on.size.x - 16, on.size.y - 16), [["Year", 0.6, "num", func(row: Array) -> int: return row[0], func(row: Array) -> int: return row[0]], ["Award", 1.8, "text", func(row: Array) -> String: return row[1], func(row: Array) -> String: return row[1]], ["Winner", 1.8, "strong", func(row: Array) -> String: return row[2], func(row: Array) -> String: return row[2]], ["Team", 1.9, "club", func(row: Array) -> Club: return w.by_id(row[3])], ["Numbers", 2.4, "text", func(row: Array) -> String: return row[4]]], rows, Shared._row(on))
	table.lit = func(row: Array) -> bool: return row[3] == w.user.id
	table.at = -1
