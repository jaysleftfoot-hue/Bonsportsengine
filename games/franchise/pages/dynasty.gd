class_name Dynasty
extends RefCounted
## What is around every page of college baseball, and its first page, the dynasty's home.


## The first page has the sections as a big menu, so it needs no row of buttons on top.
static func _is_home(on: Canvas) -> bool:
	var app := on.app
	return app.section == 0 and app.page == 0 and app.trail.is_empty() and on.world.phase == "season" and not on.world.next_game(on.club).is_empty()


## A black bar whose inner edge is an arc, with a silver line along it.
static func _arc(to: Canvas, from: float, edge: float, bulge: float) -> void:
	var look := to.look
	var points := PackedVector2Array()
	for i in 49:
		var x := i / 48.0
		points.append(Vector2(x * 1280.0, edge + bulge * sin(x * PI)))
	var whole := points.duplicate()
	whole.append(Vector2(1280, from))
	whole.append(Vector2(0, from))
	to.draw_colored_polygon(whole, Color("04060c"))
	to.draw_polyline(points, Color(0.25, 0.60, 0.85, 0.30), 9.0, true)
	to.draw_polyline(points, look.SILVER, 2.0, true)


static func frame(on: Canvas) -> void:
	var look := on.look
	var club := on.club
	var app := on.app
	var world := on.world
	var first := _is_home(on)
	var title: String = "Dynasty home" if app.section == 0 else (app.sections[app.section][0] if app.trail.is_empty() else "")
	on.paint(func(to: Canvas) -> void:
		_arc(to, 0, 44, 14)
		Emblem.draw(to, club, Rect2(24, 2, 40, 40))
		look.say(to, Rect2(74, 0, 330, 44), club.city, look.head, 24, Color.WHITE)
		look.say(to, Rect2(420, 2, 440, 50), title if title != "" else club.name, look.head, 27, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		look.say(to, Rect2(870, 0, 296, 44), world.date_text(world.today, true) if world.phase in ["season", "playoffs"] else "Summer of %d" % world.year, look.label, 19, look.quiet, HORIZONTAL_ALIGNMENT_RIGHT)
		_arc(to, 720, 681, -4)
		# The strip the scores run on.
		look.glass(to, Rect2(60, 654, 1130, 24), look.RED, look.RED_DARK, 2.0)
		to.draw_rect(Rect2(60, 653, 1130, 1.5), look.SILVER)
		to.draw_colored_polygon(PackedVector2Array([Vector2(1172, 652), Vector2(1280, 652), Vector2(1280, 680), Vector2(1158, 680)]), Color("eef2f8"))
		look.say(to, Rect2(1174, 652, 96, 28), "BonSports", look.head, 19, look.RED, HORIZONTAL_ALIGNMENT_CENTER)
		look.say(to, Rect2(700, 684, 556, 34), "1–%d Section   Q / E Page   Enter Open   Esc Back" % app.sections.size(), look.label, 17, look.quiet, HORIZONTAL_ALIGNMENT_RIGHT)
		look.say(to, Rect2(96, 684, 560, 34), "%s%s   %s" % ["#%d   " % club.rank if club.rank else "", club.record(), world.place_text(club)], look.label, 18, look.ink))
	Ticker.make(on, Rect2(88, 654, 1072, 24), _scores(world))
	on.sheet(Rect2(0, 0, 1280, 720)).paint(func(to: Canvas) -> void:
		to.draw_circle(Vector2(54, 684), 30, Color("04060c"), true, -1, true)
		to.draw_circle(Vector2(54, 684), 28, look.SILVER, true, -1, true)
		to.draw_circle(Vector2(54, 684), 25, look.RED, true, -1, true)
		look.star(to, Vector2(54, 672), 7, Color.WHITE)
		look.say(to, Rect2(28, 678, 52, 22), "Bon", look.head, 23, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
	Press.make(on, Rect2(18, 0, 390, 44), "All teams", app.choose_team, "bare")
	Press.make(on, Rect2(1178, 5, 34, 34), "All teams", app.choose_team, "round", "team")
	Press.make(on, Rect2(1222, 5, 34, 34), "Save and leave", app.title, "round", "settings")
	if first:
		return
	var step := minf(148.0, 850.0 / app.sections.size())
	for i in app.sections.size():
		var tab := Press.make(on, Rect2(24 + i * step, 66, step - 6, 34), app.sections[i][0], func() -> void: app.enter(i), "tab")
		tab.lit = i == app.section
	if world.phase in ["season", "playoffs"]:
		Press.make(on, Rect2(880, 67, 126, 32), "Sim ahead", func() -> void: app.dive(Office.ahead, "Sim ahead"), "plain")
	var seen := world.sport == Sport.BASEBALL and world.alive_now()
	Press.make(on, Rect2(1016, 65, 156 if seen else 240, 36), Season.button(world), app.play, "main")
	if seen:
		Press.make(on, Rect2(1176, 65, 80, 36), "Watch", app.watch, "main")
	if app.trail.is_empty() and app.names().size() > 1 and app.page >= 0:
		on.tabs(Rect2(24, 111, 1232, 32), app.names(), app.page, func(i: int) -> void: app.go(app.section, i))
	elif not app.trail.is_empty():
		Press.make(on, Rect2(24, 111, 110, 32), "Back", app.back)


## The latest scores: ranked teams first, then our conference, then the rest.
static func _scores(world: World) -> Array:
	var last := -1
	for game: Dictionary in world.games:
		if game["played"]:
			last = maxi(last, game["day"])
	if last < 0:
		return ["Opening day is here", "%d schools, one trophy" % world.clubs.size(), "The %s are ready to play" % world.user.full()]
	var list := world.games.filter(func(game: Dictionary) -> bool: return game["played"] and int(game["day"]) == last)
	var weight := func(game: Dictionary) -> int:
		var best := 200
		for one: Club in [game["home"], game["away"]]:
			best = mini(best, 0 if one == world.user else (one.rank if one.rank else (60 if one.group == world.user.group else 200)))
		return best
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return weight.call(a) < weight.call(b))
	var words: Array = ["Scores from %s" % world.date_text(last)]
	for game: Dictionary in list.slice(0, 24):
		var sides: Array = [[game["away"], int(game["away_score"])], [game["home"], int(game["home_score"])]]
		if sides[1][1] > sides[0][1]:
			sides.reverse()
		words.append("%s%s %d, %s%s %d" % ["#%d " % sides[0][0].rank if sides[0][0].rank else "", sides[0][0].city, sides[0][1], "#%d " % sides[1][0].rank if sides[1][0].rank else "", sides[1][0].city, sides[1][1]])
	return words


## The four things a team can be good at, as grades.
static func _grades(club: Club) -> Array:
	var bats := club.lineup().map(func(one: Array) -> Man: return one[0])
	var of := func(men: Array, names: Array) -> float:
		var sum := 0.0
		for man: Man in men:
			for name: String in names:
				sum += float(man.ratings.get(name, 60))
		return sum / maxf(men.size() * names.size(), 1)
	return [["Pitching", Man.grade(club.defense)], ["Hitting", Man.grade(club.offense)],
		["Fielding", Man.grade(of.call(bats, ["Fielding"]))], ["Speed", Man.grade(of.call(bats, ["Speed"]) + 8)]]


static func home(on: Canvas) -> void:
	var look := on.look
	var club := on.club
	var world := on.world
	var app := on.app
	if not _is_home(on):
		Office.summer(on)
		return
	# This page has no buttons above it, so it starts higher.
	on.position.y = 0.0
	var game := world.next_game(club)
	var shown := Networks.plan(world, game)
	var bats := club.lineup().map(func(one: Array) -> Man: return one[0])
	bats.sort_custom(func(a: Man, b: Man) -> bool: return a.overall > b.overall)
	var star: Man = bats[0]
	# The best hitter, large, behind everything.
	var photo := on.sheet(Rect2(740, 46, 540, 607))
	photo.clip_contents = true
	Motion.breathe(Person.make(photo, "star_0", club, Rect2(-8, 8, 540, 736), 0.0), 1.025)
	on.sheet(Rect2(0, 0, 1280, 720)).paint(func(to: Canvas) -> void:
		# The date.
		look.glass(to, Rect2(40, 74, 420, 34), look.RED, look.RED_DARK, 7.0)
		look.rim(to, Rect2(40, 74, 420, 34))
		look.star(to, Vector2(59, 91), 9, Color.WHITE)
		look.say(to, Rect2(78, 74, 376, 34), world.date_text(world.today, true), look.head, 24, Color.WHITE)
		# The school: its city on silver, its name on its own color, and where it stands.
		var plate := Rect2(40, 118, 700, 138)
		look.glass(to, Rect2(plate.position + Vector2(3, 5), plate.size), Color(0, 0, 0.03, 0.4), Color(0, 0, 0.03, 0.4))
		look.glass(to, plate, look.BLUE, look.BLUE_DARK)
		look.glass(to, Rect2(40, 118, 700, 40), Color("f3f6fa"), Color("a9b4c4"), 7.0, false, "top")
		look.glass(to, Rect2(40, 158, 700, 36), look.deep.lightened(0.10), look.deep.darkened(0.30), 0.01)
		to.draw_rect(Rect2(40, 194, 700, 1.5), look.SILVER)
		look.rim(to, plate)
		Emblem.draw(to, club, Rect2(52, 112, 150, 150))
		look.say(to, Rect2(216, 118, 510, 40), club.city, look.head, 32, Color("131a28"), HORIZONTAL_ALIGNMENT_CENTER)
		look.say(to, Rect2(216, 158, 510, 36), club.name, look.head, 27, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		look.say(to, Rect2(216, 197, 120, 28), "Prestige", look.label, 19, look.ink)
		look.star_row(to, Vector2(310, 211), clampi(roundi((club.level - 45.0) / 10.0), 1, 5), 17, look.GOLD)
		look.say(to, Rect2(216, 225, 260, 28), world.groups[club.group], look.label, 19, look.quiet)
		for one: Array in [[197, "Conference standing", World.ordinal(world.table(club.group, club.division).find(club) + 1)], [225, "National rank", str(club.rank) if club.rank else "None"]]:
			look.say(to, Rect2(476, one[0], 180, 28), one[1], look.label, 19, look.ink)
			look.say(to, Rect2(640, one[0], 88, 28), one[2], look.head, 21, look.GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
		# How good the team is, next to the one it meets.
		var box := Rect2(392, 270, 348, 210)
		look.panel(to, box, "Record", club.record())
		var foe: Club = game["home"] if game["home"] != club else game["away"]
		var rows: Array = [[club.city, _grades(club)], [foe.city, _grades(foe)]]
		for i in 4:
			look.say(to, Rect2(494 + i * 60, 308, 58, 24), rows[0][1][i][0], look.label, 15, look.quiet, HORIZONTAL_ALIGNMENT_CENTER)
		for k in 2:
			var y := 332.0 + k * 38
			look.say(to, Rect2(404, y, 90, 36), rows[k][0], look.head, 18, look.ink if k == 0 else look.quiet)
			for i in 4:
				look.say(to, Rect2(494 + i * 60, y, 58, 36), rows[k][1][i][1], look.head, 25, look.GOLD if k == 0 else look.ink, HORIZONTAL_ALIGNMENT_CENTER)
		look.glass(to, Rect2(393, 412, 346, 30), look.RED, look.RED_DARK, 0.01)
		look.say(to, Rect2(404, 412, 326, 30), "Next game", look.head, 20, Color.WHITE)
		look.say(to, Rect2(404, 412, 326, 30), world.date_text(game["day"]), look.label, 18, look.GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
		FranchiseBug.sign_on(to, world.sport, shown["network"], Vector2(566, 427), 24)
		Emblem.draw(to, foe, Rect2(402, 445, 32, 32))
		look.say(to, Rect2(442, 443, 290, 36), "%s %s%s" % ["vs" if game["home"] == club else "at", "#%d " % foe.rank if foe.rank else "", foe.full()], look.head, 21, look.ink))
	# The big menu.
	var under := ["", "%d players" % club.men.size(), "%d on your board" % world.trail.board().size() if world.trail else "", "Top 25 and stats", "Day by day"]
	for i in range(1, app.sections.size()):
		Press.make(on, Rect2(40, 270 + (i - 1) * 42, 336, 37), app.sections[i][0], func() -> void: app.enter(i), "line").under = under[i] if i < under.size() else ""
	Press.make(on, Rect2(40, 438, 336, 37), "Sim ahead", func() -> void: app.dive(Office.ahead, "Sim ahead"), "line").under = "A week, a month, more"
	var seen := world.sport == Sport.BASEBALL and world.alive_now()
	var go := Press.make(on, Rect2(40, 488, 206 if seen else 336, 48), Season.button(world), app.play, "main")
	if seen:
		Press.make(on, Rect2(252, 488, 124, 48), "Watch", app.watch, "main")
	(func() -> void:
		if is_instance_valid(go) and go.is_inside_tree():
			go.grab_focus()).call_deferred()
	# What wants an answer.
	var notes := Shared.desk(world, club).slice(0, 3)
	on.sheet(Rect2(0, 0, 1280, 720)).paint(func(to: Canvas) -> void: look.panel(to, Rect2(392, 490, 864, 152), "Inbox", "%d messages" % notes.size()))
	for i in notes.size():
		var note: Array = notes[i]
		var row := Press.make(on, Rect2(396, 525 + i * 38, 856, 36), note[0], func() -> void: note[3].call(app), "bare")
		on.sheet(Rect2(0, 0, 1280, 720)).paint(func(to: Canvas) -> void:
			Look.icon(to, note[2], Rect2(row.position + Vector2(10, 8), Vector2(20, 20)), look.GOLD)
			look.say(to, Rect2(row.position + Vector2(40, 0), Vector2(370, 36)), note[0], look.head, 19, look.ink)
			look.say(to, Rect2(row.position + Vector2(424, 0), Vector2(422, 36)), note[1], look.label, 17, look.quiet))
	# Who that is in the picture.
	on.sheet(Rect2(0, 0, 1280, 720)).paint(func(to: Canvas) -> void:
		look.glass(to, Rect2(990, 414, 266, 62), Color(look.BLUE, 0.93), Color(look.BLUE_DARK, 0.93))
		look.rim(to, Rect2(990, 414, 266, 62))
		look.say(to, Rect2(1004, 416, 190, 32), star.full(), look.head, 22, Color.WHITE)
		look.overall(to, Rect2(1206, 422, 40, 28), star.overall, 21)
		look.say(to, Rect2(1004, 446, 242, 26), "%s   %s   %d HR" % [star.place, Shared.show(star, "AVG"), int(star.stats["HR"])], look.label, 18, look.GOLD))
	Press.make(on, Rect2(990, 414, 266, 62), star.full(), func() -> void: app.card(star), "bare")
