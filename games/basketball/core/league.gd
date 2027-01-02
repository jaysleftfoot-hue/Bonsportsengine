class_name League
extends RefCounted
## Everything about one game in progress: the schools, their players, the schedule and where in the year it is.
##
## A year goes PRESEASON, SEASON, CONFERENCE_WEEK, PLAYOFFS, LEAVING (who stays?), PORTAL (four weeks), and then the next one.

enum { PRESEASON, SEASON, CONFERENCE_WEEK, PLAYOFFS, LEAVING, PORTAL }

const PHASE_TITLES: Array[String] = ["Preseason", "Regular season", "Conference tournaments", "National playoffs", "End of the season", "Transfer portal"]
const VERSION := 1
## 64 in the bracket, and four more who lose in the games for the last places.
const PLACES_IN_FIELD := 68
const CONFERENCE_WEEK_START := 118

var name := ""
var pack := ""
var names := {}
var odds := {}
var rules := {"games_out_of_conference": 12, "scholarships": 13, "recruiting_points": 500, "visits": 6, "recruits_per_team": 4, "portal_weeks": 4, "difficulty": 3, "director_can_fire": true, "personalities": 1.0, "injuries": 1.0, "transfers": 1.0, "transfer_most": 0}
var sponsors: Array[Dictionary] = []
var tournament_name := {}
var conferences: Array[Dictionary] = []
var teams: Array[Team] = []
var user_team: Team
var fixtures: Array[Fixture] = []
var start_date := ""
var first_year := 2026
var year := 2026
var day := 0
var phase := PRESEASON
var rng := RandomNumberGenerator.new()
## The luck of the games. It is its own, so that looking at something never changes a result.
var luck := RandomNumberGenerator.new()
var news: Array = []
var history: Array = []
var conference_brackets := {}
var national: Bracket
var director := {}
## Set when the athletic director let the user go and he has to choose a new school.
var is_fired := false
## The user may change everything in this league (see Sandbox). Chosen when it is made, and never off again.
var sandbox := false:
	set(on):
		sandbox = sandbox or on
var recruits: Array[Recruit] = []
## Everything about winning recruits: who likes whom, the user's plan, and what schools are known for.
var trail: BseRecruiting
## The user's board, by player id.
var board: Array:
	get:
		return trail.board().map(func(one: BseRace) -> int: return one.id) if trail else []
## Recruiting news from the whole country, the newest first: { day, text, player, team }.
var wire: Array = []
## Players who were promised playing time and didn't get it, by id.
var lied_to: Array = []
## Whether the staff does all the recruiting for the user.
var staff_recruits := false:
	set(on):
		staff_recruits = on
		if trail:
			trail.set_staff(on)
## What the school wants from its coach this season: [words, what, how many, so far].
var coach_goals: Array = []
## Who can be hired, by job: [[], [coach...], [coach...]].
var coach_market: Array = []
## Whether the head coach picks his skills himself.
var coach_decides := false
var recruiting_week := 0
var recruit_level := 58.5
## Players who want to leave: [team, player]. In LEAVING the user can talk to his own.
var leaving: Array = []
var talks_left := 0
## Players of the user's team who left for the pros or finished, for the end of the season.
var farewell: Array = []
## Results of today's games that were watched, by fixture. The day counts them in place of a simmed game.
var watched := {}
var _next_id := 1
var _by_id := {}
var _recruit_by_id := {}
var _places := {}
var _mean := -1.0


# --- Finding things ---

func next_id() -> int:
	_next_id += 1
	return _next_id - 1


func team_by_id(id: String) -> Team:
	if _by_id.size() != teams.size():
		_by_id.clear()
		for team in teams:
			_by_id[team.id] = team
	return _by_id.get(id)


func conference(id: String) -> Dictionary:
	for entry in conferences:
		if entry["id"] == id:
			return entry
	return {}


func teams_in(id: String) -> Array[Team]:
	return teams.filter(func(team: Team) -> bool: return team.conference == id)


func team_of(player: Player) -> Team:
	for team in teams:
		if player in team.roster:
			return team
	return null


func find_player(id: int) -> Player:
	for team in teams:
		var player := team.find(id)
		if player:
			return player
	return recruit(id).player if recruit(id) else null


func fixture_by_id(id: int) -> Fixture:
	for fixture in fixtures:
		if fixture.id == id:
			return fixture
	return null


