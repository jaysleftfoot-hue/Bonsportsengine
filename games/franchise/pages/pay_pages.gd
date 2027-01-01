class_name PayPages
extends RefCounted
## The contracts page of pro baseball: arbitration, how long everybody is under control and what more years cost, and
## how arbitration went at the other clubs.

const LIST := Rect2(32, 226, 804, 372)


static func page(on: Canvas) -> void:
	var w := on.world
	on.paint(func(to: Canvas) -> void: on.look.box_strip(to, FarmPages.LEFT))
	var open := PayRules.open_cases(w)
	var sides := [0, 0]
	for row: Array in w.cases:
		sides[0] += int(row[7] == "Club won")
		sides[1] += int(row[7] == "Player won")
	var early := "%d yr %d d" % [w.early / FarmRules.YEAR, w.early % FarmRules.YEAR] if w.early > 0 else "3 yr"
	FarmPages._numbers(on, Rect2(32, 120, 804, 62), [[open.size(), "Wait for your answer"] if w.phase == "arbitration" else [_next(w).size(), "In arbitration next"], [early, "Needed for arbitration"], ["%d-%d" % sides, "Clubs in hearings"], ["$%.1f M" % (w.user.budget - w.user.payroll()), "Left to spend"]])
	var key := "pay_view_" + w.phase
	var view: int = clampi(on.app.get_meta(key, 0 if w.phase == "arbitration" else 1), 0, 2)
	on.tabs(Rect2(32, 188, 804, 32), ["Arbitration", "Our contracts", "Around the league"], view, func(i: int) -> void:
		on.app.set_meta(key, i)
		on.app.again())
	match view:
		0: _cases(on, open, key)
		1: _ours(on)
		_: _others(on)


static func _next(w: World) -> Array:
	return w.user.men.filter(func(man: Man) -> bool: return PayRules.standing(w, man) == "Arbitration next" and man.asks <= 0.0)


static func _service() -> Array:
	return ["Service", 1.4, "num", FarmPages._service, func(man: Man) -> int: return man.service]


static func _cases(on: Canvas, open: Array, key: String) -> void:
	var w := on.world
	var live := not open.is_empty()
	var men := open if live else (_next(w) if PayRules.playing(w) else [])
	var side := on.sheet(FarmPages.SIDE)
	if men.is_empty():
		FarmPages._empty(on, LIST, "Everybody has his answer." if w.phase == "arbitration" else "Nobody goes to arbitration next.")
		_rules(side)
		return
	men.sort_custom(func(a: Man, b: Man) -> bool: return a.overall > b.overall)
	var about := func(man: Man) -> float: return PayRules.fair(w, man)
	var columns: Array = [FarmPages._who(), FarmPages._plays(), FarmPages._overall(), _service(), ["Had", 0.9, "num", func(man: Man) -> String: return Shared.money_text(man, false), func(man: Man) -> float: return man.pay], ["Players like him", 1.5, "num", func(man: Man) -> String: return "$%.1f M" % about.call(man), about]]
	if live:
		columns.append(["He asks", 1.0, "num", func(man: Man) -> String: return "$%.1f M" % man.asks, func(man: Man) -> float: return man.asks])
	var table := FarmPages._list(on, LIST, columns, men, side)
	if live:
		FarmPages._buttons(on, table, Rect2(856, 518, 400, 86), 3, [
			["Meet halfway", func(man: Man) -> String: return PayRules.agree(w, man), "main"],
			["Sign for longer", func(_man: Man) -> String:
				on.app.set_meta(key, 1)
				return "Choose how many years."],
			["Let him go", func(man: Man) -> String: return PayRules.let_go(w, man)],
			["Hearing, low", func(man: Man) -> String: return PayRules.hearing(w, man, 0)],
			["Hearing, fair", func(man: Man) -> String: return PayRules.hearing(w, man, 1)],
			["Hearing, high", func(man: Man) -> String: return PayRules.hearing(w, man, 2)]])
	else:
		on.paint(func(to: Canvas) -> void: on.look.say(to, Rect2(856, 518, 400, 86), "You settle this after the season.", on.look.label, 18, on.look.quiet, HORIZONTAL_ALIGNMENT_CENTER))
	FarmPages._return(on, table)


