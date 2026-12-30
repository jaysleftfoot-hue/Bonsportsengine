extends "res://tests/test_base.gd"
## Checks sending players to other leagues and getting them back. Run from the project folder with:
##   godot --headless --path . --script res://tests/loan_tests.gd

const PACK := "user://test_loan_pack"


func _initialize() -> void:
	_test_send_and_play()
	_test_refusals()
	_test_recall()
	_test_short_bench()
	_test_exploits()
	_test_outlook()
	_test_season_end()
	_test_leaving()
	_test_saves()
	_test_nothing_changes()
	_test_other_packs()
	_test_saves_all_year()
	_test_computer_teams()
	_test_recall_by_computer()
	_test_setting()
	await _test_page()
	await _test_setting_on_screen()
	_finish()


## A league with a user team on its opening day.
func _ready_league(league_seed: int, rules := {}) -> League:
	var league := _league_of(8, league_seed, rules)
	league.user_team = league.teams[0]
	SeasonCycle.let_assistant_handle(league)
	SeasonCycle.advance(league)
	league.world.sync(league)
	return league


## A prospect of the user's who isn't on the farm because of his age, with a contract for years.
func _add_prospect(league: League, position := "LW", age := 19, overall := 55, country := "SWE") -> Player:
	var player := PlayerGenerator.new(league.names, league.world.rng, league.odds).create_replacement(league, position)
	var generator := PlayerGenerator.new(league.names, league.world.rng, league.odds)
	generator._shift_ratings(player, overall)
	player.age = age
	player.potential = maxi(80, player.overall())
	player.scout_error = 0
	player.career.clear()
	player.nationality = country
	player.hometown = "Falun"
	player.salary = int(league.rules["minimum_salary"])
	player.contract_years = 3
	var team := league.user_team
	while team.reserves.size() >= int(league.rules["reserve_max"]):
		Rosters.release(league, team, team.reserves[0])
	Rosters.join(league, team, player, true)
	league.world.sync(league)
	return player


## The first club of a league that has room for him.
func _club_in(league: League, player: Player, id: String) -> WorldTeam:
	for club in league.world.league_by_id(id).teams:
		if Loans.problem(league, league.user_team, player, club) == "":
			return club
	return null


## Every reserve plays where he should, and nobody plays twice.
func _is_tidy(league: League) -> bool:
	var problem := _untidy(league)
	if problem != "":
		print("      ", problem)
	return problem == ""


func _untidy(league: League) -> String:
	var seen := {}
	for world_league in league.world.leagues:
		for club in world_league.teams:
			for player in club.roster:
				if seen.has(player.id) or league.world.club_of(player) != club:
					return "%s plays twice" % player.full_name()
				seen[player.id] = club
	for team in league.teams:
		for player in team.reserves:
			var lender := Loans.club_of(league.world, player)
			if not seen.has(player.id) or (lender and seen[player.id] != lender):
				return "%s, %d, reserve of %s, is at %s and should be at %s" % [player.full_name(), player.age, team.id, seen.get(player.id), lender]
			if lender == null and player.age >= int(league.world.settings["farm_age"]) and seen[player.id] != league.world.farm_of(team):
				return "%s of %s isn't on the farm" % [player.full_name(), team.id]
		for player in team.roster:
			if seen.has(player.id) or Loans.is_away(player):
				return "%s of %s plays elsewhere too" % [player.full_name(), team.id]
	for player in league.free_agents:
		if seen.has(player.id) or Loans.is_away(player):
			return "free agent %s still has a club" % player.full_name()
	return ""


func _test_send_and_play() -> void:
	var league := _ready_league(3)
	var team := league.user_team
	var player := _add_prospect(league)
	var club := _club_in(league, player, "czechia_1")
	_check(club != null and Loans.send(league, team, player, club) == "", "a prospect can be sent to a league in another country")
	_check(player in club.roster and player in team.reserves and league.team_of(player) == team, "he plays there and still belongs to his team")
	_check(player.contract_years == 3 and league.news[-1]["text"].contains(club.full_name()), "with the same contract, and it is in the news")
	league.sim_until(league.day + 60)
	club.count_games()
	var games := int(player.club_stats.get("gp", 0))
	_check(games > 10 and int(player.club_stats.get("g", 0)) + int(player.club_stats.get("a", 0)) > 0, "he plays and collects points there (%s)" % WorldLeague.stat_text(player))
	_check(player in club.roster and Loans.is_away(player) and _is_tidy(league), "and stays there while the season goes on")
	var grown := team.roster.filter(func(one: Player) -> bool: return one.position == "D")
	grown.sort_custom(func(a: Player, b: Player) -> bool: return a.overall() < b.overall())
	var veteran: Player = grown[0]
	for key: String in veteran.ratings:
		veteran.set_rating(key, 58)
	veteran.age = 27
	veteran.injury_days = 0
	var options := LoanOutlook.options(league, team, veteran)
	var abroad := options.filter(func(option: Dictionary) -> bool: return option["club"] != null and option["league"].kind == "top")
	_check(not abroad.is_empty() and Loans.send(league, team, veteran, abroad[0]["club"]) == "" and not veteran in team.roster and veteran in team.reserves, "a player from the active roster can go straight abroad")
	_check(_is_tidy(league) and _broken_rules(league).is_empty(), "and everything is still in order")


