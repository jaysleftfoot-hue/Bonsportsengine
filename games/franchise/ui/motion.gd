class_name Motion
extends RefCounted
## What moves in the menus: pages that slide in, tiles that come up one after the other, pictures that breathe.
## Everything ends where it would stand without it, so a page is never wrong when it is still.

## Nothing moves without a screen, or while pictures are taken.
static var still := DisplayServer.get_name() == "headless"


## A new page comes in from `from` and lights up.
static func enter(sheet: Control, from := Vector2(26, 0), time := 0.24) -> void:
	if still:
		return
	var home := sheet.position
	sheet.position = home + from
	sheet.modulate.a = 0.0
	var move := sheet.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	move.tween_property(sheet, "position", home, time)
	move.tween_property(sheet, "modulate:a", 1.0, time * 0.8)


## The same for one of several things: number i waits a little for the ones before it.
static func deal(sheet: Control, i: int, from := Vector2(0, 30)) -> void:
	if still:
		return
	var home := sheet.position
	sheet.position = home + from
	sheet.modulate.a = 0.0
	var move := sheet.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	move.tween_property(sheet, "position", home, 0.30).set_delay(0.035 * i)
	move.tween_property(sheet, "modulate:a", 1.0, 0.22).set_delay(0.035 * i)


## Grows a little under the mouse.
static func lift(sheet: Control, up: bool, much := 1.025) -> void:
	sheet.z_index = 1 if up else 0
	var size := Vector2.ONE * (much if up else 1.0)
	if still:
		sheet.scale = size
		return
	sheet.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).tween_property(sheet, "scale", size, 0.12)


## A picture that slowly comes nearer and goes back, without an end.
static func breathe(picture: Control, much := 1.035, time := 7.0) -> void:
	if still:
		return
	picture.pivot_offset = picture.size * Vector2(0.5, 1.0)
	var move := picture.create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	move.tween_property(picture, "scale", Vector2.ONE * much, time)
	move.tween_property(picture, "scale", Vector2.ONE, time)
