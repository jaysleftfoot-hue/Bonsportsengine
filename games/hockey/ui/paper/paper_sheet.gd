class_name PaperSheet
extends PanelContainer
## One edition of the newspaper as a page: masthead, headline, the article in columns beside a picture and the
## box score, and a row of small boxes underneath. It is built once from the edition's fact sheet and its words
## and then only drawn, so it costs nothing while it is on screen.

## For other parts of the game that want their own ad on the page: a method that takes (league, edition) and
## returns { name, line } or {}. Without it the page shows one of the league's rink-board sponsors.
static var ad_source := Callable()

var league: League
var edition := {}
var text := {}
var wide := 1100.0

var _column := 320.0


static func make(new_league: League, new_edition: Dictionary, new_text: Dictionary, width: float) -> PaperSheet:
	var sheet := PaperSheet.new()
	sheet.league = new_league
	sheet.edition = new_edition
	sheet.text = new_text
	sheet.wide = clampf(width, 900.0, PaperLook.WIDEST)
	sheet._build()
	return sheet


func _build() -> void:
	var style := PaperLook.sheet_style()
	add_theme_stylebox_override("panel", style)
	custom_minimum_size.x = wide
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var inside := wide - style.content_margin_left - style.content_margin_right
	_column = floorf((inside - 4 * 14 - 2) / 3.0)
	var page := PaperLook.column(self, 8)
	var facts: Dictionary = edition["facts"]
	var is_week: bool = edition["kind"] == "week"
	_build_masthead(page, facts, is_week)
	var headline := PaperLook.words(page, str(text.get("headline", "")), "head", 40 if str(text.get("headline", "")).length() < 52 else 34)
	headline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	headline.add_theme_constant_override("line_spacing", -4)
	if str(text.get("subhead", "")) != "":
		var deck := PaperLook.words(page, str(text["subhead"]), "text", 19, PaperLook.SOFT)
		deck.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if str(text.get("by", "")) != "" and str(text.get("by", "")) != "standard":
		PaperLook.words(page, "By %s  ·  %s" % [str(text["by"]).to_upper(), str(text.get("role", "Staff writer"))], "agate", 13, PaperLook.SOFT)
	PaperLook.rule(page, 1)
	# Two columns of article with two small boxes under them, and the box score down the right side.
	var main := PaperLook.row(page)
	var left := PaperLook.column(main, 8)
	var story := PaperLook.row(left)
	var first := PaperLook.column(story, 9)
	PaperLook.divider(story)
	var second := PaperLook.column(story, 9)
	PaperLook.divider(main)
	var third := PaperLook.column(main, 5)
	for column: Control in [first, second, third]:
		column.custom_minimum_size.x = _column
	# The opening paragraph comes first, above any picture, so that it is what the reader sees when the page opens.
	var paragraphs: Array = (text.get("paragraphs", []) as Array).duplicate()
	if not paragraphs.is_empty() and not is_week and str(facts["teams"][0]["city"]) != "":
		paragraphs[0] = "%s — %s" % [str(facts["teams"][0]["city"]).to_upper(), paragraphs[0]]
	var taken := 0.0
	if not paragraphs.is_empty():
		var opening := str(paragraphs.pop_front())
		if facts.has("cup"):
			# Across both columns, above the team photo.
			var lede := PaperLook.paragraph(left, opening, 18)
			left.move_child(lede, story.get_index())
		else:
			PaperLook.paragraph(first, opening, 16)
			taken = PaperLook.font("text").get_multiline_string_size(opening, HORIZONTAL_ALIGNMENT_LEFT, _column, 16).y + 9
	_build_wide_picture(left, story, facts)
	var picture_height := _build_picture(first, facts, is_week)
	_pour(first, second, paragraphs, picture_height + taken, facts, is_week)
	if is_week:
		_build_week_side(third, facts)
	else:
		_build_box_score(third, facts)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(gap)
	PaperLook.rule(left, 2)
	var under := PaperLook.row(left)
	var boxes: Array[VBoxContainer] = []
	for index in 2:
		if index > 0:
			PaperLook.divider(under)
		boxes.append(PaperLook.column(under, 5))
		boxes[index].custom_minimum_size.x = _column
	boxes.append(third)
	if is_week:
		_build_week_boxes(boxes, facts)
		_build_column(left)
	else:
		_build_game_boxes(boxes, facts)
	PaperLook.rule(page, 1, Color(PaperLook.INK, 0.5))
	var foot := PaperLook.words(page, "Every name and number comes from the game's own records. The writers and what people are quoted as saying are the game's invention.", "agate", 12, PaperLook.SOFT)
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _build_masthead(page: VBoxContainer, facts: Dictionary, is_week: bool) -> void:
	var own: Dictionary = facts.get("own", {}) if is_week else facts["teams"][int(facts.get("side", 0))]
	var strip := PaperLook.row(page)
	var number := "Vol. %d, No. %d" % [int(facts["year"]) % 100, int(facts["day"]) + 1]
	var left := PaperLook.words(strip, number, "agate", 13, PaperLook.SOFT)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var date := PaperLook.words(strip, str(facts["date"]), "agate", 13, PaperLook.SOFT)
	date.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	date.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var price := PaperLook.words(strip, "Weekly edition  ·  $1.50" if is_week else "%s edition  ·  75 cents" % ("Playoff" if bool(facts.get("playoff", false)) else "Final"), "agate", 13, PaperLook.SOFT)
	price.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var title := PaperLook.WEEKLY if is_week else PaperLook.paper_name(str(own.get("id", "")), str(own.get("city", "")))
	var size := 52
	var font := PaperLook.font("masthead")
	while size > 30 and font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > wide - 80:
		size -= 2
	var name := PaperLook.words(page, title, "masthead", size)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var motto := "Seven days of the %s, week %d" % [facts["league"], int(facts["week"])] if is_week else "All the hockey that fits  ·  %s  ·  %s season" % [facts["league"], facts["season"]]
	var under := PaperLook.words(page, motto.to_upper(), "agate", 12, PaperLook.SOFT)
	under.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	PaperLook.rule(page, 2)


