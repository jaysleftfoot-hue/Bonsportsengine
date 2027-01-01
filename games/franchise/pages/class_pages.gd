class_name ClassPages
extends RefCounted
## The two ends of a draft class file: a college franchise exports its leavers, a pro franchise imports them.


## In college: who goes to the pros, and the button that writes them down.
static func leaving(on: Canvas) -> void:
	var look := on.look
	var w := on.world
	var all := Shared._space(on)
	var final := w.phase in ["signing", "camp"] and w.left_year == w.year
	var rows: Array = w.left if final else DraftClass.leavers(w).map(func(man: Man) -> Dictionary: return DraftClass.describe(w, man))
	var left := Rect2(all.position, Vector2(all.size.x - 382, all.size.y))
	var right := Rect2(all.end.x - 370, all.position.y, 370, all.size.y)
	var mine := rows.filter(func(row: Dictionary) -> bool: return row["school"] == w.user.city)
	on.paint(func(to: Canvas) -> void:
		look.panel(to, left, "%d draft class" % w.year, "%d players leave college" % rows.size() if final else "If the season ended today")
		var room := look.panel(to, right, "For your pro franchise")
		look.tell(to, Rect2(room.position, Vector2(room.size.x, 120)), "Export this class to a file. Then open a pro %s franchise, go to %s and press Import draft class." % [w.sport, "Moves, Scouting" if w.sport != Sport.BASEBALL else "Moves, Draft board"], 16, look.ink)
		if not final:
			look.tell(to, Rect2(room.position + Vector2(0, 126), Vector2(room.size.x, 90)), "The class is final after signing day. Until then you can export it as it looks today.", 15, look.quiet)
		look.say(to, Rect2(room.position + Vector2(0, 220), Vector2(room.size.x, 28)), "Your players in it: %d" % mine.size(), look.strong, 17, look.mark)
		for i in mini(mine.size(), 4):
			look.say(to, Rect2(room.position + Vector2(0, 250 + i * 24), Vector2(room.size.x, 24)), "%s %s, %s" % [mine[i]["first"], mine[i]["last"], mine[i]["position"]], look.body, 16, look.ink))
	var number := {}
	for i in rows.size():
		number[rows[i]["sealed"]] = i + 1
	var by_city := {}
	for club in w.clubs:
		by_city[club.city] = club
	var table := DataTable.make(on, Rect2(left.position + Vector2(8, 42), left.size - Vector2(16, 50)), [["Rank", 0.7, "num", func(row: Dictionary) -> int: return number[row["sealed"]], func(row: Dictionary) -> int: return -number[row["sealed"]]], ["Player", 2.4, "strong", func(row: Dictionary) -> String: return "%s %s" % [row["first"], row["last"]], func(row: Dictionary) -> String: return row["last"]], ["Plays", 0.8, "num", func(row: Dictionary) -> String: return row["position"], func(row: Dictionary) -> String: return row["position"]], ["School", 2.3, "club", func(row: Dictionary) -> Club: return by_city.get(row["school"])], ["Class", 0.9, "num", func(row: Dictionary) -> String: return (row["class"] as String).left(2)], ["Overall", 1.0, "overall", func(row: Dictionary) -> int: return row["overall"], func(row: Dictionary) -> int: return row["overall"]], ["Potential", 1.1, "grade", func(row: Dictionary) -> String: return row["potential"]]], rows, Shared._row(on))
	table.lit = func(row: Dictionary) -> bool: return row["school"] == w.user.city
	Press.make(on, Rect2(right.position.x + 12, right.end.y - 60, 346, 48), "Export draft class", func() -> void:
		var path := DraftClass.write(w, rows, final)
		on.app.say("Saving the class didn't work. Is the disk full?" if path == "" else "Exported %d players as %s." % [rows.size(), path.get_file()]), "main")
	Press.make(on, Rect2(right.position.x + 12, right.end.y - 106, 346, 40), "Open the folder", folder, "plain")


## In the pros: which file to draft from.
static func bring(on: Canvas) -> void:
	var look := on.look
	var w := on.world
	var all := Shared._space(on)
	var files := DraftClass.list(w.sport)
	var left := Rect2(all.position, Vector2(all.size.x - 382, all.size.y))
	var right := Rect2(all.end.x - 370, all.position.y, 370, all.size.y)
	var side := on.sheet(right)
	on.paint(func(to: Canvas) -> void: look.panel(to, left, "Draft classes on this computer"))
	Press.make(on, Rect2(right.position.x + 12, right.end.y - 106, 346, 40), "Open the folder", folder, "plain")
	if files.is_empty():
		on.paint(func(to: Canvas) -> void:
			var room := look.panel(to, right, "Nothing to import yet")
			look.tell(to, Rect2(room.position, Vector2(room.size.x, 200)), "Play a college %s franchise and press Export draft class on its League pages. A file from a friend goes into this folder." % w.sport, 16, look.ink)
			look.say(to, left, "No draft classes yet.", look.strong, 18, look.quiet, HORIZONTAL_ALIGNMENT_CENTER))
		return
	var table := DataTable.make(on, Rect2(left.position + Vector2(8, 42), left.size - Vector2(16, 50)), [["Class", 0.9, "num", func(one: Dictionary) -> int: return int(one.get("year", 0)), func(one: Dictionary) -> int: return int(one.get("year", 0))], ["From", 4.2, "strong", func(one: Dictionary) -> String: return str(one.get("from", one["file"]))], ["Players", 1.0, "num", func(one: Dictionary) -> int: return one["players"].size()], ["State", 1.3, "text", func(one: Dictionary) -> String: return "Final" if one.get("final", true) else "Early"], ["Saved", 1.9, "text", func(one: Dictionary) -> String: return Time.get_datetime_string_from_unix_time(int(one["time"]) + Time.get_time_zone_from_system()["bias"] * 60, true).left(16)]], files, Shared._row(on))
	table.chosen.connect(func(one: Dictionary) -> void:
		side.wipe()
		side.paint(func(to: Canvas) -> void:
			var room := look.panel(to, Rect2(Vector2.ZERO, side.size), "Best known names")
			var men: Array = one["players"]
			for i in mini(men.size(), 10):
				var spot := Rect2(room.position + Vector2(0, i * 32), Vector2(room.size.x, 32))
				look.say(to, spot, "%s %s" % [men[i].get("first", ""), men[i].get("last", "")], look.strong, 16, look.ink)
				look.say(to, spot, "%s, %s" % [men[i].get("position", ""), men[i].get("school", "no school")], look.body, 14, look.quiet, HORIZONTAL_ALIGNMENT_RIGHT)))
	Press.make(on, Rect2(right.position.x + 12, right.end.y - 60, 346, 48), "Import this class", func() -> void:
		var answer := DraftClass.bring(w, table.things[table.at])
		on.app.keep()
		if w.phase == "draft" or w.drafting:
			on.app.visit("Home")
		else:
			on.app.visit("Draft board" if w.sport == Sport.BASEBALL else "Scouting")
		on.app.say(answer), "main")
	table.pick(0)


static func folder() -> void:
	DirAccess.make_dir_recursive_absolute(DraftClass.FOLDER)
	OS.shell_open(ProjectSettings.globalize_path(DraftClass.FOLDER))
