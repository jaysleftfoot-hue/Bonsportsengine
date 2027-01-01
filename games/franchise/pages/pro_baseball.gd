class_name ProBaseball
extends RefCounted
## What only pro baseball has: the frame around its pages, its home page, the list a section opens with and the title page,
## all in the style of the console baseball games of around 2010.


static func frame(on: Canvas) -> void:
	var look := on.look
	var club := on.club
	var app := on.app
	var world := on.world
	on.paint(func(to: Canvas) -> void:
		Look.shade(to, Rect2(0, 0, 1280, 58), Color("3b4450"), Color("0c1017"))
		Look.shade(to, Rect2(0, 0, 1280, 26), Color(1, 1, 1, 0.16), Color(1, 1, 1, 0.03))
		# The right half is a darker plate with the name of the page.
		Steel.shade(to, PackedVector2Array([Vector2(640, 0), Vector2(1280, 0), Vector2(1280, 58), Vector2(612, 58)]), Color("161c26"), Color("05070c"))
		to.draw_line(Vector2(640, 0), Vector2(612, 58), Steel.GLOW, 2.0, true)
		to.draw_line(Vector2(630, 0), Vector2(602, 58), Color(Steel.GLOW, 0.35), 3.0, true)
		Steel.beam(to, Vector2(0, 59), Vector2(1280, 59), Steel.GLOW, 1.8)
		Steel.crest(to, club, Rect2(22, 3, 64, 64))
		Steel.chrome(to, Rect2(100, 1, 490, 34), club.full().to_upper(), look.head_tilted, 31)
		look.say(to, Rect2(101, 33, 490, 22), "%s     %s     %s" % [club.record(), world.place_text(club), world.date_text(world.today, true) if world.phase in ["season", "playoffs"] else "Summer of %d" % world.year], look.label, 18, Color("c6d2e2"))
		var title: String = app.top_name() if not app.trail.is_empty() else (app.sections[app.section][2][app.page][0] if app.page >= 0 else app.sections[app.section][0])
		Steel.chrome(to, Rect2(660, 0, 496, 56), title.to_upper(), look.get("title"), 33, HORIZONTAL_ALIGNMENT_RIGHT, Steel.GOLD)
		# What the keys do.
		Look.shade(to, Rect2(0, 690, 1280, 30), Color("2b323d"), Color("080b10"))
		to.draw_line(Vector2(0, 690), Vector2(1280, 690), Color(Steel.GLOW, 0.8), 1.2)
		var x := 24.0
		for one: Array in [["1–%d" % app.sections.size(), "Section"], ["Q", ""], ["E", "Page"], ["Arrows", "Move"], ["Enter", "Open"], ["Esc", "Back"]]:
			x += Steel.key(to, Vector2(x, 696), one[0], one[1]) + (4.0 if one[1] == "" else 0.0)
		Steel.shade(to, PackedVector2Array([Vector2(1064, 690), Vector2(1280, 690), Vector2(1280, 720), Vector2(1050, 720)]), Color("3f93f5"), Color("0a2f86"))
		Steel.chrome(to, Rect2(1076, 690, 186, 30), "BON SPORTS", look.get("title"), 20, HORIZONTAL_ALIGNMENT_CENTER))
	Press.make(on, Rect2(22, 3, 64, 64), "All teams", app.choose_team, "bare").quiet_box = true
	Press.make(on, Rect2(1172, 11, 36, 36), "All teams", app.choose_team, "round", "team")
	Press.make(on, Rect2(1218, 11, 36, 36), "Save and leave", app.title, "round", "settings")
	for i in app.sections.size():
		var wide: float = 968.0 / app.sections.size()
		var tile := Press.make(on, Rect2(24 + i * wide, 613, wide - 6, 70), app.sections[i][0], func() -> void: app.enter(i), "tile", app.sections[i][1])
		tile.lit = i == app.section
	var playing: bool = world.phase in ["season", "playoffs"] and not world.drafting
	Press.make(on, Rect2(1000, 613, 160 if playing else 256, 44 if playing else 70), Season.button(world), app.play, "main")
	if playing and world.alive_now():
		Press.make(on, Rect2(1164, 613, 92, 44), "Watch", app.watch, "main")
	if playing:
		Press.make(on, Rect2(1000, 660, 256, 24), "Sim ahead", func() -> void: app.dive(Office.ahead, "Sim ahead"), "plain")
	if app.trail.is_empty() and app.names().size() > 1 and app.page >= 0:
		# The silver strip, with its keys at both ends.
		on.paint(func(to: Canvas) -> void:
			Steel.key(to, Vector2(98, 79), "Q")
			Steel.key(to, Vector2(1236, 79), "E"))
		on.tabs(Rect2(124, 72, 1106, 32), app.names(), app.page, func(i: int) -> void: app.go(app.section, i))
	elif not app.trail.is_empty():
		Press.make(on, Rect2(98, 72, 110, 32), "Back", app.back)


