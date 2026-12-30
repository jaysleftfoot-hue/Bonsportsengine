class_name Attributes
extends RefCounted
## A player's ratings as rows: what it is, a bar and the number. A skater has eight, with their parts under them (Skills).

const ABOUT := {
	"goalie_iq": "How well he reads the game: seeing the shot or pass coming, when to come out and when to cover the puck.",
	"reflexes": "How quickly he reacts to a shot. Matters most for hard shots and tips.",
	"positioning": "How well he stands in the way before the shot comes.",
	"rebounds": "How well he holds on to shots or steers them away from trouble.",
	"butterfly": "How good he is down on his pads. Matters most for shots from the slot and in close.",
	"stand_up": "How good he is on his feet. Matters most for shots from far out and against a move around him.",
}

const GOALIE_ORDER: Array[String] = ["goalie_iq", "reflexes", "positioning", "butterfly", "stand_up", "rebounds", Skills.DURABILITY]


## What makes the most difference comes first. The parts of a skater's ratings are not in it.
static func order(player: Player) -> Array[String]:
	return GOALIE_ORDER if player.is_goalie() else _skater_order()


static func _skater_order() -> Array[String]:
	var keys: Array[String] = []
	keys.assign(Skills.MAIN.keys())
	return keys


static func about(key: String) -> String:
	if key == Player.STAMINA:
		return Stamina.MEANING
	return ABOUT[key] if ABOUT.has(key) else str(Skills.MAIN[key]["about"] if Skills.MAIN.has(key) else Skills.ABOUT[key][1])


## `marks` can hold a value for each rating to compare with, shown as a line on the bar.
## With `hide` only the ratings in the scouts' report are shown. With a `league`, those of opponents that the pro scouts
## haven't found out are left open too.
## `with_parts` adds the parts under each rating. Without them they are in its tip.
static func build(parent: Node, player: Player, marks := {}, tall := 24, hide := false, league: League = null, with_parts := false) -> void:
	var graded := ProspectGrade.hides(player)
	if graded:
		# What is usual in the league says nothing about someone his age.
		marks = {}
	for key in order(player):
		var known := (not hide or Scouting.knows(player, key)) and (hide or league == null or ProScouting.knows(league, player, key))
		var value := _value(player, key, graded) if known else 0
		var parts: Array = Skills.MAIN[key]["parts"] if not player.is_goalie() else []
		var row := UiKit.row(parent, 10)
		row.custom_minimum_size.y = tall
		row.tooltip_text = about(key)
		if known and not with_parts:
			for part: String in parts:
				row.tooltip_text += "\n%s %s" % [Player.rating_title(part), _text(player, part, graded)]
		var title := UiKit.label(row, Player.rating_title(key), UiKit.BODY if tall > 24 else UiKit.SMALL)
		title.custom_minimum_size.x = 104 if with_parts else 98
		var meter := Meter.make(row, bar(value) if graded and known else float(value), 99, UiKit.rating_color(value), 10.0 if tall > 24 else 8.0)
		meter.mark = marks.get(key, -1.0)
		number(row, _text(player, key, graded) if known else "?", UiKit.rating_color(value) if known else UiKit.MUTED, tall)
		if with_parts and not parts.is_empty():
			_part_rows(parent, player, parts, known, marks)


## The parts of a rating in two columns, set in and smaller. Only what is strong or weak has a color.
static func _part_rows(parent: Node, player: Player, parts: Array, known: bool, marks: Dictionary) -> void:
	var margin := UiKit.margin(parent, 0)
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_bottom", 7)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 28)
	grid.add_theme_constant_override("v_separation", 0)
	margin.add_child(grid)
	var graded := ProspectGrade.hides(player)
	for key: String in parts:
		var value := _value(player, key, graded)
		var row := UiKit.row(grid, 6)
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.custom_minimum_size = Vector2(150, 21)
		row.tooltip_text = "%s%s" % [about(key), " Usual for his position: %d." % roundi(marks[key]) if marks.has(key) else ""]
		var title := UiKit.label(row, Player.rating_title(key), UiKit.SMALL, UiKit.MUTED)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		number(row, _text(player, key, graded) if known else "?", StatTable.score_color(value) if known else UiKit.MUTED, 21)


static func _value(player: Player, key: String, graded: bool) -> int:
	return ProspectGrade.level(player, key) if graded else roundi(player.rating(key))


static func _text(player: Player, key: String, graded: bool) -> String:
	return ProspectGrade.of(player, key) if graded else str(roundi(player.rating(key)))


## How long the bar of a grade is: full for an A+ and nearly empty for an F.
static func bar(level: int) -> float:
	return lerpf(8.0, 99.0, clampf((level - 59.0) / 36.0, 0.0, 1.0))


## The number at the end of a bar: always as wide, written to the right, and never taller than its row.
static func number(row: Node, text: String, color: Color, tall: int) -> Label:
	var place := Control.new()
	place.custom_minimum_size = Vector2(30, tall)
	place.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(place)
	var result := UiKit.headline(place, text, UiKit.HEADING if tall > 24 else UiKit.TITLE + 1, color)
	result.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Letters have taller lines than numbers.
	result.grow_vertical = Control.GROW_DIRECTION_BOTH
	result.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	result.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	result.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return result


## The average ratings of everyone in the league who plays the same position, the main ones and their parts.
static func usual(league: League, position: String) -> Dictionary:
	var totals := {}
	var count := 0
	for team in league.teams:
		for player in team.roster:
			if player.position == position:
				count += 1
				for key: String in player.shown_ratings() + ([] if player.is_goalie() else _skater_order()):
					# Faceoffs are in both lists.
					totals[key] = float(totals.get(key, 0.0)) + player.rating(key) * (0.5 if key == "faceoffs" else 1.0)
	for key: String in totals:
		totals[key] /= count
	return totals
