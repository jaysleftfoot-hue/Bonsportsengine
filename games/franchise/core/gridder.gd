class_name Gridder
extends RefCounted
## Football players and their ratings: the same ones as in Madden and EA College Football, those that matter at each position.
## Awareness and play recognition are the head of a player, and at every position they count the most.

const KINDS := {"QB": "passer", "HB": "runner", "FB": "lead", "WR": "catcher", "TE": "tight", "LE": "rusher", "RE": "rusher", "DT": "rusher", "LOLB": "backer", "MLB": "backer", "ROLB": "backer", "CB": "corner", "FS": "safety", "SS": "safety", "K": "kicker", "P": "kicker"}
## What each rating counts in the overall of a position.
const COUNTS := {
	"passer": {"Awareness": 3.0, "Throw power": 1.3, "Short throw accuracy": 1.6, "Medium throw accuracy": 1.5, "Deep throw accuracy": 1.1, "Throw under pressure": 1.2, "Throw on the run": 0.8, "Play action": 0.7, "Break sack": 0.5, "Speed": 0.3, "Acceleration": 0.2, "Agility": 0.2},
	"runner": {"Awareness": 1.6, "Ball carrier vision": 2.2, "Break tackle": 1.2, "Trucking": 0.8, "Stiff arm": 0.5, "Juke move": 0.9, "Spin move": 0.5, "Carrying": 1.0, "Speed": 1.4, "Acceleration": 1.1, "Agility": 0.8, "Change of direction": 0.8, "Catching": 0.6, "Pass block": 0.4},
	"lead": {"Awareness": 2.4, "Lead block": 2.0, "Run block": 1.6, "Impact block": 1.4, "Pass block": 0.8, "Strength": 0.9, "Catching": 0.7, "Carrying": 0.6, "Trucking": 0.7, "Speed": 0.4, "Acceleration": 0.4},
	"catcher": {"Awareness": 2.2, "Catching": 1.8, "Catch in traffic": 1.1, "Spectacular catch": 0.7, "Short route running": 1.2, "Medium route running": 1.1, "Deep route running": 1.0, "Release": 1.0, "Speed": 1.5, "Acceleration": 1.1, "Agility": 0.6, "Change of direction": 0.6, "Jumping": 0.5},
	"tight": {"Awareness": 2.4, "Catching": 1.7, "Catch in traffic": 1.4, "Spectacular catch": 0.4, "Short route running": 1.2, "Medium route running": 0.9, "Deep route running": 0.5, "Release": 0.6, "Speed": 0.9, "Acceleration": 0.7, "Strength": 0.7, "Run block": 1.4, "Pass block": 0.6, "Jumping": 0.3},
	"blocker": {"Awareness": 3.0, "Pass block": 1.7, "Pass block power": 1.0, "Pass block finesse": 1.0, "Run block": 1.7, "Run block power": 1.0, "Run block finesse": 1.0, "Lead block": 0.5, "Impact block": 0.7, "Strength": 1.4, "Agility": 0.3, "Acceleration": 0.3},
	"rusher": {"Awareness": 1.6, "Play recognition": 2.0, "Block shedding": 1.7, "Power moves": 1.3, "Finesse moves": 1.3, "Strength": 1.3, "Tackle": 1.0, "Pursuit": 1.0, "Hit power": 0.5, "Speed": 0.6, "Acceleration": 0.8},
	"backer": {"Awareness": 1.8, "Play recognition": 2.4, "Tackle": 1.5, "Pursuit": 1.2, "Block shedding": 1.1, "Hit power": 0.8, "Zone coverage": 1.0, "Man coverage": 0.6, "Power moves": 0.4, "Finesse moves": 0.4, "Speed": 1.1, "Acceleration": 0.8, "Strength": 0.4},
	"corner": {"Awareness": 1.8, "Play recognition": 1.8, "Man coverage": 1.9, "Zone coverage": 1.7, "Press": 1.0, "Speed": 1.5, "Acceleration": 1.1, "Agility": 0.6, "Change of direction": 0.6, "Catching": 0.5, "Jumping": 0.4, "Tackle": 0.5},
	"safety": {"Awareness": 2.0, "Play recognition": 2.2, "Zone coverage": 1.8, "Man coverage": 1.0, "Tackle": 1.2, "Pursuit": 0.9, "Hit power": 0.8, "Speed": 1.3, "Acceleration": 0.9, "Agility": 0.4, "Catching": 0.5, "Jumping": 0.3},
	"kicker": {"Awareness": 1.6, "Kick power": 2.0, "Kick accuracy": 2.4},
}
## How a position differs from its own overall. Never part of it: a slow guard isn't a bad one.
const SHAPE := {
	"passer": {"Speed": -6, "Acceleration": -4, "Agility": -4, "Break sack": -6, "Change of direction": -5, "Strength": -14, "Jumping": -8},
	"runner": {"Speed": 13, "Acceleration": 14, "Agility": 10, "Change of direction": 8, "Catching": -9, "Pass block": -22, "Strength": -6, "Short route running": -16, "Jumping": 6},
	"lead": {"Speed": 5, "Acceleration": 7, "Catching": -8, "Carrying": -3, "Trucking": 2, "Agility": -4, "Break tackle": -6, "Pass block": -10, "Strength": 3},
	"catcher": {"Speed": 13, "Acceleration": 13, "Agility": 9, "Change of direction": 8, "Jumping": 11, "Strength": -16, "Run block": -24, "Spectacular catch": 3},
	"tight": {"Speed": 5, "Acceleration": 6, "Jumping": 4, "Run block": -11, "Pass block": -16, "Deep route running": -7, "Release": -5, "Agility": -4, "Change of direction": -6},
	"blocker": {"Strength": 11, "Agility": -14, "Acceleration": -4, "Speed": -16},
	"rusher": {"Strength": 6, "Speed": 0, "Acceleration": 5, "Agility": -8},
	"backer": {"Speed": 7, "Acceleration": 9, "Man coverage": -14, "Zone coverage": -8, "Power moves": -14, "Finesse moves": -14, "Agility": 2, "Strength": -4},
	"corner": {"Speed": 15, "Acceleration": 14, "Agility": 11, "Change of direction": 10, "Jumping": 10, "Tackle": -17, "Catching": -10, "Hit power": -22, "Pursuit": -14},
	"safety": {"Speed": 12, "Acceleration": 12, "Agility": 7, "Jumping": 8, "Catching": -14, "Man coverage": -9, "Tackle": -4, "Change of direction": 5},
	"kicker": {"Speed": -10, "Strength": -20, "Kick power": 6, "Kick accuracy": 4},
}
## Gifts that follow how good he is only halfway: a slow player can be a star, and a fast one a benchwarmer.
const GIFTS: Array[String] = ["Speed", "Acceleration", "Agility", "Change of direction", "Jumping", "Strength", "Throw power", "Kick power"]
## Nobody is great at everything: the ratings of a 97 are around 90, some of them 99 and some of them 80.
const REACH := 0.72
const BODY: Array[String] = ["Stamina", "Injury", "Toughness"]
## What says nothing about how good he is. Discipline is how rarely he makes mistakes: flags, biting on fakes, leaving his job.
## It is no part of the overall, so that two equally good players can be very different to have on a team.
const APART: Array[String] = ["Stamina", "Injury", "Toughness", "Discipline"]
## What kind of player he is: [name, how often, what is better or worse than his level].
const STYLES := {
	"passer": [["Pocket passer", 3.0, {"Awareness": 5, "Short throw accuracy": 5, "Medium throw accuracy": 5, "Play action": 4, "Speed": -10, "Acceleration": -9, "Agility": -8, "Throw on the run": -6, "Break sack": -4}], ["Big arm", 2.2, {"Throw power": 10, "Deep throw accuracy": 8, "Short throw accuracy": -5, "Awareness": -4, "Speed": -4}], ["Scrambler", 2.4, {"Speed": 15, "Acceleration": 13, "Agility": 13, "Change of direction": 12, "Throw on the run": 9, "Break sack": 7, "Throw under pressure": -4, "Medium throw accuracy": -5, "Deep throw accuracy": -4, "Awareness": -3}], ["Improviser", 1.8, {"Throw on the run": 9, "Throw under pressure": 8, "Break sack": 6, "Speed": 4, "Agility": 5, "Play action": -5, "Medium throw accuracy": -3}]],
	"runner": [["Power back", 2.4, {"Trucking": 12, "Stiff arm": 9, "Break tackle": 7, "Strength": 9, "Juke move": -11, "Spin move": -8, "Agility": -6, "Change of direction": -7, "Speed": -4}], ["Elusive back", 2.6, {"Juke move": 11, "Spin move": 8, "Agility": 6, "Change of direction": 7, "Speed": 4, "Acceleration": 3, "Trucking": -12, "Stiff arm": -7, "Strength": -7}], ["Receiving back", 1.7, {"Catching": 14, "Short route running": 15, "Pass block": 6, "Juke move": 3, "Trucking": -9, "Break tackle": -5}]],
	"lead": [["Lead blocker", 2.4, {"Lead block": 6, "Impact block": 6, "Run block": 4, "Catching": -10, "Speed": -4}], ["Short-yardage back", 1.6, {"Trucking": 10, "Carrying": 8, "Catching": 6, "Lead block": -6, "Run block": -5}]],
	"catcher": [["Deep threat", 2.4, {"Speed": 7, "Acceleration": 5, "Deep route running": 9, "Catch in traffic": -9, "Short route running": -5, "Strength": -4}], ["Route runner", 2.4, {"Short route running": 8, "Medium route running": 8, "Release": 5, "Change of direction": 4, "Awareness": 3, "Speed": -4, "Spectacular catch": -5}], ["Physical target", 2.2, {"Catch in traffic": 10, "Spectacular catch": 9, "Strength": 11, "Run block": 10, "Jumping": 4, "Speed": -5, "Agility": -6, "Change of direction": -6}], ["Slot receiver", 1.8, {"Short route running": 8, "Agility": 7, "Change of direction": 8, "Catching": 4, "Deep route running": -7, "Jumping": -6, "Spectacular catch": -6}]],
	"tight": [["Vertical threat", 2.0, {"Speed": 7, "Acceleration": 6, "Deep route running": 10, "Medium route running": 6, "Run block": -11, "Pass block": -9, "Strength": -5}], ["Blocking tight end", 1.8, {"Run block": 13, "Pass block": 12, "Strength": 8, "Short route running": -8, "Medium route running": -9, "Speed": -7}], ["Possession tight end", 2.2, {"Catching": 5, "Catch in traffic": 8, "Short route running": 5, "Deep route running": -7, "Speed": -3}]],
	"blocker": [["Pass protector", 2.4, {"Pass block": 7, "Pass block power": 4, "Pass block finesse": 8, "Agility": 3, "Run block": -5, "Run block power": -8, "Impact block": -5}], ["Power blocker", 2.4, {"Run block power": 9, "Strength": 6, "Impact block": 6, "Pass block power": 5, "Pass block finesse": -8, "Run block finesse": -6, "Agility": -5}], ["Agile blocker", 2.0, {"Run block finesse": 8, "Agility": 8, "Acceleration": 6, "Lead block": 6, "Run block power": -7, "Strength": -5}]],
	"rusher": [["Speed rusher", 2.4, {"Finesse moves": 11, "Speed": 7, "Acceleration": 7, "Power moves": -7, "Strength": -8, "Block shedding": -4}], ["Power rusher", 2.4, {"Power moves": 11, "Strength": 6, "Hit power": 5, "Finesse moves": -10, "Speed": -4}], ["Run stopper", 2.2, {"Block shedding": 8, "Tackle": 6, "Strength": 7, "Play recognition": 3, "Finesse moves": -10, "Power moves": -4, "Speed": -7, "Acceleration": -5}]],
	"backer": [["Field general", 2.0, {"Awareness": 5, "Play recognition": 5, "Speed": -5, "Finesse moves": -4}], ["Run stopper", 2.0, {"Block shedding": 9, "Hit power": 7, "Strength": 7, "Tackle": 4, "Man coverage": -10, "Zone coverage": -8, "Speed": -3}], ["Pass defender", 1.8, {"Zone coverage": 11, "Man coverage": 11, "Speed": 4, "Agility": 4, "Block shedding": -9, "Strength": -7, "Hit power": -4}], ["Blitzer", 1.6, {"Power moves": 13, "Finesse moves": 14, "Acceleration": 4, "Zone coverage": -8, "Man coverage": -9}]],
	"corner": [["Man corner", 2.4, {"Man coverage": 8, "Press": 7, "Speed": 2, "Zone coverage": -8}], ["Zone corner", 2.4, {"Zone coverage": 8, "Play recognition": 5, "Catching": 4, "Man coverage": -7, "Press": -7}], ["Slot corner", 1.8, {"Agility": 6, "Change of direction": 7, "Tackle": 9, "Press": -6, "Jumping": -5}]],
	"safety": [["Center fielder", 2.2, {"Zone coverage": 7, "Speed": 4, "Catching": 6, "Hit power": -9, "Tackle": -6}], ["Box safety", 2.2, {"Tackle": 7, "Hit power": 9, "Pursuit": 5, "Man coverage": -7, "Zone coverage": -5, "Speed": -3}], ["Hybrid", 1.8, {"Man coverage": 8, "Agility": 4, "Zone coverage": -2, "Hit power": -4}]],
	"kicker": [["Big leg", 1.0, {"Kick power": 7, "Kick accuracy": -5}], ["Accurate leg", 1.0, {"Kick accuracy": 5, "Kick power": -7}]],
}
## The ratings from before, and which of the new ones each of them says most about.
const BEFORE := {
	"Awareness": ["Offensive IQ", "Defensive IQ", "Football IQ", "Reading defenses", "Assignments", "Finding space", "Composure"], "Play recognition": ["Play recognition", "Defensive IQ"], "Ball carrier vision": ["Vision"],
	"Short throw accuracy": ["Short accuracy"], "Medium throw accuracy": ["Short accuracy", "Deep accuracy"], "Deep throw accuracy": ["Deep accuracy"], "Throw on the run": ["On the run"], "Throw under pressure": ["Pocket sense"], "Play action": ["Reading defenses"], "Break sack": ["Pocket sense", "On the run"],
	"Break tackle": ["Break tackle"], "Trucking": ["Break tackle"], "Stiff arm": ["Break tackle"], "Juke move": ["Elusiveness"], "Spin move": ["Elusiveness"], "Catch in traffic": ["In traffic"], "Spectacular catch": ["In traffic", "Catching"],
	"Short route running": ["Route running"], "Medium route running": ["Route running"], "Deep route running": ["Route running"], "Pass block power": ["Pass block", "Hand use"], "Pass block finesse": ["Pass block", "Footwork"], "Run block power": ["Run block", "Strength"], "Run block finesse": ["Run block", "Footwork"], "Impact block": ["Run block"], "Lead block": ["Run block"],
	"Block shedding": ["Shed blocks", "Run defense"], "Tackle": ["Tackling"], "Pursuit": ["Tackling", "Play recognition"], "Agility": ["Elusiveness", "Acceleration"], "Change of direction": ["Elusiveness", "Acceleration"],
}
## Names these ratings go by in roster files.
const ALSO := {"Discipline": ["dis", "disc"], "Awareness": ["awr", "iq"], "Play recognition": ["prc", "playrec"], "Speed": ["spd"], "Acceleration": ["acc"], "Agility": ["agi"], "Change of direction": ["cod"], "Strength": ["str"], "Jumping": ["jmp", "jump"], "Stamina": ["sta"], "Injury": ["inj"], "Toughness": ["tgh", "tou"],
	"Throw power": ["thp"], "Short throw accuracy": ["sac", "tas", "shortaccuracy", "throwaccuracyshort"], "Medium throw accuracy": ["mac", "tam", "mediumaccuracy", "throwaccuracymid"], "Deep throw accuracy": ["dac", "tad", "deepaccuracy", "throwaccuracydeep"], "Throw on the run": ["run", "tor"], "Throw under pressure": ["tup"], "Play action": ["pac"], "Break sack": ["bsk"],
	"Ball carrier vision": ["bcv", "vision"], "Break tackle": ["btk", "bkt"], "Trucking": ["trk"], "Stiff arm": ["sfa"], "Juke move": ["jkm", "juke"], "Spin move": ["spm", "spin"], "Carrying": ["car"], "Catching": ["cth"], "Catch in traffic": ["cit"], "Spectacular catch": ["spc"], "Short route running": ["srr"], "Medium route running": ["mrr"], "Deep route running": ["drr"], "Release": ["rls"],
	"Pass block": ["pbk"], "Pass block power": ["pbp"], "Pass block finesse": ["pbf"], "Run block": ["rbk"], "Run block power": ["rbp"], "Run block finesse": ["rbf"], "Lead block": ["lbk"], "Impact block": ["ibl", "impactblocking"],
	"Tackle": ["tak", "tackling"], "Hit power": ["pow"], "Block shedding": ["bsh", "shedblocks"], "Power moves": ["pmv"], "Finesse moves": ["fmv"], "Pursuit": ["pur"], "Man coverage": ["mcv"], "Zone coverage": ["zcv"], "Press": ["prs"], "Kick power": ["kpw"], "Kick accuracy": ["kac"]}


