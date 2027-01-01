class_name GridSim
extends RefCounted
## One football game, play by play. Each side is judged as units (passing, running, protection, rush, coverage, stopping the
## run) against the league's ordinary team. Awareness and
## play recognition are the biggest part of every unit.

## Every kind of run: yards, how wild it is, how often it is fumbled.
const RUNS := {"inside": [0.0, 0.92, 1.0], "outside": [-0.05, 1.2, 1.0], "option": [0.05, 1.12, 1.5], "quarterback": [0.0, 1.0, 1.15]}
## Every kind of pass: how deep, how often sacked, more or less often caught.
const PASSES := {"quick": [-0.85, 0.6, 0.0], "middle": [0.0, 1.0, 0.0], "deep": [1.05, 1.3, 0.0], "screen": [-1.6, 0.55, 0.02], "action": [0.45, 1.2, 0.0]}


## How good a club's units are, on the rating scale.
static func units(club: Club) -> Dictionary:
	var mean := func(places: Array, names: Dictionary) -> float:
		var sum := 0.0
		var parts := 0.0
		for spot: Array in places:
			var men := club.fit(spot[0])
			for i in mini(spot[1], men.size()):
				for name: String in names:
					sum += float(men[i].ratings.get(name, men[i].overall)) * float(names[name])
					parts += float(names[name])
		return sum / maxf(parts, 1.0)
	var line: Array = [["LT", 1], ["LG", 1], ["C", 1], ["RG", 1], ["RT", 1]]
	var front: Array = [["LE", 1], ["DT", 2], ["RE", 1]]
	var backers: Array = [["LOLB", 1], ["MLB", 1], ["ROLB", 1]]
	var backs: Array = [["CB", 3], ["FS", 1], ["SS", 1]]
	var quarterback: float = mean.call([["QB", 1]], {"Awareness": 3.0, "Short throw accuracy": 1, "Medium throw accuracy": 1, "Deep throw accuracy": 0.7, "Throw power": 0.5, "Throw under pressure": 0.8, "Throw on the run": 0.4, "Play action": 0.3, "Break sack": 0.2})
	var hands: float = mean.call([["WR", 3], ["TE", 1]], {"Awareness": 2.4, "Catching": 1.2, "Catch in traffic": 0.6, "Short route running": 0.5, "Medium route running": 0.5, "Deep route running": 0.5, "Release": 0.5, "Speed": 0.8, "Acceleration": 0.4, "Spectacular catch": 0.2})
	var block: float = mean.call(line, {"Awareness": 2.4, "Pass block": 1.5, "Pass block power": 0.8, "Pass block finesse": 0.8, "Strength": 0.4})
	var open: float = mean.call(line, {"Awareness": 2.2, "Run block": 1.5, "Run block power": 0.7, "Run block finesse": 0.7, "Strength": 0.8, "Impact block": 0.3})
	var back: float = mean.call([["HB", 1]], {"Ball carrier vision": 2.0, "Awareness": 1.2, "Break tackle": 0.9, "Trucking": 0.5, "Stiff arm": 0.3, "Juke move": 0.6, "Spin move": 0.3, "Speed": 0.9, "Acceleration": 0.7, "Change of direction": 0.4, "Agility": 0.3})
	var rush: float = mean.call(front, {"Finesse moves": 1.2, "Power moves": 1.2, "Acceleration": 0.7, "Speed": 0.4, "Play recognition": 1, "Awareness": 1, "Block shedding": 0.3})
	var cover: float = mean.call(backs, {"Man coverage": 1, "Zone coverage": 1, "Speed": 0.7, "Acceleration": 0.3, "Press": 0.3, "Catching": 0.2, "Jumping": 0.2, "Play recognition": 1.4, "Awareness": 1.4})
	var middle: float = mean.call(backers, {"Play recognition": 2.2, "Awareness": 1.6, "Zone coverage": 0.8, "Man coverage": 0.3, "Tackle": 0.8, "Pursuit": 0.5, "Block shedding": 0.5})
	var wall: float = mean.call(front, {"Block shedding": 1.5, "Strength": 1, "Tackle": 0.6, "Pursuit": 0.4, "Play recognition": 1.7, "Awareness": 1.2})
	return {"pass": quarterback * 0.58 + hands * 0.42, "run": back * 0.45 + open * 0.55, "block": block, "rush": rush, "cover": cover * 0.72 + middle * 0.28, "stop": wall * 0.6 + middle * 0.4,
		"blitz": mean.call(backers, {"Power moves": 0.5, "Finesse moves": 0.5, "Speed": 0.5, "Acceleration": 0.4}), "hit": mean.call(backers + backs, {"Hit power": 1, "Tackle": 0.3}),
		"quarterback": quarterback, "sense": mean.call([["QB", 1]], {"Throw under pressure": 1, "Break sack": 0.5, "Awareness": 1}), "man": mean.call([["CB", 3]], {"Man coverage": 1, "Press": 0.5, "Speed": 0.4}), "zone": mean.call(backs, {"Zone coverage": 1, "Play recognition": 1}), "deep": mean.call([["QB", 1]], {"Deep throw accuracy": 1, "Throw power": 1}), "short": mean.call([["QB", 1]], {"Short throw accuracy": 1, "Awareness": 1}),
		"power": mean.call(line, {"Strength": 1, "Run block power": 1}), "burst": mean.call([["HB", 1]], {"Speed": 1, "Acceleration": 1, "Juke move": 0.6}), "legs": mean.call([["QB", 1]], {"Speed": 1.4, "Throw on the run": 0.6})}


