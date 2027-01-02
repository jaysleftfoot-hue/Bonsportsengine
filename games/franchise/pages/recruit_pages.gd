class_name RecruitPages
extends RefCounted
## College recruiting: the board, one recruit, the search, the states, the battles and the classes.
## Only what the user has found out is shown. The rest says that it isn't known yet.

const SHORT_STAGES: Array[String] = ["Open", "Top 8", "Top 5", "Top 3", "Committed", "Signed"]
const LEVELS: Array[String] = ["Nothing", "In touch", "Calls", "All in"]
const DEAL_STEP := {"football": 25.0, "baseball": 10.0}


static func _size(on: Canvas, ball: int, other: int) -> int:
	return ball if on.world.sport == Sport.BASEBALL else other


static func _desk(on: Canvas) -> RecruitDesk:
	return on.world.trail.host


## Shows the page again after something was done, and what is wrong if it couldn't be.
static func _done(on: Canvas, wrong: String, good := "") -> void:
	if on.world.trail.hands and int(on.app.get_meta("hands", 0)) != on.world.year:
		on.app.set_meta("hands", on.world.year)
		if wrong == "":
			good = (good + " You run recruiting yourself now.").strip_edges()
	on.app.again()
	if wrong != "" or good != "":
		on.app.say(wrong if wrong != "" else good)


static func _thousands(value: float) -> String:
	return "$%.1f M" % (value / 1000.0) if absf(value) >= 1000.0 else "$%d K" % roundi(value)


static func _closed(on: Canvas) -> bool:
	if on.world.trail:
		return false
	on.paint(func(to: Canvas) -> void: on.look.say(to, Shared._space(on), "Recruiting starts with the next season.", on.look.strong, 20, on.look.quiet, HORIZONTAL_ALIGNMENT_CENTER))
	return true


## What the week has left, along the top.
static func _numbers(on: Canvas, place: Rect2) -> void:
	var look := on.look
	var trail := on.world.trail
	var me := on.club.id
	var used := trail.points_used()
	var most := trail.host.points()
	var said := trail.class_of(me).size()
	var fund := trail.host.fund(me)
	var own := trail.class_place(me)
	var looks := trail.before_season()
	var tiles: Array = [
		["Scouting before the season", "%d points left" % trail.looks_left(), trail.looks_left() / maxf(trail.host.looks(), 1.0)] if looks else ["Points this week", "%d left" % maxi(most - used, 0), 1.0 - used / float(most)],
		["Free places", "%d of %d" % [maxi(trail.room(me), 0), trail.host.openings(me)], trail.room(me) / maxf(trail.host.openings(me), 1.0)],
		["Campus visits", "%d left" % trail.visits_left, trail.visits_left / float(trail.host.visits())],
		["Sponsor money", "%s left" % _thousands(maxf(trail.money_left(me), 0.0)), trail.money_left(me) / maxf(fund, 1.0)],
		["Said yes", "%d, %s class" % [said, World.ordinal(own)] if own else "Nobody yet", minf(said / maxf(trail.host.openings(me), 1.0), 1.0)],
	]
	var wide := (place.size.x - 8.0 * (tiles.size() - 1)) / tiles.size()
	on.paint(func(to: Canvas) -> void:
		for i in tiles.size():
			var spot := Rect2(place.position + Vector2(i * (wide + 8), 0), Vector2(wide, place.size.y))
			look.box_strip(to, spot)
			look.say(to, Rect2(spot.position + Vector2(12, 5), Vector2(wide - 24, 20)), tiles[i][0], look.label, _size(on, 16, 13), look.quiet)
			look.say(to, Rect2(spot.position + Vector2(12, 23), Vector2(wide - 24, 24)), tiles[i][1], look.strong, _size(on, 20, 17), look.ink)
			Look.bar(to, Rect2(spot.position + Vector2(12, place.size.y - 11), Vector2(wide - 24, 6)), tiles[i][2], look.mark))


static func _leader(world: World, man: Man) -> Club:
	var one := world.race_of(man)
	if one == null:
		return man.promised
	var first := world.trail.leaders(one, 1)
	return (world.trail.host as RecruitDesk).school(first[0]) if not first.is_empty() else null


static func _outlook(world: World, man: Man) -> String:
	var one := world.race_of(man)
	return world.trail.outlook(one) if one else "-"


static func _stage(world: World, man: Man) -> String:
	var one := world.race_of(man)
	return ("Next week" if one.next_week else SHORT_STAGES[one.stage]) if one else "-"


static func _stage_order(world: World, man: Man) -> int:
	var one := world.race_of(man)
	return one.stage * 2 + int(one.next_week) if one else 0


static func _columns(world: World) -> Array:
	var all: Array = [["Rank", 0.7, "num", func(man: Man) -> int: return man.rank, func(man: Man) -> int: return -man.rank], ["Player", 2.6, "man", func(man: Man) -> Man: return man], ["Plays", 0.8, "num", func(man: Man) -> String: return man.place, func(man: Man) -> String: return man.place], ["Stars", 1.3, "stars", func(man: Man) -> int: return man.stars, func(man: Man) -> int: return man.stars]]
	if world.phase == "portal":
		all.append_array([["Overall", 0.9, "overall", func(man: Man) -> int: return man.overall, func(man: Man) -> int: return man.overall], ["Leaves", 1.8, "club", func(man: Man) -> Club: return man.club]])
	else:
		all.append(["Best at", 1.9, "text", func(man: Man) -> String: return Shared.best_at(man)])
	all.append_array([["Leader", 1.8, "club", func(man: Man) -> Club: return _leader(world, man)], ["You", 1.7, "text", func(man: Man) -> String: return _outlook(world, man)], ["List", 1.2, "text", func(man: Man) -> String: return _stage(world, man), func(man: Man) -> int: return _stage_order(world, man)]])
	if world.phase != "portal":
		all.append(["Badge", 0.7, "badge", func(man: Man) -> String: return man.badge])
	return all


# My board

