class_name Baseball
extends RefCounted
## The baseball pages, and the frame around them: the club on top, tiles along the bottom.

## Where the men stand on a field 1 wide and 1 high.
const SPOTS := {"C": Vector2(0.5, 0.93), "1B": Vector2(0.75, 0.60), "2B": Vector2(0.62, 0.42), "SS": Vector2(0.38, 0.42), "3B": Vector2(0.25, 0.60), "LF": Vector2(0.18, 0.22), "CF": Vector2(0.5, 0.10), "RF": Vector2(0.82, 0.22), "DH": Vector2(0.86, 0.90), "SP": Vector2(0.5, 0.66)}


static func frame(on: Canvas) -> void:
	var look := on.look
	var club := on.club
	var app := on.app
	var world := on.world
	on.paint(func(to: Canvas) -> void:
		to.draw_rect(Rect2(0, 0, 1280, 60), Color(0.03, 0.035, 0.042, 0.94))
		to.draw_rect(Rect2(0, 57, 1280, 3), look.deep)
		Emblem.draw(to, club, Rect2(24, 5, 48, 48))
		var wide: float = look.say(to, Rect2(86, 0, 560, 58), club.full().to_upper(), look.head, 30, Color.WHITE)
		look.say(to, Rect2(102 + wide, 1, 500, 58), "%s   %s" % [("#%d   " % club.rank if club.rank else "") + club.record(), world.place_text(club)], look.label, 19, look.quiet)
		look.say(to, Rect2(820, 1, 300, 58), world.date_text(world.today, true) if world.phase in ["season", "playoffs"] else "Summer of %d" % world.year, look.label, 19, Color("d8dce2"), HORIZONTAL_ALIGNMENT_RIGHT)
		# The page's name in the corner.
		var title: String = app.top_name() if not app.trail.is_empty() else (app.sections[app.section][2][app.page][0] if app.page >= 0 else app.sections[app.section][0])
		var long := look.head_tilted.get_string_size(title.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		to.draw_rect(Rect2(0, 692, 1280, 28), Color(0.03, 0.035, 0.042, 0.94))
		for i in 3:
			var x := 1256 - long - 28 - i * 11.0
			to.draw_colored_polygon(PackedVector2Array([Vector2(x, 699), Vector2(x + 6, 699), Vector2(x + 13, 706), Vector2(x + 6, 713), Vector2(x, 713), Vector2(x + 7, 706)]), Color(look.light_enough(look.second, 4.0), 1.0 - i * 0.3))
		look.say(to, Rect2(1256 - long - 6, 692, long + 8, 28), title.to_upper(), look.head_tilted, 22, Color.WHITE)
		look.say(to, Rect2(24, 692, 700, 28), "1–5  Section     Q / E  Page     Arrows  Row     Enter  Open     Esc  Back", look.label, 16, look.quiet))
	Press.make(on, Rect2(20, 3, 56, 52), "All teams", app.choose_team, "bare")
	Press.make(on, Rect2(1172, 11, 36, 36), "All teams", app.choose_team, "round", "team")
	Press.make(on, Rect2(1218, 11, 36, 36), "Save and leave", app.title, "round", "settings")
	for i in app.sections.size():
		var wide: float = 968.0 / app.sections.size()
		var tile := Press.make(on, Rect2(24 + i * wide, 614, wide - 6, 70), app.sections[i][0], func() -> void: app.enter(i), "tile", app.sections[i][1])
		tile.lit = i == app.section
	var playing: bool = world.phase in ["season", "playoffs"]
	Press.make(on, Rect2(1000, 614, 160 if playing else 256, 44 if playing else 70), Season.button(world), app.play, "main")
	if playing and world.alive_now():
		Press.make(on, Rect2(1164, 614, 92, 44), "Watch", app.watch, "main")
	if playing:
		Press.make(on, Rect2(1000, 660, 256, 24), "Sim ahead", func() -> void: app.dive(Office.ahead, "Sim ahead"), "plain")
	if app.trail.is_empty() and app.names().size() > 1 and app.page >= 0:
		on.tabs(Rect2(24, 72, 1232, 32), app.names(), app.page, func(i: int) -> void: app.go(app.section, i))
	elif not app.trail.is_empty():
		Press.make(on, Rect2(24, 72, 110, 32), "Back", app.back)


static func home(on: Canvas) -> void:
	var look := on.look
	var club := on.club
	var world := on.world
	var game := world.next_game(club)
	if world.phase != "season" or game.is_empty():
		Office.summer(on)
		return
	var other: Club = game["away"] if game["home"] == club else game["home"]
	var shown := Networks.plan(world, game)
	# The star, standing in front of everything.
	var bats := club.lineup().map(func(one: Array) -> Man: return one[0])
	bats.sort_custom(func(a: Man, b: Man) -> bool: return a.overall > b.overall)
	var star: Man = bats[0]
	Motion.breathe(Person.make(on, "star_0", club, Rect2(842, 62, 410, 548), 0.0), 1.025)
	on.paint(func(to: Canvas) -> void:
		var room := look.panel(to, Rect2(24, 72, 500, 246), "Next series" if not on.world.college else "Next game", world.date_text(game["day"]))
		var sides := [game["away"], game["home"]]
		for i in 2:
			var one: Club = sides[i]
			var x := room.position.x + 8 + i * 262
			Emblem.draw(to, one, Rect2(x + 46, room.position.y + 2, 118, 118))
			look.say(to, Rect2(x, room.position.y + 122, 212, 28), (("#%d " % one.rank if one.rank else "") + (one.city if world.college else one.name)).to_upper(), look.head, 25, look.ink, HORIZONTAL_ALIGNMENT_CENTER)
			var arm: Man = one.fit("SP")[one.turn % one.fit("SP").size()]
			look.say(to, Rect2(x, room.position.y + 148, 212, 20), one.record(), look.label, 18, look.quiet, HORIZONTAL_ALIGNMENT_CENTER)
			look.say(to, Rect2(x, room.position.y + 172, 212, 22), "%s  %s  %s" % [arm.short(), arm.stats["W-L"], Shared.show(arm, "ERA")], look.label, 18, look.ink, HORIZONTAL_ALIGNMENT_CENTER)
		look.say(to, Rect2(room.position.x, room.position.y + 40, room.size.x, 40), "AT", look.head_tilted, 34, look.quiet, HORIZONTAL_ALIGNMENT_CENTER)
		FranchiseBug.sign_on(to, world.sport, shown["network"], Vector2(room.get_center().x, room.position.y + 98), 30)
		# Standings and what the team is good at.
		var up := look.panel(to, Rect2(536, 72, 300, 246), on.world.groups[club.group].trim_prefix("The ") if world.college else "%s %s" % [world.groups[club.group], club.division])
		var rows := world.table(club.group, club.division).slice(0, 5)
		for i in rows.size():
			var one: Club = rows[i]
			var line := Rect2(up.position + Vector2(0, i * 39), Vector2(up.size.x, 37))
			to.draw_rect(line, look.deep if one == club else look.stripe)
			Emblem.draw(to, one, Rect2(line.position + Vector2(6, 3), Vector2(31, 31)))
			look.say(to, Rect2(line.position + Vector2(46, 0), Vector2(150, 37)), one.city if world.college else one.name, look.strong, 17, look.ink)
			look.say(to, Rect2(line.position + Vector2(150, 0), Vector2(116, 37)), "%d-%d" % [one.group_won, one.group_lost] if world.college else one.record(), look.head, 20, look.ink, HORIZONTAL_ALIGNMENT_RIGHT)
		var how := look.panel(to, Rect2(536, 330, 300, 274), "The team so far")
		var i := 0
		for line: Array in _marks(world, club):
			var y := how.position.y + i * 44
			look.say(to, Rect2(how.position.x, y, 190, 22), line[0], look.label, 18, look.quiet)
			look.say(to, Rect2(how.position.x, y, how.size.x, 22), "%s   %s" % [line[1], World.ordinal(line[2])] if world.cursor > 0 or line[0] == "Payroll" else "-", look.head, 20, look.ink, HORIZONTAL_ALIGNMENT_RIGHT)
			Look.bar(to, Rect2(how.position.x, y + 26, how.size.x, 7), 1.0 - (line[2] - 1.0) / world.clubs.size() if world.cursor > 0 else 0.0, Look.GOOD if line[2] <= world.clubs.size() / 4 else (Look.BAD if line[2] > world.clubs.size() * 0.75 else look.mark))
			i += 1)
	# On your desk.
	on.paint(func(to: Canvas) -> void: look.panel(to, Rect2(24, 330, 500, 274), "On your desk"))
	var y := 370.0
	for note: Array in Shared.desk(on.world, club):
		var row := Press.make(on, Rect2(30, y, 488, 44), note[0], func() -> void: note[3].call(on.app), "bare")
		on.paint(func(to: Canvas) -> void:
			Look.icon(to, note[2], Rect2(row.position + Vector2(12, 10), Vector2(24, 24)), look.mark)
			look.say(to, Rect2(row.position + Vector2(50, 3), Vector2(420, 21)), note[0], look.strong, 17, look.ink)
			look.say(to, Rect2(row.position + Vector2(50, 22), Vector2(420, 18)), note[1], look.body, 14, look.quiet))
		y += 45
	# Over the star's legs.
	var plate := on.sheet(Rect2(900, 500, 356, 104))
	plate.paint(func(to: Canvas) -> void:
		to.draw_rect(Rect2(0, 0, 356, 104), look.box)
		to.draw_rect(Rect2(0, 0, 6, 104), look.deep)
		look.say(to, Rect2(20, 8, 330, 20), "%s  ·  #%d" % [Sport.long_name(world.sport, star.place), star.number], look.label, 18, look.quiet)
		look.say(to, Rect2(20, 26, 276, 36), star.full().to_upper(), look.head, 30, look.ink)
		look.overall(to, Rect2(304, 14, 40, 34), star.overall, 24)
		look.say(to, Rect2(20, 68, 330, 26), "%s average   %d homers   %d RBI" % [Shared.show(star, "AVG"), star.stats["HR"], star.stats["RBI"]], look.label, 20, look.ink))
	Press.make(on, Rect2(900, 500, 356, 104), star.full(), func() -> void: on.app.card(star), "bare")


## [name, value, place among all clubs]
static func _marks(world: World, club: Club) -> Array:
	var rank := func(by: Callable) -> int:
		var mine: float = by.call(club)
		return 1 + world.clubs.filter(func(one: Club) -> bool: return by.call(one) > mine).size()
	var games := maxf(club.results.size(), 1)
	var arms := func(one: Club) -> float: return -float((one.depth("SP") as Array).slice(0, 4).reduce(func(sum: float, man: Man) -> float: return sum + float(man.stats["ERA"]), 0.0)) / 4.0
	var hits := func(one: Club) -> float: return float(one.lineup().reduce(func(sum: float, row: Array) -> float: return sum + float(row[0].stats["AVG"]), 0.0)) / 9.0
	return [["Runs a game", "%.1f" % (club.scored / games), rank.call(func(one: Club) -> float: return one.scored / maxf(one.results.size(), 1))],
		["Runs allowed", "%.1f" % (club.allowed / games), rank.call(func(one: Club) -> float: return -one.allowed / maxf(one.results.size(), 1))],
		["Lineup average", ("%.3f" % hits.call(club)).trim_prefix("0"), rank.call(hits)],
		["Starters' ERA", "%.2f" % -arms.call(club), rank.call(arms)],
		["Payroll" if not world.college else "Sponsor money", "$%d M" % roundi(club.payroll()) if not world.college else "$%.1f M" % (club.payroll() / 1000.0), rank.call(func(one: Club) -> float: return one.payroll())]]


## The field from above, with a name plate at every spot.
static func diamond(to: Canvas, place: Rect2, men: Dictionary, lit: Man = null) -> void:
	var look := to.look
	var home := place.position + place.size * Vector2(0.5, 0.88)
	var reach := place.size.y * 0.90
	var wide := place.size.x * 0.53
	var grass := PackedVector2Array([home])
	for i in 25:
		var turn := lerpf(-1.0, 1.0, i / 24.0)
		grass.append(home + Vector2(sin(turn * PI / 4.0) * wide * 1.35, -cos(turn * PI / 4.0) * reach * 0.98))
	to.draw_colored_polygon(grass, Color("2f6b3a"))
	for ring in 4:
		var stripe := PackedVector2Array()
		for i in 25:
			var turn := lerpf(-1.0, 1.0, i / 24.0)
			stripe.append(home + Vector2(sin(turn * PI / 4.0) * wide * 1.35, -cos(turn * PI / 4.0) * reach * 0.98) * (0.96 - ring * 0.11))
		for i in 25:
			var turn := lerpf(1.0, -1.0, i / 24.0)
			stripe.append(home + Vector2(sin(turn * PI / 4.0) * wide * 1.35, -cos(turn * PI / 4.0) * reach * 0.98) * (0.905 - ring * 0.11))
		to.draw_colored_polygon(stripe, Color("377843"))
	var dirt := PackedVector2Array([home])
	for i in 17:
		var turn := lerpf(-1.0, 1.0, i / 16.0)
		dirt.append(home + Vector2(sin(turn * PI / 4.0) * wide * 0.78, -cos(turn * PI / 4.0) * reach * 0.56))
	to.draw_colored_polygon(dirt, Color("9a6a42"))
	var side := Vector2(wide * 0.375, reach * 0.215)
	var square := PackedVector2Array([home, home + Vector2(side.x, -side.y), home + Vector2(0, -side.y * 2), home + Vector2(-side.x, -side.y)])
	var inner := PackedVector2Array()
	for p in square:
		inner.append(p.lerp(home + Vector2(0, -side.y), 0.16))
	to.draw_colored_polygon(inner, Color("377843"))
	to.draw_circle(home + Vector2(0, -side.y), 12, Color("a87549"), true, -1, true)
	for turn: float in [-1.0, 1.0]:
		to.draw_line(home, home + Vector2(sin(turn * PI / 4.0) * wide * 1.35, -cos(turn * PI / 4.0) * reach * 0.98), Color(1, 1, 1, 0.8), 1.6, true)
	for p in square:
		to.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -5), p + Vector2(6, 0), p + Vector2(0, 5), p + Vector2(-6, 0)]), Color.WHITE)
	for spot: String in men:
		var man: Man = men[spot]
		var middle := place.position + place.size * (SPOTS[spot] as Vector2)
		var plate := Rect2(middle - Vector2(70, 15), Vector2(140, 30))
		plate.position.x = clampf(plate.position.x, place.position.x, place.end.x - 140)
		to.draw_rect(plate.grow(1), Color(1, 1, 1, 0.35 if man != lit else 1.0))
		to.draw_rect(plate, look.deep if man == lit else Color("101216"))
		look.say(to, Rect2(plate.position + Vector2(7, 0), Vector2(26, 30)), spot, look.label, 16, Color("a9b0ba") if man != lit else Color.WHITE)
		look.say(to, Rect2(plate.position + Vector2(35, 0), Vector2(70, 30)), man.last, look.head, 18, Color.WHITE)
		look.overall(to, Rect2(plate.end - Vector2(31, 26), Vector2(27, 22)), man.overall, 17)


