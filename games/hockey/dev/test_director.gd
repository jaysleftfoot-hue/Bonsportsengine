class_name TestDirector
extends LiveDirector
## Shows a TestGame in the ordinary 3D view.

var setup: TestSetup


static func make(home: Team, away: Team, rules: Dictionary, what: TestSetup) -> TestDirector:
	var rng := RandomNumberGenerator.new()
	rng.seed = what.seed_number
	var director := TestDirector.new(home, away, rules)
	director.setup = what
	director._begin(home, away, rules, rng)
	return director


func _new_game(home: Team, away: Team, rules: Dictionary, rng: RandomNumberGenerator) -> LiveGame:
	var game := TestGame.new(home, away, rules, rng)
	setup.apply(game)
	return game
