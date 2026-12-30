class_name StatTable
extends Control
## A table of plates: tall rows with the player's picture, right-aligned numbers, colored ratings, logos, and
## names that open the player or team. Click a heading to sort. It draws only the rows on screen, so long lists are
## as quick as short ones.
##
## A cell can be a text, a number, a Player, a Team, a list of results for a form strip ("W", "L",
## "O" for lost in overtime, "T"), null for empty, or a Dictionary with any of: text, sort, color,
## tip, icon, in_color (for an icon that is a picture), rating (shows a colored chip), link (a Player or Team), player
## (whose name this is, if it isn't a link), note (small text after it), press (called when it is clicked), bar (how full a
## small bar is, from 0 to 1).

## A row was clicked, or chosen with Enter. Rows without data don't do anything.
signal row_chosen(data: Variant)
signal player_opened(player: Player)
## The group of columns on screen has changed.
signal page_turned(group: String)
signal team_opened(team: Team)
## The row under the pointer or picked with the keyboard changed. Null when there is none.
signal pointed_at(data: Variant)

const ROW := 40.0
## Rows get taller, up to this, when there are too few of them to fill the table.
const TALLEST_ROW := 46.0
## A heading between groups of rows is slimmer than a row.
const HEADING_ROW := 26.0
const HEADER := 30.0
const PADDING := 7.0
const ICON := 22.0
## The part of a bust picture that is shown in a row: the head and the top of the shoulders.
const FACE := Rect2(116, 6, 200, 160)
## Pictures are only asked for once the list has been still for this long, in milliseconds, and so many at a time:
## taking one can cost a frame, which doesn't show while nothing moves.
const REST := 250
const AT_ONCE := 4
const FORM_MARK := 14.0

## Columns that take turns when a table has too many for big figures, by their heading. A column in no group
## always shows. The goalies' group only counts in a table with a save share.
const GROUPS := {
	"INFO": ["Hand", "Age", "POT", "Salary", "Years", "From", "Rights"],
	"STATS": ["GP", "G", "A", "PTS", "+/-", "TOI"],
	"RATINGS": ["Off IQ", "Def IQ", "Shooting", "Playmaking", "Agility", "Physical", "Defense", "Faceoffs"],
	"GOALIES": ["GP", "TOI", "W", "Saves", "GA", "SO", "SV%", "Goalie IQ", "Reflexes", "Position", "Butterfly", "Stand-up", "Rebounds", "Durability"],
}
## The column that gets a block in the team's color when the table is not sorted, by its heading.
const KEY_TITLES: Array[String] = ["PTS"]
## How much wider than asked a column of figures gets when there is room.
const WIDER := 1.4
## Sizes of the figures, the names and the overall in its chip.
const FIGURE := 22
const NAME := 20
const CHIP := 22
## A rating without a chip is colored from here up, and below here.
const STRONG := 82
const WEAK := 55
## The group of GROUPS on screen, for every table.
static var page := "STATS"

class Row:
	var cells: Array = []
	var data: Variant = null
	var is_heading := false
	var marked := false
	var dimmed := false


## The row that is highlighted after a click. Off for tables where a click opens another screen.
var keeps_selection := false
## Makes the control as tall as its rows, for short tables inside panels.
var fits_rows := false
## Fills the first column with 1, 2, 3 in the order shown, whatever the table is sorted by.
var numbers_first := false
## Leaves out its own sheet, for tables inside a panel.
var bare := false
## Whether the groups of columns take turns even when there is room for all of them, because all at once is too much to read.
var always_pages := false
## Pages of this table alone, in their order. Its columns say which one they are on ("page"), and GROUPS doesn't count. Whoever
## sets them shows buttons for them too, so the heading has none.
var own_pages: Array[String] = []
## Whether a few rows may grow to fill the room.
var fills := true
## Whether rows about a player show his picture. Off for lists that are too long or not about people.
var portraits := true
## Finds the team whose uniform a player wears in his picture: func(player) -> Team or null. HubTab sets it.
var team_finder := Callable()

var _sheet := UiKit.sheet(0, 0)
var _row := ROW
var _letters := UiKit.SMALL
var _columns: Array[Dictionary] = []
var _rows: Array[Row] = []
## The rows in the order they are shown.
var _view: Array[Row] = []
var _widths: Array[float] = []
var _sort_column := -1
var _sort_down := true
var _hover_row := -1
var _hover_column := -1
var _hover_link := false
var _hover_header := -1
var _current := -1
## The heading picked with the keyboard, or -1 while the rows are.
var _key_header := -1
var _bar := VScrollBar.new()
var _shortened := {}
var _chips := {}
## Pictures being waited for: when each was asked for, by player id. The pictures themselves stay with Portraits.
var _asked := {}
var _moved_at := 0
var _asks_again := false
var _tops := PackedFloat32Array([0.0])
var _groups: Array[String] = []
var _key := -1
var _pager := Rect2()
var _paged := false
## Whether the goalies stand above the skaters: while the goalies' columns are on screen.
var _goalies_up := false
var _ink: Variant = null
var _teams := {}
## The row that has its picture already: one is enough, however many cells are about the player.
var _pictured_row := -1


## One column. `width` is its least width. Options: grow (share of the spare width), left (align left),
## tip (what the heading stands for), kind ("rating" in a chip, "score" for a rating without one, "money", "signed",
## "share"), always (shows with every group of columns), extra (left out when there isn't room), short (teams by their id), fixed (can't be sorted).
static func col(title: String, width: float, options := {}) -> Dictionary:
	return options.merged({"title": title, "width": width}, true)


