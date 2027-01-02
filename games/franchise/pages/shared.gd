class_name Shared
extends RefCounted
## Pages that all games have, each drawn in its own look.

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
		notes.append([world.news[0][1], world.date_text(world.news[0][0]), "calendar", func(app: Control) -> void: app.visit("Newspaper")])
	var hurt := club.men.filter(func(man: Man) -> bool: return man.hurt != "")
	hurt.sort_custom(func(a: Man, b: Man) -> bool: return a.overall > b.overall)
	if not hurt.is_empty():
		var man: Man = hurt[0]
		notes.append(["%s is hurt" % man.full(), "%s, out about %d week%s. Look at who's next in line." % [man.hurt, man.weeks_out, "" if man.weeks_out == 1 else "s"], "hurt", func(app: Control) -> void: app.visit({Sport.BASEBALL: "Lineup", Sport.FOOTBALL: "Depth chart"}.get(world.sport, "Rotation"))])
	if world.college:
		if world.trail:
			var trail := world.trail
			var close := trail.board()
			var soon := close.filter(func(one: BseRace) -> bool: return one.next_week)
			if not soon.is_empty():
				notes.append(["%s decides next week" % trail.host.name_of(soon[0]), "%s. One more push could settle it." % trail.outlook(soon[0]), "star", func(app: Control) -> void: app.visit("My board")])
			notes.append(["%d recruits on your board" % close.size(), "%d said yes. %s" % [trail.class_of(club.id).size(), "%d scouting points left before the season." % trail.looks_left() if trail.before_season() else "You have %d points left this week." % trail.points_left()] if not trail.by_staff() else "%d said yes. Your staff does the work." % trail.class_of(club.id).size(), "recruit", func(app: Control) -> void: app.visit("My board")])
		_coach_note(notes, world, club)
		notes.append(["The new Top 25 is out", "You are %s." % ("number %d" % club.rank if club.rank else "not in it yet"), "star", func(app: Control) -> void: app.visit("Top 25")])
	else:
		_coach_note(notes, world, club)
		if Farm.on(world):
			var back := club.men.filter(func(man: Man) -> bool: return man.listed > 0 and man.weeks_out <= 0)
			var ready := Farm.squad(club, 1).filter(func(man: Man) -> bool: return man.overall >= 74)
			if not back.is_empty():
				notes.append(["%s is healthy again" % (back[0] as Man).full(), "Make room for him on your roster.", "hurt", func(app: Control) -> void: app.visit("40-man list")])
			elif not ready.is_empty() and ready[0].overall >= 74:
				ready.sort_custom(func(a: Man, b: Man) -> bool: return a.overall > b.overall)
				notes.append(["%s looks ready" % (ready[0] as Man).full(), "%d overall in Triple-A. Is there a place for him?" % (ready[0] as Man).overall, "farm", func(app: Control) -> void: app.visit("Farm clubs")])
			if not world.waivers.is_empty():
				notes.append(["%d player%s on waivers" % [world.waivers.size(), "" if world.waivers.size() == 1 else "s"], "%s is one of them." % (world.waivers[0][0] as Man).full(), "moves", func(app: Control) -> void: app.visit("Waivers")])
			var due := club.men.filter(func(man: Man) -> bool: return PayRules.standing(world, man) == "Arbitration next")
			if not due.is_empty():
				due.sort_custom(func(a: Man, b: Man) -> bool: return a.overall > b.overall)
				notes.append(["%d player%s in arbitration %s" % [due.size(), "" if due.size() == 1 else "s", "after the season" if PayRules.playing(world) else "now"], "%s will cost the most." % (due[0] as Man).full(), "money", func(app: Control) -> void: app.visit("Contracts")])
		var ending := club.men.filter(func(man: Man) -> bool: return man.years == 1 and (not Farm.on(world) or PayRules.standing(world, man) == "Free agent next"))
		ending.sort_custom(func(a: Man, b: Man) -> bool: return a.overall > b.overall)
		notes.append(["%d contract%s this year" % [ending.size(), " ends" if ending.size() == 1 else "s end"], "%s is the biggest name." % (ending[0] as Man).full() if not ending.is_empty() else "Nobody has to be signed again.", "money", func(app: Control) -> void: app.visit("Contracts" if Farm.on(world) else "Budget" if world.sport == Sport.BASEBALL else "Salary cap")])
		if not world.free_agents.is_empty():
			notes.append(["Best man without a team", "%s, %s, %d overall." % [world.free_agents[0].full(), Sport.long_name(world.sport, world.free_agents[0].place).to_lower(), world.free_agents[0].overall], "recruit", func(app: Control) -> void: app.visit("Free agents")])
		if Farm.on(world):
			var days := world.draft_day - world.today
			var mine := world.picked.filter(func(row: Array) -> bool: return row[1] == club.id).size()
			if world.phase == "season" and world.drafted != world.year and days >= 0 and days <= 28:
				notes.push_front(["The draft is %s" % ("today" if days == 0 else "tomorrow" if days == 1 else "in %d days" % days), "You pick %s. Put your favorites on your board." % World.ordinal(world.slots.find(club) + 1), "star", func(app: Control) -> void: app.visit("Draft board")])
			elif world.phase == "season" and world.drafted == world.year and days >= -14 and mine > 0:
				notes.push_front(["Your %d draft picks are at work" % mine, "See where they play.", "farm", func(app: Control) -> void: app.visit("The draft")])
		notes.append(["Your scouts filed new reports", "%d players are fully scouted for the draft." % world.prospects.filter(func(man: Man) -> bool: return man.scouted >= 80).size(), "check", func(app: Control) -> void: app.visit("Draft board" if world.sport == Sport.BASEBALL else "Scouting")])
	var sad := club.men.duplicate()
	sad.sort_custom(func(a: Man, b: Man) -> bool: return a.mood < b.mood)
	notes.append(["%s isn't happy" % (sad[0] as Man).full(), "Morale %d. A talk or more playing time could help." % (sad[0] as Man).mood, "bust", func(app: Control) -> void: app.card(sad[0])])
	return notes.slice(0, 5)


static func _coach_note(notes: Array, world: World, club: Club) -> void:
	var free := Coaches.tree(world).points(club.staff[0])
	if free >= 4 and not world.coach_decides:
		notes.append(["%d coach points to spend" % free, "Teach your %s something new." % Coaches.title(world, 0).to_lower(), "star", func(app: Control) -> void: app.visit("Coaches")])


## The parts of the screen a page can use, by look.
static func _space(on: Canvas) -> Rect2:
	return Rect2(24, 112, 1232, 492) if on.world.sport == Sport.BASEBALL else Rect2(24, 104, 1232, 572)


static func _row(on: Canvas) -> float:
	return 40.0 if on.world.sport == Sport.BASEBALL else 42.0


## Letters instead of numbers for people who haven't played for a team yet.
static func hidden(world: World, man: Man) -> bool:
	return man in world.prospects or man in world.recruits or man in world.abroad


