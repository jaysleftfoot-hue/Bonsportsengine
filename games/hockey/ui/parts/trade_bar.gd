class_name TradeBar
extends Control
## How another team sees an offer: a thick bar from far too little to generous, with a line where it says yes.
## It draws what Trades.answer() found, so it can't say anything else than the answer to "Propose trade".
## How exactly it does so depends on the difficulty: a paler end shows between which two marks the offer is.

## Where on the bar the other team says yes. What is right of it is more than it wants.
const YES := 0.6
const TALL := 22.0
## The words under the bar, and up to which share each goes.
const ZONES: Array[Array] = [["Far too little", 0.5], ["Too little", 0.85], ["Close", 1.0], ["Fair", 1.25], ["Good for them", 1.6], ["Generous", 2.0]]

## The offer is somewhere between these two, as shares of what the team wants.
var low := 0.0
var high := 0.0
var word := ""
var color := Color.WHITE
var _shown := Vector2.ZERO
var _box := StyleBoxFlat.new()
var _moving: Tween


static func make(parent: Node) -> TradeBar:
	var bar := TradeBar.new()
	bar.custom_minimum_size = Vector2(320, TALL + 34)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(bar)
	return bar


## `reply` is from Trades.answer(), `step` from Difficulty.trade_bar(). Without a reply there is no offer yet.
func show_reply(reply: Dictionary, step: float) -> void:
	low = 0.0
	high = 0.0
	word = "No offer yet"
	color = UiKit.MUTED
	if not reply.is_empty():
		var yes: bool = reply["accepted"]
		var share := clampf(reply["share"], 0.0, 1.999)
		low = floorf(share / step + 0.0001) * step
		high = low + step
		# The line where they say yes is never blurred.
		if yes:
			low = maxf(low, 1.0)
		else:
			high = minf(high, 1.0)
		_name(yes)
	var to := Vector2(low, high)
	if _moving:
		_moving.kill()
	if UiKit.motion and is_visible_in_tree():
		_moving = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		_moving.tween_method(_move, _shown, to, UiKit.QUICK * 2.0)
	else:
		_move(to)


func _name(yes: bool) -> void:
	if yes:
		word = "Very generous" if low >= 1.6 else ("Good for them" if low >= 1.25 else ("They say yes" if high > 1.3 else "Fair, they say yes"))
		color = UiKit.GOOD if low < 1.25 else UiKit.ACCENT
	elif high < 0.51:
		word = "Far too little"
		color = UiKit.BAD
	elif high > 0.86 and low >= 0.7:
		word = "Close"
		color = UiKit.GO
	else:
		word = "Not enough" if high - low > 0.3 else "Too little"
		color = UiKit.WARNING


func _move(now: Vector2) -> void:
	_shown = now
	queue_redraw()


## Where a share is on the bar, from 0 to 1.
static func place(share: float) -> float:
	return share * YES if share <= 1.0 else YES + minf(share - 1.0, 1.0) * (1.0 - YES)


func _draw() -> void:
	var top := 15.0
	var bar := Rect2(0, top, size.x, TALL)
	# Behind the line the bar is a little green: from there on it is a yes.
	var at := roundf(size.x * place(1.0))
	var empty := UiKit.PANEL.lerp(UiKit.TEXT, 0.14) if UiKit.is_light else UiKit.RAISED
	_fill(bar, empty.lerp(UiKit.GOOD, 0.16))
	_fill(Rect2(0, top, at, TALL), empty)
	draw_rect(Rect2(at - TALL / 2, top, TALL / 2, TALL), empty)
	if _shown.y > 0.0:
		_fill(Rect2(0, top, maxf(size.x * place(_shown.y), TALL), TALL), Color(color, 0.38))
		if _shown.x > 0.0:
			_fill(Rect2(0, top, maxf(size.x * place(_shown.x), TALL), TALL), color)
	draw_rect(Rect2(at - 3, top - 5, 6, TALL + 10), Color(UiKit.PANEL, 0.95))
	draw_rect(Rect2(at - 1.5, top - 4, 3, TALL + 8), UiKit.TEXT)
	draw_string(UiKit.label_font, Vector2(at + 7, top - 4), "THEY SAY YES FROM HERE", HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.TINY, UiKit.TEXT)
	var from := 0.0
	for zone in ZONES:
		var to := size.x * place(zone[1])
		var text := str(zone[0]).to_upper()
		var wide := UiKit.label_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.TINY).x
		if wide <= to - from - 4:
			draw_string(UiKit.label_font, Vector2((from + to - wide) / 2, top + TALL + 16), text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.TINY, UiKit.MUTED)
		from = to


func _fill(area: Rect2, tint: Color) -> void:
	# As round or as square as the plain boxes of the theme.
	_box.set_corner_radius_all(int(TALL / 2) if UiKit.look.id == MenuLook.DEFAULT else mini(UiKit.look.corner, int(TALL / 2)))
	_box.bg_color = tint
	draw_style_box(_box, area)
