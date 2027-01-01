class_name GridFlags
extends RefCounted
## The fouls of a football game: how often each one is called, who commits it, whether the coach takes the yards or the play, and where
## the ball goes then. How often is what was counted in the professional season of 2024, and college with its own rules: a shorter
## pass interference, fifteen yards for a receiver who pushes off, no illegal contact, and targeting, which sends a man off.

## "side" is who commits it. "when": "before" the snap, so there is no play; "during" it, and taking the yards means the play never
## was; "after" it, and the yards come on top; "punt" on the way back. "on" are the endings it goes with. Pairs are [professional,
## college]: "often" a game for both teams together, and yards. "auto" gives a first down whatever the yards, "loss" costs the down.
const FOULS := {
	"false start": {"name": "False start", "side": "off", "when": "before", "often": [2.49, 2.45], "yards": [5, 5], "signal": "roll", "who": {"LT": 4, "LG": 3, "C": 1.5, "RG": 3, "RT": 4, "TE": 2.5, "WR": 1.5}},
	"delay": {"name": "Delay of game", "side": "off", "when": "before", "often": [0.62, 0.55], "yards": [5, 5], "signal": "delay", "who": {"QB": 1}},
	"neutral zone": {"name": "Neutral zone infraction", "side": "def", "when": "before", "often": [0.46, 0.50], "yards": [5, 5], "signal": "hips", "who": {"LE": 3, "DT": 3, "RE": 3, "LOLB": 1, "ROLB": 1}},
	"too many": {"name": "Too many men on the field", "side": "def", "when": "before", "often": [0.23, 0.20], "yards": [5, 5], "signal": "head", "who": {}},

	"formation": {"name": "Illegal formation", "side": "off", "when": "during", "on": ["run", "caught", "missed", "sack", "stolen"], "often": [0.69, 0.45], "yards": [5, 5], "signal": "roll", "who": {"LT": 3, "RT": 3, "WR": 2, "TE": 1}},
	"shift": {"name": "Illegal shift", "side": "off", "when": "during", "on": ["run", "caught", "missed", "sack", "stolen"], "often": [0.29, 0.25], "yards": [5, 5], "signal": "shift", "who": {"WR": 3, "TE": 2, "HB": 1}},
	"motion": {"name": "Illegal motion", "side": "off", "when": "during", "on": ["run", "caught", "missed", "sack", "stolen"], "often": [0.09, 0.15], "yards": [5, 5], "signal": "motion", "who": {"WR": 3, "TE": 1, "HB": 1}},
	"holding": {"name": "Holding", "side": "off", "when": "during", "on": ["run", "caught", "missed", "sack", "stolen"], "often": [2.60, 2.50], "yards": [10, 10], "signal": "wrist", "fight": "line", "who": {"LT": 4.5, "LG": 4, "C": 3, "RG": 4, "RT": 4.5, "TE": 2.5, "WR": 1.5}},
	"hands": {"name": "Illegal use of hands", "side": "off", "when": "during", "on": ["run", "caught", "missed", "sack"], "often": [0.18, 0.12], "yards": [10, 15], "signal": "hands", "fight": "line", "who": {"LT": 3, "LG": 2, "C": 1, "RG": 2, "RT": 3}},
	"ineligible": {"name": "Ineligible man downfield", "side": "off", "when": "during", "on": ["caught", "missed"], "often": [0.44, 0.45], "yards": [5, 5], "signal": "one on head", "who": {"LT": 1, "LG": 2, "C": 2, "RG": 2, "RT": 1}},
	"push off": {"name": "Offensive pass interference", "side": "off", "when": "during", "on": ["caught"], "often": [0.31, 0.32], "yards": [10, 15], "signal": "push", "who": {"WR": 5, "TE": 2}},
	"illegal block": {"name": "Illegal block", "side": "off", "when": "during", "on": ["run", "caught"], "often": [0.16, 0.25], "yards": [15, 15], "signal": "chop", "who": {"WR": 2, "TE": 2, "LG": 1, "C": 1, "RG": 1, "LT": 1, "RT": 1}},
	"grounding": {"name": "Intentional grounding", "side": "off", "when": "during", "on": ["missed"], "often": [0.13, 0.13], "yards": [10, 10], "loss": true, "signal": "grounding", "who": {"QB": 1}},

	"offside": {"name": "Offside", "side": "def", "when": "during", "on": ["run", "caught", "missed", "sack", "stolen"], "often": [0.84, 0.70], "yards": [5, 5], "signal": "hips", "who": {"LE": 4, "DT": 2, "RE": 4, "LOLB": 1, "ROLB": 1}},
	"interference": {"name": "Pass interference", "side": "def", "when": "during", "on": ["missed"], "often": [1.21, 1.15], "yards": [0, 15], "auto": [true, true], "signal": "push", "fight": "cover", "who": {"CB": 7, "FS": 1, "SS": 1.5, "MLB": 0.6, "LOLB": 0.5, "ROLB": 0.5}},
	"defensive holding": {"name": "Defensive holding", "side": "def", "when": "during", "on": ["caught", "missed", "sack", "stolen"], "often": [0.88, 0.50], "yards": [5, 10], "auto": [true, true], "signal": "wrist", "fight": "cover", "who": {"CB": 7, "SS": 1.5, "FS": 1, "LOLB": 1, "MLB": 1, "ROLB": 1}},
	"contact": {"name": "Illegal contact", "side": "def", "when": "during", "on": ["caught", "missed", "sack", "stolen"], "often": [0.29, 0.0], "yards": [5, 0], "auto": [true, true], "signal": "contact", "fight": "cover", "who": {"CB": 7, "SS": 2, "LOLB": 1, "ROLB": 1}},
	"defensive hands": {"name": "Hands to the face", "side": "def", "when": "during", "on": ["run", "caught", "missed", "sack"], "often": [0.17, 0.15], "yards": [5, 15], "auto": [true, true], "signal": "hands", "who": {"LE": 2, "DT": 2, "RE": 2, "CB": 1}},
	"roughing": {"name": "Roughing the passer", "side": "def", "when": "during", "on": ["missed", "stolen", "sack"], "often": [0.24, 0.28], "yards": [15, 15], "auto": [true, true], "signal": "rough", "who": {"LE": 4, "DT": 4, "RE": 4, "LOLB": 2, "ROLB": 2, "MLB": 1}},

	"late roughing": {"name": "Roughing the passer", "side": "def", "when": "after", "on": ["caught"], "often": [0.13, 0.15], "yards": [15, 15], "auto": [true, true], "signal": "rough", "who": {"LE": 4, "DT": 4, "RE": 4, "LOLB": 2, "ROLB": 2, "MLB": 1}},
	"mask": {"name": "Face mask", "side": "def", "when": "after", "on": ["run", "caught", "sack"], "often": [0.34, 0.36], "yards": [15, 15], "auto": [true, true], "signal": "mask", "who": {"LE": 1, "DT": 1, "RE": 1, "LOLB": 2, "MLB": 2, "ROLB": 2, "CB": 3, "SS": 2, "FS": 2}},
	"horse collar": {"name": "Horse collar tackle", "side": "def", "when": "after", "on": ["run", "caught"], "often": [0.07, 0.10], "yards": [15, 15], "auto": [true, true], "signal": "collar", "who": {"CB": 3, "SS": 2, "FS": 2, "LOLB": 1, "MLB": 1, "ROLB": 1}},
	"rough": {"name": "Unnecessary roughness", "side": "def", "when": "after", "on": ["run", "caught", "sack"], "often": [0.46, 0.45], "yards": [15, 15], "auto": [true, true], "signal": "chop", "who": {"LE": 1, "DT": 1, "RE": 1, "LOLB": 2, "MLB": 2, "ROLB": 2, "CB": 2, "SS": 2, "FS": 2}},
	"targeting": {"name": "Targeting", "side": "def", "when": "after", "on": ["caught", "run"], "often": [0.0, 0.20], "yards": [15, 15], "auto": [true, true], "signal": "targeting", "off": true, "who": {"SS": 3, "FS": 3, "MLB": 2, "LOLB": 1, "ROLB": 1, "CB": 2}},
	"offense rough": {"name": "Unnecessary roughness", "side": "off", "when": "after", "on": ["run", "caught", "missed"], "often": [0.30, 0.30], "yards": [15, 15], "signal": "chop", "who": {"LT": 2, "LG": 2, "C": 2, "RG": 2, "RT": 2, "TE": 1, "WR": 1}},
	"unsportsmanlike": {"name": "Unsportsmanlike conduct", "side": "off", "when": "after", "on": ["run", "caught"], "often": [0.12, 0.18], "yards": [15, 15], "signal": "arms out", "who": {"WR": 4, "TE": 1, "HB": 2, "LT": 1, "RT": 1}},
	"taunting": {"name": "Unsportsmanlike conduct", "side": "def", "when": "after", "on": ["run", "caught", "missed", "sack"], "often": [0.13, 0.18], "yards": [15, 15], "auto": [true, true], "signal": "arms out", "who": {"CB": 4, "LE": 1, "RE": 1, "SS": 1, "MLB": 1}},

	"return holding": {"name": "Holding", "side": "def", "when": "punt", "often": [0.32, 0.30], "yards": [10, 10], "signal": "wrist", "who": {"CB": 2, "SS": 2, "FS": 1, "LOLB": 2, "ROLB": 2}},
	"block in the back": {"name": "Block in the back", "side": "def", "when": "punt", "often": [0.22, 0.28], "yards": [10, 10], "signal": "back", "who": {"CB": 2, "SS": 2, "FS": 2, "LOLB": 1, "ROLB": 1}},
	"catch interference": {"name": "Kick catch interference", "side": "off", "when": "punt", "often": [0.05, 0.08], "yards": [15, 15], "signal": "push", "who": {"TE": 1, "WR": 1}},
	"roughing the kicker": {"name": "Roughing the kicker", "side": "def", "when": "punt", "often": [0.03, 0.05], "yards": [15, 15], "auto": [true, true], "signal": "kicker", "who": {"LE": 1, "RE": 1, "LOLB": 1, "ROLB": 1, "CB": 1}},
	"running into": {"name": "Running into the kicker", "side": "def", "when": "punt", "often": [0.04, 0.05], "yards": [5, 5], "signal": "into kicker", "who": {"LE": 1, "RE": 1, "LOLB": 1, "ROLB": 1, "CB": 1}}}

