extends "res://tests/test_base.gd"
## Checks the players' characters: contracts, mentors, what the user gets to see, saves and league packs. Run with:
##   godot --headless --path . --script res://tests/personality_tests.gd

const PACK := "user://test_personality_pack"


func _initialize() -> void:
	var league := _league_of(8, 3)
	_test_making(league)
	_test_prices(league)
	_test_looking_around(league)
	_test_free_agents(_league_of(8, 5))
	_test_tricks(_league_of(8, 6))
	_test_bargains()
	_test_pairs(_league_of(8, 7))
	_test_growing()
	_test_reports(_league_of(8, 8))
	_test_saves()
	_test_off()
	_test_games()
	_test_packs()
	_finish()


func _everyone(league: League) -> Array[Player]:
	var found: Array[Player] = league.free_agents.duplicate()
	for team in league.teams:
		found.append_array(team.everyone())
	return found


## A player with nothing special about him except what is given.
func _make_him(player: Player, traits: Dictionary) -> void:
	for key in Personality.TRAITS:
		player.personality[key] = int(traits.get(key, 50))


func _settle(league: League, player: Player, team: Team, years: int) -> void:
	player.since = {"team": team.id, "year": league.year - years}


func _test_making(league: League) -> void:
	var same := true
	var full := true
	var totals := {}
	var other := _league_of(8, 3)
	var players := _everyone(league)
	var others := _everyone(other)
	for i in players.size():
		same = same and players[i].personality == others[i].personality
		full = full and players[i].personality.size() == Personality.TRAITS.size()
		for key: String in players[i].personality:
			totals[key] = float(totals.get(key, 0.0)) + float(players[i].personality[key]) / players.size()
	_check(same and full, "everyone has a character, and the same league always gets the same ones")
	_check(totals.values().all(func(average: float) -> bool: return absf(average - 50.0) < 6.0), "traits are around the middle on average: %s" % totals)
	var types := {}
	for player in players:
		var type := Personality.type_of(league, player.personality)
		types[type] = int(types.get(type, 0)) + 1
	var plain := float(types.get("Just a Guy", 0)) / players.size()
	_check(types.size() == 12 and plain > 0.15 and plain < 0.5, "all twelve types exist and some are just guys: %s" % types)


func _test_prices(league: League) -> void:
	league.user_team = null
	var team := league.teams[2]
	var player := team.roster[0]
	player.age = 27
	_settle(league, player, team, 6)
	var ask := func(traits: Dictionary) -> int:
		_make_him(player, traits)
		return Contracts.asking_price(league, player, team, 3)
	var usual: int = ask.call({})
	var greedy: int = ask.call({"money": 95})
	var easy: int = ask.call({"money": 5})
	_check(greedy > usual * 1.05 and easy < usual * 0.95, "money: %d for a greedy player, %d usually, %d for an easy one" % [greedy, usual, easy])
	var loyal: int = ask.call({"loyalty": 95})
	_check(loyal < usual * 0.92, "a loyal player who has been here for years asks for less: %d instead of %d" % [loyal, usual])
	team.rank = 0
	var winner: int = ask.call({"ambition": 95})
	team.rank = 7
	var loser: int = ask.call({"ambition": 95})
	_check(loser > winner * 1.12, "an ambitious one wants more from the worst team than from the best: %d and %d" % [loser, winner])
	team.rank = 3
	player.hometown = team.city
	var home: int = ask.call({})
	player.hometown = "Nowhere"
	_check(home < ask.call({}), "and it helps to be from around here")
	# On average the league pays what it always did.
	league = _league_of(8, 4)
	league.user_team = null
	var with := 0.0
	var without := 0.0
	var smallest := 1.0
	var biggest := 1.0
	for club in league.teams:
		for other in club.everyone():
			var price := Contracts.market_value(league, other)
			if price > int(league.rules["minimum_salary"]) * 2:
				var wanted := Negotiation.wanted(league, other, club, price)
				with += wanted
				without += price
				smallest = minf(smallest, wanted / price)
				biggest = maxf(biggest, wanted / price)
	_check(absf(with / without - 1.0) < 0.02, "all prices together stay the same: %.3f" % (with / without))
	_check(smallest > 0.6 and smallest < 0.88 and biggest > 1.12 and biggest < 1.5, "single players ask from %.2f to %.2f times the going rate" % [smallest, biggest])


