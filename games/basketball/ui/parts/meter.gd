class_name Meter
extends Control
## A thick bar with round ends on a quiet track: how full something is, and a mark for a limit or for what is usual.

static var _box: StyleBoxFlat

var value := 0.0
var most := 100.0
## A thin line at this value, or less than 0 for none.
var mark := -1.0
var color := Color.WHITE
## The room the bar has in its row. The bar is 2 thicker, and the mark stands out 3 above and below it.
var thickness := 9.0


static func make(parent: Node, new_value: float, new_most: float, new_color: Color, tall := 9.0) -> Meter:
	var meter := Meter.new()
	meter.value = new_value
	meter.most = maxf(new_most, 0.001)
	meter.color = new_color
	meter.thickness = tall
	meter.custom_minimum_size = Vector2(40, tall)
	meter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meter.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(meter)
	if UiKit.is_opening and UiKit.motion:
		meter.value = 0.0
		meter.create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC).tween_method(meter._show_value, 0.0, new_value, UiKit.QUICK * 2.0)
	return meter


## The same bar for things that draw themselves, such as tables. `share` is from 0 to 1.
static func draw_bar(on: CanvasItem, area: Rect2, share: float, tint: Color) -> void:
	_fill(on, area, UiKit.RAISED)
	share = clampf(share, 0.0, 1.0)
	if share > 0.0:
		# Never shorter than it is tall, so that a little still shows.
		_fill(on, Rect2(area.position, Vector2(maxf(area.size.x * share, minf(area.size.y, area.size.x)), area.size.y)), tint)


static func _fill(on: CanvasItem, area: Rect2, tint: Color) -> void:
	if _box == null:
		_box = StyleBoxFlat.new()
		_box.set_corner_radius_all(8)
		_box.corner_detail = 5
	# One box for every bar: it is drawn at once, so its color can change from bar to bar.
	_box.bg_color = tint
	on.draw_style_box(_box, area)
	# A shine along the top half.
	if tint != UiKit.RAISED and area.size.x > 8.0 and area.size.y > 5.0:
		_box.bg_color = Color(1, 1, 1, 0.28)
		on.draw_style_box(_box, Rect2(area.position + Vector2(3, 1), Vector2(area.size.x - 6, area.size.y * 0.42)))


## A small picture of the mark with what it means, for the heading of a panel of bars.
static func legend(parent: Node, text: String) -> Label:
	var both := UiKit.row(parent, 6)
	both.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var tick := Control.new()
	tick.custom_minimum_size = Vector2(4, 13)
	tick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tick.draw.connect(func() -> void: tick.draw_rect(Rect2(1, 0, 2, tick.size.y), UiKit.TEXT))
	both.add_child(tick)
	return UiKit.label(both, text, UiKit.TINY, UiKit.MUTED)


func _show_value(now: float) -> void:
	value = now
	queue_redraw()


func _draw() -> void:
	# 10 in small rows, 12 in big ones.
	var tall := minf(thickness + 2.0, 12.0)
	var top := roundf((size.y - tall) / 2)
	draw_bar(self, Rect2(0, top, size.x, tall), value / most, color)
	if mark >= 0.0:
		var at := roundf(clampf(size.x * mark / most, 1.0, size.x - 1.0))
		# A dark edge keeps the mark clear on the bar and on the track alike.
		draw_rect(Rect2(at - 2, top - 4, 4, tall + 8), Color(UiKit.PANEL, 0.9))
		draw_rect(Rect2(at - 1, top - 3, 2, tall + 6), UiKit.TEXT)
