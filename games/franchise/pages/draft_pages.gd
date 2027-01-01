class_name DraftPages
extends RefCounted
## Pro baseball's draft in July: who picks when before it, and who went where after it.

const LIST := Rect2(32, 156, 804, 440)


static func year(on: Canvas) -> void:
	var w := on.world
	on.paint(func(to: Canvas) -> void: on.look.box_strip(to, Rect2(24, 112, 820, 492)))
	if w.picked.is_empty():
		_order(on)
	else:
		_results(on)


static func _order(on: Canvas) -> void:
	var w := on.world
	var look := on.look
	var rows: Array = []
	for i in w.slots.size():
		if int(w.slot_rounds[i]) > 1:
			break
		rows.append([i + 1, w.slots[i], "First round" if int(w.slot_rounds[i]) == 1 else "Extra pick for a free agent"])
	on.paint(func(to: Canvas) -> void:
		look.say(to, Rect2(40, 118, 780, 32), "Who picks when", look.head, 24, look.ink)
		var room := look.panel(to, Rect2(856, 112, 400, 438), "The draft")
		var lines: Array = [["When", w.date_text(w.draft_day, true) if w.phase == "season" else "In July"], ["Rounds", str(Season.DRAFT_ROUNDS[w.sport])], ["Your first pick", World.ordinal(w.slots.find(w.user) + 1) if w.user in w.slots else "-"], ["Your picks", str(w.slots.count(w.user))], ["On your board", str(w.prospects.filter(func(man: Man) -> bool: return man.wanted).size())]]
		for i in lines.size():
			var line := Rect2(room.position + Vector2(0, i * 42), Vector2(room.size.x, 40))
			look.say(to, line, lines[i][0], look.label, 19, look.quiet)
			look.say(to, line, lines[i][1], look.strong, 18, look.ink, HORIZONTAL_ALIGNMENT_RIGHT)
		var words := ["A lottery decides the first six picks.", "The season stops on draft day.", "Your picks can play the same day.", "Then next year's class arrives."]
		for i in words.size():
			look.say(to, Rect2(room.position + Vector2(0, 236 + i * 32), Vector2(room.size.x, 30)), words[i], look.body, 16, look.ink))
	if rows.is_empty():
		FarmPages._empty(on, LIST, "The order comes after the season.")
	else:
		var table := DataTable.make(on, LIST, [["Pick", 0.6, "bold", func(one: Array) -> int: return one[0]], ["Team", 2.6, "club", func(one: Array) -> Club: return one[1]], ["Round", 2.4, "text", func(one: Array) -> String: return one[2]]], rows, 38)
		table.at = -1
		table.lit = func(one: Array) -> bool: return one[1] == w.user
	Press.make(on, Rect2(856, 558, 400, 46), "Open the draft board", func() -> void: on.app.visit("Draft board"), "main")


static func _results(on: Canvas) -> void:
	var w := on.world
	var side := on.sheet(Rect2(856, 112, 400, 492))
	var by := {}
	for man in w.everybody():
		by[man.id] = man
	var all := w.picked.duplicate()
	all.reverse()
	var mine := all.filter(func(one: Array) -> bool: return one[1] == w.user.id)
	var where := func(one: Array) -> String:
		var man: Man = by.get(one[2])
		return "Let go" if man == null or man.club == null else Farm.LEVELS[man.farm]
	var now := func(one: Array) -> int: return (by[one[2]] as Man).overall if by.has(one[2]) else 0
	var lists: Array = [mine, all.slice(0, w.clubs.size()), all]
	var view: int = clampi(on.app.get_meta("draft_view", 0), 0, 2)
	var table := DataTable.make(on, LIST, [["Pick", 0.7, "bold", func(one: Array) -> int: return one[0], func(one: Array) -> int: return -one[0]], ["Team", 2.3, "club", func(one: Array) -> Club: return w.by_id(one[1])], ["Player", 2.6, "strong", func(one: Array) -> String: return one[3]], ["Plays", 0.8, "num", func(one: Array) -> String: return one[4]], ["Overall", 1.0, "overall", now, now], ["Where he is", 1.5, "text", where]], lists[view], 38)
	table.lit = func(one: Array) -> bool: return one[1] == w.user.id and lists[on.app.get_meta("draft_view", 0)] != mine
	table.chosen.connect(func(one: Array) -> void:
		side.wipe()
		if by.has(one[2]):
			Shared.side_card(side, by[one[2]]))
	table.opened.connect(func(one: Array) -> void:
		if by.has(one[2]):
			on.app.card(by[one[2]]))
	on.tabs(Rect2(32, 118, 804, 32), ["Your picks", "First round", "All picks"], view, func(i: int) -> void:
		on.app.set_meta("draft_view", i)
		table.fill(lists[i])
		table.pick(0))
	table.pick(0)
