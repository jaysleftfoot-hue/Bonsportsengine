class_name BseCoachTree
extends RefCounted
## What the coaches of a sport can learn. Each game brings its own file with kinds of coaches (recruiter, teacher...), each
## with a few skills of three steps, and says what a school's staff gives with gives() and compare().
## A coach is a Dictionary, so any game can save him: see new_coach(). A staff is an Array of coaches, the head coach first.
## The user spends the head coach's points. The others learn what they like.

const TOP := 50
## The level of an ordinary coach. Getting here is quick, everything after it takes longer and longer.
const USUAL := 25
const STEPS := 3
const PRICES: Array[int] = [2, 4, 6]
## Opening a kind that has to be earned first.
const OPENING := 5
## What an assistant adds to the staff, next to a head coach with the same skill: more in his own job than outside of it.
const HELP := 0.75
const ELSEWHERE := 0.35
## How he picks his skills: "" mostly his own two kinds, "deep" one skill to the end before the next, "wide" a bit of
## everything, "wild" nobody knows, him included.
## What a coach is like. learns: how fast he gets better. pay: what he asks for. stays: how likely he is to leave for a
## bigger job. helps: how much faster everybody else on the staff learns. gives: what he adds to the staff himself.
const NATURES: Array[Dictionary] = [
	{"id": "early", "name": "Early bird", "words": "First car in the lot. He learns fast.", "learns": 1.3},
	{"id": "climber", "name": "Climber", "words": "Learns very fast, and leaves for a bigger job when one opens.", "learns": 1.45, "stays": 2.5, "picks": "deep"},
	{"id": "lifer", "name": "Lifer", "words": "Bought a house next to the stadium. He never leaves for another job.", "stays": 0.0, "pay": 0.85},
	{"id": "perfect", "name": "Perfectionist", "words": "Masters one skill before he looks at the next.", "picks": "deep"},
	{"id": "handy", "name": "Handyman", "words": "Learns a little of everything.", "picks": "wide", "learns": 1.1},
	{"id": "wild", "name": "Wild card", "words": "Nobody knows what he learns next. He is better in the biggest games.", "picks": "wild", "gives": {"big": 0.15}},
	{"id": "mentor", "name": "Mentor", "words": "Everybody else on the staff learns 20% faster.", "helps": 0.2, "learns": 0.9, "pay": 1.1},
	{"id": "friend", "name": "Players' coach", "words": "His door is always open. Fewer players want to leave.", "gives": {"mood": 0.10}},
	{"id": "sergeant", "name": "Drill sergeant", "words": "Players learn 3% faster, and some can't stand him.", "gives": {"learn": 0.03, "mood": -0.06}},
	{"id": "hothead", "name": "Hothead", "words": "Gets the home crowd going. On the road he gets thrown out.", "gives": {"home": 0.18, "road": -0.10}},
	{"id": "numbers", "name": "Numbers guy", "words": "Has a spreadsheet for every ranked team.", "gives": {"prep": 0.2}, "picks": "deep"},
	{"id": "school", "name": "Old school", "words": "Older players love him. New tricks take him longer.", "learns": 0.8, "gives": {"learn_old": 0.05}, "pay": 0.9},
	{"id": "calm", "name": "Cool head", "words": "Loud places don't bother him or his players.", "gives": {"road": 0.15}},
	{"id": "bargain", "name": "Loves the game", "words": "Would do it for free, but don't tell him that.", "pay": 0.65},
]
const WATCHING := 0.8
## A second fresh start in the same season costs points for good.
const RESTART := 3

static var _needs: PackedInt32Array

var jobs: Array = ["Head coach", "Assistant coach", "Assistant coach"]
## By job: the kinds somebody with that job is most often.
var tastes: Array = []
var kinds: Array[Dictionary] = []
## What only counts against others, so the ordinary staff is worth nothing: { effect: true }.
var against := {}
## What everybody can be like. A game or a mod can bring its own list.
var natures: Array = NATURES
## What an ordinary assistant earns a year, in thousands.
var wage := 400.0
## All the experience it takes to get to each level, from level 0 on. Empty for the usual way up, see xp_for(). A game whose
## coaches learn at a pace of their own says so here, and then asks need(), level_of() and progress_of().
var curve := PackedInt32Array()
## What the others on the staff learn while the head coach learns everything.
var watching := WATCHING
var problems: Array[String] = []
var _skills := {}
var _kinds := {}


