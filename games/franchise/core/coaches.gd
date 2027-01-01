class_name Coaches
extends RefCounted
## The coaches of the teams: a head coach and two assistants each, who get better by winning, learn skills (see BseCoachTree
## and data/coaches_*.json, the pros have their own) and change jobs in the summer. The user is the head coach of his team. His assistants learn on
## their own, and so does everybody else.

const PLAYED := {"football_college": 12, "baseball_college": 56, "football_pro": 17, "baseball_pro": 162, "basketball_pro": 82}
## Pros: who counts as a top team.
const BEST := 10
## Basketball: which ratings a skill makes grow.
const LEARNS := {"learn_shot": ["Layup", "Post moves", "Mid-range", "Three-point", "Free throw"], "learn_ball": ["Ball handling", "Passing"], "learn_guard": ["Perimeter defense", "Interior defense", "Steal", "Block", "Offensive rebound", "Defensive rebound"], "learn_mind": ["Offensive IQ", "Defensive IQ"], "learn_body": ["Dunk", "Strength", "Vertical", "Speed", "Stamina"]}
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
static var _taught := {}


static func tree(w: World) -> BseCoachTree:
	var key := w.edition() + "/" + w.pack
	if not _trees.has(key):
		var own := "" if w.pack == "" or BseMods.is_file(w.pack) else w.pack.path_join("coaches.json")
		_trees[key] = BseCoachTree.read("res://data/coaches_%s.json" % (w.sport if w.college else w.edition()), own)
	return _trees[key]


## What a team's coaches add to something, next to the others.
static func gives(club: Club, effect: String) -> float:
	return float(club.gives.get(effect, 0.0)) if club else 0.0


## What they add to one game, in parts of what playing at home is worth.
static func edge(club: Club, other: Club, at_home: bool, game: Dictionary) -> float:
	if club.gives.is_empty():
		return 0.0
	return gives(club, "home" if at_home else "road") + (gives(club, "prep") if is_top(other) else 0.0) + (gives(club, "big") if is_big(game) else 0.0) + (gives(club, "rival") if club.division != "" and club.division == other.division and club.group == other.group else 0.0)


## A ranked team in college, one of the best ten in the pros.
static func is_top(club: Club) -> bool:
	return club.rank > 0 and (club.rank <= BEST or club.home.ends_with("college"))


static func is_big(game: Dictionary) -> bool:
	return game.has("series") or game.has("title")


## How fast a player learns under his coaches. 1 is usual.
static func learning(w: World, man: Man) -> float:
	var club := man.club
	if club == null or club.gives.is_empty():
		return 1.0
	var sum := 1.0 + gives(club, "learn")
	if w.college:
		sum += gives(club, "learn_new" if man.year <= 1 else "learn_old")
	elif man.age < 25:
		sum += gives(club, "learn_new")
	elif man.age > 30:
		sum += gives(club, "learn_old")
	if not w.college and man in club.pool:
		sum += gives(club, "learn_farm")
	if w.sport == Sport.FOOTBALL:
		sum += gives(club, "learn_def" if man.place in Sport.DEFENSE else ("learn_off" if not man.place in ["K", "P"] else ""))
	elif w.sport == Sport.BASEBALL:
		sum += gives(club, "learn_arm" if man.place in ["SP", "RP"] else "learn_bat")
	return clampf(sum, 0.6, 1.5)


## Basketball: the same for one rating, on top of it.
static func practice(club: Club, rating: String) -> float:
	if club == null or club.gives.is_empty():
		return 1.0
	if _taught.is_empty():
		for effect: String in LEARNS:
			for name: String in LEARNS[effect]:
				_taught[name] = effect
	return clampf(1.0 + gives(club, _taught.get(rating, "")), 0.6, 1.5)


# Who coaches where

## Gives every school its coaches if it has none, and works out what they are worth.
static func mend(w: World) -> void:
	for club in w.clubs:
		if club.staff.is_empty():
			for job in 3:
				club.staff.append(_someone(w, club, job))
	_first_books(w)
	if w.coach_goals.is_empty():
		_goals(w)
		# In the middle of a season what has been won already counts.
		w.coach_goals[0][3] = mini(w.user.won, w.coach_goals[0][2])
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
		# Who has run his team for years already has learned something.
		return tree(w).new_coach(_name(w), 34, YOUNG + mini(w.history.size() * 3, 12), 0, w.rng)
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
	return SEASON if w.phase == "playoffs" or (w.phase == "season" and (w.trail.week > 0 if w.trail else w.cursor > 0)) else ""