static func make(parent: Node, columns: Array[Dictionary]) -> StatTable:
	var table := StatTable.new()
	table._columns = columns
	table.bare = parent.get_parent() is PanelContainer
	table.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	table.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(table)
	return table


static func row(cells: Array, data: Variant = null, marked := false) -> Row:
	var result := Row.new()
	result.cells = cells
	result.data = data
	result.marked = marked
	return result


## A line of text that splits the table. Sorting stays inside the parts.
static func heading(text: String) -> Row:
	var result := Row.new()
	result.cells = [text]
	result.is_heading = true
	return result


## What the scouts expect a player to become, as a cell.
static func potential(player: Player) -> Dictionary:
	return {"text": player.potential_text(), "sort": player.potential_level() * 100 + (ProspectGrade.level(player) if ProspectGrade.hides(player) else player.overall()), "color": UiKit.rating_color(player.potential_level()), "tip": PotentialGrade.explain(player)}


## His overall, or a grade for a prospect.
static func overall(player: Player) -> Variant:
	if not ProspectGrade.hides(player):
		return player.overall()
	var level := ProspectGrade.level(player)
	return {"text": ProspectGrade.of(player), "sort": level - 100, "color": UiKit.rating_color(level), "tip": ProspectGrade.TIP}


## A player's name with his number, and whether he is hurt.
static func name_cell(player: Player) -> Dictionary:
	var cell := {"text": player.full_name(), "sort": player.last_name + player.first_name, "link": player}
	if player.verdict != "":
		cell.merge({"icon": Icons.verdict(player.verdict, int(ICON)), "in_color": true, "tip": "%s is %s" % [player.full_name(), "one of a kind" if Generational.is_great(player) else ("a generational talent" if Generational.is_one(player) else "a " + player.verdict)]})
	if not player.is_healthy():
		cell["note"] = "out %d d" % player.injury_days
		cell["tip"] = "%s: %s, back in %s" % [player.full_name(), player.injury, UiKit.plural(player.injury_days, "day")]
	elif Loans.is_away(player):
		cell["note"] = "on loan"
	return cell


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	clip_contents = true
	custom_minimum_size = Vector2(120, HEADER + ROW * 2)
	_bar.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	_bar.value_changed.connect(func(_value: float) -> void:
		_moved_at = Time.get_ticks_msec()
		queue_redraw())
	add_child(_bar, false, Node.INTERNAL_MODE_BACK)
	resized.connect(_fit)
	mouse_exited.connect(func() -> void: _hover_at(Vector2(-1, -1)))
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func set_columns(columns: Array[Dictionary]) -> void:
	_columns = columns
	_sort_column = -1
	_key_header = -1


func columns() -> Array[Dictionary]:
	return _columns


## Replaces the rows. The sorting, the place it is scrolled to and the chosen row stay.
func set_rows(rows: Array[Row], message_if_empty := "") -> void:
	var chosen: Variant = _view[_current].data if _current >= 0 and _current < _view.size() else null
	_rows = rows
	if rows.is_empty() and message_if_empty != "":
		_rows = [heading(message_if_empty)]
	_shortened.clear()
	_teams.clear()
	_sort()
	_current = -1
	if chosen != null:
		for i in _view.size():
			if is_same(_view[i].data, chosen):
				_current = i
	if fits_rows:
		custom_minimum_size.y = HEADER
		for entry in _rows:
			custom_minimum_size.y += HEADING_ROW if entry.is_heading else ROW
	_fit()


func sort_by(column: int, down := true) -> void:
	_sort_column = column
	_sort_down = down
	_sort()
	queue_redraw()


## Scrolls to the row with this data and picks it out.
func choose(data: Variant) -> void:
	for i in _view.size():
		if is_same(_view[i].data, data):
			_current = i
			_show_row.call_deferred(i)
	queue_redraw()


## The data of all rows from the top down, as they are sorted now.
func shown_data() -> Array:
	return _view.map(func(entry: Row) -> Variant: return entry.data).filter(func(data: Variant) -> bool: return data != null)


func scroll_to_marked() -> void:
	for i in _view.size():
		if _view[i].marked:
			# In the middle, once the table has its size.
			(func() -> void: _bar.value = _tops[i] - (_bar.page - _row) / 2.0).call_deferred()
			return


func scroll_to_top() -> void:
	_bar.value = 0


func _show_row(index: int) -> void:
	if index < 0 or index + 1 >= _tops.size():
		return
	if _tops[index] < _bar.value:
		_bar.value = _tops[index]
	elif _tops[index + 1] > _bar.value + _bar.page:
		_bar.value = _tops[index + 1] - _bar.page


## Where the row with this data is drawn, for tests.
func row_rect(data: Variant) -> Rect2:
	for i in mini(_view.size(), _tops.size() - 1):
		if is_same(_view[i].data, data):
			return Rect2(0, HEADER + _tops[i] - _bar.value, size.x, _tops[i + 1] - _tops[i])
	return Rect2()


