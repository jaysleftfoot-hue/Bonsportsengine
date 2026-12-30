extends "res://tests/test_base.gd"
## Checks the TV networks and their score graphics. Run from the project folder with:
##   godot --headless --path . --script res://tests/scorebug_tests.gd
## Add -- files, choice, playoffs, colors, or states to run only that part.


func _initialize() -> void:
	var parts := {"files": _test_files, "choice": _test_choice, "playoffs": _test_playoffs, "colors": _test_colors, "states": _test_states}
	var wanted := OS.get_cmdline_user_args()
	for part in wanted:
		_check(parts.has(part), "there is a part called %s" % part)
	for part: String in parts:
		if wanted.is_empty() or part in wanted:
			await (parts[part] as Callable).call()
	_finish()


func _refused(networks: Variant, words: String, what: String) -> void:
	var wrong := Networks.problem({"networks": networks}, ["AAA", "BBB"])
	_check(words in wrong, "%s is refused: %s" % [what, wrong])


func _test_files() -> void:
	var good := {"id": "one", "name": "One", "role": "regional"}
	_check(Networks.problem({"networks": [good]}) == "", "a name and a role are enough")
	_check(Networks.problem({}) == "", "a file can leave out the networks")
	_check(Networks.problem([]) != "", "a list instead of named values is refused")
	_check(Networks.problem({"prime_time_per_week": "many"}) != "", "a number of prime time games in words is refused")
	_refused("One", "list", "networks that aren't a list")
	_refused([{"name": "One", "role": "regional"}], "id", "a network without an id")
	_refused([good, good], "share this id", "the same id twice")
	_refused([{"id": "one", "role": "regional"}], "name", "a network without a name")
	_refused([good.merged({"role": "morning"}, true)], "role", "an unknown role")
	_refused([good.merged({"design": "blob"})], "design called \"blob\"", "an unknown design")
	_refused([good.merged({"design": []})], "empty list", "no design at all")
	_refused([good.merged({"mark": "eye"})], "mark called \"eye\"", "an unknown mark")
	_refused([good.merged({"colors": {"main": "bluish"}})], "color \"main\"", "a made-up color")
	_refused([good.merged({"colors": {"trim": "#ffffff"}})], "trim", "an unknown color name")
	_refused([good.merged({"teams": ["ZZZ"]})], "no team has the id \"ZZZ\"", "an unknown team")
	_refused([good.merged({"teams": ["AAA"]}), {"id": "two", "name": "Two", "role": "regional", "teams": ["AAA"]}], "already on", "a team on two networks")

	# Packs with a broken file, with one network of their own, and with none.
	var folder := "user://scorebug_test_%d" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(folder)
	var teams: Array = LeagueLoader.new().read_pack(LeagueLoader.DEFAULT_PACK)["teams"]
	_check(Networks.problem_in(LeagueLoader.DEFAULT_PACK, teams) == "", "the default pack is fine")
	_check(Networks.problem_in(folder, teams) == "", "a pack doesn't need the file")
	_check((Networks.read(folder)["regional"] as Array).size() == 4, "without a file, the game's networks are used")
	_write(folder, "{\"networks\": [\n{\"id\": }]}")
	_check("line 2" in Networks.problem_in(folder, teams), "a typing mistake names the line: %s" % Networks.problem_in(folder, teams))
	_write(folder, JSON.stringify({"networks": [good.merged({"name": "Lake TV"}, true)], "prime_time_per_week": 1}))
	var own := Networks.read(folder)
	_check(own["regional"].size() == 1 and own["regional"][0]["name"] == "Lake TV" and own["per_week"] == 1, "a pack can have its own regional network")
	_check(own["prime_time"].size() == 2 and own["playoffs"].size() == 1, "the roles it leaves out keep the game's networks")
	_check(own["regional"][0]["short"] == "LAKE " or own["regional"][0]["short"] == "LAKE", "a short name is made up")
	DirAccess.remove_absolute(folder.path_join(Networks.FILE))
	DirAccess.remove_absolute(folder)


func _write(folder: String, text: String) -> void:
	var file := FileAccess.open(folder.path_join(Networks.FILE), FileAccess.WRITE)
	file.store_string(text)


