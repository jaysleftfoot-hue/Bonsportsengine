extends SceneTree
## What players look like: the spread of overalls and ratings, and that no rating is stuck.
## Start: --script res://tests/spread.gd -- [baseball or football]
func _initialize() -> void:
	World.names()
	for college in [false, true]:
		var w := World.make(OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "baseball", college, "", 3)
		var by := {}
		for man in w.everybody():
			for key in ["overall"] + man.ratings.keys():
				if not by.has(key):
					by[key] = []
				by[key].append(man.overall if key == "overall" else man.ratings[key])
		print("== college" if college else "== pro")
		for key: String in by:
			var all: Array = by[key]
			all.sort()
			var norm := World._spread(all, 0.0)
			print("  %-18s mean %.1f spread %.1f  low %d  high %d  norm %s" % [key, norm[0], norm[1], all[0], all[-1], str(w.norms.get(key, ["?", "?"]))])
		var top := w.everybody().filter(func(man: Man) -> bool: return man.club != null)
		top.sort_custom(func(a: Man, b: Man) -> bool: return a.overall > b.overall)
		for man: Man in top.slice(0, 4):
			print("  %s %s %d %s %s" % [man.full(), man.place, man.overall, man.bats + "/" + man.hand, man.ratings])
	quit()
