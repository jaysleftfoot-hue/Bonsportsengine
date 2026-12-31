class_name Bench
extends RefCounted
## The coaches of every school: the head coach and two assistants, what they learn (BseCoachTree with coaches.json of the
## league), who can be hired, and what they bring to games, practice and recruiting. The user is the head coach of his school
## and spends his own points. His assistants spend theirs as they like.
## Team.coach stays who he is, with his four ratings. Here is what he has learned on top.

const GAMES := 30.0
const WIN := 600.0
const LOSS := 200.0
const RANKED := 40.0
const POST := 60.0
const TITLE := 400.0
const GOAL := 100.0
## The user starts as a young coach with points to spend.
const YOUNG := 12
const OLD := 66
const FOR_HIRE := 8
const SEASON := "Coaches change jobs between seasons. You can hire again when the season is over."
## What playing at home is worth to every shot. The skills are counted in parts of it.
const HOME := 0.0138
const LEARNS := {"learn_shot": ["mid_range", "three_point", "free_throw"], "learn_ball": ["pass_accuracy", "ball_handle", "speed_with_ball"],
	"learn_guard": ["interior_defense", "perimeter_defense", "steal", "block", "offensive_rebound", "defensive_rebound"], "learn_mind": ["offensive_iq", "defensive_iq"],
	"learn_body": ["speed", "agility", "strength", "vertical", "stamina"]}

static var _trees := {}
static var _taught := {}


static func tree(league: League) -> BseCoachTree:
	if not _trees.has(league.pack):
		var own := LeagueLoader.file_of(league.pack, "coaches.json")
		_trees[league.pack] = BseCoachTree.read(LeagueLoader.DEFAULT_PACK.path_join("coaches.json"), "" if own.begins_with(LeagueLoader.DEFAULT_PACK) else own)
	return _trees[league.pack]


static func gives(team: Team, effect: String) -> float:
	return float(team.gives.get(effect, 0.0)) if team else 0.0