## How often a game each ending comes, for both teams together, and how many snaps there are.
const PLAYS := {"run": [52.0, 64.5], "caught": [47.0, 47.0], "missed": [22.8, 23.7], "sack": [4.8, 4.4], "stolen": [1.8, 1.8], "punt": [8.6, 8.1]}
const SNAPS := [141.0, 153.0]
## How deep a pass of each kind is when somebody is held off it, in yards.
const DEEP := {"quick": 7.0, "middle": 16.0, "deep": 34.0, "screen": 4.0, "action": 23.0}
## Two flags against both teams: nobody gets anything.
const BOTH := 0.045
## What an ordinary line-up's temper is, so that a club of ordinary men gets the ordinary number of flags.
const ORDINARY := {false: [1.13, 1.09], true: [1.15, 1.16]}

var game: GridGame
var _college := 0
## How easily both clubs draw flags, [with the ball, without it], where 1 is ordinary.
var temper: Array = [[1.0, 1.0], [1.0, 1.0]]
## For every ending, "run 0" in the professional league and "run 1" in college: [[foul, chance]...] and the sum of those chances.
static var _during := {}


func _init(its_game: GridGame) -> void:
	game = its_game
	_college = int(game.w.college)
	for who in 2:
		for part in 2:
			var sum := 0.0
			var many := 0
			for place: String in [["QB", "LT", "LG", "C", "RG", "RT", "TE", "WR", "HB"], ["LE", "DT", "RE", "LOLB", "MLB", "ROLB", "CB", "SS", "FS"]][part]:
				for man: Man in (game.men[who][place] as Array).slice(0, 2 if place in ["DT", "CB", "WR"] else 1):
					sum += badness(man, game.w.college)
					many += 1
			temper[who][part] = sum / maxf(many, 1.0) / float(ORDINARY[game.w.college][part])
	if _during.is_empty():
		for college in 2:
			for key: String in FOULS:
				var foul: Dictionary = FOULS[key]
				if foul["when"] == "before" or foul["often"][college] <= 0.0:
					continue
				var hows: Array = foul.get("on", ["punt"])
				var plays := 0.0
				for how: String in hows:
					plays += float(PLAYS[how][college])
				for how: String in hows:
					var row: Array = _during.get_or_add("%s %d" % [how, college], [[], 0.0])
					row[0].append([key, foul["often"][college] / plays])
					row[1] += foul["often"][college] / plays