static func _ours(on: Canvas) -> void:
	var w := on.world
	var men: Array = w.user.men + w.user.pool.filter(func(man: Man) -> bool: return man.forty)
	men.sort_custom(func(a: Man, b: Man) -> bool: return a.overall > b.overall)
	var side := on.sheet(FarmPages.SIDE)
	var years := [clampi(on.app.get_meta("pay_years", 3), 1, 7)]
	var asks := func(man: Man) -> String:
		var no := PayRules.wont(w, man)
		return no if no != "" else "$%.1f M a year" % PayRules.price_for(w, man, years[0])
	var table := FarmPages._list(on, LIST, [FarmPages._who(), FarmPages._plays(), FarmPages._overall(), ["Pay", 0.9, "num", func(man: Man) -> String: return Shared.money_text(man, false), func(man: Man) -> float: return man.pay],
		["Now", 1.7, "text", func(man: Man) -> String: return PayRules.standing(w, man), func(man: Man) -> int: return PayRules.last_year(w, man)],
		["Free after", 1.0, "num", func(man: Man) -> int: return PayRules.free_year(w, man), func(man: Man) -> int: return PayRules.free_year(w, man)],
		["For more years", 1.9, "text", asks, func(man: Man) -> float: return PayRules.price_for(w, man, years[0]) if PayRules.wont(w, man) == "" else -1.0]], men, side)
	on.tabs(Rect2(856, 518, 400, 36), ["1 year", "2", "3", "4", "5", "6", "7"], years[0] - 1, func(i: int) -> void:
		years[0] = i + 1
		on.app.set_meta("pay_years", i + 1)
		table.queue_redraw())
	FarmPages._buttons(on, table, Rect2(856, 560, 400, 44), 1, [["Sign him for that long", func(man: Man) -> String: return PayRules.extend(w, man, years[0]), "main"]])
	FarmPages._return(on, table)


static func _others(on: Canvas) -> void:
	var w := on.world
	var side := on.sheet(Rect2(856, 112, 400, 492))
	_rules(side)
	if w.cases.is_empty():
		FarmPages._empty(on, LIST, "Nothing yet. Arbitration comes after the awards.")
		return
	var rows := w.cases.duplicate()
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[3] > b[3])
	var money := func(i: int) -> Callable: return func(row: Array) -> String: return "$%.1f M" % row[i] if row[i] > 0.0 else "-"
	var table := DataTable.make(on, LIST, [["Team", 2.1, "club", func(row: Array) -> Club: return w.by_id(row[0])], ["Player", 2.2, "strong", func(row: Array) -> String: return row[1]], ["Plays", 0.8, "num", func(row: Array) -> String: return row[2]], ["Overall", 1.0, "overall", func(row: Array) -> int: return row[3]], ["Asked", 1.0, "num", money.call(4)], ["Gets", 1.0, "num", money.call(6)], ["How", 1.3, "text", func(row: Array) -> String: return row[7]]], rows, 34)
	table.lit = func(row: Array) -> bool: return row[0] == w.user.id


static func _rules(side: Canvas) -> void:
	side.paint(func(to: Canvas) -> void:
		var look := side.look
		var room := look.panel(to, Rect2(Vector2.ZERO, side.size), "How it works")
		var lines: Array = ["Up to three years: the lowest pay.", "Three to six years: arbitration.", "After six years: he can go anywhere.", "", "In arbitration you both name a number.", "Meet halfway, or go to a hearing. There", "one of the two numbers wins.", "", "A low number saves more, but loses", "more often. A hearing hurts his morale."]
		for i in lines.size():
			look.say(to, Rect2(room.position + Vector2(0, i * 28), Vector2(room.size.x, 28)), lines[i], look.strong, 18, look.ink))
