class_name SkillTree
extends RefCounted
## The skills that can be learned: one tree for coaches and one for scouts, each with its branches of four skills from the top
## down. Nobody lives long enough to learn them all. The trees are coach_skills.json and scout_skills.json in the league pack,
## on top of those in the default pack. What the skills do is in Staff for coaches and in AmateurScouts for scouts.

const FILES := {"coach": "coach_skills.json", "scout": "scout_skills.json"}
## Everything a skill can give. See "about" in the files.
const RATING_POINTS: Array[String] = ["attack", "transition", "defense", "pressure", "power", "kill", "lift", "road", "playoffs", "late", "lead"]
const SHARES: Array[String] = ["learn_F", "learn_D", "learn_G", "veterans", "fresh", "misfits", "film", "free_agents", "own_players"]
const OTHERS: Array[String] = ["shifts"]
const SCOUT_SHARES: Array[String] = ["pace", "eye", "verdict", "know_F", "know_D", "know_G", "away", "workout_sure", "film", "memory", "learning"]
const SCOUT_COUNTS: Array[String] = ["points", "pro_points", "board", "workouts"]
## What older packs give that no longer does anything for coaches, because it is up to the scouts now.
const GONE: Array[String] = ["network", "eye"]

static var _tables := {}
static var _table := {}


## Says which pack is being played.
static func use(pack: String) -> void:
	if not _tables.has(pack):
		var trees := {}
		for tree: String in FILES:
			trees[tree] = read(pack, tree)
		_tables[pack] = trees
	_table = _tables[pack]


## Branch id -> { title, text, skills: [{ id, title, text, costs, needs, gives, branch }] }.
static func branches(tree := "coach") -> Dictionary:
	if _table.is_empty():
		use(LeagueLoader.DEFAULT_PACK)
	return _table[tree]["branches"]


static func skill(id: String, tree := "coach") -> Dictionary:
	branches()
	return _table[tree]["skills"].get(id, {})


static func effects(tree := "coach") -> Array[String]:
	return RATING_POINTS + SHARES + OTHERS if tree == "coach" else SCOUT_SHARES + SCOUT_COUNTS


static func is_share(effect: String) -> bool:
	return effect in SHARES or effect in SCOUT_SHARES


static func read(pack: String, tree := "coach") -> Dictionary:
	var file: String = FILES[tree]
	var listed := _read_file(LeagueLoader.DEFAULT_PACK, file)
	if pack != LeagueLoader.DEFAULT_PACK:
		listed.merge(_read_file(pack, file), true)
	var found := {"branches": {}, "skills": {}, "problems": []}
	for branch: String in listed:
		if not listed[branch] is Dictionary or not listed[branch].get("skills") is Array:
			found["problems"].append("%s: branch \"%s\" needs a list of \"skills\"." % [file, branch])
			continue
		var entry: Dictionary = listed[branch]
		var skills: Array[Dictionary] = []
		for data: Variant in entry["skills"]:
			var made := _skill(data, branch, found["problems"], tree)
			if made.is_empty() or found["skills"].has(made["id"]):
				continue
			skills.append(made)
			found["skills"][made["id"]] = made
		if not skills.is_empty():
			found["branches"][branch] = {"title": str(entry.get("title", branch.capitalize())), "text": str(entry.get("text", "")), "skills": skills}
	for problem: String in found["problems"]:
		push_warning(problem)
	return found


static func _skill(data: Variant, branch: String, problems: Array, tree: String) -> Dictionary:
	if not data is Dictionary or str(data.get("id", "")) == "" or not data.get("costs") is Array or (data["costs"] as Array).is_empty() or not data.get("gives") is Dictionary:
		problems.append("%s, %s: a skill needs an \"id\", \"costs\" and \"gives\"." % [FILES[tree], branch])
		return {}
	var costs: Array[int] = []
	for cost: Variant in data["costs"]:
		costs.append(maxi(int(cost), 1))
	var gives := {}
	for effect: String in data["gives"]:
		if effect in effects(tree):
			gives[effect] = float(data["gives"][effect])
		elif tree != "coach" or not effect in GONE:
			problems.append("%s, %s: \"%s\" is not something a skill can give." % [FILES[tree], data["id"], effect])
	return {"id": str(data["id"]), "title": str(data.get("title", data["id"])), "text": str(data.get("text", "")), "costs": costs,
		"needs": int(data.get("needs", 0)), "gives": gives, "branch": branch}


