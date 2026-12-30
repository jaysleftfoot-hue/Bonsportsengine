class_name ShotDirector
extends StageDirector
## Lets the ordinary 3D view watch one man shooting.

static func shoots(home: Team, away: Team, rules: Dictionary, rng: RandomNumberGenerator) -> ShotDirector:
	var made := ShotDirector.new(home, away, rules)
	made._begin(home, away, rules, rng)
	return made


func _new_game(home: Team, away: Team, rules: Dictionary, rng: RandomNumberGenerator) -> LiveGame:
	var game := ShotGame.new(home, away, rules, rng)
	game.begin("wrist")
	return game