func recruit(id: int) -> Recruit:
	if _recruit_by_id.is_empty():
		for one in recruits:
			_recruit_by_id[one.player.id] = one
	return _recruit_by_id.get(id)


func forget_recruits() -> void:
	_recruit_by_id.clear()


func commits_of(team: Team) -> Array:
	return trail.class_of(team.id).map(func(one: BseRace) -> Recruit: return recruit(one.id)) if trail else []


## From nearly 0 for the smallest school to 1 for the biggest.
func prestige_place(team: Team) -> float:
	if _places.is_empty():
		var order := teams.duplicate()
		order.sort_custom(func(a: Team, b: Team) -> bool: return a.prestige > b.prestige)
		for i in order.size():
			_places[order[i].id] = 1.0 - float(i) / order.size()
	return _places[team.id]


func average_strength() -> float:
	if _mean < 0.0:
		_mean = 0.0
		for team in teams:
			_mean += team.strength() / teams.size()
	return _mean


## The conference table, best first: conference games, then all games, then the rating.
func table(id: String) -> Array[Team]:
	var order := teams_in(id)
	order.sort_custom(func(a: Team, b: Team) -> bool:
		var one := a.conference_wins - a.conference_losses
		var two := b.conference_wins - b.conference_losses
		if one != two:
			return one > two
		if not is_equal_approx(a.win_share(), b.win_share()):
			return a.win_share() > b.win_share()
		return a.power > b.power)
	return order


## Where a team was expected in its conference before the season.
func preseason_place(team: Team) -> int:
	var place := 1
	for other in teams_in(team.conference):
		if other.preseason_rank < team.preseason_rank:
			place += 1
	return place


func games_of(team: Team) -> Array[Fixture]:
	return fixtures.filter(func(fixture: Fixture) -> bool: return fixture.involves(team))


func next_game() -> Fixture:
	for fixture in fixtures:
		if fixture.result == null and fixture.day >= day and fixture.involves(user_team):
			return fixture
	return null


func season_text(of_year := -1) -> String:
	var at := year if of_year < 0 else of_year
	return "%d-%02d" % [at, (at + 1) % 100]


## Such as "Tue, Nov 3".
func date_text(at: int, with_year := false) -> String:
	var first := "%d-%s" % [year, start_date.substr(5)]
	var when := Time.get_datetime_dict_from_unix_time(Time.get_unix_time_from_datetime_string(first) + at * 86400)
	const DAYS: Array[String] = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
	const MONTHS: Array[String] = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
	var text := "%s, %s %d" % [DAYS[when["weekday"]], MONTHS[when["month"] - 1], when["day"]]
	return text + ", %d" % when["year"] if with_year else text


## 0 for a Sunday to 6 for a Saturday.
func weekday(at: int) -> int:
	return Time.get_datetime_dict_from_unix_time(Time.get_unix_time_from_datetime_string("%d-%s" % [year, start_date.substr(5)]) + at * 86400)["weekday"]


## The day of a date such as "05-09" in this season, which starts in one year and ends in the next.
func day_of(date: String) -> int:
	var first := "%d-%s" % [year, start_date.substr(5)]
	var wanted := "%d-%s" % [year + (1 if date < start_date.substr(5) else 0), date]
	return roundi((Time.get_unix_time_from_datetime_string(wanted) - Time.get_unix_time_from_datetime_string(first)) / 86400.0)


## What people call the national playoffs, such as "Bon May Madness".
func playoffs_nickname() -> String:
	return str(tournament_name.get("nickname", tournament_name["name"]))


## The best game on the special date of the playoffs gets a name of its own: Bon's Birthday Game, every May 9.
func _name_special_game() -> void:
	var special: Dictionary = tournament_name.get("special", {})
	if special.is_empty() or fixtures.any(func(fixture: Fixture) -> bool: return fixture.event != ""):
		return
	var on := day_of(str(special["date"]))
	var best: Fixture = null
	for fixture in fixtures:
		if fixture.day == on and fixture.kind == Fixture.Kind.TOURNAMENT and fixture.result == null:
			if best == null or _appeal(fixture) < _appeal(best):
				best = fixture
	# The day's games are only all known when the round before is over.
	if best == null or national.rounds.any(func(games: Array) -> bool: return games.any(func(entry: Dictionary) -> bool: return entry["a"] != "" and entry["b"] != "" and not entry.has("winner") and team_day(entry) < on)):
		return
	best.event = str(special["name"])
	add_news("%s is %s against %s. %s" % [special["name"], best.home.ranked_name(), best.away.ranked_name(), special.get("about", "")], [best.home, best.away])


