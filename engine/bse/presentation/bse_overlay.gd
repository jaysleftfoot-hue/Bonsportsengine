class_name BseOverlay
extends CanvasLayer
## What the engine shows over a game: its name, what a trial measures, and the diagnostics. It follows the clock of the view
## and reads the game through the sport's reader.
##
## F3 diagnostics, full stop one step while paused, R the same game again, T another one, Esc back.

signal again(same: bool)

var game: Object
var clock: BseClock
var recorder: BseRecorder
var guard: BseGuard
var number := 0
var _heading: Label
var _table: GridContainer
var _box: PanelContainer
var _facts: Label
var _facts_box: PanelContainer
var _took := 0.0


func setup(the_game: Object, the_clock: BseClock, reader: BseReader, seed_used: int, heading: String) -> void:
	game = the_game
	clock = the_clock
	number = seed_used
	recorder = BseRecorder.new(reader)
	guard = BseGuard.new(reader)
	recorder.note(game)
	clock.stepped.connect(_on_step)
	layer = 60
	_box = _panel(Control.PRESET_TOP_LEFT, Vector2(16, 84))
	var column := VBoxContainer.new()
	_box.add_child(column)
	_heading = _label(column, heading, 18)
	_table = GridContainer.new()
	_table.add_theme_constant_override("h_separation", 18)
	column.add_child(_table)
	_facts_box = _panel(Control.PRESET_BOTTOM_LEFT, Vector2(16, -16))
	_facts = _label(_facts_box, "", 14)
	_facts_box.hide()


func show_facts(on: bool) -> void:
	_facts_box.visible = on


## The first row is the heads of the columns.
func show_table(heading: String, rows: Array) -> void:
	_heading.text = heading
	_table.visible = not rows.is_empty()
	if rows.is_empty():
		return
	_table.columns = (rows[0] as Array).size()
	var cells := rows.size() * _table.columns
	while _table.get_child_count() < cells:
		_label(_table, "", 15)
	for i in _table.get_child_count():
		var cell: Label = _table.get_child(i)
		cell.visible = i < cells
		if i < cells:
			cell.text = str(rows[i / _table.columns][i % _table.columns])
			cell.modulate = Color(0.72, 0.8, 0.9) if i < _table.columns else Color.WHITE


func _on_step(tick: int) -> void:
	recorder.note(game)
	guard.look(recorder.latest(), tick)


func _process(delta: float) -> void:
	_took = lerpf(_took, delta * 1000.0, 0.05)
	if not _facts_box.visible:
		return
	var last := recorder.latest()
	var lines: Array[String] = ["%s %s" % [Bse.NAME, Bse.VERSION],
		"step %d of %.4f s   seed %d" % [recorder.prints.size() - 1, clock.step, number],
		"fingerprint %08x" % recorder.prints[-1],
		"picture %.1f ms   %d draw calls" % [_took, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)],
		"numbers out of bounds: %s" % ("none" if guard.is_fine() else ", ".join(guard.found.keys()))]
	for i in mini(recorder.reader.head().size(), 12):
		lines.append("%s  %.2f" % [recorder.reader.head()[i], last[i]])
	for event in recorder.log.slice(-4):
		lines.append("[%d] %s %s" % [event["tick"], event["what"], event["text"]])
	_facts.text = "\n".join(lines)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_F3:
			_facts_box.visible = not _facts_box.visible
		KEY_PERIOD:
			clock.single_step()
		KEY_R:
			again.emit(true)
		KEY_T:
			again.emit(false)
		KEY_ESCAPE:
			get_tree().quit()
		_:
			return
	get_viewport().set_input_as_handled()


func _panel(corner: Control.LayoutPreset, off: Vector2) -> PanelContainer:
	var made := PanelContainer.new()
	var look := StyleBoxFlat.new()
	look.bg_color = Color(0.04, 0.06, 0.09, 0.82)
	look.set_corner_radius_all(4)
	look.set_content_margin_all(12)
	made.add_theme_stylebox_override("panel", look)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(made)
	made.set_anchors_and_offsets_preset(corner)
	if corner == Control.PRESET_BOTTOM_LEFT:
		made.grow_vertical = Control.GROW_DIRECTION_BEGIN
	made.offset_left = off.x
	made.offset_top = off.y
	made.offset_bottom = off.y
	return made


func _label(where: Node, text: String, size: int) -> Label:
	var made := Label.new()
	made.text = text
	made.add_theme_font_size_override("font_size", size)
	where.add_child(made)
	return made