## What the team can pay its assistants a year, in thousands. Famous schools and rich ball clubs have more.
static func budget(w: World) -> int:
	var at := remap(w.user.level, 55.0, 95.0, 20.0, 38.0)
	if not w.college:
		at = remap(clampf(w.user.budget, 120.0, 260.0), 120.0, 260.0, 26.0, 34.0) if w.sport == Sport.BASEBALL else 30.0
	var usual := {"xp": BseCoachTree.xp_for(roundi(at)), "name": "", "face": 0}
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
	var old: Dictionary = w.user.staff[job]
	old["was"] = "Let go by you"
	old["years"] = 0
	list.append(old)
	coach["years"] = 0
	coach["seat"] = job
	w.user.staff[job] = coach
	if from:
		var seat := from.staff.find_custom(func(one: Dictionary) -> bool: return one["name"] == coach["name"])
		if seat > 0:
			_hire(w, from, seat)
	_takes_over(w, w.user, job)
	measure(w)
	w.tell("%s is your new %s%s." % [coach["name"], title(w, job).to_lower(), _with_book(w, coach, job)])
	return ""


## New names every summer: most without a job, some who work for a school that is no more famous than the user's.
static func _market(w: World) -> void:
	w.coach_market = [[]]
	var football := w.sport == Sport.FOOTBALL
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
					one["was"] = "Works at %s" % club.city if w.college else "Coaches the %s" % club.name
					list.append(one)
				continue
			var at := clampi(roundi(w.rng.randfn(24.0 + (w.user.level - mean) * 0.35, 8.0)), 3, 45)
			var one := tree(w).grown_coach(_name(w), clampi(roundi(29.0 + at * 0.6 + w.rng.randfn(0, 6)), 25, 64), at, job, w.rng)
			one["was"] = ["Between jobs", "Was on TV last year", "High school coach" if w.college else "College coach", "Back from retirement" if one["age"] > 55 else "Played pro ball", "Ran a summer camp" if w.college else "Worked for the league"][w.rng.randi_range(0, 4)]
			list.append(one)
		if football:
			for one: Dictionary in list:
				if not one.has("book"):
					one["book"] = _new_book(w, job, one, list)
		list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["xp"] > b["xp"])
		w.coach_market.append(list)


# Experience

static func after_game(w: World, game: Dictionary, post: bool) -> void:
	if game["home_score"] == game["away_score"]:
		return
	var played: float = PLAYED[w.edition()]
	var home: bool = game["home_score"] > game["away_score"]
	var won: Club = game["home"] if home else game["away"]
	var lost: Club = game["away"] if home else game["home"]
	var done := {"wins": 1}
	# A season of baseball has many more games, so each one is worth less.
	var xp := WIN / played
	if is_top(lost):
		done["ranked"] = 1
		xp += RANKED * minf(12.0 / played, 1.0)
	if post:
		done["post"] = 1
		# The pros play best of seven, so there are many more of these.
		xp += POST * (1.0 if w.sport == Sport.FOOTBALL else (0.4 if w.college else 0.25))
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

## What the team wants this season. Each one that is reached brings experience.
static func _goals(w: World) -> void:
	if not w.college:
		_pro_goals(w)
		return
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


static func _pro_goals(w: World) -> void:
	var fame := 1.0 - Season.by_power(w).find(w.user) / float(w.clubs.size())
	var most: Array = {Sport.FOOTBALL: [5.0, 11.0, 1.0, 4.0], Sport.BASEBALL: [68.0, 94.0, 14.0, 28.0], Sport.BASKETBALL: [24.0, 53.0, 6.0, 14.0]}[w.sport]
	var wins := roundi(lerpf(most[0], most[1], fame))
	var top := roundi(lerpf(most[2], most[3], fame))
	w.coach_goals = [["Win %d games" % wins, "wins", wins, 0], ["Beat top ten teams" if top > 1 else "Beat a top ten team", "ranked", top, 0]]
	if fame > 0.7:
		w.coach_goals.append(["Win a playoff game", "post", 1, 0])
	elif fame > 0.35:
		w.coach_goals.append(["Make the playoffs", "seeded", 1, 0])
	else:
		w.coach_goals.append(["Fully scout 10 prospects", "eyes", 10, 0])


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
			w.later.append("%s leaves your staff to be the %s of %s%s." % [row[1]["name"], title(w, 0).to_lower(), "" if w.college else "the ", club.full()])
		_hire(w, from, job)
	_goals(w)
	_market(w)
	measure(w)