static func board(on: Canvas) -> void:
	if _closed(on):
		return
	var look := on.look
	var world := on.world
	var trail := world.trail
	var all := Shared._space(on)
	_numbers(on, Rect2(all.position, Vector2(all.size.x, 62)))
	var under := all.grow_individual(0, -70, 0, 0)
	var men: Array = trail.board().map(func(one: BseRace) -> Man: return _desk(on).who(one))
	var left := Rect2(under.position, Vector2(under.size.x - 432, under.size.y))
	on.paint(func(to: Canvas) -> void: look.box_strip(to, left))
	var wide := (left.size.x - 16 - 16) / 3
	var low := left.end.y - 42
	Press.make(on, Rect2(left.position.x + 8, low, wide, 34), "Suggest recruits", func() -> void:
		var before := trail.board().size()
		trail.fill_board(mini(before + 10, BseRecruiting.BOARD))
		_done(on, "", "%d new names on your board." % (trail.board().size() - before)))
	Press.make(on, Rect2(left.position.x + 16 + wide, low, wide, 34), "Scout for me" if trail.before_season() else "Plan the week for me", func() -> void:
		trail.share_out()
		_done(on, "", "Your staff has used the scouting points." if trail.before_season() else "Your staff has spent the week. Change what you like."))
	Press.make(on, Rect2(left.position.x + 24 + wide * 2, low, wide, 34), "Staff recruits: %s" % ("on" if trail.by_staff() else "off"), func() -> void:
		trail.set_staff(not trail.by_staff())
		_done(on, "", "Your staff does the work now." if trail.by_staff() else ""), "main" if trail.by_staff() else "plain")
	var side := on.sheet(Rect2(under.end.x - 420, under.position.y, 420, under.size.y))
	if men.is_empty():
		on.paint(func(to: Canvas) -> void:
			look.say(to, left.grow_individual(-20, -20, -20, -60), "Your board is empty. Take names from Find recruits, or let your staff suggest some.", look.strong, _size(on, 20, 17), look.quiet, HORIZONTAL_ALIGNMENT_CENTER))
		return
	var columns := _columns(world).slice(1).filter(func(column: Array) -> bool: return not column[0] in ["Best at", "Leaves"])
	columns.append(["Scouted", 0.9, "num", func(man: Man) -> String: return "%d%%" % man.scouted, func(man: Man) -> int: return man.scouted])
	if not trail.before_season():
		columns.append(["Week", 1.0, "text", func(man: Man) -> String: return LEVELS[world.race_of(man).effort], func(man: Man) -> int: return world.race_of(man).effort])
	men.sort_custom(func(a: Man, b: Man) -> bool: return _stage_order(world, a) > _stage_order(world, b) if _stage_order(world, a) != _stage_order(world, b) else a.rank < b.rank)
	var table := DataTable.make(on, Rect2(left.position + Vector2(8, 8), left.size - Vector2(16, 58)), columns, men, 44)
	table.lit = func(man: Man) -> bool: return man.promised == on.club
	table.opened.connect(func(man: Man) -> void: open(on, man))
	table.chosen.connect(func(man: Man) -> void:
		on.app.set_meta("row", man)
		_beside(side, man))
	# The one just worked on stays chosen.
	table.pick(maxi(men.find(on.app.get_meta("row")) if on.app.has_meta("row") else 0, 0))


## What is known about him or his race, and the week's plan, beside the list.
static func _beside(side: Canvas, man: Man) -> void:
	side.wipe()
	var look := side.look
	var world := side.world
	var trail := world.trail
	var one := world.race_of(man)
	var high := side.size.y
	var view := int(side.app.get_meta("beside", 0))
	_name(side, Rect2(0, 0, 420, 112), man)
	side.paint(func(to: Canvas) -> void: to.draw_rect(Rect2(0, 112, 420, high - 112), look.box))
	side.tabs(Rect2(12, 118, 396, 32), ["Scouting", "Recruiting"], view, func(i: int) -> void:
		side.app.set_meta("beside", i)
		_beside.call_deferred(side, man))
	if view == 0:
		side.paint(func(to: Canvas) -> void: Shared.report(to, Rect2(12, 158, 396, high - 158 - 96), man))
		_scout(side, Rect2(12, high - 92, 396, 34), man, one)
	else:
		side.paint(func(to: Canvas) -> void:
			look.say(to, Rect2(16, 152, 388, 28), trail.outlook(one), look.strong, _size(side, 20, 17), look.ink)
			look.say(to, Rect2(16, 152, 388, 28), _stage(world, man), look.label, _size(side, 17, 14), look.quiet, HORIZONTAL_ALIGNMENT_RIGHT))
		_race(side, Rect2(12, 182, 396, high - 182 - 124), one, 5)
		side.paint(func(to: Canvas) -> void:
			look.say(to, Rect2(16, high - 120, 388, 24), "Calls, offers and visits open in week one." if trail.before_season() else "Points a week: %s" % ", ".join(BseRecruiting.LEVELS.map(func(row: Array) -> String: return str(row[1]))), look.label, _size(side, 16, 13), look.quiet))
		_effort(side, Rect2(12, high - 92, 396, 34), one)
	Press.make(side, Rect2(12, high - 50, 396, 40), "Open his card" if side.world.trail and side.world.trail.before_season() else "Recruit him", func() -> void: open(side, man), "main")


## The buttons for finding out more: a look that shows something at once before the season, points a week after it has begun.
static func _scout(on: Canvas, place: Rect2, man: Man, one: BseRace) -> void:
	var trail := on.world.trail
	if man.scouted >= 100 or one.stage == BseRace.SIGNED:
		on.paint(func(to: Canvas) -> void: on.look.say(to, place, "You know all about him." if man.scouted >= 100 else "He has signed.", on.look.strong, _size(on, 19, 16), on.look.ink, HORIZONTAL_ALIGNMENT_CENTER))
		return
	if trail.before_season() and trail.looks_left() < BseRecruiting.LOOK:
		on.paint(func(to: Canvas) -> void: on.look.say(to, place, "Your scouting points are used up", on.look.strong, _size(on, 18, 15), on.look.quiet, HORIZONTAL_ALIGNMENT_CENTER))
		return
	if trail.before_season():
		Press.make(on, place, "Take a look (%d of %d points)" % [BseRecruiting.LOOK, trail.looks_left()], func() -> void:
			var before := man.report().filter(func(row: Array) -> bool: return row[1] >= 0.0).size()
			var wrong := trail.look(one)
			var now := man.report().filter(func(row: Array) -> bool: return row[1] >= 0.0).size()
			_done(on, wrong, "%d more ratings of %s." % [now - before, man.full()]), "main", "eye")
		return
	on.tabs(place, BseRecruiting.SCOUTING.map(func(row: Array) -> String: return row[0] if row[1] == 0 else "%s %d" % [row[0], row[1]]), one.scouting, func(level: int) -> void: _done(on, trail.set_scouting(one, level)))


static func open(on: Canvas, man: Man) -> void:
	on.app.dive(func(new_page: Canvas) -> void: one_man(new_page, man), "Recruit")


## His face, name, stars and where he is from, on the team's color.
static func _name(on: Canvas, place: Rect2, man: Man) -> void:
	var look := on.look
	var world := on.world
	var side := place.size.y * 0.95
	on.paint(func(to: Canvas) -> void:
		look.plate(to, place)
		var x := place.position.x + side + 20
		var room := minf(place.end.x - x - 10, 480)
		look.say(to, Rect2(x, place.position.y + 6 - look.lift, room, 22), man.first, look.label, _size(on, 20, 16), Color(1, 1, 1, 0.85))
		look.say(to, Rect2(x, place.position.y + 24, room, 36), man.last.to_upper(), look.head, _size(on, 32, 25), Color.WHITE)
		look.say(to, Rect2(x, place.position.y + 59, room, 22), "%s, %s" % [Sport.long_name(world.sport, man.place), man.from()], look.label, _size(on, 17, 14), Color.WHITE)
		look.star_row(to, Vector2(x, place.position.y + 95), man.stars, 18))
	Person.face(on, man, Rect2(place.position + Vector2(8, place.size.y - side), Vector2(side * 0.97, side)), man.club)


