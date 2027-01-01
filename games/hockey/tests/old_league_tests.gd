extends "res://tests/test_base.gd"
## A league from before there was Discipline opens, everybody gets the same one every time, and the overall stays.
## Start: --script res://tests/old_league_tests.gd -- <saved league>

func _initialize() -> void:
	var path := OS.get_cmdline_user_args()[0]
	var text := FileAccess.get_file_as_string(path)
	# Before, the word stood in a league only as one of everybody's habits, next to how much he fights.
	_check(text.count("\"discipline\"") <= text.count("\"fight\""), "the file is from before")
	var one := League.load_save(path)
	var two := League.load_save(path)
	var men: Array = one.teams.map(func(team: Team) -> Array: return team.roster).reduce(func(all: Array, some: Array) -> Array: return all + some, [])
	var same: Array = two.teams.map(func(team: Team) -> Array: return team.roster).reduce(func(all: Array, some: Array) -> Array: return all + some, [])
	var overalls := men.map(func(man: Player) -> int: return man.overall())
	var calm := men.map(func(man: Player) -> int: return man.rating("discipline"))
	_check(calm == same.map(func(man: Player) -> int: return man.rating("discipline")), "the same Discipline every time it is opened")
	_check(calm.min() < 60 and calm.max() > 80, "%d players, from %d to %d" % [men.size(), calm.min(), calm.max()])
	for man: Player in men:
		man.forget() if man.has_method("forget") else null
	_check(overalls == men.map(func(man: Player) -> int: return man.overall()), "nobody's overall moved")
	_check(one.teams.map(func(team: Team) -> int: return team.roster.size()).min() > 0, "every team has its players")
	_finish()