func _test_looking_around(league: League) -> void:
	league.user_team = null
	Negotiation.update(league)
	var team := league.teams[1]
	var player := team.roster[1]
	player.age = 28
	_settle(league, player, team, 6)
	_make_him(player, {"loyalty": 95, "money": 20})
	var loyal := Negotiation.chance_to_look_around(league, player, team)
	_make_him(player, {"loyalty": 5, "money": 90})
	var restless := Negotiation.chance_to_look_around(league, player, team)
	_check(loyal < 0.06 and restless > 0.5, "a loyal player looks around in %.2f of the cases, a mercenary in %.2f" % [loyal, restless])
	var total := 0.0
	var count := 0
	for club in league.teams:
		for other in club.everyone():
			if other.age > Negotiation.STAYS_UNTIL and Contracts.market_value(league, other) > int(league.rules["minimum_salary"]):
				total += Negotiation.chance_to_look_around(league, other, club)
				count += 1
	_check(absf(total / count - Negotiation.LOOKS_AROUND) < 0.03, "on average it is still %.3f" % (total / count))
	# The user can see it coming and pay for it.
	league.user_team = team
	player.contract_years = 1
	player.extension = {}
	var chance := 0
	var prices := {}
	for year in 60:
		league.year += 1
		_settle(league, player, team, 6)
		var wants := Negotiation.looks_around(league, player, team)
		chance += 1 if wants else 0
		prices[wants] = Contracts.asking_price(league, player, team, 3)
		if wants != Negotiation.looks_around(league, player, team):
			chance = -100
	league.year -= 60
	_check(chance > 20 and chance < 50 and prices[true] > prices[false] * 1.15, "the user's player makes up his mind once a year (%d of 60 looked around) and stays for more money: %s" % [chance, prices])
	_make_him(player, {"money": 95, "loyalty": 5})
	_settle(league, player, team, 6)
	var reasons := Negotiation.reasons(league, player, team)
	_check(reasons.size() >= 2 and reasons.any(func(reason: Dictionary) -> bool: return "dollar" in reason["text"] and reason["size"] > 0.05), "the reasons are given in words: %s" % [reasons])


## The same free agent, many times over, with all teams after him.
func _test_free_agents(league: League) -> void:
	_play_until(league, league.year, League.FREE_AGENCY)
	league.user_team = null
	var places := {}
	for trait_name: String in ["ambition", "loyalty"]:
		for value: int in [5, 95]:
			var ranks := 0.0
			var back := 0
			var signed := 0
			for i in 60:
				var player: Player = Player.from_dict(league.free_agents[i % 5].to_dict())
				player.id = 900000 + i
				player.price_factor = 1.0
				player.age = 27
				for key: String in player.ratings:
					player.ratings[key] = 88
				_make_him(player, {trait_name: value})
				var old := league.teams[i % 8]
				player.since = {"team": old.id, "year": league.year - 6}
				var best: Team = null
				var most := 0.0
				for team in league.teams:
					var salary := Contracts.asking_price(league, player, team, 5, false) * (1.0 + 0.1 * league.rng.randf())
					var score := Contracts._appeal(league, player, team, int(salary), 5)
					if score > most:
						most = score
						best = team
				ranks += best.rank
				back += 1 if best == old else 0
				signed += 1
			places[[trait_name, value]] = ranks / signed if trait_name == "ambition" else float(back) / signed
	_check(places[["ambition", 95]] < places[["ambition", 5]] - 2.0, "ambitious free agents go to better teams: place %.1f, others %.1f" % [places[["ambition", 95]] + 1, places[["ambition", 5]] + 1])
	_check(places[["loyalty", 95]] > places[["loyalty", 5]] + 0.3, "loyal ones often go back to their old club: %.2f, others %.2f" % [places[["loyalty", 95]], places[["loyalty", 5]]])
	# The user hears why his offer lost.
	league.user_team = league.teams[7]
	league.teams[7].rank = 7
	league.teams[0].rank = 0
	var star := league.free_agents[0]
	star.since = {}
	star.career.clear()
	_make_him(star, {"ambition": 100})
	_check("heading" in Negotiation.why_not_you(league, star, league.teams[0], 1000000, 1000000), "and the news says why: %s" % Negotiation.why_not_you(league, star, league.teams[0], 1000000, 1000000))