static func _read_file(pack: String, file: String) -> Dictionary:
	var path := pack.path_join(file)
	if not FileAccess.file_exists(path):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary or not data.get("branches") is Dictionary:
		push_warning("%s needs \"branches\"." % path)
		return {}
	return data["branches"]


# --- One of them ---

## The skill points he has spent, in one branch or in all of them.
static func spent(who: Learner, branch := "") -> int:
	var total := 0
	for id: String in who.skills:
		var known := skill(id, who.tree())
		if not known.is_empty() and (branch == "" or known["branch"] == branch):
			for step in mini(int(who.skills[id]), known["costs"].size()):
				total += known["costs"][step]
	return total


## One skill point for every level.
static func points(who: Learner) -> int:
	return maxi(Staff.level(who) - spent(who), 0)


## Why he can't learn the next step of a skill, or "".
static func problem(who: Learner, id: String) -> String:
	var wanted := skill(id, who.tree())
	if wanted.is_empty():
		return "There is no such skill."
	var step := int(who.skills.get(id, 0))
	if step >= wanted["costs"].size():
		return "He has mastered this."
	var missing: int = int(wanted["needs"]) - spent(who, wanted["branch"])
	if missing > 0:
		return "Needs %s more in %s first." % [_points_text(missing), branches(who.tree())[wanted["branch"]]["title"]]
	var cost: int = wanted["costs"][step]
	if points(who) < cost:
		return "Costs %s, and he has %d." % [_points_text(cost), points(who)]
	return ""


static func learn(who: Learner, id: String) -> String:
	var wrong := problem(who, id)
	if wrong == "":
		who.skills[id] = int(who.skills.get(id, 0)) + 1
	return wrong


## Drops the skills that are no longer in the tree, so that their points can be spent again. Returns whether there were any.
static func forget_unknown(who: Learner) -> bool:
	var gone := who.skills.keys().filter(func(id: String) -> bool: return skill(id, who.tree()).is_empty())
	for id: String in gone:
		who.skills.erase(id)
	return not gone.is_empty()


## Everything his skills give, added up.
static func gives(who: Learner) -> Dictionary:
	var total := {}
	for id: String in who.skills:
		var known := skill(id, who.tree())
		if known.is_empty():
			continue
		for effect: String in known["gives"]:
			total[effect] = float(total.get(effect, 0.0)) + known["gives"][effect] * mini(int(who.skills[id]), known["costs"].size())
	return total


## What a skill does after so many steps, in words.
static func text(id: String, step: int, tree := "coach") -> String:
	var known := skill(id, tree)
	var first := ""
	for effect: String in known["gives"]:
		first = effect
		break
	if first == "":
		return known["text"]
	var amount: float = known["gives"][first] * step
	return str(known["text"]).replace("{n}", "%s%%" % String.num(amount * 100.0, 1).trim_suffix(".0") if is_share(first) else String.num(amount, 2).trim_suffix(".0"))


static func _points_text(count: int) -> String:
	return "1 point" if count == 1 else "%d points" % count


## He spends his own points. Everyone has a branch he believes in, and mostly learns there, but nobody is the same.
static func spend_own(who: Learner) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash("skills/%s/%d" % [who.name, spent(who)])
	# He can put points aside for something he can't afford yet.
	while points(who) > 0:
		var choices: Array[String] = []
		var weights := PackedFloat32Array()
		for branch: String in branches(who.tree()):
			var love := 6.0 if branch == who.favorite else (2.0 if branch == second(who) else 0.45)
			for known: Dictionary in branches(who.tree())[branch]["skills"]:
				var step := int(who.skills.get(known["id"], 0))
				if step < known["costs"].size() and spent(who, branch) >= int(known["needs"]):
					choices.append(known["id"])
					# What he has started he likes to finish, and the best comes last.
					weights.append(love * (1.0 + 0.4 * step + 0.12 * int(known["needs"])))
		if choices.is_empty():
			return
		var wanted := choices[dice.rand_weighted(weights)]
		if learn(who, wanted) != "":
			return


## The branch he knows something about besides his favorite.
static func second(who: Learner) -> String:
	var others := branches(who.tree()).keys()
	others.erase(who.favorite)
	return others[absi(hash("second/" + who.name)) % others.size()] if not others.is_empty() else ""


## The branch he has put most into, or his favorite while he has learned nothing.
static func specialty(who: Learner) -> String:
	var best := who.favorite
	for branch: String in branches(who.tree()):
		if spent(who, branch) > spent(who, best):
			best = branch
	return best
