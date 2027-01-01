class_name FrontPage
extends RefCounted
## The newspaper of this game on the screen. PaperDesk writes it, and the style from data/papers.json gives every game a
## paper of its own. The big board and the mock draft are on the same paper.

const L := HORIZONTAL_ALIGNMENT_LEFT
const R := HORIZONTAL_ALIGNMENT_RIGHT


static func press(w: World) -> BseNewsprint:
	return BseNewsprint.make(PaperDesk.style(w), w.user.primary, w.user.secondary)


## A page that scrolls, without what was there before it.
static func scroll(on: Canvas, place: Rect2) -> ScrollContainer:
	var made := ScrollContainer.new()
	made.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	on.add_child(made)
	made.position = place.position
	made.size = place.size
	return made


static func open(on: Canvas, place: Rect2) -> void:
	var w := on.world
	var story := PaperDesk.front(w)
	var page := {"strip": story["strip"], "headline": story["headline"], "subhead": story["subhead"], "paragraphs": story["paragraphs"], "caption": story["caption"], "briefs": story["briefs"], "briefs_title": "On campus and beyond" if w.college else "Around the league"}
	if story["man"]:
		page["photo"] = func(parent: Node, size: Vector2, sheet: BseNewsprint) -> void: photo(on, parent, size, sheet, story["man"])
	if not (story["game"] as Dictionary).is_empty():
		page["score"] = _line(w, story["game"])
	var boxes: Array = [_standings(w, story["standings"])]
	for row: Array in story["leaders"]:
		boxes.append({"title": row[0], "columns": [["", 0, L], ["", 54, R]], "rows": (row[2] as Array).map(func(man: Man) -> Dictionary: return {"thing": man, "marked": man.club == w.user, "cells": ["%s, %s" % [man.short(), man.club.id], {"text": _number(row[1], man.stats[row[1]]), "bold": true}]})})
	if not (story["scores"] as Array).is_empty():
		boxes.insert(2 if boxes.size() > 2 else boxes.size(), {"title": "Other scores", "columns": [["", 0, L], ["", 40, R]], "rows": _pairs(story["scores"])})
	page["boxes"] = boxes.slice(0, 3 if PaperDesk.style(w)["plan"] == "tabloid" else 4)
	BseFrontPage.make(scroll(on, place), press(w), page, place.size.x - 12, func(thing: Variant) -> void:
		if thing is Man:
			on.app.card(thing)
		elif thing is Club:
			on.app.dive(func(next: Canvas) -> void: Office.club_page(next, thing), "Club")
		elif thing is Dictionary:
			on.app.dive(func(next: Canvas) -> void: Office.box(next, thing), "Box score"))


static func _number(stat: String, value: Variant) -> String:
	return "%.2f" % value if stat == "ERA" else ("%.1f" % value if value is float else str(value))


## Two lines for a game, the winner first.
static func _pairs(scores: Array) -> Array:
	var rows: Array = []
	for one: Array in scores.slice(0, 6):
		rows.append({"thing": one[0], "cells": [{"text": one[0].city, "bold": true}, {"text": one[1], "bold": true}]})
		rows.append({"thing": one[2], "cells": [{"text": one[2].city, "soft": true}, {"text": one[3], "soft": true}]})
	return rows


static func _standings(w: World, table: Dictionary) -> Dictionary:
	var rows: Array = []
	for i in (table["clubs"] as Array).size():
		var club: Club = table["clubs"][i]
		rows.append({"thing": club, "marked": club == w.user, "cells": [str(table["from"] + i + 1), {"text": PaperDesk.called(club, null), "bold": club == w.user}, club.record()]})
	return {"title": table["title"], "columns": [["", 26, L], ["", 0, L], ["", 62, R]], "rows": rows}


## The score by innings or quarters. A click opens the whole box score.
static func _line(w: World, game: Dictionary) -> Dictionary:
	var card: Dictionary = game["box"]
	var line: Array = card["line"]
	var ball := w.sport == Sport.BASEBALL
	# The box score keeps a place for overtime, played or not.
	var many: int = line[0].size() if ball or int(card.get("extra", 0)) > 0 else mini(line[0].size(), 4)
	var columns: Array = [["Final", 0, L]]
	var narrow := 20.0 if ball else 32.0
	for i in many:
		columns.append([str(i + 1) if ball or i < 4 else "OT", narrow, R])
	columns.append(["R" if ball else "T", 34, R])
	if ball:
		columns.append(["H", 30, R])
	var rows: Array = []
	for side in 2:
		var club: Club = game["away" if side == 0 else "home"]
		var cells: Array = [{"text": club.id if ball else club.city, "bold": true}]
		for i in many:
			cells.append(str(line[side][i]) if i < line[side].size() else "x")
		cells.append({"text": game["away_score" if side == 0 else "home_score"], "bold": true})
		if ball:
			cells.append(str(card["hits"][side]))
		rows.append({"thing": game, "marked": club == w.user, "cells": cells})
	return {"title": "", "columns": columns, "rows": rows}


