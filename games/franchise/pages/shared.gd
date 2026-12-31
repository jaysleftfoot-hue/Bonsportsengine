class_name Shared
extends RefCounted
## Pages that all four games have, each drawn in its own look.

const BRANDS: Array[String] = ["DECENT BUY", "PITY CITY", "LUCKY GUY", "SAMESONG", "Curd Nation", "Gas Station Sushi", "Uncle Bon's Trucks", "Big Tony's Tires", "Energy Sludge", "Mild Wings"]


## A stat the way it is written on television.
static func show(man: Man, key: String) -> String:
	if not man.stats.has(key):
		return "-"
	var value: Variant = man.stats[key]
	if value is String or value is int:
		return str(value)
	if key in ["AVG", "OPS"] and man.stats.has("OPS"):
		return ("%.3f" % value).trim_prefix("0")
	if key in ["ERA", "WHIP"]:
		return "%.2f" % value
	return "%.1f" % value


static func money_text(man: Man, college: bool) -> String:
	if not college:
		return "$%.1f M" % man.pay
	return "none" if man.pay <= 0 else ("$%.2f M" % (man.pay / 1000.0) if man.pay >= 1000 else "$%d K" % int(man.pay))


## Things that want an answer: [title, words, picture, what it opens].
static func desk(world: World, club: Club) -> Array:
	var notes: Array = []
	if not world.news.is_empty() and world.cursor > 0:
		notes.append([world.news[0][1], world.date_text(world.news[0][0]), "calendar", func(app: Control) -> void: app.visit("News")])
	var hurt := club.men.filter(func(man: Man) -> bool: return man.hurt != "")
	hurt.sort_custom(func(a: Man, b: Man) -> bool: return a.overall > b.overall)
	if not hurt.is_empty():
		var man: Man = hurt[0]
		notes.append(["%s is hurt" % man.full(), "%s, out about %d week%s. Look at who's next in line." % [man.hurt, man.weeks_out, "" if man.weeks_out == 1 else "s"], "hurt", func(app: Control) -> void: app.visit("Lineup" if world.sport == Sport.BASEBALL else "Depth chart")])
	if world.college:
		var close := world.recruits.filter(func(man: Man) -> bool: return man.wanted)
		notes.append(["%d recruits on your board" % close.size(), "%d of them have you first." % close.filter(func(man: Man) -> bool: return world.standing_with(man) == 1).size(), "recruit", func(app: Control) -> void: app.visit("My board")])
		if not world.portal.is_empty():
			notes.append(["%d players in the portal" % world.portal.size(), "The best is %s, %s." % [world.portal[0].full(), Sport.long_name(world.sport, world.portal[0].place).to_lower()], "portal", func(app: Control) -> void: app.visit("Transfer portal")])
		notes.append(["The new Top 25 is out", "You are %s." % ("number %d" % club.rank if club.rank else "not in it yet"), "star", func(app: Control) -> void: app.visit("Top 25")])
	else:
		var ending := club.men.filter(func(man: Man) -> bool: return man.years == 1)
		ending.sort_custom(func(a: Man, b: Man) -> bool: return a.overall > b.overall)
		notes.append(["%d contracts end this year" % ending.size(), "%s is the biggest name." % (ending[0] as Man).full() if not ending.is_empty() else "Nobody has to be signed again.", "money", func(app: Control) -> void: app.visit("Budget" if world.sport == Sport.BASEBALL else "Salary cap")])
		if not world.free_agents.is_empty():
			notes.append(["Best man without a team", "%s, %s, %d overall." % [world.free_agents[0].full(), Sport.long_name(world.sport, world.free_agents[0].place).to_lower(), world.free_agents[0].overall], "recruit", func(app: Control) -> void: app.visit("Free agents")])
		notes.append(["Your scouts filed new reports", "%d players are fully scouted for the draft." % world.prospects.filter(func(man: Man) -> bool: return man.scouted >= 80).size(), "check", func(app: Control) -> void: app.visit("Draft board" if world.sport == Sport.BASEBALL else "Scouting")])
	var sad := club.men.duplicate()
	sad.sort_custom(func(a: Man, b: Man) -> bool: return a.mood < b.mood)
	notes.append(["%s isn't happy" % (sad[0] as Man).full(), "Morale %d. A talk or more playing time could help." % (sad[0] as Man).mood, "bust", func(app: Control) -> void: app.card(sad[0])])
	return notes.slice(0, 5)


## The parts of the screen a page can use, by look.
static func _space(on: Canvas) -> Rect2:
	return Rect2(24, 112, 1232, 492) if on.world.sport == Sport.BASEBALL else Rect2(24, 104, 1232, 572)


static func _row(on: Canvas) -> float:
	return 40.0 if on.world.sport == Sport.BASEBALL else 42.0


## Letters instead of numbers for people who haven't played for a team yet.
static func hidden(world: World, man: Man) -> bool:
	return man in world.prospects or man in world.recruits


## Everything about one man in a narrow column.
static func side_card(on: Canvas, man: Man) -> void:
	on.wipe()
	var look := on.look
	var world := on.world
	var high := on.size.y
	var wide := on.size.x
	var secret := hidden(world, man)
	var ball := world.sport == Sport.BASEBALL
	on.paint(func(to: Canvas) -> void:
		to.draw_rect(Rect2(0, 0, wide, high), look.box)
		to.draw_rect(Rect2(0, 0, wide, 132), look.deep if man.club or ball else look.box_top)
		if man.club:
			to.draw_set_transform(Vector2.ZERO)
			Emblem.draw(to, man.club, Rect2(wide - 66, 12, 52, 52))
		look.say(to, Rect2(140, 14, wide - 212, 22), man.first, look.label, 20 if ball else 16, Color(1, 1, 1, 0.85))
		look.say(to, Rect2(140, 34, wide - 212, 36), man.last.to_upper() if ball else man.last, look.head, 32 if ball else 24, Color.WHITE)
		var sort := Sport.long_name(world.sport, man.place)
		look.say(to, Rect2(140, 72, wide - 150, 22), ("#%d  " % man.number if man.club and man.number > 0 else "") + sort, look.label, 18 if ball else 14, Color.WHITE)
		look.say(to, Rect2(140, 94, wide - 150, 22), "%s   %d lb   %s" % [man.tall(), man.weight, Man.LONG_CLASSES[man.year] if world.college and man.club else "Age %d" % man.age], look.label, 18 if ball else 14, Color(1, 1, 1, 0.85))
		if ball:
			look.wheel(to, Vector2(wide / 2, 132 + (high - 180) / 2 + 2), minf(62, (high - 180) / 2 - 58), man, secret)
		else:
			var y := 144.0
			if not secret:
				look.overall(to, Rect2(16, y, 58, 40), man.overall, 26)
				look.say(to, Rect2(88, y, 160, 20), "Overall", look.label, 14, look.quiet)
				look.say(to, Rect2(88, y + 19, 160, 22), "Potential %s" % man.potential, look.strong, 16, look.ink)
			else:
				look.star_row(to, Vector2(16, y + 20), man.stars if man.stars else 3, 20)
				look.say(to, Rect2(150, y, wide - 160, 40), "Potential %s" % man.potential, look.strong, 17, look.ink)
			var names := man.ratings.keys()
			var step := (high - y - 104) / names.size()
			for i in names.size():
				var at := y + 54 + i * step
				var value: int = man.ratings[names[i]]
				look.say(to, Rect2(16, at, 150, step), names[i], look.label, 14, look.quiet)
				Look.bar(to, Rect2(168, at + step / 2 - 4, wide - 168 - 58, 8), value / 99.0, look.mark)
				look.say(to, Rect2(wide - 52, at, 36, step), Man.grade(value) if secret else str(value), look.strong, 16, Look.GOOD if value >= 85 else (Look.BAD if value < 58 else look.ink), HORIZONTAL_ALIGNMENT_RIGHT))
	Person.face(on, man, Rect2(8, 6, 122, 126), man.club if man.club else null)
	Press.make(on, Rect2(12, high - 46, wide - 24, 36), "Player card", func() -> void: on.app.card(man), "plain")


