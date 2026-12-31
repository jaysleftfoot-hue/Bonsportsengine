class_name GridSim
extends RefCounted
## One football game, play by play. Each side is judged as units (passing, running, protection, rush, coverage, stopping the
## run) against the league's ordinary team. IQ is the biggest part of every unit.

const PLAN := [1, 1, 1, 1, 1, 1]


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
	var quarterback: float = mean.call([["QB", 1]], {"Short accuracy": 1.2, "Deep accuracy": 0.8, "Throw power": 0.5, "Reading defenses": 1.5, "Offensive IQ": 1.5, "Pocket sense": 0.8, "On the run": 0.4, "Composure": 0.4})
	var hands: float = mean.call([["WR", 3], ["TE", 1]], {"Catching": 1, "Route running": 1, "Speed": 0.8, "Finding space": 1.2, "Offensive IQ": 1.2, "Release": 0.5, "In traffic": 0.6})
	var block: float = mean.call(line, {"Pass block": 1.5, "Footwork": 0.8, "Hand use": 0.6, "Assignments": 1.2, "Offensive IQ": 1.2})
	var open: float = mean.call(line, {"Run block": 1.5, "Strength": 1, "Assignments": 1, "Offensive IQ": 1.2})
	var back: float = mean.call([["HB", 1]], {"Vision": 1.5, "Break tackle": 1, "Elusiveness": 1, "Speed": 0.8, "Acceleration": 0.6, "Offensive IQ": 1.3})
	var rush: float = mean.call(front, {"First step": 1.3, "Finesse moves": 1, "Power moves": 1, "Defensive IQ": 2.0})
	var cover: float = mean.call(backs, {"Man coverage": 1, "Zone coverage": 1, "Speed": 0.6, "Ball skills": 1, "Press": 0.4, "Defensive IQ": 2.6})
	var middle: float = mean.call(backers, {"Zone coverage": 1, "Play recognition": 1.3, "Defensive IQ": 2.4, "Tackling": 0.6, "Shed blocks": 0.5})
	var wall: float = mean.call(front, {"Run defense": 1.5, "Strength": 1, "Play recognition": 1, "Shed blocks": 0.8, "Defensive IQ": 2.0})
	return {"pass": quarterback * 0.58 + hands * 0.42, "run": back * 0.45 + open * 0.55, "block": block, "rush": rush, "cover": cover * 0.72 + middle * 0.28, "stop": wall * 0.6 + middle * 0.4,
		"blitz": mean.call(backers, {"Blitzing": 1, "Speed": 0.4}), "hit": mean.call(backers + backs, {"Hit power": 1, "Tackling": 0.3}),
		"quarterback": quarterback, "sense": mean.call([["QB", 1]], {"Pocket sense": 1, "Reading defenses": 1}), "man": mean.call([["CB", 3]], {"Man coverage": 1, "Press": 0.5}), "zone": mean.call(backs, {"Zone coverage": 1, "Defensive IQ": 1}), "deep": mean.call([["QB", 1]], {"Deep accuracy": 1, "Throw power": 1}), "short": mean.call([["QB", 1]], {"Short accuracy": 1, "Reading defenses": 1})}