## A bright blue list: rows of [name, a few words, icon, what it does]. looks: told which row is looked at.
static func list(on: Canvas, place: Rect2, rows: Array, looks := Callable(), most := 62.0) -> void:
	var look := on.look
	var tall := minf(place.size.y / rows.size(), most)
	on.paint(func(to: Canvas) -> void:
		var all := Rect2(place.position, Vector2(place.size.x, tall * rows.size()))
		Look.shade(to, all, Color(0.05, 0.30, 0.80, 0.92), Color(0.02, 0.10, 0.36, 0.92))
		to.draw_rect(all.grow(1), Color("7fc8ff"), false, 1.6))
	for i in rows.size():
		var row: Array = rows[i]
		var press := MainMenu._own(on, Rect2(place.position + Vector2(0, i * tall), Vector2(place.size.x, tall)), row[0], row[3], func(to: Canvas, size: Vector2, hot: bool) -> void:
			if hot:
				Look.shade(to, Rect2(Vector2.ZERO, size), Color("ffffff"), Color("7fbcff"))
				Look.shade(to, Rect2(0, size.y * 0.48, size.x, size.y * 0.52), Color("9fd0ff"), Color("d8ecff"))
				Steel.beam(to, Vector2(0, 1), Vector2(size.x, 1), Color("9fe3ff"), 1.6)
				Steel.beam(to, Vector2(0, size.y - 1), Vector2(size.x, size.y - 1), Color("9fe3ff"), 1.6)
				to.draw_colored_polygon(PackedVector2Array([Vector2(size.x - 24, size.y / 2 - 8), Vector2(size.x - 12, size.y / 2), Vector2(size.x - 24, size.y / 2 + 8)]), Color("0a2f86"))
			else:
				Look.shade(to, Rect2(0, 0, size.x, size.y * 0.5), Color(1, 1, 1, 0.13), Color(1, 1, 1, 0.02))
				to.draw_line(Vector2(0, size.y - 1), Vector2(size.x, size.y - 1), Color(0.02, 0.08, 0.26, 0.9), 2.0)
			var ink := Color("06183f") if hot else Color.WHITE
			var side := minf(size.y - 14.0, 38.0)
			var box := Rect2(12, (size.y - side) / 2.0, side, side)
			Steel.shade(to, Steel.outline(box, Vector4.ONE * side * 0.26), Color("0a2f86") if hot else Color("0a1c46"), Color("04102c"))
			Steel.line(to, Steel.outline(box, Vector4.ONE * side * 0.26), Color("7fc8ff"), 1.3)
			Look.icon(to, row[2], box.grow(-side * 0.20), Steel.GOLD if hot else Color.WHITE)
			var left := side + 26.0
			if size.y >= 50.0 and str(row[1]) != "":
				look.say(to, Rect2(left, size.y / 2 - 23, size.x - left - 30, 26), (row[0] as String).to_upper(), look.head, 24, ink)
				look.say(to, Rect2(left, size.y / 2 + 2, size.x - left - 30, 19), row[1], look.label, 17, Color(ink, 0.85))
			else:
				look.say(to, Rect2(left, 0, size.x - left - 30, size.y), (row[0] as String).to_upper(), look.head, 24, ink), i)
		if looks.is_valid():
			press.mouse_entered.connect(looks.bind(i))
			press.focus_entered.connect(looks.bind(i))
		if i == 0:
			MainMenu._first(press)


## The silver bar over a list or a picture.
static func bar(to: CanvasItem, place: Rect2, words: String) -> void:
	Steel.plate(to, place, Steel.SILVER, Steel.DARK_SILVER, Vector4(0, 10, 0, 0), Color(0, 0, 0, 0.5))
	Look.worn().say(to, place.grow_individual(-16, 0, -16, 0), words.to_upper(), Look.worn().head, 22, Color("10141b"))