## The schools he likes, as bars. An open bar is a school without an offer.
static func _race(on: Canvas, place: Rect2, one: BseRace, most: int) -> void:
	var look := on.look
	var trail := on.world.trail
	var me := on.club.id
	var list := trail.leaders(one, most)
	if one.is_in(me) and not me in list:
		if list.size() >= most:
			list.pop_back()
		list.append(me)
	on.paint(func(to: Canvas) -> void:
		if list.is_empty():
			look.say(to, place, "No school has caught his eye yet.", look.strong, _size(on, 18, 15), look.quiet, HORIZONTAL_ALIGNMENT_CENTER)
			return
		var top := 40.0
		for school: String in list:
			top = maxf(top, one.sides[school]["like"])
		var tall := minf(place.size.y / list.size(), 46)
		for i in list.size():
			var school: String = list[i]
			var club := _desk(on).school(school)
			var side: Dictionary = one.sides[school]
			var line := Rect2(place.position + Vector2(0, i * tall), Vector2(place.size.x, tall - 3))
			if school == me:
				to.draw_rect(line, Color(look.mark, 0.18))
			Emblem.draw(to, club, Rect2(line.position + Vector2(5, 2), Vector2.ONE * (line.size.y - 4)))
			var x := line.position.x + tall + 6
			var name_wide := place.size.x * 0.34
			look.say(to, Rect2(x, line.position.y, name_wide, line.size.y), club.city, look.strong, _size(on, 17, 14), look.ink)
			var color := look.on_box(club.primary if club.primary.get_luminance() > 0.16 or look.light else club.secondary)
			var chance := trail.forecast(one, school)
			var from := x + name_wide + 6
			var end := line.end.x - (50 if chance >= 0 else 10)
			Look.bar(to, Rect2(from, line.get_center().y - 6, end - from, 12), side["like"] / top, color if side["offer"] else Color(color, 0.42))
			if one.school == school:
				Look.icon(to, "check", Rect2(line.end.x - 26, line.get_center().y - 9, 18, 18), Look.GOOD)
			elif chance >= 0:
				look.say(to, Rect2(line.end.x - 48, line.position.y, 42, line.size.y), "%d%%" % chance, look.label, _size(on, 17, 14), look.ink, HORIZONTAL_ALIGNMENT_RIGHT))


static func _effort(on: Canvas, place: Rect2, one: BseRace) -> void:
	var trail := on.world.trail
	if trail.before_season():
		Press.make(on, place, "Take him off your board" if one.listed else "Put him on your board", func() -> void: _done(on, trail.put(one, not one.listed)), "plain" if one.listed else "main")
		return
	on.tabs(place, LEVELS, one.effort, func(level: int) -> void: _done(on, on.world.trail.set_effort(one, level)))


# One recruit

static func one_man(on: Canvas, man: Man) -> void:
	var look := on.look
	var world := on.world
	var trail := world.trail
	var one := world.race_of(man)
	if one == null:
		Shared.player(on, man)
		return
	var me := on.club.id
	var desk := _desk(on)
	var all := Shared._space(on)
	var top := Rect2(all.position, Vector2(all.size.x, 112))
	_name(on, top, man)
	if world.sport == Sport.BASEBALL and PitchStyle.good(man.delivery):
		Press.make(on, Rect2(top.position.x + 318, top.end.y - 29, 250, 26), PitchStyle.brief(man.delivery), func() -> void: on.app.dive(func(next: Canvas) -> void: PitchPage.show(next, man), "Delivery")).tooltip_text = "Delivery"
	elif world.sport == Sport.BASEBALL:
		Press.make(on, Rect2(top.position.x + 318, top.end.y - 29, 250, 26), BatStance.brief(man.stance), func() -> void: on.app.dive(func(next: Canvas) -> void: StancePage.show(next, man), "Batting stance")).tooltip_text = "Batting stance"
	on.paint(func(to: Canvas) -> void:
		var x := all.end.x - 580
		var facts: Array = [["%s" % World.ordinal(man.rank), "of his class"], [man.tier_text() if one.from != "" else man.tier_hint(), "Development"], [_stage(world, man), "His list"], [trail.outlook(one), "You"]]
		if one.from != "":
			facts[0] = [str(man.overall), "Overall"]
		for i in facts.size():
			var spot := Rect2(x + i * 143, top.position.y + 26, 138, 34)
			look.say(to, spot, facts[i][0], look.strong, _size(on, 21, 17), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
			look.say(to, Rect2(spot.position + Vector2(0, 32), Vector2(138, 24)), facts[i][1], look.label, _size(on, 16, 13), Color(1, 1, 1, 0.8), HORIZONTAL_ALIGNMENT_CENTER))
	var view := int(on.app.get_meta("recruit_view", 0))
	on.tabs(Rect2(all.position.x, top.end.y + 8, 420, 32), ["Scouting", "Recruiting"], view, func(i: int) -> void:
		on.app.set_meta("recruit_view", i)
		on.app.again.call_deferred())
	_road(on, Rect2(all.position.x + 440, top.end.y + 8, all.size.x - 440, 32), one)
	var y := top.end.y + 48
	var high := all.end.y - y
	if view == 0:
		_scouting(on, Rect2(all.position.x, y, all.size.x, high), man, one)
		return
	var wide := (all.size.x - 24) / 4
	var part := func(i: int) -> Rect2: return Rect2(all.position.x + i * (wide + 8), y, wide, high)
	on.paint(func(to: Canvas) -> void:
		var room := look.panel(to, part.call(0), "So far")
		if one.story.is_empty():
			look.tell(to, room, "Nothing has happened yet.", _size(on, 17, 14), look.quiet)
			return
		var at := room.position.y
		for i in range(one.story.size() - 1, -1, -1):
			var words := "Week %d: %s" % [one.story[i][0], one.story[i][1]]
			var size := _size(on, 16, 13)
			var takes := look.body.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, room.size.x, size).y
			if at + takes > room.end.y + 6:
				break
			look.tell(to, Rect2(room.position.x, at, room.size.x, takes + 4), words, size, look.ink if at == room.position.y else look.quiet)
			at += takes + 7)
	# What he wants, and how good this school is at it.
	var seen := trail.seen_cares(one)
	on.paint(func(to: Canvas) -> void:
		var room := look.panel(to, part.call(1), "What he wants", "Your school")
		var topics := trail.host.topics()
		var tall := (room.size.y - 58) / topics.size()
		var order := seen + topics.keys().filter(func(key: String) -> bool: return not key in seen)
		for i in order.size():
			var topic: String = order[i]
			var line := Rect2(room.position + Vector2(0, i * tall), Vector2(room.size.x, tall - 3))
			to.draw_rect(line, Color(look.mark, 0.18) if topic == one.pitch else look.stripe)
			var known := topic in seen
			look.say(to, line.grow_individual(-8, 0, -100, 0), topics[topic], look.strong if known else look.label, _size(on, 17, 14), look.ink if known else look.quiet)
			if known:
				var much: int = clampi(ceili(float(one.cares[topic]) / 0.09), 1, 4)
				for k in 4:
					to.draw_circle(Vector2(line.end.x - 92 + k * 13, line.get_center().y), 4.5, look.mark if k < much else look.veil(0.14), true, -1, true)
			else:
				look.say(to, Rect2(line.end.x - 98, line.position.y, 56, line.size.y), "?", look.label, _size(on, 17, 14), look.quiet, HORIZONTAL_ALIGNMENT_CENTER)
			look.say(to, line.grow_individual(0, 0, -8, 0), Man.grade(desk.seen_grade(one, me, topic)), look.head, _size(on, 21, 17), look.ink, HORIZONTAL_ALIGNMENT_RIGHT)
		var last := Rect2(room.position.x, room.end.y - 52, room.size.x, 26)
		var bar := "Not known yet"
		var blocked := false
		if trail.knows_breaker(one):
			bar = "Nothing" if one.breaker == "" else topics[one.breaker]
			blocked = one.breaker != "" and trail.breaks(one, me)
		look.say(to, last, "A must for him", look.label, _size(on, 16, 13), look.quiet)
		look.say(to, last, bar, look.strong, _size(on, 17, 14), Look.BAD if blocked else look.ink, HORIZONTAL_ALIGNMENT_RIGHT)
		last.position.y += 26
		look.say(to, last, "How he decides", look.label, _size(on, 16, 13), look.quiet)
		look.say(to, last, BseRecruiting.MANNERS[one.manner][0] if trail.knows_manner(one) else "Not known yet", look.strong, _size(on, 17, 14), look.ink, HORIZONTAL_ALIGNMENT_RIGHT))
	# Who else wants him.
	var third: Rect2 = part.call(2)
	on.paint(func(to: Canvas) -> void:
		look.panel(to, third, "Who he likes", "Chance" if trail.host.known(one) >= 0.5 and one.stage > BseRace.OPEN else "")
		var foot := Rect2(third.position.x + 12, third.end.y - 62, third.size.x - 24, 26)
		var friend := trail.race(one.friend)
		look.say(to, foot, "Friend", look.label, _size(on, 16, 13), look.quiet)
		look.say(to, foot, (desk.name_of(friend) + (", " + desk.school_name(friend.school) if friend.school != "" else "")) if friend and trail.host.known(one) >= 0.35 else ("None" if trail.host.known(one) >= 0.35 else "Not known yet"), look.strong, _size(on, 16, 13), look.ink, HORIZONTAL_ALIGNMENT_RIGHT)
		foot.position.y += 26
		look.say(to, foot, "Your name in %s" % desk.region_name(one.region), look.label, _size(on, 16, 13), look.quiet)
		look.say(to, foot, BseRecruiting.road_name(trail.road(me, one.region)), look.strong, _size(on, 16, 13), look.ink, HORIZONTAL_ALIGNMENT_RIGHT))
	_race(on, Rect2(third.position + Vector2(8, 42), third.size - Vector2(16, 110)), one, 8)
	_actions(on, part.call(3), man, one, seen)