func _fit() -> void:
	var room := maxf(size.y - HEADER, 0.0)
	_row = clampf(floorf(room / maxi(_view.size(), 1)), ROW, TALLEST_ROW) if fills and _view.size() > 2 else ROW
	# Where every row starts: headings between groups are slimmer than the rows.
	_tops.resize(_view.size() + 1)
	var top := 0.0
	for i in _view.size():
		_tops[i] = top
		top += HEADING_ROW if _view[i].is_heading else _row
	_tops[_view.size()] = top
	_bar.max_value = maxf(top, 1.0)
	_bar.page = room
	_bar.visible = top > room + 0.5 and not fits_rows
	_bar.offset_top = HEADER
	_bar.offset_left = -_bar.get_combined_minimum_size().x
	_bar.step = 1
	_fit_columns(size.x - (_bar.get_combined_minimum_size().x if _bar.visible else 0.0))
	if _goalies_up != (_paged and _page() == "GOALIES"):
		_goalies_up = not _goalies_up
		var chosen: Variant = _view[_current].data if _current >= 0 and _current < _view.size() else null
		# Everyone stays under his own heading, so the rows start where they did.
		_sort()
		_current = -1
		for i in _view.size():
			if chosen != null and is_same(_view[i].data, chosen):
				_current = i
		scroll_to_top()
	queue_redraw()


## Shares out spare width. When there is too little, extra columns go first, then wide ones shrink.
func _fit_columns(room: float) -> void:
	_widths.clear()
	_groups = _groups_here()
	var needed := 80.0
	for column in _columns:
		needed += float(column["width"]) * (1.0 if column.get("left", false) else WIDER)
	_paged = _groups.size() > 1 and (needed > room or always_pages)
	var gone: Array[bool] = []
	var figures := 0.0
	var others := 0.0
	for column in _columns:
		var mine := _groups_of(column)
		gone.append(_paged and not mine.is_empty() and not _page() in mine)
		if gone[-1]:
			continue
		if column.get("left", false):
			others += float(column["width"])
		else:
			figures += float(column["width"])
	# Figures get wider columns as far as the names keep their room.
	var wider := clampf((room - others - 150.0) / maxf(figures, 1.0), 1.0, WIDER)
	var total := 0.0
	var share := 0.0
	for i in _columns.size():
		var width := 0.0 if gone[i] else float(_columns[i]["width"]) * (1.0 if _columns[i].get("left", false) else wider)
		_widths.append(width)
		total += width
		share += 0.0 if gone[i] else float(_columns[i].get("grow", 0.0))
	for i in range(_columns.size() - 1, -1, -1):
		if total > room and _columns[i].get("extra", false) and _widths[i] > 0.0:
			total -= _widths[i]
			_widths[i] = 0.0
	if share > 0.0:
		for i in _columns.size():
			if not gone[i]:
				_widths[i] = maxf(_widths[i] + (room - total) * float(_columns[i].get("grow", 0.0)) / share, 0.0)


## The groups of GROUPS this table has columns of its own for, in their order.
func _groups_here() -> Array[String]:
	if not own_pages.is_empty():
		return own_pages
	var saves := _columns.any(func(column: Dictionary) -> bool: return str(column["title"]) in ["SV%", "Reflexes"])
	var found: Array[String] = []
	for group: String in GROUPS:
		if group == "GOALIES" and not saves:
			continue
		for column in _columns:
			if column.get("always", false):
				continue
			var title := str(column["title"])
			var shared := false
			for other: String in GROUPS:
				shared = shared or (other != group and title in GROUPS[other] and (other != "GOALIES" or saves))
			if title in GROUPS[group] and not shared and not group in found:
				found.append(group)
	return found


## The groups a column belongs to, among those of this table.
func _groups_of(column: Dictionary) -> Array[String]:
	var found: Array[String] = []
	if not own_pages.is_empty():
		if column.has("page"):
			found.append(str(column["page"]))
		return found
	for group in _groups:
		if str(column["title"]) in GROUPS[group] and not column.get("always", false):
			found.append(group)
	return found


## The group on screen: the one every table shares, or else the ratings for offense, or this table's first.
func _page() -> String:
	if page in _groups:
		return page
	return "RATINGS" if "RATINGS" in _groups else ("" if _groups.is_empty() else _groups[0])


## Shows the next or the last group of columns.
func _turn(step: int) -> void:
	if _paged:
		show_page(_groups[posmod(_groups.find(_page()) + step, _groups.size())])


func show_page(group: String) -> void:
	page = group
	_fit()
	page_turned.emit(_page())


## The column with the block in the team's color: the sorted one, or else the one that matters most.
func _key_column() -> int:
	if _sort_column >= 0:
		var sorted := _columns[_sort_column]
		return _sort_column if not sorted.get("left", false) and str(sorted.get("kind", "")) != "rating" and _widths[_sort_column] > 0.0 else -1
	for i in _columns.size():
		if (_columns[i].get("key", false) or str(_columns[i]["title"]) in KEY_TITLES) and _widths[i] > 0.0:
			return i
	return -1


func _sort() -> void:
	if (_sort_column < 0 or _sort_column >= _columns.size()) and not _goalies_up:
		_view = _rows
		return
	_view = []
	var part: Array[Row] = []
	for entry in _rows:
		if entry.is_heading:
			_view.append_array(_sorted(part))
			part.clear()
			_view.append(entry)
		else:
			part.append(entry)
	_view.append_array(_sorted(part))


func _sorted(part: Array[Row]) -> Array[Row]:
	if _goalies_up:
		var is_goalie := func(entry: Row) -> bool: return entry.data is Player and (entry.data as Player).is_goalie()
		var goalies: Array[Row] = []
		var others: Array[Row] = []
		for entry in part:
			(goalies if is_goalie.call(entry) else others).append(entry)
		return _in_order(goalies) + _in_order(others)
	return _in_order(part)