static func kind(place: String) -> String:
	return KINDS.get(place, "blocker")


## The ratings that count most at a position.
static func main(place: String, many := 8) -> Array:
	var counts: Dictionary = COUNTS[kind(place)]
	var names := counts.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return counts[a] > counts[b])
	return names.slice(0, many)


static func shape(place: String, name: String) -> float:
	var more := float(SHAPE[kind(place)].get(name, 0))
	if place == "DT":
		more += float({"Speed": -14, "Acceleration": -9, "Strength": 6, "Finesse moves": -4}.get(name, 0))
	elif place == "P" and name == "Kick accuracy":
		more -= 6.0
	return more


## Gives a man all his ratings, so that his overall comes out near level.
static func ratings(w: World, man: Man, level: float) -> void:
	level = _within(level)
	var sort := kind(man.place)
	var all := 0.0
	for one: Array in STYLES[sort]:
		all += one[1]
	var roll := w.rng.randf() * all
	var kind_of: Array = STYLES[sort][0]
	for one: Array in STYLES[sort]:
		roll -= one[1]
		if roll < 0.0:
			kind_of = one
			break
	var much := w.rng.randf_range(0.5, 1.25)
	# Speed, quickness and leaping go together.
	var legs := w.rng.randfn(0, 4.0)
	man.ratings = {}
	for name in Sport.rating_names(Sport.FOOTBALL, man.place):
		if name in BODY:
			man.ratings[name] = clampf(w.rng.randfn(80, 8), 45, 99)
			continue
		if name == "Discipline":
			man.ratings[name] = 72
			continue
		var gift := name in GIFTS
		var value := (level if not gift else 69.0 + (level - 69.0) * 0.45) + shape(man.place, name) + float(kind_of[2].get(name, 0)) * much + w.rng.randfn(0, 4.5)
		if gift and not name in ["Strength", "Throw power", "Kick power"]:
			value += legs
		man.ratings[name] = value
	_settle(man, level + w.rng.randfn(0, 1.8), 3)
	man.ratings["Discipline"] = calm(man, w.rng.randf())


