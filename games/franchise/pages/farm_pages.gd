class_name FarmPages
extends RefCounted
## The pages about the farm clubs of pro baseball: the six teams, their leagues, the best prospects, the 40-man list,
## waivers, young players abroad and the Rule 5 draft. What is open stays open after a move (app.set_meta).

const ALL := Rect2(24, 112, 1232, 492)
const LEFT := Rect2(24, 112, 820, 492)
const SIDE := Rect2(856, 112, 400, 400)


static func sections() -> Array:
	return [["Farm clubs", teams], ["Farm leagues", leagues], ["Prospects", prospects], ["40-man list", forty], ["Waivers", waivers], ["Signings abroad", abroad], ["Rule 5", five]]


## What the front page of the section says about each page.
static func fact(w: World, name: String) -> Dictionary:
	var club := w.user
	match name:
		"Farm clubs":
			var best := Farm.top(w, 1, club)
			return {"words": "%s is next in line" % best[0].full(), "man": best[0], "club": club} if not best.is_empty() else {"words": "Six teams", "icon": "farm"}
		"Farm leagues":
			var first: Array = Farm.table(w, Farm.league_of(w, club, 1))[0]
			return {"words": "%s lead Triple-A" % Farm.team(w, first[0], 1).full(), "club": Farm.team(w, first[0], 1)}
		"Prospects":
			var top := Farm.top(w, 1)
			return {"words": "%s is number one" % top[0].full(), "man": top[0]} if not top.is_empty() else {"words": "The best young players", "icon": "star"}
		"40-man list":
			return {"words": "%d of %d places taken" % [FarmRules.forty(club), FarmRules.FORTY], "icon": "roster"}
		"Waivers":
			return {"words": "%d player%s to claim" % [w.waivers.size(), "" if w.waivers.size() == 1 else "s"] if not w.waivers.is_empty() else "Nobody right now", "icon": "moves"}
		"Signings abroad":
			return {"words": "$%.2f M of bonus money left" % club.bonus, "icon": "eye"}
		"Rule 5":
			return {"words": "%d of yours could be taken" % _mine_open(w).size(), "icon": "recruit"}
	return {"words": "", "icon": "farm"}


static func _mine_open(w: World) -> Array:
	return w.user.pool.filter(func(man: Man) -> bool: return FarmRules.exposed(man))


# What several pages need

static func _level(man: Man) -> String:
	return Farm.SHORT[man.farm] if man.listed == 0 else "%d-day" % man.listed


static func _season(man: Man) -> String:
	var level := Farm.main_level(man)
	return Farm.line(man.low[level], man.place) if level > 0 else "-"


static func _who() -> Array:
	return ["Player", 3.0, "man", func(man: Man) -> Man: return man, func(man: Man) -> String: return man.last]


static func _plays() -> Array:
	return ["Plays", 0.8, "num", func(man: Man) -> String: return man.place, func(man: Man) -> String: return man.place]


static func _age() -> Array:
	return ["Age", 0.7, "num", func(man: Man) -> int: return man.age, func(man: Man) -> int: return man.age]


static func _overall() -> Array:
	return ["Overall", 1.0, "overall", func(man: Man) -> int: return man.overall, func(man: Man) -> int: return man.overall]


static func _potential() -> Array:
	return ["Potential", 1.1, "grade", func(man: Man) -> String: return man.potential]


## A table with a card beside it. Comes back to the man who was chosen before.
static func _list(on: Canvas, place: Rect2, columns: Array, men: Array, side: Canvas, high := 40.0) -> DataTable:
	var table := DataTable.make(on, place, columns, men, high)
	table.chosen.connect(func(man: Man) -> void:
		on.app.set_meta("farm_man", man.id)
		Shared.side_card(side, man))
	table.opened.connect(on.app.card)
	return table