static func _hire(w: World, club: Club, job: int) -> void:
	club.staff[job] = _someone(w, club, job, true)
	if w.sport == Sport.FOOTBALL and job > 0:
		club.staff[job].erase("book")
		club.staff[job]["book"] = _new_book(w, job, club.staff[job], [])
		_takes_over(w, club, job)
	if club == w.user:
		w.later.append("%s is your new %s (level %d)%s." % [club.staff[job]["name"], title(w, job).to_lower(), BseCoachTree.level(club.staff[job]), _with_book(w, club.staff[job], job)])


# Football: a coordinator calls the plays, out of a book that is his own. It comes and goes with him.

## Every coordinator has a book from the first day on. The one for the offense knows the one his club plays with.
static func _first_books(w: World) -> void:
	if w.sport != Sport.FOOTBALL:
		return
	var used := {}
	for club in w.clubs:
		if Playbook.book(club.book).is_empty():
			club.book = Playbook.first(club.id, w.college)
		for job in range(1, club.staff.size()):
			var coach: Dictionary = club.staff[job]
			if job == 1 and (not coach.has("book") or Playbook.book(coach["book"]).is_empty()):
				coach["book"] = club.book
			elif job == 2 and not DefenseBook.has(str(coach.get("book", ""))):
				# As long as there are some that nobody has.
				var all := DefenseBook.ids()
				var at := all.find(DefenseBook.first(club.id))
				for step in all.size():
					if not used.has(all[(at + step) % all.size()]):
						at = (at + step) % all.size()
						break
				coach["book"] = all[at]
				used[all[at]] = true
		if club.staff.size() > 1:
			club.book = club.staff[1]["book"]
	for job in range(1, w.coach_market.size()):
		for coach: Dictionary in w.coach_market[job]:
			if not coach.has("book"):
				coach["book"] = _new_book(w, job, coach, w.coach_market[job])


## The book of somebody new: one that no club and nobody on the list has, as long as there is one. It follows from his name.
static func _new_book(w: World, job: int, coach: Dictionary, list: Array) -> String:
	var all: Array = Playbook.all(w.college).map(func(one: Dictionary) -> String: return one["id"]) if job == 1 else DefenseBook.ids()
	var used := {}
	for club in w.clubs:
		if club.staff.size() > job and not is_same(club.staff[job], coach):
			used[club.staff[job].get("book", "")] = true
	var listed := {}
	for other: Dictionary in list:
		listed[other.get("book", "")] = true
	var open := all.filter(func(id: String) -> bool: return not used.has(id) and not listed.has(id))
	if open.is_empty():
		open = all.filter(func(id: String) -> bool: return not listed.has(id))
	if open.is_empty():
		open = all
	return open[posmod(hash(coach["name"]), open.size())]


static func _takes_over(w: World, club: Club, job: int) -> void:
	if w.sport == Sport.FOOTBALL and job == 1:
		Playbook.brings(w, club, club.staff[1]["book"])


static func _with_book(w: World, coach: Dictionary, job: int) -> String:
	if w.sport != Sport.FOOTBALL or job == 0:
		return ""
	var one := book_of(coach, job)
	return " and brings the %s playbook, %s" % [one["name"], one["style"]]


## The playbook of a coordinator.
static func book_of(coach: Dictionary, job: int) -> Dictionary:
	return Playbook.book(coach["book"]) if job == 1 else DefenseBook.book(coach["book"])


## A school that wants to play another offense finds somebody who teaches it.
static func new_offense(w: World, club: Club, id: String) -> void:
	club.staff[1] = _someone(w, club, 1, true)
	club.staff[1]["book"] = id
	_takes_over(w, club, 1)