## His picture in the colors of his club, printed the way this paper prints.
static func photo(on: Canvas, parent: Node, size: Vector2, sheet: BseNewsprint, man: Man) -> void:
	var room := SubViewport.new()
	room.size = Vector2i(size * 1.5)
	room.size_2d_override = Vector2i(size)
	room.size_2d_override_stretch = true
	room.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	parent.add_child(room)
	var ground := Canvas.new()
	ground.app = on.app
	ground.world = on.world
	ground.club = on.club
	ground.look = on.look
	room.add_child(ground)
	ground.size = size
	var club := man.club if man.club else on.world.user
	var main := club.primary if club.primary.get_luminance() > 0.02 else club.secondary
	ground.paint(func(to: Canvas) -> void:
		to.draw_rect(Rect2(Vector2.ZERO, size), main.lerp(Color("9a9a96"), 0.45))
		# Light behind his head, and the badge of his club on the wall.
		for i in 12:
			to.draw_circle(size * Vector2(0.5, 0.42), size.y * (0.75 - i * 0.05), Color(1, 1, 1, 0.028))
		Emblem.draw(to, club, Rect2(size * Vector2(0.04, 0.08), Vector2(size.y, size.y) * 0.34)))
	if on.world.sport == Sport.BASKETBALL:
		var tall := size.y * 1.5 if size.x > size.y else size.y * 1.12
		Basketball.star(ground, man, Rect2((size.x - tall * 0.734) / 2.0, size.y * 0.04, tall * 0.734, tall), club)
	else:
		var wide := minf(size.y * 1.12, size.x)
		Person.face(ground, man, Rect2((size.x - wide) / 2.0, size.y - wide * 0.92, wide, wide), club)
	var shown := TextureRect.new()
	shown.texture = room.get_texture()
	shown.custom_minimum_size = size
	shown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shown.material = sheet.printed()
	parent.add_child(shown)
	parent.move_child(shown, room.get_index())


# The draft

static func draft(on: Canvas, place: Rect2, is_mock: bool, ranked: Array[Dictionary], side: Canvas) -> void:
	var w := on.world
	var rows := PaperBoard.mock(w, ranked) if is_mock else ([] as Array[Dictionary])
	var text := PaperBoard.words(w, is_mock, ranked, rows)
	var sheet := press(w)
	var page := sheet.sheet(scroll(on, place))
	page.get_parent().custom_minimum_size.x = place.size.x - 12
	var front := BseFrontPage.new()
	front.press = sheet
	front.page = {"strip": ["", w.date_text(w.today, true), ""]}
	front.masthead(page, "Mock Draft" if is_mock else "Big Board")
	sheet.headline(page, text[0], 0.72)
	sheet.wrapped(page, text[1], "text", 17, sheet.soft)
	var table := sheet.table(page, _mock_columns(w) if is_mock else _board_columns(w), _mock_rows(w, rows) if is_mock else _board_rows(w, ranked), 27.0)
	var open_card := func(man: Variant) -> void:
		if side.has_meta("man") and side.get_meta("man") == man:
			on.app.card(man)
		else:
			side.set_meta("man", man)
			Shared.side_card(side, man)
	table.chosen.connect(open_card)
	sheet.words(page, "Click a player to see him, and again for his whole card.", "small", 14, sheet.soft)
	for row: Dictionary in table.rows:
		if row["thing"]:
			open_card.call(row["thing"])
			break


static func _board_columns(w: World) -> Array:
	var columns: Array = [["", 32, L], ["Move", 48, L], ["Player", 0, L], ["Plays", 62, L]]
	columns.append_array([["School", 150, L], ["Class", 54, L], ["Overall", 68, R]] if w.college else [["From", 170, L], ["Today", 62, R]])
	columns.append(["Potential", 84, R])
	return columns


static func _board_rows(w: World, ranked: Array[Dictionary]) -> Array:
	return ranked.slice(0, PaperBoard.MANY).map(func(row: Dictionary) -> Dictionary:
		var man: Man = row["thing"]
		var cells: Array = [{"text": row["place"], "bold": true}, BsePress.move_text(row["move"]), {"text": man.full(), "bold": true}, man.place]
		cells.append_array([man.club.city if man.club else man.school, man.class_text().left(2), man.overall] if w.college else [man.school if man.school != "" else man.town, man.today()])
		cells.append(man.potential)
		return {"thing": man, "marked": man.club == w.user, "cells": cells})


static func _mock_columns(w: World) -> Array:
	return [["", 32, L], ["Club", 170, L], ["Player", 0, L], ["Plays", 62, L], ["School", 140, L] if w.college else ["Our rank", 78, L], ["Why", 220, L]]


static func _mock_rows(w: World, rows: Array[Dictionary]) -> Array:
	return rows.map(func(row: Dictionary) -> Dictionary:
		var man: Man = row["man"]
		return {"thing": man, "marked": man != null and man.club == w.user if w.college else row["club"] == w.user, "cells": [{"text": row["number"], "bold": true}, row["club"].full(), {"text": row["name"], "bold": true}, row["plays"],
			(man.club.city if man.club else man.school) if w.college else (str(row["place"]) if row["place"] > 0 else "-"), {"text": row["why"], "soft": true}]})