static func roster(on: Canvas) -> void:
	var world := on.world
	var club := on.club
	var all := _space(on)
	var ball := world.sport == Sport.BASEBALL
	var parts: Array = [["Hitters", ["C", "1B", "2B", "3B", "SS", "LF", "CF", "RF", "DH"]], ["Pitchers", ["SP", "RP"]]] if ball else [["Quarterbacks, backs", ["QB", "HB", "FB"]], ["Receivers", ["WR", "TE"]], ["Line", ["LT", "LG", "C", "RG", "RT"]], ["Front seven", ["LE", "DT", "RE", "LOLB", "MLB", "ROLB"]], ["Secondary", ["CB", "FS", "SS"]], ["Kickers", ["K", "P"]]]
	var side := on.sheet(Rect2(all.end.x - 370, all.position.y, 370, all.size.y - 46))
	var left := Rect2(all.position, Vector2(all.size.x - 382, all.size.y))
	on.paint(func(to: Canvas) -> void: on.look.box_strip(to, left))
	var men := func(part: Array) -> Array:
		var found: Array = club.men.filter(func(man: Man) -> bool: return man.place in part[1])
		found.sort_custom(func(a: Man, b: Man) -> bool: return a.overall > b.overall)
		return found
	var columns := func(part: Array) -> Array:
		var made: Array = [["Player", 3.5, "man", func(man: Man) -> Man: return man, func(man: Man) -> String: return man.last], ["Plays", 0.9, "num", func(man: Man) -> String: return man.place], ["Overall", 1.1, "overall", func(man: Man) -> int: return man.overall, func(man: Man) -> int: return man.overall]]
		if world.college:
			made.append(["Class", 1.2, "num", func(man: Man) -> String: return man.class_text(), func(man: Man) -> int: return man.year])
		else:
			made.append(["Age", 0.8, "num", func(man: Man) -> int: return man.age, func(man: Man) -> int: return man.age])
		for stat: Array in Sport.stat_columns(world.sport, part[1][0]).slice(0, 3 if ball else (3 if part[0] != "Front seven" else 3)):
			made.append([stat[1], 1.25, "num", func(man: Man) -> String: return show(man, stat[0]), func(man: Man) -> float: return float(man.stats.get(stat[0], 0))])
		return made
	var table := DataTable.make(on, Rect2(left.position + Vector2(8, 46), left.size - Vector2(16, 54)), columns.call(parts[0]), men.call(parts[0]), _row(on))
	table.chosen.connect(func(man: Man) -> void: side_card(side, man))
	table.opened.connect(on.app.card)
	on.tabs(Rect2(left.position + Vector2(8, 8), Vector2(left.size.x - 16, 32)), parts.map(func(part: Array) -> String: return part[0]), 0, func(i: int) -> void: table.fill(men.call(parts[i]), columns.call(parts[i])))
	var does := func(what: Callable) -> void:
		if table.things.is_empty():
			return
		var answer: String = what.call(world, table.things[table.at])
		on.app.again()
		on.app.say(answer)
	var farms := ball and not world.college
	var y := all.end.y - 40
	Press.make(on, Rect2(all.end.x - 370, y, 104, 40), "Release", func() -> void: does.call(Season.release), "plain")
	if farms:
		Press.make(on, Rect2(all.end.x - 260, y, 118, 40), "Send down", func() -> void: does.call(Season.send_down), "plain")
	Press.make(on, Rect2(all.end.x - (136 if farms else 260), y, 136 if farms else 260, 40), "Tidy (%d/%d)" % [club.men.size(), Season.limit(world)], func() -> void:
		Season.tidy(world, club)
		on.app.again()
		on.app.say("Your assistant kept the best at every position."), "plain")
	table.pick(0)


static func player(on: Canvas, man: Man) -> void:
	var look := on.look
	var world := on.world
	var ball := world.sport == Sport.BASEBALL
	var secret := hidden(world, man)
	var all := _space(on)
	var club := man.club
	var row := _facts(world, man)
	var pose := ("star_%d" % (1 if man.place in ["SP", "RP"] else (2 if man.place in ["SS", "2B", "3B", "CF"] else (0 if man.overall % 2 == 0 else 3)))) if ball else "face"
	if ball:
		# The Show's card: him on the left, the wheel in the middle, the numbers on the right.
		on.paint(func(to: Canvas) -> void:
			to.draw_rect(Rect2(24, 112, 330, 492), look.deep)
			to.draw_rect(Rect2(24, 112, 330, 492), Color(0, 0, 0, 0.25))
			if club:
				Emblem.draw(to, club, Rect2(52, 170, 274, 274)))
		Person.face(on, man, Rect2(24, 168, 330, 363), club)
		on.paint(func(to: Canvas) -> void:
			look.panel(to, Rect2(366, 112, 462, 492), "Ratings", "Potential %s" % man.potential)
			look.wheel(to, Vector2(597, 372), 88, man, secret))
		var plate := on.sheet(Rect2(24, 498, 330, 106))
		plate.paint(func(to: Canvas) -> void:
			to.draw_rect(Rect2(0, 0, 330, 106), look.box_top)
			look.say(to, Rect2(16, 8, 300, 22), man.first, look.label, 21, look.quiet)
			look.say(to, Rect2(16, 28, 300, 42), man.last.to_upper(), look.head, 40, look.ink)
			look.say(to, Rect2(16, 74, 300, 22), ("#%d  " % man.number if club else "") + Sport.long_name(world.sport, man.place), look.label, 19, look.ink))
	else:
		on.paint(func(to: Canvas) -> void:
			to.draw_rect(Rect2(24, all.position.y, 1232, 196), look.box)
			to.draw_colored_polygon(PackedVector2Array([Vector2(24, all.position.y), Vector2(420, all.position.y), Vector2(340, all.position.y + 196), Vector2(24, all.position.y + 196)]), look.deep)
			if club:
				Emblem.draw(to, club, Rect2(222, all.position.y + 28, 130, 130))
			look.say(to, Rect2(436, all.position.y + 18, 500, 28), man.first, look.strong, 22, look.quiet)
			look.say(to, Rect2(436, all.position.y + 44, 520, 56), man.last.to_upper(), look.head_tilted, 46, look.ink)
			look.say(to, Rect2(436, all.position.y + 106, 520, 24), "%s%s%s" % [Sport.long_name(world.sport, man.place), "   #%d" % man.number if club else "", "   " + club.full() if club else ""], look.strong, 17, look.mark)
			look.say(to, Rect2(436, all.position.y + 138, 520, 24), "%s    %d lb    %s    %s" % [man.tall(), man.weight, Man.LONG_CLASSES[man.year] if world.college and club else "Age %d" % man.age, man.from()], look.label, 16, look.ink)
			if not secret:
				look.overall(to, Rect2(1010, all.position.y + 34, 116, 90), man.overall, 58)
				look.say(to, Rect2(1010, all.position.y + 134, 116, 22), "Overall", look.label, 16, look.quiet, HORIZONTAL_ALIGNMENT_CENTER)
			else:
				look.star_row(to, Vector2(1000, all.position.y + 78), man.stars if man.stars else 3, 24)
			look.say(to, Rect2(1144, all.position.y + 34, 100, 90), man.potential, look.head, 48, look.ink, HORIZONTAL_ALIGNMENT_CENTER)
			look.say(to, Rect2(1144, all.position.y + 134, 100, 22), "Potential", look.label, 16, look.quiet, HORIZONTAL_ALIGNMENT_CENTER))
		Person.face(on, man, Rect2(28, all.position.y + 4, 176, 192), club)
		var groups: Dictionary = Sport.RATINGS[Sport.kind(world.sport, man.place)]
		on.paint(func(to: Canvas) -> void:
			var room := look.panel(to, Rect2(24, all.position.y + 208, 700, all.size.y - 208), "Ratings")
			var i := 0
			var tall := room.size.y / 8.0
			for part: String in groups:
				var first := true
				for name: String in groups[part]:
					var y := room.position.y + i * tall
					if first:
						to.draw_rect(Rect2(room.position.x, y, room.size.x, 1), Color(1, 1, 1, 0.14))
						look.say(to, Rect2(room.position.x, y, 120, tall), part, look.strong, 15, look.mark)
					var value: int = man.ratings[name]
					look.say(to, Rect2(room.position.x + 130, y, 170, tall), name, look.label, 16, look.ink)
					Look.bar(to, Rect2(room.position.x + 306, y + tall / 2 - 5, room.size.x - 376, 10), value / 99.0, look.mark)
					look.say(to, Rect2(room.end.x - 54, y, 50, tall), Man.grade(value) if secret else str(value), look.head, 20, Look.GOOD if value >= 85 else (Look.BAD if value < 58 else look.ink), HORIZONTAL_ALIGNMENT_RIGHT)
					first = false
					i += 1)
	# The right-hand side: the season and the man.
	var right := Rect2(840, 112, 416, 492) if ball else Rect2(736, all.position.y + 208, 520, all.size.y - 208)
	var whole := right
	on.paint(func(to: Canvas) -> void:
		right = whole
		var y := right.position.y
		if not man.stats.is_empty():
			var room := look.panel(to, Rect2(right.position, Vector2(right.size.x, 124)), "This season")
			var stats := Sport.stat_columns(world.sport, man.place).slice(0, 5)
			for i in stats.size():
				var spot := Rect2(room.position + Vector2(room.size.x / stats.size() * i, 0), Vector2(room.size.x / stats.size(), 38))
				look.say(to, spot, show(man, stats[i][0]), look.head, 29 if ball else 23, look.ink, HORIZONTAL_ALIGNMENT_CENTER)
				look.say(to, Rect2(spot.position + Vector2(0, 38), Vector2(spot.size.x, 20)), stats[i][1], look.label, 16 if ball else 13, look.quiet, HORIZONTAL_ALIGNMENT_CENTER)
			y += 136
		# His seasons before this one.
		var gone := man.past.slice(0, 3)
		if not gone.is_empty():
			var tall_past := 42 + gone.size() * 26.0
			var before := look.panel(to, Rect2(right.position.x, right.end.y - tall_past, right.size.x, tall_past), "Years before")
			for i in gone.size():
				var at := before.position + Vector2(0, i * 26 - 4)
				var there := world.by_id(gone[i][1])
				look.say(to, Rect2(at, Vector2(50, 26)), str(gone[i][0]), look.label, 17 if ball else 14, look.quiet)
				Emblem.draw(to, there, Rect2(at + Vector2(52, 1), Vector2(24, 24)))
				look.say(to, Rect2(at + Vector2(84, 0), Vector2(before.size.x - 84, 26)), gone[i][3], look.strong, 15 if ball else 13, look.ink)
				look.say(to, Rect2(at, Vector2(before.size.x, 26)), str(gone[i][2]), look.head, 18, look.quiet, HORIZONTAL_ALIGNMENT_RIGHT)
			right.size.y -= tall_past + 10
		var info := look.panel(to, Rect2(right.position.x, y, right.size.x, right.end.y - y), "About him")
		var tall := minf(36, info.size.y / row.size())
		for i in row.size():
			var line := Rect2(info.position + Vector2(0, i * tall), Vector2(info.size.x, tall))
			if i % 2 == 0:
				to.draw_rect(line, look.stripe)
			look.say(to, line.grow_individual(-10, 0, -10, 0), row[i][0], look.label, 18 if ball else 15, look.quiet)
			look.say(to, line.grow_individual(-140, 0, -10, 0), row[i][1], look.strong, 17 if ball else 15, look.ink, HORIZONTAL_ALIGNMENT_RIGHT))


