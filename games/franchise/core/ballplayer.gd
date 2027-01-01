class_name Ballplayer
extends RefCounted
## Baseball players and their ratings: the same ones as in MLB The Show's franchise mode, for hitters, catchers and pitchers.
## There is no single "IQ" in them. Plate vision, plate discipline, clutch and reaction are the head of a player, and they count a lot.

## What each rating counts in a hitter's overall. A glove counts more at short than at first: that is GLOVE.
const BAT := {"Contact vs R": 1.7, "Contact vs L": 0.7, "Power vs R": 1.5, "Power vs L": 0.6, "Plate vision": 1.6, "Plate discipline": 1.4, "Batting clutch": 0.8}
const FIELD := {"Fielding": 1.0, "Reaction": 1.3, "Arm strength": 0.45, "Arm accuracy": 0.45}
const GLOVE := {"C": 1.0, "SS": 1.5, "CF": 1.3, "2B": 1.2, "3B": 1.0, "RF": 0.8, "LF": 0.6, "1B": 0.4, "DH": 0.05}
const LEGS := {"Speed": 0.5, "Stealing": 0.25, "Baserunning": 0.25, "Bunting": 0.05, "Drag bunting": 0.05, "Durability": 0.15}
const BEHIND := {"Blocking": 0.8, "Pop time": 0.7}
const ARM := {"H/9 vs R": 1.3, "H/9 vs L": 0.7, "K/9 vs R": 1.3, "K/9 vs L": 0.7, "BB/9": 1.6, "HR/9": 1.1, "Pitching clutch": 0.9, "Velocity": 0.9, "Control": 1.1, "Break": 0.9, "Stamina": 0.6, "Durability": 0.2}