func _in_order(part: Array[Row]) -> Array[Row]:
	if _sort_column < 0 or _sort_column >= _columns.size():
		return part
	var keyed: Array = []
	for i in part.size():
		var key: Variant = _sort_value(part[i].cells[_sort_column] if _sort_column < part[i].cells.size() else null)
		keyed.append([key, i])
	var down := _sort_down
	keyed.sort_custom(func(a: Array, b: Array) -> bool:
		if (a[0] == null) != (b[0] == null):
			return b[0] == null
		if a[0] == null or typeof(a[0]) == typeof(b[0]) and a[0] == b[0]:
			return a[1] < b[1]
		if a[0] is String or b[0] is String:
			var order := str(a[0]).naturalnocasecmp_to(str(b[0]))
			return order > 0 if down else order < 0
		return a[0] > b[0] if down else a[0] < b[0])
	var result: Array[Row] = []
	for entry: Array in keyed:
		result.append(part[entry[1]])
	return result


## Null for cells that say nothing, which always go last.
static func _sort_value(cell: Variant) -> Variant:
	if cell is Dictionary:
		if cell.has("sort"):
			return cell["sort"]
		return cell["rating"] if cell.has("rating") else _sort_value(cell.get("text"))
	if cell is Player:
		return cell.last_name + cell.first_name
	if cell is Team:
		return cell.full_name()
	if cell is Array:
		return (cell as Array).count("W") * 100 - (cell as Array).count("L")
	if cell is String and cell == "":
		return null
	return float(cell) if cell is int else cell


func _get_minimum_size() -> Vector2:
	return Vector2(120, HEADER)


func _draw() -> void:
	if not bare:
		draw_style_box(_sheet, Rect2(Vector2.ZERO, size))
	_key = _key_column()
	for i in mini(_view.size(), _tops.size() - 1):
		var top := HEADER + _tops[i] - _bar.value
		if top > size.y:
			break
		if top + _row >= HEADER:
			_draw_row(i, top)
	_draw_header()
	if not bare:
		UiKit.look.frame(self, Rect2(Vector2.ZERO, size), "table")


func _draw_header() -> void:
	# A solid plate with a line in the team's color under it.
	var plate := UiKit.head_plate()
	var ink := Palette.ink_on(plate)
	UiKit.plate(self, Rect2(0, 0, size.x, HEADER - 2), plate, "header")
	draw_rect(Rect2(0, HEADER - 2, size.x, 2), UiKit.TEAM_SECOND)
	var x := 0.0
	var tabs_end := 0.0
	var widest: float = _widths.max() if not _widths.is_empty() else 0.0
	for width in _widths:
		tabs_end += width
		if width == widest:
			break
	# The switch between groups stands in the widest column, whose own heading gives way when there is no room for both.
	var switch := 0.0
	var tabs := _paged and own_pages.is_empty()
	if tabs:
		for group in _groups:
			switch += _width(group, UiKit.TINY, UiKit.caption_font) + 18
		# Tabs that are always there keep their place, whichever of them is open.
		if always_pages:
			tabs_end = minf(switch + 18, tabs_end)
	for i in _columns.size():
		var width := _widths[i]
		if width > 0.0:
			var active := i == _hover_header or (has_focus() and i == _key_header)
			if active and not _columns[i].get("fixed", false):
				draw_rect(Rect2(x, 0, width, HEADER - 2), plate.lerp(ink, 0.14))
			var color := ink if i == _sort_column or active else Palette.softer(ink, plate, 0.25)
			var title := str(_columns[i]["title"]).to_upper()
			# Figures are in the middle of their column, and so is their heading.
			var wide := minf(_width(title, UiKit.TINY, UiKit.caption_font), width - PADDING * 2)
			var left := x + PADDING if _is_left(i) else x + (width - wide) / 2
			var tabs_from := tabs_end - 4.0 - switch
			var covered: bool = tabs and left < tabs_end and left + wide + 12 > tabs_from
			if not covered:
				_write(title, Rect2(left, 0, wide, HEADER), color, true, UiKit.TINY, UiKit.caption_font)
			if i == _sort_column and not covered:
				_draw_arrow(Vector2(minf(left + wide + 7, x + width - 4), HEADER / 2), color)
		x += width
	_pager = Rect2()
	if tabs:
		# The groups of columns that take turns, at the end of the widest column, the one on screen in full ink.
		var at := tabs_end - 4.0
		var end := at
		for g in range(_groups.size() - 1, -1, -1):
			var wide := _width(_groups[g], UiKit.TINY, UiKit.caption_font)
			at -= wide + 18
			if _groups[g] == _page():
				draw_rect(Rect2(at - 7, 5, wide + 14, HEADER - 12), ink)
			_write(_groups[g], Rect2(at, 0, wide, HEADER - 2), plate if _groups[g] == _page() else ink, true, UiKit.TINY, UiKit.caption_font)
		_pager = Rect2(at - 7, 0, end - at + 7, HEADER)


func _draw_arrow(at: Vector2, color: Color) -> void:
	var tip := 2.5 if _sort_down else -2.5
	draw_colored_polygon(PackedVector2Array([at + Vector2(-3.5, -tip), at + Vector2(3.5, -tip), at + Vector2(0, tip)]), color)


func _is_left(column: int) -> bool:
	return _columns[column].get("left", false)


