class_name PaperTab
extends HubTab
## The Bracket Bugle, the newspaper of this game: its front page, the big board of the next pro draft, and a mock draft of
## the first round. PaperDesk writes it, and ui/paper.json has its name, colors and type.

const L := HORIZONTAL_ALIGNMENT_LEFT
const R := HORIZONTAL_ALIGNMENT_RIGHT
const MOST := 1240.0
const PARTS: Array[String] = ["Front page", "Big board", "Mock draft"]

var _view := 0
var _scroll: ScrollContainer
var _room: CenterContainer
var _photo: TextureRect


func _ready() -> void:
	var bar := _head("Newspaper")
	UiKit.segments(bar, PARTS, 0, func(index: int) -> void:
		_view = index
		_scroll.scroll_vertical = 0
		refresh())
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_scroll)
	_room = CenterContainer.new()
	_room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_room.mouse_filter = Control.MOUSE_FILTER_PASS
	_scroll.add_child(_room)


func refresh() -> void:
	heading = PARTS[_view] if _view > 0 else "Newspaper"
	UiKit.clear(_room)
	_photo = null
	var us := league.user_team
	var press := BseNewsprint.make(PaperDesk.data()["style"], us.primary, us.secondary)
	var wide := minf(get_viewport_rect().size.x - 90.0, MOST)
	if _view == 0:
		_front(press, wide)
	else:
		_draft(press, wide, _view == 1)


func _chosen(thing: Variant) -> void:
	if thing is Player:
		player_opened.emit(thing)
	elif thing is Team:
		team_opened.emit(thing)
	elif thing is Fixture:
		game_opened.emit(thing)


func _front(press: BseNewsprint, wide: float) -> void:
	var story := PaperDesk.front(league)
	var us := league.user_team
	var page := {"strip": story["strip"], "headline": story["headline"], "subhead": story["subhead"], "paragraphs": story["paragraphs"], "caption": story["caption"], "briefs": story["briefs"], "briefs_title": "Around the country"}
	if story["player"]:
		page["photo"] = _picture.bind(story["player"])
	var game: Fixture = story["fixture"]
	if game:
		page["score"] = _line(game)
	var boxes: Array = [{"title": league.conference(us.conference)["name"], "columns": [["", 28, L], ["", 0, L], ["", 62, R]], "rows": _standings(story["table"])}]
	for row: Array in story["leaders"]:
		boxes.append({"title": row[0], "columns": [["", 0, L], ["", 54, R]], "rows": (row[2] as Array).map(func(one: Array) -> Dictionary: return {"thing": one[0], "marked": one[2] == us, "cells": ["%s, %s" % [one[0].short_name(), one[2].school], {"text": "%.1f" % one[1], "bold": true}]})})
	if not (story["top"] as Array).is_empty():
		boxes.insert(1, {"title": "The top ten", "columns": [["", 28, L], ["", 0, L], ["", 62, R]], "rows": (story["top"] as Array).map(func(team: Team) -> Dictionary: return {"thing": team, "marked": team == us, "cells": [str(team.rank), {"text": team.school, "bold": true}, team.record_text()]})})
	if not (story["scores"] as Array).is_empty():
		boxes.append({"title": "Other scores", "columns": [["", 0, L], ["", 40, R]], "rows": _pairs(story["scores"])})
	page["boxes"] = boxes
	BseFrontPage.make(_room, press, page, wide, _chosen)


func _standings(table: Array[Team]) -> Array:
	var from := clampi(table.find(league.user_team) - 5, 0, maxi(table.size() - 8, 0))
	var rows: Array = []
	for i in range(from, mini(from + 8, table.size())):
		rows.append({"thing": table[i], "marked": table[i] == league.user_team, "cells": [str(i + 1), {"text": table[i].school, "bold": table[i] == league.user_team}, table[i].conference_record()]})
	return rows


static func _pairs(games: Array) -> Array:
	var rows: Array = []
	for game: Fixture in games:
		var won := game.result.winner()
		for side: int in [won, 1 - won]:
			rows.append({"thing": game, "cells": [{"text": (game.home if side == 0 else game.away).ranked_name(), "bold": side == won, "soft": side != won}, {"text": game.result.score[side], "bold": side == won, "soft": side != won}]})
	return rows


