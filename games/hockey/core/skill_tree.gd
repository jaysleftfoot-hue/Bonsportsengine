class_name SkillTree
extends RefCounted
## The skills that can be learned: one tree for coaches and one for scouts, each an engine's BseCoachTree with kinds of four
## skills. Nobody lives long enough to learn them all. The trees are coach_skills.json and scout_skills.json in the league
## pack, on top of those in the default pack. What the skills do is in Staff for coaches and in AmateurScouts for scouts.

const FILES := {"coach": "coach_skills.json", "scout": "scout_skills.json"}
## Everything a skill can give. See "about" in the files.
const RATING_POINTS: Array[String] = ["attack", "transition", "defense", "pressure", "power", "kill", "lift", "road", "playoffs", "late", "lead"]
const SHARES: Array[String] = ["learn_F", "learn_D", "learn_G", "veterans", "fresh", "misfits", "film", "free_agents", "own_players"]
const OTHERS: Array[String] = ["shifts"]
const SCOUT_SHARES: Array[String] = ["pace", "eye", "verdict", "know_F", "know_D", "know_G", "away", "workout_sure", "film", "memory", "learning"]
const SCOUT_COUNTS: Array[String] = ["points", "pro_points", "board", "workouts"]
## What older packs give that no longer does anything for coaches, because it is up to the scouts now.
const GONE: Array[String] = ["network", "eye"]
## What the steps of a skill cost when a level was worth one point, by how deep in its branch it was.
const OLD_COSTS: Array = [[1, 1, 1], [1, 1, 2], [1, 2, 2], [4]]
const OLD_FIRST: Array[String] = ["film_room", "pep_talk", "forward_school", "breakaway", "own_end", "frequent_flyer", "good_notes", "local_rinks", "forward_eye", "always_learning", "night_shift"]
const OLD_SECOND: Array[String] = ["bench_boss", "road_warriors", "defense_school", "power_play", "penalty_kill", "double_headers", "gut_feeling", "bigger_binder", "defense_eye", "house_calls", "breaks_tape"]
const OLD_LAST: Array[String] = ["mastermind", "big_games", "old_dogs", "firewagon", "lockdown", "never_home", "never_fooled", "old_network", "seen_them_all", "family_friend", "the_book"]

static var _tables := {}
static var _table := {}


## Says which pack is being played.
static func use(pack: String) -> void:
	if not _tables.has(pack):
		var trees := {}
		for which: String in FILES:
			trees[which] = read(pack, which)
		_tables[pack] = trees
	_table = _tables[pack]


static func of(which := "coach") -> BseCoachTree:
	if _table.is_empty():
		use(LeagueLoader.DEFAULT_PACK)
	return _table[which]


## Kind id -> { id, name, about, skills: [{ id, name, words, gives }] }.
static func branches(which := "coach") -> Dictionary:
	return of(which)._kinds


static func skill(id: String, which := "coach") -> Dictionary:
	return of(which).skill(id)


static func effects(which := "coach") -> Array[String]:
	return RATING_POINTS + SHARES + OTHERS if which == "coach" else SCOUT_SHARES + SCOUT_COUNTS


static func is_share(effect: String) -> bool:
	return effect in SHARES or effect in SCOUT_SHARES


# --- The files ---

static func read(pack: String, which := "coach") -> BseCoachTree:
	var file: String = FILES[which]
	var wrong: Array[String] = []
	var own := {} if pack == LeagueLoader.DEFAULT_PACK else _read_file(pack.path_join(file), file, wrong)
	var tree := BseCoachTree.make(_read_file(LeagueLoader.DEFAULT_PACK.path_join(file), file, wrong), own, file)
	tree.curve = Staff.curve()
	tree.watching = Staff.WATCHING
	for kind: Dictionary in tree.kinds:
		kind.merge({"color": "8a94a3", "icon": kind["id"]})
		for one: Dictionary in kind["skills"]:
			for effect: String in (one["gives"] as Dictionary).keys():
				if not effect in effects(which):
					one["gives"].erase(effect)
					if which != "coach" or not effect in GONE:
						wrong.append("%s, %s: \"%s\" is not something a skill can give." % [file, one["id"], effect])
			# A skill always has something to show.
			if one["gives"].is_empty():
				one["gives"][effects(which)[0]] = 0.0
	tree.problems.append_array(wrong)
	for problem in tree.problems:
		push_warning(problem)
	return tree


