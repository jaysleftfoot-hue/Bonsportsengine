class_name Numbers
extends RefCounted
## The advanced stats of baseball: a second page next to the leaders, for people who like their numbers deep.

const GROUPS: Array = [
	["Hitters", "bat", [
		["Value", ["WAR", "wRC+", "Batting", "Running", "Fielding", "Position"]],
		["Hitting", ["wOBA", "OPS+", "OBP", "SLG", "ISO", "wRC", "RC/27"]],
		["Discipline", ["BB%", "K%", "BB/K", "HR%", "TTO%", "XBH%"]],
		["Clutch and luck", ["WPA", "RE24", "Clutch", "LI", "RISP", "BABIP"]],
		["Speed and splits", ["PwrSpd", "SB%", "SecA", "GDP", "vs LHP", "vs RHP"]]]],
	["Starters", "SP", [
		["Value", ["WAR", "RA9-WAR", "FIP", "FIP-", "ERA-", "ERA+"]],
		["Stuff", ["K%", "BB%", "K-BB%", "kwERA", "K/9", "BB/9", "HR/9"]],
		["Luck", ["ERA", "FIP", "E-F", "BABIP", "LOB%", "Opp AVG"]],
		["Starts", ["QS", "QS%", "GmSc", "IP/GS", "CG", "SHO"]],
		["Clutch and splits", ["WPA", "RE24", "Opp RISP", "Opp wOBA", "vs LHB", "vs RHB"]]]],
	["Relievers", "RP", [
		["Value", ["WAR", "RA9-WAR", "FIP", "FIP-", "ERA-", "WHIP"]],
		["Stuff", ["K%", "BB%", "K-BB%", "kwERA", "K/9", "BB/9", "HR/9"]],
		["Luck", ["ERA", "FIP", "E-F", "BABIP", "LOB%", "Opp AVG"]],
		["Late innings", ["SD", "MD", "SV", "HLD", "BS", "LI"]],
		["Clutch and splits", ["WPA", "RE24", "Opp RISP", "Opp wOBA", "vs LHB", "vs RHB"]]]],
	["Teams", "team", [
		["Value", ["Hit WAR", "Pitch WAR", "wRC+", "Team FIP-", "DER"]],
		["Luck", ["Record", "By runs", "Luck", "Run diff", "Pen WPA"]]]]]
## The bars beside the table: how he compares with the regulars.
const BARS := {
	"bat": ["WAR", "wRC+", "wOBA", "ISO", "BB%", "K%", "BABIP", "WPA", "Running", "Fielding"],
	"SP": ["WAR", "FIP", "ERA-", "K%", "BB%", "K-BB%", "HR/9", "LOB%", "GmSc", "WPA"],
	"RP": ["WAR", "FIP", "ERA-", "K%", "BB%", "K-BB%", "HR/9", "LOB%", "LI", "WPA"]}