## The networks of all fixtures, by place in the schedule.
func _schedule(league: League) -> Array[String]:
	var shown: Array[String] = []
	for fixture in league.fixtures:
		shown.append(Networks.plan(league, fixture)["network"]["id"])
	return shown


func _test_choice() -> void:
	var league := _new_league()
	var networks := Networks.read(league.pack)
	var homes := Networks.regional(league.teams, networks["regional"])
	var counts := {}
	for team in league.teams:
		counts[homes[team.id]["id"]] = int(counts.get(homes[team.id]["id"], 0)) + 1
	_check(counts.size() == 4 and counts.values().max() - counts.values().min() <= 1, "the teams are spread evenly: %s" % counts)
	var asked: Array = [Networks.complete({"id": "a", "name": "A", "role": "regional", "teams": [league.teams[3].id]}), Networks.complete({"id": "b", "name": "B", "role": "regional"})]
	_check(Networks.regional(league.teams, asked)[league.teams[3].id]["id"] == "a", "a network keeps the teams it asks for")

	league.sim_until(league.day + 30)
	var before := _state(league)
	var luck := [league.rng.state, league.luck.state]
	var weeks := {}
	var regional_right := true
	var designs := {}
	var prime_teams := {}
	var games := 0
	for fixture in league.fixtures.slice(0, 700):
		var shown := Networks.plan(league, fixture)
		designs[shown["design"]] = true
		if shown["network"]["role"] == "prime_time":
			var week: int = fixture.day / Networks.WEEK
			weeks[week] = int(weeks.get(week, 0)) + 1
			for team: Team in [fixture.home, fixture.away]:
				prime_teams["%d/%s" % [week, team.id]] = int(prime_teams.get("%d/%s" % [week, team.id], 0)) + 1
			games += 1
		else:
			regional_right = regional_right and shown["network"] == homes[fixture.home.id]
	_check(regional_right, "every other game is on the home team's network")
	_check(weeks.values().max() == networks["per_week"], "the number of prime time games in a week is right: %s" % weeks)
	_check(prime_teams.values().max() == 1, "no team is in prime time twice in a week")
	_check(designs.size() == 6, "all six regular season designs are used")
	var again: Array[String] = []
	for fixture in league.fixtures.slice(0, 700):
		again.append(Networks.plan(league, fixture)["network"]["id"])
	_check(_state(league) == before and [league.rng.state, league.luck.state] == luck, "choosing changes nothing in the league, not even its luck")

	var copy := _copy(league)
	var same := true
	for i in 700:
		same = same and Networks.plan(copy, copy.fixtures[i])["network"]["id"] == again[i]
	_check(same, "a loaded save has the same games on the same networks")
	# The rest of this week stays as it was when some of its games are over.
	var week := league.day / Networks.WEEK + 1
	league.sim_until(week * Networks.WEEK)
	var start := Networks.prime_time(league, week, networks).keys()
	league.sim_until(week * Networks.WEEK + 5)
	_check(not start.is_empty() and Networks.prime_time(league, week, networks).keys() == start, "results during a week don't move its prime time games")

	# Good, close games come first.
	var records := {}
	for team in league.teams:
		records[team] = [2.5, 5.0]
	var fixture := league.fixtures[0]
	records[fixture.home] = [8.0, 10.0]
	records[fixture.away] = [8.0, 10.0]
	var strong := Networks._appeal(league, fixture, records)
	records[fixture.away] = [1.0, 10.0]
	_check(strong > Networks._appeal(league, fixture, records) + 0.5, "two strong teams make a better prime time game than a mismatch")