func team_day(entry: Dictionary) -> int:
	var fixture := fixture_by_id(int(entry["fixture"]))
	return fixture.day if fixture else 0


## Low is good: two high seeds, and close to each other.
static func _appeal(fixture: Fixture) -> float:
	return fixture.home.seed_number + fixture.away.seed_number + absi(fixture.home.seed_number - fixture.away.seed_number) * 0.5 - (fixture.home.power + fixture.away.power) * 0.01


func add_news(text: String, about: Array = []) -> void:
	news.append({"day": day, "year": year, "text": text, "teams": about.filter(func(team: Variant) -> bool: return team != null).map(func(team: Team) -> String: return team.id)})
	if news.size() > 400:
		news = news.slice(-300)


# --- The start of a year ---

## Everything that has to be ready before the first game.
func prepare_season() -> void:
	phase = PRESEASON
	day = 0
	recruiting_week = 0
	conference_brackets.clear()
	national = null
	leaving.clear()
	lied_to.clear()
	wire.clear()
	_places.clear()
	_mean = -1.0
	for team in teams:
		team.new_season()
		team.seed_number = 0
		for player in team.roster:
			player.stats = {}
			player.injury = ""
			player.injury_days = 0
			player.redshirting = false
	for team in teams:
		if team != user_team:
			_choose_redshirts(team)
		if team != user_team or team.auto_order:
			team.set_order()
		if team != user_team:
			team.plan = Tactics.advice(team)
	fixtures = ScheduleBuilder.build(self)
	Rankings.rate(self)
	for team in teams:
		team.preseason_rank = team.power_rank
		team.rank = 0
	Rankings.vote(self)
	for team in teams:
		team.last_rank = 0
	forget_recruits()
	Recruiting.new_class(self)
	give_tiers()
	Bench.mend(self)
	Bench.measure(self)
	if user_team:
		Director.set_goal(self)


## Freshmen who wouldn't play sit out a year, so that they keep it.
func _choose_redshirts(team: Team) -> void:
	var order := team.roster.duplicate()
	order.sort_custom(func(a: Player, b: Player) -> bool: return a.exact_overall() > b.exact_overall())
	for i in range(10, order.size()):
		var player: Player = order[i]
		if player.year <= 2 and not player.redshirted and player.potential > player.overall() + 5 and rng.randf() < 0.5:
			player.redshirting = true


## Everybody on a team who has no tier yet: new teams, walk-ons and imported players.
func give_tiers() -> void:
	var all: Array[Player] = []
	for team in teams:
		all.append_array(team.roster)
	Recruiting.tiers(self, all)


func take_over(team: Team) -> void:
	var before := user_team
	user_team = team
	Bench.arrive(self, team, before)
	if trail:
		trail.hands = false
		trail.regions.clear()
	is_fired = false
	team.auto_order = true
	director = {"trust": 60.0, "seasons": 0}
	Director.set_goal(self)
	add_news("Welcome to %s. The athletic director's goal: %s." % [team.full_name(), Director.goal_text(self).left(1).to_lower() + Director.goal_text(self).substr(1)], [team])


func start_season() -> void:
	if phase != PRESEASON:
		return
	phase = SEASON
	give_tiers()
	for team in teams:
		if team.auto_order:
			team.set_order()


# --- Days ---

## Moves on by the next step: a day in the season, a week in the portal. Returns false when the user has to decide something first.
func advance() -> bool:
	match phase:
		PRESEASON:
			start_season()
		SEASON, CONFERENCE_WEEK, PLAYOFFS:
			play_day()
		LEAVING:
			if is_fired:
				return false
			open_portal()
		PORTAL:
			portal_week()
	return true


func play_day() -> void:
	var today: Array[Fixture] = fixtures.filter(func(fixture: Fixture) -> bool: return fixture.day == day and fixture.result == null)
	if not today.is_empty():
		_play(today)
	_tidy()
	for team in teams:
		for player in team.roster:
			if player.injury_days > 0:
				player.injury_days -= 1
				if player.injury_days == 0:
					player.injury = ""
	day += 1
	if day % 7 == 6:
		if phase == SEASON:
			_week()
		_recruit()
	_move_on()