## The champions' team photo, across both columns of the article and above it.
func _build_wide_picture(left: VBoxContainer, story: Control, facts: Dictionary) -> void:
	if not facts.has("cup"):
		return
	var across := _column * 2.0 + 29.0
	var high := roundf(across * 0.56)
	var shot := PaperCup.shot(league, facts, "hoist" if facts.get("kind", "game") == "week" else "team_photo", Vector2i(int(across) * 2, int(high) * 2))
	if shot.is_empty():
		return
	var photo := PaperPhoto.new()
	photo.custom_minimum_size = Vector2(across, high)
	left.add_child(photo)
	left.move_child(photo, story.get_index())
	photo.show_scene(shot["key"], shot["plan"], league.team_by_id(str(facts["cup"]["team"])))
	var words := PaperLook.words(left, str(shot["caption"]), "agate", 13, PaperLook.SOFT)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.move_child(words, story.get_index())


## The picture of a playoff page that has its own, in the usual place. Returns how tall it is, or -1 for a page without.
func _build_playoff_picture(column: VBoxContainer, facts: Dictionary, is_week: bool) -> float:
	var what := PaperCup.kind(facts, is_week)
	if what == "":
		return -1.0
	if what == "team_photo":
		# The team photo is above. Here goes the most valuable player of the final.
		var mvp: Dictionary = facts["cup"].get("mvp", {})
		var player := league.player_by_id(int(mvp.get("id", -1))) if not mvp.is_empty() else null
		if player == null:
			return 0.0
		var team := league.team_by_id(str(facts["cup"]["team"]))
		var portrait := PaperPhoto.new()
		portrait.custom_minimum_size = Vector2(_column, roundf(_column * 0.62))
		column.add_child(portrait)
		portrait.show_subject(player, team)
		var name := ("%s %s" % [mvp["first"], mvp["last"]]).strip_edges()
		var under := PaperLook.words(column, "%s, most valuable player of the %s Final." % [name, facts["cup"]["title"]], "agate", 13, PaperLook.SOFT)
		under.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		PaperLook.section(column, "%s Final MVP" % facts["cup"]["title"])
		_small(column, "", "%s, %s, No. %d
%s
The %s won the final %s over the %s." % [name, {"G": "goalie", "D": "defenseman"}.get(str(mvp["position"]), "forward"), int(mvp["number"]),
			PaperText.capital(str(mvp["line"])), facts["cup"]["name"] if str(facts["cup"]["name"]) != "" else facts["cup"]["city"], facts["cup"]["score"], facts["cup"]["runner_up"]])
		return portrait.custom_minimum_size.y + 9 + 22 + 30 + 62
	var size := Vector2(_column, roundf(_column * 0.62))
	var shot := PaperCup.shot(league, facts, what, Vector2i(int(size.x) * 2, int(size.y) * 2))
	if shot.is_empty():
		return -1.0
	var photo := PaperPhoto.new()
	photo.custom_minimum_size = size
	column.add_child(photo)
	photo.show_scene(shot["key"], shot["plan"], league.team_by_id(str(facts["teams"][int(facts.get("side", 0))]["id"])))
	var words := PaperLook.words(column, str(shot["caption"]), "agate", 13, PaperLook.SOFT)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return size.y + 9 + 36