static func _facts(world: World, man: Man) -> Array:
	var facts: Array = []
	if world.sport == Sport.BASEBALL:
		facts.append_array([["Size", "%s, %d lb" % [man.tall(), man.weight]], ["Bats / throws", "%s / %s" % [man.bats, man.hand]]])
	facts.append(["Hometown", man.from()])
	if man.club and world.college:
		facts.append_array([["Class", man.class_text()], ["Sponsor money", money_text(man, true)], ["Morale", _mood(man.mood)]])
	elif man.club:
		facts.append_array([["Contract", "%s, %d year%s" % [money_text(man, false), man.years, "" if man.years == 1 else "s"]], ["Morale", _mood(man.mood)]])
	elif man in world.free_agents:
		facts.append_array([["Asks for", money_text(man, false)], ["What he wants", man.note]])
	elif man in world.prospects:
		facts.append_array([["Scouts say", man.note], ["Scouted", "%d%%" % man.scouted], ["Class", Man.LONG_CLASSES[man.year]]])
	else:
		facts.append_array([["Cares about", man.note], ["Scouted", "%d%%" % man.scouted], ["National rank", "%d" % man.rank]])
	if man.club:
		facts.append(["Health", "Healthy" if man.hurt == "" else "%s, %d weeks" % [man.hurt, man.weeks_out]])
	return facts


static func _mood(value: int) -> String:
	return "Very happy" if value > 85 else ("Happy" if value > 66 else ("Fine" if value > 48 else "Unhappy"))


static func standings(on: Canvas) -> void:
	var look := on.look
	var world := on.world
	var all := _space(on)
	var ball := world.sport == Sport.BASEBALL
	if world.college:
		var left := Rect2(all.position, Vector2(808, all.size.y))
		on.paint(func(to: Canvas) -> void: look.box_strip(to, left))
		var table := DataTable.make(on, Rect2(left.position + Vector2(8, 46), left.size - Vector2(16, 54)), [
			["School", 3.4, "club", func(club: Club) -> Club: return club], ["Rank", 0.9, "num", func(club: Club) -> String: return "#%d" % club.rank if club.rank else "-"], ["Conference", 1.3, "bold", func(club: Club) -> String: return "%d-%d" % [club.group_won, club.group_lost]], ["All games", 1.2, "num", func(club: Club) -> String: return club.record(), func(club: Club) -> float: return club.share()], ["Streak", 1, "num", func(club: Club) -> String: return club.streak()], ["Points" if not ball else "Runs", 1, "plus", func(club: Club) -> int: return club.scored - club.allowed, func(club: Club) -> int: return club.scored - club.allowed]], world.table(on.club.group), (all.size.y - 84) / 10.0)
		table.lit = func(club: Club) -> bool: return club == on.club
		var group := [on.club.group]
		on.tabs(Rect2(left.position + Vector2(8, 8), Vector2(792, 32)), world.groups.map(func(name: String) -> String: return name.trim_prefix("The ")), group[0], func(i: int) -> void:
			group[0] = i
			table.fill(world.table(i))
			on.queue_redraw())
		on.paint(func(to: Canvas) -> void:
			var right := Rect2(all.position.x + 820, all.position.y, 412, all.size.y)
			var room := look.panel(to, right, world.groups[group[0]])
			var top := world.table(group[0])[0]
			look.tell(to, Rect2(room.position, Vector2(room.size.x, 50)), "\"%s\"" % world.slogans[group[0]], 18 if ball else 15, look.quiet)
			Emblem.draw(to, top, Rect2(room.position + Vector2(room.size.x / 2 - 80, 56), Vector2(160, 160)))
			look.say(to, Rect2(room.position + Vector2(0, 224), Vector2(room.size.x, 34)), top.city, look.head, 32 if ball else 23, look.ink, HORIZONTAL_ALIGNMENT_CENTER)
			look.say(to, Rect2(room.position + Vector2(0, 258), Vector2(room.size.x, 24)), "leads at %d-%d" % [top.group_won, top.group_lost], look.label, 19 if ball else 15, look.quiet, HORIZONTAL_ALIGNMENT_CENTER)
			var next := world.games.filter(func(game: Dictionary) -> bool: return not game["played"] and game["series"] == 0 and game["home"].group == group[0] and game["away"].group == group[0]).slice(0, 5)
			look.say(to, Rect2(room.position + Vector2(0, 296), Vector2(room.size.x, 24)), "Coming up", look.head if ball else look.strong, 20 if ball else 16, look.mark)
			for i in next.size():
				look.say(to, Rect2(room.position + Vector2(0, 322 + i * 25), room.size * Vector2(1, 0) + Vector2(0, 25)), "%s at %s" % [next[i]["away"].city, next[i]["home"].city], look.body, 16 if ball else 14, look.ink)
				if room.size.x > 350:
					look.say(to, Rect2(room.position + Vector2(0, 322 + i * 25), room.size * Vector2(1, 0) + Vector2(0, 25)), world.date_text(next[i]["day"]).get_slice(", ", 1), look.label, 16 if ball else 13, look.quiet, HORIZONTAL_ALIGNMENT_RIGHT))
		return
	var divisions := world.divisions()
	var wide := (all.size.x - 12) / 2.0
	var tall := (all.size.y - 12.0 * (divisions.size() - 1)) / divisions.size()
	for group in 2:
		for i in divisions.size():
			var place := Rect2(all.position + Vector2(group * (wide + 12), i * (tall + 12)), Vector2(wide, tall))
			var rows := world.table(group, divisions[i])
			on.paint(func(to: Canvas) -> void:
				if ball:
					look.panel(to, place, "%s %s" % [world.groups[group], divisions[i]])
				else:
					look.box_strip(to, place)
					look.say(to, Rect2(place.position + Vector2(14, 3), Vector2(300, 24)), "%s %s" % [world.groups[group].trim_suffix(" Conference"), divisions[i]], look.strong, 15, look.ink))
			var top := 32.0 if ball else 2.0
			var table := DataTable.make(on, Rect2(place.position + Vector2(4, top), Vector2(wide - 8, tall - top - 2)), [
				["" if ball else "%s %s" % [world.groups[group].trim_suffix(" Conference"), divisions[i]], 3.2, "club", func(club: Club) -> Club: return club], ["W-L", 1, "bold", func(club: Club) -> String: return club.record()], ["Percent", 1, "num", func(club: Club) -> String: return club.percent()], ["Streak", 0.9, "num", func(club: Club) -> String: return club.streak()], ["Last 10" if ball else "Last 5", 1, "num", func(club: Club) -> String: return club.last(10 if ball else 5)], ["Runs" if ball else "Points", 0.9, "plus", func(club: Club) -> int: return club.scored - club.allowed]], rows, (tall - top - 30) / rows.size())
			table.lit = func(club: Club) -> bool: return club == on.club
			table.at = -1