## How far he is on the way to a school, from an open race to his signature.
static func _road(on: Canvas, place: Rect2, one: BseRace) -> void:
	var look := on.look
	on.paint(func(to: Canvas) -> void:
		var wide := (place.size.x - 5 * 5.0) / 6
		for i in SHORT_STAGES.size():
			var part := Rect2(place.position + Vector2(i * (wide + 5), 0), Vector2(wide, place.size.y))
			look.say(to, Rect2(part.position, Vector2(wide, 20)), SHORT_STAGES[i], look.strong if i == one.stage else look.label, _size(on, 16, 13), look.ink if i <= one.stage else look.quiet, HORIZONTAL_ALIGNMENT_CENTER)
			to.draw_rect(Rect2(part.position + Vector2(0, 23), Vector2(wide, 7)), look.mark if i <= one.stage else look.veil(0.16)))


## The scouting report: how much is known, the letters, and what else has come out.
static func _scouting(on: Canvas, place: Rect2, man: Man, one: BseRace) -> void:
	var look := on.look
	var trail := on.world.trail
	var desk := _desk(on)
	var known := man.scouted / 100.0
	var ahead := trail.before_season()
	var left := Rect2(place.position, Vector2(340, place.size.y))
	var middle := Rect2(place.position.x + 348, place.position.y, 520, place.size.y)
	var right := Rect2(place.position.x + 876, place.position.y, place.size.x - 876, place.size.y)
	on.paint(func(to: Canvas) -> void:
		var room := look.panel(to, left, "Scouting", "%d points left" % (trail.looks_left() if ahead else trail.points_left()))
		var radius := clampf((room.size.y - 150) / 2, 44, 76)
		var at := Vector2(room.get_center().x, room.position.y + radius + 6)
		to.draw_circle(at, radius, Color(0, 0, 0, 0.35), true, -1, true)
		to.draw_arc(at, radius - 6, 0, TAU, 64, look.veil(0.16), 11, true)
		if known > 0.0:
			to.draw_arc(at, radius - 6, -PI / 2, -PI / 2 + TAU * known, 64, Look.GOOD if known >= 1.0 else look.mark, 11, true)
		look.say(to, Rect2(at - Vector2(radius, 20), Vector2(radius * 2, 40)), "%d%%" % man.scouted, look.head, _size(on, 38, 30), look.ink, HORIZONTAL_ALIGNMENT_CENTER)
		var words := "You know all there is to know about him."
		if known < 1.0:
			var weeks := trail.scouting_weeks(one, one.scouting)
			words = "Every look shows grades at once. Points left over are gone in week one." if ahead else ("Everything will be known in %d week%s." % [weeks, "" if weeks == 1 else "s"] if weeks > 0 else "Pick how many points he gets every week. More points, faster answers.")
		look.tell(to, Rect2(room.position.x, at.y + radius + 12, room.size.x, 62), words, _size(on, 17, 14), look.ink))
	_scout(on, Rect2(left.position.x + 12, left.end.y - 48, left.size.x - 24, 36), man, one)
	on.paint(func(to: Canvas) -> void:
		Shared.report(to, look.panel(to, middle, "Ratings", "Grades you have found out"), man)
		var room := look.panel(to, right, "About him")
		var topics := trail.host.topics()
		var cares := trail.seen_cares(one)
		var must := "Not known yet"
		if trail.knows_breaker(one):
			must = "Nothing" if one.breaker == "" else topics[one.breaker]
		var facts: Array = [
			["Development", man.tier_text() if one.from != "" else man.tier_hint()],
			["Wants most", topics[cares[0]] if not cares.is_empty() else "Not known yet"],
			["A must for him", must],
			["How he decides", BseRecruiting.MANNERS[one.manner][0] if trail.knows_manner(one) else "Not known yet"],
			["Sponsor money", _thousands(one.asks) if trail.knows_price(one) else "Not known yet"],
			["Plays like", (Gridder.style(man) if man.scouted >= 85 else "Not known yet") if on.world.sport == Sport.FOOTBALL else Sport.long_name(on.world.sport, man.place)],
			["Size", "%s, %d lb" % [man.tall(), man.weight]],
			["Hometown", man.from()],
			["Your name there", BseRecruiting.road_name(trail.road(on.club.id, one.region))],
		]
		var tall := minf(room.size.y / facts.size(), 46)
		for i in facts.size():
			var line := Rect2(room.position + Vector2(0, i * tall), Vector2(room.size.x, tall))
			look.say(to, line, facts[i][0], look.label, _size(on, 17, 14), look.quiet)
			look.say(to, line.grow_individual(-126, 0, 0, 0), facts[i][1], look.strong, _size(on, 18, 15), look.quiet if facts[i][1] == "Not known yet" else look.ink, HORIZONTAL_ALIGNMENT_RIGHT)
			to.draw_rect(Rect2(line.position + Vector2(0, tall - 1), Vector2(line.size.x, 1)), look.veil(0.10)))


