extends "res://tests/test_base.gd"
## Checks that playing the same game again never gives the same game. Run from the project folder with:
##   godot --headless --path . --script res://tests/replay_tests.gd

const TIMES := 100


func _initialize() -> void:
	var league := _league_of(4, 5, {"games_per_team": 6})
	league.user_team = league.teams[0]
	SeasonCycle.let_assistant_handle(league)
	SeasonCycle.advance(league)
	var path := "user://test_replay_%d.json" % OS.get_process_id()
	league.save(path)
	for watched: bool in [false, true]:
		var games := {}
		var scores := {}
		var wins := 0
		for i in TIMES:
			# What a player does who isn't happy with a game: load the save and play it again.
			var again := League.load_save(path)
			var fixture: Fixture = null
			for one in again.fixtures:
				if again.user_team in [one.home, one.away]:
					fixture = one
					break
			var result: GameResult = again.play(fixture, true) if watched else null
			if not watched:
				again.sim_until(fixture.day + 1)
				result = fixture.result
			games[JSON.stringify(result.to_dict())] = true
			scores["%d-%d %s" % [result.goals[0], result.goals[1], result.decided_in]] = true
			wins += 1 if result.winner() == 0 else 0
		_check(games.size() == TIMES, "the same game %s %d times is a different game %d times (%d different final scores, home team won %d)" % [
			"watched" if watched else "simulated", TIMES, games.size(), scores.size(), wins])
	DirAccess.remove_absolute(path)
	_finish()
