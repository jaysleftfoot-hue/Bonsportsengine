class_name Coaches
extends RefCounted
## The coaches of the schools: a head coach and two assistants each, who get better by winning, learn skills (see BseCoachTree
## and data/coaches_*.json) and change jobs in the summer. The user is the head coach of his school. His assistants learn on
## their own, and so does everybody else.

const PLAYED := {"football": 12, "baseball": 56}
const WIN := 600.0
const LOSS := 200.0
const RANKED := 60.0
const POST := 100.0
const TITLE := 400.0
const GOAL := 100.0
## The user starts as a young coach with points to spend.
const YOUNG := 12
const OLD := 66

static var _trees := {}


static func tree(w: World) -> BseCoachTree:
	var key := w.sport + "/" + w.pack
	if not _trees.has(key):
		var own := "" if w.pack == "" or BseMods.is_file(w.pack) else w.pack.path_join("coaches.json")
		_trees[key] = BseCoachTree.read("res://data/coaches_%s.json" % w.sport, own)
	return _trees[key]


## What a school's coaches add to something. 0 in the pros.
static func gives(club: Club, effect: String) -> float:
	return float(club.gives.get(effect, 0.0)) if club else 0.0


## What they add to one game, in parts of what playing at home is worth.
static func edge(club: Club, other: Club, at_home: bool, game: Dictionary) -> float:
	if club.gives.is_empty():
		return 0.0
	return gives(club, "home" if at_home else "road") + (gives(club, "prep") if other.rank > 0 else 0.0) + (gives(club, "big") if is_big(game) else 0.0)


static func is_big(game: Dictionary) -> bool:
	return game.has("series") or game.has("title")


## How fast a player learns under his coaches. 1 is usual.
static func learning(w: World, man: Man) -> float:
	var club := man.club
	if club == null or club.gives.is_empty():
		return 1.0
	var sum := 1.0 + gives(club, "learn") + gives(club, "learn_new" if man.year <= 1 else "learn_old")
	if w.sport == Sport.FOOTBALL:
		sum += gives(club, "learn_def" if man.place in Sport.DEFENSE else ("learn_off" if not man.place in ["K", "P"] else ""))
	else:
		sum += gives(club, "learn_arm" if man.place in ["SP", "RP"] else "learn_bat")
	return clampf(sum, 0.6, 1.5)


# Who coaches where

## Gives every school its coaches if it has none, and works out what they are worth.
static func mend(w: World) -> void:
	for club in w.clubs:
		if club.staff.is_empty():
			for job in 3:
				club.staff.append(_someone(w, club, job))
	if w.coach_goals.is_empty():
		_goals(w)
	if w.coach_market.is_empty():
		_market(w)
	measure(w)


static func measure(w: World) -> void:
	var staffs := {}
	for club in w.clubs:
		staffs[club.id] = club.staff
	var all := tree(w).compare(staffs)
	for club in w.clubs:
		club.gives = all[club.id]


## Somebody for a job: better at the big schools.
static func _someone(w: World, club: Club, job: int, fresh := false) -> Dictionary:
	var mean := 0.0
	for other in w.clubs:
		mean += other.level / w.clubs.size()
	var at := roundi(w.rng.randfn(26.0 + (club.level - mean) * 0.35 - (4.0 if job > 0 else 0.0) - (9.0 if fresh else 0.0), 5.0))
	if club == w.user and job == 0:
		return tree(w).new_coach(_name(w), 34, YOUNG, 0, w.rng)
	at = clampi(at, 4, 46)
	return tree(w).grown_coach(_name(w), clampi(roundi(31.0 + at * 0.55 + w.rng.randfn(0, 5)), 27, 63), at, job, w.rng)


static func _name(w: World) -> String:
	for turn in 20:
		var name := "%s %s" % [w._pick(w.own_names.get("first", World._names["first"])), w._pick(w.own_names.get("last", World._names["last"]))]
		if not name in World._names["never"]:
			return name
	return "Sam Bonner"


static func title(w: World, job: int) -> String:
	return tree(w).jobs[job]


# Hiring

const FOR_HIRE := 8
const SEASON := "Coaches change jobs between seasons. You can hire again after the last game."


## Why nobody can be hired right now, or "".
static func closed(w: World) -> String:
	return SEASON if w.phase == "playoffs" or (w.phase == "season" and w.trail and w.trail.week > 0) else ""


## What the school can pay its assistants a year, in thousands. Famous schools have more.
static func budget(w: World) -> int:
	var usual := {"xp": BseCoachTree.xp_for(roundi(remap(w.user.level, 55.0, 95.0, 20.0, 38.0))), "name": "", "face": 0}
	return roundi(tree(w).pay(usual) * 1.9 * (1.0 + maxf(gives(w.user, "money"), 0.0)) / 10.0) * 10


## What the others on the staff earn, if somebody new takes this job.
static func room_for(w: World, job: int) -> int:
	var free := budget(w)
	for i in range(1, w.user.staff.size()):
		if i != job:
			free -= tree(w).pay(w.user.staff[i])
	return free