static func leaders(on: Canvas) -> void:
	var look := on.look
	var world := on.world
	var all := _space(on)
	var ball := world.sport == Sport.BASEBALL
	var hitters: Array = ["C", "1B", "2B", "3B", "SS", "LF", "CF", "RF", "DH"]
	var kinds: Array = [["Average", "AVG", hitters], ["Homers", "HR", hitters], ["OPS", "OPS", hitters], ["ERA", "ERA", ["SP"]], ["Strikeouts", "K", ["SP"]], ["Saves", "SV", ["RP"]]] if ball else [["Passing yards", "YDS", ["QB"]], ["Passer rating", "RTG", ["QB"]], ["Rushing yards", "YDS", ["HB"]], ["Receiving yards", "YDS", ["WR", "TE"]], ["Sacks", "SACK", Sport.DEFENSE], ["Interceptions", "INT", ["CB", "FS", "SS"]]]
	var at := [0]
	var best := func(i: int) -> Array: return world.leaders(kinds[i][1], kinds[i][2], 10, kinds[i][1] == "ERA")
	var left := Rect2(all.position, Vector2(all.size.x - 382, all.size.y))
	var side := on.sheet(Rect2(all.end.x - 370, all.position.y, 370, all.size.y))
	on.paint(func(to: Canvas) -> void: look.box_strip(to, left))
	var columns := func() -> Array:
		return [["Rank", 0.7, "num", func(man: Man) -> int: return (best.call(at[0]) as Array).find(man) + 1], ["Player", 3, "man", func(man: Man) -> Man: return man], ["Team", 2.7, "club", func(man: Man) -> Club: return man.club], ["Plays", 0.8, "num", func(man: Man) -> String: return man.place], [kinds[at[0]][0], 1.5, "bold", func(man: Man) -> String: return show(man, kinds[at[0]][1])]]
	var table := DataTable.make(on, Rect2(left.position + Vector2(8, 46), left.size - Vector2(16, 54)), columns.call(), best.call(0), (left.size.y - 84) / 10.0)
	table.lit = func(man: Man) -> bool: return man.club == on.club
	table.chosen.connect(func(man: Man) -> void: side_card(side, man))
	table.opened.connect(on.app.card)
	on.tabs(Rect2(left.position + Vector2(8, 8), Vector2(left.size.x - 16, 32)), kinds.map(func(one: Array) -> String: return one[0]), 0, func(i: int) -> void:
		at[0] = i
		table.fill(best.call(i), columns.call()))
	table.pick(0)


static func schedule(on: Canvas) -> void:
	var look := on.look
	var world := on.world
	var club := on.club
	if world.sport == Sport.FOOTBALL:
		Football.weeks(on)
		return
	var date := world.date_of(mini(world.today, world.games[-1]["day"]))
	var month := [int(date["month"])]
	var by := {}
	for game in world.club_games(club):
		by[game["day"]] = game
	var place := Rect2(24, 112, 1232, 492)
	on.paint(func(to: Canvas) -> void:
		look.panel(to, place, "%s %d" % [World.MONTHS[month[0] - 1], date["year"]], "%s   %s" % [club.record(), world.place_text(club)])
		var first := int(Time.get_unix_time_from_datetime_string("%d-%02d-01" % [date["year"], month[0]])) / 86400 - world.opening
		var shift: int = world.date_of(first)["weekday"]
		var many: int = 31 if month[0] in [1, 3, 5, 7, 8, 10, 12] else (28 if month[0] == 2 else 30)
		var wide := 1216.0 / 7.0
		var tall := 430.0 / ceilf((shift + many) / 7.0)
		for i in 7:
			look.say(to, Rect2(32 + i * wide, 146, wide, 24), World.DAYS[i], look.label, 17, look.quiet, HORIZONTAL_ALIGNMENT_CENTER)
		for i in many:
			var cell := Rect2(32 + (shift + i) % 7 * wide, 170 + (shift + i) / 7 * tall, wide - 4, tall - 4)
			var day := first + i
			to.draw_rect(cell, look.stripe if by.has(day) else Color(1, 1, 1, 0.02))
			if by.has(day):
				var game: Dictionary = by[day]
				var home: bool = game["home"] == club
				var other: Club = game["away"] if home else game["home"]
				if game["played"]:
					var won: bool = (game["home_score"] > game["away_score"]) == home
					to.draw_rect(cell, Color(Look.GOOD, 0.17) if won else Color(Look.BAD, 0.15))
					look.say(to, Rect2(cell.position + Vector2(78, tall * 0.38), Vector2(wide - 88, 30)), "%s %d-%d" % ["W" if won else "L", maxi(game["home_score"], game["away_score"]), mini(game["home_score"], game["away_score"])], look.head, 23, Look.GOOD if won else Look.BAD)
				else:
					look.say(to, Rect2(cell.position + Vector2(78, tall * 0.38), Vector2(wide - 88, 30)), "Home" if home else "Away", look.label, 18, look.quiet)
				Emblem.draw(to, other, Rect2(cell.position + Vector2(26, tall * 0.5 - 24), Vector2(46, 46)))
				look.say(to, Rect2(cell.position + Vector2(78, 5), Vector2(wide - 88, 22)), ("vs " if home else "at ") + (other.id if not world.college else other.city), look.label, 17, look.ink)
			look.say(to, Rect2(cell.position + Vector2(6, 3), Vector2(30, 18)), str(i + 1), look.label, 16, look.quiet)
			if day == world.today:
				to.draw_rect(cell, look.mark, false, 3))
	var span := Vector2i(world.date_of(0)["month"], world.date_of(world.games[-1]["day"])["month"])
	var turn := func(step: int) -> void:
		month[0] = clampi(month[0] + step, span.x, span.y)
		on.queue_redraw()
	Press.make(on, Rect2(560, 114, 130, 28), "Month before", turn.bind(-1), "plain")
	Press.make(on, Rect2(696, 114, 130, 28), "Month after", turn.bind(1), "plain")


# Moves

static func worth(man: Man) -> float:
	return pow(maxf(man.overall - 55, 0) / 10.0, 2.3) * (1.0 + maxf(30 - man.age, -6) * 0.045)


static func trades(on: Canvas) -> void:
	var look := on.look
	var world := on.world
	var all := _space(on)
	var others := world.clubs.filter(func(one: Club) -> bool: return one != on.club)
	var with := [0]
	var give: Array[Man] = []
	var get: Array[Man] = []
	var wide := 396.0
	var sides: Array[DataTable] = []
	var columns: Array = [["Player", 3, "man", func(man: Man) -> Man: return man, func(man: Man) -> String: return man.last], ["Plays", 0.9, "num", func(man: Man) -> String: return man.place, func(man: Man) -> String: return man.place], ["Age", 0.8, "num", func(man: Man) -> int: return man.age, func(man: Man) -> int: return man.age], ["Overall", 1.1, "overall", func(man: Man) -> int: return man.overall, func(man: Man) -> int: return man.overall]]
	var men := func(club: Club) -> Array:
		var found := club.men.duplicate()
		found.sort_custom(func(a: Man, b: Man) -> bool: return a.overall > b.overall)
		return found
	on.paint(func(to: Canvas) -> void:
		for i in 2:
			var club: Club = on.club if i == 0 else others[with[0]]
			var x := all.position.x + i * (all.size.x - wide)
			look.box_strip(to, Rect2(x, all.position.y, wide, all.size.y))
			to.draw_rect(Rect2(x, all.position.y, wide, 54), Look.dark_enough(club.primary, 5.0))
			Emblem.draw(to, club, Rect2(x + 8, all.position.y + 4, 46, 46))
			look.say(to, Rect2(x + 64, all.position.y, wide - (150 if i else 80), 54), club.name.to_upper(), look.head, 26 if world.sport == Sport.BASEBALL else 20, Color.WHITE)
		var middle := Rect2(all.position.x + wide + 12, all.position.y, all.size.x - wide * 2 - 24, all.size.y)
		var room := look.panel(to, middle, "The offer")
		for i in 2:
			var list: Array[Man] = give if i == 0 else get
			var y := room.position.y + i * 150
			look.say(to, Rect2(room.position.x, y, room.size.x, 24), "You send" if i == 0 else "You get", look.strong, 17, look.mark)
			if list.is_empty():
				look.say(to, Rect2(room.position.x, y + 28, room.size.x, 24), "Click a player to add him", look.body, 15, look.quiet)
			for k in list.size():
				look.say(to, Rect2(room.position.x, y + 28 + k * 28, room.size.x - 50, 26), "%s   %s" % [list[k].place, list[k].full()], look.body, 17, look.ink)
				look.overall(to, Rect2(room.end.x - 38, y + 28 + k * 28, 36, 24), list[k].overall, 17)
		var one := Season.value(give)
		var two := Season.value(get)
		var y := room.position.y + 312
		look.say(to, Rect2(room.position.x, y, room.size.x, 22), "Fair for them?", look.label, 17 if world.sport == Sport.BASEBALL else 14, look.quiet)
		var share := 0.5 if one + two == 0 else one / (one + two)
		Look.bar(to, Rect2(room.position.x, y + 28, room.size.x, 14), share, Look.GOOD if share >= 0.51 else (Look.WARN if share > 0.42 else Look.BAD))
		to.draw_rect(Rect2(room.get_center().x - 1, y + 23, 3, 24), Color.WHITE)
		look.say(to, Rect2(room.position.x, y + 48, room.size.x, 24), "Nothing offered yet" if one + two == 0 else ("They would take this" if share >= 0.51 else ("Close, add a little" if share > 0.42 else "Not nearly enough")), look.strong, 16, look.ink, HORIZONTAL_ALIGNMENT_CENTER))
	for i in 2:
		var x := all.position.x + i * (all.size.x - wide)
		var table := DataTable.make(on, Rect2(x + 6, all.position.y + 58, wide - 12, all.size.y - 64), columns, men.call(on.club if i == 0 else others[0]), 42)
		var list: Array[Man] = give if i == 0 else get
		var other := i == 1
		table.gui_input.connect(func(event: InputEvent) -> void:
			if (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and event.position.y > DataTable.HEAD) or event.is_action_pressed("ui_accept"):
				var man: Man = table.things[table.at]
				if man in list:
					list.erase(man)
				elif list.size() < 4:
					list.append(man)
				else:
					on.app.say("Four players a side is the limit.")
				on.queue_redraw())
		table.lit = func(man: Man) -> bool: return man in list and (other or true)
		sides.append(table)
	var turn := func(step: int) -> void:
		with[0] = posmod(with[0] + step, others.size())
		get.clear()
		sides[1].fill(men.call(others[with[0]]))
		on.queue_redraw()
	Press.make(on, Rect2(all.end.x - 78, all.position.y + 10, 34, 34), "Team before", turn.bind(-1), "round", "back")
	var after := Press.make(on, Rect2(all.end.x - 8, all.position.y + 44, 34, 34), "Team after", turn.bind(1), "round", "back")
	after.rotation = PI
	Press.make(on, Rect2(all.position.x + wide + 24, all.end.y - 56, all.size.x - wide * 2 - 48, 44), "Offer the trade", func() -> void:
		var answer := Season.trade(world, others[with[0]], give, get)
		if "Deal" in answer:
			on.app.again()
		on.app.say(answer), "main")