func _test_tricks(league: League) -> void:
	var team := league.teams[0]
	var other := league.teams[1]
	league.user_team = team
	var player := other.roster[0]
	player.age = 28
	_make_him(player, {})
	_settle(league, player, other, 8)
	var plain := Contracts.asking_price(league, player, team, 3)
	_make_him(player, {"loyalty": 100})
	var worth := Trades.player_value(league, player)
	_make_him(player, {"loyalty": 100, "money": 0, "ambition": 100})
	_check(Trades.player_value(league, player) == worth, "what he is worth in a trade doesn't depend on his character")
	_make_him(player, {"loyalty": 100})
	var before := player.personality.duplicate()
	Rosters.leave(other, player)
	Rosters.join(league, team, player)
	var now := Contracts.asking_price(league, player, team, 3)
	_check(now >= plain * 0.98, "a loyal player who was just traded for gives no discount: %d, usually %d" % [now, plain])
	_check(player.personality == before and Negotiation.seasons_with(league, player, team) == 0, "and is still himself")
	var years: Array[int] = []
	for i in 4:
		league.year += 1
		years.append(Negotiation.seasons_with(league, player, team))
	league.year -= 4
	_check(years == [1, 2, 3, 4] or years == [0, 1, 2, 3], "seasons with the club are counted: %s" % [years])
	# How much trade value can be made by signing everybody and trading him the next day?
	var made := {}
	for rule: float in [0.0, 1.0]:
		var fresh := _league_of(8, 6, {"personalities": rule})
		fresh.user_team = null
		var gain := 0.0
		var total := 0.0
		for club in fresh.teams:
			for one in club.everyone():
				if one.age > 23 and Trades.quality(fresh, one) > 5.0:
					one.contract_years = 4
					one.salary = Contracts.market_value(fresh, one)
					total += Trades.player_value(fresh, one)
					one.salary = Contracts.asking_price(fresh, one, club, 4)
					gain += Trades.player_value(fresh, one)
		made[rule] = gain / total
	_check(absf(made[1.0] - made[0.0]) < 0.03, "signing everyone and trading him on creates no more trade value than before: %.3f, without characters %.3f" % [made[1.0], made[0.0]])