static func page(on: Canvas) -> void:
	var look := on.look
	var all := Shared._space(on)
	var deep := DeepStats.make(on.world)
	var left := Rect2(all.position, Vector2(all.size.x - 382, all.size.y))
	var side := on.sheet(Rect2(all.end.x - 370, all.position.y, 370, all.size.y))
	# Group, tab, whose men, and whether the side shows what the numbers mean
	var at := {"group": 0, "tab": 0, "mine": false, "all": false, "words": false, "thing": null}
	on.paint(func(to: Canvas) -> void: look.box_strip(to, left))
	var part := func() -> Array: return GROUPS[at["group"]]
	var names := func() -> Array: return part.call()[2][at["tab"]][1]
	var of := func(thing: Variant) -> Dictionary: return deep.team(thing) if thing is Club else deep.of(thing)
	var value := func(thing: Variant, name: String) -> float:
		var much: Variant = of.call(thing).get(name, NAN)
		if much is String:
			return (thing as Club).share() if name == "Record" else float(much.get_slice("-", 0))
		return (-INF if not DeepStats.less(name, part.call()[1]) else INF) if is_nan(much) else much
	var rows := func() -> Array:
		var found: Array = deep.clubs.duplicate() if part.call()[1] == "team" else deep.men(part.call()[1], at["all"] or at["mine"])
		if at["mine"] and part.call()[1] != "team":
			found = found.filter(func(man: Man) -> bool: return man.club == on.club)
		var first: String = names.call()[0]
		var low: bool = first != "Record" and DeepStats.less(first, part.call()[1])
		var keyed: Array = found.map(func(thing: Variant) -> Array: return [value.call(thing, first), thing])
		keyed.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] if low else a[0] > b[0])
		return keyed.map(func(row: Array) -> Variant: return row[1])
	var columns := func() -> Array:
		var made: Array = [["Team", 3.0, "club", func(club: Club) -> Club: return club]] if part.call()[1] == "team" else [["Player", 2.5, "man", func(man: Man) -> Man: return man, func(man: Man) -> String: return man.last], ["Team", 0.8, "text", func(man: Man) -> String: return man.club.id]]
		if part.call()[1] == "bat":
			made.append(["Plays", 0.7, "num", func(man: Man) -> String: return man.place, func(man: Man) -> String: return man.place])
		for name: String in names.call():
			var plain: bool = name in ["Record", "By runs"]
			made.append([name.replace("Batting", "Bat").replace("Fielding", "Glove").replace("Position", "Pos."), 1.0, "num", func(thing: Variant) -> String: return str(of.call(thing).get(name, "-")) if plain else DeepStats.write(name, of.call(thing).get(name, NAN)), func(thing: Variant) -> float: return value.call(thing, name)])
		return made
	var table := DataTable.make(on, Rect2(left.position + Vector2(8, 84), left.size - Vector2(16, 120)), columns.call(), rows.call(), 34)
	table.lit = func(thing: Variant) -> bool: return (thing if thing is Club else (thing as Man).club) == on.club
	var beside := func(thing: Variant) -> void:
		at["thing"] = thing
		if at["words"] or thing == null:
			_words(side, names.call())
		elif thing is Club:
			_club(side, deep, thing)
		else:
			_man(side, deep, thing)
		Press.make(side, Rect2(12, side.size.y - 44, side.size.x - 24, 34), "Back to the numbers" if at["words"] else "What do these mean?", at["turn"], "plain")
	at["turn"] = func() -> void:
		at["words"] = not at["words"]
		beside.call(at["thing"])
	table.chosen.connect(beside)
	table.opened.connect(func(thing: Variant) -> void:
		if thing is Man:
			on.app.card(thing)
		else:
			on.app.dive(func(next: Canvas) -> void: Office.club_page(next, thing), (thing as Club).city))
	var again := func() -> void:
		at["thing"] = null
		table.fill(rows.call(), columns.call())
		if at["thing"] == null:
			beside.call(null)
		on.queue_redraw()
	# The second row of buttons changes with the first, so it lives on a sheet of its own.
	var row := on.sheet(Rect2(left.position + Vector2(8, 44), Vector2(left.size.x - 16, 32)))
	var tabs := func() -> void:
		row.wipe()
		row.tabs(Rect2(Vector2.ZERO, row.size), part.call()[2].map(func(one: Array) -> String: return one[0]), at["tab"], func(i: int) -> void:
			at["tab"] = i
			again.call())
	on.tabs(Rect2(left.position + Vector2(8, 8), Vector2(500, 32)), GROUPS.map(func(one: Array) -> String: return one[0]), 0, func(i: int) -> void:
		at["group"] = i
		at["tab"] = 0
		tabs.call()
		again.call())
	on.tabs(Rect2(left.position + Vector2(524, 8), Vector2(left.size.x - 532, 32)), ["Regulars", "Everybody", "My team"], 0, func(i: int) -> void:
		at["all"] = i == 1
		at["mine"] = i == 2
		again.call())
	on.paint(func(to: Canvas) -> void:
		var words := "Click a heading to sort. 100 is this league's average in every stat with a + or a -."
		if table.things.is_empty():
			words = "Nobody has played enough yet. Come back after a few games."
		elif deep.part:
			words = "Homers allowed, WPA and splits are counted since your last update, so they are complete from next season on."
		look.say(to, Rect2(left.position.x + 14, left.end.y - 32, left.size.x - 28, 26), words, look.body, 15, look.quiet))
	tabs.call()
	table.pick(0)
	if table.things.is_empty():
		beside.call(null)


static func _top(side: Canvas, name: String, under: String, club: Club) -> void:
	var look := side.look
	side.wipe()
	side.paint(func(to: Canvas) -> void:
		to.draw_rect(Rect2(Vector2.ZERO, side.size), look.box)
		to.draw_rect(Rect2(0, 0, side.size.x, 62), look.deep)
		if club:
			Emblem.draw(to, club, Rect2(side.size.x - 58, 8, 46, 46))
		look.say(to, Rect2(14, 6, side.size.x - 78, 32), name.to_upper(), look.head, 25, Color.WHITE)
		look.say(to, Rect2(14, 35, side.size.x - 78, 22), under, look.label, 17, Color(1, 1, 1, 0.85)))