static func lineup(on: Canvas) -> void:
	var look := on.look
	var club := on.club
	var order := club.lineup()
	var chosen := [0]
	on.paint(func(to: Canvas) -> void:
		look.panel(to, Rect2(24, 112, 620, 492), "Batting order")
		var right := look.panel(to, Rect2(656, 112, 600, 492), "In the field")
		var men := {}
		for row: Array in club.lineup():
			men[row[1]] = row[0]
		men["SP"] = club.fit("SP")[0]
		diamond(to, Rect2(right.position + Vector2(4, 0), Vector2(right.size.x - 8, right.size.y)), men, club.lineup()[chosen[0]][0]))
	var table := DataTable.make(on, Rect2(32, 146, 604, 396), [
		["", 0.7, "num", func(row: Array) -> int: return club.lineup().find(row) + 1],
		["Batter", 3.6, "man", func(row: Array) -> Man: return row[0]],
		["Plays", 1.0, "num", func(row: Array) -> String: return row[1]],
		["Bats", 0.9, "num", func(row: Array) -> String: return row[0].bats],
		["Overall", 1.1, "overall", func(row: Array) -> int: return row[0].overall],
		["Average", 1.2, "num", func(row: Array) -> String: return Shared.show(row[0], "AVG")],
		["Homers", 1.1, "num", func(row: Array) -> int: return row[0].stats["HR"]],
		["Speed", 1.0, "num", func(row: Array) -> int: return row[0].ratings["Speed"]]], order, 40.0)
	table.chosen.connect(func(row: Array) -> void:
		chosen[0] = club.lineup().find(row)
		on.queue_redraw())
	table.opened.connect(func(row: Array) -> void: on.app.card(row[0]))
	var move := func(by: int) -> void:
		var from: int = chosen[0]
		var to := from + by
		if to >= 0 and to < 9:
			var kept: Array = order[from]
			order[from] = order[to]
			order[to] = kept
			table.pick(to)
	Press.make(on, Rect2(32, 556, 140, 38), "Move up", move.bind(-1), "plain")
	Press.make(on, Rect2(178, 556, 140, 38), "Move down", move.bind(1), "plain")
	Press.make(on, Rect2(324, 556, 150, 38), "Next man up", func() -> void:
		var row: Array = order[chosen[0]]
		var bench := club.depth(row[1])
		if bench.size() < 2:
			on.app.say("Nobody else on the roster plays there.")
			return
		row[0] = bench[(bench.find(row[0]) + 1) % bench.size()]
		table.pick(chosen[0]), "plain")
	Press.make(on, Rect2(480, 556, 156, 38), "Player card", func() -> void: on.app.card(order[chosen[0]][0]), "plain")


