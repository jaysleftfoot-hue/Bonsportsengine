class_name Playbook
extends RefCounted
## The football playbooks in data/playbooks.json, and what a club gets out of the one it uses.
## A book says how often each kind of play is called, and which plays there are from which formation.

const RUNS: Array[String] = ["inside", "outside", "option", "quarterback"]
const PASSES: Array[String] = ["quick", "middle", "deep", "screen", "action"]
const KIND_NAMES := {"inside": "Inside runs", "outside": "Outside runs", "option": "Options", "quarterback": "Quarterback runs", "quick": "Quick passes", "middle": "Middle passes", "deep": "Deep passes", "screen": "Screens", "action": "Play fakes"}
## The strength each kind of play lives from, see GridSim.units().
const NEEDS := {"inside": "power", "outside": "burst", "option": "legs", "quarterback": "legs", "quick": "short", "middle": "sense", "deep": "deep", "screen": "burst", "action": "run"}
const NEED_NAMES := {"power": "Strength up front", "burst": "Fast backs", "legs": "A quarterback who can run", "short": "An accurate quarterback", "sense": "A quarterback who reads defenses", "deep": "A strong, deep arm", "run": "A good running game"}
## How many stars the user may give.
const STARS := 20
## The share of runs an ordinary book calls.
const ORDINARY := {false: 0.43, true: 0.50}

## The families of formations.
const GROUPS: Array[String] = ["under", "gun", "empty", "pistol", "shoot", "bone", "wing", "wild"]

static var data := {}
static var _books := {}
static var _pools := {}
static var _lock := Mutex.new()


static func read() -> void:
	if not data.is_empty():
		return
	data = JSON.parse_string(FileAccess.get_file_as_string("res://data/playbooks.json"))
	for level: String in ["pro", "college"]:
		for book: Dictionary in data[level]:
			_ready_book(book)
			_books[book["id"]] = book


## A play that looks like another one: a counter, a reverse, a draw, or a fake run before a pass.
static func fakes(play: String) -> bool:
	if data["plays"][play]["kind"] == "action":
		return true
	for word: String in ["Counter", "Reverse", "Trap", "Draw", "Delay", "End Around", "Fake", "Flea", "Sluggo", "Out and Up"]:
		if word in play:
			return true
	return false


static func _ready_book(book: Dictionary) -> void:
	var mix: Dictionary = book["mix"]
	var has := {}
	var many := 0
	for formation: String in book["pages"]:
		many += (book["pages"][formation] as Array).size()
		for play: String in book["pages"][formation]:
			has[data["plays"][play]["kind"]] = true
	book["many"] = many
	var run := 0.0
	var all := 0.0
	for kind: String in mix:
		if not has.has(kind):
			mix[kind] = 0.0
		all += float(mix[kind])
		run += float(mix[kind]) if kind in RUNS else 0.0
	book["run"] = run / all


## The cards of a book, made the first time somebody calls a play from it.
static func _shuffle(book: Dictionary) -> Dictionary:
	# Leagues can be simmed side by side, each on a thread of its own, and all of them use these books.
	_lock.lock()
	var decks: Dictionary = book["decks"] if book.has("decks") else _shuffle_new(book)
	_lock.unlock()
	return decks


static func _shuffle_new(book: Dictionary) -> Dictionary:
	var decks := {}
	for formation: String in book["pages"]:
		for play: String in book["pages"][formation]:
			var kind: String = data["plays"][play]["kind"]
			if not decks.has(kind):
				decks[kind] = []
			var card := {"play": play, "formation": formation, "kind": kind, "about": data["plays"][play], "to": _pool(play, formation),
				"cue": data["formations"].keys().find(formation), "group": GROUPS.find(data["formations"][formation]["group"]), "sort": (RUNS + PASSES).find(kind), "fake": fakes(play)}
			# What the book is known for comes up more often.
			for i in 2 if play in book["signature"] else 1:
				decks[kind].append(card)
	book["decks"] = decks
	return decks


## Makes the cards of all books at once, so that leagues that play side by side needn't wait for each other.
static func warm() -> void:
	for id: String in _books:
		_shuffle(_books[id])