static func _return(on: Canvas, table: DataTable) -> void:
	var last: int = on.app.get_meta("farm_man", -1)
	var spot := table.things.find_custom(func(man: Man) -> bool: return man.id == last)
	table.pick(maxi(spot, 0))


static func _empty(on: Canvas, place: Rect2, words: String) -> void:
	on.paint(func(to: Canvas) -> void: on.look.say(to, place, words, on.look.strong, 20, on.look.quiet, HORIZONTAL_ALIGNMENT_CENTER))


## Buttons in rows below the card: [words, what it does with the man, kind].
static func _buttons(on: Canvas, table: DataTable, place: Rect2, across: int, all: Array) -> void:
	var rows := ceili(all.size() / float(across))
	var wide := (place.size.x - 6.0 * (across - 1)) / across
	var tall := (place.size.y - 6.0 * (rows - 1)) / rows
	for i in all.size():
		var at := Rect2(place.position + Vector2((i % across) * (wide + 6), (i / across) * (tall + 6)), Vector2(wide, tall))
		Press.make(on, at, all[i][0], func() -> void:
			if table.things.is_empty():
				return
			var answer: String = all[i][1].call(table.things[table.at])
			on.app.again()
			on.app.say(answer), all[i][2] if all[i].size() > 2 else "plain")


