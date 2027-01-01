class_name PaperPages
extends RefCounted
## The newspaper of the league: the news, the big board of the next draft, and a mock draft of its first round.

const PARTS: Array[String] = ["News", "Big board", "Mock draft"]
const HEAD := 66.0


static func open(on: Canvas) -> void:
	var all := Shared._space(on)
	var at: int = clampi(on.app.get_meta("paper", 0), 0, 2)
	on.tabs(Rect2(all.position, Vector2(560, 32)), PARTS, at, func(i: int) -> void:
		on.app.set_meta("paper", i)
		on.app.again())
	all = all.grow_side(SIDE_TOP, -40)
	if at == 0:
		Office.news(on, all)
	else:
		draft(on, all, at == 2)


static func draft(on: Canvas, all: Rect2, is_mock: bool) -> void:
	var look := on.look
	var w := on.world
	var left := Rect2(all.position, Vector2(all.size.x - 382, all.size.y))
	var ranked := PaperBoard.board(w)
	if ranked.is_empty():
		SectionFront.picture(on, Rect2(all.position, Vector2(420, all.size.y)), {"words": "See you next year.", "club": w.user, "pose": 2}, "The draft is over")
		on.paint(func(to: Canvas) -> void:
			var room := look.panel(to, all.grow_individual(-430, 0, 0, 0), "%d draft" % w.year)
			look.tell(to, room, "Every pick has been made. Next year's players are on the board once the new season starts.", 18, look.ink))
		return
	var rows := PaperBoard.mock(w, ranked) if is_mock else ([] as Array[Dictionary])
	var text := PaperBoard.words(w, is_mock, ranked, rows)
	var ball := w.sport == Sport.BASEBALL
	var high := Shared._row(on)
	on.paint(func(to: Canvas) -> void:
		var room := look.panel(to, left, text[0], "%d %s" % [PaperBoard.year(w), "mock draft, round one" if is_mock else "draft"])
		look.say(to, Rect2(room.position, Vector2(room.size.x, 26)), text[1], look.strong, 17 if ball else 15, look.ink))
	var spot := Rect2(left.position + Vector2(8, HEAD + 8), left.size - Vector2(16, HEAD + 16))
	var side := on.sheet(Rect2(all.end.x - 370, Shared._space(on).position.y, 370, Shared._space(on).size.y))
	var table := DataTable.make(on, spot, _mock_columns(w) if is_mock else _board_columns(w), rows if is_mock else ranked.slice(0, PaperBoard.MANY), high)
	table.lit = func(row: Dictionary) -> bool: return (row["man"] and row["man"].club == w.user if w.college else row["club"] == w.user) if is_mock else row["thing"].club == w.user or row["thing"].wanted
	table.chosen.connect(func(row: Dictionary) -> void:
		var man: Man = row["man"] if is_mock else row["thing"]
		if man:
			Shared.side_card(side, man))
	table.opened.connect(func(row: Dictionary) -> void:
		var man: Man = row["man"] if is_mock else row["thing"]
		if man:
			on.app.card(man))
	table.pick(0)


static func _board_columns(w: World) -> Array:
	var columns: Array = [["Rank", 0.7, "bold", func(row: Dictionary) -> int: return row["place"], func(row: Dictionary) -> int: return -row["place"]],
		["Move", 0.8, "plus", func(row: Dictionary) -> Variant: return row["move"] if row["move"] != 0 else null, func(row: Dictionary) -> int: return row["move"]],
		["Player", 3.0, "man", func(row: Dictionary) -> Man: return row["thing"]], ["Plays", 0.8, "num", func(row: Dictionary) -> String: return row["thing"].place, func(row: Dictionary) -> String: return row["thing"].place]]
	if w.college:
		columns.append_array([["School", 2.1, "club", func(row: Dictionary) -> Club: return row["thing"].club], ["Class", 0.8, "num", func(row: Dictionary) -> String: return row["thing"].class_text().left(2)],
			["Overall", 1.0, "overall", func(row: Dictionary) -> int: return row["thing"].overall, func(row: Dictionary) -> int: return row["thing"].overall]])
	else:
		columns.append_array([["From", 1.8, "text", func(row: Dictionary) -> String: return row["thing"].school if row["thing"].school != "" else row["thing"].town], ["Today", 0.9, "grade", func(row: Dictionary) -> String: return row["thing"].today()]])
	columns.append(["Potential", 1.1, "grade", func(row: Dictionary) -> String: return row["thing"].potential])
	return columns


static func _mock_columns(w: World) -> Array:
	return [["Pick", 0.6, "bold", func(row: Dictionary) -> int: return row["number"], func(row: Dictionary) -> int: return -row["number"]],
		["Club", 2.1, "club", func(row: Dictionary) -> Club: return row["club"]],
		["Player", 2.6, "strong", func(row: Dictionary) -> String: return row["name"]] if w.college else ["Player", 2.9, "man", func(row: Dictionary) -> Man: return row["man"]],
		["Plays", 0.7, "num", func(row: Dictionary) -> String: return row["plays"], func(row: Dictionary) -> String: return row["plays"]],
		["School", 1.6, "text", func(row: Dictionary) -> String: return row["man"].club.city if row["man"].club else row["man"].school] if w.college else ["Our rank", 0.9, "num", func(row: Dictionary) -> String: return str(row["place"]) if row["place"] > 0 else "-"],
		["Why", 2.7, "text", func(row: Dictionary) -> String: return row["why"]]]