## Plays games of one day at the same time on several threads. The seeds are drawn first, so the order of the threads doesn't matter.
func _play(today: Array[Fixture]) -> void:
	var seeds: Array[int] = []
	for fixture in today:
		seeds.append(luck.randi())
		if not watched.has(fixture):
			get_ready(fixture)
	var results: Array = []
	results.resize(today.size())
	var play_one := func(i: int) -> void:
		if watched.has(today[i]):
			results[i] = watched[today[i]]
			return
		results[i] = GameSim.play(today[i].home, today[i].away, today[i].neutral, seeds[i], today[i].involves(user_team) or today[i].kind == Fixture.Kind.TOURNAMENT)
	if today.size() > 3:
		var task := WorkerThreadPool.add_group_task(play_one, today.size())
		WorkerThreadPool.wait_for_group_task_completion(task)
	else:
		for i in today.size():
			play_one.call(i)
	for i in today.size():
		finish_game(today[i], results[i])
	watched.clear()


## Both teams choose who plays, right before a game.
func get_ready(fixture: Fixture) -> void:
	for team: Team in [fixture.home, fixture.away]:
		if team.auto_order or team != user_team:
			_care_for_order(team)
		team.rotation()
	Bench.ready(fixture)


## A new best order now and then, because players get hurt and come back.
func _care_for_order(team: Team) -> void:
	for player in team.roster:
		if (player.injury_days > 0) == (player.id in team.order.slice(0, 10)):
			team.set_order()
			return


## Counts a game. Any engine can deliver the result, also a game that was watched.
func finish_game(fixture: Fixture, result: GameResult) -> void:
	fixture.result = result
	for side in 2:
		var team := fixture.home if side == 0 else fixture.away
		var won := result.winner() == side
		team.wins += int(won)
		team.losses += int(not won)
		if fixture.kind == Fixture.Kind.CONFERENCE:
			team.conference_wins += int(won)
			team.conference_losses += int(not won)
		if side == 0 and not fixture.neutral:
			team.home_wins += int(won)
			team.home_losses += int(not won)
		team.scored += result.score[side]
		team.allowed += result.score[1 - side]
		team.results.append("W" if won else "L")
		for key: String in result.totals[side]:
			team.stats[key] = int(team.stats.get(key, 0)) + int(result.totals[side][key])
			team.stats["opp_" + key] = int(team.stats.get("opp_" + key, 0)) + int(result.totals[1 - side].get(key, 0))
		for player in team.roster:
			var line: Dictionary = result.box.get(str(player.id), {})
			if line.is_empty():
				continue
			for key in Player.STATS:
				player.stats[key] = int(player.stats.get(key, 0)) + int(line[key])
			Injuries.after_game(self, team, player, int(line["sec"]) / 60.0)
	if fixture.event != "":
		add_news("%s won %s, %d-%d, and cuts the cake." % [fixture.winner().school, fixture.event, result.score.max(), result.score.min()], [fixture.home, fixture.away])
	for bracket: Bracket in conference_brackets.values() + ([national] if national else []):
		if bracket.report(fixture):
			break
	Bench.after_game(self, fixture)
	if fixture.home == user_team:
		trail.game_over(fixture.day, fixture.winner() == user_team, fixture.away.rank > 0)


## Box scores of other people's games are thrown away the day after, or saves would get huge.
func _tidy() -> void:
	for fixture in fixtures:
		if fixture.result and fixture.day < day - 1 and not fixture.involves(user_team) and fixture.kind != Fixture.Kind.TOURNAMENT and not fixture.result.box.is_empty():
			fixture.result.box = {}
			fixture.result.totals = [{}, {}]
	var logs := 0
	for i in range(fixtures.size() - 1, -1, -1):
		var result := fixtures[i].result
		if result and not result.log.is_empty():
			logs += 1
			if logs > 12:
				result.log = []


func _week() -> void:
	Rankings.rate(self)
	Rankings.vote(self)
	if user_team and user_team.rank > 0 and user_team.last_rank == 0:
		add_news("%s is ranked: number %d in the country." % [user_team.school, user_team.rank], [user_team])
	elif user_team and user_team.rank == 0 and user_team.last_rank > 0:
		add_news("%s dropped out of the Top 25." % user_team.school, [user_team])