## Luck of its own: it takes nothing from the luck of the league.
static func _luck(league: League, what: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s %d %d %d" % [what, league.rng.state, league.year, league.day])
	return rng


# Who coaches where

static func mend(league: League) -> void:
	var rng := _luck(league, "coaches")
	for team in league.teams:
		if team.staff.is_empty():
			for job in 3:
				team.staff.append(_someone(league, team, job, rng))
		team.staff[0]["name"] = team.coach.name
		team.staff[0]["age"] = team.coach.age
	if league.user_team:
		if league.coach_goals.is_empty():
			_goals(league)
		if league.coach_market.is_empty():
			_market(league, rng)
	if league.teams.any(func(team: Team) -> bool: return team.gives.is_empty()):
		measure(league)


static func measure(league: League) -> void:
	var staffs := {}
	for team in league.teams:
		staffs[team.id] = team.staff
	var all := tree(league).compare(staffs)
	for team in league.teams:
		team.gives = all[team.id]


## Somebody for a job: better at the big schools.
static func _someone(league: League, team: Team, job: int, rng: RandomNumberGenerator, fresh := false) -> Dictionary:
	var at := clampi(roundi(rng.randfn(26.0 + (league.prestige_place(team) - 0.5) * 16.0 - (4.0 if job > 0 else 0.0) - (9.0 if fresh else 0.0), 5.0)), 4, 46)
	if job == 0:
		return tree(league).grown_coach(team.coach.name, team.coach.age, at, 0, rng)
	return tree(league).grown_coach(_name(league, rng), clampi(roundi(29.0 + at * 0.55 + rng.randfn(0, 5)), 25, 63), at, job, rng)


static func _name(league: League, rng: RandomNumberGenerator) -> String:
	for turn in 20:
		var name := "%s %s" % [league.names["first"][rng.randi() % (league.names["first"] as Array).size()], league.names["last"][rng.randi() % (league.names["last"] as Array).size()]]
		if not name in league.names["never"]:
			return name
	return "Sam Bonner"


## The user comes to a school: as a young coach the first time, and with everything he knows when he changes schools.
static func arrive(league: League, team: Team, from: Team) -> void:
	var rng := _luck(league, "arrive")
	mend(league)
	if from and from != team:
		var me: Dictionary = from.staff[0]
		var mine := from.coach
		from.coach = PlayerMaker.coach(league, from.prestige)
		from.staff[0] = _someone(league, from, 0, rng, true)
		team.coach = mine
		team.staff[0] = me
		me["years"] = 0
	elif from == null:
		team.coach.age = 34
		team.staff[0] = tree(league).new_coach(team.coach.name, 34, YOUNG, 0, rng)
	league.coach_goals = []
	league.coach_market = []
	mend(league)
	measure(league)


# Games

## What the coaches add to every shot of a game, for both teams. Right before it, because games are played on several threads.
static func ready(fixture: Fixture) -> void:
	var sides: Array[Team] = [fixture.home, fixture.away]
	for i in 2:
		var team := sides[i]
		var other := sides[1 - i]
		var sum := gives(team, "shoot") - gives(other, "guard")
		if not fixture.neutral:
			sum += gives(team, "home" if i == 0 else "road")
		if other.rank > 0:
			sum += gives(team, "prep")
		if fixture.kind in [Fixture.Kind.TOURNAMENT, Fixture.Kind.CONFERENCE_TOURNAMENT]:
			sum += gives(team, "big")
		team.edge = HOME * sum


static func after_game(league: League, fixture: Fixture) -> void:
	var won := fixture.winner()
	var lost := fixture.other(won)
	if won.staff.is_empty() or lost.staff.is_empty():
		return
	var done := {"wins": 1}
	var xp := WIN / GAMES
	if lost.rank > 0:
		done["ranked"] = 1
		xp += RANKED
	if fixture.kind == Fixture.Kind.TOURNAMENT:
		done["post"] = 1
		xp += POST
	won.staff[0]["won"] = int(won.staff[0]["won"]) + 1
	lost.staff[0]["beaten"] = int(lost.staff[0]["beaten"]) + 1
	_reward(league, won, xp, done)
	_reward(league, lost, LOSS / GAMES, {})
	if won == league.user_team:
		for what: String in done:
			_toward(league, what, 1)


static func _reward(league: League, team: Team, xp: float, done: Dictionary) -> void:
	var list := tree(league)
	for row: Array in list.reward(team.staff, xp, done):
		var coach: Dictionary = team.staff[row[0]]
		var by_user: bool = team == league.user_team and row[0] == 0 and not league.coach_decides
		if not by_user:
			picks(league, coach)
		if team == league.user_team:
			league.add_news("%s reaches coach level %d%s" % [coach["name"], row[1], ". You have %d points to spend." % list.points(coach) if by_user else "."], [team])


## He opens what he has earned and likes, then spends his points.
static func picks(league: League, coach: Dictionary) -> void:
	var list := tree(league)
	for id: String in [coach["kind"], coach["second"]]:
		if not list.kind(id).is_empty():
			list.open(coach, id)
	list.spend_own(coach, _luck(league, str(coach["name"])))


static func season_over(league: League, champion: Team) -> void:
	for team in league.teams:
		if not team.staff.is_empty():
			_reward(league, team, TITLE if team == champion else 0.0, {"seasons": 1, "titles": 1} if team == champion else {"seasons": 1})


## Everybody has signed: big names make coaches better known.
static func signed(league: League) -> void:
	for team in league.teams:
		var xp := 0.0
		var many := 0
		for one: Recruit in league.commits_of(team):
			if one.from == "":
				xp += [0.0, 0.0, 0.0, 8.0, 30.0, 60.0][clampi(one.player.stars, 0, 5)]
				many += int(one.player.stars >= 4)
		if xp > 0.0:
			_reward(league, team, minf(xp, 200.0), {"stars": many})
		if team == league.user_team:
			_toward(league, "stars", many)


# Practice

## How fast somebody learns under these coaches. 1 is usual.
static func learning(team: Team, player: Player) -> float:
	return clampf(1.0 + gives(team, "learn") + gives(team, "learn_new" if player.year <= 2 else "learn_old"), 0.6, 1.5)


## The same for one rating.
static func practice(team: Team, key: String) -> float:
	if _taught.is_empty():
		for effect: String in LEARNS:
			for rating: String in LEARNS[effect]:
				_taught[rating] = effect
	return 1.0 + gives(team, _taught.get(key, ""))


# Goals

static func _goals(league: League) -> void:
	var fame := league.prestige_place(league.user_team)
	var wins := roundi(lerpf(12.0, 23.0, fame))
	var ranked := roundi(lerpf(1.0, 5.0, fame))
	league.coach_goals = [["Win %d games" % wins, "wins", wins, 0], ["Beat %s" % ("a ranked team" if ranked == 1 else "%d ranked teams" % ranked), "ranked", ranked, 0],
		["Win in %s" % league.playoffs_nickname(), "post", 1, 0] if fame > 0.75 else ["Sign a four-star recruit", "stars", 1, 0]]


static func _toward(league: League, what: String, many: int) -> void:
	for goal: Array in league.coach_goals:
		if goal[1] == what and goal[3] < goal[2]:
			goal[3] = mini(int(goal[3]) + many, int(goal[2]))
			if goal[3] == goal[2]:
				league.add_news("Coaching goal reached: %s." % (goal[0] as String).to_lower(), [league.user_team])
				_reward(league, league.user_team, GOAL, {})


# Hiring

## Why nobody can be hired right now, or "".
static func closed(league: League) -> String:
	return SEASON if league.phase in [League.SEASON, League.CONFERENCE_WEEK, League.PLAYOFFS] else ""


## What the school can pay its assistants a year, in thousands. Famous schools have more.
static func budget(league: League) -> int:
	var usual := {"xp": BseCoachTree.xp_for(roundi(lerpf(20.0, 37.0, league.prestige_place(league.user_team)))), "name": "", "face": 0}
	return roundi(tree(league).pay(usual) * 1.9 * (1.0 + maxf(gives(league.user_team, "money"), 0.0)) / 10.0) * 10


## What is left for this job after the other assistant is paid.
static func room_for(league: League, job: int) -> int:
	var free := budget(league)
	for i in range(1, league.user_team.staff.size()):
		if i != job:
			free -= tree(league).pay(league.user_team.staff[i])
	return free


## Why this coach can't be hired, or "".
static func refuses(league: League, job: int, coach: Dictionary) -> String:
	if closed(league) != "":
		return closed(league)
	if tree(league).pay(coach) > room_for(league, job):
		return "He wants %s a year, and %s is left." % [money(tree(league).pay(coach)), money(maxi(room_for(league, job), 0))]
	return ""


static func money(thousands: int) -> String:
	return "$%.2fM" % (thousands / 1000.0) if thousands >= 1000 else "$%dK" % thousands


static func hire(league: League, job: int, coach: Dictionary) -> String:
	var why := refuses(league, job, coach)
	if why != "":
		return why
	var team := league.user_team
	var list: Array = league.coach_market[job]
	list.erase(coach)
	var from := league.team_by_id(str(coach.get("at", "")))
	coach.erase("at")
	coach.erase("was")
	if from:
		var seat := from.staff.find_custom(func(one: Dictionary) -> bool: return one["name"] == coach["name"])
		if seat > 0:
			_replace(league, from, seat, _luck(league, "seat"))
	var old: Dictionary = team.staff[job]
	old["was"] = "Let go by you"
	old["years"] = 0
	list.append(old)
	coach["years"] = 0
	coach["seat"] = job
	team.staff[job] = coach
	measure(league)
	league.add_news("%s joins the staff of %s." % [coach["name"], team.school], [team])
	return ""


## New names every summer: most without a job, some who work for a school that is no bigger than the user's.
static func _market(league: League, rng: RandomNumberGenerator) -> void:
	league.coach_market = [[]]
	var team := league.user_team
	var place := league.prestige_place(team)
	var smaller := league.teams.filter(func(other: Team) -> bool: return other != team and league.prestige_place(other) <= place + 0.03)
	for job in range(1, tree(league).jobs.size()):
		var list: Array = []
		for i in FOR_HIRE:
			if i % 3 == 2 and not smaller.is_empty():
				var other: Team = smaller[rng.randi_range(0, smaller.size() - 1)]
				var one: Dictionary = other.staff[job].duplicate(true)
				if not list.any(func(had: Dictionary) -> bool: return had["name"] == one["name"]):
					one["at"] = other.id
					one["was"] = "Works at %s" % other.school
					list.append(one)
				continue
			var at := clampi(roundi(rng.randfn(24.0 + (place - 0.5) * 14.0, 8.0)), 3, 45)
			var free := tree(league).grown_coach(_name(league, rng), clampi(roundi(28.0 + at * 0.6 + rng.randfn(0, 6)), 24, 64), at, job, rng)
			free["was"] = ["Between jobs", "Was on TV last year", "High school coach", "Back from retirement" if free["age"] > 55 else "Played pro ball", "Ran a summer camp"][rng.randi_range(0, 4)]
			list.append(free)
		list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["xp"] > b["xp"])
		league.coach_market.append(list)