## How good the ratings of a man with this overall are.
static func _within(overall: float) -> float:
	return 70.0 + (overall - 70.0) * REACH


## Moves everything he has learned by the same, until his ratings are as good as wanted, and rounds.
static func _settle(man: Man, wanted: float, tries: int) -> void:
	for attempt in tries:
		var off := wanted - _sum(man)
		for name: String in man.ratings:
			if not name in APART:
				man.ratings[name] = clampf(float(man.ratings[name]) + off * (0.5 if name in GIFTS else 1.15), 25, 99)
	for name: String in man.ratings:
		man.ratings[name] = roundi(man.ratings[name])
	judge(man)


## A Discipline for a man who has none yet. Clever players have a little more of it, but mostly it is his character, `luck` 0 to 1.
static func calm(man: Man, luck: float) -> int:
	return clampi(roundi(72.0 + (float(man.ratings.get("Awareness", 70)) - 75.0) * 0.54 + (luck - 0.5) * 51.0), 40, 99)


## The same one each time, for players from before there was this rating.
static func give_calm(man: Man) -> void:
	man.ratings["Discipline"] = calm(man, float(absi(hash("%d%s%s%s" % [man.id, man.first, man.last, "calm"])) % 1000) / 1000.0)


static func _sum(man: Man) -> float:
	var much: Dictionary = COUNTS[kind(man.place)]
	var sum := 0.0
	var parts := 0.0
	for name: String in much:
		sum += (float(man.ratings.get(name, 50)) - shape(man.place, name)) * much[name]
		parts += much[name]
	return sum / parts


