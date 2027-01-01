extends SceneTree
## What players remember: the repeats a sharp and a slow head need, who bites and who stays home, and that nobody knows more than he has seen.
var bad := 0

func check(good: bool, words: String) -> void:
	print("  %s  %s" % ["ok  " if good else "FAIL", words])
	bad += int(not good)

func _initialize() -> void:
	var usual := PackedFloat32Array([0.28, 0.13, 0.02, 0.02, 0.17, 0.18, 0.06, 0.05, 0.09])
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var reached := {}
	for wit: float in [0.92, 0.51]:
		var mean := []
		for n in 7:
			var sum := 0.0
			for many in 400:
				var head := BseRecall.new(4, 9, wit, 0.5, 0.4)
				for k in n:
					head.watches(1, 0, rng.randf())
				sum += head.expects(1, 0, usual)
			mean.append(sum / 400)
		print("  head %.2f, sure after 0 to 6 repeats: %s" % [wit, mean.map(func(v: float) -> String: return "%.2f" % v)])
		reached[wit] = mean
	check(reached[0.92][0] == 0.0 and reached[0.51][0] == 0.0, "Who has seen nothing expects nothing")
	check(reached[0.92][2] >= 0.20 and reached[0.92][3] >= 0.38 and reached[0.92][5] >= 0.60, "A sharp one notices at the second, expects it at the third and may jump at the fifth")
	check(reached[0.51][2] < 0.22 and reached[0.51][4] < reached[0.92][3] + 0.03 and reached[0.51][6] > 0.45, "A slower one needs more repeats")
	var went := {}
	for calm: float in [0.95, 0.2]:
		went[calm] = 0
		for many in 2000:
			var head := BseRecall.new(2, 9, 0.92, calm, 0.4)
			for k in 6:
				head.watches(1, 0, rng.randf())
			head.expects(1, -1, usual)
			went[calm] += int(head.decides(rng.randf()))
	print("  jumps after six: disciplined %.0f%%, wild %.0f%%" % [went[0.95] / 20.0, went[0.2] / 20.0])
	check(went[0.95] * 3 < went[0.2] and went[0.95] > 0 and went[0.2] < 2000, "As sharp, but the wild one gambles far more, and never for certain")
	var sums := [0.0, 0.0]
	for many in 1000:
		var head := BseRecall.new(2, 9, 0.9, 0.5, 0.4)
		for k in 30:
			var roll := rng.randf()
			var kind := 0
			while kind < 8 and roll > usual[kind]:
				roll -= usual[kind]
				kind += 1
			head.watches(1, kind, rng.randf())
		sums[0] += head.expects(1, -1, usual)
		sums[1] += int(head.decides(rng.randf()))
	print("  against an ordinary mix: sure %.2f, jumps %.1f%%" % [sums[0] / 1000, sums[1] / 10])
	check(sums[1] < 60, "Nobody reads a mixed offense")
	var young := BseRecall.new(4, 9, 0.8, 0.5, 0.0)
	var old := BseRecall.new(4, 9, 0.8, 0.5, 1.0, BseRecall.VETERAN)
	for head: BseRecall in [young, old]:
		for k in 5:
			head.watches(2, 0, 0.0)
			head.watches(0, 0, 0.0)
	check(old.expects(1, 0, usual) > young.expects(1, 0, usual) + 0.1, "A veteran knows it from another formation too (%.2f against %.2f)" % [old.sure, young.sure])
	print("recall: %s" % ["ALL GOOD" if bad == 0 else "%d BAD" % bad])
	quit(bad)
