extends SceneTree
## Brings in a football draft class written before the ratings of Madden. Start: --script res://tests/old_class_tests.gd -- <file>
func _initialize() -> void:
	World.names()
	var w := World.make("football", false, "", 5)
	print(DraftClass.bring(w, DraftClass.read(OS.get_cmdline_user_args()[0])))
	var bad := 0
	for man: Man in w.prospects:
		for name in Sport.rating_names("football", man.place):
			bad += int(not man.ratings.has(name))
		bad += int(man.ratings.size() != Sport.rating_names("football", man.place).size())
	for man: Man in w.prospects.slice(0, 3):
		print("  %s %s %d, %s %s" % [man.full(), man.place, man.overall, Gridder.style(man), man.ratings])
	print("ALL GOOD" if bad == 0 else "FAIL %d ratings wrong" % bad)
	quit(mini(bad, 1))
