extends "res://tests/test_base.gd"
## A whole year from preseason to preseason: season, conference tournaments, Bon May Madness, the portal and the summer.
## godot --headless --path . --script res://tests/test_season.gd -- [seed]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var league := _new_league(int(args[0]) if args.size() > 0 else 1)
	league.take_over(league.teams[60])
	Recruiting.fill_board(league)
	league.start_season()
	var openers := league.fixtures.filter(func(fixture: Fixture) -> bool: return fixture.day == league.fixtures[0].day).size()
	_check(league.date_text(0, true).contains("2026") and openers > 0, "the season opens on %s" % league.date_text(0, true))
	while league.day < 40:
		league.advance()
	var copy := _copy(league)
	for i in 8:
		league.advance()
		copy.advance()
	_check(_state(copy) == _state(league), "a loaded save goes on in the same way %s" % _difference(_state(copy), _state(league)))
	while league.phase == League.SEASON:
		league.advance()
	var won := 0
	var lost := 0
	for team in league.teams:
		won += team.wins
		lost += team.losses
	_check(won == lost and won == league.fixtures.filter(func(fixture: Fixture) -> bool: return fixture.kind in [Fixture.Kind.REGULAR, Fixture.Kind.CONFERENCE]).size(), "every game has a winner and a loser")
	_check(league.teams.filter(func(team: Team) -> bool: return team.rank > 0).size() == 25, "a Top 25")
	while league.phase == League.CONFERENCE_WEEK:
		league.advance()
	_check(league.conference_brackets.size() == 32 and league.conference_brackets.values().all(func(bracket: Bracket) -> bool: return bracket.champion != ""), "32 conference champions")
	_madness(league)
	_summer(league)
	_finish()


func _madness(league: League) -> void:
	var national := league.national
	_check(national.extra.size() == 4 and national.rounds.size() == 6, "four bubble games and six rounds")
	var teams := {}
	for game: Dictionary in national.extra + national.rounds[0]:
		for key: String in ["a", "b"]:
			if game[key] != "":
				teams[game[key]] = true
	_check(national.rounds[0].size() == 32 and teams.size() == 68, "64 places, and eight teams play for the last four")
	_check(league.conference_brackets.values().all(func(bracket: Bracket) -> bool: return teams.has(bracket.champion)), "every conference champion is in")
	while league.phase == League.PLAYOFFS:
		league.advance()
	var games := league.fixtures.filter(func(fixture: Fixture) -> bool: return fixture.kind == Fixture.Kind.TOURNAMENT)
	_check(games.size() == 67, "67 games were played")
	var special: Array = games.filter(func(fixture: Fixture) -> bool: return fixture.event != "")
	_check(special.size() == 1 and special[0].day == league.day_of("05-09") and special[0].event.contains("Birthday"), "%s was on May 9" % (special[0].event if special else "nothing"))
	_check(games.all(func(fixture: Fixture) -> bool: return fixture.neutral and league.day_of("05-01") <= fixture.day and fixture.day <= league.day_of("05-18")), "all of it in May, on neutral floors")
	_check(national.champion != "" and league.history.size() == 1 and league.history[0]["champion_id"] == national.champion, "%s is the champion" % league.team_by_id(national.champion).school)
	_check(league.news.any(func(entry: Dictionary) -> bool: return str(entry["text"]).contains("Golden Ladder")), "and climbs the Golden Ladder")


func _summer(league: League) -> void:
	var heights := {}
	var faces := {}
	for team in league.teams:
		for player in team.roster:
			heights[player.id] = player.height
			faces[player.id] = [player.looks["hair_style"], player.looks["face"], player.looks["skin"]]
	while league.phase != League.PRESEASON:
		league.advance()
	_check(league.year == 2027 and league.day == 0 and league.national == null, "the next season is ready")
	var broken := _broken_rules(league)
	_check(broken.is_empty(), "nothing is wrong with the rosters %s" % [broken.slice(0, 5)])
	var stayed := 0
	var grew := 0
	var shrank := 0
	var haircuts := 0
	var others := 0
	var freaks := 0
	var freshmen := 0
	for team in league.teams:
		for player in team.roster:
			freshmen += int(player.year == 1 and not player.redshirted)
			freaks += int(player.freak != "" and player.year == 1)
			if heights.has(player.id):
				stayed += 1
				grew += int(player.height > heights[player.id])
				shrank += int(player.height < heights[player.id])
				haircuts += int(player.looks["hair_style"] != faces[player.id][0])
				others += int(player.looks["face"] != faces[player.id][1] or player.looks["skin"] != faces[player.id][2])
	_check(freshmen > 700 and stayed > 2000, "%d freshmen came and %d players stayed" % [freshmen, stayed])
	_check(shrank == 0 and grew > stayed * 0.08 and grew < stayed * 0.30, "%d players grew over the summer" % grew)
	_check(freaks >= 6 and freaks <= 35, "%d freak athletes in the class" % freaks)
	_check(haircuts > stayed * 0.07 and haircuts < stayed * 0.25 and others == 0, "%d have a new haircut on the same head" % haircuts)
	_check(_state(_copy(league)) == _state(league), "a save from the second year loads the same")
	_check(league.fixtures.size() > 4000 and league.fixtures.all(func(fixture: Fixture) -> bool: return fixture.result == null), "with a new schedule")