## The picture at the top of the first column, with its caption. Returns how tall it is.
func _build_picture(column: VBoxContainer, facts: Dictionary, is_week: bool) -> float:
	var special := _build_playoff_picture(column, facts, is_week)
	if special >= 0.0:
		return special
	var player: Player = null
	var team: Team = null
	var caption := ""
	if is_week:
		var stars: Array = facts["stars"]
		if not stars.is_empty():
			player = league.player_by_id(int(stars[0]["id"]))
			caption = "Player of the week: %s, %s." % [("%s %s" % [stars[0]["first"], stars[0]["last"]]).strip_edges(), stars[0]["team"]]
		if facts.has("own"):
			team = league.team_by_id(str(facts["own"]["id"]))
	else:
		var stars: Array = facts.get("stars", [])
		var players: Dictionary = facts["players"]
		if not stars.is_empty() and players.has(str(stars[0])):
			var star: Dictionary = players[stars[0]]
			player = league.player_by_id(int(str(stars[0])))
			team = league.team_by_id(str(facts["teams"][int(star["side"])]["id"]))
			caption = "%s, the game's first star: %s." % [("%s %s" % [star["first"], star["last"]]).strip_edges(), _star_line(star)]
		else:
			team = league.team_by_id(str(facts["teams"][int(facts.get("side", 0))]["id"]))
	if player:
		team = league.team_of(player) if league.team_of(player) else team
	if team == null and player == null:
		return 0.0
	var photo := PaperPhoto.new()
	photo.custom_minimum_size = Vector2(_column, roundf(_column * 0.62))
	column.add_child(photo)
	photo.show_subject(player, team)
	var height := photo.custom_minimum_size.y + 9
	if caption != "":
		var words := PaperLook.words(column, caption, "agate", 13, PaperLook.SOFT)
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		height += 22
	return height


static func _star_line(star: Dictionary) -> String:
	if star.has("sv"):
		return "%d saves" % int(star["sv"])
	var line := ProceduralWriter._line(int(star["g"]), int(star["a"]))
	return line if line != "" else "%s shots" % PaperText.number(int(star["s"]))


## Puts the article in two columns of about the same height, breaking a paragraph between sentences if it must.
func _pour(first: VBoxContainer, second: VBoxContainer, paragraphs: Array, taken: float, facts: Dictionary, is_week: bool) -> void:
	var font := PaperLook.font("text")
	var size := 16
	var texts: Array = paragraphs.duplicate()
	var heights: Array[float] = []
	var total := taken
	for paragraph: String in texts:
		heights.append(font.get_multiline_string_size(paragraph, HORIZONTAL_ALIGNMENT_LEFT, _column, size).y + 9)
		total += heights[-1]
	var room := total / 2.0 - taken
	var into := first
	for index in texts.size():
		var paragraph: String = texts[index]
		if into == second or heights[index] <= room + 24:
			PaperLook.paragraph(into, paragraph, size)
			room -= heights[index]
			continue
		# The paragraph that crosses the middle is cut after the sentence that fits best.
		var sentences := paragraph.split(". ")
		var head := ""
		var cut := 0
		for count in range(1, sentences.size()):
			var part := ". ".join(sentences.slice(0, count)) + "."
			if font.get_multiline_string_size(part, HORIZONTAL_ALIGNMENT_LEFT, _column, size).y > room + 12:
				break
			head = part
			cut = count
		if head != "":
			PaperLook.paragraph(first, head, size)
			PaperLook.paragraph(second, ". ".join(sentences.slice(cut)), size)
		else:
			PaperLook.paragraph(second, paragraph, size)
		into = second


func _small(parent: Node, heading: String, body: String) -> void:
	if body.strip_edges() == "":
		return
	if heading != "":
		PaperLook.words(parent, heading.to_upper(), "agate", 12, PaperLook.SOFT)
	var words := PaperLook.words(parent, body, "agate", 14)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_theme_constant_override("line_spacing", -1)


func _name(facts: Dictionary, key: String, short := true) -> String:
	var player: Dictionary = (facts["players"] as Dictionary).get(key, {})
	if player.is_empty():
		return "a former player"
	return str(player["last"]) if short and str(player["last"]) != "" else ("%s %s" % [player["first"], player["last"]]).strip_edges()