## What is known about a recruit, as tiles in two columns: a letter for what has been scouted, a question mark for the rest.
static func report(to: Canvas, room: Rect2, man: Man) -> void:
	var look := to.look
	var ball := look.sport == Sport.BASEBALL
	var rows := man.report()
	var lines := ceili(rows.size() / 2.0)
	var wide := (room.size.x - 8) / 2
	var tall := minf((room.size.y + 6) / lines, 84)
	for i in rows.size():
		var tile := Rect2(room.position + Vector2((i / lines) * (wide + 8), (i % lines) * tall), Vector2(wide, tall - 6))
		var value: float = rows[i][1]
		var known := value >= 0.0
		to.draw_rect(tile, Color(0, 0, 0, 0.30 if known else 0.16) if not look.light else look.stripe)
		to.draw_rect(tile.grow(-0.5), look.veil(0.22 if known else 0.10), false, 1.0)
		var color := look.quiet if not known else (Look.GOOD if value >= 80 else (Look.BAD if value < 56 else look.ink))
		if tall >= 54:
			look.say(to, Rect2(tile.position + Vector2(8, 3), Vector2(wide - 16, 20)), rows[i][0], look.label, 17 if ball else 14, look.quiet, HORIZONTAL_ALIGNMENT_CENTER)
			look.say(to, Rect2(tile.position + Vector2(8, 20), Vector2(wide - 16, tile.size.y - 22)), Man.seen_grade(value), look.head, 28 if ball else 24, color, HORIZONTAL_ALIGNMENT_CENTER)
		else:
			look.say(to, tile.grow_individual(-8, 0, -46, 0), rows[i][0], look.label, 17 if ball else 14, look.ink if known else look.quiet)
			look.say(to, tile.grow_individual(0, 0, -10, 0), Man.seen_grade(value), look.head, 24 if ball else 20, color, HORIZONTAL_ALIGNMENT_RIGHT)


## The strongest thing anybody has found out about him, in words.
static func best_at(man: Man) -> String:
	var rows := man.report()
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	return "%s %s" % [rows[0][0], Man.grade(rows[0][1])] if rows[0][1] >= 0.0 else "?"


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
		look.plate(to, Rect2(0, 0, wide, 132), look.deep if man.club or ball else look.box_top)
		if man.club:
			to.draw_set_transform(Vector2.ZERO)
			Emblem.draw(to, Farm.team(world, man.club, man.farm) if man.farm > 0 else man.club, Rect2(wide - 66, 12, 52, 52))
		look.say(to, Rect2(140, 14 - look.lift, wide - 212, 22), man.first, look.label, 20 if ball else 16, Color(1, 1, 1, 0.85))
		look.say(to, Rect2(140, 34, wide - 212, 36), man.last.to_upper() if ball else man.last, look.head, 32 if ball else 24, Color.WHITE)
		var sort := man.job_text(world.sport) if ball else Sport.long_name(world.sport, man.place)
		look.say(to, Rect2(140, 72, wide - 150, 22), ("#%d  " % man.number if man.club and man.number > 0 else "") + (sort if man.farm == 0 or man.club == null else "%s, %s" % [man.places_text(), Farm.team(world, man.club, man.farm).full()]), look.label, 18 if ball else 14, Color.WHITE)
		look.say(to, Rect2(140, 94, wide - 150, 22), "%s   %d lb   %s" % [man.tall(), man.weight, Man.LONG_CLASSES[man.year] if world.college and man.club else "Age %d" % man.age], look.label, 18 if ball else 14, Color(1, 1, 1, 0.85))
		if world.college and secret:
			look.star_row(to, Vector2(16, 166), man.stars if man.stars else 3, 20)
			look.say(to, Rect2(150, 140, wide - 160, 22), "Development", look.label, 17 if ball else 14, look.quiet)
			look.say(to, Rect2(150, 161, wide - 160, 26), man.tier_hint(), look.strong, 19 if ball else 16, {"gem": Color("6fe08c") if not look.light else Look.GOOD, "bust": Look.BAD}.get(man.badge, look.ink))
			look.say(to, Rect2(16, 196, wide - 32, 24), "Scouting report, %d%% scouted" % man.scouted, look.label, 17 if ball else 14, look.quiet)
			report(to, Rect2(12, 224, wide - 24, high - 224 - 8), man)
			return
		if ball:
			if world.college:
				look.say(to, Rect2(16, 136, wide - 32, 22), "Development: %s" % man.tier_text(), look.label, 17, look.ink, HORIZONTAL_ALIGNMENT_RIGHT)
			look.wheel(to, Vector2(wide / 2, 132 + (high - 180) / 2 + (12 if world.college else 2)), minf(62, (high - 180) / 2 - 58), man, secret)
		else:
			var y := 144.0
			if not secret:
				look.overall(to, Rect2(16, y, 58, 40), man.overall, 26)
				look.say(to, Rect2(88, y, 160, 20), "Overall", look.label, 14, look.quiet)
				look.say(to, Rect2(88, y + 19, 240, 22), "Development: %s" % man.tier_text() if world.college else "Potential %s" % man.potential, look.strong, 16, look.ink)
			else:
				look.star_row(to, Vector2(16, y + 20), man.stars if man.stars else 3, 20)
				look.say(to, Rect2(150, y, wide - 160, 40), "Potential %s" % man.potential, look.strong, 17, look.ink)
			var values := man.ratings
			if world.sport == Sport.BASKETBALL:
				# Twenty-one are too many here, so the seven groups.
				values = {}
				for group: Array in Hoops.groups(man):
					values[group[0]] = group[1]
				if not secret:
					look.say(to, Rect2(196, y, wide - 212, 40), Hoops.style(man), look.strong, 15, look.mark, HORIZONTAL_ALIGNMENT_RIGHT)
			var names := values.keys()
			if world.sport == Sport.FOOTBALL:
				# Only what counts most, the rest is on his card.
				names = Gridder.main(man.place, 9).filter(func(name: String) -> bool: return values.has(name))
			var step := minf((high - y - 104) / names.size(), 34.0)
			for i in names.size():
				var at := y + 54 + i * step
				var value: int = values[names[i]]
				look.say(to, Rect2(16, at, 150, step), names[i], look.label, 14, look.quiet)
				Look.bar(to, Rect2(168, at + step / 2 - 4, wide - 168 - 58, 8), value / 99.0, look.mark)
				look.say(to, Rect2(wide - 52, at, 36, step), Man.grade(value) if secret else str(value), look.strong, 16, Look.GOOD if value >= 85 else (Look.BAD if value < 58 else look.ink), HORIZONTAL_ALIGNMENT_RIGHT))
	Person.face(on, man, Rect2(8, 6, 122, 126), man.club if man.club else null)
	if not (world.college and secret):
		Press.make(on, Rect2(12, high - 46, wide - 24, 36), "Player card", func() -> void: on.app.card(man), "plain")