func _test_refusals() -> void:
	var league := _ready_league(4)
	var team := league.user_team
	var world := league.world
	var player := _add_prospect(league)
	var says := func(who: Player, id: String, word: String) -> bool:
		var reason := Loans.league_problem(league, who, world.league_by_id(id))
		if not word in reason:
			print("      ", reason)
		return word in reason
	player.age = 21
	_check(says.call(player, "canada_west", "Too old"), "juniors are closed to a 21-year-old")
	player.age = 17
	_check(says.call(player, "sweden_1", "Too young"), "professionals are closed to a 17-year-old")
	player.age = 19
	player.career.assign([{"year": 2025, "team": team.id, "age": 18, "overall": 55, "stats": {"gp": 10}, "playoffs": {}}])
	_check(says.call(player, "usa_college", "already played with professionals"), "college is closed to someone who has been a professional")
	player.career.clear()
	_check(Loans.league_problem(league, player, world.league_by_id("usa_college")) == "", "and open to someone who hasn't")
	for key: String in player.ratings:
		player.set_rating(key, 40)
	_check(says.call(player, "russia_1", "Not good enough"), "a league is closed to someone much too weak")
	for key: String in player.ratings:
		player.set_rating(key, 90)
	_check(says.call(player, "russia_1", "Far too good"), "and to someone much too strong")
	for key: String in player.ratings:
		player.set_rating(key, 55)
	_check(Loans.problem(league, team, player, world.farm_of(team)).contains("from the age of 20"), "the farm team still takes nobody under 20")
	_check(Loans.problem(league, team, player, world.farm_of(league.teams[1])) != "", "another team's farm team takes nobody")
	var club := _club_in(league, player, "germany_1")
	player.injury_days = 5
	_check("hurt" in Loans.send(league, team, player, club), "a hurt player stays")
	player.injury_days = 0
	_check("isn't one of your" in Loans.send(league, league.teams[1], player, club), "nobody can send another team's player")
	# Fill the club up.
	var others: Array[Player] = []
	for other_club in world.league_by_id("germany_1").teams:
		if other_club != club:
			others.append_array(other_club.roster.filter(func(one: Player) -> bool: return one.group() == "F"))
	var guests := 0
	while Loans.imports(world, world.league_by_id("germany_1"), club) < Loans.most_imports(world, world.league_by_id("germany_1")):
		club.roster[guests].nationality = "FIN"
		guests += 1
	_check("Too many imports" in Loans.send(league, team, player, club), "a club takes only so many players from elsewhere")
	player.nationality = "GER"
	_check(Loans.problem(league, team, player, club) == "", "but one from there is no import")
	while club.count_group("F") < 15:
		world.move(others.pop_back(), club)
	_check("Full" in Loans.send(league, team, player, club), "a full club takes nobody")
	var second := _club_in(league, player, "germany_1")
	var moved := 0
	for spare in team.reserves:
		# No forwards, who would fill the club up.
		if spare != player and spare.group() != "F" and moved < Loans.MOST_PER_CLUB:
			world.move(spare, second)
			moved += 1
	_check("take no more from one team" in Loans.club_problem(league, team, player, second), "a club takes only %d from one team" % Loans.MOST_PER_CLUB)
	world.sync(league)
	world.league_by_id("germany_1").round_number = 45
	_check(says.call(player, "germany_1", "Too late"), "nobody new is taken late in the season")
	player.contract_years = 0
	_check("no contract" in Loans.player_problem(league, team, player), "a player without a contract can't go")
	player.contract_years = 1
	league.phase = League.PLAYOFFS
	_check(Loans.player_problem(league, team, player) != "", "nobody goes during the playoffs")


