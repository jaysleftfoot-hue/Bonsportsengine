extends SceneTree
## The stance before the snap, and what feet do on the ground: how far each slides from when it comes down until it leaves.
## After "--": seeds=1,2,3 play=run

func _init() -> void:
	var seeds := [1, 2, 3]
	var play := "run"
	for text in OS.get_cmdline_user_args():
		if text.begins_with("seeds="): seeds = Array(text.trim_prefix("seeds=").split(",")).map(func(a: String) -> int: return int(a))
		elif text.begins_with("play="): play = text.trim_prefix("play=")
	var slides := PackedFloat64Array()
	var fast := PackedFloat64Array()
	var by := {}
	var deep := 0.0
	var gone := 0
	for number: int in seeds:
		var snap := Snap.new(number, play)
		var from := {}
		var hands := []
		while snap.time < 9.0 and snap.over < 0.0:
			var before := {}
			for man in snap.crowd.men:
				before[man.id] = [man.x[13], man.x[14]]
			snap.step()
			if snap.time < -0.001 and snap.time > -0.018:
				for man in snap.crowd.men:
					if man.pose == "three":
						hands.append("%s %.2f/%.2f" % [man.place, man.x[8].y, man.hips().y])
						gone += int(man.limp or man.knee_down)
			for man in snap.crowd.men:
				for i in 2:
					var key := man.id * 2 + i
					var at := man.x[13 + i]
					deep = maxf(deep, 0.09 - at.y)
					var down := at.y < 0.10 and not man.limp
					if down:
						if not from.has(key):
							from[key] = at
						var quick := Vector2(at.x - before[man.id][i].x, at.z - before[man.id][i].z).length() * 60.0
						var what := "%s, %s%s" % ["held" if man.tied[0] or man.tied[1] else man.pose, "planted" if man.plant[i].is_finite() else "swinging", ", still" if man.speed.length() < 0.5 else ""]
						by.get_or_add(what, []).append(quick)
						fast.append(Vector2(at.x - before[man.id][i].x, at.z - before[man.id][i].z).length() * 60.0)
					elif from.has(key):
						slides.append(Vector2(at.x - from[key].x, at.z - from[key].z).length() * 100.0)
						from.erase(key)
		print("STANCE %d right hand / hips: %s" % [number, ", ".join(hands)])
	slides.sort()
	fast.sort()
	var pick := func(all: PackedFloat64Array, share: float) -> float: return all[mini(int(all.size() * share), all.size() - 1)]
	print("FEET %d contacts, slide cm half under %.1f, 90 of 100 under %.1f | speed on the ground m/s half under %.2f, 90 of 100 under %.2f | deepest under the turf %.1f mm | fallen before the snap %d" % [slides.size(), pick.call(slides, 0.5), pick.call(slides, 0.9), pick.call(fast, 0.5), pick.call(fast, 0.9), deep * 1000.0, gone])
	for what: String in by:
		var all: Array = by[what]
		all.sort()
		print("WHEN %-28s %5d looks, half under %.2f, 90 of 100 under %.2f m/s" % [what, all.size(), all[all.size() / 2], all[int(all.size() * 0.9)]])
	quit()