static func _replace(league: League, team: Team, job: int, rng: RandomNumberGenerator) -> void:
	team.staff[job] = _someone(league, team, job, rng, true)
	if team == league.user_team:
		league.add_news("%s is your new %s (level %d)." % [team.staff[job]["name"], str(tree(league).jobs[job]).to_lower(), BseCoachTree.level(team.staff[job])], [team])


# The summer

## Everybody is a year older. `free` are the schools whose head coach has left: they look at the best assistants first.
static func summer(league: League, free: Array[Team]) -> void:
	var rng := _luck(league, "summer")
	var list := tree(league)
	for team in league.teams:
		if team.staff.is_empty():
			continue
		for job in team.staff.size():
			var coach: Dictionary = team.staff[job]
			coach["age"] = int(coach["age"]) + 1
			coach["years"] = int(coach["years"]) + 1
			coach["restarted"] = false
			if job > 0 and (coach["age"] >= OLD and rng.randf() < 0.4 or rng.randf() < 0.06):
				if team == league.user_team:
					league.add_news("%s, your %s, retires." % [coach["name"], str(list.jobs[job]).to_lower()], [team])
				_replace(league, team, job, rng)
	var good: Array = []
	for team in league.teams:
		for job in range(1, team.staff.size()):
			if BseCoachTree.level(team.staff[job]) >= 22:
				for turn in roundi(2.0 * float(list.nature(team.staff[job]).get("stays", 1.0))):
					good.append([team, team.staff[job]])
	for team in free:
		team.staff[0] = _someone(league, team, 0, rng, true)
		if good.is_empty() or rng.randf() < 0.5:
			continue
		var row: Array = good[rng.randi_range(0, good.size() - 1)]
		var from: Team = row[0]
		var job := from.staff.find_custom(func(one: Dictionary) -> bool: return is_same(one, row[1]))
		if from == team or job < 1:
			continue
		team.staff[0] = row[1]
		team.staff[0]["years"] = 0
		team.coach.name = row[1]["name"]
		team.coach.age = int(row[1]["age"])
		if from == league.user_team:
			league.add_news("%s leaves your staff to be the head coach of %s." % [row[1]["name"], team.school], [league.user_team, team])
		_replace(league, from, job, rng)
	league.coach_goals = []
	league.coach_market = []