## How a position differs from an ordinary player. Never part of the overall: a slow catcher isn't a bad one.
const SHAPE := {
	"C": {"Speed": -21, "Stealing": -24, "Baserunning": -12, "Drag bunting": -14, "Contact vs R": -3, "Contact vs L": -2, "Arm strength": 6},
	"1B": {"Speed": -19, "Stealing": -22, "Baserunning": -10, "Drag bunting": -16, "Power vs R": 6, "Power vs L": 5, "Fielding": -4, "Reaction": -7, "Arm strength": -12, "Arm accuracy": -6, "Bunting": -10},
	"2B": {"Power vs R": -6, "Power vs L": -6, "Arm strength": -4, "Contact vs R": 2, "Fielding": 2, "Bunting": 4},
	"3B": {"Speed": -6, "Stealing": -10, "Power vs R": 3, "Power vs L": 3, "Arm strength": 5},
	"SS": {"Power vs R": -5, "Power vs L": -5, "Speed": 5, "Stealing": 5, "Fielding": 4, "Reaction": 5, "Arm strength": 5, "Bunting": 3},
	"LF": {"Fielding": -5, "Reaction": -5, "Arm strength": -5, "Power vs R": 3, "Power vs L": 3},
	"CF": {"Speed": 11, "Stealing": 10, "Baserunning": 6, "Fielding": 3, "Reaction": 4, "Drag bunting": 8, "Power vs R": -2, "Power vs L": -2},
	"RF": {"Power vs R": 3, "Power vs L": 3, "Arm strength": 7},
	"DH": {"Speed": -21, "Stealing": -25, "Baserunning": -12, "Power vs R": 7, "Power vs L": 7, "Fielding": -22, "Reaction": -22, "Arm strength": -16, "Arm accuracy": -14, "Drag bunting": -18, "Bunting": -14},
	"SP": {"Stamina": 4},
	"RP": {"Stamina": -36, "Velocity": 6, "K/9 vs R": 4, "K/9 vs L": 3, "BB/9": -3, "Control": -2},
}
## What kind of player he is: [name, how often, what is better or worse than his level].
const HITTERS: Array = [
	["All-round", 4.0, {}],
	["Slugger", 2.4, {"Power vs R": 13, "Power vs L": 13, "Contact vs R": -7, "Contact vs L": -7, "Plate vision": -9, "Speed": -7, "Stealing": -10, "Bunting": -18}],
	["Contact bat", 2.2, {"Contact vs R": 9, "Contact vs L": 9, "Plate vision": 10, "Power vs R": -13, "Power vs L": -13, "Bunting": 10}],
	["Patient bat", 1.6, {"Plate discipline": 14, "Plate vision": 4, "Contact vs R": -5, "Contact vs L": -5}],
	["Glove first", 1.8, {"Fielding": 11, "Reaction": 11, "Arm accuracy": 7, "Arm strength": 5, "Power vs R": -9, "Power vs L": -9, "Contact vs R": -4, "Contact vs L": -4, "Blocking": 8}],
	["Speedster", 1.6, {"Speed": 14, "Stealing": 18, "Baserunning": 12, "Drag bunting": 18, "Power vs R": -10, "Power vs L": -10}],
]
const PITCHERS: Array = [
	["All-round", 3.0, {}],
	["Power arm", 2.4, {"Velocity": 13, "K/9 vs R": 9, "K/9 vs L": 9, "BB/9": -9, "Control": -8, "HR/9": -4}],
	["Control arm", 2.2, {"BB/9": 12, "Control": 11, "Velocity": -11, "K/9 vs R": -7, "K/9 vs L": -7, "Stamina": 4}],
	["Ground-ball arm", 1.8, {"HR/9": 13, "Break": 6, "H/9 vs R": 3, "H/9 vs L": 3, "K/9 vs R": -8, "K/9 vs L": -8}],
	["Breaking-ball arm", 1.8, {"Break": 13, "K/9 vs R": 4, "K/9 vs L": 4, "Velocity": -8}],
]
## The eight numbers of the round wheel: the whole list is one click away.
const WHEEL_BAT := {"Contact": ["Contact vs R", "Contact vs L"], "Power": ["Power vs R", "Power vs L"], "Vision": ["Plate vision"], "Discipline": ["Plate discipline"], "Fielding": ["Fielding", "Reaction"], "Arm": ["Arm strength", "Arm accuracy"], "Speed": ["Speed", "Baserunning"], "Clutch": ["Batting clutch"]}
const WHEEL_ARM := {"H/9": ["H/9 vs R", "H/9 vs L"], "K/9": ["K/9 vs R", "K/9 vs L"], "BB/9": ["BB/9"], "HR/9": ["HR/9"], "Velocity": ["Velocity"], "Control": ["Control"], "Break": ["Break"], "Clutch": ["Pitching clutch"]}
## Names these ratings go by in roster files.
const ALSO := {"Contact vs R": ["contactr", "conr", "contactright"], "Contact vs L": ["contactl", "conl", "contactleft"], "Power vs R": ["powerr", "powr", "powerright"], "Power vs L": ["powerl", "powl", "powerleft"],
	"Plate vision": ["vision", "vis"], "Plate discipline": ["discipline", "disc"], "Batting clutch": ["clutch", "clu"], "Bunting": ["bunt", "sacbunt", "bnt"], "Drag bunting": ["dragbunt", "dbnt"], "Fielding": ["fld", "fieldingability"],
	"Reaction": ["reac"], "Arm strength": ["arm", "armstr"], "Arm accuracy": ["acc", "armacc"], "Blocking": ["blk"], "Pop time": ["pop"], "Speed": ["spd"], "Stealing": ["steal", "stl"], "Baserunning": ["baserunningaggressiveness", "aggressiveness", "bragg"],
	"Durability": ["dur"], "H/9 vs R": ["h9r", "h9right"], "H/9 vs L": ["h9l", "h9left"], "K/9 vs R": ["k9r", "k9right"], "K/9 vs L": ["k9l", "k9left"], "BB/9": ["bb9"], "HR/9": ["hr9"], "Pitching clutch": ["pclt", "pitchclutch"],
	"Velocity": ["velo", "vel"], "Control": ["ctrl"], "Break": ["brk", "movement"], "Stamina": ["sta"]}

## Gifts that have little to do with how good he is: a star isn't fast because he is a star.
const GIFTS: Array[String] = ["Speed", "Stealing", "Baserunning", "Bunting", "Drag bunting", "Durability", "Arm strength"]