func _test_playoffs() -> void:
	var family: Array = Networks.read(LeagueLoader.DEFAULT_PACK)["playoffs"][0]["design"]
	for rounds: int in [1, 2, 3, 4, 5, 6]:
		var used: Array[String] = []
		for index in rounds:
			used.append(Networks.design_for_round(family, index, rounds))
		_check(used[-1] == "bsn_crown" and used[0] == family[maxi(4 - rounds, 0)], "%d rounds: %s" % [rounds, ", ".join(used)])
	for size: int in [8, 32]:
		var league := _league_of(size, 4)
		_play_until(league, league.year, League.PLAYOFFS)
		var rounds := {}
		var right := true
		var words := {}
		while league.phase == League.PLAYOFFS and league.has_games_left():
			for fixture in league.fixtures:
				if fixture.day == league.day and fixture.is_playoff() and fixture.result == null:
					var shown := Networks.plan(league, fixture)
					rounds[shown["round"]] = shown["design"]
					right = right and shown["network"]["id"] == "bsn" and fixture.home in shown["teams"] and fixture.away in shown["teams"]
					right = right and shown["game"] == shown["wins"][0] + shown["wins"][1] + 1 and shown["wins"].max() <= int(shown["best_of"]) / 2
					words[Networks.series_text(shown)] = true
			league.sim_day()
		_check(right, "%d teams: every playoff game is on BSN with the right series" % size)
		_check(rounds.size() == league.playoffs.round_count() and rounds.values()[-1] == "bsn_crown", "%d teams: %s" % [size, rounds])
		_check(words.size() > 3, "the series are told: %s" % ", ".join(words.keys().slice(0, 6)))
	var league := _new_league()
	var shown := {"network": Networks.read(league.pack)["playoffs"][0], "best_of": 7, "game": 6, "teams": [league.teams[0], league.teams[1]], "wins": [3, 2], "round": "Final", "is_final": true}
	_check(Networks.series_text(shown, league.teams[0]) == league.teams[0].id + " wins 4-2", "the last game ends the series")
	_check(Networks.series_text(shown, league.teams[1]) == "Series tied 3-3", "or ties it")
	_check(Networks.round_text(shown) == "BonsterCup Final", "the final has its own name")
	_test_event_ice()
	shown["best_of"] = 1
	_check(Networks.series_text(shown) == "", "a single game has no series to tell")


## The playoffs and the final each have art on the ice, and other games have none.
func _test_event_ice() -> void:
	var league := LeagueLoader.new().load_pack(LeagueLoader.DEFAULT_PACK, 3)
	var shown := {"network": Networks.read(league.pack)["playoffs"][0], "round": "First round", "is_final": false}
	var early := EventIce.picture(shown)
	shown["is_final"] = true
	var last := EventIce.picture(shown)
	_check(early != null and last != null and early != last, "the playoffs and the final have their own art on the ice")
	_check(EventIce.picture(Networks.usual()) == null and EventIce.middle(Networks.usual(), league.teams[0]) == null, "other games have no playoff art on the ice")
	var made := 0
	for team in league.teams:
		var middle := EventIce.middle(shown, team)
		made += 1 if middle and middle.get_size() == Vector2(1536, 1536) else 0
	_check(made == league.teams.size(), "every team has its logo on the cup at centre ice")
	shown["network"] = (shown["network"] as Dictionary).duplicate()
	shown["network"]["final"] = ""
	_check(EventIce.picture(shown) == null and EventIce.middle(shown, league.teams[0]) != null, "a league without a name for its final is no problem")


func _test_colors() -> void:
	var league := _new_league()
	UiKit.make_theme()
	var unreadable: Array[String] = []
	var alike: Array[String] = []
	var teams := league.teams.duplicate()
	for pair: Array in [["#000000", "#000000"], ["#ffffff", "#ffffff"], ["#ffff00", "#ffff00"], ["#ff0000", "#ff0000"], ["#808080", "#7f7f80"]]:
		var odd := Team.new()
		odd.id = pair[0]
		odd.primary = Color(pair[0])
		odd.secondary = Color(pair[1])
		teams.append(odd)
	for home: Team in teams:
		for away: Team in teams:
			if home == away:
				continue
			var looks := Scorebug.team_looks(home, away)
			for look in looks:
				if minf(Palette.contrast(look["ink"], look["fill"]), Palette.contrast(look["ink"], look["deep"])) < 3.0:
					unreadable.append("%s-%s" % [home.id, away.id])
			if Scorebug.distance(looks[0]["fill"], looks[1]["fill"]) < Scorebug.ALIKE:
				alike.append("%s-%s" % [home.id, away.id])
	_check(unreadable.is_empty(), "team names can be read in all %d pairings %s" % [teams.size() * (teams.size() - 1), unreadable.slice(0, 5)])
	_check(alike.is_empty(), "both teams can be told apart in all of them %s" % [alike.slice(0, 5)])
	for role in Networks.ROLES:
		for network: Dictionary in Networks.read(league.pack)[role]:
			_check(Palette.contrast(network["colors"]["ink"], network["colors"]["dark"]) >= 4.5 and NetworkMark.of(network, 40).get_width() > 20, "%s has a logo and readable colors" % network["name"])


