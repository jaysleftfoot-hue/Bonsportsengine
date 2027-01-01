class_name Baseball
extends RefCounted
## The pages that pro and college baseball share.

## Where the men stand on a field 1 wide and 1 high.
const SPOTS := {"C": Vector2(0.5, 0.93), "1B": Vector2(0.75, 0.60), "2B": Vector2(0.62, 0.42), "SS": Vector2(0.38, 0.42), "3B": Vector2(0.25, 0.60), "LF": Vector2(0.18, 0.22), "CF": Vector2(0.5, 0.10), "RF": Vector2(0.82, 0.22), "DH": Vector2(0.86, 0.90), "SP": Vector2(0.5, 0.66)}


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
		# Short and second are close together.
		plate.position.x += {"SS": -10.0, "2B": 10.0}.get(spot, 0.0)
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
		["Can play", 1.7, "num", func(row: Array) -> String: return row[0].places_text()],
		["Bats", 0.8, "num", func(row: Array) -> String: return row[0].bats],
		["Overall", 1.1, "overall", func(row: Array) -> int: return row[0].overall],
		["Average", 1.2, "num", func(row: Array) -> String: return Shared.show(row[0], "AVG")],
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
	Press.make(on, Rect2(1066, 116, 184, 32), "3D depth chart", on.app.show_chart, "main")
	Press.make(on, Rect2(32, 556, 140, 38), "Move up", move.bind(-1), "plain")
	Press.make(on, Rect2(178, 556, 140, 38), "Move down", move.bind(1), "plain")
	Press.make(on, Rect2(324, 556, 150, 38), "Next man up", func() -> void:
		var row: Array = order[chosen[0]]
		var bench := club.for_spot(row[1], row[0])
		if bench.size() < 2:
			on.app.say("Nobody on the bench plays there.")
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
