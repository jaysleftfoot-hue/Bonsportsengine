extends "res://tests/test_base.gd"
## Checks what scouts find out about prospects, and that finding it out pays.
##   godot --headless --path . --script res://tests/scouting_tests.gd

func _initialize() -> void:
	var league := _new_league(3)
	league.user_team = league.teams[0]
	SeasonCycle.open(league)
	var class_now := league.draft.prospects.duplicate()
	Draft.sort_by_scouts(league, class_now)
	_check(class_now.size() > 224, "there are more prospects than picks")
	_check(class_now.all(func(player: Player) -> bool: return player.scouted == 0 and player.verdict == "" and player.seen_potential() == player.scouted_potential()), "at first the scouts know what everybody knows")
	_board(league, class_now)
	_reports(league, class_now)
	_verdicts(league, class_now)
	_saving(league)
	_alone()
	_classes(league)
	_finish()


func _board(league: League, players: Array) -> void:
	_check(Scouting.plan(league, players[0], 999) == "" and league.scouting_board[players[0].id] == Scouting.MOST_A_WEEK, "nobody gets more than the most in a week")
	# The scouts bring some of their own, which makes 500 here.
	league.rules["scouting_points"] = int(league.rules["scouting_points"]) + 500 - Scouting.points(league)
	for i in range(1, 5):
		Scouting.plan(league, players[i], 100)
	_check(Scouting.points(league) == 500 and Scouting.planned(league) == 500 and Scouting.plan(league, players[5], 25) != "" and not league.scouting_board.has(players[5].id), "no more points than there are")
	for i in range(5, Scouting.board_size(league)):
		Scouting.plan(league, players[i], 0)
	_check(Scouting.places_taken(league) == Scouting.board_size(league) and Scouting.plan(league, players[60], 0) != "", "the board can be full")
	Scouting.plan(league, players[30], -1)
	_check(Scouting.plan(league, players[60], 0) == "", "taking someone off makes room")


func _reports(league: League, players: Array) -> void:
	league.day = 6
	Scouting.daily(league)
	_check(players[0].scouted == 0, "nothing comes in before the week is over")
	league.day = 7
	Scouting.daily(league)
	_check(players[0].scouted == mini(roundi(100 * AmateurScouts.speed(league, players[0])), Scouting.FULL) and players[10].scouted == 0, "points go where the board says, as fast as whoever watches him works (%d)" % players[0].scouted)
	var known := func(player: Player) -> int:
		return Skills.MAIN.keys().filter(func(key: String) -> bool: return Scouting.knows(player, key)).size() if not player.is_goalie() else Player.GOALIE_RATINGS.filter(func(key: String) -> bool: return Scouting.knows(player, key)).size()
	var counts: Array[int] = [known.call(players[0])]
	for week in range(2, 6):
		league.day = week * 7
		Scouting.daily(league)
		counts.append(known.call(players[0]))
	var sorted := counts.duplicate()
	sorted.sort()
	_check(counts == sorted and counts[0] < counts[-1] and counts[-1] == (Player.GOALIE_RATINGS if players[0].is_goalie() else Skills.MAIN.keys()).size(), "ratings come in one by one %s" % [counts])
	_check(players[0].scouted == Scouting.FULL and absi(players[0].seen_potential() - players[0].potential) <= Scouting.LASTING * 2.0 + 1.0, "fully scouted means knowing about the truth")
	_test_grades(league)
	_check(int(league.scouting_board[players[0].id]) == 0, "points of someone who is done are free again")


func _verdicts(league: League, players: Array) -> void:
	var gems := 0
	var busts := 0
	var right := true
	for player: Player in players.slice(0, 130):
		Scouting._study(league, player, Scouting.FULL - player.scouted)
		gems += int(player.verdict == "gem")
		busts += int(player.verdict == "bust")
		right = right and (player.verdict != "gem" or player.scout_error <= -Scouting.SURPRISE) and (player.verdict != "bust" or player.scout_error >= Scouting.SURPRISE)
	_check(right and gems > 2 and busts > gems and gems + busts < 65, "some are gems (%d) and more are busts (%d)" % [gems, busts])
	Scouting.plan(league, players[7], 25)