## A week of recruiting. Signing day is when the season is over.
func _recruit() -> void:
	recruiting_week += 1
	Bench.measure(self)
	(trail.host as CourtDesk).forget()
	trail.step(clampf(float(day) / day_of("05-18"), 0.0, 0.99))


func _move_on() -> void:
	if phase == SEASON and fixtures.all(func(fixture: Fixture) -> bool: return fixture.result != null):
		_start_conference_week()
	if phase == CONFERENCE_WEEK:
		for id: String in conference_brackets:
			_schedule(conference_brackets[id], Fixture.Kind.CONFERENCE_TOURNAMENT)
		if conference_brackets.values().all(func(bracket: Bracket) -> bool: return bracket.champion != ""):
			_start_playoffs()
	elif phase == PLAYOFFS:
		_schedule(national, Fixture.Kind.TOURNAMENT)
		_name_special_game()
		if national.champion != "":
			_end_season()


func _schedule(bracket: Bracket, kind: Fixture.Kind) -> void:
	for entry: Array in bracket.ready():
		var game: Dictionary = entry[2]
		var fixture := Fixture.new()
		fixture.id = next_id()
		fixture.day = maxi(entry[1], day)
		fixture.home = team_by_id(game["a"])
		fixture.away = team_by_id(game["b"])
		fixture.kind = kind
		fixture.neutral = true
		var stage: int = entry[0]
		fixture.title = str(bracket.round_names[stage if kind == Fixture.Kind.TOURNAMENT else maxi(stage, 0)])
		game["fixture"] = fixture.id
		fixtures.append(fixture)


func _start_conference_week() -> void:
	phase = CONFERENCE_WEEK
	Rankings.rate(self)
	Rankings.vote(self)
	for entry in conferences:
		# The big conferences play later in the week.
		var late := 2 if int(entry["strength"]) >= 70 else 0
		conference_brackets[entry["id"]] = Bracket.conference(entry["name"], table(entry["id"]), maxi(CONFERENCE_WEEK_START, day) + late)
		var first := table(entry["id"])[0]
		if first == user_team:
			add_news("%s won the %s regular season." % [first.school, entry["name"]], [first])


func _start_playoffs() -> void:
	phase = PLAYOFFS
	Rankings.rate(self)
	Rankings.vote(self)
	var champions: Array[Team] = []
	for bracket: Bracket in conference_brackets.values():
		champions.append(team_by_id(bracket.champion))
	var others := Rankings.invited(self, champions, PLACES_IN_FIELD - champions.size())
	national = Bracket.national(self, tournament_name, champions, others, maxi(day_of(str(tournament_name.get("opens", "05-01"))), day + 1))
	_schedule(national, Fixture.Kind.TOURNAMENT)
	if user_team in champions:
		add_news("%s won the conference tournament and is in %s!" % [user_team.school, playoffs_nickname()], [user_team])
	elif user_team in others:
		add_news("%s got an invitation to %s, as a number %d seed." % [user_team.school, playoffs_nickname(), user_team.seed_number], [user_team])
	elif user_team:
		add_news("No invitation. %s will watch %s from home." % [user_team.school, playoffs_nickname()], [user_team])


# --- The end of a year ---

func _end_season() -> void:
	phase = LEAVING
	Rankings.rate(self)
	var champion := team_by_id(national.champion)
	champion.coach.titles += 1
	Bench.season_over(self, champion)
	var last: Dictionary = national.rounds[-1][0]
	var final := fixture_by_id(int(last["fixture"]))
	var loser := final.other(champion)
	var awards := Awards.give(self)
	var entry := {"year": year, "champion_id": champion.id, "champion": champion.full_name(), "runner_up_id": loser.id, "runner_up": loser.full_name(), "score": "%d-%d" % [maxi(final.result.score[0], final.result.score[1]), mini(final.result.score[0], final.result.score[1])], "awards": awards}
	if user_team:
		entry["user"] = {"team_id": user_team.id, "record": user_team.record_text(), "conference": user_team.conference_record(), "place": table(user_team.conference).find(user_team) + 1, "seed": user_team.seed_number, "stage": national.reached(user_team.id)}
	history.append(entry)
	add_news("%s won %s and climbs %s, %s against %s." % [champion.full_name(), playoffs_nickname(), tournament_name["trophy"], entry["score"], loser.school], [champion, loser])
	add_news("%s of %s is the player of the year." % [awards["player"]["name"], team_by_id(awards["player"]["team_id"]).school], [team_by_id(awards["player"]["team_id"])])
	if user_team and Director.judge(self):
		is_fired = true
		add_news("%s has let you go." % user_team.school, [user_team])
	_find_leavers()


