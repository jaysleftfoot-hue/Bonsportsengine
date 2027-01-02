class_name Basketball
extends RefCounted
## The basketball pages and the frame around them: big cut-out players, leaning capitals and the team's color, as on a 2K menu.

## Where the number goes on each full-size picture: left, top, right and bottom, from 0 to 1.
static var _spots: Array = []


## A full-size player with his number on his chest. The place should be 11 wide to 15 high.
static func star(on: Canvas, man: Man, place: Rect2, club: Club, fade := 0.0) -> void:
	if _spots.is_empty():
		_spots = JSON.parse_string(FileAccess.get_file_as_string("res://assets/basketball/pro/faces/numbers.json"))
	Person.make(on, "star_%02d" % man.face, club, place, fade)
	if club == null or man.number < 0:
		return
	var spot: Array = _spots[man.face % _spots.size()]
	on.sheet(place).paint(func(to: Canvas) -> void:
		var room := Rect2(Vector2(spot[0], spot[1]) * place.size, Vector2(spot[2] - spot[0], spot[3] - spot[1]) * place.size)
		var font := on.look.head
		var words := str(man.number)
		var size := roundi(room.size.y * 1.12)
		while size > 8 and font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > room.size.x:
			size -= 1
		var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var ink := club.secondary if Look.contrast(club.secondary, club.primary) > 2.6 else Color("f1f0ec")
		var at := Vector2(room.get_center().x - wide / 2.0, room.get_center().y + size * 0.35)
		to.draw_string_outline(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, maxi(2, size / 9), club.primary.darkened(0.55))
		to.draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, ink.darkened(0.08)))


static func _color(club: Club) -> Color:
	return Look.light_enough(club.primary if club.primary.get_luminance() > 0.12 else club.secondary, 2.4)


static func frame(on: Canvas) -> void:
	var look := on.look
	var club := on.club
	var app := on.app
	var world := on.world
	on.paint(func(to: Canvas) -> void:
		to.draw_rect(Rect2(0, 0, 1280, 52), Color(0.012, 0.012, 0.016, 0.94))
		to.draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(92, 0), Vector2(74, 52), Vector2(0, 52)]), look.deep)
		Emblem.draw(to, club, Rect2(18, 3, 46, 46))
		look.say(to, Rect2(880, 1, 276, 26), club.full().to_upper(), look.head_tilted, 16, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
		look.say(to, Rect2(880, 23, 276, 22), "%s  ·  %s" % [club.record(), world.date_text(world.today) if world.phase == "season" else ("Playoffs" if world.phase == "playoffs" else "Summer")], look.label, 14, look.quiet, HORIZONTAL_ALIGNMENT_RIGHT)
		# The scores along the bottom.
		to.draw_rect(Rect2(0, 690, 1280, 30), Color(0.012, 0.012, 0.016, 0.94))
		to.draw_colored_polygon(PackedVector2Array([Vector2(0, 690), Vector2(120, 690), Vector2(110, 720), Vector2(0, 720)]), look.deep)
		look.say(to, Rect2(24, 690, 84, 30), "SCORES", look.head_tilted, 15, Color.WHITE)
		var done := world.games.slice(maxi(world.cursor - 5, 0), world.cursor)
		if done.is_empty():
			look.say(to, Rect2(134, 690, 600, 30), "No games played yet", look.label, 14, look.quiet)
		for i in done.size():
			var game: Dictionary = done[i]
			var x := 134 + i * 158
			var home_won: bool = game["home_score"] > game["away_score"]
			look.say(to, Rect2(x, 690, 78, 30), "%s %d" % [game["away"].id, game["away_score"]], look.strong, 14, look.quiet if home_won else look.ink)
			look.say(to, Rect2(x + 74, 690, 78, 30), "%s %d" % [game["home"].id, game["home_score"]], look.strong, 14, look.ink if home_won else look.quiet)
		look.say(to, Rect2(930, 690, 326, 30), "1–%d Tabs    Q / E Page    Esc Back" % app.sections.size(), look.label, 13, look.quiet, HORIZONTAL_ALIGNMENT_RIGHT))
	Press.make(on, Rect2(8, 1, 66, 50), "All teams", app.choose_team, "bare")
	Press.make(on, Rect2(1172, 9, 34, 34), "All teams", app.choose_team, "round", "team")
	Press.make(on, Rect2(1216, 9, 34, 34), "Save and leave", app.title, "round", "settings")
	for i in app.sections.size():
		var tab := Press.make(on, Rect2(100 + i * 138, 0, 134, 52), app.sections[i][0].to_upper(), func() -> void: app.enter(i), "tab")
		tab.lit = i == app.section
	if app.trail.is_empty() and app.names().size() > 1 and app.page >= 0:
		on.tabs(Rect2(24, 60, minf(app.names().size() * 170.0, 876), 34), app.names(), app.page, func(i: int) -> void: app.go(app.section, i))
	elif not app.trail.is_empty():
		Press.make(on, Rect2(24, 60, 110, 34), "Back", app.back)
	if app.section != 0 or not app.trail.is_empty() or world.phase != "season":
		var can_watch := world.alive_now()
		Press.make(on, Rect2(1032, 60, 148 if can_watch else 224, 34), Season.button(world), app.play, "main")
		if can_watch:
			Press.make(on, Rect2(1184, 60, 72, 34), "Watch", app.watch, "main")
		if world.phase in ["season", "playoffs"]:
			Press.make(on, Rect2(912, 60, 114, 34), "Sim ahead", func() -> void: app.dive(Office.ahead, "Sim ahead"), "plain")