## How often he gets caught at something, around 1. Head and temper decide, and what he has learned in his years.
static func badness(man: Man, college: bool) -> float:
	return exp(2.1 * (0.5 - GridMinds.discipline_of(man))) * (1.18 - 0.36 * GridMinds.experience_of(man, college))


# ---------------------------------------------------------------- what is called

## A foul before the ball is snapped, or nothing.
func before(side: int) -> Dictionary:
	var rng := game.rng
	var roll := rng.randf() * float(SNAPS[_college])
	for key: String in ["false start", "delay", "neutral zone", "too many"]:
		var by: int = side if FOULS[key]["side"] == "off" else 1 - side
		var often: float = FOULS[key]["often"][_college] * float(temper[by][int(by != side)])
		# The noise is for the home club.
		if by == side: often *= [1.22, 0.78][side] if _college else [1.14, 0.86][side]
		roll -= often
		if roll < 0.0:
			return _made(key, by, {})
	return {}


## What was called on a play that ended like this, already ruled on. An empty answer is a clean play. Everything that is needed is in
## `now` and `end`, so that somebody who shows the game can ask before he settles it.
func judge(now: Dictionary, end: Dictionary) -> Dictionary:
	if now["what"] == "flag":
		return rule(now, end, now["flag"])
	var how: String = end["how"]
	if how in ["good", "wide"]:
		return {}
	var side: int = now["side"]
	var rng := game.rng
	var roll := rng.randf()
	var row: Array = _during["%s %d" % [how, _college]]
	# Most plays are clean, and no two clubs are so wild that this one could still be called.
	if roll > float(row[1]) * 2.6:
		return {}
	for pair: Array in row[0]:
		var key: String = pair[0]
		var foul: Dictionary = FOULS[key]
		if foul["when"] == "after" and (end["lost"] or end["gain"] >= 100 - int(now["spot"]) or end["gain"] <= -int(now["spot"])):
			continue
		if key == "grounding" and end.get("defended") or key == "interference" and end.get("dropped"):
			continue
		if how == "punt" and key != "roughing the kicker" and key != "running into" and not _runs_back(end, key):
			continue
		var by: int = side if foul["side"] == "off" else 1 - side
		var chance: float = pair[1] * float(temper[by][int(by != side)])
		match foul.get("fight", ""):
			# Whoever is beaten grabs.
			"line": chance *= exp(0.22 * (float(game._u[1 - side]["rush"]) - float(game._u[side]["block"])))
			"cover": chance *= exp(0.18 * (float(game._u[side]["pass"]) - float(game._u[1 - side]["cover"])))
		roll -= chance
		if roll < 0.0:
			return rule(now, end, _made(key, by, end))
	return {}


