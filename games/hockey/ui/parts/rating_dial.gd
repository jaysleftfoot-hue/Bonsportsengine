class_name RatingDial
extends Control
## A rating as a big number inside a gauge.

const FROM := 0.75 * PI
const TURN := 1.5 * PI

var value := 0
var text := ""
var title := ""
var _shown := 0.0


## `text` is what is written, which can be a range such as "77-83".
static func make(parent: Node, new_text: String, new_value: int, new_title: String, across := 84.0) -> RatingDial:
	var dial := RatingDial.new()
	dial.value = new_value
	dial.text = new_text
	dial.title = new_title
	dial.custom_minimum_size = Vector2(across, across)
	dial.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dial.tooltip_text = "%s: %s" % [new_title, new_text]
	parent.add_child(dial)
	dial._shown = new_value
	if UiKit.is_opening and UiKit.motion:
		dial._shown = 0.0
		dial.create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC).tween_method(func(now: float) -> void:
			dial._shown = now
			dial.queue_redraw(), 0.0, float(new_value), UiKit.QUICK * 2.5)
	return dial


## How good he is now: his overall, or a grade for a prospect.
static func overall(parent: Node, player: Player, across := 84.0) -> RatingDial:
	if not ProspectGrade.hides(player):
		return make(parent, str(player.overall()), player.overall(), "Overall", across)
	var dial := make(parent, ProspectGrade.of(player), ProspectGrade.level(player), "Now", across)
	dial.tooltip_text = ProspectGrade.TIP
	return dial


func _draw() -> void:
	var middle := size / 2
	var radius := minf(size.x, size.y) / 2 - 4
	var color := UiKit.rating_color(value)
	# Nobody rated under 40 plays here, so the gauge starts there and small differences show.
	var share := clampf((_shown - 40.0) / 59.0, 0.02, 1.0)
	var themed := UiKit.look.dial(self, middle, radius, share, color)
	if not themed:
		draw_circle(middle, radius + 3, Color(UiKit.BACKGROUND, 0.72), true, -1, true)
		draw_arc(middle, radius, FROM, FROM + TURN, 48, UiKit.RAISED, 5.0, true)
		draw_arc(middle, radius, FROM, FROM + TURN * share, 48, color, 5.0, true)
	# As big as fits inside the ring: "92", "100" and "69-79" all do.
	var font := UiKit.figure_font
	var letters := UiKit.figure_fit(radius * 0.9)
	while letters > 9 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x > radius * 1.5:
		letters -= 1
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x
	UiKit.draw_figure(self, middle + Vector2(-wide / 2, (font.get_ascent(letters) - font.get_descent(letters)) / 2 - letters * 0.04), text, letters, color, true)
	var small := UiKit.TINY - 1
	var words := title.to_upper()
	wide = UiKit.label_font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x
	if themed:
		# On its own label, because the face of the gauge and the picture behind it can be light and dark.
		draw_rect(Rect2(middle.x - wide / 2 - 4, size.y - 5 - small, wide + 8, small + 5), UiKit.PANEL)
	draw_string(UiKit.label_font, Vector2(middle.x - wide / 2, size.y - 5), words, HORIZONTAL_ALIGNMENT_LEFT, -1, small, UiKit.TEXT)