## Signing somebody cheaply because of his character and trading him must not pay.
func _test_bargains() -> void:
	var league := _league_of(8, 21, {"salary_cap": 0})
	league.user_team = league.teams[0]
	var before := {}
	for player in _everyone(league):
		before[player] = Trades.player_value(league, player)
	var same := _everyone(league).all(func(player: Player) -> bool: return player.favour == 0 and Trades.player_value(league, player, true) == before[player])
	_check(same, "without a favour a player is worth the same to everybody")
	# Everyone signs again with his own team, the user's players and the others.
	league.phase = League.RESIGNING
	var cheap: Array[Player] = []
	var most := 0.0
	var kept := 0
	for team in league.teams:
		for player in team.everyone():
			if Trades.quality(league, player) < 5.0:
				continue
			player.contract_years = 0
			player.extension = {}
			var usual := Contracts.round_salary(league, Contracts.usual_price(league, player, team, 4))
			_check_quietly(Contracts.extend(league, team, player, 4) == "")
			var worth := Trades.player_value(league, player)
			var full := Trades.player_value(league, player, true)
			var salary := player.salary
			var favour := player.favour
			player.salary = maxi(usual, salary)
			player.favour = 0
			most = maxf(most, worth - Trades.player_value(league, player))
			player.salary = salary
			player.favour = favour
			if salary < usual * 0.95:
				cheap.append(player)
				kept += 1 if full > worth + 0.01 else 0
	_check(cheap.size() > 10 and most < 0.001, "%d players sign for less because of who they are, and none is worth more in a trade for it (%.3f)" % [cheap.size(), most])
	_check(kept > cheap.size() / 2, "but the club that gives one away counts what it loses (%d of %d)" % [kept, cheap.size()])
	var player := cheap[0]
	var worth := Trades.player_value(league, player)
	var favour := player.favour
	for i in 2:
		var from := league.team_of(player)
		Rosters.leave(from, player)
		Rosters.join(league, league.teams[(league.teams.find(from) + 1) % 8], player)
	_check(player.favour == favour and Trades.player_value(league, player) == worth, "trading him twice changes nothing")
	_check(Player.from_dict(JSON.parse_string(JSON.stringify(player.to_dict()))).favour == favour, "nor does saving")
	_check(CharacterPanel.favour_text(league, player) != "", "it is explained: " + CharacterPanel.favour_text(league, player))
	# An extension during the season keeps it for when the new deal starts.
	var late := cheap[1]
	league.phase = League.SEASON
	late.contract_years = 1
	late.favour = 0
	Contracts.extend(league, league.team_of(late), late, 3)
	var promised := int(late.extension["favour"])
	SeasonCycle._use_up_contract_year(late)
	_check(promised > 0 and late.favour == promised and late.contract_years == 3, "a new deal signed during the season counts the same")
	Rosters.leave(league.team_of(late), late)
	Rosters.to_free_agents(league, late)
	_check(late.favour == 0, "and it is gone once he is a free agent")
	# A free agent who likes the money less than others.
	_make_him(late, {"money": 0})
	league.phase = League.FREE_AGENCY
	var usual := Contracts.round_salary(league, Contracts.usual_price(league, late, league.teams[0], 3))
	var price := Contracts.asking_price(league, late, league.teams[0], 3)
	Contracts.sign_free_agent(league, league.teams[0], late, price, 3)
	_check(price < usual and late.favour == usual - price, "free agents count the same: %d less" % late.favour)


func _check_quietly(fine: bool) -> void:
	if not fine:
		_check(false, "everyone can sign again")


func _test_pairs(league: League) -> void:
	var fine := true
	var count := 0
	for team in league.teams:
		var load := {}
		var pairs := Mentors.pairs(league, team)
		count += pairs.size()
		for pupil: Player in pairs:
			var mentor: Player = pairs[pupil]
			load[mentor] = int(load.get(mentor, 0)) + 1
			fine = fine and load[mentor] <= Mentors.PUPILS and Mentors.can_teach(mentor) and Mentors.can_learn(pupil) and team.has_player(mentor) and team.has_player(pupil)
	_check(fine and count >= league.teams.size(), "every team makes sensible pairs by itself: %d" % count)
	var team := league.teams[0]
	league.user_team = team
	var pupils: Array[Player] = []
	var old: Player = null
	for player in team.everyone():
		if player.contract_years > 0:
			if pupils.size() < 3:
				player.age = 19
				pupils.append(player)
			elif old == null:
				player.age = 33
				old = player
	_make_him(old, {"drive": 5, "cool": 5, "leadership": 90})
	_check(Mentors.choose(league, pupils[0], old) == "" and Mentors.choose(league, pupils[1], old) == "", "the user can give a veteran two pupils")
	_check("most he can do" in Mentors.choose(league, pupils[2], old), "but not three: %s" % Mentors.choose(league, pupils[2], old))
	_check(Mentors.choose(league, old, pupils[0]) != "" and Mentors.choose(league, pupils[2], league.teams[1].roster[0]) != "", "nor a mentor who is too young or on another team")
	_check(Mentors.pairs(league, team).get(pupils[0]) == old, "his choice counts, also when it is a bad one")
	_check(Mentors.choose(league, pupils[1], null, Mentors.NOBODY) == "" and not Mentors.pairs(league, team).has(pupils[1]), "he can say nobody")
	var copy := _copy(league)
	_check(copy.player_by_id(pupils[0].id).mentor == old.id and copy.player_by_id(pupils[1].id).mentor == Mentors.NOBODY, "choices are saved")
	Rosters.leave(team, old)
	_check(Mentors.pairs(league, team).get(pupils[0]) != old, "once the mentor is gone, the coach decides")
	Rosters.join(league, team, old)