## Who finished, who goes to the pros early, and who wants another school.
func _find_leavers() -> void:
	farewell.clear()
	leaving.clear()
	talks_left = 3
	lied_to = trail.check_promises(func(id: int, school: String) -> Variant:
		var team := team_by_id(school)
		var player := team.find(id) if team else null
		if player == null:
			return null
		return player.redshirting or Player.average(player.stats, "min") >= 12.0)
	var young: Array = []
	for team in teams:
		var order := team.roster.duplicate()
		order.sort_custom(func(a: Player, b: Player) -> bool: return Player.average(a.stats, "sec") > Player.average(b.stats, "sec"))
		for i in order.size():
			var player: Player = order[i]
			if player.years_left() <= 0:
				if team == user_team:
					farewell.append({"id": player.id, "name": player.full_name(), "why": "finished"})
				continue
			young.append([player.exact_overall() + player.potential * 0.25, team, player])
			if rng.randf() < Recruiting.wants_out(self, team, player, i + 1):
				leaving.append([team, player])
	young.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for i in mini(45, young.size()):
		var team: Team = young[i][1]
		var player: Player = young[i][2]
		if rng.randf() > 0.85 - i * 0.012:
			continue
		leaving = leaving.filter(func(entry: Array) -> bool: return entry[1] != player)
		team.roster.erase(player)
		team.order.erase(player.id)
		if team == user_team:
			farewell.append({"id": player.id, "name": player.full_name(), "why": "pros"})
			add_news("%s is leaving early to turn pro." % player.full_name(), [team])
	_limit_leavers()
	for team in teams:
		team.forget()


## The rule "transfer_most" holds the number who leave one school down: those who were lied to go first, luck picks the others.
func _limit_leavers() -> void:
	var most := int(rules.get("transfer_most", 0))
	if most <= 0:
		return
	var order := {}
	for entry: Array in leaving:
		order[entry] = rng.randf() - float(entry[1].id in lied_to)
	leaving.sort_custom(func(a: Array, b: Array) -> bool: return order[a] < order[b])
	var many := {}
	leaving = leaving.filter(func(entry: Array) -> bool:
		many[entry[0]] = int(many.get(entry[0], 0)) + 1
		return many[entry[0]] <= most)


## The user's own players who want to leave.
func unhappy() -> Array[Player]:
	var found: Array[Player] = []
	for entry: Array in leaving:
		if entry[0] == user_team:
			found.append(entry[1])
	return found


## The user talks to one who wants to leave. Loyal players and those with a chance to play listen best.
func talk(player: Player) -> String:
	if talks_left <= 0 or phase != LEAVING:
		return "You have no time for more talks."
	talks_left -= 1
	var better := 0
	for other in user_team.roster:
		if other != player and other.years_left() > 0 and other.exact_overall() > player.exact_overall():
			better += 1
	var chance := 0.42 + Personality.lean(player, "loyalty") * 0.25 + (0.2 if better < 5 else (0.0 if better < 8 else -0.15)) + (user_team.coach.overall() - 65) * 0.005 + Bench.gives(user_team, "talk")
	if rng.randf() < clampf(chance, 0.08, 0.9):
		leaving = leaving.filter(func(entry: Array) -> bool: return entry[1] != player)
		return "%s is staying." % player.full_name()
	return "%s has made up his mind. He is leaving." % player.full_name()


func open_portal() -> void:
	phase = PORTAL
	recruiting_week = 0
	Recruiting.open_portal(self, leaving)
	leaving.clear()
	add_news("The transfer portal is open: %d players are looking for a new school." % recruits.filter(func(one: Recruit) -> bool: return one.from != "").size())


func portal_week() -> void:
	recruiting_week += 1
	var weeks := int(rules.get("portal_weeks", 4))
	# In spring everybody has time, so a week counts for more.
	for turn in 2:
		(trail.host as CourtDesk).forget()
		trail.step(minf((recruiting_week * 2 - 1 + turn) / (weeks * 2.0 + 0.5), 0.99))
	day += 7
	if recruiting_week >= weeks:
		Recruiting.finish(self)
		next_year()