## Only a man who brings it back needs blocks, and only a man under the ball can be run into.
func _runs_back(end: Dictionary, key: String) -> bool:
	if not end.has("ends"):
		return true
	return end["ends"] == "fair catch" or end["back"] > 0 if key == "catch interference" else end["back"] > 2


func _made(key: String, by: int, end: Dictionary) -> Dictionary:
	var foul: Dictionary = FOULS[key]
	return {"key": key, "name": foul["name"], "by": by, "when": foul["when"], "signal": foul["signal"], "man": _guilty(foul, by, end), "yards": int(foul["yards"][_college]), "auto": (foul.get("auto", [false, false]) as Array)[_college], "loss": foul.get("loss", false)}


## Who did it: a man of the right place, sooner one who does such things. On a field that is played on, end["on"] are the men who were
## there and end["did"] may name him by the foul.
func _guilty(foul: Dictionary, by: int, end: Dictionary) -> Man:
	if (foul["who"] as Dictionary).is_empty():
		return null
	var seen: Man = (end.get("did", {}) as Dictionary).get(foul["signal"] + " " + foul["side"])
	if seen and seen.club == game.clubs[by] and game.rng.randf() < 0.85:
		return seen
	var there: Array = end.get("on", [])
	var men: Array = []
	var shares: Array = []
	for place: String in foul["who"]:
		var some: Array = game.men[by][place]
		var many: int = {"WR": 3, "CB": 3, "DT": 2, "HB": 1, "QB": 1}.get(place, 1)
		for man: Man in some if not there.is_empty() else some.slice(0, many):
			if not there.is_empty() and not man in there or man in men:
				continue
			men.append(man)
			shares.append(float(foul["who"][place]) * pow(badness(man, game.w.college), 0.55))
	return GridSim._pick(game.rng, men, shares) if not men.is_empty() else null