static func _team_word(team: Dictionary) -> String:
	return str(team["name"]) if str(team["name"]) != "" else str(team["city"])


## The third column of a game page: the score, the line score and everything a box score lists.
func _build_box_score(column: VBoxContainer, facts: Dictionary) -> void:
	var teams: Array = facts["teams"]
	var goals: Array = facts["goals"]
	var decided := str(facts["decided"])
	PaperLook.section(column, {"OT": "Final, overtime", "SO": "Final, shootout"}.get(decided, "Final"))
	for side: int in [1, 0]:
		var line := PaperLook.row(column, 8)
		var team := league.team_by_id(str(teams[side]["id"]))
		if team:
			UiKit.picture(line, UiKit.team_picture(team, 30), 30)
		var name := PaperLook.words(line, _team_word(teams[side]), "head", 23)
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name.clip_text = true
		PaperLook.words(line, str(int(goals[side])), "head", 27)
	var by_period: Array = facts["by_period"]
	var regular := int(facts["periods"])
	var head: Array = [""]
	var widths: Array[float] = []
	for period in (by_period[0] as Array).size():
		head.append(str(period + 1) if period < regular else ("OT" if (by_period[0] as Array).size() == regular + 1 else "OT%d" % (period - regular + 1)))
		widths.append(26.0)
	if decided == "SO":
		head.append("SO")
		widths.append(26.0)
	head.append("T")
	widths.append(30.0)
	var rows: Array = [head]
	var winner := -1 if int(goals[0]) == int(goals[1]) else (0 if int(goals[0]) > int(goals[1]) else 1)
	for side: int in [1, 0]:
		var row: Array = [_team_word(teams[side])]
		for count: Variant in by_period[side]:
			row.append(str(int(count)))
		if decided == "SO":
			row.append("1" if side == winner else "0")
		row.append(str(int(goals[side])))
		rows.append(row)
	var table := PaperTable.make(column, rows, widths)
	table.ruled[0] = true
	var scoring: Array = facts["scoring"]
	var last := 0
	var lines: Array = []
	for goal: Dictionary in scoring:
		if int(goal["period"]) != last:
			if not lines.is_empty():
				_small(column, _period_title(last, regular), "\n".join(lines))
			lines = []
			last = int(goal["period"])
		var helpers: Array = (goal["assists"] as Array).map(func(key: Variant) -> String: return _name(facts, str(key)))
		var extra: String = {"PP": " (pp)", "SH": " (sh)"}.get(str(goal["strength"]), "") + (" (en)" if bool(goal["empty"]) else "")
		lines.append("%s, %s%s, %s%s" % [str(teams[int(goal["side"])]["id"]), _name(facts, str(goal["scorer"])), " (%s)" % ", ".join(helpers) if not helpers.is_empty() else "", PaperText.clock(int(goal["time"])), extra])
	if not lines.is_empty():
		_small(column, _period_title(last, regular), "\n".join(lines))
	if scoring.is_empty():
		_small(column, "Scoring", "None.")
	if decided == "SO" and winner >= 0:
		_small(column, "Shootout", "%s won." % _team_word(teams[winner]))
	var shots: Array = facts["shots"]
	_small(column, "Shots on goal", "%s %d, %s %d" % [_team_word(teams[1]), int(shots[1]), _team_word(teams[0]), int(shots[0])])
	var stats: Array = facts.get("stats", [])
	if stats.size() == 2:
		_small(column, "Power plays", "%s %d of %d; %s %d of %d" % [_team_word(teams[1]), int(stats[1]["ppg"]), int(stats[1]["pp"]), _team_word(teams[0]), int(stats[0]["ppg"]), int(stats[0]["pp"])])
	var penalties: Array = facts.get("penalties", [[], []])
	var listed: Array = []
	for side: int in [1, 0]:
		var names: Array = (penalties[side] as Array).map(func(entry: Array) -> String: return "%s %d" % [_name(facts, str(entry[1])), int(entry[0])])
		if not names.is_empty():
			listed.append("%s: %s" % [str(teams[side]["id"]), ", ".join(names)])
	_small(column, "Penalty minutes", "; ".join(listed) if not listed.is_empty() else "None.")
	var goalies: Array = facts.get("goalies", [[], []])
	var keepers: Array = []
	for side: int in [1, 0]:
		for key: Variant in goalies[side]:
			var keeper: Dictionary = facts["players"].get(str(key), {})
			if not keeper.is_empty():
				keepers.append("%s, %s %d-%d" % [str(teams[side]["id"]), _name(facts, str(key)), int(keeper["sv"]) + int(keeper["ga"]), int(keeper["sv"])])
	_small(column, "Goaltenders (shots-saves)", "; ".join(keepers))
	var stars: Array = []
	for index in (facts.get("stars", []) as Array).size():
		var key := str(facts["stars"][index])
		if (facts["players"] as Dictionary).has(key):
			stars.append("%d. %s, %s" % [index + 1, _name(facts, key, false), str(teams[int(facts["players"][key]["side"])]["id"])])
	_small(column, "Three stars", "\n".join(stars))