static func roster(on: Canvas) -> void:
	var world := on.world
	var club := on.club
	var all := _space(on)
	var ball := world.sport == Sport.BASEBALL
	var parts: Array = [["Hitters", ["C", "1B", "2B", "3B", "SS", "LF", "CF", "RF", "DH"]], ["Pitchers", ["SP", "RP"]]] if ball else [["Quarterbacks, backs", ["QB", "HB", "FB"]], ["Receivers", ["WR", "TE"]], ["Line", ["LT", "LG", "C", "RG", "RT"]], ["Front seven", ["LE", "DT", "RE", "LOLB", "MLB", "ROLB"]], ["Secondary", ["CB", "FS", "SS"]], ["Kickers", ["K", "P"]]]
	if world.sport == Sport.BASKETBALL:
		parts = [["Everyone", Hoops.PLACES], ["Guards", ["PG", "SG"]], ["Forwards", ["SF", "PF"]], ["Centers", ["C"]]]
	var side := on.sheet(Rect2(all.end.x - 370, all.position.y, 370, all.size.y - 46))
	var left := Rect2(all.position, Vector2(all.size.x - 382, all.size.y))
	on.paint(func(to: Canvas) -> void: on.look.box_strip(to, left))
	var men := func(part: Array) -> Array:
		var found: Array = club.men.filter(func(man: Man) -> bool: return man.place in part[1])
		found.sort_custom(func(a: Man, b: Man) -> bool: return a.overall > b.overall)
		return found
	var columns := func(part: Array) -> Array:
		var made: Array = [["Player", 3.5, "man", func(man: Man) -> Man: return man, func(man: Man) -> String: return man.last], ["Plays", 0.9, "num", func(man: Man) -> String: return man.place], ["Overall", 1.1, "overall", func(man: Man) -> int: return man.overall, func(man: Man) -> int: return man.overall]]
		if ball and part[0] == "Hitters":
			made.insert(2, ["Also", 1.1, "num", func(man: Man) -> String: return man.also if man.also != "" else "-", func(man: Man) -> String: return man.also])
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
	Press.make(on, Rect2(all.end.x - (136 if farms else 260), y, 136 if farms else 260, 40), "Tidy (%d/%d)" % [FarmRules.active(club) if farms else club.men.size(), Season.limit(world)], func() -> void:
		Season.tidy(world, club)
		on.app.again()
		on.app.say("Your assistant kept the best at every position."), "plain")
	table.pick(0)