static func _read_file(path: String, file: String, wrong: Array[String]) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if data is Dictionary and data.get("kinds") is Array:
		return data
	if data is Dictionary and data.get("branches") is Dictionary:
		return _from_branches(data["branches"], file, wrong)
	wrong.append("%s needs \"kinds\"." % file)
	return {}


## Files from before there were kinds have branches of skills with a price for every step, at one point a level. A point
## spent there is worth as much here.
static func _from_branches(listed: Dictionary, file: String, wrong: Array[String]) -> Dictionary:
	var kinds: Array = []
	for id: String in listed:
		if not listed[id] is Dictionary or not listed[id].get("skills") is Array:
			wrong.append("%s: branch \"%s\" needs a list of \"skills\"." % [file, id])
			continue
		var made: Array = []
		for data: Variant in listed[id]["skills"]:
			if not data is Dictionary or str(data.get("id", "")) == "" or not data.get("costs") is Array or (data["costs"] as Array).is_empty() or not data.get("gives") is Dictionary or (data["gives"] as Dictionary).is_empty():
				wrong.append("%s, %s: a skill needs an \"id\", \"costs\" and \"gives\"." % [file, id])
				continue
			var price := 0.0
			for cost: Variant in data["costs"]:
				price += maxf(float(cost), 1.0)
			var gives := {}
			var first: String = data["gives"].keys()[0]
			for effect: String in data["gives"]:
				gives[effect] = float(data["gives"][effect]) * (data["costs"] as Array).size() * 2.0 / price
				if effect in SCOUT_COUNTS:
					gives[effect] = maxf(roundf(gives[effect]), 1.0)
			var one := {"id": str(data["id"]), "name": str(data.get("title", data["id"])), "words": _without_number(str(data.get("text", ""))), "gives": gives}
			one.merge({"count": true} if first in SCOUT_COUNTS else ({} if is_share(first) else {"digits": 2}))
			made.append(one)
		if not made.is_empty():
			kinds.append({"id": id, "name": str(listed[id].get("title", id.capitalize())), "about": str(listed[id].get("text", "")), "skills": made})
	return {"kinds": kinds}


static func _without_number(words: String) -> String:
	words = words.replace(" {n}", "").replace("{n} ", "").trim_suffix(".")
	return words.substr(0, 1).to_upper() + words.substr(1)


# --- One of them ---

## The points he has spent, in one kind or in all of them.
static func spent(who: Learner, kind := "") -> int:
	var tree := of(who.tree())
	if kind == "":
		return tree.spent(who.book)
	var total := 0
	for one: Dictionary in tree.kind(kind).get("skills", []):
		for step in BseCoachTree.step_of(who.book, one["id"]):
			total += BseCoachTree.PRICES[step]
	return total


## Two points for every level, and three after the average one.
static func points(who: Learner) -> int:
	return maxi(of(who.tree()).points(who.book), 0)


## Why he can't learn the next step of a skill, or "".
static func problem(who: Learner, id: String) -> String:
	return of(who.tree()).problem(who.book, id)


static func learn(who: Learner, id: String) -> String:
	var wrong := problem(who, id)
	if wrong == "":
		of(who.tree()).learn(who.book, id)
	return wrong


## Drops the skills that are no longer in the tree, so that their points can be spent again. Returns whether there were any.
static func forget_unknown(who: Learner) -> bool:
	var tree := of(who.tree())
	var gone := who.skills.keys().filter(func(id: String) -> bool: return tree.skill(id).is_empty())
	for id: String in gone:
		who.skills.erase(id)
	who.book["opened"] = (who.book["opened"] as Array).filter(func(id: String) -> bool: return not tree.kind(id).is_empty())
	return not gone.is_empty()


## Everything he gives himself: his skills, the perk of his kind and what he is like.
static func gives(who: Learner) -> Dictionary:
	return of(who.tree()).gives([who.book])


