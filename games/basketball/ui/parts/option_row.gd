class_name OptionRow
extends Control
## One line of a list of settings, as in a console game: the name on the left, and on the right a value between
## two arrows, a switch, or something to open. The line under the pointer or the keyboard is lit in the team's
## colors, and what it does is told in one place, the explainer, instead of beside every line.
##
## A screen makes a list with `list`, lines with `choice`, `toggle` and `action`, and one `explainer`.

enum Kind { CHOICE, TOGGLE, ACTION, SLIDE }

const TALL := 40.0
## The room for the value and its arrows.
const ZONE := 240.0
const ARROW := 30.0
const GROUP := "option_explainer"

var title := ""
var kind := Kind.CHOICE
var items: Array = []
var chosen := 0
## A text, or a Callable that gives the text for what is chosen now.
var explanation: Variant = ""

var _on_changed := Callable()
var _over := false
## For a slider: what one step is worth, and whether the mouse holds it.
var _held := false


## A panel with a heading for the lines.
static func list(parent: Node, heading: String) -> VBoxContainer:
	return UiKit.column(UiKit.panel(parent, heading), 2)


## One of several values. `on_chosen` takes the index.
static func choice(parent: Node, new_title: String, new_items: Array, now: int, on_chosen: Callable, new_explanation: Variant = "") -> OptionRow:
	var row := OptionRow.new()
	row.title = new_title
	row.items = new_items
	row.chosen = clampi(now, 0, maxi(new_items.size() - 1, 0))
	row.explanation = new_explanation
	row._on_changed = on_chosen
	parent.add_child(row)
	return row


## On or off. `on_changed` takes true or false.
static func toggle(parent: Node, new_title: String, is_on: bool, on_changed: Callable, new_explanation: Variant = "") -> OptionRow:
	var row := choice(parent, new_title, ["Off", "On"], int(is_on), func(index: int) -> void: on_changed.call(index == 1), new_explanation)
	row.kind = Kind.TOGGLE
	return row


## Something that opens or happens. `value` is the small text on the right.
static func action(parent: Node, new_title: String, on_pressed: Callable, new_explanation: Variant = "", value := "") -> OptionRow:
	var row := choice(parent, new_title, [value], 0, func(_index: int) -> void: on_pressed.call(), new_explanation)
	row.kind = Kind.ACTION
	return row


## A slider with a value for every step. `on_moved` takes the index of the step; the items are the words for each.
static func slide(parent: Node, new_title: String, new_items: Array, now: int, on_moved: Callable, new_explanation: Variant = "") -> OptionRow:
	var row := choice(parent, new_title, new_items, now, on_moved, new_explanation)
	row.kind = Kind.SLIDE
	return row


## The place where the lit line is explained. One for a screen is enough.
static func explainer(parent: Node, hint := "Point at a setting to read what it does.") -> VBoxContainer:
	var box := UiKit.panel(parent)
	(box.get_parent() as Control).custom_minimum_size.y = 96
	var heading := UiKit.short_label(box, "", UiKit.TITLE, UiKit.TEXT)
	heading.add_theme_font_override("font", UiKit.head_font)
	box.set_meta("title", heading)
	box.set_meta("words", UiKit.paragraph(box, hint, UiKit.BODY, UiKit.MUTED))
	box.add_to_group(GROUP)
	return box


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	custom_minimum_size = Vector2(ZONE + 150, TALL)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(_light.bind(true))
	mouse_exited.connect(_light.bind(false))
	focus_entered.connect(_explain)
	focus_exited.connect(queue_redraw)


func _light(on: bool) -> void:
	_over = on
	if on:
		_explain()
	queue_redraw()


func _explain() -> void:
	queue_redraw()
	if not is_inside_tree():
		return
	var words: String = (explanation as Callable).call() if explanation is Callable else str(explanation)
	for board in get_tree().get_nodes_in_group(GROUP):
		(board.get_meta("title") as Label).text = title.to_upper()
		(board.get_meta("words") as Label).text = words


func _slide_to(x: float) -> void:
	var track := _track()
	var at := roundi(clampf((x - track.position.x) / track.size.x, 0.0, 1.0) * (items.size() - 1))
	if at != chosen:
		chosen = at
		_on_changed.call(chosen)
		_explain()


func _track() -> Rect2:
	return Rect2(size.x - ZONE, size.y - 11, ZONE - 16, 5)


## Moves the value one on or back, round the ends, and tells the screen.
func step(by: int) -> void:
	if kind != Kind.ACTION:
		chosen = posmod(chosen + by, items.size())
	_on_changed.call(chosen)
	_explain()


