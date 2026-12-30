extends SceneTree
## Shared helpers for the test scripts. Taken over from BonHockey.

var _failures := 0


func _finish() -> void:
	print("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(passed: bool, what: String) -> void:
	print("PASS  " if passed else "FAIL  ", what)
	if not passed:
		_failures += 1


func _new_league(league_seed := 1) -> League:
	var league := LeagueLoader.new().load_league(LeagueLoader.DEFAULT_PACK, league_seed)
	league.luck.seed = league_seed
	league.staff_recruits = true
	return league


## A saved and loaded copy with the same luck.
func _copy(league: League) -> League:
	var path := "user://test_save_%d.json" % OS.get_process_id()
	league.save(path)
	var copy := League.load_save(path)
	DirAccess.remove_absolute(path)
	copy.luck.seed = league.luck.seed
	copy.luck.state = league.luck.state
	return copy


## Everything about a league as text, to compare two of them. The very last digits of a number may change in a save.
func _state(league: League) -> String:
	var digits := RegEx.create_from_string("(\\.\\d{5})\\d+")
	return digits.sub(JSON.stringify(JSON.parse_string(JSON.stringify(league.to_dict(), "", true, true)), "", true), "$1", true)


## Problems that should never happen, such as a player on two teams.
func _broken_rules(league: League) -> Array[String]:
	var broken: Array[String] = []
	var seen := {}
	for team in league.teams:
		var numbers := {}
		if team.roster.size() < 8 or team.roster.size() > int(league.rules["scholarships"]) + 2:
			broken.append("%s has %d players" % [team.id, team.roster.size()])
		for player in team.roster:
			if seen.has(player.id):
				broken.append("%s is on two teams" % player.full_name())
			seen[player.id] = true
			if numbers.has(player.number):
				broken.append("%s has two players with number %d" % [team.id, player.number])
			numbers[player.number] = true
			broken.append_array(_body_problems(player))
	for one in league.recruits:
		if one.from == "":
			broken.append_array(_body_problems(one.player))
	return broken


func _body_problems(player: Player) -> Array[String]:
	var broken: Array[String] = []
	if player.height < 68 or player.height > 90:
		broken.append("%s is %d inches tall" % [player.full_name(), player.height])
	if player.weight < BodySize.least_weight(player.height) or player.weight > BodySize.most_weight(player.height):
		broken.append("%s weighs %d at %s" % [player.full_name(), player.weight, player.height_text()])
	for key in Player.RATINGS:
		if player.rating(key) < 25 or player.rating(key) > 99:
			broken.append("%s has %s %d" % [player.full_name(), key, player.rating(key)])
	return broken


## Where two texts from _state start to differ, for looking into a failure.
func _difference(a: String, b: String) -> String:
	for i in mini(a.length(), b.length()):
		if a[i] != b[i]:
			return "...%s / %s" % [a.substr(maxi(i - 90, 0), 150), b.substr(maxi(i - 10, 0), 70)]
	return ""
