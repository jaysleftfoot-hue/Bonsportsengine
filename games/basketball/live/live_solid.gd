class_name LiveSolid
extends BseParts
## The solid parts of a figure on this court. Only the ball in the net may go through anything.


## How deep he is in the rim, the glass or the stand: [metres, part, what].
func basket_in() -> Array:
	var most := [-9.0, "", ""]
	for name: String in parts:
		var part: Array = parts[name]
		for step in 5:
			var at: Vector3 = (part[0] as Vector3).lerp(part[1], step / 4.0)
			var way := signf(at.x)
			var x := at.x * way - BallFlight.HOOP_X
			var flat := Vector2(x, at.z)
			var ring := Vector2(flat.length() - BallFlight.RING, at.y - BallFlight.RIM_Y).length()
			var low := Basket.HEIGHT - 6 * Build.INCH
			var glass := Vector3(clampf(x, Basket.GLASS, Basket.GLASS + 0.05), clampf(at.y, low, low + Basket.BOARD.y), clampf(at.z, -Basket.BOARD.x / 2.0, Basket.BOARD.x / 2.0))
			for one: Array in [[part[2] + Basket.STEEL - ring, "rim"], [part[2] - Vector3(x, at.y, at.z).distance_to(glass), "glass"]]:
				if one[0] > most[0]:
					most = [one[0], name, one[1]]
	return most