## Who can play somewhere else too: [how often, how often a second one on top, where and how likely]. Shortstops and center
## fielders have the best gloves and legs, so they can move to the easier spots around them.
const SECOND := {
	"SS": [0.72, 0.40, {"2B": 5.0, "3B": 4.0, "CF": 0.8, "LF": 0.5}],
	"CF": [0.70, 0.42, {"LF": 4.5, "RF": 4.5, "2B": 0.5}],
	"2B": [0.40, 0.25, {"SS": 2.5, "3B": 3.0, "LF": 1.5, "1B": 0.5}],
	"3B": [0.38, 0.22, {"1B": 3.5, "2B": 2.0, "SS": 1.0, "LF": 1.0}],
	"LF": [0.34, 0.18, {"RF": 3.5, "1B": 1.5, "CF": 1.0}],
	"RF": [0.34, 0.18, {"LF": 3.5, "CF": 1.5, "1B": 1.0}],
	"1B": [0.22, 0.10, {"LF": 2.0, "3B": 1.0, "RF": 0.7}],
	"C": [0.14, 0.05, {"1B": 3.0, "3B": 0.6, "LF": 0.5}],
	"DH": [0.28, 0.08, {"1B": 3.0, "LF": 2.0}],
}
## What a game away from his own position costs in points of overall: a spot he knows, one close to it, anything else.
const AWAY: Array[float] = [1.5, 7.0, 15.0]
## And what it costs his team's fielding.
const LOST: Array[float] = [0.06, 0.25, 0.40]

static var _counts := {}
static var _lock := Mutex.new()


static func pitches(place: String) -> bool:
	return place in ["SP", "RP"]


## What each rating counts at a position.
static func counts(place: String) -> Dictionary:
	_lock.lock()
	if not _counts.has(place):
		var made := {}
		if pitches(place):
			made = ARM.duplicate()
			if place == "RP":
				made["Stamina"] = 0.0
		else:
			made = BAT.duplicate()
			made.merge(LEGS)
			for name: String in FIELD:
				made[name] = FIELD[name] * GLOVE[place]
			if place in ["C", "1B", "DH"]:
				made["Speed"] = 0.12
				made["Stealing"] = 0.05
			if place == "C":
				made.merge(BEHIND)
		_counts[place] = made
	var found: Dictionary = _counts[place]
	_lock.unlock()
	return found


## Finds out where else he can play. A good glove for his level gets him there more often.
static func learn_places(rng: RandomNumberGenerator, man: Man) -> void:
	man.also = ""
	if not SECOND.has(man.place):
		return
	var row: Array = SECOND[man.place]
	var glove := (float(man.ratings.get("Fielding", 50)) + float(man.ratings.get("Reaction", 50))) / 2.0 - float(SHAPE[man.place].get("Fielding", 0)) - man.overall
	var from: Dictionary = (row[2] as Dictionary).duplicate()
	if man.hand == "L":
		# Nobody who throws with his left hand plays these.
		for place: String in ["2B", "3B", "SS"]:
			from.erase(place)
	var known: Array[String] = []
	for chance: float in [row[0], row[1]]:
		if from.is_empty() or rng.randf() > chance + clampf(glove * 0.012, -0.12, 0.15):
			break
		var all := 0.0
		for place: String in from:
			all += from[place]
		var roll := rng.randf() * all
		for place: String in from:
			roll -= from[place]
			if roll <= 0.0 or place == from.keys()[-1]:
				known.append(place)
				from.erase(place)
				break
	man.also = ", ".join(known)


## Whoever is used near his own position all the time learns to play there.
static func used_to(w: World) -> void:
	for club in w.clubs:
		for row: Array in club.lineup():
			var man: Man = row[0]
			if away(man, row[1]) == 1 and not "," in man.also and not (man.hand == "L" and row[1] in ["2B", "3B", "SS"]):
				man.also = row[1] if man.also == "" else man.also + ", " + row[1]