static func _man(side: Canvas, deep: DeepStats, man: Man) -> void:
	var look := side.look
	var plain := man.stats
	var line := "%s, %s ERA, %s innings" % [plain["W-L"], "%.2f" % plain["ERA"], plain["IP"]] if man.place in DeepStats.ARMS else "%s, %d homers, %d RBI" % [("%.3f" % plain["AVG"]).trim_prefix("0"), plain["HR"], plain["RBI"]]
	_top(side, man.full(), "%s   %s" % [man.place, line], man.club)
	side.paint(func(to: Canvas) -> void:
		look.say(to, Rect2(14, 66, side.size.x - 28, 22), "Better than how many of 100 regulars", look.label, 16, look.quiet)
		_bars(to, Rect2(14, 92, side.size.x - 28, side.size.y - 144), deep, man))


static func _bars(to: Canvas, room: Rect2, deep: DeepStats, man: Man) -> void:
	var look := to.look
	var numbers := deep.of(man)
	var bars: Array = BARS[man.place if man.place in DeepStats.ARMS else "bat"]
	var step := room.size.y / bars.size()
	var big := minf(13, step / 2 - 1)
	for i in bars.size():
		var name: String = bars[i]
		var y := room.position.y + i * step
		var beats := deep.beats(man, name)
		look.say(to, Rect2(room.position.x, y, 84, step), name, look.label, 17, look.quiet)
		var track := Rect2(room.position.x + 86, y + step / 2 - 5, room.size.x - 164, 10)
		to.draw_rect(track, look.veil(0.10))
		if beats > 0:
			var color := Color("4f86d9").lerp(Color("9aa3ae"), beats / 50.0) if beats < 50 else Color("9aa3ae").lerp(Color("e5493f"), (beats - 50) / 50.0)
			to.draw_rect(Rect2(track.position, Vector2(track.size.x * beats / 100.0, 10)), color)
			var spot := Vector2(track.position.x + track.size.x * clampf(beats / 100.0, 0.06, 0.94), y + step / 2)
			to.draw_circle(spot, big, color, true, -1, true)
			look.say(to, Rect2(spot - Vector2(13, 13), Vector2(26, 26)), str(beats), look.strong, 14, Look.ink_on(color), HORIZONTAL_ALIGNMENT_CENTER)
		look.say(to, Rect2(room.end.x - 70, y, 70, step), DeepStats.write(name, numbers.get(name, NAN)), look.strong, 17, look.ink, HORIZONTAL_ALIGNMENT_RIGHT)