func _draw_row(index: int, top: float) -> void:
	var entry := _view[index]
	if entry.is_heading:
		var strip := Rect2(0, top, size.x, HEADING_ROW)
		draw_rect(strip, Color(UiKit.BACKGROUND, 0.55))
		_write(str(entry.cells[0]), strip.grow_individual(-PADDING, 0, -PADDING, 0), UiKit.MUTED, true, UiKit.SMALL, UiKit.caption_font)
		return
	# Every row is a plate of its own, with a dark gap under it.
	var plate := Rect2(0, top, size.x, _row - 1)
	draw_rect(plate, Color(UiKit.STRIPE.lightened(0.04), 0.95) if index % 2 == 1 else Color(UiKit.STRIPE, 0.6))
	if entry.marked:
		draw_rect(plate, Color(UiKit.TEAM_MARK, 0.15))
		draw_rect(Rect2(0, top, 4, _row - 1), UiKit.TEAM_MARK)
	# The chosen row, or the one under the pointer where rows are not chosen, is a light bar with dark writing.
	_ink = null
	if entry.data != null and (index == _current if keeps_selection else index == _hover_row):
		draw_rect(plate, UiKit.TEXT)
		draw_rect(Rect2(0, top, 6, _row - 1), UiKit.TEAM_PLATE)
		_ink = UiKit.BACKGROUND
	elif index == _hover_row and entry.data != null:
		draw_rect(plate, UiKit.row_plate(0.45))
		draw_rect(Rect2(0, top, 5, _row - 1), UiKit.TEAM_SECOND)
	if index == _current and has_focus() and _key_header < 0:
		draw_rect(plate.grow(-1), UiKit.TEAM_FOCUS, false, 2.0)
	_pictured_row = -1
	var x := 0.0
	for i in mini(entry.cells.size(), _columns.size()):
		if _widths[i] > 0.0:
			if i == _key and _ink == null:
				draw_rect(Rect2(x + 3, top, _widths[i] - 6, _row), UiKit.block_plate())
			_draw_cell(entry, index, i, Rect2(x + PADDING, top, _widths[i] - PADDING * 2, _row))
		x += _widths[i]


func _draw_cell(entry: Row, index: int, column: int, area: Rect2) -> void:
	var cell: Variant = entry.cells[column]
	if numbers_first and column == 0:
		cell = index + 1
	if cell == null:
		return
	if cell is Array:
		_draw_form(cell, area, _is_left(column))
		return
	var color := UiKit.TEXT if not entry.dimmed else UiKit.MUTED
	if cell is Dictionary:
		color = cell.get("color", color)
		if cell.has("rating"):
			_draw_chip(int(cell["rating"]), area, _is_left(column))
			return
	elif _columns[column].get("kind", "") == "rating" and not cell is String:
		_draw_chip(int(cell), area, _is_left(column))
		return
	elif _columns[column].get("kind", "") == "score" and not cell is String:
		color = score_color(int(cell))
	if cell is Dictionary and cell.has("bar"):
		var wide := minf(area.size.x, 60.0)
		var place := Rect2(area.position.x if _is_left(column) else area.end.x - wide, area.position.y + _row / 2 - 4, wide, 8)
		Meter.draw_bar(self, place, cell["bar"], color)
		return
	# A narrow column keeps its room for the name.
	var named := _pictured(cell)
	var who := named if _widths[column] >= 150.0 and _pictured_row != index else null
	if who:
		_pictured_row = index
	if who:
		# His picture on a plate in his team's color, cut to the head.
		var frame := Rect2(area.position.x - 2, area.position.y + 1, roundf((_row - 3) * 1.25), _row - 3)
		var team := _team_of(who)
		draw_rect(frame, Palette.deep_color(team.primary, team.secondary) if team else UiKit.RAISED)
		var picture := _portrait(who, team)
		if picture:
			draw_texture_rect_region(picture, frame, FACE)
		area = area.grow_individual(-frame.size.x - 6, 0, 0, 0)
	var icon := _icon_of(cell)
	if icon:
		var place := Rect2(area.position + Vector2(0, (_row - ICON) / 2), Vector2(ICON, ICON))
		var tint := Color.WHITE if _link_of(cell) is Team or cell is Team or cell.get("in_color", false) else (UiKit.ACCENT if index == _hover_row and column == _hover_column else UiKit.MUTED)
		draw_texture_rect(icon, place, false, tint)
		area = area.grow_individual(-ICON - 6, 0, 0, 0)
	# A captain or an alternate has his patch after the name.
	var club_of_his := _team_of(named) if named else null
	var letter := Captains.letter(named, club_of_his)
	var room := area.size.x
	if letter != "":
		area.size.x -= ICON + 6
	var text := _text_of(cell, column)
	# Names of players and teams are in the heavy narrow type, everything else in the narrow figures.
	var strong := named != null or cell is Team or _link_of(cell) is Team or column == _sort_column
	var font := UiKit.head_font if strong else UiKit.number_font
	var letters := _letters + (3 if named != null else 2)
	# On the light bar plain writing is dark and colors are deepened.
	if _ink != null:
		color = _ink if color == UiKit.TEXT else UiKit.on_chosen(color)
	var is_name: bool = named != null or cell is Team or _link_of(cell) is Team
	var plain: bool = _link_of(cell) == null and not (cell is Dictionary and (cell.has("press") or cell.has("note")))
	if is_name:
		letters = NAME
		text = text.to_upper()
	elif not _is_left(column) and plain and (_has_digit(text) or text.length() <= 3):
		_draw_figure(text, column, area, color)
		return
	else:
		letters = NAME - 3
		color = UiKit.MUTED.lerp(UiKit.TEXT, 0.35) if color == UiKit.TEXT else color
	if _width(text, letters, font) > area.size.x:
		text = _short_name(cell, text).to_upper() if is_name else _short_name(cell, text)
		# A team that still has no room is written as its three letters, or left to its crest.
		var club: Variant = cell if cell is Team else _link_of(cell)
		if club is Team and _width(text, letters, font) > area.size.x:
			text = club.id
			if _width(text, letters, font) > area.size.x:
				text = ""
		# A player's name gets smaller letters before it is cut.
		while is_name and not club is Team and letters > NAME - 5 and _width(text, letters, font) > area.size.x:
			letters -= 1
	var linked := index == _hover_row and column == _hover_column and _hover_link
	var written := _write(text, area, UiKit.ACCENT if linked else color, _is_left(column), letters, font)
	if linked and text != "":
		draw_rect(Rect2(written.position.x, area.position.y + _row / 2 + 7, written.size.x, 1), UiKit.ACCENT)
	if letter != "":
		var after := minf(written.end.x + 7, area.position.x + room - ICON)
		draw_texture_rect(Icons.patch(letter, club_of_his, int(ICON)), Rect2(roundf(after), area.position.y + roundf((_row - ICON) / 2), ICON, ICON), false)
		written.size.x = after + ICON - written.position.x
		area.size.x = room
	if cell is Dictionary and cell.has("note"):
		var left := written.end.x + 8
		var note := str(cell["note"])
		# Without room for all of it, the first word goes: "out 29 d" becomes "29 d".
		if left + _width(note, UiKit.SMALL, UiKit.number_font) > area.end.x and note.contains(" "):
			note = note.substr(note.find(" ") + 1)
		if area.end.x - left >= _width(note, UiKit.SMALL, UiKit.number_font):
			_write(note, Rect2(left, area.position.y, area.end.x - left, _row), cell.get("note_color", UiKit.WARNING), true, UiKit.SMALL, UiKit.number_font)


