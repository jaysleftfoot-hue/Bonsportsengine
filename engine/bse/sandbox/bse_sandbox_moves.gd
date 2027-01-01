class_name BseSandboxMoves
extends Control
## Quick moves of sandbox mode: two teams side by side. Mark one or more on either side and send them over, or swap both sides at once.
## A double click sends one right away. Part of BseSandboxBoard, which brings the looks.

const MIDDLE := 170.0

var board: BseSandboxBoard

var _lists: Array[ItemList] = [null, null]
var _news: Label


## The teams on both sides are kept in the board's `at`, so that they are still there when the user comes back.
func open() -> void:
	var all: Array = board.teams.call("move")
	var sides: Array = board.at.get("sides", ["", ""])
	for side in 2:
		if not all.any(func(one: Array) -> bool: return one[0] == sides[side]):
			sides[side] = all[mini(side, all.size() - 1)][0]
	board.at["sides"] = sides
	var finds: Array = board.at.get_or_add("finds", ["", ""])
	var wide := (size.x - MIDDLE) / 2
	for side in 2:
		var x := side * (wide + MIDDLE)
		var box := OptionButton.new()
		add_child(box)
		box.position = Vector2(x, 0)
		box.size = Vector2(wide, 34)
		box.fit_to_longest_item = false
		box.clip_text = true
		box.accessibility_name = "Left team" if side == 0 else "Right team"
		for i in all.size():
			box.add_item(all[i][1], i)
			if all[i][0] == sides[side]:
				box.select(i)
		box.item_selected.connect(func(which: int) -> void:
			sides[side] = all[which][0]
			board.build())
		var find := LineEdit.new()
		add_child(find)
		find.position = Vector2(x, 42)
		find.size = Vector2(wide, 34)
		find.placeholder_text = "Search by name or position"
		find.text = finds[side]
		find.text_changed.connect(func(words: String) -> void:
			finds[side] = words
			_fill(side))
		var list := ItemList.new()
		add_child(list)
		list.position = Vector2(x, 84)
		list.size = Vector2(wide, size.y - 84 - 30)
		list.select_mode = ItemList.SELECT_TOGGLE
		list.accessibility_name = "Players on the left" if side == 0 else "Players on the right"
		list.item_activated.connect(func(which: int) -> void: _send([[list.get_item_metadata(which)], []] if side == 0 else [[], [list.get_item_metadata(which)]]))
		_lists[side] = list
		_fill(side)
		_words(Rect2(x, size.y - 26, wide, 24), board.about.call(sides[side]), board.quiet, HORIZONTAL_ALIGNMENT_LEFT)
	var x := wide + 15
	var room := MIDDLE - 30
	var y := 130.0
	for one: Array in [["Send right  >", func() -> void: _send([_marked(0), []])], ["<  Send left", func() -> void: _send([[], _marked(1)])], ["Swap", func() -> void: _send([_marked(0), _marked(1)])]]:
		board.press.call(self, Rect2(x, y, room, 38), one[0], one[1], true)
		y += 48
	y += 20
	board.press.call(self, Rect2(x, y, room, 34), "Undo", func() -> void:
		var said: String = board.undo.call()
		board.build()
		board.changed.emit(said), false)
	_words(Rect2(x - 8, y + 46, room + 16, 90), "Click to mark players, double click to send one.", board.quiet, HORIZONTAL_ALIGNMENT_CENTER)


func _words(place: Rect2, words: String, color: Color, side: int) -> void:
	var label := Label.new()
	add_child(label)
	label.position = place.position
	label.text = words
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size = place.size
	label.horizontal_alignment = side as HorizontalAlignment
	label.add_theme_font_override("font", board.font)
	label.add_theme_font_size_override("font_size", board.small)
	label.add_theme_color_override("font_color", color)


func _fill(side: int) -> void:
	var list := _lists[side]
	var words: String = (board.at["finds"][side] as String).to_lower()
	list.clear()
	for row: Array in board.things.call("players", board.at["sides"][side]):
		if words != "" and not words in (row[1] as String).to_lower():
			continue
		list.set_item_metadata(list.add_item("%s   %s" % [row[2], row[1]]), row[0])


func _marked(side: int) -> Array:
	return Array(_lists[side].get_selected_items()).map(func(which: int) -> Variant: return _lists[side].get_item_metadata(which))


func _send(who: Array) -> void:
	var sides: Array = board.at["sides"]
	if who[0].is_empty() and who[1].is_empty():
		board.changed.emit("Mark somebody first.")
		return
	if sides[0] == sides[1]:
		board.changed.emit("Pick two different teams.")
		return
	var said: String = board.moves.call(who[0], sides[0], who[1], sides[1])
	board.build()
	board.changed.emit(said)