## The same league three times. Only the mentor of one player differs.
func _test_growing() -> void:
	var grown := {}
	var drive := {}
	var switched := 0.0
	for kind: String in ["good", "none", "bad", "last day", "driven", "lazy"]:
		var league := _league_of(4, 9, {"games_per_team": 30, "injuries": 0.0, "trade_activity": 0.0, "playoffs": false})
		var team := league.teams[0]
		league.user_team = team
		var pupils: Array[Player] = []
		var mentor: Player = null
		for player in team.roster:
			if pupils.size() < 2 and player.position != "G":
				player.age = 19
				player.potential = 95
				player.contract_years = 3
				pupils.append(player)
				_make_him(player, {"drive": {"driven": 100, "lazy": 0}.get(kind, 50)})
			elif mentor == null and player.position != "G":
				player.age = 31
				player.contract_years = 5
				mentor = player
		_make_him(mentor, {"drive": 5, "cool": 10, "leadership": 90} if kind == "bad" else {"drive": 95, "cool": 90, "leadership": 90})
		for pupil in pupils:
			if kind in ["good", "bad"]:
				Mentors.choose(league, pupil, mentor)
			else:
				Mentors.choose(league, pupil, null, Mentors.NOBODY)
		_play_until(league, league.year, League.SEASON)
		while league.has_games_left():
			league.sim_day()
			if kind == "last day" and not league.fixtures.any(func(fixture: Fixture) -> bool: return fixture.result == null and fixture.day > league.day + 6):
				Mentors.choose(league, pupils[0], mentor)
		var learned := Personality.learning(league, _everyone(league))
		if kind == "last day":
			switched = Mentors.help(league, pupils[0])
			continue
		grown[kind] = learned[pupils[0]]
		if kind == "good":
			_check(Mentors.help(league, pupils[0]) <= Mentors.SPEED + 0.001, "nobody learns more than one mentor can teach him: %.2f" % Mentors.help(league, pupils[0]))
		league.year += 1
		Personality.new_year(league, _everyone(league))
		drive[kind] = pupils[0].personality["drive"]
	_check(grown["good"] > grown["none"] + 0.3 and grown["bad"] < grown["none"] - 0.1, "speed of growing with a good mentor, none and a bad one: %.2f, %.2f, %.2f" % [grown["good"], grown["none"], grown["bad"]])
	_check(grown["driven"] > grown["lazy"] + 0.1 and grown["driven"] - grown["lazy"] < grown["good"] - grown["bad"], "his own drive matters less than the mentor: %.2f and %.2f" % [grown["driven"], grown["lazy"]])
	_check(switched < Mentors.SPEED * 0.4, "a mentor for the last days of the season is worth little: %.2f" % switched)
	_check(drive["good"] > drive["none"] + 5 and drive["bad"] < drive["none"] - 5, "a mentor rubs off: drive of 50 becomes %d, %d and %d" % [drive["good"], drive["none"], drive["bad"]])