## Reads a tree. `own` is the file of a mod, whose kinds replace those with the same id and can be new.
static func read(path: String, own := "") -> BseCoachTree:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary:
		var none := BseCoachTree.new()
		none.problems.append("%s can't be read." % path)
		return none
	return make(data, JSON.parse_string(FileAccess.get_file_as_string(own)) if own != "" and FileAccess.file_exists(own) else {}, own)


## The same from what was in the files. `own` is only for the words when something is wrong with `more`.
static func make(data: Dictionary, more: Variant = {}, own := "") -> BseCoachTree:
	var tree := BseCoachTree.new()
	var list: Array = data.get("kinds", [])
	if not (more is Dictionary and (more as Dictionary).is_empty()):
		if more is Dictionary:
			for key: String in ["jobs", "tastes", "natures", "wage"]:
				if more.get(key) is Array:
					data[key] = more[key]
			for kind: Variant in more.get("kinds", []):
				if not kind is Dictionary or not kind.has("id"):
					tree.problems.append("%s: every kind needs an \"id\"." % own.get_file())
					continue
				var at := list.find_custom(func(one: Dictionary) -> bool: return one["id"] == kind["id"])
				if at >= 0:
					list[at] = (list[at] as Dictionary).merged(kind, true)
				else:
					list.append(kind)
		else:
			tree.problems.append("%s is not a list of coaches." % own.get_file())
	tree.jobs = data.get("jobs", tree.jobs)
	tree.tastes = data.get("tastes", [])
	tree.natures = data.get("natures", NATURES)
	# A league can say in its own words what somebody is like.
	var said: Dictionary = data.get("nature_words", {})
	tree.natures = tree.natures.map(func(one: Dictionary) -> Dictionary: return one.merged({"words": said[one["id"]]}, true) if said.has(one["id"]) else one)
	tree.wage = float(data.get("wage", tree.wage))
	for effect: String in data.get("against", []):
		tree.against[effect] = true
	for kind: Dictionary in list:
		if not kind.get("skills") is Array or (kind["skills"] as Array).is_empty() or not kind.has("name"):
			tree.problems.append("The kind \"%s\" needs a \"name\" and \"skills\"." % kind.get("id", "?"))
			continue
		var fine := true
		for skill: Variant in kind["skills"]:
			if not skill is Dictionary or not skill.has("id") or not skill.has("name") or not skill.get("gives") is Dictionary:
				tree.problems.append("A skill of \"%s\" needs an \"id\", a \"name\" and what it \"gives\"." % kind["name"])
				fine = false
		if not fine:
			continue
		tree.kinds.append(kind)
		tree._kinds[kind["id"]] = kind
		for skill: Dictionary in kind["skills"]:
			tree._skills[skill["id"]] = [skill, kind]
	return tree


func kind(id: String) -> Dictionary:
	return _kinds.get(id, {})


func skill(id: String) -> Dictionary:
	return _skills[id][0] if _skills.has(id) else {}


# Experience

## All the experience it takes to get to a level.
static func xp_for(level: int) -> int:
	if _needs.is_empty():
		# Worked out on the side and put there whole: several leagues may ask at the same moment.
		var needs := PackedInt32Array()
		needs.resize(TOP + 1)
		for i in range(2, TOP + 1):
			needs[i] = needs[i - 1] + (roundi(30 + 8.5 * (i - 1)) if i <= USUAL else roundi(250.0 * pow(1.12, i - USUAL)))
		_needs = needs
	return _needs[clampi(level, 0, TOP)]


static func level(coach: Dictionary) -> int:
	xp_for(1)
	var xp := int(coach["xp"])
	var at := 1
	while at < TOP and xp >= _needs[at + 1]:
		at += 1
	return at