static func pitchers(on: Canvas) -> void:
	var look := on.look
	var club := on.club
	var names: Array = ["Friday", "Saturday", "Sunday", "Midweek"] if on.world.college else ["First", "Second", "Third", "Fourth", "Fifth"]
	var side := on.sheet(Rect2(856, 112, 400, 492))
	var show := func(man: Man) -> void: Shared.side_card(side, man)
	on.paint(func(to: Canvas) -> void:
		look.panel(to, Rect2(24, 112, 820, 250), "The weekend" if on.world.college else "Starting rotation")
		look.panel(to, Rect2(24, 374, 820, 230), "Bullpen"))
	var turn := func(man: Man) -> String: return names[club.depth("SP").find(man)] if club.depth("SP").find(man) < names.size() else "-"
	var rows := func(first: Array) -> Array:
		return [first, ["Pitcher", 3.4, "man", func(man: Man) -> Man: return man], ["Throws", 1.0, "num", func(man: Man) -> String: return man.hand], ["Overall", 1.1, "overall", func(man: Man) -> int: return man.overall],
			["W-L", 1.0, "num", func(man: Man) -> String: return man.stats["W-L"]], ["ERA", 1.0, "num", func(man: Man) -> String: return Shared.show(man, "ERA")], ["Strikeouts", 1.3, "num", func(man: Man) -> int: return man.stats["K"]], ["Control", 1.3, "num", func(man: Man) -> int: return man.ratings["Control"]]]
	var starters := DataTable.make(on, Rect2(32, 146, 804, 210), rows.call(["Starts", 1.3, "strong", turn]), club.depth("SP"), 36.0)
	var jobs: Array[String] = ["Closer", "Setup", "Setup", "Middle", "Middle", "Middle", "Long", "Long", "Long", "Long"]
	var pen := DataTable.make(on, Rect2(32, 408, 804, 190), rows.call(["Job", 1.3, "strong", func(man: Man) -> String: return jobs[clampi(club.depth("RP").find(man), 0, 9)]]), club.depth("RP"), 32.0)
	for table: DataTable in [starters, pen]:
		table.chosen.connect(show)
		table.opened.connect(on.app.card)
	if not club.depth("SP").is_empty():
		show.call(club.depth("SP")[0])