## Summer: players finish, learn and arrive.
func next_year() -> void:
	Bench.signed(self)
	var free: Array[Team] = []
	for team in teams:
		var expected := team.preseason_rank
		for player: Player in team.roster.duplicate():
			_close_year(team, player)
			if player.years_left() <= 0:
				team.roster.erase(player)
				continue
			Development.summer(self, team, player)
			_older(player)
		for one: Recruit in commits_of(team):
			var player := one.player
			if one.from != "":
				_close_year(team_by_id(one.from), player)
			Development.summer(self, team, player)
			_older(player)
			player.transferred = player.transferred or one.from != ""
			player.scouted = 1.0
			player.pay = roundi(one.race.side(team.id)["money"])
			player.number = 0
			team.roster.append(player)
		while team.roster.size() < 11:
			var walk_on := PlayerMaker.make(self, PlayerMaker.level_at(team.prestige) - 13.0, Player.POSITIONS[rng.randi() % 5], 1)
			walk_on.potential = mini(walk_on.potential, walk_on.overall() + 4)
			team.roster.append(walk_on)
		PlayerMaker.give_numbers(team)
		# A program grows by winning more than people thought, and drifts back to what its conference is.
		var pull := (float(conference(team.conference)["strength"]) - team.prestige) * 0.02
		var stage := national.reached(team.id)
		team.prestige = clampf(team.prestige + (expected - team.power_rank) * 0.035 * (1.0 + maxf(Bench.gives(team, "fame"), -0.5) * signf(expected - team.power_rank)) + maxf(stage, 0.0) * 0.4 + pull, 5.0, 99.0)
		team.facilities = clampi(team.facilities + roundi((team.prestige - team.facilities) * 0.06 + rng.randfn(0.0, 1.5)), 10, 99)
		Development.coach(self, team)
		if _change_coach(team):
			free.append(team)
		team.forget()
	Bench.summer(self, free)
	recruits.clear()
	forget_recruits()
	year += 1
	prepare_season()
	add_news("A new season: %s." % season_text())


func _close_year(team: Team, player: Player) -> void:
	player.career.append({"year": year, "team_id": team.id, "team": team.school, "class": player.year_text(), "overall": player.overall(), "redshirt": player.redshirting, "stats": player.stats})
	player.stats = {}


func _older(player: Player) -> void:
	player.age += 1
	if player.redshirting:
		player.redshirted = true
		player.redshirting = false
	else:
		player.year += 1
	player.forget()


## True if the school has a new head coach. The user himself stays as long as he likes.
func _change_coach(team: Team) -> bool:
	var leaves := team != user_team and team.coach.age >= 70 and rng.randf() < 0.35
	var fired := team != user_team and team.power_rank > team.preseason_rank + 70 and rng.randf() < 0.3
	if leaves or fired:
		var old := team.coach.name
		team.coach = PlayerMaker.coach(self, team.prestige)
		if team == user_team or team.prestige > 85:
			add_news("%s %s %s. The new coach is %s." % [old, "retires from" if leaves else "is out at", team.school, team.coach.name], [team])
	return leaves or fired


# --- Saving ---

func to_dict() -> Dictionary:
	var data := {"version": VERSION}
	for key: String in ["name", "pack", "rules", "sponsors", "tournament_name", "conferences", "start_date", "first_year", "year", "day", "phase", "news", "history", "director", "is_fired", "staff_recruits", "recruiting_week", "recruit_level", "wire", "lied_to", "talks_left", "farewell", "coach_goals", "coach_market", "coach_decides", "sandbox", "_next_id"]:
		data[key] = get(key)
	# The average team as it was when the season began: a loaded save has to go on with the same one.
	data["mean"] = average_strength()
	data["user"] = user_team.id if user_team else ""
	# Whole 64-bit numbers don't survive as JSON numbers.
	data["rng"] = [str(rng.seed), str(rng.state)]
	data["teams"] = teams.map(func(team: Team) -> Dictionary: return team.to_dict())
	data["fixtures"] = fixtures.map(func(fixture: Fixture) -> Dictionary: return fixture.to_dict())
	data["recruits"] = recruits.map(func(one: Recruit) -> Dictionary: return one.player.to_dict())
	data["trail"] = trail.to_dict() if trail else {}
	data["leaving"] = leaving.map(func(entry: Array) -> Array: return [entry[0].id, entry[1].id])
	var brackets := {}
	for id: String in conference_brackets:
		brackets[id] = (conference_brackets[id] as Bracket).to_dict()
	data["conference_brackets"] = brackets
	if national:
		data["national"] = national.to_dict()
	return data