## A figure: big, heavy and leaning, in the middle of its column.
func _draw_figure(text: String, column: int, area: Rect2, color: Color) -> void:
	var font := UiKit.figure_font
	var letters := UiKit.figure_fit(FIGURE)
	if column == _key and _ink == null:
		color = Palette.ink_on(UiKit.block_plate())
	elif color == UiKit.TEXT and not UiKit.is_light:
		color = Color.WHITE
	# A figure too wide for its column gets smaller before it is cut.
	while letters > 12 and _width(text, letters, font) > area.size.x + 6:
		letters -= 1
	var wide := _width(text, letters, font)
	UiKit.draw_figure(self, Vector2(area.position.x + (area.size.x - wide) / 2, _baseline(area.position.y, letters, font)), text, letters, color, column == _key)


## Most ratings are plain, so that what a player is good and bad at stands out.
static func score_color(value: int) -> Color:
	return UiKit.GOOD if value >= STRONG else (UiKit.BAD if value < WEAK else UiKit.TEXT)


static func _has_digit(text: String) -> bool:
	for i in text.length():
		if text[i] >= "0" and text[i] <= "9":
			return true
	return false


func _draw_chip(value: int, area: Rect2, left: bool) -> void:
	var color := UiKit.rating_color(value)
	if not _chips.has(color):
		_chips[color] = UiKit.slab(UiKit.behind_value(color, 0.26))
	var box := Vector2(minf(CHIP * 2.3, area.size.x + 8), minf(_row - 10, CHIP + 10.0))
	var place := Rect2(area.position.x if left else area.position.x + (area.size.x - box.x) / 2, area.position.y + (_row - box.y) / 2, box.x, box.y)
	draw_style_box(_chips[color], place)
	var text := str(value)
	var letters := UiKit.figure_fit(CHIP)
	while letters > 12 and _width(text, letters, UiKit.figure_font) > box.x - 6:
		letters -= 1
	var wide := _width(text, letters, UiKit.figure_font)
	UiKit.draw_figure(self, Vector2(place.position.x + (box.x - wide) / 2, _baseline(area.position.y, letters, UiKit.figure_font)), text, letters, color, true)


func _draw_form(results: Array, area: Rect2, left: bool) -> void:
	var count := mini(results.size(), int((area.size.x + 2) / (FORM_MARK + 2)))
	var x := area.position.x if left else area.end.x - count * (FORM_MARK + 2) + 2
	for result: Variant in results.slice(results.size() - count):
		draw_mark(self, Vector2(x, area.position.y + (_row - FORM_MARK) / 2), str(result))
		x += FORM_MARK + 2