func _test_recall() -> void:
	var league := _ready_league(5)
	var team := league.user_team
	var world := league.world
	var young := _add_prospect(league)
	var grown := _add_prospect(league, "D", 22, 55)
	var first := _club_in(league, young, "sweden_1")
	Loans.send(league, team, young, first)
	_check(Loans.bring_back(league, team, young) == "" and young.loan.is_empty(), "a loan can be undone on the same day as if nothing happened")
	Loans.send(league, team, young, first)
	Loans.send(league, team, grown, _club_in(league, grown, "germany_1"))
	league.sim_until(league.day + 30)
	first.count_games()
	var games := int(young.club_stats["gp"])
	_check(Loans.bring_back(league, team, young) == "" and not Loans.is_away(young) and world.club_of(young) != null and world.club_of(young).parent == "", "a teenager who is brought back plays in a league for his age")
	_check(young.path.any(func(row: Array) -> bool: return row[World.PATH_CLUB] == first.id and int(row[World.PATH_STATS]) == games) or world.club_of(young) == first, "and keeps his numbers from the loan")
	_check("once a season" in Loans.send(league, team, young, _club_in_any(league, young)), "he can't go on loan again this season")
	_check(Loans.send(league, team, grown, world.farm_of(team)) == "" and world.club_of(grown) == world.farm_of(team), "a grown player can go from a loan to the farm team")
	var third := _add_prospect(league, "C", 23, 60)
	Loans.send(league, team, third, _club_in(league, third, "finland_1"))
	league.sim_until(league.day + 5)
	while team.roster.size() >= Rosters.active_limit(league):
		var spare: Player = team.roster.filter(func(one: Player) -> bool: return team.depth(one.position).size() > int(Rosters.MINIMUM[one.position]))[0]
		Rosters.release(league, team, spare)
	_check(Rosters.call_up(league, team, third) == "" and third in team.roster, "a player on loan can be called straight up to the active roster")
	world.sync(league)
	_check(world.club_of(third) == null and not Loans.is_away(third) and Loans.is_used_up(league, third) and _is_tidy(league), "which ends the loan")


## Any club at all, for tests of rules that come before the club matters.
func _club_in_any(league: League, player: Player) -> WorldTeam:
	for club in league.world.league_by_id("latvia_1").teams:
		if not player in club.roster:
			return club
	return null


func _test_short_bench() -> void:
	var league := _ready_league(6)
	var team := league.user_team
	var star := _add_prospect(league, "C", 23, 70)
	var goalie := _add_prospect(league, "G", 23, 70)
	_check(Loans.send(league, team, star, _club_in(league, star, "russia_1")) == "" and Loans.send(league, team, goalie, _club_in(league, goalie, "russia_1")) == "", "two good players go abroad")
	for player in team.roster:
		if player.position in ["C", "G"]:
			player.injury = "Knee injury"
			player.injury_days = 20
	var lineup := team.lineup()
	var dressed: Array = [lineup["goalie"]]
	for unit: Array in lineup["forwards"] + lineup["defense"]:
		dressed.append_array(unit)
	_check(not star in dressed and not goalie in dressed and not dressed.has(null), "someone on loan doesn't play for his team, even when it is short")
	league.world.auto_call_ups = true
	league.world._call_up_and_send_down(league)
	_check(star in team.reserves and goalie in team.reserves, "and isn't called up by itself")
	SeasonCycle.let_assistant_handle(league)
	Rosters.prepare(league, team)
	_check(star in team.reserves and Loans.is_away(star), "the assistant leaves him there too")
	_check(team.roster.filter(func(one: Player) -> bool: return one.position == "C").size() >= league.quota("C"), "and fills the lines with others")
	var fixture := league.next_fixture(team)
	league.sim_until(fixture.day)
	var luck := 77
	var watched := league.play_with(fixture, luck, true)
	var simmed := league.play_with(fixture, luck, false)
	_check(watched.goals == simmed.goals and str(watched.box) == str(simmed.box) and not watched.box.has(star.id), "a watched and a simulated game are the same with players on loan")


func _test_exploits() -> void:
	var league := _ready_league(7)
	var team := league.user_team
	var player := _add_prospect(league, "D", 24, 62)
	player.salary = 5_000_000
	var club := _club_in(league, player, "sweden_1")
	var before := league.payroll(team)
	Loans.send(league, team, player, club)
	_check(league.payroll(team) == before and before >= 5_000_000 - league.reserve_relief(), "a loan saves no more cap space than the reserves do")
	league.sim_until(league.day + 3)
	league.rules["salary_cap"] = league.payroll(team) + 100
	league.cap_grace_year = 0
	while team.roster.size() >= Rosters.active_limit(league):
		team.reserves.append(team.roster.pop_back())
	_check("cap space" in Rosters.call_up(league, team, player) and Loans.is_away(player), "coming back to the active roster needs the cap space")
	league.rules["salary_cap"] = 900_000_000
	while team.reserves.size() > int(league.rules["reserve_max"]):
		Rosters.release(league, team, team.reserves.filter(func(one: Player) -> bool: return one != player)[0])
	while team.reserves.size() < int(league.rules["reserve_max"]):
		_add_prospect(league, "LW", 22, 57)
	_check(player in team.reserves and Loans.is_away(player), "players on loan count for the reserve limit")
	var spare: Player = team.roster.filter(func(one: Player) -> bool: return team.depth(one.position).size() > int(Rosters.MINIMUM[one.position]) and one.is_healthy())[0]
	for key: String in spare.ratings:
		spare.set_rating(key, 58)
	_check("reserves are full" in Loans.send(league, team, spare, league.world.league_by_id("czechia_1").teams[0]) and spare in team.roster, "so nobody can be hidden abroad when they are full")
	# Development: no choice of clubs beats the limit that a full season anywhere has.
	var most := 0.0
	var farm_only := 0.0
	for overall: int in [36, 42, 48, 54, 60, 66]:
		var one: Player = _add_prospect(league, "LW", 19, overall) if team.reserves.size() < 27 else _swap_in(league, overall)
		for option in LoanOutlook.options(league, team, one):
			if option["club"]:
				most = maxf(most, LoanOutlook.learning(league, one, option["club"]))
		farm_only = maxf(farm_only, LoanOutlook.learning_from(league, one, {}, int(league.rules["games_per_team"])))
	_check(most > 1.0 and most <= farm_only + 0.0001 and most <= 1.17, "no loan teaches more than a full season at the right level ever did (%.2f at most)" % most)