## What playing at home is worth on every play, in yards.
const HOME := 0.15
## What keeps the averages those of the real league: yards a run, share of passes caught, length of a catch. It makes up for what the
## heads of both sides and the flags come to on an ordinary play.
const READ := [0.05, 0.005, 0.015]
## A team that mostly runs or mostly throws is easier to read, but it also rehearses that more than anything else. What a full lean is
## worth: yards a run, and the edge of a passing game that leans to the pass.
const REHEARSED := {false: [1.9, 0.9], true: [2.8, -3.0]}


static func play(w: World, game: Dictionary, close := false) -> void:
	var on := GridGame.new(w, game, close)
	while not on.over:
		on.step()


static func _pick(rng: RandomNumberGenerator, men: Array, shares: Array) -> Man:
	var many := mini(men.size(), shares.size())
	var sum := 0.0
	for i in many:
		sum += float(shares[i])
	var roll := rng.randf() * sum
	for i in many:
		roll -= float(shares[i])
		if roll <= 0.0:
			return men[i]
	return men[0]


## Who brings him down. how is run, pass or sack.
static func tackler(rng: RandomNumberGenerator, foes: Dictionary, how: String) -> Man:
	var shares: Dictionary = {"run": {"LE": 0.09, "DT": 0.15, "RE": 0.09, "LOLB": 0.14, "MLB": 0.23, "ROLB": 0.14, "CB": 0.06, "FS": 0.04, "SS": 0.09}, "pass": {"LE": 0.01, "DT": 0.01, "RE": 0.01, "LOLB": 0.10, "MLB": 0.18, "ROLB": 0.10, "CB": 0.34, "FS": 0.13, "SS": 0.14}, "sack": {"LE": 0.27, "DT": 0.24, "RE": 0.27, "LOLB": 0.09, "MLB": 0.04, "ROLB": 0.09}}[how]
	var roll := rng.randf()
	for place: String in shares:
		roll -= float(shares[place])
		if roll <= 0.0 and not foes[place].is_empty():
			return _pick(rng, foes[place], {"CB": [0.42, 0.36, 0.22], "DT": [0.44, 0.38, 0.18]}.get(place, [0.86, 0.14]))
	return null


## Who intercepts it.
static func thief(rng: RandomNumberGenerator, foes: Dictionary) -> Man:
	var place: String = ["CB", "CB", "CB", "FS", "FS", "SS", "MLB", "LOLB", "ROLB"][rng.randi_range(0, 8)]
	return _pick(rng, foes[place], [0.45, 0.35, 0.2]) if not foes[place].is_empty() else null


## Who knocks it away, if anybody does.
static func defender(rng: RandomNumberGenerator, foes: Dictionary) -> Man:
	if rng.randf() < 0.36:
		var place: String = ["CB", "CB", "CB", "CB", "FS", "SS", "SS", "MLB"][rng.randi_range(0, 7)]
		if not foes[place].is_empty():
			return _pick(rng, foes[place], [0.42, 0.36, 0.22])
	return null
