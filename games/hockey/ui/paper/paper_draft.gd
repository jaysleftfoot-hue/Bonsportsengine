class_name PaperDraft
extends PanelContainer
## The draft pages of the newspaper: the big board and the mock draft, each beside a picture and a short story.

signal player_chosen(player: Player)

var league: League
var is_mock := false
var wide := 1100.0


static func make(new_league: League, mock: bool, width: float) -> PaperDraft:
	var page := PaperDraft.new()
	page.league = new_league
	page.is_mock = mock
	page.wide = clampf(width, 900.0, PaperLook.WIDEST)
	page._build()
	return page


func _build() -> void:
	var style := PaperLook.sheet_style()
	add_theme_stylebox_override("panel", style)
	custom_minimum_size.x = wide
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var narrow := floorf((wide - style.content_margin_left - style.content_margin_right) * 0.25)
	var ranked := DraftDesk.board(league)
	var guess := DraftDesk.mock(league, ranked)
	var text := DraftDesk.words(league, is_mock, ranked, guess)
	var page := PaperLook.column(self, 5)
	_masthead(page)
	var headline := PaperLook.words(page, text["headline"], "head", 34)
	headline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	PaperLook.words(page, text["subhead"], "text", 17, PaperLook.SOFT).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	PaperLook.rule(page, 1, Color(PaperLook.INK, 0.5))
	var body := PaperLook.row(page, 18)
	var left := PaperLook.column(body, 8)
	left.custom_minimum_size.x = narrow
	left.size_flags_horizontal = Control.SIZE_FILL
	PaperLook.divider(body)
	var right := PaperLook.column(body, 6)
	if text["player"]:
		var player: Player = text["player"]
		var photo := PaperPhoto.new()
		photo.custom_minimum_size = Vector2(narrow, roundf(narrow * 0.78))
		left.add_child(photo)
		photo.show_subject(player, guess[0]["team"] if (is_mock or DraftDesk.is_over(league)) and not guess.is_empty() else league.team_of(player))
		PaperLook.words(left, text["caption"], "agate", 13, PaperLook.SOFT).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for paragraph: String in text["paragraphs"]:
		PaperLook.paragraph(left, paragraph, 16)
	if DraftDesk.is_over(league):
		_rounds(right, guess, "The first round")
	elif is_mock:
		_needs(left)
		_rounds(right, guess, "Our mock draft, round one")
	else:
		_movers(left, "On the way up", text["risers"])
		_movers(left, "On the way down", text["fallers"])
		_ranking(right, ranked)
	PaperLook.rule(page, 1, Color(PaperLook.INK, 0.5))
	var note := "Click a player to open his card." if is_mock or DraftDesk.is_over(league) else "The order is the paper's own. The grades come from your scouts, and a question mark means they are not sure yet. Click a player to open his card."
	PaperLook.words(page, note, "agate", 13, PaperLook.SOFT).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _masthead(page: VBoxContainer) -> void:
	var strip := PaperLook.row(page)
	var texts: Array = ["Week %d" % (league.day / Newsroom.DAYS_IN_WEEK + 1) if league.phase == League.SEASON else str(league.season_text()), PaperText.long_date(league.date_text(league.day)), "%d draft" % league.draft.year]
	for i in 3:
		var label := PaperLook.words(strip, texts[i], "agate", 13, PaperLook.SOFT)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.horizontal_alignment = [HORIZONTAL_ALIGNMENT_LEFT, HORIZONTAL_ALIGNMENT_CENTER, HORIZONTAL_ALIGNMENT_RIGHT][i]
	PaperLook.words(page, PaperLook.WEEKLY + ":  " + ("Mock Draft" if is_mock else "Big Board"), "masthead", 36).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	PaperLook.rule(page, 2)


func _ranking(parent: Node, ranked: Array[Dictionary]) -> void:
	PaperLook.section(parent, "The best %d" % mini(DraftDesk.MANY, ranked.size()))
	var rows: Array = []
	for row in ranked.slice(0, DraftDesk.MANY):
		var player: Player = row["thing"]
		var club: WorldTeam = league.world.club_of(player) if league.world else null
		rows.append({"thing": player, "marked": league.scouting_board.has(player.id), "cells": [{"text": row["place"], "bold": true}, BsePress.move_text(row["move"]), {"text": player.full_name(), "bold": true}, str(Positions.NAMES[Positions.natural(player)]),
			{"text": club.full_name(), "icon": UiKit.team_picture(club), "soft": true} if club else {"text": player.nationality, "soft": true}, ProspectGrade.of(player), player.potential_text()]})
	var board := PaperBoard.make(parent, [["", 36, HORIZONTAL_ALIGNMENT_LEFT], ["Move", 50, HORIZONTAL_ALIGNMENT_LEFT], ["Prospect", 200, HORIZONTAL_ALIGNMENT_LEFT], ["Plays", 110, HORIZONTAL_ALIGNMENT_LEFT], ["Club", 0, HORIZONTAL_ALIGNMENT_LEFT], ["Now", 56, HORIZONTAL_ALIGNMENT_CENTER], ["Potential", 82, HORIZONTAL_ALIGNMENT_CENTER]], rows)
	board.chosen.connect(func(player: Player) -> void: player_chosen.emit(player))
	if rows.any(func(row: Dictionary) -> bool: return row["marked"]):
		PaperLook.words(parent, "Shaded: on your scouting board.", "agate", 13, PaperLook.SOFT)


func _rounds(parent: Node, guess: Array[Dictionary], title: String) -> void:
	PaperLook.section(parent, title)
	var rows: Array = []
	for row in guess:
		var team: Team = row["team"]
		var from: Team = row["from"]
		rows.append({"thing": row["player"], "marked": team == league.user_team, "cells": [{"text": row["number"], "bold": true}, {"text": team.name + (" (from %s)" % from.id if from else ""), "icon": UiKit.team_picture(team, 21)}, {"text": row["name"], "bold": true}, str(Positions.NAMES.get(row["position"], row["position"])), {"text": row["why"], "soft": true}]})
	var board := PaperBoard.make(parent, [["", 36, HORIZONTAL_ALIGNMENT_LEFT], ["Team", 186, HORIZONTAL_ALIGNMENT_LEFT], ["Player", 190, HORIZONTAL_ALIGNMENT_LEFT], ["Plays", 104, HORIZONTAL_ALIGNMENT_LEFT], ["Why" if not DraftDesk.is_over(league) else "", 0, HORIZONTAL_ALIGNMENT_LEFT]], rows)
	board.chosen.connect(func(player: Player) -> void: player_chosen.emit(player))


func _movers(parent: Node, title: String, found: Array) -> void:
	if found.is_empty():
		return
	PaperLook.section(parent, title)
	var rows: Array = found.map(func(row: Dictionary) -> Array: return [(row["thing"] as Player).full_name(), BsePress.move_text(row["move"])])
	var widths: Array[float] = [40.0]
	PaperTable.make(parent, rows, widths, 15)


## What the user's own system is made of, which is what a mock draft goes by.
func _needs(parent: Node) -> void:
	PaperLook.section(parent, "Waiting in your system")
	var rows: Array = []
	for position: String in Player.POSITIONS:
		rows.append([{"C": "Centers", "LW": "Left wings", "RW": "Right wings", "D": "Defensemen", "G": "Goalies"}[position], str(DraftDesk.waiting(league.user_team, position))])
	var widths: Array[float] = [40.0]
	PaperTable.make(parent, rows, widths, 15)