func _swap_in(league: League, overall: int) -> Player:
	var team := league.user_team
	Rosters.release(league, team, team.reserves.filter(func(one: Player) -> bool: return not Loans.is_away(one))[0])
	return _add_prospect(league, "LW", 19, overall)


func _test_outlook() -> void:
	var league := _ready_league(8)
	var team := league.user_team
	var players: Array[Player] = [_add_prospect(league, "LW", 19, 54), _add_prospect(league, "D", 21, 50), _add_prospect(league, "G", 21, 56), _add_prospect(league, "C", 19, 45)]
	var expected := {}
	var places := {}
	for player in players:
		var options := LoanOutlook.options(league, team, player)
		_check(options.size() == league.world.leagues.size() and options.all(func(option: Dictionary) -> bool: return (option["club"] != null) == (option["problem"] == "")), "every league is offered or says why not")
		var best: Dictionary = options.filter(func(option: Dictionary) -> bool: return option["club"] != null and option["league"].kind != "farm")[0]
		_check(Loans.send(league, team, player, best["club"]) == "", "the suggested club takes him")
		expected[player] = LoanOutlook.learning(league, player, best["club"])
		places[player] = LoanOutlook.role(player, best["club"])
	_play_until(league, 2026, League.DRAFT)
	var off := 0.0
	for player in players:
		var real := _learned(league, player)
		print("      %s %d: %s, expected %.3f and got %.3f" % [player.position, player.overall(), places[player], expected[player], real])
		off = maxf(off, absf(real - float(expected[player])))
	_check(off < 0.05, "what the page promises for his development is what he gets")
	# Playing in a league that tests him against sitting in one that doesn't.
	var world := league.world
	var one := players[0]
	var better := LoanOutlook.learning_from(league, one, {world.league_by_id("czechia_1").teams[0].id: 52.0})
	var worse := LoanOutlook.learning_from(league, one, {world.league_by_id("latvia_2").teams[0].id: 36.0})
	var idle := LoanOutlook.learning_from(league, one, {})
	_check(better > worse and worse > idle, "a level that tests him helps, an easy one less, and not playing hurts (%.2f, %.2f, %.2f)" % [better, worse, idle])
	league = _new_league(1)
	world = league.world
	var words := world.leagues.map(func(world_league: WorldLeague) -> String: return LeagueStanding.words(league, world_league))
	_check(words.has("Strong pro league") and (words.has("Small pro league") or words.has("Modest pro league")) and LeagueStanding.place(league, world.league_by_id("russia_1")) == 1, "leagues have a standing in words %s" % [words])


## What the game itself makes of the season that just ended. It looks at the year before.
func _learned(league: League, player: Player) -> float:
	league.year += 1
	var speed := league.world.learning(league, player)
	league.year -= 1
	return speed


func _test_season_end() -> void:
	var league := _ready_league(9)
	var team := league.user_team
	var young := _add_prospect(league, "LW", 19, 56)
	var grown := _add_prospect(league, "D", 22, 56)
	var last_year := _add_prospect(league, "C", 23, 57)
	last_year.contract_years = 1
	var clubs := {}
	for player: Player in [young, grown, last_year]:
		clubs[player] = _club_in(league, player, "germany_1")
		Loans.send(league, team, player, clubs[player])
	_play_until(league, 2026, League.DRAFT)
	_check([young, grown, last_year].all(func(player: Player) -> bool: return player.loan.is_empty()), "loans end with the season")
	_check(int(young.path[-1][World.PATH_STATS]) > 40 and young.path[-1][World.PATH_CLUB] == clubs[young].id, "the season there is in his record")
	_check(league.news.any(func(entry: Dictionary) -> bool: return entry["text"].begins_with("The loan of %s" % grown.full_name()) and "GP" in entry["text"]), "and in the news")
	league.world.sync(league)
	_check(league.world.club_of(grown) == league.world.farm_of(team) and last_year.contract_years == 0, "contracts run out as usual")
	_check(int(grown.path[-1][World.PATH_STATS]) > 40, "and nothing is lost on the way home")
	while league.phase != League.FREE_AGENCY:
		if league.phase == League.DRAFT:
			league.draft.run(league, true)
		SeasonCycle.advance(league)
	_check(last_year in league.free_agents, "a player whose contract ended is a free agent")
	_play_until(league, 2027, League.PRESEASON)
	league.world.sync(league)
	_check(_is_tidy(league), "everyone has a place in the new year")
	var again := young if league.team_of(young) == team else grown
	if again in team.reserves and again.is_healthy() and league.team_of(again) == team:
		_check(not Loans.is_used_up(league, again), "and can go on loan again")
	for year in 2:
		for player in team.reserves.duplicate():
			for option in LoanOutlook.options(league, team, player):
				if option["club"] and option["league"].kind != "farm":
					Loans.send(league, team, player, option["club"])
					break
		var problems := _broken_rules(league)
		_play_until(league, 2028 + year, League.PRESEASON)
		problems.append_array(_broken_rules(league))
		league.world.sync(league)
		_check(problems.is_empty() and _is_tidy(league), "with all reserves on loan, a whole year goes well")