## Everything that can be done for him: every week above, once below.
static func _actions(on: Canvas, place: Rect2, man: Man, one: BseRace, seen: Array) -> void:
	var look := on.look
	var trail := on.world.trail
	var me := on.club.id
	var side: Dictionary = one.sides.get(me, {})
	var topics := trail.host.topics()
	on.paint(func(to: Canvas) -> void: look.panel(to, place, "Your move", "Only scouting" if trail.before_season() else "%d points left" % trail.points_left()))
	var x := place.position.x + 10
	var wide := place.size.x - 20
	var step := (place.size.y - 46) / 8.0
	var tall := step - 6
	var y := func(i: int) -> float: return place.position.y + 42 + i * step
	_effort(on, Rect2(x, y.call(0), wide, tall), one)
	if trail.before_season():
		_scout(on, Rect2(x, y.call(1), wide, tall), man, one)
		on.paint(func(to: Canvas) -> void:
			look.say(to, Rect2(x, y.call(2), wide, tall), "Opens in week one", look.strong, _size(on, 20, 16), look.ink)
			var later := ["Calls every week", "Scholarship offers", "Sponsor deals", "Promises", "Home and campus visits"]
			for i in later.size():
				var line := Rect2(x, y.call(3 + i), wide, tall)
				to.draw_rect(line, look.stripe)
				Look.icon(to, "lock", Rect2(x + 10, line.get_center().y - 9, 18, 18), look.quiet)
				look.say(to, line.grow_individual(-38, 0, -8, 0), later[i], look.label, _size(on, 17, 14), look.quiet))
		return
	# What to talk about: the arrows go through everything, what he cares about first.
	var order := [""] + seen + topics.keys().filter(func(key: String) -> bool: return not key in seen)
	var turn := func(by: int) -> void:
		one.pitch = order[posmod(order.find(one.pitch) + by, order.size())]
		on.app.again()
	Press.make(on, Rect2(x, y.call(1), 34, tall), "<", turn.bind(-1))
	Press.make(on, Rect2(x + wide - 34, y.call(1), 34, tall), ">", turn.bind(1))
	on.paint(func(to: Canvas) -> void: look.say(to, Rect2(x + 38, y.call(1), wide - 76, tall), "Talk about: %s" % (str(topics[one.pitch]).to_lower() if one.pitch != "" else "anything"), look.strong, _size(on, 17, 14), look.ink, HORIZONTAL_ALIGNMENT_CENTER))
	_scout(on, Rect2(x, y.call(2), wide, tall), man, one)
	var offered: bool = side.get("offer", false)
	Press.make(on, Rect2(x, y.call(3), wide, tall), "Take back the offer" if offered and one.school != me else ("Scholarship offered" if offered else "Offer a scholarship"), func() -> void: _done(on, trail.offer(one)), "plain" if offered else "main")
	var deal := float(side.get("money", 0.0))
	var by_step: float = DEAL_STEP[on.world.sport]
	var change := func(by: float) -> void: _done(on, trail.set_money(one, maxf(deal + by, 0.0)))
	Press.make(on, Rect2(x, y.call(4), 34, tall), "-", change.bind(-by_step))
	Press.make(on, Rect2(x + wide - 34, y.call(4), 34, tall), "+", change.bind(by_step))
	on.paint(func(to: Canvas) -> void: look.say(to, Rect2(x + 38, y.call(4), wide - 76, tall), "Sponsor deal: %s%s" % [_thousands(deal) if deal > 0 else "none", ", wants %s" % _thousands(one.asks) if trail.knows_price(one) else ""], look.strong, _size(on, 17, 14), look.ink, HORIZONTAL_ALIGNMENT_CENTER))
	Press.make(on, Rect2(x, y.call(5), wide, tall), "Playing time promised" if side.get("promise", false) else "Promise playing time", func() -> void: _done(on, trail.promise(one)))
	Press.make(on, Rect2(x, y.call(6), wide, tall), "You visited his home" if side.get("home", false) else "Visit his home (%d points)" % BseRecruiting.HOME_VISIT, func() -> void: _done(on, trail.home_visit(one)))
	var words := "Invite him to a game (%d points)" % BseRecruiting.CAMPUS_VISIT
	if side.get("visited", false):
		words = "He has been on campus"
	elif int(side.get("visit", -1)) >= 0:
		words = "Visits %s" % on.world.date_text(int(side["visit"]))
	Press.make(on, Rect2(x, y.call(7), wide, tall), words, func() -> void:
		if words.begins_with("Invite"):
			on.app.dive(func(page: Canvas) -> void: _games(page, man, one), "Campus visit"))


## Which home game he comes to see.
static func _games(on: Canvas, man: Man, one: BseRace) -> void:
	var look := on.look
	var world := on.world
	var trail := world.trail
	var all := Shared._space(on)
	var days := {}
	for game in world.club_games(on.club):
		if not game["played"] and game["home"] == on.club and not days.has(game["day"]):
			days[game["day"]] = game
	var games: Array = days.values()
	on.paint(func(to: Canvas) -> void:
		look.panel(to, all, "%s comes to see a home game" % man.full(), "%d visits left. A win helps a lot, a win in a big game even more." % trail.visits_left)
		if games.is_empty():
			look.say(to, all, "You have no home games left.", look.strong, 18, look.quiet, HORIZONTAL_ALIGNMENT_CENTER))
	if games.is_empty():
		return
	var table := DataTable.make(on, Rect2(all.position + Vector2(8, 42), all.size - Vector2(16, 104)), [["When", 1.4, "strong", func(game: Dictionary) -> String: return world.date_text(game["day"])], ["Against", 2.6, "club", func(game: Dictionary) -> Club: return game["away"]], ["Record", 1.0, "num", func(game: Dictionary) -> String: return game["away"].record()], ["Rank", 0.8, "num", func(game: Dictionary) -> String: return str(game["away"].rank) if game["away"].rank else "-"], ["Other guests that day", 3.4, "text", func(game: Dictionary) -> String:
		var guests := trail.guests(game["day"])
		return "Nobody" if guests.is_empty() else ", ".join(guests.map(func(other: BseRace) -> String: return "%s (%s)" % [trail.host.name_of(other), other.position]))]], games, Shared._row(on))
	var invite := func() -> void:
		var wrong := trail.invite(one, table.things[table.at]["day"])
		if wrong == "":
			on.app.back()
			on.app.say("%s comes on %s." % [man.full(), world.date_text(int(one.sides[on.club.id]["visit"]))])
		else:
			on.app.say(wrong)
	table.opened.connect(func(_game: Dictionary) -> void: invite.call())
	Press.make(on, Rect2(all.end.x - 380, all.end.y - 52, 370, 44), "Invite him to this game", invite, "main")