static func from_dict(data: Dictionary) -> League:
	if int(data.get("version", 0)) != VERSION:
		return null
	var league := League.new()
	for key: String in ["name", "pack", "rules", "tournament_name", "start_date", "news", "history", "director", "is_fired", "staff_recruits", "recruit_level", "farewell"]:
		league.set(key, data[key])
	for key: String in ["first_year", "year", "day", "phase", "recruiting_week", "talks_left", "_next_id"]:
		league.set(key, int(data[key]))
	for entry: Dictionary in league.news:
		entry["day"] = int(entry["day"])
		entry["year"] = int(entry["year"])
	for entry: Dictionary in league.history:
		entry["year"] = int(entry["year"])
	league.coach_goals = (data.get("coach_goals", []) as Array).map(func(goal: Array) -> Array: return [goal[0], goal[1], int(goal[2]), int(goal[3])])
	league.coach_market = (data.get("coach_market", []) as Array).map(func(list: Array) -> Array: return list.map(func(one: Dictionary) -> Dictionary: return BseCoachTree.from_save(one)))
	league.coach_decides = data.get("coach_decides", false)
	league.sandbox = data.get("sandbox", false)
	league._mean = float(data.get("mean", -1.0))
	league.sponsors.assign(data["sponsors"])
	for entry: Dictionary in data["conferences"]:
		entry["strength"] = int(entry["strength"])
		league.conferences.append(entry)
	league.wire = data.get("wire", [])
	for entry: Dictionary in league.wire:
		entry["day"] = int(entry["day"])
		entry["player"] = int(entry["player"])
	league.lied_to = (data.get("lied_to", []) as Array).map(func(id: Variant) -> int: return int(id))
	var loader := LeagueLoader.new()
	league.names = loader.read(league.pack, "names.json")
	league.odds = PlayerRandomizer.read(league.pack)
	if league.odds.is_empty():
		league.odds = PlayerRandomizer.usual()
	Brands.use(league.pack)
	LeagueLoader.in_use = league.pack
	for entry: Dictionary in data["teams"]:
		league.teams.append(Team.from_dict(entry))
	league.user_team = league.team_by_id(str(data["user"]))
	for entry: Dictionary in data["fixtures"]:
		league.fixtures.append(Fixture.from_dict(entry, league))
	for entry: Array in data["leaving"]:
		var team := league.team_by_id(str(entry[0]))
		league.leaving.append([team, team.find(int(entry[1]))])
	for id: String in data["conference_brackets"]:
		league.conference_brackets[id] = Bracket.from_dict(data["conference_brackets"][id])
	if data.has("national"):
		league.national = Bracket.from_dict(data["national"])
	# Saves from before there were 3D players.
	for team in league.teams:
		for player in team.roster:
			PlayerRandomizer.fill(player, "%d/%s" % [player.id, player.full_name()], league.odds)
	league.rng.seed = int(data["rng"][0])
	league.rng.state = int(data["rng"][1])
	if data.has("trail"):
		var desk := CourtDesk.new()
		desk.league = league
		league.trail = BseRecruiting.from_dict(data["trail"], desk)
		for entry: Dictionary in data["recruits"]:
			var player := Player.from_dict(entry)
			league.recruits.append(Recruit.make(player, league.trail.race(player.id)))
		desk.meet()
	else:
		var news := league.news.duplicate()
		Recruiting.mend(league, data["recruits"], data.get("board", []))
		league.news = news
		league.give_tiers()
	for one in league.recruits:
		PlayerRandomizer.fill(one.player, "%d/%s" % [one.player.id, one.player.full_name()], league.odds)
	Bench.mend(league)
	# Not the luck of the games: a loaded league plays the same game another way.
	league.luck.randomize()
	return league


func save(path: String) -> Error:
	# First beside the old one, so that a crash never leaves half a save.
	var file := FileAccess.open_compressed(path + ".new", FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(to_dict(), "", false, true))
	file.close()
	return DirAccess.rename_absolute(path + ".new", path)


static func load_save(path: String) -> League:
	var file := FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if file == null:
		return null
	var data: Variant = JSON.parse_string(file.get_as_text())
	return from_dict(data) if data is Dictionary else null
