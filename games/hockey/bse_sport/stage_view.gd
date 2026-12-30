class_name StageView
extends LiveMatch3D
## The ordinary 3D view of a game, given an exhibition or a trial to show.

func stage(home: Team, away: Team, rules: Dictionary, rng: RandomNumberGenerator, players: Array[Player] = []) -> void:
	_home = home
	_away = away
	_sponsors = Sponsors.complete(League.DEFAULT_SPONSORS)
	sim = StageDirector.make(home, away, rules, rng, players)
	is_test = true
