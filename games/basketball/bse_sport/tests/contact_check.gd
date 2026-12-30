extends SceneTree
## Bodies that meet: the engine against the formula basketball had before, on 200,000 made-up meetings.


func _init() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	var worst := 0.0
	var momentum := 0.0
	for i in 200000:
		var one := Vector2(dice.randf_range(-8, 8), dice.randf_range(-8, 8))
		var two := Vector2(dice.randf_range(-8, 8), dice.randf_range(-8, 8))
		var out := Vector2.from_angle(dice.randf() * TAU)
		var heavy := dice.randf_range(45, 200)
		var other := dice.randf_range(45, 200)
		var changes := BseContact.changes(one, two, heavy, other, out, 0.08)
		var closing := (one - two).dot(out)
		var was := [Vector2.ZERO, Vector2.ZERO]
		if closing > 0.0:
			var hit := out * closing * 1.08
			var share := other / (heavy + other)
			was = [-hit * share, hit * (1.0 - share)]
		worst = maxf(worst, maxf(changes[0].distance_to(was[0]), changes[1].distance_to(was[1])))
		momentum = maxf(momentum, (changes[0] * heavy + changes[1] * other).length())
	print("The largest difference is %.9f m/s. The most momentum lost or made is %.6f kg m/s." % [worst, momentum])
	var fine := worst < 0.00001 and momentum < 0.001
	print("ALL PASSED" if fine else "1 FAILED")
	quit(int(not fine))
