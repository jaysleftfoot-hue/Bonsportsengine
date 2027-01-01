extends SceneTree
## A pancake block comes from blocking and strength: check_pancakes.gd [kind from to]
## Blockers try far more often here than in a game, so that a few plays are enough. The better ones must put more men on their backs.
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var kind: String = a[0] if a.size() > 2 else "pass"
	var from := int(a[1]) if a.size() > 2 else 1
	var to := int(a[2]) if a.size() > 2 else 3
	var often := Snap.FINISH
	var wrong := 0
	var odds := []
	var flat := []
	var own := 0
	for edge: float in [-15.0, 15.0]:
		var drives := 0
		var down := 0
		for n in range(from, to + 1):
			var s := Snap.new(n, kind)
			s.checks = false
			for m: Man in s.crowd.men:
				if m.id <= 4:
					for k in ["Run block", "Pass block", "Strength"]: m.ratings[k] = clampf(m.rating(k, 70.0) + edge, 10, 99)
					m.learn()
				elif m.id >= 11 and m.id <= 14:
					for k in ["Shed blocks", "Power moves", "Strength"]: m.ratings[k] = clampf(m.rating(k, 70.0) - edge, 10, 99)
					m.learn()
			if n == from:
				var block: String = "Run block" if kind == "run" else "Pass block"
				odds.append(exp(s.block_edge(s.crowd.men[1], s.crowd.men[12], s.crowd.men[1].rating(block, 60.0)) / Snap.FINISH_EDGE))
			# The same number of tries for both, so that only what comes of them is compared.
			Snap.FINISH = Vector2(0.25, 0.10) / exp(2.0 * edge / Snap.FINISH_EDGE)
			var fell := {}
			while s.time < 5.0 and s.over < 0.0:
				s.step()
				for m: Man in s.crowd.men:
					if m.limp and not fell.has(m.id):
						fell[m.id] = s.time
						own += int(m.id <= 4)
			for f in s.finishes:
				drives += 1
				down += int(fell.has(f.on) and fell[f.on] > f.time - 0.02 and fell[f.on] < f.time + 1.0)
		flat.append(float(down) / maxf(drives, 1))
		print("%s, blockers %+d: %d drives, %d men on their backs" % [kind, edge, drives, down])
	Snap.FINISH = often
	if odds[1] < odds[0] * 5.0:
		wrong += 1; print("FAIL: a better blocker hardly tries more often (%.2f and %.2f)" % odds)
	# In a game: how often he tries times how often it works.
	if flat[1] == 0.0 or odds[1] * flat[1] < odds[0] * flat[0] * 5.0:
		wrong += 1; print("FAIL: a better blocker gets hardly more pancakes (%.2f and %.2f)" % [odds[0] * flat[0], odds[1] * flat[1]])
	if own > 2:
		wrong += 1; print("FAIL: %d offensive linemen on the ground" % own)
	print("PANCAKES: %s" % ("ALL GOOD" if wrong == 0 else "%d WRONG" % wrong))
	quit(mini(wrong, 1))