static func free_agents(on: Canvas) -> void:
	var world := on.world
	_market(on, world.free_agents, [["Rank", 0.7, "num", func(man: Man) -> int: return man.rank, func(man: Man) -> int: return -man.rank], ["Player", 3.1, "man", func(man: Man) -> Man: return man], ["Plays", 0.9, "num", func(man: Man) -> String: return man.place, func(man: Man) -> String: return man.place], ["Age", 0.8, "num", func(man: Man) -> int: return man.age, func(man: Man) -> int: return man.age], ["Overall", 1.1, "overall", func(man: Man) -> int: return man.overall, func(man: Man) -> int: return man.overall], ["Asks for", 1.2, "num", func(man: Man) -> String: return money_text(man, false), func(man: Man) -> float: return man.pay], ["What he wants", 2.8, "text", func(man: Man) -> String: return man.note]],
		"Sign him", func(man: Man) -> String: return Season.sign_him(world, man))


## A list with a card beside it and one thing to do with the man chosen.
static func _market(on: Canvas, men: Array, columns: Array, word: String, does: Callable) -> void:
	var all := _space(on)
	var left := Rect2(all.position, Vector2(all.size.x - 382, all.size.y))
	var side := on.sheet(Rect2(all.end.x - 370, all.position.y, 370, all.size.y - 54))
	var places: Array = ["All"]
	for place: String in Sport.PLACES[on.world.sport]:
		places.append(place)
	var groups: Array = [["Everyone", places]]
	if on.world.sport == Sport.BASEBALL:
		groups.append_array([["Pitchers", ["SP", "RP"]], ["Infield", ["C", "1B", "2B", "3B", "SS"]], ["Outfield", ["LF", "CF", "RF", "DH"]]])
	else:
		groups.append_array([["Quarterbacks", ["QB"]], ["Skill", ["HB", "FB", "WR", "TE"]], ["Line", ["LT", "LG", "C", "RG", "RT"]], ["Front seven", ["LE", "DT", "RE", "LOLB", "MLB", "ROLB"]], ["Secondary", ["CB", "FS", "SS"]]])
	on.paint(func(to: Canvas) -> void: on.look.box_strip(to, left))
	if men.is_empty():
		on.paint(func(to: Canvas) -> void: on.look.say(to, left, "Nobody here right now.", on.look.strong, 18, on.look.quiet, HORIZONTAL_ALIGNMENT_CENTER))
		return
	var table := DataTable.make(on, Rect2(left.position + Vector2(8, 46), left.size - Vector2(16, 54)), columns, men, _row(on))
	table.chosen.connect(func(man: Man) -> void: side_card(side, man))
	table.opened.connect(on.app.card)
	on.tabs(Rect2(left.position + Vector2(8, 8), Vector2(left.size.x - 16, 32)), groups.map(func(one: Array) -> String: return one[0]), 0, func(i: int) -> void:
		table.fill(men.filter(func(man: Man) -> bool: return man.place in groups[i][1])))
	Press.make(on, Rect2(all.end.x - 370, all.end.y - 46, 370, 46), word, func() -> void:
		if table.things.is_empty():
			return
		var answer: String = does.call(table.things[table.at])
		on.app.again()
		on.app.say(answer), "main")
	table.pick(0)


static func draft(on: Canvas) -> void:
	_market(on, on.world.prospects, prospect_columns(on.world), "Put on or take off my board", func(man: Man) -> String:
		man.wanted = not man.wanted
		return "%s is %s your draft board.%s" % [man.full(), "on" if man.wanted else "off", " Your scouts watch him now." if man.wanted else ""])


static func prospect_columns(_world: World) -> Array:
	return [["Rank", 0.7, "num", func(man: Man) -> int: return man.rank, func(man: Man) -> int: return -man.rank], ["Player", 3.1, "man", func(man: Man) -> Man: return man], ["Plays", 0.9, "num", func(man: Man) -> String: return man.place, func(man: Man) -> String: return man.place], ["Today", 0.9, "grade", func(man: Man) -> String: return man.today()], ["Potential", 1.1, "grade", func(man: Man) -> String: return man.potential], ["Scouted", 1.6, "share", func(man: Man) -> float: return man.scouted, func(man: Man) -> int: return man.scouted], ["Badge", 0.8, "badge", func(man: Man) -> String: return man.badge], ["My board", 1.0, "badge", func(man: Man) -> String: return "check" if man.wanted else "", func(man: Man) -> int: return int(man.wanted)]]


static func _recruit_columns(world: World) -> Array:
	return [["Rank", 0.7, "num", func(man: Man) -> int: return man.rank, func(man: Man) -> int: return -man.rank], ["Player", 2.9, "man", func(man: Man) -> Man: return man], ["Plays", 0.8, "num", func(man: Man) -> String: return man.place, func(man: Man) -> String: return man.place], ["Stars", 1.4, "stars", func(man: Man) -> int: return man.stars, func(man: Man) -> int: return man.stars], ["Potential", 1.0, "grade", func(man: Man) -> String: return man.potential], ["Leader", 2.1, "club", func(man: Man) -> Club: return man.promised if man.promised else (man.interest[0]["club"] if not man.interest.is_empty() else null)], ["You are", 0.9, "num", func(man: Man) -> String: return ("Yours" if man.promised == world.user else "Gone") if man.promised else (World.ordinal(world.standing_with(man)) if world.standing_with(man) else "-"), func(man: Man) -> int: return -(world.standing_with(man) if world.standing_with(man) else 9)], ["Badge", 0.7, "badge", func(man: Man) -> String: return man.badge]]


static func recruits(on: Canvas) -> void:
	_market(on, on.world.recruits, _recruit_columns(on.world), "Put on or take off my board", func(man: Man) -> String:
		return _want(on, man))


static func _want(on: Canvas, man: Man) -> String:
	if man.promised:
		return "%s has already chosen %s." % [man.full(), man.promised.city]
	if man.club == on.club:
		return "He's yours, but he wants to leave. Winning may change his mind."
	man.wanted = not man.wanted
	man.effort = clampi(Season.hours_left(on.world), 0, 5) if man.wanted else 0
	if man.wanted and on.world.standing_with(man) == 0:
		man.interest[-1] = {"club": on.club, "share": 8.0}
	return "%s is %s your board.%s" % [man.full(), "on" if man.wanted else "off", " He gets %d hours a week." % man.effort if man.wanted else ""]


static func portal(on: Canvas) -> void:
	_market(on, on.world.portal, [["Rank", 0.7, "num", func(man: Man) -> int: return man.rank], ["Player", 2.9, "man", func(man: Man) -> Man: return man], ["Plays", 0.8, "num", func(man: Man) -> String: return man.place, func(man: Man) -> String: return man.place], ["Overall", 1.0, "overall", func(man: Man) -> int: return man.overall, func(man: Man) -> int: return man.overall], ["Class", 1.0, "num", func(man: Man) -> String: return Man.CLASSES[man.year]], ["Leaves", 2.0, "club", func(man: Man) -> Club: return man.club], ["Why", 2.3, "text", func(man: Man) -> String: return man.note]], "Put on or take off my board", func(man: Man) -> String: return _want(on, man))