## Every state a match can show.
func _states() -> Dictionary:
	var states := {}
	for name: String in ["start", "power play", "5 on 3 and empty net", "4 on 4", "big numbers", "overtime", "period over", "shootout", "final", "final in overtime", "both nets empty"]:
		states[name] = BugState.new()
	states["power play"].power = 0
	states["power play"].strength = "5 ON 4"
	states["power play"].time_left = "1:43"
	states["5 on 3 and empty net"].power = 1
	states["5 on 3 and empty net"].strength = "5 ON 3"
	states["5 on 3 and empty net"].time_left = "0:09"
	states["5 on 3 and empty net"].empty.assign([true, true])
	states["4 on 4"].strength = "4 ON 4"
	states["4 on 4"].time_left = "0:20"
	states["big numbers"].goals.assign([12, 10])
	states["big numbers"].shots.assign([104, 58])
	states["overtime"].period = "3OT"
	states["overtime"].clock = "9.9"
	states["period over"].clock = "END"
	states["shootout"].clock = "SHOOTOUT"
	states["shootout"].period = ""
	states["final"].clock = "FINAL"
	states["final"].period = ""
	states["final"].finished = true
	states["final"].winner = 1
	states["final in overtime"].clock = "FINAL"
	states["final in overtime"].period = "OT"
	states["final in overtime"].finished = true
	states["final in overtime"].winner = 0
	states["both nets empty"].empty.assign([true, true])
	return states


func _test_states() -> void:
	_check(BugState.clock_text(1200.0) == "20:00" and BugState.clock_text(61.2) == "1:02" and BugState.clock_text(48.65) == "48.7" and BugState.clock_text(0.0) == "0.0", "the clock is written like on TV")
	var league := _new_league()
	var networks := Networks.read(league.pack)
	var places := {}
	for design in Networks.DESIGNS:
		var role := "playoffs" if design.begins_with("bsn") else ("prime_time" if design in ["stack", "ring"] else "regional")
		# Any design works for any network, with or without a series.
		for with_series: bool in [false, true]:
			var shown := {"network": networks[role][0], "design": design}
			if with_series:
				shown.merge({"round": "Final", "is_final": true, "game": 7, "best_of": 7, "teams": [league.teams[0], league.teams[1]], "wins": [3, 3]})
			var bug := Scorebug.create(shown, league.teams[0], league.teams[1])
			root.add_child(bug)
			await process_frame
			var painted := [0]
			bug.draw.connect(func() -> void: painted[0] += 1)
			var states := _states()
			for name: String in states:
				bug.show_state(states[name])
				await process_frame
			_check(painted[0] >= states.size() - 1, "%s%s paints every state (%d)" % [design, " with a series" if with_series else "", painted[0]])
			bug.advance(Scorebug.GOAL_TIME, 1.0)
			await process_frame
			await process_frame
			painted[0] = 0
			for i in 5:
				bug.show_state(states["both nets empty"])
				bug.advance(0.016, 1.0)
				await process_frame
			_check(painted[0] == 0, "%s rests while nothing changes" % design)
			bug.tell("GOAL! Someone (Someone Else, And Another)")
			bug.celebrate(1)
			for i in 40:
				bug.advance(0.1, 1.0)
				await process_frame
			_check(painted[0] >= 30 and not bug.is_goal(), "%s celebrates a goal, and stops" % design)
			var area := Rect2(bug.origin(), bug.box)
			_check(Rect2(Vector2.ZERO, bug.size).encloses(area), "%s is inside the picture: %s" % [design, area])
			places[design] = [bug.place, bug.box]
			bug.queue_free()
	_check(places.values().size() == 10, "there are ten designs")