static func player(on: Canvas, man: Man) -> void:
	if on.world.sport == Sport.BASKETBALL:
		Basketball.player(on, man)
		return
	var look := on.look
	var world := on.world
	var ball := world.sport == Sport.BASEBALL
	var secret := hidden(world, man)
	var all := _space(on)
	var club := man.club
	var row := _facts(world, man)
	var pose := ("star_%d" % (1 if man.place in ["SP", "RP"] else (2 if man.place in ["SS", "2B", "3B", "CF"] else (0 if man.overall % 2 == 0 else 3)))) if ball else "face"
	# Which of the two rating pages is open.
	var view := [0]
	if ball:
		# The Show's card: him on the left, the wheel in the middle, the numbers on the right.
		on.paint(func(to: Canvas) -> void:
			look.portrait(to, Rect2(24, 112, 330, 492), club))
		Person.face(on, man, Rect2(24, 168, 330, 363), club)
		on.paint(func(to: Canvas) -> void:
			look.panel(to, Rect2(366, 112, 462, 492), "Scouting report" if world.college and secret else "Ratings", "Development: %s" % (man.tier_hint() if secret else man.tier_text()) if world.college else "Potential %s" % man.potential)
			if world.college and secret:
				look.star_row(to, Vector2(382, 176), man.stars if man.stars else 3, 24)
				look.say(to, Rect2(540, 162, 274, 28), "%d%% scouted" % man.scouted, look.label, 18, look.quiet, HORIZONTAL_ALIGNMENT_RIGHT)
				report(to, Rect2(380, 206, 434, 384), man)
			else:
				if view[0] == 0:
					look.wheel(to, Vector2(597, 384), 84, man, secret)
				else:
					_ratings(to, Rect2(378, 192, 438, 404), man, secret))
		if not (world.college and secret):
			var picks: Array = ["Overview", "All ratings"]
			if club and not man.raw.is_empty():
				picks.append("Advanced")
			var made: Array = []
			made.assign(on.tabs(Rect2(378, 150, 438, 32), picks, view[0], func(i: int) -> void:
				if i == 2:
					# The advanced numbers take the whole right side. Closing them leaves the card as it was.
					Numbers.card(on, man, func(back: int) -> void: (made[back] as Press).pressed.emit())
					return
				view[0] = i
				on.queue_redraw()))
		var plate := on.sheet(Rect2(24, 498, 330, 106))
		# A pitcher of the pros never bats.
		if PitchStyle.pitches(man):
			Press.make(plate, Rect2(186, 66, 132, 32), "Delivery", func() -> void: on.app.dive(func(next: Canvas) -> void: PitchPage.show(next, man), "Delivery"))
		else:
			Press.make(plate, Rect2(186, 66, 132, 32), "Batting stance", func() -> void: on.app.dive(func(next: Canvas) -> void: StancePage.show(next, man), "Batting stance"))
		Press.make(plate, Rect2(112, 66, 68, 32), "Glove", func() -> void: on.app.dive(func(next: Canvas) -> void: GlovePage.show(next, man), "Glove"))
		plate.paint(func(to: Canvas) -> void:
			look.name_plate(to, Rect2(0, 0, 330, 106))
			look.say(to, Rect2(16, 8 - look.lift, 300, 22), man.first, look.label, 21, look.quiet)
			look.say(to, Rect2(16, 28, 300, 42), man.last.to_upper(), look.head, 40, look.ink)
			look.say(to, Rect2(16, 74, 300, 22), ("#%d  " % man.number if club and man.number > 0 else "") + man.job_text(world.sport), look.label, 19, look.ink))
	else:
		on.paint(func(to: Canvas) -> void:
			to.draw_rect(Rect2(24, all.position.y, 1232, 196), look.box)
			to.draw_colored_polygon(PackedVector2Array([Vector2(24, all.position.y), Vector2(420, all.position.y), Vector2(340, all.position.y + 196), Vector2(24, all.position.y + 196)]), look.deep)
			if club:
				Emblem.draw(to, club, Rect2(222, all.position.y + 28, 130, 130))
			look.say(to, Rect2(436, all.position.y + 18 - look.lift, 500, 28), man.first, look.strong, 22, look.quiet)
			look.say(to, Rect2(436, all.position.y + 44, 520, 56), man.last.to_upper(), look.head_tilted, 46, look.ink)
			look.say(to, Rect2(436, all.position.y + 106, 520, 24), "%s%s%s" % [Sport.long_name(world.sport, man.place), "   #%d" % man.number if club else "", "   " + club.full() if club else ""], look.strong, 17, look.mark)
			look.say(to, Rect2(436, all.position.y + 138, 520, 24), "%s    %d lb    %s    %s" % [man.tall(), man.weight, Man.LONG_CLASSES[man.year] if world.college and club else "Age %d" % man.age, man.from()], look.label, 16, look.ink)
			if not secret:
				look.overall(to, Rect2(1010, all.position.y + 34, 116, 90), man.overall, 58)
				look.say(to, Rect2(1010, all.position.y + 134, 116, 22), "Overall", look.label, 16, look.quiet, HORIZONTAL_ALIGNMENT_CENTER)
			else:
				look.star_row(to, Vector2(1000, all.position.y + (62 if world.college else 78)), man.stars if man.stars else 3, 24)
			if world.college:
				var at := Rect2(960, all.position.y + 110, 220, 30) if secret else Rect2(1136, all.position.y + 64, 116, 34)
				look.say(to, at, man.tier_hint() if secret else man.tier_text(), look.head, 24, look.ink, HORIZONTAL_ALIGNMENT_CENTER)
				look.say(to, Rect2(at.position + Vector2(0, 30 if secret else 70), Vector2(at.size.x, 22)), "Development", look.label, 16, look.quiet, HORIZONTAL_ALIGNMENT_CENTER)
				return
			look.say(to, Rect2(1144, all.position.y + 34, 100, 90), man.potential, look.head, 48, look.ink, HORIZONTAL_ALIGNMENT_CENTER)
			look.say(to, Rect2(1144, all.position.y + 134, 100, 22), "Potential", look.label, 16, look.quiet, HORIZONTAL_ALIGNMENT_CENTER))
		Person.face(on, man, Rect2(28, all.position.y + 4, 176, 192), club)
		on.paint(func(to: Canvas) -> void:
			var room := look.panel(to, Rect2(24, all.position.y + 208, 700, all.size.y - 208), "Scouting report" if world.college and secret else "Ratings", "%d%% scouted" % man.scouted if world.college and secret else "")
			if world.college and secret:
				report(to, room, man)
				return
			_skills(to, room, man, secret))
	# The right-hand side: the season and the man.
	var right := Rect2(840, 112, 416, 492) if ball else Rect2(736, all.position.y + 208, 520, all.size.y - 208)
	var whole := right
	on.paint(func(to: Canvas) -> void:
		right = whole
		var y := right.position.y
		if man.farm > 0 and man.club and not man.low.is_empty():
			var levels := man.low.keys()
			levels.sort()
			var low := look.panel(to, Rect2(right.position, Vector2(right.size.x, 42 + levels.size() * 26.0)), "This season")
			for i in levels.size():
				look.say(to, Rect2(low.position + Vector2(0, i * 26 - 4), Vector2(90, 26)), Farm.LEVELS[levels[i]], look.label, 17, look.quiet)
				look.say(to, Rect2(low.position + Vector2(0, i * 26 - 4), Vector2(low.size.x, 26)), "%d games   %s" % [int(man.low[levels[i]].get("g", 0)), Farm.line(man.low[levels[i]], man.place)], look.strong, 16, look.ink, HORIZONTAL_ALIGNMENT_RIGHT)
			y += 54 + levels.size() * 26.0
		elif not man.stats.is_empty():
			var room := look.panel(to, Rect2(right.position, Vector2(right.size.x, 124)), "This season")
			var stats := Sport.stat_columns(world.sport, man.place).slice(0, 6 if world.sport == Sport.FOOTBALL else 5)
			for i in stats.size():
				var spot := Rect2(room.position + Vector2(room.size.x / stats.size() * i, 0), Vector2(room.size.x / stats.size(), 38))
				look.say(to, spot, show(man, stats[i][0]), look.head, 29 if ball else 23, look.ink, HORIZONTAL_ALIGNMENT_CENTER)
				look.say(to, Rect2(spot.position + Vector2(0, 38), Vector2(spot.size.x, 20)), stats[i][1], look.label, 16 if ball else 13, look.quiet, HORIZONTAL_ALIGNMENT_CENTER)
			y += 136
		# His seasons before this one.
		var gone := man.past.slice(0, 3)
		for year: Array in man.low_past:
			if gone.size() < 4:
				gone.append([year[0], "", "", "%s: %s" % [Farm.LEVELS[year[1]], year[2]]])
		if not gone.is_empty():
			var tall_past := 42 + gone.size() * 26.0
			var before := look.panel(to, Rect2(right.position.x, right.end.y - tall_past, right.size.x, tall_past), "Years before")
			for i in gone.size():
				var at := before.position + Vector2(0, i * 26 - 4)
				var there := world.by_id(gone[i][1])
				look.say(to, Rect2(at, Vector2(50, 26)), str(gone[i][0]), look.label, 17 if ball else 14, look.quiet)
				if there:
					Emblem.draw(to, there, Rect2(at + Vector2(52, 1), Vector2(24, 24)))
				look.say(to, Rect2(at + Vector2(84 if there else 52, 0), Vector2(before.size.x - (120 if there else 52), 26)), gone[i][3], look.strong, 15 if ball else 13, look.ink)
				if there:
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


## Every rating of a football player, in two columns of groups.
static func _skills(to: Canvas, room: Rect2, man: Man, secret: bool) -> void:
	var look := to.look
	var groups: Dictionary = Sport.groups(Sport.FOOTBALL, man.place)
	var all := 0
	for names: Array in groups.values():
		all += names.size() + 1
	var columns: Array = [[], []]
	var put := 0
	for part: String in groups:
		columns[0 if put + (groups[part].size() + 1) / 2 <= all / 2 else 1].append(part)
		put += groups[part].size() + 1
	var lines := 1
	for column: Array in columns:
		lines = maxi(lines, column.reduce(func(sum: int, part: String) -> int: return sum + groups[part].size() + 1, 0))
	var tall := minf(room.size.y / lines, 32)
	var wide := (room.size.x - 28) / 2
	for side in 2:
		var at := room.position + Vector2(side * (wide + 28), 0)
		for part: String in columns[side]:
			look.say(to, Rect2(at, Vector2(wide, tall)), part, look.strong, 15, look.mark)
			to.draw_rect(Rect2(at + Vector2(0, tall - 2), Vector2(wide, 1)), look.veil(0.16))
			at.y += tall
			for name: String in groups[part]:
				var value: int = man.ratings.get(name, 50)
				look.say(to, Rect2(at, Vector2(168, tall)), name, look.label, 15, look.ink)
				Look.bar(to, Rect2(at + Vector2(176, tall / 2 - 4), Vector2(wide - 224, 8)), value / 99.0, look.mark)
				look.say(to, Rect2(at, Vector2(wide, tall)), Man.grade(value) if secret else str(value), look.head, 18, Look.GOOD if value >= 85 else (Look.BAD if value < 58 else look.ink), HORIZONTAL_ALIGNMENT_RIGHT)
				at.y += tall


## Every rating of a baseball player, in two columns of groups.
static func _ratings(to: Canvas, room: Rect2, man: Man, secret: bool) -> void:
	var look := to.look
	var groups := Sport.groups(Sport.BASEBALL, man.place)
	var right: Array = ["Running", "Bunting", "Body"] if not Ballplayer.pitches(man.place) else ["Stuff", "Body"]
	if man.place == "C":
		right = ["Fielding", "Running"]
	elif not Ballplayer.pitches(man.place):
		right.push_front("Fielding")
	var wide := (room.size.x - 14) / 2.0
	var y := [room.position.y, room.position.y]
	for group: String in groups:
		var side := int(group in right)
		var x := room.position.x + side * (wide + 14)
		to.draw_rect(Rect2(x, y[side], wide, 24), Color(look.mark, 0.18))
		look.say(to, Rect2(x + 8, y[side], wide - 16, 24), group.to_upper(), look.label, 17, look.ink)
		y[side] += 26.0
		for name: String in groups[group]:
			var value: int = man.ratings.get(name, 50)
			look.say(to, Rect2(x + 8, y[side], wide - 50, 20), name, look.label, 17, look.ink)
			look.say(to, Rect2(x, y[side], wide - 8, 24), Man.grade(value) if secret else str(value), look.head, 21, Look.GOOD if value >= 85 else (Look.BAD if value < 58 else look.ink), HORIZONTAL_ALIGNMENT_RIGHT)
			Look.bar(to, Rect2(x + 8, y[side] + 20, wide - 52, 4), value / 99.0, look.mark)
			y[side] += 28.0
		y[side] += 6.0


static func _facts(world: World, man: Man) -> Array:
	var facts: Array = []
	if world.sport == Sport.BASEBALL:
		facts.append_array([["Size", "%s, %d lb" % [man.tall(), man.weight]], ["Bats / throws", "%s / %s" % [man.bats, man.hand]], ["Delivery", PitchStyle.brief(man.delivery)] if PitchStyle.good(man.delivery) else ["Batting stance", BatStance.brief(man.stance)], ["Glove", GloveStyle.words(man.glove).get_slice(",", 0)]])
	if world.sport == Sport.FOOTBALL:
		facts.append(["Plays like", Gridder.style(man)])
		if not hidden(world, man) and not man.place in ["K", "P"]:
			facts.append(["His head", BseRecall.MANNERS[GridMinds.manner_of(man, world.college)]])
	facts.append(["Hometown", man.from()])
	if man.club and world.college:
		facts.append_array([["Class", man.class_text()], ["Sponsor money", money_text(man, true)], ["Morale", _mood(man.mood)]])
	elif man.club and Farm.on(world):
		if man.farm > 0:
			facts.append(["Plays for", "%s, %s" % [Farm.team(world, man.club, man.farm).full(), Farm.LEVELS[man.farm]]])
		if man.farm == 0 or man.forty:
			facts.append(["Contract", "%s, %s" % [money_text(man, false), PayRules.standing(world, man).to_lower()]])
			facts.append(["Free agent", "After %d" % PayRules.free_year(world, man)])
		facts.append(["40-man list", ("Yes, %s" % ("no options left" if FarmRules.stuck(man) != "" or FarmRules.options_left(man) == 0 else "%d option year%s left" % [FarmRules.options_left(man), "" if FarmRules.options_left(man) == 1 else "s"])) if man.forty or man.farm == 0 else ("No, others can take him" if FarmRules.exposed(man) else "No")])
		if man.service > 0:
			facts.append(["Big league time", FarmRules.service_text(man)])
		facts.append(["Morale", _mood(man.mood)])
	elif man.club:
		facts.append_array([["Contract", "%s, %d year%s" % [money_text(man, false), man.years, "" if man.years == 1 else "s"]], ["Morale", _mood(man.mood)]])
	elif man in world.free_agents:
		facts.append_array([["Asks for", money_text(man, false)], ["What he wants", man.note]])
	elif man in world.abroad:
		facts.append_array([["Bonus", "$%.2f M" % man.pay], ["Scouts say", man.note], ["Scouted", "%d%%" % man.scouted]])
	elif man in world.prospects:
		facts.append_array([["School", man.school if man.school != "" else "None"], ["Scouts say", man.note], ["Scouted", "%d%%" % man.scouted], ["Class", "High school senior" if man.school.ends_with(" High") else Man.LONG_CLASSES[man.year]]])
	else:
		facts.append_array([["Cares about", man.note], ["Scouted", "%d%%" % man.scouted], ["National rank", "%d" % man.rank]])
	var prizes: Array = []
	for year: Array in man.past:
		if year.size() > 4:
			for title: String in year[4]:
				prizes.append("%s %d" % [title, year[0]])
	if not prizes.is_empty():
		facts.append(["Awards", prizes[0] + (", %d more" % (prizes.size() - 1) if prizes.size() > 1 else "")])
	if man.club:
		facts.append(["Health", "Healthy" if man.hurt == "" else "%s, %d weeks" % [man.hurt, man.weeks_out]])
	return facts


static func _mood(value: int) -> String:
	return "Very happy" if value > 85 else ("Happy" if value > 66 else ("Fine" if value > 48 else "Unhappy"))


static func standings(on: Canvas) -> void:
	if on.world.sport == Sport.BASKETBALL:
		Basketball.standings(on)
		return
	var look := on.look
	var world := on.world
	var all := _space(on)
	var ball := world.sport == Sport.BASEBALL
	if world.college:
		var left := Rect2(all.position + Vector2(248, 0), Vector2(560, all.size.y))
		on.paint(func(to: Canvas) -> void: look.box_strip(to, left))
		var table := DataTable.make(on, Rect2(left.position + Vector2(8, 8), left.size - Vector2(16, 16)), [
			["School", 3.3, "club", func(club: Club) -> Club: return club], ["Rank", 0.8, "num", func(club: Club) -> String: return "#%d" % club.rank if club.rank else "-"], ["Conference", 1.4, "bold", func(club: Club) -> String: return "%d-%d" % [club.group_won, club.group_lost]], ["All games", 1.2, "num", func(club: Club) -> String: return club.record(), func(club: Club) -> float: return club.share()], ["Points" if not ball else "Runs", 1, "plus", func(club: Club) -> int: return club.scored - club.allowed, func(club: Club) -> int: return club.scored - club.allowed]], world.table(on.club.group), 38)
		table.lit = func(club: Club) -> bool: return club == on.club
		table.opened.connect(func(club: Club) -> void: on.app.dive(func(next: Canvas) -> void: Office.club_page(next, club), club.city))
		var group := [on.club.group]
		conferences(on, Rect2(all.position, Vector2(236, all.size.y)), world.groups, world.series, world.series_names, group[0], func(i: int) -> void:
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
			look.say(to, Rect2(room.position + Vector2(0, 258), Vector2(room.size.x, 24)), "leads at %s" % ("%d-%d" % [top.group_won, top.group_lost] if top.group_won + top.group_lost > 0 else top.record()), look.label, 19 if ball else 15, look.quiet, HORIZONTAL_ALIGNMENT_CENTER)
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


## The conferences to choose from, with a tab for each series when there are two.
static func conferences(on: Canvas, place: Rect2, groups: Array, series: Array, names: Array, at: int, chosen: Callable) -> void:
	on.paint(func(to: Canvas) -> void: on.look.box_strip(to, place))
	var two := names.size() > 1 and 1 in series
	var numbers := func(part: int) -> Array: return range(groups.size()).filter(func(i: int) -> bool: return not two or series[i] == part)
	var part: int = series[at] if two else 0
	var below := place.grow(-6).grow_individual(0, -38 if two else 0, 0, 0)
	var table := DataTable.make(on, below, [["Conference", 1, "strong", func(i: int) -> String: return (groups[i] as String).trim_prefix("The ")]], numbers.call(part), 32)
	table.at = maxi((numbers.call(part) as Array).find(at), 0)
	table.chosen.connect(func(i: int) -> void: chosen.call(i))
	if two:
		on.tabs(Rect2(place.position + Vector2(6, 6), Vector2(place.size.x - 12, 32)), ["BonsterBowl", "Champion"], part, func(i: int) -> void:
			table.fill(numbers.call(i))
			table.pick(0))


static func leaders(on: Canvas) -> void:
	var look := on.look
	var world := on.world
	var all := _space(on)
	var ball := world.sport == Sport.BASEBALL
	var hitters: Array = ["C", "1B", "2B", "3B", "SS", "LF", "CF", "RF", "DH"]
	var kinds: Array = [["Average", "AVG", hitters], ["Homers", "HR", hitters], ["OPS", "OPS", hitters], ["ERA", "ERA", ["SP"]], ["Strikeouts", "K", ["SP"]], ["Saves", "SV", ["RP"]]] if ball else [["Passing yards", "YDS", ["QB"]], ["Passer rating", "RTG", ["QB"]], ["Rushing yards", "YDS", ["HB"]], ["Receiving yards", "YDS", ["WR", "TE"]], ["Sacks", "SACK", Sport.DEFENSE], ["Interceptions", "INT", ["CB", "FS", "SS"]], ["Flags", "PEN", Sport.PLACES[Sport.FOOTBALL].keys()]]
	if world.sport == Sport.BASKETBALL:
		kinds = [["Points", "PTS", Hoops.PLACES], ["Rebounds", "REB", Hoops.PLACES], ["Assists", "AST", Hoops.PLACES], ["Steals", "STL", Hoops.PLACES], ["Blocks", "BLK", Hoops.PLACES], ["Threes made", "3PM", Hoops.PLACES], ["Shooting %", "FG%", Hoops.PLACES]]
	var at := [0]
	var lists := {}
	var best := func(i: int) -> Array:
		if not lists.has(i):
			lists[i] = world.leaders(kinds[i][1], kinds[i][2], 10, kinds[i][1] == "ERA")
		return lists[i]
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
	# Months are counted from year 0, because a basketball season goes over New Year.
	var month := [int(date["year"]) * 12 + int(date["month"]) - 1]
	var by := {}
	for game in world.club_games(club):
		by[game["day"]] = game
	var shown := {}
	for row: Array in Networks.season(world, club):
		shown[row[0]["day"]] = row[1]
	var place := _space(on)
	var low := place.position.y
	on.paint(func(to: Canvas) -> void:
		look.panel(to, place, "%s %d" % [World.MONTHS[month[0] % 12], month[0] / 12], "%s   %s" % [club.record(), world.place_text(club)])
		var first := int(Time.get_unix_time_from_datetime_string("%d-%02d-01" % [month[0] / 12, month[0] % 12 + 1])) / 86400 - world.opening
		var shift: int = world.date_of(first)["weekday"]
		var year: int = month[0] / 12
		var many: int = [31, 29 if year % 4 == 0 and (year % 100 != 0 or year % 400 == 0) else 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][month[0] % 12]
		var wide := 1216.0 / 7.0
		var tall := (place.size.y - 62.0) / ceilf((shift + many) / 7.0)
		for i in 7:
			look.say(to, Rect2(32 + i * wide, low + 34, wide, 24), World.DAYS[i], look.label, 17, look.quiet, HORIZONTAL_ALIGNMENT_CENTER)
		for i in many:
			var cell := Rect2(32 + (shift + i) % 7 * wide, low + 58 + (shift + i) / 7 * tall, wide - 4, tall - 4)
			var day := first + i
			to.draw_rect(cell, look.stripe if by.has(day) else look.veil(0.02))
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
				FranchiseBug.sign_on(to, world.sport, shown[day], cell.end - Vector2(31, 13), 17)
				if game.has("cup"):
					look.say(to, Rect2(cell.position + Vector2(70, tall - 24), Vector2(wide - 132, 18)), "Play-in" if game["cup"] == "play-in" else "Bon Cup", look.label, 13, look.mark)
				look.say(to, Rect2(cell.position + Vector2(78, 5), Vector2(wide - 88, 22)), ("vs " if home else "at ") + (other.id if not world.college else other.city), look.label, 17, look.ink)
			look.say(to, Rect2(cell.position + Vector2(6, 3), Vector2(30, 18)), str(i + 1), look.label, 16, look.quiet)
			if day == world.today:
				to.draw_rect(cell, look.mark, false, 3))
	var ends := [world.date_of(0), world.date_of(world.games[-1]["day"])]
	var span := Vector2i(ends[0]["year"] * 12 + ends[0]["month"] - 1, ends[1]["year"] * 12 + ends[1]["month"] - 1)
	var turn := func(step: int) -> void:
		month[0] = clampi(month[0] + step, span.x, span.y)
		on.queue_redraw()
	Press.make(on, Rect2(560, low + 3, 130, 28), "Month before", turn.bind(-1), "plain")
	Press.make(on, Rect2(696, low + 3, 130, 28), "Month after", turn.bind(1), "plain")


# Moves

static func worth(man: Man) -> float:
	if man.farm > 0:
		# A farm player is worth what the scouts hope for, but less than somebody who can already do it.
		var hope := man.overall * 0.45 + (man.ceiling + man.doubt * (1.0 - man.scouted / 100.0)) * 0.55
		return maxf(pow(maxf(hope - 55, 0) / 10.0, 2.3) * 0.6, pow(maxf(man.overall - 55, 0) / 10.0, 2.3) * 0.8)
	var worth := pow(maxf(man.overall - 55, 0) / 10.0, 2.3) * (1.0 + maxf(30 - man.age, -6) * 0.045)
	# In pro baseball the years he can't leave yet count too.
	return worth if man.service <= 0 else worth * (0.82 + 0.06 * mini(maxi(man.years + man.next_years, ceili((FarmRules.FREE - man.service) / float(FarmRules.YEAR))), 6))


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
	var farms := Farm.on(world)
	var view := [0, 0]
	if farms:
		men = func(club: Club) -> Array:
			if view[0 if club == on.club else 1] == 1:
				return Farm.top(world, 40, club)
			var found := club.men.duplicate()
			found.sort_custom(func(a: Man, b: Man) -> bool: return a.overall > b.overall)
			return found
	var of_farm: Array = [columns[0], columns[1], ["Level", 0.9, "num", func(man: Man) -> String: return Farm.SHORT[man.farm], func(man: Man) -> int: return -man.farm], columns[3], ["Potential", 1.3, "grade", func(man: Man) -> String: return man.potential]]
	on.paint(func(to: Canvas) -> void:
		for i in 2:
			var club: Club = on.club if i == 0 else others[with[0]]
			var x := all.position.x + i * (all.size.x - wide)
			look.box_strip(to, Rect2(x, all.position.y, wide, all.size.y))
			look.plate(to, Rect2(x, all.position.y, wide, 54), Look.dark_enough(club.primary, 5.0))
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
		var share := 0.5 if one + two == 0 else one / (one + two)
		look.interest(to, Rect2(room.position.x, y, room.size.x, 84), share, "Nothing offered yet" if one + two == 0 else ("They would take this" if share >= 0.51 else ("Close, add a little" if share > 0.42 else "Not nearly enough"))))
	for i in 2:
		var x := all.position.x + i * (all.size.x - wide)
		var table := DataTable.make(on, Rect2(x + 6, all.position.y + (94 if farms else 58), wide - 12, all.size.y - (100 if farms else 64)), columns, men.call(on.club if i == 0 else others[0]), 42)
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
		if farms:
			on.tabs(Rect2(x + 6, all.position.y + 59, wide - 12, 30), ["Big club", "Prospects"], 0, func(k: int) -> void:
				view[i] = k
				table.fill(men.call(on.club if i == 0 else others[with[0]]), of_farm if k else columns))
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


## The positions, in the few groups people look for: [words, positions].
static func groups(world: World) -> Array:
	var places: Array = ["All"]
	for place: String in Sport.PLACES[world.sport]:
		places.append(place)
	var groups: Array = [["Everyone", places]]
	if world.sport == Sport.BASEBALL:
		groups.append_array([["Pitchers", ["SP", "RP"]], ["Infield", ["C", "1B", "2B", "3B", "SS"]], ["Outfield", ["LF", "CF", "RF", "DH"]]])
	elif world.sport == Sport.BASKETBALL:
		groups.append_array([["Guards", ["PG", "SG"]], ["Forwards", ["SF", "PF"]], ["Centers", ["C"]]])
	else:
		groups.append_array([["Quarterbacks", ["QB"]], ["Skill", ["HB", "FB", "WR", "TE"]], ["Line", ["LT", "LG", "C", "RG", "RT"]], ["Front seven", ["LE", "DT", "RE", "LOLB", "MLB", "ROLB"]], ["Secondary", ["CB", "FS", "SS"]]])
	return groups


## A list with a card beside it and one thing to do with the man chosen.
static func _market(on: Canvas, men: Array, columns: Array, word: String, does: Callable, other := "", instead := Callable()) -> void:
	var all := _space(on)
	var left := Rect2(all.position, Vector2(all.size.x - 382, all.size.y))
	var side := on.sheet(Rect2(all.end.x - 370, all.position.y, 370, all.size.y - 54))
	var groups := Shared.groups(on.world)
	on.paint(func(to: Canvas) -> void: on.look.box_strip(to, left))
	if other != "":
		side.size.y -= 48
		Press.make(on, Rect2(all.end.x - 370, all.end.y - 94, 370, 42), other, instead, "plain")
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
		return "%s is %s your draft board.%s" % [man.full(), "on" if man.wanted else "off", " Your scouts watch him now." if man.wanted else ""], "Import draft class", func() -> void: on.app.dive(ClassPages.bring, "Import draft class"))


static func prospect_columns(_world: World) -> Array:
	return [["Rank", 0.7, "num", func(man: Man) -> int: return man.rank, func(man: Man) -> int: return -man.rank], ["Player", 3.1, "man", func(man: Man) -> Man: return man], ["Plays", 0.9, "num", func(man: Man) -> String: return man.place, func(man: Man) -> String: return man.place], ["Today", 0.9, "grade", func(man: Man) -> String: return man.today()], ["Potential", 1.1, "grade", func(man: Man) -> String: return man.potential], ["Scouted", 1.6, "share", func(man: Man) -> float: return man.scouted, func(man: Man) -> int: return man.scouted], ["Badge", 0.8, "badge", func(man: Man) -> String: return man.badge], ["My board", 1.0, "badge", func(man: Man) -> String: return "check" if man.wanted else "", func(man: Man) -> int: return int(man.wanted)]]


static func rankings(on: Canvas) -> void:
	var look := on.look
	var world := on.world
	var two := Campus.many_series(world) > 1
	var mine := Campus.series_of(world, on.club)
	var all := _space(on)
	var side := on.sheet(Rect2(all.end.x - 420, all.position.y, 420, all.size.y))
	var left := Rect2(all.position, Vector2(all.size.x - 432, all.size.y))
	on.paint(func(to: Canvas) -> void: look.box_strip(to, left))
	var table := DataTable.make(on, Rect2(left.position + Vector2(8, 46 if two else 8), left.size - Vector2(16, 54 if two else 16)), [["Rank", 0.8, "bold", func(club: Club) -> int: return club.rank], ["School", 3.4, "club", func(club: Club) -> Club: return club], ["Record", 1.1, "num", func(club: Club) -> String: return club.record(), func(club: Club) -> float: return club.share()], ["Conference", 1.7, "text", func(club: Club) -> String: return world.groups[club.group]], ["Streak", 0.9, "num", func(club: Club) -> String: return club.streak()], ["Next", 1.7, "text", func(club: Club) -> String:
		var game := world.next_game(club)
		return "-" if game.is_empty() else (("vs " + game["away"].city) if game["home"] == club else ("at " + game["home"].city))]], world.ranked(mine), _row(on))
	if two:
		on.tabs(Rect2(left.position + Vector2(8, 8), Vector2(left.size.x - 16, 32)), world.series_names, mine, func(i: int) -> void:
			table.fill(world.ranked(i))
			table.pick(0))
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
static func _slot(to: Canvas, place: Rect2, club: Club, seed_text: String, out := false, less := 0.0, brief := false) -> void:
	var look := to.look
	var mine := club != null and club == to.club
	to.draw_rect(place, look.box if club == null or not mine else look.mine)
	if club == null:
		look.say(to, place.grow_individual(-12, 0, -6, 0), seed_text, look.label, 15 if look.sport == Sport.BASEBALL else 13, look.quiet)
		return
	to.draw_rect(Rect2(place.position, Vector2(5, place.size.y)), Look.light_enough(club.primary if club.primary.get_luminance() > 0.12 else club.secondary, 1.8) if not look.light else club.primary)
	look.say(to, Rect2(place.position + Vector2(10, 0), Vector2(20, place.size.y)), seed_text, look.label, 16 if look.sport == Sport.BASEBALL else 13, look.quiet if not mine else look.ink, HORIZONTAL_ALIGNMENT_CENTER)
	Emblem.draw(to, club, Rect2(place.position + Vector2(33, 2), Vector2.ONE * (place.size.y - 4)))
	look.say(to, Rect2(place.position + Vector2(38 + place.size.y, 0), place.size - Vector2(44 + place.size.y + less, 0)), club.id if brief else (club.city if to.world.college else club.name), look.strong, 16 if look.sport == Sport.BASEBALL else 14, Color(look.ink, 0.5 if out else 1.0))


static func road(on: Canvas) -> void:
	var look := on.look
	var world := on.world
	var all := _space(on)
	var ball := world.sport == Sport.BASEBALL
	if not world.bracket.is_empty() or world.college:
		Office.bracket(on)
		return
	if world.sport == Sport.BASKETBALL:
		Basketball.road(on)
		return
	# Two halves meeting in the middle.
	var many := 6 if ball else 7
	on.paint(func(to: Canvas) -> void:
		var room := look.panel(to, all, "If the season ended today", "Top seeds rest in the first round")
		var line := look.veil(0.4)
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
				to.draw_rect(spot, look.mine if club == to.club else look.stripe)
				Emblem.draw(to, club, Rect2(spot.position + Vector2(6, 6), Vector2(38, 38)))
				look.say(to, Rect2(spot.position + Vector2(50, 3), Vector2(122, 24)), club.name, look.strong, 15 if ball else 13, look.ink)
				look.say(to, Rect2(spot.position + Vector2(50, 25), Vector2(122, 20)), "level" if back <= 0 else "%s back" % str(back).trim_suffix(".0"), look.label, 15 if ball else 13, look.quiet)
		var middle := room.get_center().x
		Look.icon(to, "trophy", Rect2(middle - 44, room.position.y + (180 if ball else 214), 88, 88), Color("ffcf4a"))
		look.say(to, Rect2(middle - 110, room.position.y + (268 if ball else 304), 220, 30), "THE BON SERIES" if ball else "THE BON BOWL", look.head, 27 if ball else 21, look.ink, HORIZONTAL_ALIGNMENT_CENTER))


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
		to.draw_arc(middle, 82, PI * 0.78, PI * 2.22, 72, look.veil(0.13), 26, true)
		to.draw_arc(middle, 82, PI * 0.78, PI * 0.78 + PI * 1.44 * minf(share, 1.0), 72, look.mark if share <= 0.97 else Look.WARN, 26, true)
		var in_millions := 1.0 if not world.college else 0.001
		look.say(to, Rect2(middle - Vector2(70, 30), Vector2(140, 44)), "$%.*f M" % [1 if world.college else 0, used * in_millions], look.head, 33 if ball else 24, look.ink, HORIZONTAL_ALIGNMENT_CENTER)
		look.say(to, Rect2(middle + Vector2(-70, 12), Vector2(140, 22)), "of $%.*f M" % [1 if world.college else 0, limit * in_millions], look.label, 18 if ball else 14, look.quiet, HORIZONTAL_ALIGNMENT_CENTER)
		var room_left := limit - used
		look.say(to, Rect2(room.position + Vector2(0, 176), Vector2(room.size.x, 26)), "$%.1f M left" % (room_left * in_millions) if room_left >= 0 else "$%.1f M over" % (-room_left * in_millions), look.strong, 19 if ball else 16, Look.GOOD if room_left >= 0 else Look.BAD, HORIZONTAL_ALIGNMENT_CENTER)
		# Where the money goes.
		look.say(to, Rect2(room.position + Vector2(0, 212), Vector2(room.size.x, 26)), "Where it goes", look.head if ball else look.strong, 20 if ball else 16, look.mark)
		var parts: Dictionary = {"Starters": ["SP"], "Bullpen": ["RP"], "Infield": ["C", "1B", "2B", "3B", "SS"], "Outfield": ["LF", "CF", "RF", "DH"]} if ball else {"Quarterbacks": ["QB"], "Backs, receivers": ["HB", "FB", "WR", "TE"], "Offensive line": ["LT", "LG", "C", "RG", "RT"], "Front seven": ["LE", "DT", "RE", "LOLB", "MLB", "ROLB"], "Secondary": ["CB", "FS", "SS"]}
		if world.sport == Sport.BASKETBALL:
			parts = {"Point guards": ["PG"], "Shooting guards": ["SG"], "Small forwards": ["SF"], "Power forwards": ["PF"], "Centers": ["C"]}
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
	if world.college:
		var sheet := on.sheet(Rect2(all.position + Vector2(248, 0), Vector2(all.size.x - 248, all.size.y)))
		var show := func(group: int) -> void:
			sheet.wipe()
			_school_grid(sheet, world.table(group), func(club: Club) -> void: on.app.dive(func(next: Canvas) -> void: Office.club_page(next, club), club.city))
		conferences(on, Rect2(all.position, Vector2(236, all.size.y)), world.groups, world.series, world.series_names, on.club.group, show)
		show.call(on.club.group)
		return
	var across := 8
	var down := ceili(world.clubs.size() / float(across))
	var cell := Vector2(all.size.x / across, all.size.y / down)
	for i in world.clubs.size():
		var club := world.clubs[i]
		var place := Rect2(all.position + Vector2(i % across, i / across) * cell, cell - Vector2(6, 6))
		var one := Press.make(on, place, club.full(), func() -> void: on.app.dive(func(next: Canvas) -> void: Office.club_page(next, club), club.city), "bare")
		on.paint(func(to: Canvas) -> void:
			on.look.team_tile(to, place, club, false, club == on.club))
		one.tooltip_text = club.full()


## Up to eighteen schools with their logos, six in a row.
static func _school_grid(on: Canvas, schools: Array, chosen: Callable) -> void:
	var down := maxi(ceili(schools.size() / 6.0), 2)
	var cell := Vector2(on.size.x / 6.0, minf(on.size.y / down, 230.0))
	for i in schools.size():
		var club: Club = schools[i]
		var place := Rect2(Vector2(i % 6, i / 6) * cell, cell - Vector2(6, 6))
		on.paint(func(to: Canvas) -> void:
			if on.look.school(to, club, place, to.club == club):
				return
			to.draw_rect(place, Color("12151b") if to.club != club else on.look.deep)
			var side := minf(place.size.y - 74, 104)
			Emblem.draw(to, club, Rect2(place.position + Vector2((place.size.x - side) / 2, 8), Vector2(side, side)))
			on.look.say(to, Rect2(place.position + Vector2(4, place.size.y - 62), Vector2(place.size.x - 8, 20)), club.city, on.look.strong, 14, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
			on.look.say(to, Rect2(place.position + Vector2(4, place.size.y - 43), Vector2(place.size.x - 8, 20)), club.name, on.look.label, 13, Color(1, 1, 1, 0.72), HORIZONTAL_ALIGNMENT_CENTER)
			on.look.star_row(to, place.position + Vector2(place.size.x / 2 - 33, place.size.y - 14), clampi(roundi((club.level - 45.0) / 10.0), 1, 5), 12))
		Press.make(on, place, club.full(), chosen.bind(club), "bare")