## The recruiting board: who you are after, and the race for the one chosen.
static func board(on: Canvas) -> void:
	var look := on.look
	var world := on.world
	var all := _space(on)
	var ball := world.sport == Sport.BASEBALL
	var men: Array = (world.recruits + world.portal).filter(func(man: Man) -> bool: return man.wanted)
	var left := Rect2(all.position, Vector2(all.size.x - 432, all.size.y))
	on.paint(func(to: Canvas) -> void:
		look.panel(to, left, "My board", "%d said yes, %d of %d hours a week left" % [men.filter(func(man: Man) -> bool: return man.promised == on.club).size(), Season.hours_left(world), Season.HOURS]))
	if men.is_empty():
		on.paint(func(to: Canvas) -> void: look.say(to, left, "Nobody here yet. Add players from Find recruits or the portal, then spend hours on them.", look.strong, 18, look.quiet, HORIZONTAL_ALIGNMENT_CENTER))
		return
	var side := on.sheet(Rect2(all.end.x - 420, all.position.y, 420, all.size.y))
	var table := DataTable.make(on, Rect2(left.position + Vector2(8, 38), left.size - Vector2(16, 46)), _recruit_columns(world).slice(1, 7) + [["Hours", 0.8, "bold", func(man: Man) -> int: return man.effort, func(man: Man) -> int: return man.effort]], men, 48)
	table.opened.connect(on.app.card)
	table.chosen.connect(func(man: Man) -> void:
		side.wipe()
		side.paint(func(to: Canvas) -> void:
			to.draw_rect(Rect2(0, 0, 420, side.size.y), look.box)
			to.draw_rect(Rect2(0, 0, 420, 138), look.deep)
			look.say(to, Rect2(150, 14, 260, 24), man.first, look.label, 20 if ball else 16, Color.WHITE)
			look.say(to, Rect2(150, 36, 260, 36), man.last.to_upper(), look.head, 32 if ball else 25, Color.WHITE)
			look.say(to, Rect2(150, 74, 260, 22), "%s, %s" % [Sport.long_name(world.sport, man.place), man.from()], look.label, 17 if ball else 14, Color.WHITE)
			look.star_row(to, Vector2(150, 114), man.stars, 20)
			look.say(to, Rect2(16, 146, 300, 28), "Who he likes", look.head if ball else look.strong, 20 if ball else 16, look.ink)
			look.say(to, Rect2(16, 146, 388, 28), "Cares about: %s" % man.note.to_lower(), look.label, 16 if ball else 13, look.quiet, HORIZONTAL_ALIGNMENT_RIGHT)
			var tall := (side.size.y - 276) / 6.0
			for i in man.interest.size():
				var one: Club = man.interest[i]["club"]
				var y := 176 + i * tall
				if one == on.club:
					to.draw_rect(Rect2(8, y, 404, tall - 3), Color(look.mark, 0.18))
				Emblem.draw(to, one, Rect2(16, y + 3, tall - 9, tall - 9))
				look.say(to, Rect2(24 + tall, y, 150, tall - 3), one.city, look.strong, 16 if ball else 14, look.ink)
				var strong := one.primary if one.primary.get_luminance() > 0.16 else one.secondary
				Look.bar(to, Rect2(206, y + tall / 2 - 7, 156, 11), man.interest[i]["share"] / 100.0, Look.light_enough(strong, 3.0))
				look.say(to, Rect2(364, y, 44, tall - 3), "%d%%" % roundi(man.interest[i]["share"]), look.label, 17 if ball else 14, look.ink, HORIZONTAL_ALIGNMENT_RIGHT))
		Person.face(side, man, Rect2(10, 8, 126, 130), man.club)
		var spend := func(more: int) -> void:
			if man.promised:
				on.app.say("%s has already chosen %s." % [man.full(), man.promised.city])
				return
			man.effort = clampi(man.effort + clampi(more, -99, Season.hours_left(world)), 0, Season.MOST_HOURS)
			on.app.set_meta("row", man)
			on.app.again()
		Press.make(side, Rect2(12, side.size.y - 94, 194, 38), "Less time", spend.bind(-2), "plain")
		Press.make(side, Rect2(214, side.size.y - 94, 194, 38), "More time", spend.bind(2), "main")
		Press.make(side, Rect2(12, side.size.y - 48, 194, 38), "Player card", func() -> void: on.app.card(man), "plain")
		Press.make(side, Rect2(214, side.size.y - 48, 194, 38), "Take off board", func() -> void:
			man.wanted = false
			man.effort = 0
			on.app.again(), "plain"))
	# The one just given more time stays chosen.
	table.pick(maxi(men.find(on.app.get_meta("row", null)), 0))


static func rankings(on: Canvas) -> void:
	var look := on.look
	var world := on.world
	var all := _space(on)
	var side := on.sheet(Rect2(all.end.x - 420, all.position.y, 420, all.size.y))
	var left := Rect2(all.position, Vector2(all.size.x - 432, all.size.y))
	on.paint(func(to: Canvas) -> void: look.box_strip(to, left))
	var table := DataTable.make(on, Rect2(left.position + Vector2(8, 8), left.size - Vector2(16, 16)), [["Rank", 0.8, "bold", func(club: Club) -> int: return club.rank], ["School", 3.4, "club", func(club: Club) -> Club: return club], ["Record", 1.1, "num", func(club: Club) -> String: return club.record(), func(club: Club) -> float: return club.share()], ["Conference", 1.7, "text", func(club: Club) -> String: return world.groups[club.group]], ["Streak", 0.9, "num", func(club: Club) -> String: return club.streak()], ["Next", 1.7, "text", func(club: Club) -> String:
		var game := world.next_game(club)
		return "-" if game.is_empty() else (("vs " + game["away"].city) if game["home"] == club else ("at " + game["home"].city))]], world.ranked(), _row(on))
	table.lit = func(club: Club) -> bool: return club == on.club
	table.chosen.connect(func(club: Club) -> void: club_card(side, club))
	table.pick(maxi(on.club.rank - 1, 0))


