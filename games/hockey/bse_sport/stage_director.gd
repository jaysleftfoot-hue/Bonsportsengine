class_name StageDirector
extends LiveDirector
## Lets the ordinary 3D view watch an exhibition or a trial.

var athletes: Array[Player] = []


static func make(home: Team, away: Team, rules: Dictionary, rng: RandomNumberGenerator, players: Array[Player] = []) -> StageDirector:
	var made := StageDirector.new(home, away, rules)
	made.athletes = players
	made._begin(home, away, rules, rng)
	return made


func _new_game(home: Team, away: Team, rules: Dictionary, rng: RandomNumberGenerator) -> LiveGame:
	return LabGame.new(home, away, rules, rng, athletes) if not athletes.is_empty() else TwosGame.new(home, away, rules, rng)