static func judge(man: Man) -> void:
	man.overall = clampi(roundi(70.0 + (_sum(man) - 70.0) / REACH), 38, 99)


## What kind of player he is, by what he is better at than others as good as he is.
static func style(man: Man) -> String:
	var level := _sum(man)
	var best := ""
	var most := -INF
	for one: Array in STYLES[kind(man.place)]:
		var fits := 0.0
		var size := 0.0
		for name: String in one[2]:
			if man.ratings.has(name):
				var usual := level if not name in GIFTS else 69.0 + (level - 69.0) * 0.45
				fits += (float(man.ratings[name]) - usual - shape(man.place, name)) * one[2][name]
				size += one[2][name] * one[2][name]
		fits /= sqrt(maxf(size, 1.0))
		if fits > most:
			most = fits
			best = one[0]
	return best


## Somebody who changes position gets what is missing and loses what isn't needed any more.
static func complete(w: World, man: Man) -> void:
	var names := Sport.rating_names(Sport.FOOTBALL, man.place)
	for name: String in man.ratings.keys():
		if not name in names:
			man.ratings.erase(name)
	for name in names:
		if name == "Discipline":
			if not man.ratings.has(name):
				give_calm(man)
		elif not man.ratings.has(name):
			man.ratings[name] = clampi(roundi(w.rng.randfn(80.0 if name in BODY else _within(man.overall) + shape(man.place, name), 4)), 25, 99)