static func club_card(on: Canvas, club: Club) -> void:
	on.wipe()
	var look := on.look
	var ball := on.world.sport == Sport.BASEBALL
	var wide := on.size.x
	var strong := Look.dark_enough(club.primary, 4.0)
	on.paint(func(to: Canvas) -> void:
		to.draw_rect(Rect2(Vector2.ZERO, on.size), look.box)
		to.draw_rect(Rect2(0, 0, wide, 214), strong)
		Emblem.draw(to, club, Rect2(wide / 2 - 66, 10, 132, 132))
		look.say(to, Rect2(10, 144, wide - 20, 36), club.city.to_upper(), look.head, 33 if ball else 25, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		look.say(to, Rect2(10, 180, wide - 20, 24), "%s   %s" % [club.name, club.record()], look.label, 19 if ball else 15, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		var numbers: Array = [["Overall", club.overall], ["Hitting" if ball else "Offense", club.offense], ["Pitching" if ball else "Defense", club.defense]]
		for i in 3:
			var x := 16 + i * (wide - 32) / 3.0
			look.say(to, Rect2(x, 224, (wide - 32) / 3.0, 34), str(numbers[i][1]), look.head, 32 if ball else 25, look.ink, HORIZONTAL_ALIGNMENT_CENTER)
			look.say(to, Rect2(x, 256, (wide - 32) / 3.0, 20), numbers[i][0], look.label, 16 if ball else 13, look.quiet, HORIZONTAL_ALIGNMENT_CENTER)
		look.say(to, Rect2(16, 286, 200, 26), "Best players", look.head if ball else look.strong, 20 if ball else 16, look.mark))
	var men := club.men.duplicate()
	men.sort_custom(func(a: Man, b: Man) -> bool: return a.overall > b.overall)
	var table := DataTable.make(on, Rect2(8, 312, wide - 16, on.size.y - 320), [["Player", 3, "man", func(man: Man) -> Man: return man], ["Plays", 1, "num", func(man: Man) -> String: return man.place], ["Overall", 1, "overall", func(man: Man) -> int: return man.overall]], men.slice(0, 8), 42)
	table.at = -1
	table.opened.connect(on.app.card)


# The end of the season

## A tree of games. rounds: [[club or null, seed], ...] for every round, drawn from the outside in or left to right.
static func _slot(to: Canvas, place: Rect2, club: Club, seed_text: String, out := false, less := 0.0) -> void:
	var look := to.look
	var mine := club != null and club == to.club
	to.draw_rect(place, look.box if club == null or not mine else look.deep)
	if club == null:
		look.say(to, place.grow_individual(-12, 0, -6, 0), seed_text, look.label, 15 if look.sport == Sport.BASEBALL else 13, look.quiet)
		return
	to.draw_rect(Rect2(place.position, Vector2(5, place.size.y)), Look.light_enough(club.primary if club.primary.get_luminance() > 0.12 else club.secondary, 1.8))
	look.say(to, Rect2(place.position + Vector2(10, 0), Vector2(20, place.size.y)), seed_text, look.label, 16 if look.sport == Sport.BASEBALL else 13, look.quiet if not mine else Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	Emblem.draw(to, club, Rect2(place.position + Vector2(33, 2), Vector2.ONE * (place.size.y - 4)))
	look.say(to, Rect2(place.position + Vector2(38 + place.size.y, 0), place.size - Vector2(44 + place.size.y + less, 0)), club.city if to.world.college else club.name, look.strong, 16 if look.sport == Sport.BASEBALL else 14, Color(look.ink, 0.5 if out else 1.0))


static func road(on: Canvas) -> void:
	var look := on.look
	var world := on.world
	var all := _space(on)
	var ball := world.sport == Sport.BASEBALL
	if not world.bracket.is_empty():
		Office.bracket(on)
		return
	if world.college and ball:
		var top := world.clubs.duplicate()
		top.sort_custom(func(a: Club, b: Club) -> bool: return world.power(a) > world.power(b))
		on.paint(func(to: Canvas) -> void:
			var room := look.panel(to, all, "The road to Bonmaha", "If the season ended today")
			var titles: Array = ["Regionals", "Super regionals", "The last four in Bonmaha", "Champion"]
			var xs: Array = [0.0, 520.0, 800.0, 1044.0]
			for i in 4:
				look.say(to, Rect2(room.position + Vector2(xs[i], -4), Vector2(250, 24)), titles[i], look.label, 18, look.quiet)
			for i in 8:
				# Eight hosts with three guests each.
				var x := room.position.x + (i % 2) * 254
				var y := room.position.y + 24 + (i / 2) * 105
				var order := [0, 7, 3, 4, 1, 6, 2, 5]
				var host: int = order[i]
				var group: Array = [host, 15 - host, 16 + host, 31 - host]
				for k in 4:
					_slot(to, Rect2(x, y + k * 24.5, 246, 23), top[group[k]], str(k + 1))
			for i in 4:
				var y := room.position.y + 24 + i * 105
				for k in 2:
					_slot(to, Rect2(room.position.x + 520, y + 22 + k * 28, 250, 26), null, "Winner at %s" % top[[0, 7, 3, 4, 1, 6, 2, 5][i * 2 + k]].city)
				to.draw_line(Vector2(room.position.x + 502, y + 50), Vector2(room.position.x + 518, y + 50), Color(1, 1, 1, 0.4), 2)
			for i in 2:
				var y := room.position.y + 24 + i * 210
				for k in 2:
					_slot(to, Rect2(room.position.x + 800, y + 74 + k * 28, 216, 26), null, "Super regional %d" % (i * 2 + k + 1))
				for k: float in [50.0, 155.0]:
					to.draw_line(Vector2(room.position.x + 772, y + k), Vector2(room.position.x + 784, y + k), Color(1, 1, 1, 0.4), 2)
				to.draw_line(Vector2(room.position.x + 784, y + 50), Vector2(room.position.x + 784, y + 155), Color(1, 1, 1, 0.4), 2)
				to.draw_line(Vector2(room.position.x + 784, y + 102), Vector2(room.position.x + 798, y + 102), Color(1, 1, 1, 0.4), 2)
			Look.icon(to, "trophy", Rect2(room.position.x + 1060, room.position.y + 150, 110, 110), Color("ffcf4a"))
			look.say(to, Rect2(room.position.x + 1024, room.position.y + 268, 180, 30), "The Bonmaha Cup", look.head, 24, look.ink, HORIZONTAL_ALIGNMENT_CENTER))
		return
	if world.college:
		_college_playoff(on, all)
		return
	# Two halves meeting in the middle.
	var many := 6 if ball else 7
	on.paint(func(to: Canvas) -> void:
		var room := look.panel(to, all, "If the season ended today", "Top seeds rest in the first round")
		var line := Color(1, 1, 1, 0.4)
		var wide := 214.0
		var high := 30.0
		for group in 2:
			var men := Season.seeds(world, group)
			var flip := group == 1
			var x_of := func(from_edge: float, width: float) -> float: return room.position.x + from_edge if not flip else room.end.x - from_edge - width
			look.say(to, Rect2(x_of.call(0, 400), room.position.y - 2, 400, 26), world.groups[group], look.head, 24 if ball else 18, look.mark, HORIZONTAL_ALIGNMENT_RIGHT if flip else HORIZONTAL_ALIGNMENT_LEFT)
			var firsts: Array = [[3, 4], [2, 5]] if ball else [[3, 4], [2, 5], [1, 6]]
			var step := 128.0 if ball else 112.0
			for i in firsts.size():
				var y := room.position.y + 40 + i * step + (18 if ball else 0)
				for k in 2:
					_slot(to, Rect2(x_of.call(0, wide), y + k * (high + 3), wide, high), men[firsts[i][k]], str(firsts[i][k] + 1))
				var a: float = x_of.call(wide + 2, 14)
				to.draw_rect(Rect2(a, y + high, 14, 2), line)
			var second: Array = [[0, "Lowest seed left" if not ball else "4 or 5"], [1, "3 or 6"]] if ball else [[0, "Lowest seed left"], [-1, "Two winners meet"]]
			for i in 2:
				var y := room.position.y + 40 + i * (128.0 if ball else 168.0) + (18 if ball else 28)
				_slot(to, Rect2(x_of.call(wide + 18, wide - 24), y, wide - 24, high), men[second[i][0]] if second[i][0] >= 0 else null, str(second[i][0] + 1) if second[i][0] >= 0 else "First-round winner")
				_slot(to, Rect2(x_of.call(wide + 18, wide - 24), y + high + 3, wide - 24, high), null, second[i][1] if second[i][0] >= 0 else "First-round winner")
			_slot(to, Rect2(x_of.call(wide * 2 + 12, 130), room.position.y + (128 if ball else 160), 130, high), null, "%s final" % world.groups[group].get_slice(" ", 0))
			# Who is just outside.
			var y := room.end.y - 84
			look.say(to, Rect2(x_of.call(0, 400), y, 400, 22), "Still chasing", look.label, 17 if ball else 14, look.quiet, HORIZONTAL_ALIGNMENT_RIGHT if flip else HORIZONTAL_ALIGNMENT_LEFT)
			for i in 3:
				var club := men[many + i]
				var back := ((men[many - 1].won - club.won) + (club.lost - men[many - 1].lost)) / 2.0
				var spot := Rect2(x_of.call(i * 182.0, 176), y + 26, 176, 50)
				to.draw_rect(spot, look.deep if club == to.club else look.stripe)
				Emblem.draw(to, club, Rect2(spot.position + Vector2(6, 6), Vector2(38, 38)))
				look.say(to, Rect2(spot.position + Vector2(50, 3), Vector2(122, 24)), club.name, look.strong, 15 if ball else 13, look.ink)
				look.say(to, Rect2(spot.position + Vector2(50, 25), Vector2(122, 20)), "level" if back <= 0 else "%s back" % str(back).trim_suffix(".0"), look.label, 15 if ball else 13, look.quiet)
		var middle := room.get_center().x
		Look.icon(to, "trophy", Rect2(middle - 44, room.position.y + (180 if ball else 214), 88, 88), Color("ffcf4a"))
		look.say(to, Rect2(middle - 110, room.position.y + (268 if ball else 304), 220, 30), "THE BON SERIES" if ball else "THE BON BOWL", look.head, 27 if ball else 21, look.ink, HORIZONTAL_ALIGNMENT_CENTER))


static func _college_playoff(on: Canvas, all: Rect2) -> void:
	var look := on.look
	var world := on.world
	var top := world.ranked()
	on.paint(func(to: Canvas) -> void:
		var room := look.panel(to, Rect2(all.position, Vector2(858, all.size.y)), "The playoff if it started today", "Twelve schools, the top four rest")
		var line := Color(1, 1, 1, 0.4)
		var games: Array = [[7, 8, 0], [4, 11, 3], [6, 9, 1], [5, 10, 2]]
		for i in 4:
			var y := room.position.y + 12 + i * 122.0
			look.say(to, Rect2(room.position.x, y - 4, 200, 18), "Game at %s" % top[games[i][0]].city, look.label, 13, look.quiet)
			for k in 2:
				_slot(to, Rect2(room.position.x, y + 16 + k * 35, 214, 32), top[games[i][k]], str(games[i][k] + 1))
			to.draw_rect(Rect2(room.position.x + 216, y + 49, 18, 2), line)
			_slot(to, Rect2(room.position.x + 236, y + 16, 214, 32), top[games[i][2]], str(games[i][2] + 1))
			_slot(to, Rect2(room.position.x + 236, y + 51, 214, 32), null, "Winner")
		for i in 2:
			var y := room.position.y + 12 + i * 244.0
			for k: float in [49.0, 171.0]:
				to.draw_rect(Rect2(room.position.x + 452, y + k, 16, 2), line)
			to.draw_rect(Rect2(room.position.x + 466, y + 49, 2, 124), line)
			to.draw_rect(Rect2(room.position.x + 466, y + 110, 16, 2), line)
			for k in 2:
				_slot(to, Rect2(room.position.x + 484, y + 76 + k * 35, 150, 32), null, "Semifinal")
			look.say(to, Rect2(room.position.x + 484, y + 54, 170, 20), ["The Coupon Bowl", "The Leftover Bowl"][i], look.label, 13, look.quiet)
		Look.icon(to, "trophy", Rect2(room.position.x + 694, room.position.y + 176, 96, 96), Color("ffcf4a"))
		look.say(to, Rect2(room.position.x + 652, room.position.y + 274, 180, 24), "National title", look.strong, 18, look.ink, HORIZONTAL_ALIGNMENT_CENTER)
		look.say(to, Rect2(room.position.x + 652, room.position.y + 298, 180, 20), "Tampa, under the lights", look.label, 14, look.quiet, HORIZONTAL_ALIGNMENT_CENTER)
		# The other bowls.
		var right := look.panel(to, Rect2(all.position.x + 870, all.position.y, 362, all.size.y), "The other bowls")
		var bowls := Season.BOWLS
		var good := world.clubs.filter(func(club: Club) -> bool: return club.share() >= 0.45 and not club in top.slice(0, 12))
		good.sort_custom(func(a: Club, b: Club) -> bool: return world.power(a) > world.power(b))
		for i in mini(bowls.size(), good.size() / 2):
			var spot := Rect2(right.position + Vector2(0, i * 85), Vector2(right.size.x, 80))
			var a: Club = good[i * 2]
			var b: Club = good[i * 2 + 1]
			to.draw_rect(spot, look.deep if to.club in [a, b] else look.stripe)
			look.say(to, Rect2(spot.position + Vector2(10, 4), Vector2(spot.size.x - 20, 24)), bowls[i], look.strong, 15, look.ink)
			for k in 2:
				var one: Club = [a, b][k]
				Emblem.draw(to, one, Rect2(spot.position + Vector2(10 + k * 164, 32), Vector2(40, 40)))
				look.say(to, Rect2(spot.position + Vector2(56 + k * 164, 32), Vector2(112, 22)), one.city, look.label, 14, look.ink)
				look.say(to, Rect2(spot.position + Vector2(56 + k * 164, 52), Vector2(112, 20)), one.record(), look.label, 13, look.quiet))


static func money(on: Canvas) -> void:
	var look := on.look
	var world := on.world
	var club := on.club
	var all := _space(on)
	var ball := world.sport == Sport.BASEBALL
	var men := club.men.filter(func(man: Man) -> bool: return man.pay > 0)
	men.sort_custom(func(a: Man, b: Man) -> bool: return a.pay > b.pay)
	var used := club.payroll()
	var limit := maxf(club.budget, 1)
	var left := Rect2(all.position, Vector2(808, all.size.y))
	on.paint(func(to: Canvas) -> void: look.box_strip(to, left))
	var columns: Array = [["Player", 3.2, "man", func(man: Man) -> Man: return man], ["Plays", 0.9, "num", func(man: Man) -> String: return man.place], ["Overall", 1.1, "overall", func(man: Man) -> int: return man.overall, func(man: Man) -> int: return man.overall], ["This year", 1.3, "num", func(man: Man) -> String: return money_text(man, world.college), func(man: Man) -> float: return man.pay]]
	if world.college:
		columns.append_array([["Biggest sponsor", 2.2, "text", func(man: Man) -> String: return BRANDS[(man.number * 7 + man.weight) % BRANDS.size()]], ["Morale", 1.2, "num", func(man: Man) -> String: return _mood(man.mood)]])
	else:
		columns.append_array([["Years left", 1.1, "num", func(man: Man) -> int: return man.years, func(man: Man) -> int: return man.years], ["Still owed", 1.3, "num", func(man: Man) -> String: return "$%.1f M" % (man.pay * man.years), func(man: Man) -> float: return man.pay * man.years]])
	var table := DataTable.make(on, Rect2(left.position + Vector2(8, 8), left.size - Vector2(16, 16)), columns, men, _row(on))
	table.opened.connect(on.app.card)
	on.paint(func(to: Canvas) -> void:
		var right := Rect2(all.position.x + 820, all.position.y, 412, all.size.y)
		var room := look.panel(to, right, "Sponsor money" if world.college else ("Payroll" if ball else "Salary cap"))
		var middle := room.position + Vector2(room.size.x / 2, 104)
		var share := used / limit
		to.draw_arc(middle, 82, PI * 0.78, PI * 2.22, 72, Color(1, 1, 1, 0.13), 26, true)
		to.draw_arc(middle, 82, PI * 0.78, PI * 0.78 + PI * 1.44 * minf(share, 1.0), 72, look.mark if share <= 0.97 else Look.WARN, 26, true)
		var in_millions := 1.0 if not world.college else 0.001
		look.say(to, Rect2(middle - Vector2(70, 30), Vector2(140, 44)), "$%.*f M" % [1 if world.college else 0, used * in_millions], look.head, 33 if ball else 24, look.ink, HORIZONTAL_ALIGNMENT_CENTER)
		look.say(to, Rect2(middle + Vector2(-70, 12), Vector2(140, 22)), "of $%.*f M" % [1 if world.college else 0, limit * in_millions], look.label, 18 if ball else 14, look.quiet, HORIZONTAL_ALIGNMENT_CENTER)
		var room_left := limit - used
		look.say(to, Rect2(room.position + Vector2(0, 176), Vector2(room.size.x, 26)), "$%.1f M left" % (room_left * in_millions) if room_left >= 0 else "$%.1f M over" % (-room_left * in_millions), look.strong, 19 if ball else 16, Look.GOOD if room_left >= 0 else Look.BAD, HORIZONTAL_ALIGNMENT_CENTER)
		# Where the money goes.
		look.say(to, Rect2(room.position + Vector2(0, 212), Vector2(room.size.x, 26)), "Where it goes", look.head if ball else look.strong, 20 if ball else 16, look.mark)
		var parts: Dictionary = {"Starters": ["SP"], "Bullpen": ["RP"], "Infield": ["C", "1B", "2B", "3B", "SS"], "Outfield": ["LF", "CF", "RF", "DH"]} if ball else {"Quarterbacks": ["QB"], "Backs, receivers": ["HB", "FB", "WR", "TE"], "Offensive line": ["LT", "LG", "C", "RG", "RT"], "Front seven": ["LE", "DT", "RE", "LOLB", "MLB", "ROLB"], "Secondary": ["CB", "FS", "SS"]}
		var sums := {}
		var most := 0.1
		for part: String in parts:
			sums[part] = club.men.reduce(func(sum: float, man: Man) -> float: return sum + (man.pay if man.place in parts[part] else 0.0), 0.0)
			most = maxf(most, sums[part])
		var i := 0
		var tall := (room.size.y - 244) / parts.size()
		for part: String in parts:
			var y := room.position.y + 240 + i * tall
			look.say(to, Rect2(room.position.x, y, 130, tall), part, look.label, 17 if ball else 14, look.ink)
			Look.bar(to, Rect2(room.position.x + 132, y + tall / 2 - 6, room.size.x - 214, 12), sums[part] / most, look.mark)
			look.say(to, Rect2(room.end.x - 78, y, 78, tall), "$%.1f M" % (sums[part] * in_millions), look.label, 18 if ball else 14, look.ink, HORIZONTAL_ALIGNMENT_RIGHT)
			i += 1)


# Choosing

static func teams(on: Canvas) -> void:
	var world := on.world
	var all := _space(on)
	var across := 10 if world.clubs.size() > 40 else 8
	var down := ceili(world.clubs.size() / float(across))
	var cell := Vector2(all.size.x / across, all.size.y / down)
	for i in world.clubs.size():
		var club := world.clubs[i]
		var place := Rect2(all.position + Vector2(i % across, i / across) * cell, cell - Vector2(6, 6))
		var one := Press.make(on, place, club.full(), func() -> void: on.app.dive(func(next: Canvas) -> void: Office.club_page(next, club), club.city), "bare")
		on.paint(func(to: Canvas) -> void:
			to.draw_rect(place, on.look.box if club != on.club else on.look.deep)
			var side := minf(place.size.y - 34, 84)
			Emblem.draw(to, club, Rect2(place.position + Vector2((place.size.x - side) / 2, 5), Vector2(side, side)))
			on.look.say(to, Rect2(place.position + Vector2(4, place.size.y - 27), Vector2(place.size.x - 8, 22)), club.city if world.college else club.name, on.look.strong, 14, on.look.ink, HORIZONTAL_ALIGNMENT_CENTER))
		one.tooltip_text = club.full()