## The advanced side of a player card: how he compares, every number, and his years. leave gets the tab to go back to.
static func card(on: Canvas, man: Man, leave: Callable) -> void:
	var look := on.look
	var sheet := on.sheet(Rect2(366, 112, 890, 492))
	# Clicks must not fall through to the card under it.
	sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	var deep := DeepStats.make(on.world)
	var numbers := deep.of(man)
	var groups: Array = []
	for group: Array in GROUPS:
		if group[1] == (man.place if man.place in DeepStats.ARMS else "bat"):
			groups = group[2]
	var years: Array = []
	var mark := "FIP-" if man.place in DeepStats.ARMS else "wRC+"
	if not numbers.is_empty():
		years.append([on.world.year, man.club.id, deep.short(man)])
	var sum := 0.0
	for year: Array in man.past:
		if year.size() > 5 and not (year[5] as Array).is_empty() and not (year[0] == on.world.year and not years.is_empty()):
			years.append([year[0], year[1], year[5]])
	for year: Array in years:
		sum += year[2][0]
	sheet.paint(func(to: Canvas) -> void:
		look.panel(to, Rect2(0, 0, 890, 492), "Advanced stats", "This season against the league's regulars")
		if numbers.is_empty():
			look.say(to, Rect2(0, 200, 890, 40), "He hasn't played yet this season.", look.strong, 20, look.quiet, HORIZONTAL_ALIGNMENT_CENTER)
			return
		look.say(to, Rect2(16, 76, 420, 22), "Better than how many of 100 regulars", look.label, 16, look.quiet)
		_bars(to, Rect2(16, 98, 420, 262), deep, man)
		# Year by year
		to.draw_rect(Rect2(12, 368, 428, 24), Color(look.mark, 0.18))
		var spots: Array = [20, 78, 214, 286, 362]
		var heads: Array = ["Year", "Team", "WAR", mark, "WPA"]
		for i in 5:
			look.say(to, Rect2(spots[i], 368, 70, 24), heads[i], look.label, 16, look.ink, HORIZONTAL_ALIGNMENT_LEFT if i < 2 else HORIZONTAL_ALIGNMENT_RIGHT)
		var shown := years.slice(0, 3)
		for i in shown.size():
			var y := 394.0 + i * 23
			var cells: Array = [str(shown[i][0]), shown[i][1], "%.1f" % shown[i][2][0], str(shown[i][2][1]), "%+.2f" % shown[i][2][2]]
			for k in 5:
				look.say(to, Rect2(spots[k], y, 70, 23), cells[k], look.strong if k > 1 else look.label, 17, look.ink, HORIZONTAL_ALIGNMENT_LEFT if k < 2 else HORIZONTAL_ALIGNMENT_RIGHT)
		if years.size() > 1:
			to.draw_rect(Rect2(12, 464, 428, 1), look.veil(0.2))
			look.say(to, Rect2(20, 465, 200, 24), "Career, %d years" % years.size(), look.label, 17, look.quiet)
			look.say(to, Rect2(214, 465, 70, 24), "%.1f" % sum, look.head, 20, look.mark, HORIZONTAL_ALIGNMENT_RIGHT)
		# Every number, by what it is about
		var tall := 444.0 / groups.size()
		for i in groups.size():
			var y := 40.0 + i * tall
			to.draw_rect(Rect2(452, y, 426, 24), Color(look.mark, 0.18))
			look.say(to, Rect2(460, y, 400, 24), (groups[i][0] as String).to_upper(), look.label, 16, look.ink)
			var names: Array = groups[i][1]
			var wide := 426.0 / names.size()
			for k in names.size():
				var name: String = names[k]
				look.say(to, Rect2(452 + k * wide, y + 26, wide, 30), DeepStats.write(name, numbers.get(name, NAN)), look.head, 23, look.ink, HORIZONTAL_ALIGNMENT_CENTER)
				look.say(to, Rect2(452 + k * wide, y + 54, wide, 20), name, look.label, 15, look.quiet, HORIZONTAL_ALIGNMENT_CENTER))
	sheet.tabs(Rect2(12, 38, 428, 32), ["Overview", "All ratings", "Advanced"], 2, func(i: int) -> void:
		if i == 2:
			return
		sheet.queue_free()
		leave.call(i))


static func _club(side: Canvas, deep: DeepStats, club: Club) -> void:
	var look := side.look
	var numbers := deep.team(club)
	_top(side, club.name, club.record(), club)
	var best := club.men.filter(func(man: Man) -> bool: return not deep.of(man).is_empty())
	best.sort_custom(func(a: Man, b: Man) -> bool: return deep.of(a)["WAR"] > deep.of(b)["WAR"])
	side.paint(func(to: Canvas) -> void:
		var luck := float(numbers.get("Luck", 0.0))
		var words := "By its runs this is a %s team." % numbers.get("By runs", "0-0")
		words += " It has been lucky." if luck > 2 else (" It has been unlucky." if luck < -2 else "")
		look.say(to, Rect2(14, 70, side.size.x - 28, 26), words, look.body, 16, look.ink)
		look.say(to, Rect2(14, 104, 200, 22), "Most WAR", look.label, 16, look.quiet)
		for i in mini(best.size(), 9):
			var man: Man = best[i]
			var y := 128.0 + i * 33
			look.say(to, Rect2(14, y, 40, 30), man.place, look.label, 16, look.quiet)
			look.say(to, Rect2(56, y, side.size.x - 130, 30), man.full(), look.strong, 17, look.ink)
			look.say(to, Rect2(side.size.x - 74, y, 60, 30), DeepStats.write("WAR", deep.of(man)["WAR"]), look.strong, 18, look.mark, HORIZONTAL_ALIGNMENT_RIGHT))


## What every number in the open list means.
static func _words(side: Canvas, names: Array) -> void:
	var look := side.look
	_top(side, "What they mean", "In plain English", null)
	var y := 72.0
	var step := (side.size.y - 72 - 50) / names.size()
	for name: String in names:
		var about: String = {"Record": "Wins and losses.", "By runs": "The record its runs scored and allowed would usually give."}.get(name, DeepStats.ABOUT.get(name, ["", false, ""])[2])
		var at := y
		side.paint(func(to: Canvas) -> void:
			look.say(to, Rect2(14, at, 86, 24), name, look.strong, 17, look.mark)
			to.draw_multiline_string(look.body, Vector2(104, at + 17), about, HORIZONTAL_ALIGNMENT_LEFT, side.size.x - 116, 15, 3, look.ink))
		y += step