func _test_reports(league: League) -> void:
	league.user_team = league.teams[0]
	var own := league.teams[0].roster[0]
	var other := league.teams[1].roster[0]
	var prospect := league.draft.prospects[0]
	_check(CharacterReport.about(league, own)["traits"] == own.personality and CharacterReport.about(league, own)["sure"] == 1.0, "the user knows his own men")
	var about := CharacterReport.about(league, other)
	_check(about["sure"] < 1.0 and about["traits"] != other.personality and about == CharacterReport.about(league, other), "others only by reputation, and that doesn't change from day to day")
	prospect.scout_range = 6
	var unsure: float = CharacterReport.about(league, prospect)["sure"]
	prospect.scout_range = 2
	_check(CharacterReport.about(league, prospect)["sure"] > unsure, "scouting makes prospects clearer")
	Rosters.leave(league.teams[1], other)
	Rosters.join(league, league.teams[0], other)
	_check("First impression" in CharacterReport.about(league, other)["how"], "a new man is a first impression")
	other.stats["gp"] = 25
	_check(CharacterReport.about(league, other)["traits"] == other.personality, "until he has played for a while")
	var clean := true
	var numbers := RegEx.create_from_string("[0-9]{2}")
	for player in _everyone(league):
		var report := CharacterReport.about(league, player)
		clean = clean and numbers.search(str(report["type"]) + str(report["line"]) + " ".join(report["words"]) + CharacterReport.looks_for(league, player) + CharacterReport.example_text(league, player)) == null
	_check(clean, "nobody sees a number")


func _test_saves() -> void:
	var league := _league_of(8, 11, {"games_per_team": 20})
	_play_until(league, league.year + 1, League.PRESEASON)
	var copy := _copy(league)
	_check(_state(copy) == _state(league), "characters survive saving and loading")
	_play_until(league, league.year, League.DRAFT)
	copy = _copy(league)
	for one: League in [league, copy]:
		_play_until(one, one.year, League.FREE_AGENCY)
		for day in 4:
			_step(one)
	_check(_state(copy) == _state(league), "and a summer after loading goes like it would have without")
	# A player who goes abroad and comes back.
	var player := league.teams[0].roster[3]
	var before := player.personality.duplicate()
	var again := World._from_row(JSON.parse_string(JSON.stringify(World._to_row(player))))
	_check(again.personality == before and again.since == JSON.parse_string(JSON.stringify(player.since)), "abroad he stays the same man")
	# A save from before there were any.
	var data: Dictionary = JSON.parse_string(JSON.stringify(league.to_dict(), "", true, true))
	(data["rules"] as Dictionary).erase("personalities")
	(data["market"] as Dictionary).erase("character")
	_forget(data)
	var loaded: Array[League] = [League.from_dict(data.duplicate(true)), League.from_dict(data.duplicate(true))]
	_check(loaded[0] != null and _state(loaded[0]) == _state(loaded[1]) and _everyone(loaded[0]).all(func(one: Player) -> bool: return one.personality.size() == Personality.TRAITS.size()), "an old save gives everyone the same character each time")
	_play_until(loaded[0], loaded[0].year + 1, League.PRESEASON)
	_check(_broken_rules(loaded[0]).is_empty(), "and can be played on")


func _forget(data: Variant) -> void:
	if data is Dictionary:
		# A leader gets the captain's letter, and the paper quotes everyone in his own manner, so those depend on character too.
		for key: String in ["personality", "since", "mentor", "lessons", "favour", "captain", "alternates", "manner"]:
			data.erase(key)
		for key: Variant in data:
			_forget(data[key])
	elif data is Array:
		if data.size() == 19 and data[18] is Dictionary and data[18].has("since"):
			data.resize(18)
		for part: Variant in data:
			_forget(part)