func _test_leaving() -> void:
	var league := _ready_league(10)
	var team := league.user_team
	var other := league.teams[1]
	var traded := _add_prospect(league, "LW", 22, 57)
	var released := _add_prospect(league, "D", 22, 57)
	for player: Player in [traded, released]:
		Loans.send(league, team, player, _club_in(league, player, "germany_1"))
	league.sim_until(league.day + 4)
	var offer := TradeOffer.new(team, other)
	offer.assets[0].append(traded)
	while other.reserves.size() >= int(league.rules["reserve_max"]) - 1:
		Rosters.release(league, other, other.reserves[0])
	Trades.complete(league, offer)
	league.world.sync(league)
	_check(league.team_of(traded) == other and not Loans.is_away(traded) and (traded in other.roster or league.world.club_of(traded) == league.world.farm_of(other)), "a trade ends the loan")
	_check(Loans.is_used_up(league, traded), "and doesn't give him a second one this season")
	Rosters.release(league, team, released)
	var loaded := _copy(league)
	_check(_state(loaded) == _state(league) and loaded.player_by_id(released.id) in loaded.free_agents and loaded.free_agents.filter(func(one: Player) -> bool: return one.id == released.id).size() == 1, "a save right after a release has him once")
	league.world.sync(league)
	_check(released in league.free_agents and league.world.club_of(released) == null and _is_tidy(league), "so does a release")
	var retiring := _add_prospect(league, "C", 23, 57)
	var last_club := _club_in(league, retiring, "germany_1")
	Loans.send(league, team, retiring, last_club)
	_play_until(league, 2026, League.PLAYOFFS)
	while not league.playoffs.is_over():
		league.sim_day()
	retiring.age = 43
	SeasonCycle.advance(league)
	_check(league.team_of(retiring) == null and retiring.loan.is_empty(), "someone can retire after a loan")
	_check(not retiring in last_club.roster and league.world.club_of(retiring) == null, "and leaves the club he was with")


func _test_saves() -> void:
	var league := _ready_league(11)
	var team := league.user_team
	var player := _add_prospect(league, "LW", 19, 56)
	var back := _add_prospect(league, "D", 21, 56)
	var club := _club_in(league, player, "switzerland_1")
	Loans.send(league, team, player, club)
	Loans.send(league, team, back, _club_in(league, back, "germany_1"))
	league.sim_until(league.day + 10)
	Loans.bring_back(league, team, back)
	var copy := _copy(league)
	_check(_state(copy) == _state(league), "a loaded save is the same as the league")
	var same := copy.player_by_id(player.id)
	_check(Loans.club_of(copy.world, same).id == club.id and copy.world.club_of(same).id == club.id and same in copy.user_team.reserves, "and the loan is still on")
	_check(Loans.is_used_up(copy, copy.player_by_id(back.id)), "and it remembers who has been out")
	for one: League in [league, copy]:
		one.sim_until(one.day + 20)
	_check(_state(copy) == _state(league), "and both go on the same way")
	Loans.bring_back(copy, copy.user_team, same)
	_check(_is_tidy(copy), "a loan can be ended after loading")
	# Saves from before there were loans have nothing about them.
	var data: Dictionary = JSON.parse_string(JSON.stringify(_ready_league(12).to_dict(), "", true, true))
	_check(not "\"loan\"" in JSON.stringify(data), "without loans, saves look like they always did")
	var old := League.from_dict(data)
	old.user_team = old.teams[0]
	var newcomer := _add_prospect(old)
	_check(old.teams.all(func(one: Team) -> bool: return one.everyone().all(func(who: Player) -> bool: return who.loan.is_empty())) and Loans.send(old, old.user_team, newcomer, _club_in(old, newcomer, "germany_1")) == "", "an old save loads and can use them")
	data.erase("world")
	data["version"] = 2
	var older := League.from_dict(data)
	World.add_to_old_league(older)
	older.user_team = older.teams[0]
	newcomer = _add_prospect(older)
	_check(Loans.send(older, older.user_team, newcomer, _club_in(older, newcomer, "germany_1")) == "" and _is_tidy(older), "so can one from before there were other leagues")