# Franchises and files from before these ratings

static func is_old(from: Dictionary) -> bool:
	return not from.is_empty() and (from.has("Offensive IQ") or from.has("Defensive IQ") or from.has("Football IQ")) and not from.has("Awareness")


## The same man with the new ratings. What has no old rating follows from the ones closest to it.
static func modern(from: Dictionary, place: String) -> Dictionary:
	var middle := 0.0
	for name: String in from:
		middle += float(from[name]) / from.size()
	var made := {}
	for name in Sport.rating_names(Sport.FOOTBALL, place):
		if name == "Discipline":
			continue
		if name in ["Injury", "Toughness"]:
			made[name] = 80.0
			continue
		var sum := 0.0
		var parts := 0
		for old: String in BEFORE.get(name, [name]):
			if from.has(old):
				sum += float(from[old])
				parts += 1
		# All positions were rated alike before, only speed knew a position.
		made[name] = _within(sum / parts if parts else middle) + (0.0 if name == "Stamina" else shape(place, name) * (0.4 if name == "Speed" and place in ["QB", "C", "TE"] else 1.0))
	return made


## Changes a man over and leaves his overall as it was.
static func renew(man: Man) -> void:
	var before := man.overall
	man.ratings = modern(man.ratings, man.place)
	for name: String in man.ratings:
		var luck := absi(hash("%s %s %d" % [name, man.full(), man.id]))
		man.ratings[name] = 68.0 + luck % 26 if name in ["Injury", "Toughness"] else float(man.ratings[name]) + luck % 9 - 4
	_settle(man, _within(before), 6)
	give_calm(man)
	man.overall = before