static func play(w: World, game: Dictionary, close := false) -> void:
	var rng := w.rng
	var clubs: Array[Club] = [game["away"], game["home"]]
	var u: Array[Dictionary] = [w.unit_z(clubs[0]), w.unit_z(clubs[1])]
	var plans: Array = []
	var men: Array[Dictionary] = []
	for side in 2:
		plans.append(w.plan if clubs[side] == w.user else PLAN)
		var mine := {}
		for place: String in Sport.PLACES[Sport.FOOTBALL]:
			mine[place] = clubs[side].fit(place)
			var starts: int = w._starters(place)
			for i in mini(starts, mine[place].size()):
				(mine[place][i] as Man).add("g", 1)
		men.append(mine)
	var reach := 0.85 if not w.college else 1.25
	var score: Array[int] = [0, 0]
	var quarters: Array = [[0, 0, 0, 0, 0], [0, 0, 0, 0, 0]]
	var total: Array[Dictionary] = [{"pass": 0, "run": 0, "first": 0, "lost": 0, "sacks": 0, "plays": 0}, {"pass": 0, "run": 0, "first": 0, "lost": 0, "sacks": 0, "plays": 0}]
	var big: Array = []
	var clock := 3600.0
	var side := rng.randi_range(0, 1)
	var opened := side
	var half := false
	var spot := 25 + rng.randi_range(-3, 9)
	var down := 1
	var need := 10
	var extra := 0
	var had: Array[int] = [0, 0]
	while true:
		var quarter := 4 if extra > 0 else clampi(int((3600.0 - clock) / 900.0), 0, 3)
		var foe := 1 - side
		var plan: Array = plans[side]
		var guard: Array = plans[foe]
		var edge := (1.0 if side == 1 else -1.0) * (0.15 if not w.college else 0.15)
		var a := u[side]
		var d := u[foe]
		var change := -1
		var used: float = (32.5 if not w.college else 29.5) + [5.0, 0.0, -6.0][plan[2]]
		var behind := score[foe] - score[side]
		var points := 0
		var words := ""
		if down == 4:
			var far := 100 - spot + 17
			var go := need <= 2 and spot > 45 and rng.randf() < 0.35 or behind > 0 and clock < 240 and (behind > 3 or far > 56)
			if not go:
				var foot: Man = men[side]["K"][0] if not men[side]["K"].is_empty() else men[side]["P"][0]
				if far <= 55 or far <= 60 and behind <= 3 and behind >= 0 and clock < 60:
					var good := clampf(0.99 - pow(maxf(far - 20, 0) / 38.0, 1.7) * 0.36 + (foot.overall - 74) * 0.004, 0.05, 0.99)
					foot.add("fga", 1)
					if rng.randf() < good:
						points = 3
						foot.add("fgm", 1)
						foot.raw["long"] = maxi(int(foot.raw.get("long", 0)), far)
						words = "%s kicks it from %d yards" % [foot.full(), far]
						change = 25 + rng.randi_range(-3, 9)
					else:
						change = clampi(100 - spot + 7, 20, 99)
				else:
					change = clampi(100 - (spot + roundi(rng.randfn(41, 7))), 5, 95)
					if spot + 41 > 96:
						change = clampi(change, 8, 20)
				used = 8.0
		if change < 0:
			total[side]["plays"] += 1
			var share: float = [0.55, 0.435, 0.325][plan[0]]
			if down == 3 and need > 5 or behind > 8 and clock < 900:
				share *= 0.42
			elif behind < -8 and clock < 900:
				share = minf(share * 1.55, 0.8)
			var gain := 0
			var lost := false
			if rng.randf() < share:
				var carrier := _pick(rng, men[side]["HB"], [0.66, 0.24, 0.10])
				if rng.randf() < 0.09 and not men[side]["QB"].is_empty():
					carrier = men[side]["QB"][0]
				var watch: float = [-0.55, 0.0, 0.50][guard[3]]
				var mean: float = (3.95 if not w.college else 4.25) + 0.32 * reach * (a["run"] - d["stop"]) + edge + watch
				gain = roundi(mean - 1.6 + rng.randfn(0, 2.4) + (-log(maxf(rng.randf(), 0.0001)) * 1.6))
				if rng.randf() < 0.022:
					gain += rng.randi_range(8, 45)
				gain = clampi(gain, -5, 100 - spot)
				carrier.add("car", 1)
				carrier.add("ryds", gain)
				total[side]["run"] += gain
				lost = rng.randf() < 0.0085 * exp(0.16 * float(d["hit"])) * (1.3 - (float(carrier.ratings.get("Carrying", 60)) - 60) * 0.012)
				if gain >= 100 - spot:
					carrier.add("rtd", 1)
					words = "%s runs it in from %d yard%s" % [carrier.full(), gain, "" if gain == 1 else "s"]
				_tackle(w, rng, men[foe], gain, "run")
			else:
				var thrower: Man = men[side]["QB"][0]
				var blitz: int = guard[5]
				# A blitz hurts a passer who can't feel it and feeds one who can.
				var heat: float = [-0.013, 0.0, 0.020][blitz] - (0.010 * a["sense"] - 0.008 * d["blitz"] if blitz == 2 else 0.0)
				var sacked: float = clampf(0.066 + heat + 0.016 * (d["rush"] - a["block"]) * reach - 0.006 * a["sense"], 0.012, 0.18)
				if rng.randf() < sacked:
					gain = -rng.randi_range(4, 10)
					gain = maxi(gain, 1 - spot)
					thrower.add("sk", 1)
					total[side]["sacks"] += 1
					_tackle(w, rng, men[foe], gain, "sack")
					lost = rng.randf() < 0.05
				else:
					thrower.add("att", 1)
					var depth: float = [-1.0, 0.0, 1.0][plan[1]]
					var skill: float = a["deep"] if depth > 0 else (a["short"] if depth < 0 else 0.0)
					var match_up: float = ([d["man"], 0.0, d["zone"]][guard[4]] as float) * 0.012
					var watch: float = [0.030, 0.0, -0.022][guard[3]]
					var worth: float = (a["pass"] - d["cover"]) * reach + edge
					var caught: float = clampf(0.645 + 0.030 * worth - 0.05 * depth + 0.008 * skill * absf(depth) + watch - match_up + (0.022 if blitz == 2 else 0.0), 0.35, 0.86)
					var stolen: float = clampf(0.0235 * exp(-0.22 * worth + 0.18 * depth) * (1.45 if behind > 8 and clock < 600 else 1.0), 0.004, 0.10)
					var roll := rng.randf()
					if roll < stolen:
						thrower.add("int", 1)
						lost = true
						_steal(rng, men[foe])
						gain = rng.randi_range(5, 22)
						words = ""
					elif roll < stolen + caught:
						var pool: Array = []
						var shares: Array = []
						for one: Array in [["WR", [0.27, 0.22, 0.15, 0.03]], ["TE", [0.16, 0.03]], ["HB", [0.10, 0.04]]]:
							for i in mini(one[1].size(), men[side][one[0]].size()):
								var man: Man = men[side][one[0]][i]
								pool.append(man)
								shares.append(float(one[1][i]) * exp((float(man.ratings.get("Offensive IQ", 70)) + float(man.ratings.get("Catching", 70)) - 150.0) * 0.012))
						var target := _pick(rng, pool, shares)
						var long := (11.9 if not w.college else 12.1) + 2.2 * depth + 0.42 * worth
						if target.place == "HB":
							long *= 0.68
						gain = clampi(roundi(-log(maxf(rng.randf(), 0.00001)) * long * 0.62 + long * 0.38 + rng.randfn(0, 2.0)), -3, 100 - spot)
						thrower.add("cmp", 1)
						thrower.add("yds", gain)
						target.add("rec", 1)
						target.add("cyds", gain)
						total[side]["pass"] += gain
						if gain >= 100 - spot:
							thrower.add("td", 1)
							target.add("ctd", 1)
							words = "%s to %s, %d yard%s" % [thrower.full(), target.full(), gain, "" if gain == 1 else "s"]
						_tackle(w, rng, men[foe], gain, "pass")
					else:
						used = 7.0
						if rng.randf() < 0.07:
							_pick(rng, men[side]["WR"], [0.4, 0.3, 0.2, 0.1]).add("drop", 1)
						_defend(rng, men[foe])
			spot += gain
			if lost:
				total[side]["lost"] += 1
				change = clampi(100 - spot, 1, 97)
				words = ""
			elif spot >= 100:
				points = 6
				var kicker: Man = men[side]["K"][0] if not men[side]["K"].is_empty() else null
				if behind - 6 == 2 and clock < 700:
					points += 2 if rng.randf() < 0.47 else 0
				elif kicker != null and rng.randf() < 0.945:
					points += 1
					kicker.add("xpm", 1)
				change = 25 + rng.randi_range(-3, 9)
			elif spot <= 0:
				score[foe] += 2
				quarters[foe][quarter] += 2
				change = 35
			else:
				need -= gain
				if need <= 0:
					total[side]["first"] += 1
					down = 1
					need = mini(10, 100 - spot)
				else:
					down += 1
					if down > 4:
						change = 100 - spot
		if points > 0:
			score[side] += points
			quarters[side][quarter] += points
			if close:
				big.append([quarter, side, words, score[0], score[1]])
		clock -= used if clock > 300 or behind <= 0 else used * 0.62
		if change >= 0:
			had[side] += 1
			side = foe
			spot = change
			down = 1
			need = mini(10, 100 - spot)
			if extra > 0 and score[0] != score[1] and (had[0] == had[1] or had[0] + had[1] >= 3):
				break
		if extra == 0 and not half and clock <= 1800:
			half = true
			side = 1 - opened
			spot = 25 + rng.randi_range(-3, 9)
			down = 1
			need = 10
		if extra == 0 and clock <= 0:
			if score[0] != score[1]:
				break
			extra = 1
			had = [0, 0]
			side = rng.randi_range(0, 1)
			spot = 30
			down = 1
			need = 10
	game["away_score"] = score[0]
	game["home_score"] = score[1]
	if close:
		game["box"] = {"line": quarters, "extra": extra > 0, "total": total, "big": big}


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