## Who gets the ball on a pass: [position, how many-th there, how often].
static func _pool(play: String, formation: String) -> Array:
	var key := play + formation
	if _pools.has(key):
		return _pools[key]
	var found: Array = []
	var one: Dictionary = data["plays"][play]
	if one.has("catchers"):
		var men: Array = data["formations"][formation]["men"]
		var seen := {}
		var line := 0
		var back := 0
		# Widest man first, like the routes.
		var order := range(men.size())
		order.sort_custom(func(a: int, b: int) -> bool: return absf(men[a][1]) > absf(men[b][1]) if absf(absf(men[a][1]) - absf(men[b][1])) > 0.01 else a < b)
		for i: int in order:
			var place: String = men[i][0]
			var number := int(seen.get(place, 0))
			seen[place] = number + 1
			var route := ""
			if place in ["WR", "TE"] or float(men[i][2]) > -2.5 and not place in ["HB", "FB"]:
				route = one["catchers"][mini(line, 4)]
				line += 1
			else:
				route = one["backs"][mini(back, one["backs"].size() - 1)]
				back += 1
			var base: float = {"WR": [0.235, 0.205, 0.155, 0.10, 0.07], "TE": [0.17, 0.07, 0.03], "HB": [0.11, 0.05, 0.03], "FB": [0.05, 0.02]}.get(place, [0.05])[mini(number, 1 if place == "FB" else 2)]
			base *= float({"block": 0.0, "under": 0.1, "fake": 0.15, "screen": 7.0, "bubble": 5.0, "tunnel": 6.0, "leak": 3.0, "choice": 1.5, "wheel": 1.3, "post": 1.15}.get(route, 1.0))
			if base > 0.0:
				found.append([place, number, base])
	_pools[key] = found
	return found


static func all(college: bool) -> Array:
	read()
	return data["college" if college else "pro"]


static func book(id: String) -> Dictionary:
	return _books.get(id, {})


static func of(club: Club) -> Dictionary:
	return _books[club.book]


## The book a club starts with. A club without one in the files gets one that always stays the same.
static func first(club_id: String, college: bool) -> String:
	for one: Dictionary in all(college):
		if one["team"] == club_id:
			return one["id"]
	var list := all(college)
	return list[posmod(hash(club_id), list.size())]["id"]


static func with_style(college: bool, style: String) -> Dictionary:
	for one: Dictionary in all(college):
		if one["style"] == style:
			return one
	return {}


## How much two books have in common, 0 to 1.
static func likeness(a: Dictionary, b: Dictionary) -> float:
	if a["id"] == b["id"]:
		return 1.0
	var mine := {}
	for page: String in a["pages"]:
		for play: String in a["pages"][page]:
			mine[play] = true
	var both := 0
	var theirs := {}
	for page: String in b["pages"]:
		for play: String in b["pages"][page]:
			if not theirs.has(play):
				theirs[play] = true
				both += int(mine.has(play))
	var plays := both / float(maxi(mini(mine.size(), theirs.size()), 1))
	var pages := (a["pages"] as Dictionary).keys().filter(func(page: String) -> bool: return b["pages"].has(page)).size() / float(mini(a["pages"].size(), b["pages"].size()))
	return clampf(plays * 0.42 + pages * 0.33 + (0.2 if a["style"] == b["style"] else 0.0), 0.0, 0.95)


## What the players would know of another book on the first day.
static func would_know(from: String, known: float, to: Dictionary) -> float:
	return clampf(known * likeness(book(from), to) + 18.0, 25.0, maxf(known, 25.0))


## The same for the user's club. Trying a few books on one day doesn't make it forget more.
static func would_you_know(w: World, to: Dictionary) -> float:
	if not w.old_book.is_empty() and w.old_book[0] == w.today:
		return w.old_book[2] if to["id"] == w.old_book[1] else would_know(w.old_book[1], w.old_book[2], to)
	return w.user.known if to["id"] == w.user.book else would_know(w.user.book, w.user.known, to)


## How well the players suit a book, 0 to 100. 50 is an ordinary team.
static func fit(w: World, club: Club, one: Dictionary) -> int:
	var u := w.unit_z(club)
	var sum := 0.0
	var parts := 0.0
	for kind: String in one["mix"]:
		sum += float(one["mix"][kind]) * float(u[NEEDS[kind]])
		parts += float(one["mix"][kind])
	return clampi(roundi(50.0 + 20.0 * sum / maxf(parts, 0.01)), 5, 99)


## What the book needs most, best known first: [strength, share of the plays].
static func needs(one: Dictionary) -> Array:
	var sum := {}
	for kind: String in one["mix"]:
		sum[NEEDS[kind]] = float(sum.get(NEEDS[kind], 0.0)) + float(one["mix"][kind])
	var rows: Array = []
	for name: String in sum:
		rows.append([name, sum[name]])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	return rows


## The plays of a book by kind, with the user's stars coming up more often.
static func decks(one: Dictionary, stars: Array) -> Dictionary:
	var plain := _shuffle(one)
	if stars.is_empty():
		return plain
	var made := {}
	for kind: String in plain:
		made[kind] = (plain[kind] as Array).duplicate()
		var more: Array = made[kind].filter(func(card: Dictionary) -> bool: return card["play"] in stars)
		for card: Dictionary in more:
			made[kind].append(card)
			made[kind].append(card)
	return made