## What a skill does after so many steps, in words.
static func text(id: String, step: int, which := "coach") -> String:
	return "%s: %s" % [skill(id, which)["words"], BseCoachTree.told(skill(id, which), step)]


## He spends his own points, most of them on what he believes in. Nobody is the same.
static func spend_own(who: Learner) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash("skills/%s/%d" % [who.name, spent(who)])
	of(who.tree()).spend_own(who.book, dice)


## The kind he has put most into, or his favorite while he has learned nothing.
static func specialty(who: Learner) -> String:
	var best := of(who.tree()).main_kind(who.book)
	return best if best != "" else who.favorite


## Gives him what is missing in his book: a face, a second kind he knows something about, and what he is like. It depends on
## his name alone, so it takes nothing from the luck of the league.
static func round_out(who: Learner) -> void:
	var tree := of(who.tree())
	var all := branches(who.tree()).keys()
	var dice := RandomNumberGenerator.new()
	dice.seed = hash("book/" + who.name)
	var face := dice.randi_range(1, 9999)
	var second: String = all[dice.randi() % all.size()]
	var nature: String = tree.natures[dice.randi() % tree.natures.size()]["id"]
	# Divided, so that it is the very number a save reads back.
	var talent := roundf(dice.randf_range(0.9, 1.1) * 100.0) / 100.0
	if int(who.book["face"]) == 0:
		who.book["face"] = face
		who.book["talent"] = talent
	if not all.has(who.book["second"]):
		who.book["second"] = second
	if who.book["nature"] == "":
		who.book["nature"] = nature


## What he likes is open to somebody who starts with a past.
static func open_own(who: Learner) -> void:
	var tree := of(who.tree())
	for id: String in [who.favorite, who.book["second"]]:
		if Staff.level(who) >= 10 and not tree.is_open(who.book, id):
			who.book["opened"].append(id)


# --- Saves from before there were kinds ---

static func old_costs(id: String) -> Array:
	if id == "open_door":
		return [2, 3]
	return OLD_COSTS[0 if id in OLD_FIRST else (1 if id in OLD_SECOND else (3 if id in OLD_LAST else 2))]


static func old_spent(skills: Dictionary) -> int:
	var total := 0
	for id: String in skills:
		for cost: int in old_costs(id).slice(0, int(skills[id])):
			total += cost
	return total


## Carries over what he has learned. His level stays, and the share of his points he had spent is spent again: first on a step
## in everything he knew, then on the later steps, his own kind first. What he had left he still has.
static func convert(who: Learner) -> void:
	if who.old_skills.is_empty():
		return
	var tree := of(who.tree())
	var known := who.old_skills
	who.old_skills = {}
	# Skills that are gone give their points back.
	for id: String in known.keys():
		if tree.skill(id).is_empty() or int(known[id]) <= 0:
			known.erase(id)
	var budget := roundi(BseCoachTree.points_at(Staff.level(who)) * minf(float(old_spent(known)) / Staff.level(who), 1.0))
	var order := known.keys()
	var place := {}
	for i in order.size():
		place[order[i]] = i - (1000 if tree._skills[order[i]][1]["id"] == who.favorite else 0) - int(known[order[i]]) * 50
	order.sort_custom(func(a: String, b: String) -> bool: return place[a] < place[b])
	for step in BseCoachTree.STEPS:
		for id: String in order:
			var most: int = BseCoachTree.STEPS if old_costs(id).size() == 1 else int(known[id])
			if step < most and BseCoachTree.step_of(who.book, id) == step and budget >= BseCoachTree.PRICES[step] and tree.learn(who.book, id):
				budget -= BseCoachTree.PRICES[step]
	# What is left of it goes into what he already knows.
	for id: String in order:
		while BseCoachTree.step_of(who.book, id) < BseCoachTree.STEPS and budget >= BseCoachTree.PRICES[BseCoachTree.step_of(who.book, id)] and tree.learn(who.book, id):
			budget -= BseCoachTree.PRICES[BseCoachTree.step_of(who.book, id) - 1]