## How far he is on the way to the next level, 0 to 1.
static func progress(coach: Dictionary) -> float:
	var now := level(coach)
	if now >= TOP:
		return 1.0
	return clampf(float(int(coach["xp"]) - xp_for(now)) / (xp_for(now + 1) - xp_for(now)), 0.0, 1.0)


## All the points a level brings: two for each, and three after the ordinary ones.
static func points_at(at: int) -> int:
	return at * 2 + maxi(at - USUAL, 0)


func points(coach: Dictionary) -> int:
	return points_at(level_of(coach)) - int(coach.get("lost", 0)) - spent(coach)


func spent(coach: Dictionary) -> int:
	var sum := (coach["opened"] as Array).size() * OPENING
	for id: String in coach["owned"]:
		if _skills.has(id):
			for i in mini(int(coach["owned"][id]), STEPS):
				sum += PRICES[i]
	return sum


## The same three for a game with a curve of its own.
func need(at: int) -> int:
	return xp_for(at) if curve.is_empty() else curve[clampi(at, 0, TOP)]


func level_of(coach: Dictionary) -> int:
	if curve.is_empty():
		return level(coach)
	var at := 1
	while at < TOP and int(coach["xp"]) >= curve[at + 1]:
		at += 1
	return at


func progress_of(coach: Dictionary) -> float:
	var now := level_of(coach)
	return 1.0 if now >= TOP else clampf(float(int(coach["xp"]) - need(now)) / (need(now + 1) - need(now)), 0.0, 1.0)


# Learning

static func step_of(coach: Dictionary, id: String) -> int:
	return int(coach["owned"].get(id, 0))


func is_open(coach: Dictionary, id: String) -> bool:
	return not kind(id).has("needs") or id in coach["opened"]


## How much of what a kind needs he has done: [how many, of how many, in words].
func deeds(coach: Dictionary, id: String) -> Array:
	var needs: Dictionary = kind(id).get("needs", {})
	var many := int(needs.get("many", 0))
	return [mini(int(coach["deeds"].get(needs.get("deed", ""), 0)), many), many, needs.get("words", "")]


## Why he can't open a kind, or "".
func shut(coach: Dictionary, id: String) -> String:
	var done := deeds(coach, id)
	if done[0] < done[1]:
		return "%s first (%d of %d)." % [done[2], done[0], done[1]]
	if points(coach) < OPENING:
		return "Opening this costs %d points, and there are %d." % [OPENING, points(coach)]
	return ""


func open(coach: Dictionary, id: String) -> bool:
	if is_open(coach, id) or shut(coach, id) != "":
		return false
	coach["opened"].append(id)
	return true


## Why he can't learn the next step of a skill, or "".
func problem(coach: Dictionary, id: String) -> String:
	if not _skills.has(id):
		return "There is no such skill."
	var at := step_of(coach, id)
	if at >= STEPS:
		return "Mastered."
	if not is_open(coach, _skills[id][1]["id"]):
		return "Open %s first." % _skills[id][1]["name"]
	if points(coach) < PRICES[at]:
		return "Costs %d points, and there are %d." % [PRICES[at], points(coach)]
	return ""


func learn(coach: Dictionary, id: String) -> bool:
	if problem(coach, id) != "":
		return false
	coach["owned"][id] = step_of(coach, id) + 1
	return true


## Gives all points back. The first time in a season is free.
func start_over(coach: Dictionary) -> void:
	if coach.get("restarted", false):
		coach["lost"] = int(coach.get("lost", 0)) + RESTART
	coach["restarted"] = true
	coach["owned"].clear()


## What he is like, or {} for somebody who is still finding out.
func nature(coach: Dictionary) -> Dictionary:
	for one: Dictionary in natures:
		if one["id"] == coach.get("nature", ""):
			return one
	return {}


## How much he likes a skill, the same all his life. So no two coaches of a kind learn the same things in the same order.
static func liking(coach: Dictionary, id: String) -> float:
	return 0.45 + (hash("%d %s %s" % [int(coach["face"]), coach["name"], id]) % 1000) / 1000.0 * 1.4