## Positions somebody wrote into a file, "2B/3B" for example: only those that exist and aren't his own.
static func read_places(said: String, place: String) -> String:
	var known: Array[String] = []
	for one in said.to_upper().replace("/", ",").replace(";", ",").replace(" ", ",").split(",", false):
		if SECOND.has(one) and one != place and not one in known and not pitches(place):
			known.append(one)
	return ", ".join(known.slice(0, 3))


## 0 for a spot he knows, 1 for one close to his own, 2 for anything else, -1 for his own or the plate only.
static func away(man: Man, place: String) -> int:
	if man.place == place or place == "DH":
		return -1
	return 0 if man.plays(place) else (1 if Club._near(man.place, place) else 2)


## How good he is at a position. Never better than at his own.
static func overall_at(man: Man, place: String) -> float:
	var step := away(man, place)
	return float(man.overall) if step < 0 else minf(man.overall, _sum(man, place)) - AWAY[step]


## Gives a man all his ratings, so that his overall comes out near level.
static func ratings(w: World, man: Man, level: float) -> void:
	var style: Dictionary = _style(w, HITTERS if not pitches(man.place) else PITCHERS)
	var much := w.rng.randf_range(0.5, 1.25)
	var shape: Dictionary = SHAPE[man.place]
	var split := _split(w, man)
	man.ratings = {}
	var own := {}
	for name in Sport.rating_names(Sport.BASEBALL, man.place):
		own[name] = (level if not name in GIFTS else 67.0 + (level - 67.0) * 0.45) + float(shape.get(name, 0)) + float(style.get(name, 0)) * much + w.rng.randfn(0, 5.5 if not name in GIFTS else 8.0) + float(split.get(name, 0.0))
	# A man hits both hands nearly alike, apart from the usual difference.
	for pair: Array in [["Contact vs R", "Contact vs L"], ["Power vs R", "Power vs L"], ["H/9 vs R", "H/9 vs L"], ["K/9 vs R", "K/9 vs L"]]:
		if own.has(pair[0]):
			own[pair[1]] = own[pair[0]] - float(shape.get(pair[0], 0)) + float(shape.get(pair[1], 0)) - float(split.get(pair[0], 0.0)) + float(split.get(pair[1], 0.0)) + w.rng.randfn(0, 3.0)
	man.ratings = own
	_settle(man, level + w.rng.randfn(0, 2.4))
	learn_places(w.rng, man)


static func _style(w: World, from: Array) -> Dictionary:
	var all := 0.0
	for one: Array in from:
		all += one[1]
	var roll := w.rng.randf() * all
	for one: Array in from:
		roll -= one[1]
		if roll < 0:
			return one[2]
	return {}


## Everybody is better against the other hand.
static func _split(w: World, man: Man) -> Dictionary:
	var much := w.rng.randf_range(0.3, 1.5)
	if pitches(man.place):
		return {"H/9 vs R": 2.0 * much, "K/9 vs R": 2.0 * much, "H/9 vs L": -3.0 * much, "K/9 vs L": -3.0 * much} if man.hand == "R" else {"H/9 vs L": 6.0 * much, "K/9 vs L": 6.0 * much, "H/9 vs R": -1.5 * much, "K/9 vs R": -1.5 * much}
	match man.bats:
		"L": return {"Contact vs R": 2.5 * much, "Power vs R": 2.5 * much, "Contact vs L": -7.0 * much, "Power vs L": -7.0 * much}
		"R": return {"Contact vs L": 4.5 * much, "Power vs L": 4.5 * much, "Contact vs R": -1.0 * much, "Power vs R": -1.0 * much}
	return {}


## Moves all of them by the same, so that the overall is the wanted one, and rounds. What goes past 99 is lost: nobody is made
## perfect at everything because one thing can't get better.
static func _settle(man: Man, wanted: float, tries := 1) -> void:
	for attempt in tries:
		var off := wanted - _sum(man)
		for name: String in man.ratings:
			man.ratings[name] = clampf(float(man.ratings[name]) + off, 25, 99)
	for name: String in man.ratings:
		man.ratings[name] = roundi(man.ratings[name])
	judge(man)