## A section: its pages in a blue list, and beside it what is new on the page that is looked at.
static func menu(on: Canvas) -> void:
	var app := on.app
	var pages: Array = app.sections[app.section][2]
	var facts: Array = pages.map(func(one: Array) -> Dictionary: return SectionFront.fact(on.world, one[0]))
	var right := Rect2(458, 78, 798, 526)
	on.paint(func(to: Canvas) -> void:
		bar(to, Rect2(24, 78, 420, 34), app.sections[app.section][0])
		Steel.glass(to, right, Vector4(0, 14, 0, 14), 0.80))
	var sheet := on.sheet(right)
	sheet.clip_contents = true
	var seen := [-1]
	var show := func(i: int) -> void:
		if seen[0] == i:
			return
		seen[0] = i
		sheet.wipe()
		_preview(sheet, on, pages[i][0], facts[i])
	var rows: Array = []
	for i in pages.size():
		var icon: String = {"man": "roster", "club": "team", "coach": "phone"}.get(["man", "club", "coach", ""].filter(func(key: String) -> bool: return key == "" or facts[i].get(key) != null)[0], str(facts[i].get("icon", "star")))
		rows.append([pages[i][0], facts[i]["words"], icon, func() -> void: app.go(app.section, i)])
	list(on, Rect2(24, 112, 420, 492), rows, show)
	show.call(0)


static func _preview(sheet: Canvas, on: Canvas, name: String, fact: Dictionary) -> void:
	var look := on.look
	var w := on.world
	var size := sheet.size
	var man: Man = fact.get("man")
	var club: Club = fact.get("club", man.club if man else null)
	var room := Rect2(0, 34, size.x, size.y - 34)
	var words: String = fact["words"]
	sheet.paint(func(to: Canvas) -> void:
		bar(to, Rect2(0, 0, size.x, 34), name)
		look.portrait(to, Rect2(330, 34, size.x - 330, 350), club if club else w.user)
		Look.shade(to, Rect2(330, 34, 180, 350), Color(0.02, 0.05, 0.12, 0.85), Color(0.02, 0.05, 0.12, 0.0), true))
	if fact.has("coach"):
		Person.coach(sheet, fact["coach"], w.user, Rect2(414, 46, 338, 338))
	elif man:
		Person.face(sheet, man, Rect2(414, 46, 338, 338), man.club)
	else:
		var photo := sheet.sheet(Rect2(330, 34, size.x - 330, 350))
		photo.clip_contents = true
		if not club:
			Motion.breathe(Person.make(photo, "star_%d" % int(fact.get("pose", 1)), w.user, Rect2(60, 8, 350, 478)), 1.02)
	sheet.sheet(Rect2(Vector2.ZERO, size)).paint(func(to: Canvas) -> void:
		to.draw_line(Vector2(330, 34), Vector2(330, 384), Color("7fc8ff"), 1.4)
		# On the left who it is about.
		var at := Vector2(20, 54)
		if man:
			look.say(to, Rect2(at, Vector2(300, 24)), ("#%d   " % man.number if man.club and man.number > 0 else "") + man.job_text(w.sport), look.label, 20, Steel.GOLD)
			Steel.chrome(to, Rect2(at + Vector2(0, 26), Vector2(300, 34)), man.first.to_upper(), look.head_tilted, 31)
			Steel.chrome(to, Rect2(at + Vector2(0, 56), Vector2(300, 52)), man.last.to_upper(), look.head_tilted, 50)
			look.say(to, Rect2(at + Vector2(0, 110), Vector2(300, 24)), "%s   %d lb   Age %d" % [man.tall(), man.weight, man.age], look.label, 19, Color("c6d2e2"))
			if man.club:
				Steel.crest(to, man.club, Rect2(at + Vector2(0, 150), Vector2(92, 92)))
				look.say(to, Rect2(at + Vector2(106, 158), Vector2(196, 30)), man.club.name.to_upper(), look.head, 25, Color.WHITE)
				look.say(to, Rect2(at + Vector2(106, 188), Vector2(196, 24)), man.club.record(), look.label, 20, Color("c6d2e2"))
		elif club:
			Steel.chrome(to, Rect2(at + Vector2(0, 26), Vector2(300, 34)), club.city.to_upper(), look.head_tilted, 31)
			Steel.chrome(to, Rect2(at + Vector2(0, 56), Vector2(300, 52)), club.name.to_upper(), look.head_tilted, 50)
			look.say(to, Rect2(at + Vector2(0, 110), Vector2(300, 24)), "%s   %s" % [club.record(), w.place_text(club)], look.label, 20, Color("c6d2e2"))
		elif fact.has("coach"):
			var coach: Dictionary = fact["coach"]
			look.say(to, Rect2(at, Vector2(300, 24)), Coaches.title(w, 0), look.label, 20, Steel.GOLD)
			Steel.chrome(to, Rect2(at + Vector2(0, 26), Vector2(300, 52)), str(coach.get("name", "")).to_upper(), look.head_tilted, 40)
			look.say(to, Rect2(at + Vector2(0, 84), Vector2(300, 24)), "Level %d" % BseCoachTree.level(coach), look.label, 20, Color("c6d2e2"))
		else:
			var box := Rect2(at + Vector2(0, 10), Vector2(120, 120))
			Steel.plate(to, box, Color("3f93f5"), Color("0a2f86"), Vector4.ONE * 30, Color("c4ecff"))
			Look.icon(to, fact.get("icon", "star"), box.grow(-28), Color.WHITE)
			Steel.chrome(to, Rect2(at + Vector2(0, 150), Vector2(300, 90)), name.to_upper(), look.head_tilted, 46)
		# Below the news, and his ratings if they are known.
		Steel.plate(to, Rect2(0, 384, size.x, 40), Color("3b4450"), Color("0c1017"), Vector4.ZERO, Color(1, 1, 1, 0.0))
		Steel.beam(to, Vector2(0, 384), Vector2(size.x, 384), Steel.GLOW, 1.6)
		look.say(to, Rect2(20, 384, size.x - 40, 40), words, look.strong, 20, Steel.YELLOW)
		if man and not Shared.hidden(w, man):
			look.overall(to, Rect2(20, 446, 190, 34), man.overall, 32)
			look.say(to, Rect2(20, 482, 190, 20), "Overall", look.label, 17, look.quiet)
			Steel.columns(to, Rect2(240, 434, size.x - 262, 86), Ballplayer.wheel(man).map(func(one: Array) -> Array: return [one[0], float(one[1]), one[1]]), 1.0, 15, 20)
		else:
			look.say(to, Rect2(20, 440, size.x - 40, 30), str(HELP.get(name, "Press Enter to open this page.")), look.body, 17, Color("c6d2e2")))