static func _period_title(period: int, regular: int) -> String:
	if period <= regular:
		return PaperText.ordinal(period) + " period"
	return "Overtime" if period == regular + 1 else PaperText.ordinal(period - regular) + " overtime"


func _standings(parent: Node, rows: Array, with_moves := false) -> void:
	var lines: Array = [["", "GP", "W-L-OT", "PTS"]]
	var widths: Array[float] = [30.0, 66.0, 34.0]
	if with_moves:
		lines[0].append("")
		widths.append(30.0)
	var table_rows: Array = lines
	var bold := {}
	for row: Dictionary in rows:
		var line: Array = ["%d. %s" % [int(row["place"]), row["name"]], str(int(row["gp"])), str(row["record"]), str(int(row["points"]))]
		if with_moves:
			var move := int(row.get("move", 0))
			line.append("+%d" % move if move > 0 else (str(move) if move < 0 else ""))
		if bool(row.get("own", false)):
			bold[table_rows.size()] = true
		table_rows.append(line)
	var table := PaperTable.make(parent, table_rows, widths)
	table.ruled[0] = true
	table.bold = bold


func _build_game_boxes(boxes: Array[VBoxContainer], facts: Dictionary) -> void:
	PaperLook.section(boxes[0], str(facts.get("table_title", "Standings")) + " standings")
	_standings(boxes[0], facts.get("table", []))
	var next: Dictionary = facts.get("next", {})
	PaperLook.section(boxes[1], "Next game")
	if next.is_empty():
		_small(boxes[1], "", "No game is scheduled.")
	else:
		var own: Dictionary = facts["teams"][int(facts.get("side", 0))]
		var other := str(next["name"]) if str(next["name"]) != "" else str(next["city"])
		_small(boxes[1], "", "%s\n%s %s %s%s" % [next["date"], _team_word(own), "vs." if bool(next["home"]) else "at", other, "" if bool(next["playoff"]) else "\n%s record: %s" % [other, next["record"]]])
	var notes: Array = text.get("notes", [])
	if not notes.is_empty():
		PaperLook.section(boxes[1], "Notebook")
		for note: String in notes:
			_small(boxes[1], "", note)
	_build_ad(boxes[2])


func _build_week_side(column: VBoxContainer, facts: Dictionary) -> void:
	if facts.has("bracket") and not (facts["bracket"].get("rounds", []) as Array).is_empty():
		PaperLook.section(column, "%s bracket" % facts["bracket"]["title"] if str(facts["bracket"]["title"]) != "championship" else "Playoff bracket")
		column.add_child(PaperBracket.make(facts["bracket"], _column, str(facts.get("own", {}).get("id", ""))))
	if bool(facts["playoff"]) and not (text.get("briefs", {}).get("series", []) as Array).is_empty():
		PaperLook.section(column, "Playoffs")
		_small(column, "", "\n".join(text["briefs"]["series"]))
	else:
		PaperLook.section(column, "Standings")
		_standings(column, facts.get("table", []), true)
	PaperLook.section(column, "Playoff scoring leaders" if bool(facts["playoff"]) else "Scoring leaders")
	var rows: Array = [["", "G", "A", "PTS"]]
	for leader: Dictionary in facts.get("leaders", []):
		rows.append(["%s, %s" % [("%s. %s" % [str(leader["first"]).left(1), leader["last"]]), leader["team"]], str(int(leader["g"])), str(int(leader["a"])), str(int(leader["points"]))])
	var widths: Array[float] = [26.0, 26.0, 34.0]
	PaperTable.make(column, rows, widths).ruled[0] = true