## What he wants a year, in thousands.
func pay(coach: Dictionary) -> int:
	return maxi(roundi(wage * exp((level_of(coach) - USUAL) * 0.055) * float(nature(coach).get("pay", 1.0)) * (0.92 + 0.16 * (hash(coach["name"]) % 100) / 100.0) / 5.0), 1) * 5


## How much of what a coach knows counts, by his place on the staff.
func share(job: int, of: String) -> float:
	if job == 0:
		return 1.0
	return HELP if job < tastes.size() and of in tastes[job] else ELSEWHERE


## He picks for himself: most of it in what he likes, and in his own way.
func spend_own(coach: Dictionary, rng: RandomNumberGenerator) -> void:
	var way: String = nature(coach).get("picks", "")
	for turn in 120:
		var free := points(coach)
		var best := ""
		var most := 0.0
		for id: String in _skills:
			var of: String = _skills[id][1]["id"]
			var at := step_of(coach, id)
			if at >= STEPS or PRICES[at] > free or not is_open(coach, of):
				continue
			var likes := 9.0 if of == coach["kind"] else (3.0 if of == coach.get("second", "") else 0.35)
			match way:
				"deep":
					likes *= (1.0 + at * 6.0) * PRICES[at]
				"wide":
					likes = (4.0 if of == coach["kind"] else 2.0) / (1.0 + at * 4.0)
				"wild":
					likes = 1.0
			likes *= liking(coach, id) * rng.randf_range(0.8, 1.2) / PRICES[at]
			if likes > most:
				most = likes
				best = id
		if best == "":
			return
		# A perfectionist saves up for the last step of what he has begun.
		if way == "deep" and _saves_for(coach, free):
			return
		learn(coach, best)


func _saves_for(coach: Dictionary, free: int) -> bool:
	for id: String in coach["owned"]:
		if _skills.has(id) and step_of(coach, id) < STEPS and PRICES[step_of(coach, id)] > free:
			return true
	return false


# What it gives

## How far he is in a kind, 0 to 1.
func strength(coach: Dictionary, id: String) -> float:
	var sum := 0
	var whole := 0
	for one: Dictionary in kind(id)["skills"]:
		sum += step_of(coach, one["id"])
		whole += STEPS
	return sum / float(whole)


## The kind he has put the most into, or "".
func main_kind(coach: Dictionary) -> String:
	var best := ""
	var most := 0.0
	for one in kinds:
		var how := strength(coach, one["id"])
		if how > most:
			most = how
			best = one["id"]
	return best


## The perk of his main kind works as soon as one of its skills is mastered.
func perk(coach: Dictionary) -> Dictionary:
	var of := main_kind(coach)
	if of == "" or not kind(of).has("perk"):
		return {}
	for one: Dictionary in kind(of)["skills"]:
		if step_of(coach, one["id"]) >= STEPS:
			return kind(of)["perk"]
	return {}


## Everything a staff gives: { effect: how much }.
func gives(staff: Array) -> Dictionary:
	var sum := {}
	for i in staff.size():
		var coach: Dictionary = staff[i]
		var most := 1.0 if i == 0 else HELP
		for id: String in coach["owned"]:
			if _skills.has(id):
				var what: Dictionary = _skills[id][0]["gives"]
				for effect: String in what:
					sum[effect] = float(sum.get(effect, 0.0)) + float(what[effect]) * step_of(coach, id) * share(i, _skills[id][1]["id"])
		var more: Dictionary = perk(coach).get("gives", {})
		for effect: String in more:
			sum[effect] = float(sum.get(effect, 0.0)) + float(more[effect]) * most
		var himself: Dictionary = nature(coach).get("gives", {})
		for effect: String in himself:
			sum[effect] = float(sum.get(effect, 0.0)) + float(himself[effect]) * most
	return sum


