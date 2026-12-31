extends SceneTree
## Draws field/paint.png: the numbers, both end zones and the logo at midfield. Run it once after changing something here.

const SIZE := Vector2(4608, 2048)
const SCALE := 12.8


class Sheet extends Control:
	var font: Font = load("res://ui/fonts/BarlowCondensed-Bold.ttf")

	## Words of this height in feet round a place in feet, stretched to be this wide.
	func say(words: String, middle: Vector2, tall: float, wide: float, turn: float, color: Color) -> void:
		var size := 400
		var box := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size)
		var cap := size * 0.70
		draw_set_transform_matrix(Transform2D(turn, Vector2(wide / box.x, tall / cap) * SCALE, 0.0, middle * SCALE + SIZE / 2.0))
		draw_string(font, Vector2(-box.x / 2.0, cap / 2.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
		draw_set_transform_matrix(Transform2D.IDENTITY)

	func shape(points: Array[Vector2], color: Color) -> void:
		var out := PackedVector2Array()
		for p in points:
			out.append(p * SCALE + SIZE / 2.0)
		draw_colored_polygon(out, color)

	func _draw() -> void:
		var navy := Color("16315e")
		var gold := Color("f2a922")
		var white := Color(0.95, 0.95, 0.93)
		for side: float in [-1.0, 1.0]:
			draw_rect(Rect2((Vector2(165.0 * side - 15.0, -80.0)) * SCALE + SIZE / 2.0, Vector2(30, 160) * SCALE), navy)
			say("MADISON" if side < 0.0 else "CURDS", Vector2(165.4 * side, 0), 18.0, 118.0 if side < 0.0 else 96.0, -PI / 2.0 if side < 0.0 else PI / 2.0, gold)
		# Bottoms of the numbers are 12 yards from the sideline, and each faces the sideline it is closest to.
		for side: float in [-1.0, 1.0]:
			for k in range(-4, 5):
				var number := str(50 - absi(k) * 10)
				var turn := 0.0 if side > 0.0 else PI
				for digit in 2:
					var x := k * 30.0 + (digit * 2.0 - 1.0) * 3.2 * side
					say(number[digit], Vector2(x, side * 41.0), 6.0, 4.0, turn, white)
				if k != 0:
					var way := signf(k)
					var tip := k * 30.0 + way * 8.4
					shape([Vector2(tip, side * 42.2), Vector2(tip - way * 3.0, side * 42.2 - 0.75), Vector2(tip - way * 3.0, side * 42.2 + 0.75)], white)
		# A slice of cheese at midfield.
		shape([Vector2(-17, 4), Vector2(9, -11), Vector2(18, -3), Vector2(18, 10), Vector2(-17, 12)], navy)
		shape([Vector2(-14.5, 3.6), Vector2(8.6, -9.2), Vector2(15.8, -2.6)], Color("ffd15a"))
		shape([Vector2(-15, 5.0), Vector2(16.2, -1.2), Vector2(16.2, 8.4), Vector2(-15, 10.4)], gold)
		for hole: Vector3 in [Vector3(-8, 7.4, 1.7), Vector3(-1, 4.8, 1.3), Vector3(4.5, 6.6, 2.0), Vector3(11.5, 2.6, 1.7), Vector3(12.4, 6.8, 1.0)]:
			draw_circle(Vector2(hole.x, hole.y) * SCALE + SIZE / 2.0, hole.z * SCALE, Color("b9730a"))


func _initialize() -> void:
	var view := SubViewport.new()
	view.size = SIZE
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	view.add_child(Sheet.new())
	for i in 5:
		await process_frame
	view.get_texture().get_image().save_png("res://field/paint.png")
	print("painted")
	quit()