func _build_week_boxes(boxes: Array[VBoxContainer], facts: Dictionary) -> void:
	var briefs: Dictionary = text.get("briefs", {})
	PaperLook.section(boxes[0], "Around the league")
	for line: String in briefs.get("around", []):
		_small(boxes[0], "", line)
	if not (briefs.get("moves", []) as Array).is_empty():
		_small(boxes[0], "Transactions", "\n".join(briefs["moves"]))
	if (briefs.get("around", []) as Array).is_empty() and (briefs.get("moves", []) as Array).is_empty():
		_small(boxes[0], "", "A quiet week: %d games and nothing out of the ordinary." % int(facts["games"]))
	PaperLook.section(boxes[1], "Hot and cold")
	_small(boxes[1], "Hot", "\n".join(briefs.get("hot", [])))
	_small(boxes[1], "Cold", "\n".join(briefs.get("cold", [])))
	if (briefs.get("hot", []) as Array).is_empty() and (briefs.get("cold", []) as Array).is_empty():
		_small(boxes[1], "", "No streaks worth the ink yet.")
	if not (briefs.get("hurt", []) as Array).is_empty():
		PaperLook.section(boxes[1], "Injuries")
		_small(boxes[1], "", "\n".join(briefs["hurt"]))
	PaperLook.section(boxes[2], "Games to watch")
	_small(boxes[2], "", "\n".join(briefs.get("ahead", [])) if not (briefs.get("ahead", []) as Array).is_empty() else "No games are scheduled.")
	_build_ad(boxes[2])


## The weekly column, under the page's two small boxes: the ranking on the left, the opinions on the right.
func _build_column(left: VBoxContainer) -> void:
	var column: Dictionary = text.get("column", {})
	if column.is_empty():
		return
	PaperLook.section(left, "The column")
	var headline := PaperLook.words(left, str(column["headline"]), "head", 24)
	headline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	PaperLook.words(left, "By %s  ·  Opinion" % str(column["by"]).to_upper(), "agate", 12, PaperLook.SOFT)
	var row := PaperLook.row(left)
	var sides: Array[VBoxContainer] = [PaperLook.column(row, 6)]
	PaperLook.divider(row)
	sides.append(PaperLook.column(row, 6))
	for side in sides:
		side.custom_minimum_size.x = _column
	var paragraphs: Array = column["paragraphs"]
	# The opening and the ranking go left, the rest right.
	var ranked := paragraphs.filter(func(paragraph: String) -> bool: return paragraph.left(2) in ["1.", "2.", "3.", "4.", "5."]).size()
	for index in paragraphs.size():
		PaperLook.paragraph(sides[0 if index <= ranked else 1], str(paragraphs[index]), 15)


## A small ad in the corner, from the league's rink-board sponsors or from whoever set ad_source.
func _build_ad(parent: Node) -> void:
	var ad := {}
	if ad_source.is_valid():
		ad = ad_source.call(league, edition)
	elif not league.sponsors.is_empty():
		var pick := absi(hash(str(edition["key"]) + "/ad"))
		var sponsor: Dictionary = league.sponsors[pick % league.sponsors.size()]
		var lines: Array = (sponsor.get("lines", []) as Array).duplicate()
		if not Sponsors.rival_of(league.sponsors, sponsor).is_empty():
			lines.append_array(sponsor.get("jabs", []))
		# A sponsor without a slogan of its own still gets a line: what it is to the league.
		var plain: Array = ["Proud rink-board sponsor of the %s" % league.name, "Seen on the boards all season", "Supporting hockey in every %s arena" % league.name, "On the boards. In the game."]
		ad = {"name": str(sponsor["name"]), "line": str(lines[(pick / 7) % lines.size()]) if not lines.is_empty() else str(plain[(pick / 7) % plain.size()])}
	if ad.is_empty() or str(ad.get("name", "")) == "":
		return
	var gap := Control.new()
	gap.custom_minimum_size.y = 4
	parent.add_child(gap)
	var frame := PanelContainer.new()
	var look := StyleBoxFlat.new()
	look.bg_color = Color(PaperLook.INK, 0.04)
	look.border_color = PaperLook.INK
	look.set_border_width_all(2)
	look.set_content_margin_all(10)
	frame.add_theme_stylebox_override("panel", look)
	parent.add_child(frame)
	var inside := PaperLook.column(frame, 2)
	var tag := PaperLook.words(inside, "ADVERTISEMENT", "agate", 10, PaperLook.SOFT)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var name := PaperLook.words(inside, str(ad["name"]), "head", 24)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if str(ad.get("line", "")) != "":
		var line := PaperLook.words(inside, str(ad["line"]), "agate", 14)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
