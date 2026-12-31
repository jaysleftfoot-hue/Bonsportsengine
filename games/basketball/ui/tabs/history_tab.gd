class_name HistoryTab
extends HubTab
## The champions, the best players of every season, and how the user did.

var _banners: BannerRow
var _table_view: StatTable
var _detail: VBoxContainer


func _ready() -> void:
	_head("History")
	_banners = BannerRow.new()
	_banners.league = league
	_banners.season_chosen.connect(_show_season)
	add_child(_banners)
	var parts := UiKit.row(self, UiKit.SPACE)
	parts.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_table_view = _table(parts, [
		StatTable.col("Season", 80, {"left": true, "fixed": true}), StatTable.col("Champion", 180, {"left": true, "grow": 1.0, "fixed": true}), StatTable.col("Final", 70, {"fixed": true}), StatTable.col("Runner-up", 170, {"left": true, "grow": 1.0, "fixed": true}),
		StatTable.col("Your team", 130, {"left": true, "fixed": true}), StatTable.col("Your season", 170, {"left": true, "grow": 1.0, "fixed": true})])
	_table_view.portraits = false
	_table_view.keeps_selection = true
	_table_view.row_chosen.connect(_show_season)
	_table_view.size_flags_stretch_ratio = 2.2
	_detail = UiKit.scroll(parts)


func refresh() -> void:
	_banners.queue_redraw()
	var rows: Array[StatTable.Row] = []
	for i in range(league.history.size() - 1, -1, -1):
		var season: Dictionary = league.history[i]
		var user: Dictionary = season.get("user", {})
		var mine := league.team_by_id(str(user.get("team_id", "")))
		rows.append(StatTable.row([league.season_text(int(season["year"])), _team_cell(season["champion_id"]), season["score"], _team_cell(season["runner_up_id"]), mine.school if mine else "", _how_far(user)], season))
	_table_view.set_rows(rows, "No season is over yet.")
	if league.history.is_empty():
		UiKit.clear(_detail)
		UiKit.paragraph(UiKit.panel(_detail, "Awards"), "The first banner goes up when this season is over: the champion, the player and the freshman of the year, and the All-America team.", UiKit.BODY, UiKit.MUTED)
	else:
		_show_season(league.history[-1])


func _team_cell(id: String) -> Variant:
	var team := league.team_by_id(id)
	return {"text": team.school, "icon": UiKit.team_picture(team), "in_color": true, "link": team} if team else null


func _how_far(user: Dictionary) -> String:
	if user.is_empty():
		return ""
	var stage := int(user["stage"])
	var names: Array = league.tournament_name["rounds"]
	return "%s, %s" % [user["record"], "missed the playoffs" if stage < 0 else ("CHAMPIONS" if stage >= names.size() else str(names[stage]))]


func _show_season(season: Dictionary) -> void:
	UiKit.clear(_detail)
	var box := UiKit.panel(_detail, "%s awards" % league.season_text(int(season["year"])))
	var awards: Dictionary = season["awards"]
	for part: Array in [["Player of the Year", awards.get("player", {})], ["Freshman of the Year", awards.get("freshman", {})]]:
		if (part[1] as Dictionary).is_empty():
			continue
		UiKit.caption(box, part[0])
		_winner(box, part[1])
	UiKit.caption(box, "All-America team")
	for entry: Dictionary in awards.get("team", []):
		_winner(box, entry)


func _winner(box: VBoxContainer, entry: Dictionary) -> void:
	var team := league.team_by_id(str(entry["team_id"]))
	var player := league.find_player(int(entry["id"]))
	var row := UiKit.row(box, 8)
	UiKit.picture(row, UiKit.team_picture(team, 22), 22)
	if player:
		_player_link(row, player).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		UiKit.label(row, str(entry["name"])).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiKit.label(row, "%.1f pts, %.1f reb, %.1f ast" % [entry["pts"], entry["reb"], entry["ast"]], UiKit.SMALL, UiKit.MUTED)