## Why this coach can't be hired, or "".
static func refuses(w: World, job: int, coach: Dictionary) -> String:
	if closed(w) != "":
		return closed(w)
	if tree(w).pay(coach) > room_for(w, job):
		return "He wants %s a year, and %s is left." % [money(tree(w).pay(coach)), money(maxi(room_for(w, job), 0))]
	return ""


static func money(thousands: int) -> String:
	return "$%.2fM" % (thousands / 1000.0) if thousands >= 1000 else "$%dK" % thousands


## The user hires somebody. The one who had the job is looking for work now, and a school that loses its man finds another.
static func hire(w: World, job: int, coach: Dictionary) -> String:
	var why := refuses(w, job, coach)
	if why != "":
		return why
	var list: Array = w.coach_market[job]
	list.erase(coach)
	var from: Club = null
	for club in w.clubs:
		if club.id == coach.get("at", ""):
			from = club
	coach.erase("at")
	coach.erase("was")
	if from:
		var seat := from.staff.find_custom(func(one: Dictionary) -> bool: return one["name"] == coach["name"])
		if seat > 0:
			_hire(w, from, seat)
	var old: Dictionary = w.user.staff[job]
	old["was"] = "Let go by you"
	old["years"] = 0
	list.append(old)
	coach["years"] = 0
	coach["seat"] = job
	w.user.staff[job] = coach
	measure(w)
	w.tell("%s is your new %s." % [coach["name"], title(w, job).to_lower()])
	return ""


## New names every summer: most without a job, some who work for a school that is no more famous than the user's.
static func _market(w: World) -> void:
	w.coach_market = [[]]
	var mean := 0.0
	for other in w.clubs:
		mean += other.level / w.clubs.size()
	var smaller := w.clubs.filter(func(club: Club) -> bool: return club != w.user and club.level <= w.user.level + 1.0)
	for job in range(1, tree(w).jobs.size()):
		var list: Array = []
		for i in FOR_HIRE:
			if i % 3 == 2 and not smaller.is_empty():
				var club: Club = smaller[w.rng.randi_range(0, smaller.size() - 1)]
				var one: Dictionary = club.staff[job].duplicate(true)
				if not list.any(func(other: Dictionary) -> bool: return other["name"] == one["name"]):
					one["at"] = club.id
					one["was"] = "Works at %s" % club.city
					list.append(one)
				continue
			var at := clampi(roundi(w.rng.randfn(24.0 + (w.user.level - mean) * 0.35, 8.0)), 3, 45)
			var one := tree(w).grown_coach(_name(w), clampi(roundi(29.0 + at * 0.6 + w.rng.randfn(0, 6)), 25, 64), at, job, w.rng)
			one["was"] = ["Between jobs", "Was on TV last year", "High school coach", "Back from retirement" if one["age"] > 55 else "Played pro ball", "Ran a summer camp"][w.rng.randi_range(0, 4)]
			list.append(one)
		list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["xp"] > b["xp"])
		w.coach_market.append(list)


# Experience

static func after_game(w: World, game: Dictionary, post: bool) -> void:
	if game["home_score"] == game["away_score"]:
		return
	var played: float = PLAYED[w.sport]
	var home: bool = game["home_score"] > game["away_score"]
	var won: Club = game["home"] if home else game["away"]
	var lost: Club = game["away"] if home else game["home"]
	var done := {"wins": 1}
	# A season of baseball has many more games, so each one is worth less.
	var xp := WIN / played
	if lost.rank > 0:
		done["ranked"] = 1
		xp += RANKED * minf(12.0 / played, 1.0)
	if post:
		done["post"] = 1
		xp += POST * (1.0 if w.sport == Sport.FOOTBALL else 0.4)
	won.staff[0]["won"] = int(won.staff[0]["won"]) + 1
	lost.staff[0]["beaten"] = int(lost.staff[0]["beaten"]) + 1
	_reward(w, won, xp, done)
	_reward(w, lost, LOSS / played, {})
	if won == w.user:
		_toward(w, "wins", 1)
		if done.has("ranked"):
			_toward(w, "ranked", 1)
		if post:
			_toward(w, "post", 1)


static func _reward(w: World, club: Club, xp: float, done: Dictionary) -> void:
	var list := tree(w)
	for row: Array in list.reward(club.staff, xp, done):
		var coach: Dictionary = club.staff[row[0]]
		var by_user: bool = club == w.user and row[0] == 0 and not w.coach_decides
		if not by_user:
			_picks(list, coach, w.rng)
		if club == w.user:
			w.tell("%s reaches coach level %d%s" % [coach["name"], row[1], ". You have %d points to spend." % list.points(coach) if by_user else "."])


## The head coach decides for himself from now on.
static func picks(w: World, coach: Dictionary) -> void:
	_picks(tree(w), coach, w.rng)
	measure(w)