static func _sum(man: Man, where := "") -> float:
	var place := where if where != "" else man.place
	var shape: Dictionary = SHAPE[place]
	var much := counts(place)
	var sum := 0.0
	var parts := 0.0
	for name: String in much:
		sum += (float(man.ratings.get(name, 50)) - float(shape.get(name, 0))) * much[name]
		parts += much[name]
	return sum / parts


static func judge(man: Man) -> void:
	man.overall = clampi(roundi(_sum(man)), 38, 99)


## Somebody who changes position gets what is missing and loses what isn't needed any more, a catcher's hands for example.
static func complete(w: World, man: Man) -> void:
	var names := Sport.rating_names(Sport.BASEBALL, man.place)
	for name: String in man.ratings.keys():
		if not name in names:
			man.ratings.erase(name)
	for name in names:
		if not man.ratings.has(name):
			man.ratings[name] = clampi(roundi(w.rng.randfn(man.overall + float(SHAPE[man.place].get(name, 0)), 4)), 25, 99)


# Franchises and files from before these ratings

static func is_old(from: Dictionary) -> bool:
	return from.has("Hitting IQ") or from.has("Pitching IQ") or from.has("Fielding IQ") or from.has("Composure")


## The same man with the new ratings. What has no old rating follows from the ones closest to it.
static func modern(from: Dictionary, place: String) -> Dictionary:
	var of := func(names: Array) -> float:
		var sum := 0.0
		for name: String in names:
			sum += float(from.get(name, 65)) / names.size()
		return sum
	if pitches(place):
		var hits: float = of.call(["Movement", "Pitching IQ"])
		var strikes: float = of.call(["Velocity", "Movement", "Pitching IQ"])
		return {"H/9 vs R": hits, "H/9 vs L": hits - 2, "K/9 vs R": strikes, "K/9 vs L": strikes - 2, "BB/9": of.call(["Control", "Pitching IQ"]), "HR/9": of.call(["Movement", "Pitching IQ"]), "Pitching clutch": of.call(["Composure"]), "Velocity": of.call(["Velocity"]), "Control": of.call(["Control"]), "Break": of.call(["Movement"]),
			"Stamina": of.call(["Stamina"]) + float(SHAPE[place].get("Stamina", 0)), "Durability": of.call(["Durability"])}
	var head: float = of.call(["Hitting IQ"])
	var legs: float = of.call(["Speed"])
	var made := {"Contact vs R": of.call(["Contact"]), "Contact vs L": of.call(["Contact"]) - 1, "Power vs R": of.call(["Power"]), "Power vs L": of.call(["Power"]) - 1, "Plate vision": of.call(["Contact", "Hitting IQ"]), "Plate discipline": of.call(["Discipline", "Hitting IQ"]), "Batting clutch": head,
		"Fielding": of.call(["Fielding"]), "Reaction": of.call(["Fielding IQ"]), "Arm strength": of.call(["Arm"]), "Arm accuracy": of.call(["Arm", "Fielding IQ"]), "Speed": legs, "Stealing": legs - 3, "Baserunning": (legs + head) / 2.0, "Bunting": of.call(["Contact"]) - 8, "Drag bunting": legs - 8, "Durability": 72.0}
	if place == "C":
		made["Blocking"] = of.call(["Fielding", "Fielding IQ"])
		made["Pop time"] = of.call(["Arm"])
	return made


## Changes a man over and leaves his overall as it was.
static func renew(man: Man) -> void:
	var before := man.overall
	man.ratings = modern(man.ratings, man.place)
	man.ratings = man.ratings.duplicate()
	if man.ratings.has("Durability") and not pitches(man.place):
		man.ratings["Durability"] = 60.0 + absi(hash(man.full() + str(man.id))) % 26
	_settle(man, before, 5)
	man.overall = before


## [name, number] for the round wheel.
static func wheel(man: Man) -> Array:
	var from: Dictionary = WHEEL_ARM if pitches(man.place) else WHEEL_BAT
	return from.keys().map(func(name: String) -> Array:
		var sum := 0.0
		for one: String in from[name]:
			sum += float(man.ratings.get(one, 50))
		return [name, roundi(sum / from[name].size())])
