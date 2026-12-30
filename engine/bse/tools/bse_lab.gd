extends SceneTree
## Runs the measured trials without a picture:  -- [trial] [tries=N] [seed=N] [twice] [each]
## twice: everything is done again from the start, with the league loaded anew, and has to give the same numbers.
## each: the numbers of every single try as well.

var bad := 0


## Everything a sport needs for its trials: { trials, game, stored }. `stored` gives all ratings of the league as text.
func make() -> Dictionary:
	return {}


func start(_game: Object, _trial: BseTrial) -> void:
	pass


func _init() -> void:
	var only := 0
	var tries := 0
	var number := 1
	var args := OS.get_cmdline_user_args()
	for text in args:
		if text.is_valid_int():
			only = int(text)
		elif text.begins_with("tries="):
			tries = int(text.trim_prefix("tries="))
		elif text.begins_with("seed="):
			number = int(text.trim_prefix("seed="))
	var first := run(only, tries, number, "each" in args)
	for line in first:
		print("LAB ", line)
	if "twice" in args:
		var second := run(only, tries, number, "each" in args)
		bad += int(first != second)
		for i in mini(first.size(), second.size()):
			if first[i] != second[i]:
				print("DIFFERS the second time: ", second[i])
		print("TWICE: ", "the same" if first == second else "NOT the same", ", ", first.size(), " lines")
	print("LAB DONE" if bad == 0 else "LAB FAILED")
	quit(int(bad > 0))


func run(only: int, tries: int, number: int, each: bool) -> PackedStringArray:
	var made := make()
	var before: int = hash((made["stored"] as Callable).call())
	var lines := PackedStringArray()
	for i in made["trials"].size():
		if only > 0 and only != i + 1:
			continue
		var trial: BseTrial = made["trials"][i]
		if trial is BseSeries:
			(trial as BseSeries).number = number
			if tries > 0:
				(trial as BseSeries).tries = tries
		start(made["game"], trial)
		var steps := 0
		while not trial.is_over() and steps < 400000:
			made["game"].step()
			steps += 1
		if not trial.is_over():
			lines.append("%d never ended" % (i + 1))
			bad += 1
		lines.append("%d %s (%d steps)" % [i + 1, trial.title, steps])
		for one in trial.athletes.size():
			var athlete := trial.athletes[one]
			lines.append("%d   %s  %s  |  %s  |  %08x" % [i + 1, athlete.title, "  ".join(trial.shows.map(func(key: String) -> String: return "%s %d%s" % [key, roundi(athlete.value(key)), "*" if athlete.changed.has(key) else ""])), trial.result(one), hash(trial.notes[one]) if not trial is BseSeries else hash((trial as BseSeries).got[one])])
			if each and trial is BseSeries:
				for numbers: Dictionary in (trial as BseSeries).got[one]:
					lines.append("%d     %s" % [i + 1, numbers])
	if hash((made["stored"] as Callable).call()) != before:
		lines.append("A RATING OF THE LEAGUE HAS CHANGED")
		bad += 1
	return lines
