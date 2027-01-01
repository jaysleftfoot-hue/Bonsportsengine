class_name DraftTab
extends HubTab
## The papers on the next pro draft: the big board, and a mock draft of the first round.

var _view := 0
var _note: Label
var _cards: HBoxContainer
var _tables: Array[StatTable] = []


func _ready() -> void:
	var bar := _head("Draft board")
	UiKit.segments(bar, ["Big board", "Mock draft"], 0, func(index: int) -> void:
		_view = index
		refresh())
	_note = UiKit.paragraph(self, "", UiKit.SMALL, UiKit.MUTED)
	_cards = UiKit.row(self, UiKit.SPACE)
	_tables.append(_table(self, [
		StatTable.col("", 40, {"fixed": true}), StatTable.col("Move", 56, {"fixed": true, "tip": "Places up or down since last week"}), StatTable.col("Player", 190, {"left": true, "grow": 2.0}), StatTable.col("Team", 150, {"left": true, "grow": 1.0}),
		StatTable.col("Pos", 46, {"left": true}), StatTable.col("Year", 90, {"left": true}), StatTable.col("Height", 64), StatTable.col("OVR", 56, {"kind": "rating", "tip": "Overall"}), StatTable.col("Potential", 84, {"tip": PotentialGrade.TIP}),
		StatTable.col("PTS", 56, {"kind": "one", "tip": "Points a game"}), StatTable.col("REB", 52, {"kind": "one", "tip": "Rebounds a game"}), StatTable.col("AST", 52, {"kind": "one", "tip": "Assists a game"})]))
	_tables.append(_table(self, [
		StatTable.col("Pick", 46, {"fixed": true}), StatTable.col("Pro club", 190, {"left": true, "grow": 1.2, "fixed": true}), StatTable.col("Player", 190, {"left": true, "grow": 1.2, "fixed": true}), StatTable.col("Team", 150, {"left": true, "grow": 1.0, "fixed": true}),
		StatTable.col("Pos", 46, {"left": true, "fixed": true}), StatTable.col("Our rank", 72, {"fixed": true, "tip": "His place on our big board"}), StatTable.col("Why", 220, {"left": true, "grow": 1.2, "fixed": true})]))
	for table in _tables:
		table.row_chosen.connect(func(player: Player) -> void: player_opened.emit(player))


func refresh() -> void:
	var ranked := DraftBoard.board(league)
	var picks := DraftBoard.mock(league, ranked) if _view == 1 else ([] as Array[Dictionary])
	heading = "%d %s" % [DraftBoard.year(league), "mock draft" if _view == 1 else "draft board"]
	_note.text = DraftBoard.words(league, ranked, picks)
	UiKit.clear(_cards)
	for i in mini(5, ranked.size()):
		var row: Dictionary = picks[i]["row"] if _view == 1 else ranked[i]
		var player: Player = row["thing"]
		StarCard.make(_cards, player, row["team"], picks[i]["team"][1] if _view == 1 else player.position, "#%d" % (i + 1), func() -> void: player_opened.emit(player))
	var rows: Array[StatTable.Row] = []
	if _view == 1:
		for pick in picks:
			var player: Player = pick["row"]["thing"]
			rows.append(StatTable.row([pick["number"], " ".join(pick["team"]), StatTable.name_cell(player), _team_cell(pick["row"]["team"]), player.position, pick["row"]["place"], pick["why"]], player, pick["row"]["team"] == league.user_team))
	else:
		for row in ranked.slice(0, DraftBoard.MANY):
			var player: Player = row["thing"]
			var stats := _recent_stats(player)
			var played: bool = stats.get("gp", 0) > 0
			rows.append(StatTable.row([row["place"], {"text": BsePress.move_text(row["move"]), "sort": row["move"], "color": UiKit.GOOD if row["move"] > 0 else UiKit.BAD} if row["move"] != 0 else null, StatTable.name_cell(player), _team_cell(row["team"]), player.position, player.year_text(), player.height_text(), StatTable.overall(player), StatTable.potential(player)]
				+ ["pts", "reb", "ast"].map(func(key: String) -> Variant: return Player.average(stats, key) if played else null), player, row["team"] == league.user_team))
	for i in 2:
		_tables[i].visible = i == _view
	_tables[_view].set_rows(rows, "Nobody is on it yet.")


static func _team_cell(team: Team) -> Dictionary:
	return {"text": team.school, "icon": UiKit.team_picture(team), "in_color": true, "link": team}