## One result as a small colored square with its letter.
static func draw_mark(on: CanvasItem, at: Vector2, result: String) -> void:
	var color := result_color(result)
	on.draw_rect(Rect2(at, Vector2(FORM_MARK, FORM_MARK)), UiKit.behind_value(color, 0.28))
	var wide := UiKit.bold_font.get_string_size(result, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	on.draw_string(UiKit.bold_font, at + Vector2((FORM_MARK - wide) / 2, 11), result, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, color)


static func result_color(result: String) -> Color:
	return {"W": UiKit.GOOD, "L": UiKit.BAD, "O": UiKit.WARNING}.get(result, UiKit.MUTED)


func _baseline(top: float, font_size: int, font: Font) -> float:
	return top + (_row + font.get_ascent(font_size) - font.get_descent(font_size)) / 2


static func _width(text: String, font_size: int, font: Font) -> float:
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


## Writes text in an area, ending in dots when it is too long. Returns where it ended up.
func _write(text: String, area: Rect2, color: Color, left: bool, font_size: int, font: Font) -> Rect2:
	# In a theme with wider letters they get a little smaller before the end of the text is left out.
	var least := font_size if UiKit.look.id == MenuLook.DEFAULT else maxi(font_size - 3, 11)
	while font_size > least and _width(text, font_size, font) > area.size.x + 0.5:
		font_size -= 1
	var shown := _shorten(text, area.size.x, font_size, font)
	var wide := _width(shown, font_size, font)
	var x := area.position.x if left else area.end.x - wide
	draw_string(font, Vector2(x, _baseline(area.position.y, font_size, font) - (_row - area.size.y) / 2), shown, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
	return Rect2(x, area.position.y, wide, area.size.y)


func _shorten(text: String, room: float, font_size: int, font: Font) -> String:
	if text == "" or _width(text, font_size, font) <= room + 0.5:
		return text
	var key := "%s|%d|%d" % [text, int(room), font_size]
	if not _shortened.has(key):
		var low := 0
		var high := text.length()
		while low < high:
			var middle := (low + high + 1) / 2
			if _width(text.left(middle).strip_edges() + "…", font_size, font) <= room:
				low = middle
			else:
				high = middle - 1
		_shortened[key] = text.left(low).strip_edges() + "…" if low > 0 else ""
	return _shortened[key]


func _text_of(cell: Variant, column: int) -> String:
	if cell is Dictionary:
		return str(cell.get("text", ""))
	if cell is Player:
		return cell.full_name()
	if cell is Team:
		return cell.id if _columns[column].get("short", false) else cell.full_name()
	if cell is String:
		return cell
	match str(_columns[column].get("kind", "")):
		"money":
			return UiKit.money(int(cell))
		"signed":
			return "%+d" % int(cell) if int(cell) != 0 else "0"
		"share":
			return ("%.3f" % float(cell)).trim_prefix("0")
	return str(cell)


## A shorter way to write a long player or team name, so that the part that matters stays.
static func _short_name(cell: Variant, text: String) -> String:
	var who: Variant = cell.get("player", _link_of(cell)) if cell is Dictionary else cell
	if who is Player and text.to_upper() == who.full_name().to_upper():
		return "%s. %s" % [who.first_name.left(1), who.last_name]
	return who.name if who is Team else text


## The player whose picture goes in front of this cell, or null.
func _pictured(cell: Variant) -> Player:
	if not portraits or _row < 30.0:
		return null
	var who: Variant = cell if cell is Player else (cell.get("player", cell.get("link")) if cell is Dictionary else null)
	return who if who is Player else null


func _team_of(player: Player) -> Team:
	if not _teams.has(player.id):
		_teams[player.id] = team_finder.call(player) if team_finder.is_valid() else null
	return _teams[player.id]


## His picture if Portraits has it. If not, it is asked for, but only for rows on screen, a few at a time and while
## the list is still, and the table is drawn again when it comes.
func _portrait(player: Player, team: Team) -> Texture2D:
	var picture := Portraits.kept(player, team, Portraits.Kind.BUST)
	if picture:
		return picture
	var now := Time.get_ticks_msec()
	# An ask that was lost, such as when the studio was put away for a match, is made again.
	for id: int in _asked.keys():
		if now - int(_asked[id]) > 5000:
			_asked.erase(id)
	if _asked.has(player.id):
		return null
	if now - _moved_at < REST or _asked.size() >= AT_ONCE:
		_ask_again_soon()
		return null
	_asked[player.id] = now
	return Portraits.ask(player, team, Portraits.Kind.BUST, _on_portrait.bind(player.id))


func _on_portrait(_picture: Texture2D, id: int) -> void:
	_asked.erase(id)
	if is_visible_in_tree():
		queue_redraw()


func _ask_again_soon() -> void:
	if _asks_again or not is_inside_tree():
		return
	_asks_again = true
	get_tree().create_timer(0.3).timeout.connect(_ask_again)


func _ask_again() -> void:
	_asks_again = false
	if is_visible_in_tree():
		queue_redraw()


static func _icon_of(cell: Variant) -> Texture2D:
	if cell is Team:
		return UiKit.team_picture(cell, int(ICON))
	return cell.get("icon") if cell is Dictionary else null


static func _link_of(cell: Variant) -> Variant:
	if cell is Player or cell is Team:
		return cell
	return cell.get("link") if cell is Dictionary else null


func _column_at(x: float) -> int:
	var edge := 0.0
	for i in _widths.size():
		edge += _widths[i]
		if x < edge:
			return i
	return -1


func _row_at(y: float) -> int:
	if y < HEADER or y > size.y:
		return -1
	for i in mini(_view.size(), _tops.size() - 1):
		if y - HEADER + _bar.value < _tops[i + 1]:
			return i
	return -1


func _cell_at(index: int, column: int) -> Variant:
	if index < 0 or column < 0 or column >= _view[index].cells.size() or _view[index].is_heading:
		return null
	return _view[index].cells[column]


func _hover_at(at: Vector2) -> void:
	var before := [_hover_row, _hover_column, _hover_header]
	_hover_column = _column_at(at.x) if at.x >= 0 else -1
	_hover_header = _hover_column if at.y >= 0 and at.y < HEADER else -1
	_hover_row = _row_at(at.y) if at.x >= 0 else -1
	var under: Variant = _cell_at(_hover_row, _hover_column)
	_hover_link = _link_of(under) != null or under is Dictionary and under.has("press")
	var clickable: bool = _hover_link or (_hover_row >= 0 and _view[_hover_row].data != null) or (_hover_header >= 0 and not _columns[_hover_header].get("fixed", false))
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if clickable else Control.CURSOR_ARROW
	if before != [_hover_row, _hover_column, _hover_header]:
		queue_redraw()
	if before[0] != _hover_row:
		pointed_at.emit(_view[_hover_row].data if _hover_row >= 0 else null)


func _get_tooltip(at: Vector2) -> String:
	if _pager.has_point(at):
		return "Press to show the other columns. Q and E do the same."
	var column := _column_at(at.x)
	if column < 0:
		return ""
	if at.y < HEADER:
		return str(_columns[column].get("tip", ""))
	var cell: Variant = _cell_at(_row_at(at.y), column)
	if cell is Dictionary and cell.has("tip"):
		return cell["tip"]
	if cell == null or cell is Array:
		return ""
	# Whatever had to be cut short can be read here.
	var text := _text_of(cell, column)
	var room := _widths[column] - PADDING * 2 - (ICON + 6 if _icon_of(cell) else 0.0)
	return text if _width(text, _letters + 3, UiKit.head_font) > room else ""


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and _pager.has_point(event.position):
		_turn(1)
		accept_event()
		return
	# Q and E, or the shoulder buttons, show the other groups of columns.
	var step := 0
	if event is InputEventKey and event.pressed and not event.echo:
		step = -1 if event.keycode == KEY_Q else (1 if event.keycode == KEY_E else 0)
	elif event is InputEventJoypadButton and event.pressed:
		step = -1 if event.button_index == JOY_BUTTON_LEFT_SHOULDER else (1 if event.button_index == JOY_BUTTON_RIGHT_SHOULDER else 0)
	if step != 0 and _paged:
		_turn(step)
		accept_event()
		return
	if event is InputEventMouseMotion:
		_hover_at(event.position)
	elif event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				if _bar.visible:
					_bar.value += _row * 3 * (event.factor if event.factor > 0 else 1.0) * (-1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
					_hover_at(event.position)
					accept_event()
			MOUSE_BUTTON_LEFT:
				_hover_at(event.position)
				_click()
				accept_event()
	elif event.is_pressed():
		_on_key(event)


func _click() -> void:
	_key_header = -1
	if _hover_header >= 0:
		_sort_on(_hover_header)
		return
	if _hover_row < 0:
		return
	_current = _hover_row
	queue_redraw()
	var under: Variant = _cell_at(_hover_row, _hover_column)
	var link: Variant = _link_of(under)
	if under is Dictionary and under.has("press"):
		(under["press"] as Callable).call_deferred()
	elif link != null:
		_open(link)
	elif _view[_hover_row].data != null:
		row_chosen.emit.call_deferred(_view[_hover_row].data)


## The signals are sent after the click is dealt with, because they often change this table.
func _open(link: Variant) -> void:
	if link is Player:
		player_opened.emit.call_deferred(link)
	else:
		team_opened.emit.call_deferred(link)


func _sort_on(column: int) -> void:
	if _columns[column].get("fixed", false):
		return
	if column == _sort_column:
		_sort_down = not _sort_down
	else:
		_sort_column = column
		_sort_down = not _is_left(column)
	_sort()
	_current = -1
	queue_redraw()


## Arrows move between rows, Enter chooses. Going up from the first row reaches the headings, where
## left and right pick one and Enter sorts by it.
func _on_key(event: InputEvent) -> void:
	var jump := maxi(int(_bar.page / _row) - 1, 1)
	if _key_header >= 0:
		if event.is_action("ui_left"):
			_key_header = _next_header(-1)
		elif event.is_action("ui_right"):
			_key_header = _next_header(1)
		elif event.is_action("ui_accept") and not event.is_echo():
			_sort_on(_key_header)
		elif event.is_action("ui_down"):
			_key_header = -1
			_move_to(0, 1)
		else:
			return
	elif event.is_action("ui_down"):
		_move_to(_current + 1, 1)
	elif event.is_action("ui_up"):
		if _current <= 0 or not _can_choose_before(_current):
			_key_header = maxi(_sort_column, 0)
			_bar.value = 0
		else:
			_move_to(_current - 1, -1)
	elif event.is_action("ui_page_down"):
		_move_to(mini(_current + jump, _view.size() - 1), -1)
	elif event.is_action("ui_page_up"):
		_move_to(maxi(_current - jump, 0), 1)
	elif event.is_action("ui_home"):
		_move_to(0, 1)
	elif event.is_action("ui_end"):
		_move_to(_view.size() - 1, -1)
	elif event.is_action("ui_accept") and _current >= 0 and not event.is_echo() and not _is_space(event):
		_choose_current()
	else:
		return
	accept_event()
	queue_redraw()


## The space bar belongs to the Continue button.
static func _is_space(event: InputEvent) -> bool:
	return event is InputEventKey and event.keycode == KEY_SPACE


func _choose_current() -> void:
	var entry := _view[_current]
	if entry.data != null:
		row_chosen.emit.call_deferred(entry.data)
		return
	for cell: Variant in entry.cells:
		if _link_of(cell) != null:
			_open(_link_of(cell))
			return


func _next_header(step: int) -> int:
	var next := _key_header + step
	while next >= 0 and next < _columns.size() and _widths[next] <= 0.0:
		next += step
	return next if next >= 0 and next < _columns.size() else _key_header


func _can_choose_before(index: int) -> bool:
	for i in index:
		if not _view[i].is_heading:
			return true
	return false


## Goes to a row, or past it in the given direction if it is a heading.
func _move_to(index: int, step: int) -> void:
	while index >= 0 and index < _view.size() and _view[index].is_heading:
		index += step
	if index >= 0 and index < _view.size():
		_current = index
		_show_row(index)
		pointed_at.emit(_view[index].data)