func _test_nothing_changes() -> void:
	var plain := _ready_league(13)
	var asked := _ready_league(13)
	var used := _ready_league(13)
	for step in 6:
		for player in asked.user_team.everyone():
			LoanOutlook.options(asked, asked.user_team, player)
		plain.sim_until(plain.day + 5)
		asked.sim_until(asked.day + 5)
	_check(_state(plain) == _state(asked), "looking at the choices changes nothing")
	var luck := used.rng.state
	for player in used.user_team.reserves.duplicate():
		for option in LoanOutlook.options(used, used.user_team, player):
			if option["club"]:
				Loans.send(used, used.user_team, player, option["club"])
	_check(used.rng.state == luck, "sending players uses none of the main league's luck")


func _test_other_packs() -> void:
	var data := LeagueLoader.new().read_pack(LeagueLoader.DEFAULT_PACK)
	data["teams"] = data["teams"].slice(0, 4)
	_clean(PACK)
	DirAccess.make_dir_recursive_absolute(PACK + "/world/leagues")
	var beer := {"name": "Beer League", "country": "GER", "kind": "top", "ages": [18, 45], "level": 55, "games": 30, "imports": 0.5, "teams": []}
	for code: String in ["AAA", "BBB", "CCC", "DDD", "EEE", "FFF", "GGG", "HHH", "III", "JJJ"]:
		beer["teams"].append({"id": code, "city": "Town " + code, "name": "Mugs"})
	_write(PACK + "/league.json", data)
	_write(PACK + "/world/settings.json", {"default_leagues": false})
	_write(PACK + "/world/leagues/beer.json", beer)
	_write(PACK + "/world/leagues/kids.json", beer.merged({"name": "Kids League", "kind": "junior", "ages": [15, 20], "level": 40}, true))
	var loader := LeagueLoader.new()
	var league := loader.load_pack(PACK, 7)
	if league == null:
		print("      ", loader.error)
	league.user_team = league.teams[0]
	SeasonCycle.let_assistant_handle(league)
	SeasonCycle.advance(league)
	var player := _add_prospect(league, "LW", 21, 55, "GER")
	var club := _club_in(league, player, "beer")
	if club == null:
		print("      ", Loans.problem(league, league.user_team, player, league.world.league_by_id("beer").teams[0]), league.world.leagues.map(func(one: WorldLeague) -> String: return one.id))
	_check(club != null and Loans.send(league, league.user_team, player, club) == "", "a pack's own leagues take players, without a farm league too")
	league.sim_until(league.day + 20)
	_check(Loans.bring_back(league, league.user_team, player) == "" and _is_tidy_without_farm(league, player), "and give them back")
	_check(LeagueStanding.words(league, league.world.league_by_id("beer")) != "", "and have a standing")
	_play_until(league, 2027, League.SEASON)
	_write(PACK + "/world/settings.json", {"enabled": false})
	var alone := LeagueLoader.new().load_pack(PACK, 7)
	alone.user_team = alone.teams[0]
	_check(Loans.player_problem(alone, alone.teams[0], alone.teams[0].roster[0]) != "" and Loans.bring_back(alone, alone.teams[0], alone.teams[0].roster[0]) != "", "a pack without other leagues has no loans")
	_play_until(alone, 2027, League.SEASON)
	_check(_broken_rules(alone).is_empty(), "and plays on")
	_clean(PACK)


func _is_tidy_without_farm(league: League, player: Player) -> bool:
	return player in league.user_team.reserves and not Loans.is_away(player) and league.world.club_of(player) != null


func _write(path: String, content: Variant) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(content))
	file.close()


func _clean(folder: String) -> void:
	if not DirAccess.dir_exists_absolute(folder):
		return
	for inside in DirAccess.get_directories_at(folder):
		_clean(folder.path_join(inside))
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)


## The page itself: it opens for everyone, and its button does what it says.
func _test_page() -> void:
	var league := _ready_league(14)
	UiKit.make_theme(league.user_team)
	var player := _add_prospect(league, "LW", 19, 55)
	var page := LoanPage.new()
	page.league = league
	page.size = Vector2(1250, 560)
	root.add_child(page)
	await process_frame
	for who: Player in league.user_team.everyone():
		page.open(who)
		page.refresh()
	page.open(player)
	page.refresh()
	_check(page._club != null and not page._send.disabled and page._open_leagues.shown_data().size() + page._closed_leagues._rows.size() == league.world.leagues.size(), "the page lists every league and picks one")
	var club := page._club
	page._on_send()
	_check(player in club.roster, "its button sends him")
	page.refresh()
	_check(page._back.visible and "on loan" in page._now.text, "and then it offers to bring him back")
	page._on_back()
	_check(not Loans.is_away(player), "which works too")
	page.queue_free()


