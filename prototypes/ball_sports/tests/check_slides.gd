extends SceneTree
# check_slides.gd kind from to: a man who has lost his feet and whom nobody touches or holds never gets faster over the ground by himself.
# Allowed are 0.5 m/s gained in one stretch without anybody: his center of mass may move a little when he turns over an arm.
const ALLOWED := 0.5

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var bad := 0
	for n in range(int(a[1]), int(a[2]) + 1):
		var s := Snap.new(n, a[0])
		s.checks = false
		var least := {}
		var worst := {}
		while s.time < 12.0 and (s.over < 0.0 or s.time < s.over + 1.5):
			s.step()
			var busy := {}
			for two: int in s.crowd.pushes:
				busy[two / 100] = true
				busy[two % 100] = true
			for two: int in s.crowd.bodies:
				busy[two / 100] = true
				busy[two % 100] = true
			for hold in s.crowd.holds:
				busy[hold.man.id] = true
				busy[hold.on.id] = true
			for man: Man in s.crowd.men:
				if not man.limp or man.rises >= 0 or busy.has(man.id):
					least.erase(man.id)
					continue
				var fast := 0.0
				var sum := Vector3.ZERO
				for i in man.v.size():
					sum += man.v[i] * man.SHARE[i]
				fast = Vector2(sum.x, sum.z).length()
				least[man.id] = minf(least.get(man.id, INF), fast)
				if fast - least[man.id] > worst.get(man.id, [0.0])[0]:
					worst[man.id] = [fast - least[man.id], s.time]
		for id: int in worst:
			if worst[id][0] > ALLOWED:
				bad += 1
				print("FAIL %s %d: %s (%d) lies there alone and gains %.1f m/s, %.2f s" % [a[0], n, s.crowd.men[id].place, id, worst[id][0], worst[id][1]])
	print("SLIDES: ", "ALL GOOD" if bad == 0 else "%d WRONG" % bad)
	quit()
