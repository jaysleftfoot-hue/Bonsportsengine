extends "res://tests/test_base.gd"
## The transfer rules of a save: nobody leaves, a limit for every school, or wild.


func _init() -> void:
	var league := _new_league()
	league.take_over(league.teams[3])
	league.start_season()
	while league.phase < League.LEAVING:
		league.advance()
	var kept := league.to_dict()
	var counts := {}
	for rule: Array in [["normal", 1.0, 0], ["off", 0.0, 0], ["wild", 2.5, 0], ["limit", 2.5, 2]]:
		var same := League.from_dict(kept)
		same.rules["transfers"] = rule[1]
		same.rules["transfer_most"] = rule[2]
		same._find_leavers()
		var many := {}
		for entry: Array in same.leaving:
			many[entry[0]] = int(many.get(entry[0], 0)) + 1
		counts[rule[0]] = same.leaving.size()
		print("      %s: %d leave, %d at most from one school" % [rule[0], same.leaving.size(), many.values().max() if not many.is_empty() else 0])
		if rule[2] > 0:
			_check(many.values().max() == rule[2], "no school loses more than the limit")
		if rule[0] != "normal":
			same.open_portal()
			while same.phase == League.PORTAL:
				same.portal_week()
			_check(same.teams.all(func(team: Team) -> bool: return team.roster.size() >= 10), "%s: every school has a team next year (the smallest %d)" % [rule[0], same.teams.map(func(team: Team) -> int: return team.roster.size()).min()])
	_check(counts["off"] == 0, "nobody leaves when it is off")
	_check(counts["wild"] > counts["normal"] * 1.5 and counts["limit"] < counts["wild"], "wild is more than normal, and the limit holds it down")
	_finish()