# The transfer rules of this save

## How far the sliders go: four times as many as normal, and the players of one school. One step more is no limit.
const EASIEST := 4.0
const MOST := {"football": 25, "baseball": 12}


static func transfers(on: Canvas) -> void:
	var look := on.look
	var w := on.world
	var all := Shared._space(on)
	var left := Rect2(all.position, Vector2(540, all.size.y))
	var right := Rect2(left.end.x + 12, all.position.y, all.end.x - left.end.x - 12, all.size.y)
	var most: int = MOST.get(w.sport, 12)
	# Worked out once as it would be at normal, so that the page follows the slider.
	var risk := {}
	var sums: Array[float] = []
	var now := w.transfers
	w.transfers = 1.0
	for club in w.clubs:
		var here := 0.0
		for man in club.men:
			if man.year < 3:
				var chance := w.leave_chance(man)
				here += chance
				if club == w.user:
					risk[man] = chance
		sums.append(here)
	w.transfers = now
	var x := left.position.x + 16
	var y := left.position.y + 50
	on.paint(func(to: Canvas) -> void:
		look.panel(to, left, "Transfer rules", "For this save only")
		look.say(to, Rect2(x, y, 380, 28), "How easily players leave", look.strong, 18, look.ink)
		look.say(to, Rect2(x + 308, y, 200, 28), "Nobody" if w.transfers <= 0.0 else ("Normal" if is_equal_approx(w.transfers, 1.0) else "%d%%" % roundi(w.transfers * 100)), look.strong, 20, look.mark, HORIZONTAL_ALIGNMENT_RIGHT)
		look.say(to, Rect2(x, y + 92, 400, 28), "The most who can leave one school in a summer", look.strong, 18, look.ink)
		look.say(to, Rect2(x + 388, y + 92, 120, 28), "No limit" if w.transfer_most == 0 else str(w.transfer_most), look.strong, 20, look.mark, HORIZONTAL_ALIGNMENT_RIGHT)
		var sum := 0.0
		for one in sums:
			sum += one * w.transfers if w.transfer_most == 0 else minf(one * w.transfers, w.transfer_most)
		var words := "Nobody transfers, so the portal stays empty." if w.transfers <= 0.0 else "With these rules about %.1f players a school want to leave each summer, %d in the whole country. They are the same for every school." % [sum / w.clubs.size(), roundi(sum)]
		look.tell(to, Rect2(x, y + 186, 508, 90), words, 17, look.mark)
		look.tell(to, Rect2(x, y + 280, 508, 120), ("This summer's list is already made. Changes count from next summer." if w.leavers_year == w.year else "The list is made on signing day. You can change the rules until then, and again every year.") + " You can try to keep your own players before the portal opens.", 16, look.quiet))
	var men := risk.keys()
	men.sort_custom(func(a: Man, b: Man) -> bool: return risk[a] > risk[b] if not is_equal_approx(risk[a], risk[b]) else a.overall > b.overall)
	on.paint(func(to: Canvas) -> void: look.panel(to, right, "Your players", "Who might leave"))
	var could := func(man: Man) -> String:
		var chance: float = risk[man] * w.transfers
		return "No" if chance <= 0.0 else ("Likely" if chance >= 0.3 else ("Maybe" if chance >= 0.05 else "Unlikely"))
	var table := DataTable.make(on, Rect2(right.position + Vector2(8, 42), right.size - Vector2(16, 50)), [["Player", 2.6, "man", func(man: Man) -> Man: return man], ["Plays", 0.8, "num", func(man: Man) -> String: return man.place], ["Overall", 1.0, "overall", func(man: Man) -> int: return man.overall, func(man: Man) -> int: return man.overall], ["Feels", 1.7, "text", func(man: Man) -> String: return "Unhappy" if man.mood < 52 else ("Wants to play" if w.trail_depth(man) >= w._starters(man.place) else "Happy")], ["Could leave", 1.3, "text", could, func(man: Man) -> float: return risk[man]]], men.slice(0, 40), Shared._row(on))
	table.opened.connect(func(man: Man) -> void: on.app.card(man))
	var shown := func() -> void:
		on.queue_redraw()
		table.queue_redraw()
	SlideBar.make(on, Rect2(x, y + 34, 508, 34), "How easily players leave", 0.0, EASIEST, 0.1, w.transfers, func(value: float) -> void:
		w.transfers = snappedf(value, 0.1)
		shown.call(), on.app.keep)
	SlideBar.make(on, Rect2(x, y + 126, 508, 34), "The most who can leave one school", 1.0, most + 1.0, 1.0, w.transfer_most if w.transfer_most > 0 else most + 1.0, func(value: float) -> void:
		w.transfer_most = int(value) if int(value) <= most else 0
		shown.call(), on.app.keep)


# Finding recruits