# ---------------------------------------------------------------- what comes of it

## Writes into the flag what the other coach does with it: "ruling" is "taken", "declined" or "offset", "voids" says that the play never
## was, "moved" how far the ball went, and "to" where things stand after it.
func rule(now: Dictionary, end: Dictionary, flag: Dictionary) -> Dictionary:
	var side: int = now["side"]
	var spot: int = now["spot"]
	flag["against"] = "offense" if flag["by"] == side else "defense"
	flag["voids"] = false
	flag["moved"] = 0
	flag["ruling"] = "taken"
	flag["cost"] = 0.0
	match flag["when"]:
		"before":
			flag["voids"] = true
			_walk(now, flag, spot)
			flag["cost"] = absf(worth(flag["to"]["down"], flag["to"]["need"], flag["to"]["spot"]) - worth(now["down"], now["need"], spot))
			return flag
		"after":
			var mine: bool = flag["by"] == side
			var at: int = spot + int(end["gain"])
			flag["moved"] = half(flag["yards"], at if mine else 100 - at)
			flag["cost"] = 0.063 * int(flag["moved"]) + (0.0 if mine else maxf(_first(at) - worth(int(now["down"]) + 1, maxi(int(now["need"]) - int(end["gain"]), 1), at), 0.0) if int(end["gain"]) < int(now["need"]) else 0.0)
			return flag
		"punt":
			if flag["key"] in ["roughing the kicker", "running into"]:
				_walk(now, flag, spot)
				# Fourth and short enough, or from wherever it is caught: nobody gives a punt back for five yards and another one.
				flag["voids"] = flag["to"]["first"]
				if not flag["voids"]:
					_declines(flag)
				return flag
			var to: int = end["to"]
			var own: bool = flag["by"] != side
			flag["moved"] = half(flag["yards"], to if own else 100 - to)
			flag["cost"] = 0.063 * int(flag["moved"])
			return flag
	if end["how"] != "stolen" and game.rng.randf() < BOTH:
		flag["ruling"] = "offset"
		flag["voids"] = true
		flag["to"] = {"spot": spot, "down": now["down"], "need": now["need"], "first": false}
		return flag
	if flag["key"] == "interference":
		# In the professional league from where it happened, in college never more than fifteen yards.
		var far: int = end["air"] if end.has("air") else roundi(float(DEEP[now["card"]["kind"]]) * game.rng.randf_range(0.55, 1.45))
		flag["yards"] = clampi(far, 1, 99 - spot) if not _college else clampi(far, 2, 15)
		flag["far"] = true
	_walk(now, flag, spot)
	# A passer's own end zone is no place to hold anybody.
	if flag["key"] in ["holding", "grounding"] and spot <= 7 and end["how"] in ["missed", "sack", "caught"] and game.rng.randf() < 0.3:
		flag["to"]["safety"] = true
	flag["voids"] = true
	if not _wants(now, end, flag):
		_declines(flag)
	return flag


static func _declines(flag: Dictionary) -> void:
	flag["ruling"] = "declined"
	flag["voids"] = false
	flag["moved"] = 0


## Never more than half the way to the goal line.
static func half(yards: int, room: int) -> int:
	return mini(yards, room / 2)


## Where the ball goes from `spot`, and which down it is then.
func _walk(now: Dictionary, flag: Dictionary, spot: int) -> void:
	var back: bool = flag["by"] == now["side"]
	var moved: int = flag["yards"] if flag.get("far", false) and not _college else half(flag["yards"], spot if back else 100 - spot)
	flag["moved"] = moved
	var to := {"spot": spot - moved if back else spot + moved, "down": now["down"], "need": now["need"] + moved if back else int(now["need"]) - moved, "first": false}
	if not back and (flag["auto"] or to["need"] <= 0):
		to.merge({"first": true, "down": 1, "need": mini(10, 100 - int(to["spot"]))}, true)
	elif flag["loss"]:
		to["down"] += 1
	flag["to"] = to