## Saves with players on loan in every part of the year.
func _test_saves_all_year() -> void:
	var league := _ready_league(15)
	LoanMarket.set_on(league, true)
	var team := league.user_team
	var young := _add_prospect(league, "LW", 19, 56)
	var grown := _add_prospect(league, "D", 21, 56)
	Loans.send(league, team, young, _club_in(league, young, "switzerland_1"))
	Loans.send(league, team, grown, _club_in(league, grown, "germany_1"))
	var copies := {}
	_play_until(league, 2026, League.PLAYOFFS)
	league.sim_until(league.day + 3)
	_check(Loans.is_away(young) and Loans.is_away(grown), "loans go on during the playoffs")
	copies["the playoffs"] = _copy(league)
	_check(_state(copies["the playoffs"]) == _state(league) and Loans.is_away((copies["the playoffs"] as League).player_by_id(young.id)), "a save from the playoffs keeps them")
	for part: Array in [[League.DRAFT, "the draft"], [League.RESIGNING, "re-signing"], [League.FREE_AGENCY, "free agency"]]:
		_play_until(league, 2026, part[0])
		if part[0] == League.FREE_AGENCY:
			# The assistant has to do the same here as for the copies.
			_step(league)
			_step(league)
		copies[part[1]] = _copy(league)
		_check(_state(copies[part[1]]) == _state(league), "a save from %s is the same as the league" % part[1])
	_play_until(league, 2027, League.PRESEASON)
	var expected := _state(league)
	for part: String in copies:
		_play_until(copies[part], 2027, League.PRESEASON)
		_check(_state(copies[part]) == expected, "and one from %s plays out the same" % part)
	SeasonCycle.let_assistant_handle(league)
	league.world.sync(league)
	var again := _add_prospect(league, "C", 20, 57)
	var club := _club_in(league, again, "finland_1")
	Loans.send(league, team, again, club)
	var copy := _copy(league)
	_check(league.phase == League.PRESEASON and Loans.is_away(again) and _state(copy) == _state(league), "a save from training camp keeps a loan")
	for one: League in [league, copy]:
		SeasonCycle.advance(one)
		one.sim_until(60)
	_check(_state(copy) == _state(league) and copy.world.club_of(copy.player_by_id(again.id)).id == club.id, "and plays out the same")


func _away_by_team(league: League) -> Dictionary:
	var away := {}
	for team in league.teams:
		var players := team.everyone().filter(Loans.is_away)
		if not players.is_empty():
			away[team] = players
	return away


func _test_computer_teams() -> void:
	var league := _new_league(2)
	league.user_team = league.teams[3]
	SeasonCycle.let_assistant_handle(league)
	SeasonCycle.advance(league)
	LoanMarket.set_on(league, false)
	league.sim_until(40)
	_check(not LoanMarket.is_on(league) and _away_by_team(league).is_empty(), "computer teams loan nobody when it is off")
	LoanMarket.set_on(league, true)
	var seen := {}
	var fair := true
	var luck_before := league.rng.state
	for i in league.teams.size():
		LoanMarket._look_around(league, league.teams[i]) if league.teams[i] != league.user_team else null
	_check(league.rng.state == luck_before, "looking for clubs uses none of the main league's luck")
	while league.day < 100:
		league.sim_until(league.day + 1)
		for team: Team in _away_by_team(league):
			for player: Player in _away_by_team(league)[team]:
				var club := Loans.club_of(league.world, player)
				var world_league := league.world.league_of(club)
				if not seen.has(player):
					seen[player] = club
					fair = fair and Loans.league_problem(league, player, world_league) == "" and club.count_group(player.group()) <= int(league.world.settings["team_size"][player.group()]) + int(Loans.SPARE_PLACES[player.group()]) \
						and player.age <= LoanMarket.OLDEST and (league.world.is_home(player, world_league) or Loans.imports(league.world, world_league, club) <= Loans.most_imports(league.world, world_league))
	var away := _away_by_team(league)
	_check(seen.size() >= 5 and seen.size() <= 62 and away.size() < 31, "it is some teams and some prospects (%d players of %d teams)" % [seen.size(), away.size()])
	_check(fair, "by the same rules as the GM's loans")
	_check(not away.has(league.user_team), "nobody of the user's goes without him")
	var clubs := {}
	for players: Array in away.values():
		for player: Player in players:
			clubs[Loans.club_of(league.world, player)] = true
	_check(clubs.size() == away.values().reduce(func(sum: int, players: Array) -> int: return sum + players.size(), 0), "each to a club of his own")
	_check(away.values().all(func(players: Array) -> bool: return players.size() <= LoanMarket.MOST_AWAY), "and never more than %d of one team" % LoanMarket.MOST_AWAY)
	var told := league.news.filter(func(entry: Dictionary) -> bool: return " on loan to " in entry["text"]).size()
	_check(told < seen.size() * 0.7, "only the best make the news (%d of %d)" % [told, seen.size()])
	_check(_is_tidy(league) and _broken_rules(league).is_empty(), "and everything is in order")
	LoanMarket.set_on(league, false)
	league.sim_until(120)
	var later := _away_by_team(league)
	var fewer := true
	for team: Team in later:
		fewer = fewer and (later[team] as Array).all(func(player: Player) -> bool: return seen.has(player))
	_check(fewer and not later.is_empty(), "turned off, those who are away stay and nobody follows")
	_play_until(league, 2026, League.DRAFT)
	_check(_away_by_team(league).is_empty(), "until the season is over")


