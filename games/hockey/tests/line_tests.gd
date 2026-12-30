extends "res://tests/test_base.gd"
## Checks how often each kind of whistle stops play. Run from the project folder with:
##   godot --headless --path . --script res://tests/line_tests.gd


func _initialize() -> void:
	var league := LeagueLoader.new().load_pack(LeagueLoader.DEFAULT_PACK, 9)
	_test_rates(league)
	_finish()


## The numbers are what 60 real games had, with room for luck.
func _test_rates(league: League) -> void:
	var counts := {}
	const GAMES := 60
	for i in GAMES:
		var rng := RandomNumberGenerator.new()
		rng.seed = i
		for play in GameSim.play(league.fixtures[i].home, league.fixtures[i].away, league.rules, rng, true).plays:
			counts[play["play"]] = counts.get(play["play"], 0.0) + 1.0 / GAMES
	for real: Array in [["offside", 5.3, 1.2], ["icing", 8.2, 1.6], ["out_of_play", 9.7, 1.7], ["freeze", 17.6, 2.5], ["faceoff", 58.9, 4.5]]:
		var here: float = counts.get(real[0], 0.0)
		_check(absf(here - real[1]) < real[2], "%s happens about %.1f times a game (%.1f)" % [real[0], real[1], here])