const HELP := {
	"Free agents": "Players without a club. What they ask for falls as the season goes on.",
	"Draft board": "The players of the next draft, and what your scouts think of them.",
	"The draft": "Every pick in July, on stage or in one list.",
	"Contracts": "Who is under contract, who goes to arbitration and who leaves.",
	"Budget": "What you can spend, and where it goes.",
	"Standings": "Every division, and who would make the playoffs today.",
	"Postseason": "The road to the title.",
	"Playoffs": "The road to the title.",
	"Leaders": "The best of the league in every number that counts.",
	"Advanced stats": "For everybody who wants to know it exactly.",
	"Awards": "Who was the best of the year, and who leads the race.",
	"Newspaper": "The front page, the big board and a mock draft.",
	"History": "Champions and award winners of the years before.",
	"Rosters and mods": "Put your own names, faces and logos into the game.",
}


static func home(on: Canvas) -> void:
	var look := on.look
	var club := on.club
	var world := on.world
	var game := world.next_game(club)
	if world.phase != "season" or game.is_empty() or world.drafting:
		Office.summer(on)
		return
	var shown := Networks.plan(world, game)
	# The star, standing in front of everything.
	var bats := club.lineup().map(func(one: Array) -> Man: return one[0])
	bats.sort_custom(func(a: Man, b: Man) -> bool: return a.overall > b.overall)
	var star: Man = bats[0]
	on.paint(func(to: Canvas) -> void: look.portrait(to, Rect2(850, 78, 406, 526), club))
	var photo := on.sheet(Rect2(850, 78, 406, 526))
	photo.clip_contents = true
	Motion.breathe(Person.make(photo, Person.batter(star), club, Rect2(-2, 2, 410, 548), 0.0), 1.025)
	on.paint(func(to: Canvas) -> void:
		var room := look.panel(to, Rect2(24, 78, 500, 246), "Next series", world.date_text(game["day"]))
		var sides := [game["away"], game["home"]]
		for i in 2:
			var one: Club = sides[i]
			var x := room.position.x + 8 + i * 262
			Steel.crest(to, one, Rect2(x + 52, room.position.y + 2, 106, 106))
			Steel.chrome(to, Rect2(x, room.position.y + 112, 212, 32), one.name.to_upper(), look.head_tilted, 29, HORIZONTAL_ALIGNMENT_CENTER)
			var arm: Man = one.fit("SP")[one.turn % one.fit("SP").size()]
			look.say(to, Rect2(x, room.position.y + 143, 212, 22), one.record(), look.head, 21, Steel.YELLOW, HORIZONTAL_ALIGNMENT_CENTER)
			look.say(to, Rect2(x, room.position.y + 168, 212, 22), "%s  %s  %s" % [arm.short(), arm.stats["W-L"], Shared.show(arm, "ERA")], look.label, 18, look.ink, HORIZONTAL_ALIGNMENT_CENTER)
		Steel.chrome(to, Rect2(room.position.x, room.position.y + 34, room.size.x, 44), "AT", look.get("title"), 32, HORIZONTAL_ALIGNMENT_CENTER, Steel.GOLD)
		FranchiseBug.sign_on(to, world.sport, shown["network"], Vector2(room.get_center().x, room.position.y + 98), 30)
		# Standings and what the team is good at.
		var up := look.panel(to, Rect2(536, 78, 302, 246), "%s %s" % [world.groups[club.group], club.division])
		var rows := world.table(club.group, club.division).slice(0, 5)
		for i in rows.size():
			var one: Club = rows[i]
			var line := Rect2(up.position + Vector2(0, i * 38), Vector2(up.size.x, 37))
			look.row(to, line, {"at": one == club, "focus": false, "over": false, "odd": i % 2 == 1, "lit": false})
			Emblem.draw(to, one, Rect2(line.position + Vector2(6, 3), Vector2(30, 30)))
			look.say(to, Rect2(line.position + Vector2(46, 0), Vector2(150, 36)), one.name, look.strong, 17, look.ink)
			look.say(to, Rect2(line.position + Vector2(150, 0), Vector2(118, 36)), one.record(), look.head, 20, Steel.YELLOW, HORIZONTAL_ALIGNMENT_RIGHT)
		var how := look.panel(to, Rect2(536, 334, 302, 270), "The team so far")
		var i := 0
		for line: Array in Baseball._marks(world, club):
			var y := how.position.y + i * 43 - 2
			look.say(to, Rect2(how.position.x, y, 190, 22), line[0], look.label, 18, look.quiet)
			look.say(to, Rect2(how.position.x, y, how.size.x, 22), "%s   %s" % [line[1], World.ordinal(line[2])] if world.cursor > 0 or line[0] == "Payroll" else "-", look.head, 20, look.ink, HORIZONTAL_ALIGNMENT_RIGHT)
			Steel.bar(to, Rect2(how.position.x, y + 25, how.size.x, 9), 1.0 - (line[2] - 1.0) / world.clubs.size() if world.cursor > 0 else 0.0)
			i += 1)
	# On your desk.
	on.paint(func(to: Canvas) -> void: look.panel(to, Rect2(24, 334, 500, 270), "On your desk"))
	var y := 374.0
	for note: Array in Shared.desk(on.world, club):
		var row := Press.make(on, Rect2(30, y, 488, 44), note[0], func() -> void: note[3].call(on.app), "bare")
		on.paint(func(to: Canvas) -> void:
			var box := Rect2(row.position + Vector2(8, 5), Vector2(34, 34))
			Steel.plate(to, box, Color("3f93f5"), Color("0a2f86"), Vector4.ONE * 9, Color("8fd2ff"))
			Look.icon(to, note[2], box.grow(-7), Color.WHITE)
			look.say(to, Rect2(row.position + Vector2(54, 3), Vector2(420, 21)), note[0], look.strong, 17, look.ink)
			look.say(to, Rect2(row.position + Vector2(54, 22), Vector2(420, 18)), note[1], look.body, 14, look.quiet))
		y += 45
	# Over the star's legs.
	var plate := on.sheet(Rect2(850, 462, 406, 142))
	plate.paint(func(to: Canvas) -> void:
		look.name_plate(to, Rect2(0, 0, 406, 142))
		look.say(to, Rect2(14, 4, 250, 20), "#%d   %s" % [star.number, Sport.long_name(world.sport, star.place)], look.label, 18, Steel.GOLD)
		Steel.chrome(to, Rect2(14, 20, 262, 36), star.full().to_upper(), look.head_tilted, 31)
		look.overall(to, Rect2(288, 10, 106, 28), star.overall, 27)
		look.say(to, Rect2(240, 36, 154, 20), "%s  %d HR  %d RBI" % [Shared.show(star, "AVG"), star.stats["HR"], star.stats["RBI"]], look.label, 17, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
		Steel.columns(to, Rect2(8, 62, 390, 78), Ballplayer.wheel(star).map(func(one: Array) -> Array: return [one[0], float(one[1]), one[1]]), 1.0, 14, 18))
	Press.make(on, Rect2(850, 462, 406, 142), star.full(), func() -> void: on.app.card(star), "bare")


## The first screen: the name in chrome, a blue list and a star in the light.
static func title(on: Canvas, club: Club, saves: Array, rows: Array) -> void:
	var look := on.look
	on.paint(func(to: Canvas) -> void:
		for i in 16:
			var turn := TAU * i / 16.0 + 0.1
			var from := Vector2(905, 330)
			to.draw_polygon(PackedVector2Array([from, from + Vector2.from_angle(turn) * 620.0, from + Vector2.from_angle(turn + 0.16) * 620.0]), PackedColorArray([Color(0.35, 0.70, 1.0, 0.34), Color(0.2, 0.5, 1.0, 0.0), Color(0.2, 0.5, 1.0, 0.0)]))
		Emblem.draw(to, club, Rect2(940, 40, 330, 330))
		to.draw_rect(Rect2(930, 30, 350, 350), Color(0.01, 0.04, 0.13, 0.55)))
	var photo := on.sheet(Rect2(560, 0, 720, 596))
	photo.clip_contents = true
	Motion.breathe(Person.make(photo, "star_0", club, Rect2(40, 20, 590, 805)), 1.03)
	on.paint(func(to: Canvas) -> void:
		# The plate with the name of the game.
		var name := Rect2(0, 40, 640, 142)
		Steel.shade(to, PackedVector2Array([name.position, Vector2(690, 40), Vector2(622, 182), Vector2(0, 182)]), Color("4b5667"), Color("0b0f17"))
		Steel.shade(to, PackedVector2Array([name.position, Vector2(690, 40), Vector2(658, 106), Vector2(0, 106)]), Color(1, 1, 1, 0.20), Color(1, 1, 1, 0.03))
		Steel.beam(to, Vector2(0, 183), Vector2(622, 183), Steel.GLOW, 2.2)
		Steel.beam(to, Vector2(622, 183), Vector2(690, 40), Steel.GLOW, 2.2)
		Steel.chrome(to, Rect2(40, 50, 560, 40), "BON SPORTS", look.get("title"), 34, HORIZONTAL_ALIGNMENT_LEFT, Steel.GOLD)
		Steel.chrome(to, Rect2(38, 86, 586, 76), "PRO BASEBALL", look.get("title"), 72)
		# Below him whose team it is.
		Steel.plate(to, Rect2(560, 596, 720, 94), Color("3b4450"), Color("080b11"), Vector4.ZERO, Color(1, 1, 1, 0.0))
		Steel.beam(to, Vector2(560, 596), Vector2(1280, 596), Steel.GLOW, 1.8)
		Steel.crest(to, club, Rect2(590, 580, 104, 104))
		look.say(to, Rect2(716, 602, 540, 24), "Your last franchise" if not saves.is_empty() else "In the spotlight", look.label, 19, Steel.GOLD)
		Steel.chrome(to, Rect2(716, 622, 540, 38), club.full().to_upper(), look.head_tilted, 37)
		look.say(to, Rect2(716, 660, 540, 24), "Season %d, %s" % [saves[0]["year"], saves[0]["record"]] if not saves.is_empty() else "Lead them to a title. Every game can be watched in 3D.", look.strong, 16, Color("c6d2e2"))
		Look.shade(to, Rect2(0, 690, 1280, 30), Color("2b323d"), Color("080b10"))
		var x := 24.0
		for one: Array in [["Arrows", "Move"], ["Enter", "Open"], ["Esc", "Back"]]:
			x += Steel.key(to, Vector2(x, 696), one[0], one[1]))
	list(on, Rect2(40, 214, 480, 460), rows, Callable(), 74.0)