static func _tackle(w: World, rng: RandomNumberGenerator, foes: Dictionary, gain: int, how: String) -> void:
	var shares: Dictionary = {"run": {"LE": 0.09, "DT": 0.15, "RE": 0.09, "LOLB": 0.14, "MLB": 0.23, "ROLB": 0.14, "CB": 0.06, "FS": 0.04, "SS": 0.09}, "pass": {"LE": 0.01, "DT": 0.01, "RE": 0.01, "LOLB": 0.10, "MLB": 0.18, "ROLB": 0.10, "CB": 0.34, "FS": 0.13, "SS": 0.14}, "sack": {"LE": 0.27, "DT": 0.24, "RE": 0.27, "LOLB": 0.09, "MLB": 0.04, "ROLB": 0.09}}[how]
	var roll := rng.randf()
	for place: String in shares:
		roll -= float(shares[place])
		if roll <= 0.0 and not foes[place].is_empty():
			var man := _pick(rng, foes[place], {"CB": [0.42, 0.36, 0.22], "DT": [0.44, 0.38, 0.18]}.get(place, [0.86, 0.14]))
			man.add("tkl", 1)
			if how == "sack":
				man.add("sack", 1)
			if gain < 0:
				man.add("tfl", 1)
			return


static func _steal(rng: RandomNumberGenerator, foes: Dictionary) -> void:
	var place: String = ["CB", "CB", "CB", "FS", "FS", "SS", "MLB", "LOLB", "ROLB"][rng.randi_range(0, 8)]
	if not foes[place].is_empty():
		_pick(rng, foes[place], [0.45, 0.35, 0.2]).add("dint", 1)


static func _defend(rng: RandomNumberGenerator, foes: Dictionary) -> void:
	if rng.randf() < 0.36:
		var place: String = ["CB", "CB", "CB", "CB", "FS", "SS", "SS", "MLB"][rng.randi_range(0, 7)]
		if not foes[place].is_empty():
			_pick(rng, foes[place], [0.42, 0.36, 0.22]).add("pd", 1)