func _gui_input(event: InputEvent) -> void:
	if kind == Kind.SLIDE:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			_held = event.pressed and event.position.x >= size.x - ZONE - 8
			if _held:
				_slide_to(event.position.x)
			accept_event()
		elif event is InputEventMouseMotion and _held:
			_slide_to(event.position.x)
			accept_event()
		elif event.is_action_pressed("ui_left", true) or event.is_action_pressed("ui_right", true):
			var to := clampi(chosen + (-1 if event.is_action_pressed("ui_left", true) else 1), 0, items.size() - 1)
			if to != chosen:
				step(to - chosen)
			accept_event()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var zone := size.x - ZONE - 8
		step(-1 if kind == Kind.CHOICE and event.position.x >= zone and event.position.x < zone + ZONE / 2 else 1)
		accept_event()
	elif event.is_action_pressed("ui_accept"):
		step(1)
		accept_event()
	elif kind != Kind.ACTION and (event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right")):
		var by := -1 if event.is_action_pressed("ui_left") else 1
		# A switch doesn't go round: left is off, right is on.
		if kind == Kind.CHOICE or chosen != (0 if by < 0 else 1):
			step(by)
		accept_event()


func _draw() -> void:
	var lit := _over or has_focus()
	var plate := Rect2(Vector2.ZERO, size)
	draw_rect(plate, UiKit.row_plate(0.62) if lit else Color(UiKit.STRIPE.lightened(0.04), 0.95))
	if lit:
		draw_rect(Rect2(0, 0, 5, size.y), UiKit.TEAM_SECOND)
	if has_focus():
		draw_rect(plate.grow(-1), UiKit.TEAM_FOCUS, false, 2.0)
	_write(title, Rect2(16, 0, size.x - ZONE - 32, size.y), UiKit.head_font, UiKit.TITLE, UiKit.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	var zone := Rect2(size.x - ZONE - 8, 0, ZONE, size.y)
	match kind:
		Kind.CHOICE:
			_draw_choice(zone, lit)
		Kind.TOGGLE:
			_draw_switch(zone)
		Kind.SLIDE:
			_write(str(items[chosen]), Rect2(zone.position.x, -8, ZONE, size.y), UiKit.head_font, UiKit.TITLE, UiKit.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
			var track := _track()
			var x := track.position.x + track.size.x * chosen / maxf(items.size() - 1, 1.0)
			draw_rect(track, Color(UiKit.BACKGROUND, 0.7))
			draw_rect(Rect2(track.position, Vector2(x - track.position.x, track.size.y)), UiKit.TEAM_SECOND)
			draw_rect(Rect2(x - 5, track.position.y - 4, 10, 13), UiKit.TEXT)
		Kind.ACTION:
			_write(str(items[0]), Rect2(zone.position.x, 0, ZONE - ARROW, size.y), UiKit.plain_font, UiKit.SMALL, UiKit.MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
			_arrow("forward", zone.end.x - ARROW, UiKit.TEXT if lit else UiKit.MUTED)


func _draw_choice(zone: Rect2, lit: bool) -> void:
	for side in 2:
		var left := zone.position.x if side == 0 else zone.end.x - ARROW
		draw_rect(Rect2(left, 6, ARROW, size.y - 12), Color(UiKit.BACKGROUND, 0.55))
		_arrow("back" if side == 0 else "forward", left, UiKit.TEXT if lit else UiKit.MUTED)
	var middle := Rect2(zone.position.x + ARROW, -3, ZONE - ARROW * 2, size.y)
	_write(str(items[chosen]), middle, UiKit.head_font, UiKit.TITLE, UiKit.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	# A mark for every value, so that it shows how many there are.
	var wide := items.size() * 13.0 - 3.0
	for i in items.size():
		draw_rect(Rect2(middle.get_center().x - wide / 2 + i * 13.0, size.y - 8, 10, 3), UiKit.TEAM_SECOND if i == chosen else Color(UiKit.TEXT, 0.22))


func _draw_switch(zone: Rect2) -> void:
	var is_on := chosen == 1
	var track := Rect2(zone.end.x - 104, 8, 104, size.y - 16)
	draw_rect(track, Color(UiKit.BACKGROUND, 0.7))
	var knob := Rect2(track.position.x + (52 if is_on else 0), track.position.y, 52, track.size.y)
	var color := UiKit.GOOD if is_on else UiKit.RAISED.lightened(0.18)
	draw_rect(knob, color)
	_write("ON" if is_on else "OFF", knob, UiKit.head_font, UiKit.BODY, Palette.ink_on(color), HORIZONTAL_ALIGNMENT_CENTER)


func _arrow(icon: String, left: float, color: Color) -> void:
	draw_texture(Icons.of(icon, 18), Vector2(left + (ARROW - 18) / 2, (size.y - 18) / 2), color)


func _write(text: String, area: Rect2, font: Font, letters: int, color: Color, align: HorizontalAlignment) -> void:
	var baseline := area.position.y + (area.size.y + font.get_ascent(letters) - font.get_descent(letters)) / 2
	draw_string(font, Vector2(area.position.x, baseline), text, align, area.size.x, letters, color)