static func home(on: Canvas) -> void:
	var look := on.look
	var world := on.world
	var club := on.club
	var app := on.app
	var game := world.next_game(club)
	if world.phase != "season" or game.is_empty():
		Office.summer(on)
		return
	var hero := club.best()
	var shown := Networks.plan(world, game)
	# The star of the team, in front of its letters.
	on.paint(func(to: Canvas) -> void:
		look.say(to, Rect2(396, 80, 480, 330), club.id, look.head_tilted, 264, Color(look.mark, 0.20), HORIZONTAL_ALIGNMENT_CENTER))
	var stage := on.sheet(Rect2(420, 68, 440, 600))
	star(stage, hero, Rect2(0, 0, 440, 600), club, 0.4)
	Motion.breathe(stage, 1.02)
	# The next game.
	on.paint(func(to: Canvas) -> void:
		var cup: String = game.get("cup", "")
		var room := look.panel(to, Rect2(24, 66, 380, 266), "Bon Cup" if cup not in ["", "play-in"] else ("Play-in" if cup == "play-in" else "Next game"), world.date_text(game["day"]))
		var sides: Array[Club] = [game["away"], game["home"]]
		for i in 2:
			var one := sides[i]
			var x := room.position.x + i * 202
			Emblem.draw(to, one, Rect2(x + 22, room.position.y - 2, 106, 106))
			look.say(to, Rect2(x - 6, room.position.y + 104, 162, 26), one.name.to_upper(), look.head_tilted, 19, look.ink, HORIZONTAL_ALIGNMENT_CENTER)
			look.say(to, Rect2(x - 6, room.position.y + 128, 162, 22), "%s   %d OVR" % [one.record(), one.overall], look.label, 15, look.quiet, HORIZONTAL_ALIGNMENT_CENTER)
		look.say(to, Rect2(room.position.x, room.position.y + 30, room.size.x, 44), "AT", look.head_tilted, 28, look.quiet, HORIZONTAL_ALIGNMENT_CENTER)
		FranchiseBug.sign_on(to, world.sport, shown["network"], Vector2(room.get_center().x, room.position.y + 84), 26))
	Press.make(on, Rect2(36, 268, 160, 52), Season.button(world), app.play, "main")
	Press.make(on, Rect2(202, 268, 88, 52), "Watch", app.watch, "main")
	Press.make(on, Rect2(296, 268, 96, 52), "Sim ahead", func() -> void: app.dive(Office.ahead, "Sim ahead"), "plain")
	# What wants an answer.
	on.paint(func(to: Canvas) -> void: look.panel(to, Rect2(24, 342, 380, 334), "On your desk"))
	var notes := Shared.desk(world, club)
	for i in notes.size():
		var note: Array = notes[i]
		var row := Rect2(30, 384 + i * 57, 368, 54)
		on.paint(func(to: Canvas) -> void:
			to.draw_rect(row, look.stripe)
			Look.icon(to, note[2], Rect2(row.position + Vector2(12, 15), Vector2(24, 24)), look.mark)
			look.say(to, Rect2(row.position + Vector2(48, 6), Vector2(312, 22)), note[0], look.strong, 15, look.ink)
			look.say(to, Rect2(row.position + Vector2(48, 28), Vector2(312, 20)), note[1], look.body, 13, look.quiet))
		Press.make(on, row, note[0], func() -> void: note[3].call(app), "bare")
	# Over his legs.
	var plate := Rect2(416, 566, 448, 110)
	on.sheet(plate).paint(func(to: Canvas) -> void:
		look.fill(to, Rect2(Vector2.ZERO, plate.size), Color(0.02, 0.02, 0.026, 0.94))
		to.draw_colored_polygon(PackedVector2Array([Vector2(0, 6), Vector2(8, 0), Vector2(100, 0), Vector2(76, 110), Vector2(8, 110), Vector2(0, 104)]), look.deep)
		look.say(to, Rect2(4, 14, 82, 56), str(hero.overall), look.head_tilted, 48, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		look.say(to, Rect2(2, 70, 76, 24), "OVERALL", look.label, 13, Color(1, 1, 1, 0.85), HORIZONTAL_ALIGNMENT_CENTER)
		look.say(to, Rect2(112, 8, 326, 34), hero.full().to_upper(), look.head_tilted, 25, look.ink)
		look.say(to, Rect2(112, 38, 326, 22), "%s  ·  %s" % [Sport.long_name(world.sport, hero.place), Hoops.style(hero)], look.label, 15, look.mark)
		for i in 4:
			var key: String = ["PTS", "REB", "AST", "FG%"][i]
			look.say(to, Rect2(112 + i * 82, 62, 78, 26), Shared.show(hero, key), look.head, 21, look.ink)
			look.say(to, Rect2(112 + i * 82, 86, 78, 18), ["points", "rebounds", "assists", "shooting"][i], look.label, 13, look.quiet))
	Press.make(on, plate, hero.full(), func() -> void: app.card(hero), "bare")
	# The conference around you.
	var table := world.table(club.group)
	var spot := table.find(club)
	var from := clampi(spot - 3, 0, 8)
	on.paint(func(to: Canvas) -> void:
		var room := look.panel(to, Rect2(876, 66, 380, 290), world.groups[club.group], world.place_text(club).get_slice(" ", 0))
		for i in 7:
			var one := table[from + i]
			var line := Rect2(room.position + Vector2(-6, i * 34.5), Vector2(room.size.x + 12, 32))
			to.draw_rect(line, look.deep if one == club else look.stripe)
			look.say(to, Rect2(line.position + Vector2(8, 0), Vector2(26, 32)), str(from + i + 1), look.strong, 15, look.ink if one == club else look.quiet)
			Emblem.draw(to, one, Rect2(line.position + Vector2(38, 2), Vector2(28, 28)))
			look.say(to, Rect2(line.position + Vector2(76, 0), Vector2(180, 32)), one.name, look.strong, 15, look.ink)
			look.say(to, Rect2(line.position + Vector2(200, 0), Vector2(94, 32)), one.record(), look.head, 16, look.ink, HORIZONTAL_ALIGNMENT_RIGHT)
			look.say(to, Rect2(line.position + Vector2(300, 0), Vector2(54, 32)), one.streak(), look.label, 15, look.quiet, HORIZONTAL_ALIGNMENT_RIGHT))
	Press.make(on, Rect2(876, 66, 380, 290), "Standings", func() -> void: app.visit("Standings"), "bare")
	# Your own leaders.
	on.paint(func(to: Canvas) -> void: look.panel(to, Rect2(876, 366, 380, 310), "Team leaders"))
	for i in 3:
		var key: String = ["PTS", "REB", "AST"][i]
		var men := club.men.duplicate()
		men.sort_custom(func(a: Man, b: Man) -> bool: return float(a.stats.get(key, 0)) * 100 + a.overall > float(b.stats.get(key, 0)) * 100 + b.overall)
		var man: Man = men[0]
		var line := Rect2(882, 408 + i * 87, 368, 84)
		on.paint(func(to: Canvas) -> void:
			to.draw_rect(line, look.stripe)
			look.say(to, Rect2(line.position + Vector2(92, 14), Vector2(170, 26)), man.full(), look.strong, 16, look.ink)
			look.say(to, Rect2(line.position + Vector2(92, 40), Vector2(170, 22)), "%s   #%d" % [Sport.long_name(world.sport, man.place), man.number], look.label, 14, look.quiet)
			look.say(to, Rect2(line.position + Vector2(262, 12), Vector2(94, 36)), Shared.show(man, key), look.head_tilted, 29, look.ink, HORIZONTAL_ALIGNMENT_RIGHT)
			look.say(to, Rect2(line.position + Vector2(262, 48), Vector2(94, 20)), ["points", "rebounds", "assists"][i], look.label, 13, look.quiet, HORIZONTAL_ALIGNMENT_RIGHT))
		Person.face(on, man, Rect2(line.position + Vector2(6, 0), Vector2(76, 84)))
		Press.make(on, line, man.full(), func() -> void: app.card(man), "bare")


## Who plays, and for how long: a column for every position, the starter on top.
static func rotation(on: Canvas) -> void:
	var look := on.look
	var world := on.world
	var club := on.club
	var sheet := on.sheet(Rect2(24, 104, 1232, 572))
	var chosen: Array = [club.best()]
	var build := [Callable()]
	build[0] = func() -> void:
		sheet.wipe()
		var plan := Hoops.rotation(club)
		var mine := -1
		for i in 5:
			var rows: Array = plan[i]
			var x := i * 248.0
			for k in rows.size():
				var man: Man = rows[k][0]
				var lit: bool = man == chosen[0]
				if lit and mine < 0:
					mine = i
				var place := Rect2(x, 0, 240, 296) if k == 0 else Rect2(x, 304 + (k - 1) * 88, 240, 80)
				if k == 0:
					sheet.paint(func(to: Canvas) -> void:
						look.fill(to, place, look.box)
						look.say(to, Rect2(place.position + Vector2(0, 20), Vector2(240, 170)), Hoops.PLACES[i], look.head_tilted, 128, Color(look.mark, 0.22), HORIZONTAL_ALIGNMENT_CENTER))
					var window := sheet.sheet(place)
					window.clip_contents = true
					star(window, man, Rect2(8, 4, 224, 305), club)
					window.sheet(Rect2(0, 212, 240, 84)).paint(func(to: Canvas) -> void:
						to.draw_rect(Rect2(0, 0, 240, 84), Color(0.02, 0.02, 0.026, 0.93))
						to.draw_rect(Rect2(0, 0, 240, 3), look.mark if lit else _color(club))
						look.say(to, Rect2(12, 6, 170, 28), man.last.to_upper(), look.head_tilted, 20, look.ink)
						look.say(to, Rect2(12, 32, 190, 20), Hoops.style(man), look.label, 14, look.quiet)
						look.overall(to, Rect2(190, 10, 40, 28), man.overall, 18)
						Look.bar(to, Rect2(12, 62, 150, 8), rows[k][1] / 48.0, look.mark)
						look.say(to, Rect2(168, 54, 62, 24), "%d min" % roundi(rows[k][1]), look.strong, 15, look.ink, HORIZONTAL_ALIGNMENT_RIGHT))
				else:
					sheet.paint(func(to: Canvas) -> void:
						look.fill(to, place, look.box)
						look.say(to, Rect2(place.position + Vector2(72, 8), Vector2(118, 24)), man.last, look.strong, 16, look.ink)
						look.say(to, Rect2(place.position + Vector2(72, 30), Vector2(118, 18)), "%s%s" % [man.place, ", fills in" if man.place != Hoops.PLACES[i] else ""], look.label, 13, look.quiet)
						look.overall(to, Rect2(place.position + Vector2(192, 10), Vector2(38, 25)), man.overall, 16)
						Look.bar(to, Rect2(place.position + Vector2(72, 58), Vector2(92, 7)), rows[k][1] / 48.0, look.mark)
						look.say(to, Rect2(place.position + Vector2(168, 49), Vector2(62, 24)), "%d min" % roundi(rows[k][1]), look.strong, 14, look.ink, HORIZONTAL_ALIGNMENT_RIGHT))
					Person.face(sheet, man, Rect2(place.position + Vector2(4, 6), Vector2(64, 74)))
				Press.make(sheet, place, man.full(), func() -> void:
					chosen[0] = man
					build[0].call(), "bare")
				if lit:
					sheet.sheet(place).paint(func(to: Canvas) -> void: to.draw_rect(Rect2(Vector2.ZERO, place.size), look.mark, false, 3))
		# The man chosen, and what you can do.
		var man: Man = chosen[0]
		sheet.paint(func(to: Canvas) -> void:
			look.fill(to, Rect2(0, 484, 1232, 88), look.box)
			look.say(to, Rect2(92, 494, 300, 32), man.full().to_upper(), look.head_tilted, 21, look.ink)
			look.say(to, Rect2(92, 526, 300, 22), "%s%s%s" % [Sport.long_name(world.sport, man.place), ", also %s" % man.also if man.also != "" else "", ", hurt" if man.weeks_out > 0 else ""], look.label, 15, look.quiet))
		Person.face(sheet, man, Rect2(10, 488, 74, 84))
		var move := func(by: int) -> void:
			var men := club.depth(man.place)
			var at := men.find(man)
			if at + by < 0 or at + by >= men.size():
				return
			men[at] = men[at + by]
			men[at + by] = man
			for one: Man in men:
				club.minutes.erase(one)
			build[0].call()
		var time := func(by: float) -> void:
			var rows: Array = plan[maxi(mine, 0)]
			if mine < 0 or rows.any(func(row: Array) -> bool: return (row[0] as Man).place != Hoops.PLACES[mine]) or rows.size() < 2:
				on.app.say("Somebody is filling in there, so your assistant shares out the minutes.")
				return
			var at := rows.map(func(row: Array) -> Man: return row[0]).find(man)
			var other := 1 if at == 0 else 0
			if by < 0 and rows[at][1] + by < 0 or by > 0 and (rows[at][1] + by > 44 or rows[other][1] - by < 0):
				on.app.say("%s can't get %s." % [man.last, "more than 44 minutes" if by > 0 else "less time than that"])
				return
			for row: Array in rows:
				club.minutes[row[0]] = row[1]
			club.minutes[man] = rows[at][1] + by
			club.minutes[rows[other][0]] = rows[other][1] - by
			build[0].call()
		Press.make(sheet, Rect2(404, 506, 124, 44), "Less time", time.bind(-2.0))
		Press.make(sheet, Rect2(534, 506, 124, 44), "More time", time.bind(2.0))
		Press.make(sheet, Rect2(664, 506, 124, 44), "Move up", move.bind(-1))
		Press.make(sheet, Rect2(794, 506, 124, 44), "Move down", move.bind(1))
		Press.make(sheet, Rect2(924, 506, 104, 44), "Card", func() -> void: on.app.card(man))
		Press.make(sheet, Rect2(1034, 506, 188, 44), "Assistant decides", func() -> void:
			club.minutes.clear()
			club._depth.clear()
			build[0].call()
			on.app.say("Your assistant sets the order and the minutes."))
	build[0].call()


## Six choices, next to what the other team is good at.
static func plan(on: Canvas) -> void:
	var look := on.look
	var world := on.world
	var club := on.club
	var game := world.next_game(club)
	if world.phase == "playoffs" and world.alive(club):
		for tie: Dictionary in world.bracket[-1]:
			if tie["winner"] == null and club in [tie["a"], tie["b"]]:
				game = {"home": tie["a"], "away": tie["b"], "day": world.today}
	if game.is_empty():
		on.paint(func(to: Canvas) -> void: look.say(to, Shared._space(on), "No game to plan for right now.", look.strong, 20, look.ink, HORIZONTAL_ALIGNMENT_CENTER))
		return
	var other: Club = game["away"] if game["home"] == club else game["home"]
	var now := world.plan
	on.paint(func(to: Canvas) -> void:
		look.panel(to, Rect2(24, 104, 700, 572), "Game plan", "For the %s, %s" % [other.name, world.date_text(game["day"])])
		for i in Hoops.PLAN.size():
			var y := 152 + i * 86
			to.draw_rect(Rect2(32, y, 684, 80), look.stripe)
			look.say(to, Rect2(48, y + 6, 160, 40), (Hoops.PLAN[i][0] as String).to_upper(), look.head_tilted, 19, look.ink)
			look.say(to, Rect2(204, y + 50, 504, 24), Hoops.PLAN[i][2][now[i]], look.body, 15, look.quiet))
	for i in Hoops.PLAN.size():
		on.tabs(Rect2(204, 158 + i * 86, 504, 40), Hoops.PLAN[i][1], now[i], func(pick: int) -> void:
			now[i] = pick
			on.queue_redraw())
	var their := Hoops.plan_of(world, other)
	var words := "%s, %s, %s" % [["They play slowly", "They play at a normal pace", "They run"][their[0]], ["attack the paint", "shoot from everywhere", "live on threes"][their[1]], ["and go through their star", "and share the ball", "and move the ball"][their[2]]]
	var men := other.men.filter(func(man: Man) -> bool: return man.weeks_out <= 0)
	men.sort_custom(func(a: Man, b: Man) -> bool: return a.overall > b.overall)
	var tips := _reads(other)
	on.paint(func(to: Canvas) -> void:
		var room := look.panel(to, Rect2(736, 104, 520, 572), "What your scouts saw")
		look.fill(to, Rect2(room.position, Vector2(room.size.x, 92)), Look.dark_enough(other.primary, 4.5))
		Emblem.draw(to, other, Rect2(room.position + Vector2(10, 6), Vector2(80, 80)))
		look.say(to, Rect2(room.position + Vector2(104, 6), Vector2(380, 36)), other.name.to_upper(), look.head_tilted, 27, Color.WHITE)
		look.say(to, Rect2(room.position + Vector2(104, 40), Vector2(380, 22)), "%s    Offense %d    Defense %d" % [other.record(), other.offense, other.defense], look.label, 16, Color.WHITE)
		look.say(to, Rect2(room.position + Vector2(104, 62), Vector2(380, 22)), words + ".", look.label, 14, Color(1, 1, 1, 0.88))
		for i in 2:
			var man: Man = men[i]
			var spot := Rect2(room.position + Vector2(i * 249, 100), Vector2(243, 78))
			to.draw_rect(spot, look.stripe)
			look.say(to, Rect2(spot.position + Vector2(76, 10), Vector2(120, 24)), man.last, look.strong, 16, look.ink)
			look.say(to, Rect2(spot.position + Vector2(76, 32), Vector2(164, 20)), Hoops.style(man), look.label, 13, look.quiet)
			look.say(to, Rect2(spot.position + Vector2(76, 50), Vector2(164, 20)), "%s points" % Shared.show(man, "PTS"), look.label, 14, look.ink)
			look.overall(to, Rect2(spot.position + Vector2(198, 9), Vector2(37, 25)), man.overall, 16)
		for i in tips.size():
			var y := room.position.y + 186 + i * 50
			to.draw_rect(Rect2(room.position.x, y, room.size.x, 47), look.stripe)
			look.say(to, Rect2(room.position.x + 14, y + 3, 400, 22), tips[i][0], look.strong, 16, look.ink)
			look.say(to, Rect2(room.position.x + 14, y + 24, 400, 20), tips[i][1], look.label, 14, look.quiet)
			look.say(to, Rect2(room.end.x - 70, y, 56, 47), str(tips[i][2]), look.head_tilted, 25, Look.GOOD if tips[i][2] < 68 else (Look.BAD if tips[i][2] >= 80 else look.ink), HORIZONTAL_ALIGNMENT_RIGHT)
		look.say(to, Rect2(room.position + Vector2(0, 490), Vector2(room.size.x, 24)), "Green is a soft spot to attack, red is where they hurt you.", look.label, 14, look.quiet))
	for i in 2:
		Person.face(on, men[i], Rect2(752 + i * 249, 248, 70, 76))


static func _reads(club: Club) -> Array:
	var mean := func(places: Array, names: Array) -> int:
		var sum := 0.0
		for place: String in places:
			for name: String in names:
				sum += float((club.fit(place)[0] as Man).ratings.get(name, 60))
		return roundi(sum / (places.size() * names.size()))
	return [["Three-point shooting", "Chase shooters if it's high", mean.call(["PG", "SG", "SF"], ["Three-point"])], ["Scoring at the rim", "Protect the rim if it's high", mean.call(["SF", "PF", "C"], ["Layup", "Dunk"])], ["Rim protection", "Shoot from outside if it's high", mean.call(["PF", "C"], ["Interior defense", "Block"])], ["Perimeter defense", "Attack the paint if it's high", mean.call(["PG", "SG", "SF"], ["Perimeter defense"])], ["Rebounding", "Crash the glass if it's low", mean.call(["PF", "C"], ["Offensive rebound", "Defensive rebound"])], ["Basketball IQ", "How rarely they get fooled", mean.call(Hoops.PLACES, ["Offensive IQ", "Defensive IQ"])]]


## The cup in the season: six groups, then eight teams.
static func cup(on: Canvas) -> void:
	var look := on.look
	var world := on.world
	if world.finals.is_empty():
		on.paint(func(to: Canvas) -> void: look.say(to, Shared._space(on), "The Bon Cup starts in November.", look.strong, 20, look.ink, HORIZONTAL_ALIGNMENT_CENTER))
		return
	on.paint(func(to: Canvas) -> void:
		for group in 2:
			for i in 3:
				var place := Rect2(24 + i * 414, 104 + group * 196, 404, 188)
				var room := look.panel(to, place, "%s group %s" % [world.groups[group].trim_suffix(" Conference"), "ABC"[i]], "Won and lost, points")
				var rows := Hoops.cup_table(world, world.finals["groups"][group][i])
				for k in rows.size():
					var club: Club = rows[k][0]
					var line := Rect2(room.position + Vector2(-6, k * 28.5 - 6), Vector2(room.size.x + 12, 27))
					to.draw_rect(line, look.deep if club == world.user else look.stripe)
					if club in world.finals.get("eight", []):
						to.draw_rect(Rect2(line.position, Vector2(4, 27)), Look.GOOD)
					Emblem.draw(to, club, Rect2(line.position + Vector2(10, 1), Vector2(25, 25)))
					look.say(to, Rect2(line.position + Vector2(44, 0), Vector2(200, 27)), club.name, look.strong, 15, look.ink)
					look.say(to, Rect2(line.position, line.size - Vector2(78, 0)), "%d-%d" % [rows[k][1], rows[k][2]], look.head, 16, look.ink, HORIZONTAL_ALIGNMENT_RIGHT)
					look.say(to, Rect2(line.position, line.size - Vector2(12, 0)), "%+d" % rows[k][3] if rows[k][3] else "0", look.label, 15, look.quiet, HORIZONTAL_ALIGNMENT_RIGHT)
		var best: Club = world.finals.get("winner")
		var room := look.panel(to, Rect2(24, 496, 1232, 180), "The last eight", "%s won the cup!" % best.full() if best else "The six group winners and the best second of each conference")
		var x := room.position.x
		for part: Array in [["quarterfinal", 4, "Quarterfinal"], ["semifinal", 2, "Semifinal"], ["final", 1, "Bon Cup final"]]:
			var games := world.games.filter(func(game: Dictionary) -> bool: return game.get("cup", "") == part[0])
			for i in int(part[1]):
				var wide := room.size.x / 7.0
				look.say(to, Rect2(x, room.position.y, wide - 8, 24), part[2], look.label, 15, look.mark, HORIZONTAL_ALIGNMENT_CENTER)
				for k in 2:
					var spot := Rect2(x, room.position.y + 28 + k * 38, wide - 8, 35)
					if i >= games.size():
						Shared._slot(to, spot, null, "To be played")
						continue
					var game: Dictionary = games[i]
					var club: Club = game["away" if k == 0 else "home"]
					Shared._slot(to, spot, club, "", game["played"] and Hoops.winner(game) != club, 36.0, true)
					if game["played"]:
						look.say(to, spot.grow_individual(0, 0, -8, 0), str(game["away_score" if k == 0 else "home_score"]), look.head, 17, look.ink, HORIZONTAL_ALIGNMENT_RIGHT)
				if i < games.size() and not games[i]["played"]:
					look.say(to, Rect2(x, room.position.y + 104, wide - 8, 20), world.date_text(games[i]["day"]), look.label, 14, look.quiet, HORIZONTAL_ALIGNMENT_CENTER)
				x += wide)


## Both conferences, or the six divisions.
static func standings(on: Canvas) -> void:
	var world := on.world
	var sheet := on.sheet(Rect2(24, 142, 1232, 534))
	var show := func(way: int) -> void:
		sheet.wipe()
		for group in 2:
			var parts: Array = [""] if way == 0 else world.divisions(group)
			var tall := (534.0 - 8 * (parts.size() - 1)) / parts.size()
			for i in parts.size():
				var place := Rect2(group * 620, i * (tall + 8), 612, tall)
				var rows := world.table(group, parts[i])
				var first := rows[0]
				sheet.paint(func(to: Canvas) -> void: on.look.box_strip(to, place))
				var table := DataTable.make(sheet, place.grow_individual(-4, -2, -4, -2), [["", 0.5, "num", func(club: Club) -> int: return rows.find(club) + 1], [parts[i] if way else world.groups[group], 3.0, "club", func(club: Club) -> Club: return club], ["W-L", 1, "bold", func(club: Club) -> String: return club.record()], ["Percent", 1.05, "num", func(club: Club) -> String: return club.percent()], ["Back", 0.8, "num", func(club: Club) -> String:
					var back := ((first.won - club.won) + (club.lost - first.lost)) / 2.0
					return "-" if back == 0 else str(back).trim_suffix(".0")], ["Streak", 0.9, "num", func(club: Club) -> String: return club.streak()], ["Last 10", 1, "num", func(club: Club) -> String: return club.last(10)], ["Points", 0.95, "plus", func(club: Club) -> int: return club.scored - club.allowed]], rows, (tall - 34) / rows.size())
				table.lit = func(club: Club) -> bool: return club == on.club
				table.opened.connect(func(club: Club) -> void: on.app.dive(func(next: Canvas) -> void: Office.club_page(next, club), club.city))
				table.at = -1
	on.tabs(Rect2(24, 104, 400, 32), ["Conferences", "Divisions"], 0, show)
	on.paint(func(to: Canvas) -> void: on.look.say(to, Rect2(440, 104, 816, 32), "The first six are in the playoffs, 7 to 10 go to the play-in.", on.look.label, 15, on.look.quiet, HORIZONTAL_ALIGNMENT_RIGHT))
	show.call(0)


## The playoffs if the season ended today.
static func road(on: Canvas) -> void:
	var look := on.look
	var world := on.world
	var all := Shared._space(on)
	on.paint(func(to: Canvas) -> void:
		for group in 2:
			var top := world.table(group)
			var room := look.panel(to, Rect2(all.position + Vector2(group * 620, 0), Vector2(612, all.size.y)), world.groups[group], "If the season ended today")
			look.say(to, Rect2(room.position, Vector2(300, 24)), "FIRST ROUND", look.head_tilted, 16, look.mark)
			for i in 4:
				var pair: Array = [[0, 7], [3, 4], [2, 5], [1, 6]][i]
				var x := room.position.x + (i % 2) * 296
				var y := room.position.y + 30 + (i / 2) * 100
				for k in 2:
					var out: bool = pair[k] > 5
					Shared._slot(to, Rect2(x, y + k * 44, 288, 41), null if out else top[pair[k]], "Play-in winner" if out else str(pair[k] + 1), false, 70.0)
					if not out:
						look.say(to, Rect2(x, y + k * 44, 278, 41), top[pair[k]].record(), look.label, 15, look.quiet, HORIZONTAL_ALIGNMENT_RIGHT)
			var y := room.position.y + 246
			look.say(to, Rect2(room.position.x, y, 580, 24), "PLAY-IN: TWO PLACES FOR FOUR TEAMS", look.head_tilted, 16, look.mark)
			for i in 2:
				for k in 2:
					var place := 6 + i * 2 + k
					var spot := Rect2(room.position.x + i * 296, y + 30 + k * 44, 288, 41)
					Shared._slot(to, spot, top[place], str(place + 1), false, 70.0)
					look.say(to, spot.grow_individual(0, 0, -10, 0), top[place].record(), look.label, 15, look.quiet, HORIZONTAL_ALIGNMENT_RIGHT)
			y += 128
			look.say(to, Rect2(room.position.x, y, 580, 24), "STILL CHASING", look.head_tilted, 16, look.mark)
			for i in 4:
				var club := top[10 + i]
				var back := ((top[9].won - club.won) + (club.lost - top[9].lost)) / 2.0
				var spot := Rect2(room.position.x + (i % 2) * 296, y + 30 + (i / 2) * 44, 288, 41)
				Shared._slot(to, spot, club, str(11 + i), false, 90.0)
				look.say(to, spot.grow_individual(0, 0, -10, 0), "level" if back <= 0 else "%s back" % str(back).trim_suffix(".0"), look.label, 15, look.quiet, HORIZONTAL_ALIGNMENT_RIGHT))


## The attribute page: him on the left, seven groups of ratings beside him.
static func player(on: Canvas, man: Man) -> void:
	var look := on.look
	var world := on.world
	var club := man.club
	var secret := Shared.hidden(world, man)
	var facts := Shared._facts(world, man)
	on.paint(func(to: Canvas) -> void:
		look.fill(to, Rect2(24, 104, 340, 572), look.deep.darkened(0.25) if club else Color("23262c"))
		if club:
			look.say(to, Rect2(24, 110, 340, 260), club.id, look.head_tilted, 170, Color(1, 1, 1, 0.13), HORIZONTAL_ALIGNMENT_CENTER))
	var window := on.sheet(Rect2(24, 104, 340, 572))
	window.clip_contents = true
	star(window, man, Rect2(-14, 70, 368, 502), club)
	on.paint(func(to: Canvas) -> void:
		var top := Rect2(376, 104, 880, 116)
		look.fill(to, top, look.box)
		look.say(to, Rect2(396, 108, 560, 26), man.first, look.strong, 18, look.quiet)
		look.say(to, Rect2(396, 130, 560, 46), man.last.to_upper(), look.head_tilted, 40, look.ink)
		look.say(to, Rect2(396, 178, 560, 24), "%s%s  ·  %s  ·  %s, %d lb, age %d" % [Sport.long_name(world.sport, man.place), "  #%d" % man.number if club else "", Hoops.style(man) if not secret else "Prospect", man.tall(), man.weight, man.age], look.label, 16, look.mark)
		if not secret:
			look.overall(to, Rect2(1040, 118, 94, 66), man.overall, 46)
			look.say(to, Rect2(1040, 188, 94, 22), "Overall", look.label, 15, look.quiet, HORIZONTAL_ALIGNMENT_CENTER)
		else:
			look.star_row(to, Vector2(1010, 150), man.stars if man.stars else 3, 24)
		look.say(to, Rect2(1150, 118, 94, 66), man.potential, look.head_tilted, 44, look.ink, HORIZONTAL_ALIGNMENT_CENTER)
		look.say(to, Rect2(1150, 188, 94, 22), "Potential", look.label, 15, look.quiet, HORIZONTAL_ALIGNMENT_CENTER)
		# Ratings.
		look.fill(to, Rect2(376, 228, 880, 296), look.box)
		var groups: Dictionary = Sport.RATINGS["hooper"]
		var means := {}
		for row: Array in Hoops.groups(man):
			means[row[0]] = row[1]
		var columns: Array = [["Mental", "Finishing", "Playmaking"], ["Shooting", "Defense"], ["Physicals", "Rebounding"]]
		for i in 3:
			var x := 392 + i * 290
			var y := 236.0
			for group: String in columns[i]:
				to.draw_rect(Rect2(x, y, 268, 27), Color(look.mark, 0.16))
				look.say(to, Rect2(x + 10, y, 180, 27), group.to_upper(), look.head_tilted, 16, look.mark)
				look.say(to, Rect2(x, y, 258, 27), Man.grade(means[group]) if secret else str(means[group]), look.head_tilted, 18, look.ink, HORIZONTAL_ALIGNMENT_RIGHT)
				y += 28
				for name: String in groups[group]:
					var value: int = man.ratings.get(name, 60)
					look.say(to, Rect2(x + 10, y, 142, 23), name, look.label, 14, look.ink)
					Look.bar(to, Rect2(x + 156, y + 8, 66, 7), value / 99.0, Look.rating_color(value) if not secret else look.mark)
					look.say(to, Rect2(x, y, 258, 23), Man.grade(value) if secret else str(value), look.head, 17, Look.GOOD if value >= 85 else (Look.BAD if value < 50 else look.ink), HORIZONTAL_ALIGNMENT_RIGHT)
					y += 23
				y += 7
		# This season, and the seasons before.
		var left := Rect2(376, 532, 470, 144)
		look.fill(to, left, look.box)
		var keys: Array = ["PTS", "REB", "AST", "STL", "BLK", "FG%", "3P%", "MIN"]
		if not man.stats.is_empty():
			for i in keys.size():
				var spot := Rect2(left.position + Vector2(8 + i * 57, 8), Vector2(56, 28))
				look.say(to, spot, Shared.show(man, keys[i]), look.head, 18, look.ink, HORIZONTAL_ALIGNMENT_CENTER)
				look.say(to, Rect2(spot.position + Vector2(0, 26), Vector2(56, 18)), ["Points", "Rebounds", "Assists", "Steals", "Blocks", "FG%", "3P%", "Minutes"][i], look.label, 12, look.quiet, HORIZONTAL_ALIGNMENT_CENTER)
		var gone := man.past.slice(0, 3)
		if gone.is_empty():
			look.say(to, Rect2(left.position + Vector2(16, 58), Vector2(440, 76)), "No seasons before this one.", look.label, 15, look.quiet)
		for i in gone.size():
			var at := left.position + Vector2(16, 58 + i * 27)
			var there := world.by_id(gone[i][1])
			look.say(to, Rect2(at, Vector2(46, 26)), str(gone[i][0]), look.label, 14, look.quiet)
			if there:
				Emblem.draw(to, there, Rect2(at + Vector2(48, 1), Vector2(24, 24)))
			look.say(to, Rect2(at + Vector2(80 if there else 48, 0), Vector2(320, 26)), gone[i][3], look.strong, 13, look.ink)
			if there:
				look.say(to, Rect2(at, Vector2(438, 26)), str(gone[i][2]), look.head, 16, look.quiet, HORIZONTAL_ALIGNMENT_RIGHT)
		var right := Rect2(854, 532, 402, 144)
		look.fill(to, right, look.box)
		var tall := minf(32, 132.0 / facts.size())
		for i in facts.size():
			var line := Rect2(right.position + Vector2(6, 6 + i * tall), Vector2(390, tall - 2))
			to.draw_rect(line, look.stripe)
			look.say(to, line.grow_individual(-10, 0, -10, 0), facts[i][0], look.label, 14, look.quiet)
			look.say(to, line.grow_individual(-124, 0, -10, 0), facts[i][1], look.strong, 14, look.ink, HORIZONTAL_ALIGNMENT_RIGHT))


## Both teams' players in a game.
static func box(on: Canvas, card: Dictionary, clubs: Array, under: Rect2) -> void:
	var look := on.look
	var heads: Array = ["MIN", "PTS", "REB", "AST", "STL", "BLK", "TO", "FG", "3P", "FT", "+/-"]
	var wides: Array = [38, 38, 38, 38, 34, 34, 34, 50, 46, 46, 40]
	on.paint(func(to: Canvas) -> void:
		for side in 2:
			var club: Club = clubs[side]
			var men := Office._men(card, club, func(did: Dictionary) -> bool: return did.get("sec", 0) > 0, func(did: Dictionary) -> float: return float(did.get("gs", 0)) * 100000 + did.get("sec", 0))
			var place := Rect2(under.position + Vector2(side * 620, 0), Vector2(612, under.size.y))
			look.box_strip(to, place)
			to.draw_rect(Rect2(place.position, Vector2(place.size.x, 30)), Look.dark_enough(club.primary, 5.0))
			look.say(to, Rect2(place.position + Vector2(12, 0), Vector2(160, 30)), club.name.to_upper(), look.head_tilted, 17, Color.WHITE)
			var tall := minf(30.0, (place.size.y - 34) / maxf(men.size(), 1))
			var most := 0
			for man: Man in men:
				most = maxi(most, int(card["men"][man].get("pts", 0)))
			for k in men.size() + 1:
				var y := place.position.y + (30 + (k - 1) * tall if k else 0.0)
				var values: Array = heads
				var top := false
				if k:
					var man: Man = men[k - 1]
					var did: Dictionary = card["men"][man]
					var n := func(key: String) -> int: return int(did.get(key, 0))
					top = n.call("pts") == most
					if k % 2 == 1:
						to.draw_rect(Rect2(place.position.x, y, place.size.x, tall), look.stripe)
					look.say(to, Rect2(place.position.x + 10, y, 30, tall), man.place, look.label, 13, look.quiet)
					look.say(to, Rect2(place.position.x + 40, y, 132, tall), man.short(), look.strong, 14, look.mark if top else look.ink)
					values = [n.call("sec") / 60, n.call("pts"), n.call("orb") + n.call("drb"), n.call("ast"), n.call("stl"), n.call("blk"), n.call("tov"), "%d-%d" % [n.call("fgm"), n.call("fga")], "%d-%d" % [n.call("tpm"), n.call("tpa")], "%d-%d" % [n.call("ftm"), n.call("fta")], "%+d" % n.call("pm")]
				var x := place.position.x + 172
				for i in heads.size():
					look.say(to, Rect2(x, y, wides[i], tall if k else 30.0), str(values[i]), (look.strong if i == 1 else look.label), 13 if k == 0 else 14, Color.WHITE if k == 0 or i == 1 else (look.quiet if str(values[i]) in ["0", "0-0", "+0"] else look.ink), HORIZONTAL_ALIGNMENT_CENTER)
					x += wides[i])