## The same for a whole league, by school or whatever stands for a team. What counts against others is measured from the ordinary staff.
func compare(staffs: Dictionary) -> Dictionary:
	var all := {}
	var usual := {}
	for school: Variant in staffs:
		all[school] = gives(staffs[school])
		for effect: String in all[school]:
			if against.has(effect):
				usual[effect] = float(usual.get(effect, 0.0)) + float(all[school][effect]) / staffs.size()
	for school: Variant in all:
		for effect: String in usual:
			all[school][effect] = float(all[school].get(effect, 0.0)) - usual[effect]
	return all


# Staffs

## "+8%", "+1" for what is counted, or "+0.24" for a skill that says how many "digits" it wants.
static func amount(skill_: Dictionary, steps: int) -> String:
	var each: float = (skill_["gives"] as Dictionary).values()[0]
	var sign_: String = skill_.get("sign", "+")
	if skill_.get("count", false):
		return "%s%d" % [sign_, roundi(each * steps)]
	if skill_.has("digits"):
		return sign_ + String.num(each * steps, int(skill_["digits"]))
	return "%s%d%%" % [sign_, roundi(each * steps * 100.0)]


## The same with what it is a part of, such as "+10% of home field".
static func told(skill_: Dictionary, steps: int) -> String:
	return (amount(skill_, steps) + " " + str(skill_.get("unit", ""))).strip_edges()


## job: 0 for the head coach. A new coach at a level, who hasn't learned anything yet.
## A coach out of a text file, where every number has a point.
static func from_save(coach: Dictionary) -> Dictionary:
	var made := {}
	for key: Variant in coach:
		var value: Variant = coach[key]
		if value is Dictionary:
			value = from_save(value)
		elif value is float and key != "talent":
			value = int(value)
		made[key] = value
	return made


func new_coach(name: String, age: int, at: int, job: int, rng: RandomNumberGenerator) -> Dictionary:
	var taste: Array = tastes[job] if job < tastes.size() else []
	if taste.is_empty():
		taste = kinds.map(func(one: Dictionary) -> String: return one["id"])
	var first: String = taste[rng.randi_range(0, taste.size() - 1)]
	var second: String = kinds[rng.randi_range(0, kinds.size() - 1)]["id"]
	return {"name": name, "age": age, "face": rng.randi_range(0, 9999), "xp": need(at) + rng.randi_range(0, maxi(need(at + 1) - need(at) - 1, 0)) if at < TOP else need(TOP),
		"kind": first, "second": second, "nature": "" if job == 0 and at < USUAL and age < 36 else natures[rng.randi_range(0, natures.size() - 1)]["id"], "talent": rng.randf_range(0.8, 1.2), "seat": job, "owned": {}, "opened": [], "deeds": {}, "lost": 0, "restarted": false, "years": 0, "won": 0, "beaten": 0}


## The same with everything learned that he would have by now. What he likes is open to him.
func grown_coach(name: String, age: int, at: int, job: int, rng: RandomNumberGenerator) -> Dictionary:
	var made := new_coach(name, age, at, job, rng)
	for id: String in [made["kind"], made["second"]]:
		if not is_open(made, id) and at >= 10:
			made["opened"].append(id)
	spend_own(made, rng)
	return made


## Experience for everybody, and what they have done. Returns who has reached a new level: [[place, level]].
## `worth` says how much of it still teaches somebody: (coach) -> 0 to 1.
func reward(staff: Array, xp: float, done := {}, worth := Callable()) -> Array:
	var news: Array = []
	var help := staff.map(func(coach: Dictionary) -> float: return float(nature(coach).get("helps", 0.0)))
	for i in staff.size():
		var coach: Dictionary = staff[i]
		var before := level_of(coach)
		coach["xp"] = int(coach["xp"]) + roundi(xp * (1.0 if i == 0 else watching) * (float(worth.call(coach)) if worth.is_valid() else 1.0) * float(nature(coach).get("learns", 1.0)) * float(coach.get("talent", 1.0)) * (1.0 + help.reduce(func(a: float, b: float) -> float: return a + b, 0.0) - help[i]))
		for deed: String in done:
			coach["deeds"][deed] = int(coach["deeds"].get(deed, 0)) + int(done[deed])
		var now := level_of(coach)
		if now > before:
			news.append([i, now])
	return news