func _test_recall_by_computer() -> void:
	var league := _ready_league(16)
	var team := league.teams[2]
	var player: Player = null
	for one in team.reserves:
		if one.position != "G" and one.is_healthy() and player == null and Loans.player_problem(league, team, one) == "":
			for option in LoanOutlook.options(league, team, one):
				if option["club"] and option["league"].kind != "farm":
					Loans.send(league, team, one, option["club"])
					player = one
					break
	_check(player != null and Loans.is_away(player), "a computer team can have someone on loan")
	LoanMarket.daily(league)
	_check(Loans.is_away(player), "he stays while his team has enough players")
	for other in team.everyone():
		if other != player and other.position == player.position:
			other.injury = "Knee injury"
			other.injury_days = 30
	while team.roster.size() >= Rosters.active_limit(league):
		var spare: Player = team.roster.filter(func(one: Player) -> bool: return one.position != player.position and team.depth(one.position).size() > int(Rosters.MINIMUM[one.position]))[0]
		Rosters.release(league, team, spare)
	league.cap_grace_year = league.year
	league.world.day(league)
	_check(player in team.roster and not Loans.is_away(player) and league.world.club_of(player) == null, "and is called back when it runs out of them")
	_check(_is_tidy(league), "which leaves everything in order")


func _test_setting() -> void:
	_check(LoanMarket.is_on(_new_league(17)), "every team does it in a new league")
	var league := _ready_league(17)
	LoanMarket.set_on(league, false)
	var plain := _state(league)
	LoanMarket.set_on(league, true)
	var copy := _copy(league)
	_check(LoanMarket.is_on(copy), "the choice is saved with the league")
	LoanMarket.set_on(league, false)
	_check(_state(league) == plain and not LoanMarket.is_on(_copy(league)), "and leaves nothing behind when it is off")
	var data: Dictionary = JSON.parse_string(JSON.stringify(league.to_dict(), "", true, true))
	_check(not data["rules"].has(LoanMarket.RULE) and not LoanMarket.is_on(League.from_dict(data)), "a save from before the choice has it off")
	data = JSON.parse_string(JSON.stringify(league.to_dict(), "", true, true))
	data["version"] = 1
	var path := "user://test_loan_v1.json"
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data, "", false, true))
	file.close()
	var oldest := League.load_save(path)
	DirAccess.remove_absolute(path)
	_check(oldest != null and not LoanMarket.is_on(oldest), "so does one from the first version")
	for value: Variant in [true, false, "yes"]:
		var pack := LeagueLoader.new().read_pack(LeagueLoader.DEFAULT_PACK)
		pack["teams"] = pack["teams"].slice(0, 4)
		pack["rules"][LoanMarket.RULE] = value
		var loader := LeagueLoader.new()
		var built := loader.build(pack, LeagueLoader.DEFAULT_PACK, 1)
		if value is bool:
			_check(built != null and LoanMarket.is_on(built) == value, "a pack can turn it %s" % ("on" if value else "off"))
		else:
			_check(built == null and LoanMarket.RULE in loader.error, "and a wrong value is explained: %s" % loader.error)


func _segment(parent: Node, text: String) -> Button:
	for button: Button in parent.find_children("*", "Button", true, false):
		if button.text.to_lower() == text.to_lower():
			return button
	return null


func _test_setting_on_screen() -> void:
	var league := _ready_league(18)
	LoanMarket.set_on(league, false)
	UiKit.make_theme(league.user_team)
	var settings := SettingsScreen.new()
	settings.league = league
	root.add_child(settings)
	await process_frame
	var line: OptionRow = settings.find_children("*", "OptionRow", true, false).filter(func(row: OptionRow) -> bool: return row.title == LoanSetting.TITLE)[0]
	line.step(1)
	_check(LoanMarket.is_on(league), "the settings change it for the league being played")
	line.step(1)
	_check(not LoanMarket.is_on(league), "and back")
	settings.queue_free()
	var start := StartScreen.new()
	root.add_child(start)
	await process_frame
	var usual := LoanMarket.is_on(start._league)
	_segment(start, "Only my team" if usual else "Every team").pressed.emit()
	_check(LoanMarket.is_on(start._league) != usual, "a new league can choose it too")
	start._load_pack(start._pack_select.selected)
	_check(LoanMarket.is_on(start._league) != usual, "and keeps the choice when players are made up again")
	start.queue_free()
