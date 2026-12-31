extends SceneTree
## Prints what the odds tables say, to compare with well known ones.

func _initialize() -> void:
	for college: bool in [false, true]:
		var t := Time.get_ticks_msec()
		var odds := BallOdds.of(college)
		print("made in %d ms, worth %s" % [Time.get_ticks_msec() - t, odds.worth])
		for bases in 8:
			print("  %d%d%d  %.2f %.2f %.2f" % [bases & 1, (bases >> 1) & 1, bases >> 2, odds.runs[bases], odds.runs[8 + bases], odds.runs[16 + bases]])
		print("  start %.3f, home up 1 after 8.5: %.3f, down 1 in the last, loaded, 2 out: %.3f stake %.1f, first batter stake %.2f, up 8 stake %.2f" % [odds.home_wins(1, 0, 0, 0, 0), odds.home_wins(9, 0, 1, 0, 0), odds.home_wins(9, 1, -1, 2, 7), odds.stake[BallOdds.at(9, 1, -1, 2, 7)], odds.stake[BallOdds.at(1, 0, 0, 0, 0)], odds.stake[BallOdds.at(7, 0, 8, 0, 0)]])
	quit()