## The score by halves. A click opens the whole game.
func _line(game: Fixture) -> Dictionary:
	var columns: Array = [["Final", 0, L]]
	for i in game.result.periods.size():
		columns.append([str(i + 1) if i < 2 else ("OT" if i == 2 else "%dOT" % (i - 1)), 44, R])
	columns.append(["T", 44, R])
	var rows: Array = []
	for side: int in [1, 0]:
		var team := game.home if side == 0 else game.away
		var cells: Array = [{"text": team.ranked_name(), "bold": true}]
		for part: Array in game.result.periods:
			cells.append(str(int(part[side])))
		cells.append({"text": game.result.score[side], "bold": true})
		rows.append({"thing": game, "marked": team == league.user_team, "cells": cells})
	return {"title": "", "columns": columns, "rows": rows}


## His portrait in front of a wall in the color of his school.
func _picture(parent: Node, size: Vector2, press: BseNewsprint, player: Player) -> void:
	var team := league.team_of(player)
	var wall := ColorRect.new()
	wall.color = press.paper.lerp(press.ink, 0.3).lerp(team.primary if team else press.ink, 0.35)
	wall.custom_minimum_size = size
	wall.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wall.clip_contents = true
	parent.add_child(wall)
	_photo = TextureRect.new()
	_photo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_photo.material = press.printed()
	wall.add_child(_photo)
	_photo.texture = Portraits.ask(player, team, Portraits.Kind.BUST, _show_photo)


func _show_photo(picture: Texture2D) -> void:
	if is_instance_valid(_photo):
		_photo.texture = picture


func _draft(press: BseNewsprint, wide: float, is_board: bool) -> void:
	var ranked := DraftBoard.board(league)
	var picks := ([] as Array[Dictionary]) if is_board else DraftBoard.mock(league, ranked)
	var sheet := press.sheet(_room)
	sheet.get_parent().custom_minimum_size.x = wide
	var front := BseFrontPage.new()
	front.press = press
	front.page = {"strip": ["", league.date_text(league.day, true), ""]}
	front.masthead(sheet, PARTS[_view])
	if ranked.is_empty():
		press.words(sheet, "Nobody is on it yet.", "text", 18)
		return
	var first: Player = ranked[0]["thing"]
	press.headline(sheet, "%s is the name to know" % first.full_name() if is_board else "The %s call %s first" % [picks[0]["team"][1], picks[0]["row"]["thing"].full_name()], 0.8)
	press.wrapped(sheet, DraftBoard.words(league, ranked, picks), "text", 17, press.soft)
	var us := league.user_team
	var table: BseNewsTable
	if is_board:
		table = press.table(sheet, [["", 34, L], ["Move", 56, L], ["Player", 0, L], ["Team", 210, L], ["Plays", 60, L], ["Year", 110, L], ["Height", 70, L], ["PTS", 56, R], ["REB", 56, R], ["AST", 56, R], ["Potential", 92, R]], ranked.slice(0, DraftBoard.MANY).map(func(row: Dictionary) -> Dictionary:
			var player: Player = row["thing"]
			var stats := _recent_stats(player)
			var cells: Array = [{"text": row["place"], "bold": true}, BsePress.move_text(row["move"]), {"text": player.full_name(), "bold": true}, row["team"].school, player.position, player.year_text(), player.height_text()]
			for key: String in ["pts", "reb", "ast"]:
				cells.append("%.1f" % Player.average(stats, key) if int(stats.get("gp", 0)) > 0 else "-")
			cells.append(player.potential_text())
			return {"thing": player, "marked": row["team"] == us, "cells": cells}), 27.0)
	else:
		table = press.table(sheet, [["Pick", 48, L], ["Pro club", 240, L], ["Player", 0, L], ["Team", 200, L], ["Plays", 60, L], ["Our rank", 84, L], ["Why", 300, L]], picks.map(func(pick: Dictionary) -> Dictionary:
			var row: Dictionary = pick["row"]
			return {"thing": row["thing"], "marked": row["team"] == us, "cells": [{"text": pick["number"], "bold": true}, " ".join(pick["team"]), {"text": row["thing"].full_name(), "bold": true}, row["team"].school, row["thing"].position, str(row["place"]), {"text": pick["why"], "soft": true}]}), 27.0)
	table.chosen.connect(_chosen)