## He opens what he has earned and likes, then spends his points.
static func _picks(list: BseCoachTree, coach: Dictionary, rng: RandomNumberGenerator) -> void:
	for id: String in [coach["kind"], coach["second"]]:
		if not list.kind(id).is_empty():
			list.open(coach, id)
	list.spend_own(coach, rng)


static func season_over(w: World, champion: Club) -> void:
	for club in w.clubs:
		_reward(w, club, TITLE if club == champion else 0.0, {"seasons": 1, "titles": 1} if club == champion else {"seasons": 1})


## Signing day: big names make coaches better known.
static func signed(w: World) -> void:
	var xp := {}
	var stars := {}
	for row: Array in w.signed:
		xp[row[1]] = float(xp.get(row[1], 0.0)) + [0.0, 0.0, 0.0, 5.0, 20.0, 40.0][clampi(row[2], 0, 5)]
		stars[row[1]] = int(stars.get(row[1], 0)) + int(row[2] >= 4)
	for club in w.clubs:
		if xp.has(club.id):
			_reward(w, club, minf(xp[club.id], 200.0), {"stars": stars[club.id]})
	_toward(w, "stars", int(stars.get(w.user.id, 0)))


# Goals

## What the school wants this season. Each one that is reached brings experience.
static func _goals(w: World) -> void:
	var order := w.clubs.duplicate()
	order.sort_custom(func(a: Club, b: Club) -> bool: return a.level > b.level)
	var fame := 1.0 - order.find(w.user) / float(order.size())
	var football := w.sport == Sport.FOOTBALL
	var wins := roundi(lerpf(4.0, 9.0, fame)) if football else roundi(lerpf(22.0, 37.0, fame))
	var ranked := 1 + int(fame > 0.8) if football else roundi(lerpf(2.0, 9.0, fame))
	w.coach_goals = [["Win %d games" % wins, "wins", wins, 0], ["Beat %s" % ("a ranked team" if ranked == 1 else "%d ranked teams" % ranked), "ranked", ranked, 0]]
	if fame > 0.75:
		w.coach_goals.append(["Win a postseason game", "post", 1, 0])
	else:
		w.coach_goals.append(["Sign a recruit with four stars", "stars", 1, 0])


static func _toward(w: World, what: String, many: int) -> void:
	for goal: Array in w.coach_goals:
		if goal[1] == what and goal[3] < goal[2]:
			goal[3] = mini(goal[3] + many, goal[2])
			if goal[3] == goal[2]:
				w.tell("Season goal reached: %s." % (goal[0] as String).to_lower())
				_reward(w, w.user, GOAL, {})


# The summer

## Everybody is a year older. Some stop, some are let go, and good assistants get schools of their own.
static func summer(w: World) -> void:
	var free: Array[Club] = []
	for club in w.clubs:
		for job in club.staff.size():
			var coach: Dictionary = club.staff[job]
			coach["age"] = int(coach["age"]) + 1
			coach["years"] = int(coach["years"]) + 1
			coach["restarted"] = false
			if club == w.user and job == 0:
				continue
			var stops: bool = coach["age"] >= OLD and w.rng.randf() < 0.4 or w.rng.randf() < 0.06
			var fired: bool = job == 0 and coach["years"] >= 3 and club.share() < 0.44 and w.rng.randf() < 0.45
			if not stops and not fired:
				continue
			if club == w.user:
				w.later.append("%s, your %s, retires." % [coach["name"], title(w, job).to_lower()])
			if job == 0:
				free.append(club)
			else:
				_hire(w, club, job)
	# Schools without a head coach look at the best assistants first.
	var good: Array = []
	for club in w.clubs:
		for job in range(1, club.staff.size()):
			if BseCoachTree.level(club.staff[job]) >= 22:
				for turn in roundi(2.0 * float(tree(w).nature(club.staff[job]).get("stays", 1.0))):
					good.append([club, club.staff[job]])
	for club in free:
		if good.is_empty() or w.rng.randf() < 0.5:
			club.staff[0] = _someone(w, club, 0, true)
			continue
		var row: Array = good.pop_at(w.rng.randi_range(0, good.size() - 1))
		var from: Club = row[0]
		var job := from.staff.find_custom(func(one: Dictionary) -> bool: return is_same(one, row[1]))
		if from == club or job < 1:
			club.staff[0] = _someone(w, club, 0, true)
			continue
		club.staff[0] = row[1]
		club.staff[0]["years"] = 0
		if from == w.user:
			w.later.append("%s leaves your staff to be the head coach of %s." % [row[1]["name"], club.full()])
		_hire(w, from, job)
	_goals(w)
	_market(w)
	measure(w)


static func _hire(w: World, club: Club, job: int) -> void:
	club.staff[job] = _someone(w, club, job, true)
	if club == w.user:
		w.later.append("%s is your new %s (level %d)." % [club.staff[job]["name"], title(w, job).to_lower(), BseCoachTree.level(club.staff[job])])