## With the rule at 0, it doesn't matter who anybody is.
func _test_off() -> void:
	var states: Array[String] = []
	for scrambled: bool in [false, true]:
		var league := _league_of(8, 12, {"personalities": 0.0, "games_per_team": 20})
		league.user_team = league.teams[2]
		if scrambled:
			for player in _everyone(league) + league.draft.prospects:
				_make_him(player, {"money": 100, "loyalty": 0, "drive": 100, "ambition": 100})
		_play_until(league, league.year + 1, League.SEASON)
		var data: Dictionary = JSON.parse_string(JSON.stringify(league.to_dict(), "", true, true))
		_forget(data)
		states.append(JSON.stringify(data, "", true, true))
		if scrambled:
			_check(not league.market.has("character") and Mentors.help(league, league.teams[0].roster[0]) == 0.0, "with the rule at 0 nothing is even counted")
	_check(states[0] == states[1], "and everything happens the same, whoever the players are")


func _test_games() -> void:
	var league := _league_of(8, 13)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var before := JSON.stringify(GameSim.play(league.teams[0], league.teams[1], league.rules, rng).to_dict())
	var state := league.rng.state
	for player in _everyone(league):
		_make_him(player, {"cool": 0, "drive": 100, "leadership": 100})
		CharacterReport.about(league, player)
	Negotiation.update(league)
	Mentors.pairs(league, league.teams[0])
	_check(league.rng.state == state, "the league's own luck isn't touched")
	rng.seed = 5
	_check(JSON.stringify(GameSim.play(league.teams[0], league.teams[1], league.rules, rng).to_dict()) == before, "characters change nothing on the ice")
	rng.seed = 5
	_check(JSON.stringify(GameSim.play(league.teams[0], league.teams[1], league.rules, rng, true).to_dict()) == before, "a watched game goes like a simulated one")


func _test_packs() -> void:
	DirAccess.make_dir_recursive_absolute(PACK)
	for file in ["league.json", "names.json"]:
		DirAccess.copy_absolute(LeagueLoader.DEFAULT_PACK.path_join(file), PACK.path_join(file))
	var write := func(file: String, text: String) -> void:
		var out := FileAccess.open(PACK.path_join(file), FileAccess.WRITE)
		out.store_string(text)
		out.close()
	write.call("players.json", '{"personality": {"money": {"average": 90, "spread": 1}}}')
	write.call("personality.json", '{"types": {"Banker": {"traits": {"money": 1.0}, "lines": ["Counts."]}}, "plain_type": "Nobody"}')
	Personality._texts.clear()
	var loader := LeagueLoader.new()
	var league := loader.load_pack(PACK, 1)
	_check(league != null and Personality.type_of(league, _everyone(league)[0].personality) == "Banker", "a league pack can change odds and types: %s" % loader.error)
	_check(league != null and Personality.texts(league)["reasons"].size() > 5, "and leave the rest as it is")
	for wrong: Array in [['{"types": {"Banker": {"traits": {"gold": 1.0}, "lines": ["Counts."]}}}', "Banker"], ['{"jokes": {}}', "jokes"], ['{"reasons": {"money_more": 3}}', "money_more"], ['{"types": ', "line 1"]]:
		write.call("personality.json", wrong[0])
		loader = LeagueLoader.new()
		_check(loader.load_pack(PACK, 1) == null and wrong[1] in loader.error, "mistakes are explained: %s" % loader.error)
	var entry := {"first_name": "A", "last_name": "Man", "position": "C", "personality": {"drive": 900}}
	_check("drive must be" in LeagueLoader.player_problem(entry), "also for a single player: %s" % LeagueLoader.player_problem(entry))
	for file in DirAccess.get_files_at(PACK):
		DirAccess.remove_absolute(PACK.path_join(file))
	DirAccess.remove_absolute(PACK)
	Personality._texts.clear()