static func find(on: Canvas) -> void:
	if _closed(on):
		return
	var world := on.world
	var trail := world.trail
	var men: Array = world.portal if world.phase == "portal" else world.recruits
	var kept: Array = on.app.get_meta("find", [0, 0])
	var all := Shared._space(on)
	var left := Rect2(all.position, Vector2(all.size.x - 382, all.size.y))
	var side := on.sheet(Rect2(all.end.x - 370, all.position.y, 370, all.size.y - 54))
	var groups := Shared.groups(world)
	var kinds: Array = [["Everyone", func(_one: BseRace) -> bool: return true], ["Still open", func(one: BseRace) -> bool: return one.is_open()], ["Likes you", func(one: BseRace) -> bool: return one.is_open() and one.is_in(on.club.id) and float(one.sides[on.club.id]["like"]) > 3.0], ["Your states", func(one: BseRace) -> bool: return one.is_open() and trail.road(on.club.id, one.region) >= 45.0], ["Wavers", func(one: BseRace) -> bool: return one.wavers]]
	on.paint(func(to: Canvas) -> void: on.look.box_strip(to, left))
	var table := DataTable.make(on, Rect2(left.position + Vector2(8, 82), left.size - Vector2(16, 90)), _columns(world), [], Shared._row(on))
	var fill := func() -> void:
		on.app.set_meta("find", kept)
		table.fill(men.filter(func(man: Man) -> bool: return man.place in groups[kept[0]][1] and world.race_of(man) != null and kinds[kept[1]][1].call(world.race_of(man))))
		if table.things.is_empty():
			side.wipe()
			side.paint(func(to: Canvas) -> void: on.look.say(to, Rect2(0, 40, 370, 60), "Nobody like that right now.", on.look.strong, 17, on.look.quiet, HORIZONTAL_ALIGNMENT_CENTER))
	table.lit = func(man: Man) -> bool: return trail.mine(world.race_of(man))
	table.chosen.connect(func(man: Man) -> void:
		on.app.set_meta("row", man)
		Shared.side_card(side, man))
	table.opened.connect(func(man: Man) -> void: open(on, man))
	on.tabs(Rect2(left.position + Vector2(8, 8), Vector2(left.size.x - 16, 32)), groups.map(func(row: Array) -> String: return row[0]), kept[0], func(i: int) -> void:
		kept[0] = i
		fill.call())
	on.tabs(Rect2(left.position + Vector2(8, 44), Vector2(left.size.x - 16, 32)), kinds.map(func(row: Array) -> String: return row[0]), kept[1], func(i: int) -> void:
		kept[1] = i
		fill.call())
	var ahead := trail.before_season()
	Press.make(on, Rect2(all.end.x - 370, all.end.y - 46, 118, 46), "Look (%d)" % BseRecruiting.LOOK if ahead else "Scout", func() -> void:
		if table.things.is_empty():
			return
		var man: Man = table.things[table.at]
		var one := world.race_of(man)
		if ahead:
			_done(on, trail.look(one), "%s: %d%% scouted. %d points left." % [man.full(), man.scouted, trail.looks_left()])
		else:
			var off := one.scouting > 0
			_done(on, trail.set_scouting(one, 0 if off else 2), "Your scouts %s %s." % ["leave" if off else "watch", man.full()]))
	Press.make(on, Rect2(all.end.x - 246, all.end.y - 46, 120, 46), "On / off board", func() -> void:
		if table.things.is_empty():
			return
		var man: Man = table.things[table.at]
		var one := world.race_of(man)
		var off := one.effort > 0 or one.listed
		_done(on, trail.put(one, not off), "%s is %s your board." % [man.full(), "off" if off else "on"]))
	Press.make(on, Rect2(all.end.x - 120, all.end.y - 46, 120, 46), "Recruit him", func() -> void:
		if not table.things.is_empty():
			open(on, table.things[table.at]), "main")
	var last: Variant = on.app.get_meta("row") if on.app.has_meta("row") else null
	fill.call()
	if last and table.things.has(last):
		table.pick(table.things.find(last))


# Pipelines

