extends SceneTree
## Who draws the most flags in a season. Start: --script res://tests/flag_leaders.gd -- <pro|college> [seed]
func _initialize() -> void:
	var words := OS.get_cmdline_user_args()
	var w := World.make("football", words[0] == "college", "", int(words[1]) if words.size() > 1 else 5)
	for game: Dictionary in w.games:
		w.play(game)
	var best: Array = []
	for man in w.leaders("PEN", Sport.PLACES["football"].keys(), 12):
		best.append("%s %d (discipline %d)" % [man.place, man.stats["PEN"], man.ratings["Discipline"]])
	print("LEADERS %s: %s" % [words[0], ", ".join(best)])
	quit()