## Whether the other coach is better off with the yards than with the play.
func _wants(now: Dictionary, end: Dictionary, flag: Dictionary) -> bool:
	var side: int = now["side"]
	var theirs: bool = flag["by"] != side
	var to: Dictionary = flag["to"]
	var spot: int = now["spot"]
	var at: int = spot + int(end["gain"])
	var scores: bool = at >= 100 and not end["lost"]
	if int(now["extra"]) == 0 and float(now["clock"]) - float(now["used"]) <= 0.0:
		# That was the last play, unless a foul of the defense gives another one.
		var ahead: int = (7 if scores else 0) - int(now["behind"])
		if theirs:
			return ahead < 0 or ahead == 0 and not scores
		return scores
	var after: float
	if end["lost"]:
		after = -6.95 if end.get("six", false) else -worth(1, 10, clampi(100 - at, 1, 99))
	elif scores:
		after = 6.95
	elif at <= 0:
		after = -3.5
	else:
		var need: int = int(now["need"]) - int(end["gain"])
		after = worth(1, mini(10, 100 - at), at) if need <= 0 else worth(int(now["down"]) + 1, need, at)
	var instead := -3.5 if to.get("safety", false) else worth(to["down"], to["need"], to["spot"])
	flag["cost"] = absf(instead - after)
	return instead > after if theirs else instead < after


## What the ball is worth there, in points, for whoever has it.
static func worth(down_now: int, needs: int, at: int) -> float:
	if down_now > 4:
		return -_first(100 - at)
	var fails := maxf(3.0 * clampf(1.55 - (117 - at) / 62.0, 0.0, 0.97) if at >= 60 else -9.0, -_first(clampi(100 - at - 41, 20, 90)))
	var makes: float = [0.87 * exp(-0.026 * needs), 0.83 * exp(-0.048 * needs), 0.75 * exp(-0.11 * needs), 0.0][down_now - 1]
	return lerpf(fails, 6.95 if at + needs >= 100 else _first(at + needs), makes)


static func _first(at: int) -> float:
	return -0.6 + 0.063 * at


# ---------------------------------------------------------------- words

## What a flag did to the game, in a few words, for the box score.
static func did(flag: Dictionary, now: Dictionary, end: Dictionary) -> String:
	var gain: int = end.get("gain", 0)
	if flag.get("to", {}).get("safety", false):
		return "Gives up a safety"
	if flag["when"] == "during":
		if end["lost"]:
			return "Gives the ball back"
		if gain >= 100 - int(now["spot"]):
			return "Takes back a touchdown"
		if flag["against"] == "offense" and gain >= 15:
			return "Takes back %d yards" % gain
		if end["how"] == "sack" and flag["against"] == "defense":
			return "Takes back a sack"
	var first: bool = flag.get("to", {}).get("first", false) or flag["when"] == "after" and flag["auto"]
	return "%d yard%s%s" % [flag["moved"], "" if flag["moved"] == 1 else "s", " and a first down" if first else ""]



## What the referee says: who, what and what comes of it.
static func says(flag: Dictionary, now: Dictionary) -> Array[String]:
	var who: String = "%s, %s" % [flag["name"], flag["against"]] if not flag["name"].begins_with("Offensive") and not flag["name"].begins_with("Defensive") else str(flag["name"])
	if flag.get("man"):
		who += ", number %d" % flag["man"].number
	var what := ""
	match flag["ruling"]:
		"declined": return [who, "Penalty is declined"]
		"offset": return ["Fouls by both teams, they offset", "Repeat %s down" % DOWNS[now["down"]]]
	what = "%d yard%s" % [flag["moved"], "" if flag["moved"] == 1 else "s"]
	if flag["moved"] < flag["yards"]:
		what = "Half the distance to the goal"
	var to: Dictionary = flag.get("to", {})
	if to.get("safety", false):
		what = "In the end zone: safety"
	elif to.get("first", false) or flag["when"] == "after" and flag["auto"]:
		what += ", first down"
	elif flag["loss"]:
		what += ", loss of down"
	elif flag["when"] in ["before", "during"]:
		what += ", still %s down" % DOWNS[now["down"]] if flag["when"] == "before" else ", repeat %s down" % DOWNS[now["down"]]
	if flag.get("sent off", false):
		what += ", he is out of the game"
	return [who, what]


const DOWNS: Array[String] = ["", "first", "second", "third", "fourth"]