func _saving(league: League) -> void:
	var loaded := _copy(league)
	_check(loaded.scouting_board == league.scouting_board, "the board survives saving and loading")
	var same := loaded.draft.prospects.size() == league.draft.prospects.size()
	for player in loaded.draft.prospects:
		var before := league.player_by_id(player.id)
		same = same and before != null and before.scouted == player.scouted and before.verdict == player.verdict and before.scout_error == player.scout_error
	_check(same, "so does what is known")


## Drafts by the scouts' ranking with and without a board. Counted in potential above an average regular's.
func _alone() -> void:
	var league := _new_league(8)
	league.user_team = league.teams[0]
	var totals := {"nothing": 0.0, "alone": 0.0, "board": 0.0}
	for round_of in 25:
		var players := Draft.make_class(league, 292)
		league.draft.prospects = players
		Draft.sort_by_scouts(league, players)
		for way: String in totals:
			for player in players:
				player.scouted = 0
			for week in 0 if way == "nothing" else 34:
				league.scouting_board.clear()
				if way == "board":
					for i in 96:
						if i % 32 in range(13, 27) and players[i].scouted < Scouting.FULL:
							Scouting.plan(league, players[i], 100)
				league.day = 7 * (week + 1)
				Scouting.daily(league)
			for draft_round in 3:
				var choices: Array[Player] = players.slice(draft_round * 32 + 15, draft_round * 32 + 27)
				Draft.sort_by_scouts(league, choices, true)
				totals[way] += maxf(choices[0].potential - float(league.talent[choices[0].group()]) + 5.5, 0.0) / 25.0
	print("      worth of three picks: ", totals)
	_check(totals["board"] > totals["alone"] * 1.25, "a board is worth much more than leaving the scouts alone")
	_check(totals["alone"] >= totals["nothing"], "scouts left alone still help")


func _classes(league: League) -> void:
	var tops: Array[float] = []
	var words := {}
	for i in 60:
		league.draft.prospects = Draft.make_class(league, 292)
		tops.append(Scouting.class_level(league).x)
		words[Scouting.class_text(league)] = int(words.get(Scouting.class_text(league), 0)) + 1
	_check(tops.max() - tops.min() > 3.0, "some classes are much better than others (%.1f to %.1f)" % [tops.min(), tops.max()])
	_check(words.has("") and words.size() >= 4, "people talk about the special ones %s" % words)


## The user only sees grades, and even the best scouts are off now and then.
func _test_grades(league: League) -> void:
	_check(PotentialGrade.of(99) == "A+" and PotentialGrade.of(94) == "A+" and PotentialGrade.of(93) == "A" and PotentialGrade.of(80) == "B-" and PotentialGrade.of(61) == "D-" and PotentialGrade.of(20) == "F", "grades go from A+ to F")
	var levels := range(20, 100).all(func(number: int) -> bool: return PotentialGrade.of(PotentialGrade.level(number)) == PotentialGrade.of(number))
	_check(levels, "every grade has one number for its color and its place in a table")
	var digits := RegEx.create_from_string("[0-9]")
	var shown := true
	var off := 0
	var wrong := 0
	var far := 0
	var count := 0
	var everyone: Array[Player] = league.draft.prospects.duplicate()
	for team in league.teams:
		everyone.append_array(team.everyone())
	for player in everyone:
		shown = shown and digits.search(player.potential_text() + PotentialGrade.explain(player)) == null
		if player.age > 22 or Generational.is_one(player):
			continue
		var before := [player.scouted, player.scout_error, player.scout_range]
		player.scouted = Scouting.FULL
		count += 1
		var steps := absi(PotentialGrade.index(player.seen_potential()) - PotentialGrade.index(player.potential))
		off += 1 if steps > 0 else 0
		wrong += 1 if steps > 1 else 0
		far += 1 if steps > 3 else 0
		player.scouted = before[0]
	_check(shown, "no number is shown for anybody's potential")
	_check(off > count * 0.3 and off < count * 0.85 and wrong < count * 0.4 and far <= count * 0.02, "fully scouted young players are off by a grade or more %d%% of the time, by two or more %d%%, and hardly ever by more than three" % [100 * off / count, 100 * wrong / count])
	var veteran := league.teams[0].roster.filter(func(player: Player) -> bool: return player.age >= 32)
	_check(veteran.is_empty() or Scouting.lasting_error(veteran[0]) == 0.0, "there is no doubt about a veteran")