## A strip with a few big numbers: [[number, words], ...].
static func _numbers(on: Canvas, place: Rect2, all: Array) -> void:
	on.paint(func(to: Canvas) -> void:
		var look := on.look
		to.draw_rect(place, look.deep)
		var wide := place.size.x / all.size()
		for i in all.size():
			var spot := Rect2(place.position + Vector2(i * wide, 0), Vector2(wide, place.size.y))
			look.say(to, Rect2(spot.position + Vector2(0, 4), Vector2(wide, 34)), str(all[i][0]), look.head, 30, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
			look.say(to, Rect2(spot.position + Vector2(0, 36), Vector2(wide, 20)), all[i][1], look.label, 17, Color(1, 1, 1, 0.8), HORIZONTAL_ALIGNMENT_CENTER))


# Farm clubs

static func teams(on: Canvas) -> void:
	var w := on.world
	var club := on.club
	var look := on.look
	var level: int = clampi(on.app.get_meta("farm_level", 1), 1, 6)
	var side := on.sheet(SIDE)
	var men := Farm.squad(club, level)
	men.sort_custom(func(a: Man, b: Man) -> bool: return a.overall > b.overall)
	on.paint(func(to: Canvas) -> void: look.box_strip(to, LEFT))
	_head(on, Rect2(32, 156, 804, 62), club, level)
	var table := _list(on, Rect2(32, 222, 804, 376), [_who(), _plays(), _age(), _overall(), _potential(), ["This season", 2.3, "strong", _season], ["On 40-man", 1.1, "badge", func(man: Man) -> String: return "check" if man.forty else "", func(man: Man) -> int: return int(man.forty)]], men, side)
	on.tabs(Rect2(32, 118, 804, 32), Farm.LEVELS.slice(1), level - 1, func(i: int) -> void:
		on.app.set_meta("farm_level", i + 1)
		on.app.again())
	_buttons(on, table, Rect2(856, 518, 400, 86), 3, [
		["Call him up", func(man: Man) -> String: return Season.call_up(w, man), "main"],
		["Up a level", func(man: Man) -> String: return move(on, man, -1)],
		["Down a level", func(man: Man) -> String: return move(on, man, 1)],
		["Add to 40-man", func(man: Man) -> String: return FarmRules.add_forty(w, man)],
		["Assistant decides", func(man: Man) -> String:
			man.kept = false
			return "Your assistant decides where %s plays." % man.full()],
		["Release", func(man: Man) -> String: return Season.release(w, man)]])
	if men.is_empty():
		_empty(on, Rect2(32, 222, 804, 376), "Nobody plays here.")
	else:
		_return(on, table)


static func _head(on: Canvas, place: Rect2, club: Club, level: int) -> void:
	var w := on.world
	var look := on.look
	var team := Farm.team(w, club, level)
	var league := Farm.league_of(w, club, level)
	var order := Farm.table(w, league)
	var spot := order.find_custom(func(one: Array) -> bool: return one[0] == club) + 1
	var record := Farm.record(club, level)
	on.paint(func(to: Canvas) -> void:
		to.draw_rect(place, Look.dark_enough(team.primary, 5.0))
		Emblem.draw(to, team, Rect2(place.position + Vector2(8, 4), Vector2(54, 54)))
		look.say(to, Rect2(place.position + Vector2(74, 4), Vector2(480, 34)), team.full().to_upper(), look.head, 28, Color.WHITE)
		look.say(to, Rect2(place.position + Vector2(74, 36), Vector2(480, 22)), Farm.league_name(w, league), look.label, 18, Color(1, 1, 1, 0.85))
		look.say(to, Rect2(place.position + Vector2(540, 4), Vector2(252, 34)), "%d-%d" % [record[0], record[1]], look.head, 30, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
		look.say(to, Rect2(place.position + Vector2(540, 36), Vector2(252, 22)), "%s of %d" % [_place(spot), order.size()] if int(record[0]) + int(record[1]) > 0 else "Season not started", look.label, 18, Color(1, 1, 1, 0.85), HORIZONTAL_ALIGNMENT_RIGHT))


static func _place(spot: int) -> String:
	var end := "th" if spot % 100 in [11, 12, 13] else str({1: "st", 2: "nd", 3: "rd"}.get(spot % 10, "th"))
	return "%d%s" % [spot, end]


## The user puts somebody one level higher or lower. He stays there until the user says otherwise.
static func move(on: Canvas, man: Man, by: int) -> String:
	var to := man.farm + by
	if to < 1:
		return "Triple-A is the top of the farm. Use Call him up for the big club."
	if to > 6 or to == 6 and not Farm._young(man):
		return "The Dominican league is only for teenagers signed abroad." if to <= 6 else "There is nothing below this."
	if Farm.squad(man.club, to).size() >= Farm.MOST[to] + 6:
		return "%s is full. Move somebody out first." % Farm.team(on.world, man.club, to).full()
	man.farm = to
	man.kept = true
	on.app.set_meta("farm_level", to)
	on.app.set_meta("farm_man", man.id)
	return "%s now plays for %s in %s." % [man.full(), Farm.team(on.world, man.club, to).full(), Farm.LEVELS[to]]


## One farm team of any club.
static func team(on: Canvas, club: Club, level: int) -> void:
	var side := on.sheet(Rect2(856, 112, 400, 492))
	var men := Farm.squad(club, level)
	men.sort_custom(func(a: Man, b: Man) -> bool: return a.overall > b.overall)
	on.paint(func(to: Canvas) -> void: on.look.box_strip(to, LEFT))
	_head(on, Rect2(32, 120, 804, 62), club, level)
	var table := _list(on, Rect2(32, 188, 804, 410), [_who(), _plays(), _age(), _overall(), _potential(), ["This season", 2.3, "strong", _season]], men, side)
	table.pick(0)


# Farm leagues

static func leagues(on: Canvas) -> void:
	var w := on.world
	var look := on.look
	var all: Array = Farm.data(w)["leagues"]
	var id: String = on.app.get_meta("farm_league", Farm.league_of(w, on.club, 1))
	on.paint(func(to: Canvas) -> void: look.box_strip(to, Rect2(24, 112, 268, 492)))
	var list := DataTable.make(on, Rect2(30, 118, 256, 480), [["League", 2.6, "strong", func(one: Dictionary) -> String: return one["name"]], ["Level", 0.8, "num", func(one: Dictionary) -> String: return Farm.SHORT[int(one["level"])]]], all, 32)
	list.at = maxi(all.find_custom(func(one: Dictionary) -> bool: return one["id"] == id), 0)
	var middle := Rect2(304, 112, 540, 492)
	on.paint(func(to: Canvas) -> void: look.box_strip(to, middle))
	var named := func(one: Array) -> Club: return Farm.team(w, one[0], one[1])
	var table := DataTable.make(on, middle.grow(-8), [
		["Team", 3.6, "club", named, func(one: Array) -> String: return Farm.team(w, one[0], one[1]).city],
		["Belongs to", 1.1, "num", func(one: Array) -> String: return one[0].id],
		["Record", 1.0, "num", func(one: Array) -> String: return "%d-%d" % [Farm.record(one[0], one[1])[0], Farm.record(one[0], one[1])[1]], func(one: Array) -> float: return Farm.share(one[0], one[1])],
		["Share", 0.8, "num", func(one: Array) -> String: return ("%.3f" % Farm.share(one[0], one[1])).trim_prefix("0"), func(one: Array) -> float: return Farm.share(one[0], one[1])],
		["Last series", 1.1, "num", func(one: Array) -> String: return str(Farm.record(one[0], one[1])[2])]], Farm.table(w, id), 34)
	table.lit = func(one: Array) -> bool: return one[0] == on.club
	table.opened.connect(func(one: Array) -> void: on.app.dive(func(next: Canvas) -> void: team(next, one[0], one[1]), named.call(one).city))
	var side := on.sheet(Rect2(856, 112, 400, 492))
	var show := func() -> void:
		side.wipe()
		var arms := Farm.leaders(w, id, true)
		var bats := Farm.leaders(w, id, false)
		var past := w.farm_titles.filter(func(row: Array) -> bool: return row[1] == id)
		side.paint(func(to: Canvas) -> void:
			for part in 2:
				var men: Array = bats if part == 0 else arms
				var room := look.panel(to, Rect2(0, part * 212, 400, 204), "Best hitters" if part == 0 else "Best pitchers")
				if men.is_empty():
					look.say(to, room, "Too early to tell", look.strong, 18, look.quiet, HORIZONTAL_ALIGNMENT_CENTER)
				for i in men.size():
					var man: Man = men[i]
					var line := Rect2(room.position + Vector2(0, i * 31), Vector2(room.size.x, 30))
					Emblem.draw(to, Farm.team(w, man.club, man.farm) if man.farm > 0 else man.club, Rect2(line.position + Vector2(0, 2), Vector2(26, 26)))
					look.say(to, Rect2(line.position + Vector2(34, 0), Vector2(170, 30)), man.full(), look.strong, 17, look.ink)
					var level := int(all.filter(func(one: Dictionary) -> bool: return one["id"] == id)[0]["level"])
					look.say(to, line, Farm.line(man.low.get(level, {}), man.place), look.label, 17, look.quiet, HORIZONTAL_ALIGNMENT_RIGHT)
			var last := look.panel(to, Rect2(0, 424, 400, 68), "Last champions")
			look.say(to, last, "%s, %d" % [Farm.team(w, w.by_id(past[0][2]), int(past[0][3])).full(), past[0][0]] if not past.is_empty() else "The first season is still open", look.strong, 17, look.ink))
	list.chosen.connect(func(one: Dictionary) -> void:
		id = one["id"]
		on.app.set_meta("farm_league", id)
		table.fill(Farm.table(w, id))
		show.call())
	list.pick(list.at)


# Prospects

static func prospects(on: Canvas) -> void:
	var w := on.world
	var side := on.sheet(Rect2(856, 112, 400, 492))
	on.paint(func(to: Canvas) -> void: on.look.box_strip(to, LEFT))
	var every := Farm.top(w, 100)
	var mine := Farm.top(w, 30, on.club)
	var list := [every]
	var table := _list(on, Rect2(32, 156, 804, 440), [["Rank", 0.7, "bold", func(man: Man) -> int: return (list[0] as Array).find(man) + 1], _who(), _plays(), _age(), ["Team", 1.3, "club", func(man: Man) -> Club: return man.club], ["Level", 0.8, "num", _level, func(man: Man) -> int: return -man.farm], _overall(), _potential(), ["This season", 2.3, "strong", _season]], every, side)
	table.lit = func(man: Man) -> bool: return man.club == on.club and list[0] == every
	on.tabs(Rect2(32, 118, 804, 32), ["Top 100", "Your best 30"], 0, func(i: int) -> void:
		list[0] = mine if i else every
		table.fill(list[0]))
	table.pick(0)


# The 40-man list

static func forty(on: Canvas) -> void:
	var w := on.world
	var club := on.club
	var side := on.sheet(SIDE)
	on.paint(func(to: Canvas) -> void: on.look.box_strip(to, LEFT))
	var hurt := club.men.filter(func(man: Man) -> bool: return man.listed > 0).size()
	_numbers(on, Rect2(32, 120, 804, 62), [["%d/%d" % [FarmRules.forty(club), FarmRules.FORTY], "On the 40-man list"], ["%d/%d" % [FarmRules.active(club), Season.limit(w)], "Can play today"], [hurt, "Injured list"], ["$%.1f M" % (club.budget - club.payroll()), "Left to spend"]])
	var men: Array = club.men + club.pool.filter(func(man: Man) -> bool: return man.forty)
	men.sort_custom(func(a: Man, b: Man) -> bool: return a.farm * 1000 - a.overall < b.farm * 1000 - b.overall)
	var table := _list(on, Rect2(32, 188, 804, 364), [_who(), _plays(), _overall(), ["Where", 0.9, "num", _level, func(man: Man) -> int: return -man.farm],
		["Service", 1.5, "num", _service, func(man: Man) -> int: return man.service],
		["Options left", 1.2, "num", func(man: Man) -> String: return "None" if FarmRules.options_left(man) == 0 or man.service >= FarmRules.CONSENT else str(FarmRules.options_left(man)), func(man: Man) -> int: return FarmRules.options_left(man)],
		["Pay", 1.0, "num", func(man: Man) -> String: return Shared.money_text(man, false), func(man: Man) -> float: return man.pay]], men, side)
	var words: Array = ["Assistant places the farm players", "Assistant handles injuries and call-ups"]
	for i in 2:
		Press.make(on, Rect2(32 + i * 405, 558, 399, 40), "%s: %s" % [words[i], "on" if w.helper[i] else "off"], func() -> void:
			w.helper[i] = not w.helper[i]
			on.app.again()
			on.app.say("Your assistant %s." % ("takes care of it" if w.helper[i] else "leaves it to you")), "plain")
	_buttons(on, table, Rect2(856, 518, 400, 86), 3, [
		["Call him up", func(man: Man) -> String: return Season.call_up(w, man) if man.farm > 0 else "%s is with the big club." % man.full(), "main"],
		["Send down", func(man: Man) -> String: return Season.send_down(w, man) if man.farm == 0 else "%s is in the minors already." % man.full()],
		["To waivers", func(man: Man) -> String: return FarmRules.designate(w, man)],
		["Injured list", func(man: Man) -> String: return _hurt(w, man)],
		["Activate", func(man: Man) -> String: return FarmRules.activate(w, man) if man.listed > 0 else "%s isn't on the injured list." % man.full()],
		["Release", func(man: Man) -> String: return Season.release(w, man)]])
	_return(on, table)


static func _hurt(w: World, man: Man) -> String:
	if man.farm > 0:
		return "The injured list is for the big club."
	return FarmRules.to_list(w, man) if man.listed == 0 else "%s is on it already." % man.full()


static func _service(man: Man) -> String:
	return "%d yr %d d" % [man.service / FarmRules.YEAR, man.service % FarmRules.YEAR]


# Waivers

static func waivers(on: Canvas) -> void:
	var w := on.world
	var side := on.sheet(Rect2(856, 112, 400, 438))
	on.paint(func(to: Canvas) -> void: on.look.box_strip(to, LEFT))
	_numbers(on, Rect2(32, 120, 804, 62), [[w.waivers.size(), "On waivers"], ["%d/%d" % [FarmRules.forty(on.club), FarmRules.FORTY], "On your 40-man list"], ["$%.1f M" % (on.club.budget - on.club.payroll()), "Left to spend"]])
	if w.waivers.is_empty():
		_empty(on, Rect2(32, 188, 804, 410), "Nobody is on waivers. Look again during the season.")
		return
	var row := func(man: Man) -> Array: return w.waivers.filter(func(one: Array) -> bool: return one[0] == man)[0]
	var table := _list(on, Rect2(32, 188, 804, 410), [_who(), _plays(), _age(), _overall(), ["From", 1.3, "club", func(man: Man) -> Club: return row.call(man)[1]], ["Days left", 1.0, "num", func(man: Man) -> int: return maxi(FarmRules.WAIT - (w.today - int(row.call(man)[2])), 0)], ["Pay", 1.0, "num", func(man: Man) -> String: return Shared.money_text(man, false), func(man: Man) -> float: return man.pay], ["You claim", 1.0, "badge", func(man: Man) -> String: return "check" if row.call(man)[3] else ""]], w.waivers.map(func(one: Array) -> Man: return one[0]), side)
	_buttons(on, table, Rect2(856, 558, 400, 46), 1, [["Claim him, or take the claim back", func(man: Man) -> String:
		var one: Array = row.call(man)
		if one[1] == w.user:
			return "He is your own player. You have to wait."
		if not one[3] and FarmRules.forty(w.user) >= FarmRules.FORTY:
			return "Your 40-man list is full. Take somebody off it first."
		one[3] = not one[3]
		return "You claim %s. Clubs with a worse record go first." % man.full() if one[3] else "You leave %s alone." % man.full(), "main"]])
	_return(on, table)


# Abroad

static func abroad(on: Canvas) -> void:
	var w := on.world
	var side := on.sheet(Rect2(856, 112, 400, 438))
	on.paint(func(to: Canvas) -> void: on.look.box_strip(to, LEFT))
	_numbers(on, Rect2(32, 120, 804, 62), [["$%.2f M" % on.club.bonus, "Bonus money left"], [w.abroad.size(), "Still to sign"], [Farm.squad(on.club, 6).size(), "On your Dominican team"]])
	if w.abroad.is_empty():
		_empty(on, Rect2(32, 188, 804, 410), "Everybody has signed. A new group comes before next season.")
		return
	var table := _list(on, Rect2(32, 188, 804, 410), [["Rank", 0.7, "bold", func(man: Man) -> int: return man.rank, func(man: Man) -> int: return -man.rank], _who(), _plays(), _age(), ["From", 1.8, "text", func(man: Man) -> String: return man.state, func(man: Man) -> String: return man.state], ["Today", 0.8, "grade", func(man: Man) -> String: return man.today()], _potential(), ["Scouted", 1.4, "share", func(man: Man) -> float: return man.scouted, func(man: Man) -> int: return man.scouted], ["Bonus", 1.1, "num", func(man: Man) -> String: return "$%.2f M" % man.pay, func(man: Man) -> float: return man.pay]], w.abroad, side)
	_buttons(on, table, Rect2(856, 558, 400, 46), 2, [["Sign him", func(man: Man) -> String: return FarmRules.sign_abroad(w, man), "main"], ["Scout him", func(man: Man) -> String:
		man.wanted = not man.wanted
		return "Your scouts watch %s now." % man.full() if man.wanted else "Your scouts stop watching %s." % man.full()]])
	_return(on, table)


# The Rule 5 draft

static func five(on: Canvas) -> void:
	var w := on.world
	var look := on.look
	var all := Shared._space(on)
	var live: bool = w.phase == "rule5" and w.five.get("on", false)
	var side := on.sheet(Rect2(856, 112, 400, 438))
	on.paint(func(to: Canvas) -> void: look.box_strip(to, LEFT))
	var picks: Array = w.five.get("taken", [])
	_numbers(on, Rect2(32, 120, 804, 62), [["%d/%d" % [FarmRules.forty(on.club), FarmRules.FORTY], "On your 40-man list"], [_mine_open(w).size(), "Yours without cover"], [picks.size(), "Taken this winter" if w.phase == "rule5" else "Taken last time"]])
	var others := FarmRules.open_men(w).filter(func(man: Man) -> bool: return man.club != w.user)
	var mine := _mine_open(w)
	mine.sort_custom(func(a: Man, b: Man) -> bool: return Farm.value(a) > Farm.value(b))
	var columns: Array = [_who(), _plays(), _age(), ["Team", 1.3, "club", func(man: Man) -> Club: return man.club], ["Level", 0.8, "num", _level, func(man: Man) -> int: return -man.farm], _overall(), _potential(), ["This season", 2.3, "strong", _season]]
	var view: int = 1 if live else clampi(on.app.get_meta("farm_five", 0), 0, 2)
	var room := Rect2(32, 226, 804, 372)
	on.tabs(Rect2(32, 188, 804, 32), ["Yours to protect", "From other clubs", "Who was taken"], view, func(i: int) -> void:
		on.app.set_meta("farm_five", i)
		on.app.again())
	if view == 2:
		if picks.is_empty():
			_empty(on, room, "Nobody yet. The draft is held before camp.")
			return
		var rows := DataTable.make(on, room, [["Pick", 0.6, "num", func(one: Array) -> int: return one[0]], ["Team", 2.2, "club", func(one: Array) -> Club: return w.by_id(one[1])], ["Player", 2.4, "strong", func(one: Array) -> String: return one[4]], ["Plays", 0.8, "num", func(one: Array) -> String: return one[5]], ["Age", 0.7, "num", func(one: Array) -> int: return one[6]], ["Taken from", 2.2, "club", func(one: Array) -> Club: return w.by_id(one[2])]], picks, 34)
		rows.lit = func(one: Array) -> bool: return w.user.id in [one[1], one[2]]
		_rules(side)
		return
	var men: Array = others.slice(0, 200) if view == 1 else mine
	if men.is_empty():
		_empty(on, room, "Everybody of yours is safe." if view == 0 else "Nobody is open to other clubs.")
		_rules(side)
		return
	var table := _list(on, room, columns, men, side)
	if live:
		_buttons(on, table, Rect2(856, 558, 400, 46), 1, [["Take him", func(man: Man) -> String:
			var answer := FarmRules.take_five(w, man)
			if not FarmRules.go_five(w):
				w.phase = "camp"
			return answer, "main"]])
	elif view == 0:
		_buttons(on, table, Rect2(856, 558, 400, 46), 1, [["Protect: put him on the 40-man list", func(man: Man) -> String: return FarmRules.add_forty(w, man), "main"]])
	else:
		on.paint(func(to: Canvas) -> void: look.say(to, Rect2(856, 558, 400, 46), "You can pick when the draft is held, before camp.", look.label, 17, look.quiet, HORIZONTAL_ALIGNMENT_CENTER))
	table.pick(0)


static func _rules(side: Canvas) -> void:
	side.paint(func(to: Canvas) -> void:
		var look := side.look
		var room := look.panel(to, Rect2(Vector2.ZERO, side.size), "How it works")
		var lines: Array = ["Players who aren't on the 40-man list", "can be taken after four or five years.", "", "Whoever takes one has to keep him on", "the big club all season.", "", "If not, he goes back to his old club."]
		for i in lines.size():
			look.say(to, Rect2(room.position + Vector2(0, i * 28), Vector2(room.size.x, 28)), lines[i], look.strong, 18, look.ink))