## The states: where this school has a name, and where the talent is.
static func states(on: Canvas) -> void:
	if _closed(on):
		return
	var look := on.look
	var trail := on.world.trail
	var me := on.club.id
	var all := Shared._space(on)
	var talent := {}
	var open_here := {}
	for one in trail.races:
		talent[one.region] = float(talent.get(one.region, 0.0)) + pow(one.stars, 2.0)
		if one.is_open() and one.stars >= 4:
			open_here[one.region] = int(open_here.get(one.region, 0)) + 1
	var list: Array = BseStates.ALL.keys().filter(func(state: String) -> bool: return talent.has(state) or state == trail.host.region_of(me))
	list.sort_custom(func(a: String, b: String) -> bool: return trail.road(me, a) > trail.road(me, b))
	var left := Rect2(all.position, Vector2(520, all.size.y))
	var right := Rect2(all.position.x + 532, all.position.y, all.size.x - 532, all.size.y)
	var at: Array = [list[0]]
	var most := 1.0
	for state: String in talent:
		most = maxf(most, talent[state])
	var map := on.sheet(right)
	map.paint(func(to: Canvas) -> void:
		var room := look.panel(to, Rect2(Vector2.ZERO, right.size), "Where the talent is", "Bigger is more talent, brighter is a better name")
		for state: String in BseStates.ALL:
			var spot := _on_map(state, Rect2(room.position, room.size - Vector2(0, 66)))
			var size := 9.0 + 15.0 * sqrt(float(talent.get(state, 0.0)) / most)
			var name_here := trail.road(me, state) / 100.0
			if state == at[0]:
				to.draw_circle(spot, size + 4, Color.WHITE, true, -1, true)
			elif state in trail.regions:
				to.draw_circle(spot, size + 3, Look.GOOD, true, -1, true)
			var fill := (Color("3a4049") if not look.light else Color("cfc5a8")).lerp(look.mark, clampf(name_here * 1.15, 0.0, 1.0))
			to.draw_circle(spot, size, fill, true, -1, true)
			look.say(to, Rect2(spot - Vector2(16, 10), Vector2(32, 20)), state, look.strong, 13, Color.BLACK if fill.get_luminance() > 0.45 else Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
	on.paint(func(to: Canvas) -> void: look.box_strip(to, left))
	var table := DataTable.make(on, Rect2(left.position + Vector2(8, 8), left.size - Vector2(16, 16)), [["State", 2.0, "strong", func(state: String) -> String: return BseStates.full(state)], ["Your name", 1.5, "text", func(state: String) -> String: return BseRecruiting.road_name(trail.road(me, state))], ["", 1.5, "share", func(state: String) -> float: return trail.road(me, state), func(state: String) -> float: return trail.road(me, state)], ["4 stars up", 1.0, "num", func(state: String) -> int: return open_here.get(state, 0), func(state: String) -> int: return open_here.get(state, 0)], ["Staff", 0.7, "badge", func(state: String) -> String: return "check" if state in trail.regions else ""]], list, Shared._row(on) - 6)
	var foot := on.sheet(Rect2(right.position + Vector2(14, right.size.y - 62), Vector2(right.size.x - 28, 50)))
	table.chosen.connect(func(state: String) -> void:
		at[0] = state
		on.app.set_meta("state", state)
		map.queue_redraw()
		foot.wipe()
		var works := state in trail.regions
		foot.paint(func(to: Canvas) -> void:
			look.say(to, Rect2(0, 0, 330, 26), BseStates.full(state), look.strong, _size(on, 20, 17), look.ink)
			look.say(to, Rect2(0, 25, 330, 24), "%s. %s" % [BseRecruiting.road_name(trail.road(me, state)), "Your staff works here." if works else "A better name helps every year."], look.label, _size(on, 16, 13), look.quiet))
		Press.make(foot, Rect2(foot.size.x - 320, 4, 320, 42), "Stop working here" if works else "Work this state (%d a week)" % BseRecruiting.REGION_WORK, func() -> void: _done(on, trail.toggle_region(state)), "plain" if works else "main"))
	table.pick(maxi(list.find(on.app.get_meta("state", "")), 0))


## About where a state is on a map of the country. Some of the small ones in the east make room for each other.
static func _on_map(state: String, room: Rect2) -> Vector2:
	const MOVED := {"AK": Vector2(0.04, 0.93), "HI": Vector2(0.13, 0.97), "DC": Vector2(0.90, 0.60), "DE": Vector2(0.95, 0.53), "VA": Vector2(0.835, 0.535), "NC": Vector2(0.825, 0.645), "SC": Vector2(0.80, 0.735), "GA": Vector2(0.745, 0.755), "MD": Vector2(0.885, 0.505), "NJ": Vector2(0.93, 0.44), "CT": Vector2(0.93, 0.35), "RI": Vector2(0.985, 0.37), "MA": Vector2(0.96, 0.27), "NH": Vector2(0.945, 0.17), "VT": Vector2(0.885, 0.13), "ME": Vector2(0.985, 0.08), "NY": Vector2(0.87, 0.28), "PA": Vector2(0.85, 0.39)}
	var spot: Vector2 = MOVED.get(state, Vector2.INF)
	if spot == Vector2.INF:
		var row: Array = BseStates.ALL[state]
		spot = Vector2((row[2] + 125.0) / 56.0, (49.5 - row[1]) / 23.5)
	return room.position + Vector2(24, 20) + spot * (room.size - Vector2(48, 40))


# Battles, news and classes

static func battles(on: Canvas) -> void:
	if _closed(on):
		return
	var look := on.look
	var world := on.world
	var trail := world.trail
	var all := Shared._space(on)
	var left := Rect2(all.position, Vector2(716, all.size.y))
	var hot := trail.races.filter(func(one: BseRace) -> bool: return (one.is_open() and one.stage >= BseRace.TOP_5 or one.wavers) and (one.place <= 60 or trail.mine(one)))
	var worth := func(one: BseRace) -> float: return (200.0 if trail.mine(one) else 0.0) + (100.0 if one.next_week or one.wavers else 0.0) - one.place * 0.5
	hot.sort_custom(func(a: BseRace, b: BseRace) -> bool: return worth.call(a) > worth.call(b))
	var men: Array = hot.map(func(one: BseRace) -> Man: return _desk(on).who(one))
	var nth := func(man: Man, i: int) -> Club:
		var first := trail.leaders(world.race_of(man), i + 1)
		return _desk(on).school(first[i]) if first.size() > i else null
	var room := all.size.x - 728.0
	on.paint(func(to: Canvas) -> void:
		look.panel(to, left, "The biggest battles", "Yours first")
		if men.is_empty():
			look.say(to, left, "The big names keep their lists open. Battles start when they cut them.", look.strong, _size(on, 18, 15), look.quiet, HORIZONTAL_ALIGNMENT_CENTER)
		var news := look.panel(to, Rect2(all.position.x + 728, all.position.y, room, all.size.y), "Recruiting news")
		var y := news.position.y
		if world.wire.is_empty():
			look.say(to, Rect2(news.position, Vector2(news.size.x, 30)), "Nothing yet.", look.label, _size(on, 18, 15), look.quiet)
		for row: Array in world.wire:
			var size := _size(on, 17, 14)
			var takes := maxf(look.body.get_multiline_string_size(row[1], HORIZONTAL_ALIGNMENT_LEFT, news.size.x - 44, size).y, 32.0)
			if y + takes > news.end.y + 4:
				break
			var there: Club = _desk(on).school(row[3])
			if there:
				Emblem.draw(to, there, Rect2(news.position.x, y, 32, 32))
			look.tell(to, Rect2(news.position.x + 44, y, news.size.x - 44, takes + 6), row[1], size, look.ink if there == on.club else look.ink.lerp(look.quiet, 0.45))
			y += takes + 10)
	if men.is_empty():
		return
	var table := DataTable.make(on, Rect2(left.position + Vector2(8, 42), left.size - Vector2(16, 50)), [["Player", 2.6, "man", func(man: Man) -> Man: return man], ["Plays", 0.8, "num", func(man: Man) -> String: return man.place], ["Stars", 1.4, "stars", func(man: Man) -> int: return man.stars], ["Ahead", 1.7, "club", func(man: Man) -> Club: return nth.call(man, 0)], ["Behind", 1.7, "club", func(man: Man) -> Club: return nth.call(man, 1)], ["When", 1.7, "text", func(man: Man) -> String: return "Wavers" if world.race_of(man).wavers else _stage(world, man)]], men, 44)
	table.lit = func(man: Man) -> bool: return trail.mine(world.race_of(man))
	table.opened.connect(func(man: Man) -> void: open(on, man))
	table.at = -1


static func classes(on: Canvas) -> void:
	if _closed(on):
		return
	var look := on.look
	var trail := on.world.trail
	var desk := _desk(on)
	var all := Shared._space(on)
	var ranking := trail.class_ranking().filter(func(row: Array) -> bool: return row[2] > 0)
	var left := Rect2(all.position, Vector2(700, all.size.y))
	var side := on.sheet(Rect2(all.position.x + 712, all.position.y, all.size.x - 712, all.size.y))
	on.paint(func(to: Canvas) -> void:
		look.box_strip(to, left)
		if ranking.is_empty():
			look.say(to, left, "Nobody has chosen a school yet.", look.strong, 18, look.quiet, HORIZONTAL_ALIGNMENT_CENTER))
	if ranking.is_empty():
		return
	var place := {}
	for i in ranking.size():
		place[ranking[i][0]] = i + 1
	var stars := func(row: Array, least: int) -> int: return trail.class_of(row[0]).filter(func(one: BseRace) -> bool: return one.stars >= least).size()
	var table := DataTable.make(on, Rect2(left.position + Vector2(8, 8), left.size - Vector2(16, 16)), [["Rank", 0.7, "bold", func(row: Array) -> int: return place[row[0]], func(row: Array) -> int: return -place[row[0]]], ["School", 3.0, "club", func(row: Array) -> Club: return desk.school(row[0])], ["Players", 0.9, "num", func(row: Array) -> int: return row[2], func(row: Array) -> int: return row[2]], ["5 stars", 0.9, "num", func(row: Array) -> int: return stars.call(row, 5), func(row: Array) -> int: return stars.call(row, 5)], ["4 stars up", 1.1, "num", func(row: Array) -> int: return stars.call(row, 4), func(row: Array) -> int: return stars.call(row, 4)], ["Known for", 2.4, "text", func(row: Array) -> String: return BseRecruiting.HABITS[BseRecruiting.habit(row[0])][0]]], ranking, Shared._row(on))
	table.lit = func(row: Array) -> bool: return row[0] == on.club.id
	table.chosen.connect(func(row: Array) -> void:
		side.wipe()
		var men: Array = trail.class_of(row[0]).map(func(one: BseRace) -> Man: return desk.who(one))
		men.sort_custom(func(a: Man, b: Man) -> bool: return a.rank < b.rank)
		side.paint(func(to: Canvas) -> void: look.panel(to, Rect2(Vector2.ZERO, side.size), desk.school(row[0]).city, "The number %d class" % place[row[0]]))
		var inside := DataTable.make(side, Rect2(8, 42, side.size.x - 16, side.size.y - 50), [["Rank", 0.7, "num", func(man: Man) -> int: return man.rank], ["Player", 2.6, "man", func(man: Man) -> Man: return man], ["Plays", 0.8, "num", func(man: Man) -> String: return man.place], ["Stars", 1.5, "stars", func(man: Man) -> int: return man.stars], ["From", 1.4, "text", func(man: Man) -> String: return BseStates.full(man.state)]], men, Shared._row(on) - 4)
		inside.at = -1
		inside.opened.connect(func(man: Man) -> void: open(on, man)))
	table.pick(maxi(int(place.get(on.club.id, 1)) - 1, 0))
