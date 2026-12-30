class_name ShotView
extends LiveMatch3D
## The ordinary 3D view, watching one man shooting.

func shoots(home: Team, away: Team, rules: Dictionary, rng: RandomNumberGenerator) -> void:
	_home = home
	_away = away
	_sponsors = Sponsors.complete(League.DEFAULT_SPONSORS)
	sim = ShotDirector.shoots(home, away, rules, rng)
	is_test = true


func range_game() -> ShotGame:
	return sim.live


## A new try, from its start.
func begin(kind: String) -> void:
	range_game().begin(kind)
	clock.left = 0.0
	# Everybody is put down where he starts, instead of gliding there from where he was.
	sim.skaters = []
	sim._sync(Vector3.ZERO, true)
	_replays.jump()