## Four levels of farm clubs, the best on top.
static func farm(on: Canvas) -> void:
	var look := on.look
	var club := on.club
	var levels: Array = ["Triple-A", "Double-A", "High-A", "Single-A"]
	var men := club.pool.duplicate()
	men.sort_custom(func(a: Man, b: Man) -> bool: return a.overall > b.overall)
	var each := maxi(ceili(men.size() / 4.0), 1)
	var side := on.sheet(Rect2(856, 112, 400, 438))
	on.paint(func(to: Canvas) -> void: look.box_strip(to, Rect2(24, 112, 820, 492)))
	var table := DataTable.make(on, Rect2(32, 156, 804, 440), [["Player", 3.4, "man", func(man: Man) -> Man: return man], ["Plays", 1, "num", func(man: Man) -> String: return man.place, func(man: Man) -> String: return man.place], ["Age", 0.9, "num", func(man: Man) -> int: return man.age, func(man: Man) -> int: return man.age], ["Overall", 1.1, "overall", func(man: Man) -> int: return man.overall, func(man: Man) -> int: return man.overall], ["Potential", 1.2, "grade", func(man: Man) -> String: return man.potential], ["Hometown", 2.4, "text", func(man: Man) -> String: return man.from()]], men.slice(0, each), 42.0)
	table.chosen.connect(func(man: Man) -> void: Shared.side_card(side, man))
	table.opened.connect(on.app.card)
	on.tabs(Rect2(32, 118, 804, 32), levels, 0, func(i: int) -> void: table.fill(men.slice(i * each, (i + 1) * each)))
	Press.make(on, Rect2(856, 558, 197, 46), "Call him up", func() -> void:
		if not table.things.is_empty():
			var answer := Season.call_up(on.world, table.things[table.at])
			on.app.again()
			on.app.say(answer), "main")
	Press.make(on, Rect2(1059, 558, 197, 46), "Release", func() -> void:
		if not table.things.is_empty():
			var answer := Season.release(on.world, table.things[table.at])
			on.app.again()
			on.app.say(answer), "plain")
	table.pick(0)