## The next play. shift moves the run share, on the scale of odds.
static func call_play(rng: RandomNumberGenerator, one: Dictionary, deck: Dictionary, shift: float, down: int, need: int, depth: int, bait := 0.0) -> Dictionary:
	var run: float = one["run"]
	var odds := run / maxf(1.0 - run, 0.01) * shift
	var kinds := PASSES
	var much: Array = [1.0, 1.0, 1.0, 1.0, 1.0]
	if rng.randf() < odds / (1.0 + odds):
		kinds = RUNS
		much = [1.6, 0.7, 1.0, 1.8] if need <= 2 else [1.0, 1.0, 1.0, 1.0]
	else:
		much = [[1.8, 1.0, 0.45, 1.6, 0.9], [1.0, 1.0, 1.0, 1.0, 1.0], [0.55, 1.05, 2.0, 0.6, 1.2]][depth]
		if need >= 8 and down >= 2:
			much[0] *= 0.6
			much[1] *= 1.5
			much[4] *= 0.5
		elif need <= 3:
			much[0] *= 1.4
			much[4] *= 1.3
	var mix: Dictionary = one["mix"]
	var sum := 0.0
	if kinds == PASSES:
		# Whoever has shown the run often enough fakes it now.
		much[4] *= 1.0 + bait
	for i in kinds.size():
		much[i] *= float(mix.get(kinds[i], 0.0))
		sum += much[i]
	var roll := rng.randf() * sum
	for i in kinds.size():
		roll -= much[i]
		if roll <= 0.0 and much[i] > 0.0:
			return deck[kinds[i]][rng.randi_range(0, deck[kinds[i]].size() - 1)]
	for kind: String in deck:
		return deck[kind][0]
	return {}


## How a club defends when nobody tells it: [coverage, blitz], 0 to 2 each. Always the same for the same club.
static func habits(club: Club) -> Vector2i:
	var number := absi(hash(club.id + "defense"))
	return Vector2i(number % 3, number / 3 % 3)


## An AI club's whole plan against this opponent, in the order of World.plan.
static func plan_against(w: World, club: Club, other: Club) -> Array:
	var their := of(other)["run"] as float - float(ORDINARY[w.college])
	var habit := habits(club)
	return [1, 1, 1, 0 if their > 0.09 else (2 if their < -0.09 else 1), habit.x, habit.y]


## Another book for the user's club.
static func change(w: World, id: String) -> String:
	var club := w.user
	if id == club.book:
		return "That's the book you already use."
	var to := book(id)
	var known := would_you_know(w, to)
	if w.old_book.is_empty() or w.old_book[0] != w.today:
		w.old_book = [w.today, club.book, club.known]
	club.known = known
	club.book = id
	w.stars = w.stars.filter(func(play: String) -> bool: return has(to, play))
	w.tell("You change to the %s playbook, %s. Your players know %d percent of it." % [to["name"], to["style"], roundi(club.known)])
	return "You now use %s." % to["name"]


static func has(one: Dictionary, play: String) -> bool:
	for page: String in one["pages"]:
		if play in one["pages"][page]:
			return true
	return false


## A week of practice: every club learns its book, a clever offense faster.
static func week(w: World) -> void:
	for club in w.clubs:
		var clever := 0.0
		var men: Array = club.fit("QB").slice(0, 1) + club.fit("WR").slice(0, 2) + club.fit("C").slice(0, 1)
		for man: Man in men:
			clever += float(man.ratings.get("Awareness", 70)) / men.size()
		club.known = minf(100.0, club.known + (100.0 - club.known) * 0.09 * clampf(clever / 72.0, 0.6, 1.4) * (1.0 + Coaches.gives(club, "know")))


## Between two seasons players leave and forget, and a school that keeps losing tries something else. A pro club keeps its own.
static func summer(w: World) -> void:
	for club in w.clubs:
		club.known = maxf(40.0, club.known - (11.0 if w.college else 6.0))
		if club == w.user or not w.college or club.share() > 0.34 or w.rng.randf() > 0.35:
			continue
		# The best fit out of a few.
		var best := {}
		var top := -1.0
		for i in 6:
			var one: Dictionary = all(true)[w.rng.randi_range(0, all(true).size() - 1)]
			var good := fit(w, club, one) + w.rng.randf_range(0, 12)
			if good > top and one["id"] != club.book:
				top = good
				best = one
		if not best.is_empty():
			club.known = would_know(club.book, club.known, best)
			club.book = best["id"]
			if club.group == w.user.group:
				w.later.append("%s has a new offense: %s, %s." % [club.city, best["name"], best["style"]])
