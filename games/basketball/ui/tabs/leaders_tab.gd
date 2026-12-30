class_name LeadersTab
extends HubTab
## Who leads the country or a conference in the official statistics.

const BOARDS: Array = [["Points", "pts"], ["Rebounds", "reb"], ["Assists", "ast"], ["Steals", "stl"], ["Blocks", "blk"], ["Threes made", "tpm"]]
const MOST := 100

var _conference := ""
var _cards: HBoxContainer
var _table_view: StatTable


func _ready() -> void:
	var bar := _head("Leaders")
	UiKit.spacer(bar).size_flags_vertical = Control.SIZE_FILL
	_conference_choice(bar, "", func(id: String) -> void:
		_conference = id
		refresh(), "The whole country")
	_cards = UiKit.row(self, UiKit.SPACE)
	_table_view = _table(self, [
		StatTable.col("", 38, {"fixed": true}), StatTable.col("Player", 170, {"left": true, "grow": 2.0}), StatTable.col("Team", 92, {"left": true, "short": true}), StatTable.col("Pos", 40, {"left": true}), StatTable.col("Year", 60, {"left": true, "extra": true, "always": true}),
		StatTable.col("GP", 42), StatTable.col("MIN", 48, {"kind": "one", "tip": "Minutes a game"}), StatTable.col("PTS", 52, {"kind": "one", "tip": "Points a game"}), StatTable.col("REB", 48, {"kind": "one", "tip": "Rebounds a game"}), StatTable.col("AST", 48, {"kind": "one", "tip": "Assists a game"}),
		StatTable.col("STL", 48, {"kind": "one", "tip": "Steals a game"}), StatTable.col("BLK", 48, {"kind": "one", "tip": "Blocks a game"}), StatTable.col("3PM", 48, {"kind": "one", "tip": "Threes made a game"}), StatTable.col("FG%", 54, {"kind": "share"}), StatTable.col("3P%", 54, {"kind": "share"}), StatTable.col("FT%", 54, {"kind": "share"})])
	_table_view.numbers_first = true
	_table_view.row_chosen.connect(func(player: Player) -> void: player_opened.emit(player))


func refresh() -> void:
	UiKit.clear(_cards)
	var all: Array = []
	for team in league.teams:
		if _conference != "" and team.conference != _conference:
			continue
		for player in team.roster:
			if player.stats.get("gp", 0) >= maxi(1, roundi(team.games() * 0.6)):
				all.append([player, team])
	var shown := {}
	for board: Array in BOARDS:
		all.sort_custom(func(a: Array, b: Array) -> bool: return a[0].per_game(board[1]) > b[0].per_game(board[1]))
		if all.is_empty():
			break
		var best: Player = all[0][0]
		StarCard.make(_cards, best, all[0][1], board[0], "%.1f" % best.per_game(board[1]), func() -> void: player_opened.emit(best))
		# The best of every board, so that sorting by any column has the right players on top.
		for entry: Array in all.slice(0, MOST):
			shown[entry[0]] = entry[1]
	var rows: Array[StatTable.Row] = []
	for player: Player in shown:
		var s := player.stats
		rows.append(StatTable.row([null, StatTable.name_cell(player), shown[player], player.position, player.year_text(), int(s["gp"])] + ["min", "pts", "reb", "ast", "stl", "blk", "tpm"].map(func(key: String) -> float: return player.per_game(key))
			+ [Player.share(s, "fgm", "fga"), Player.share(s, "tpm", "tpa"), Player.share(s, "ftm", "fta")], player, shown[player] == league.user_team))
	if _table_view._sort_column < 0:
		_table_view._sort_column = 7
	_table_view.set_rows(rows, "Nobody has played yet.")
