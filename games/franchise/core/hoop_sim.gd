class_name HoopSim
extends RefCounted
## Plays a basketball game possession by possession. Sixteen turns of three minutes, five men a side in each, by the coach's minutes.
## Everything a man does comes from how far his ratings are from an ordinary pro's. The two IQs are in nearly every one of them.

const TURNS := 16
## What playing at home is worth. The skills of coaches are parts of it.
const HOME := 0.014
## Turns in which the bench plays, the most usual ones first. Every position has its own, so a team never changes all five at once.
const BENCH := [[4, 5, 11, 12, 10, 3, 6, 13, 2, 9, 7, 14, 1, 8, 0, 15], [3, 4, 11, 10, 5, 12, 2, 13, 6, 9, 14, 7, 1, 8, 0, 15], [5, 6, 12, 11, 4, 13, 10, 3, 7, 2, 9, 14, 1, 8, 0, 15], [2, 3, 10, 11, 4, 9, 12, 5, 13, 6, 14, 7, 1, 8, 0, 15], [3, 4, 5, 12, 11, 10, 13, 2, 6, 9, 14, 7, 1, 8, 0, 15]]


class Body:
	var man: Man
	var call := 1.0
	## How often the ball ends with him, against the others on the floor.
	var asks := 1.0
	var paint := 0.33
	var middle := 0.27
	var deep := 0.40
	var rim := 0.0
	var mid := 0.0
	var three := 0.0
	var free := 0.78
	var feed := 0.0
	var hold := 0.0
	var steal := 0.0
	var block := 0.0
	var own := 0.0
	var other := 0.0
	var out := 0.0
	var inner := 0.0
	var head := 0.0
	var mind := 0.0
	var calm := 0.0
	var starts := false
	var sec := 0
	var pts := 0
	var fgm := 0
	var fga := 0
	var tpm := 0
	var tpa := 0
	var ftm := 0
	var fta := 0
	var orb := 0
	var drb := 0
	var ast := 0
	var stl := 0
	var blk := 0
	var tov := 0
	var pf := 0
	var pm := 0


class Five:
	var club: Club
	var plan: Array
	var bodies: Array[Body] = []
	## For each position the men, and who of them plays in each turn.
	var slots: Array = []
	var turns: Array = []
	var five: Array[Body] = []
	var score := 0
	var form := 0.0
	## What the coaches add: to every shot, against every shot, at the end of a close game, at the line.
	var shoot := 0.0
	var guard := 0.0
	var late := 0.0
	var free := 0.0
	# What the five on the floor are together.
	var calls := 0.0
	var feed := 0.0
	var head := 0.0
	var mind := 0.0
	var calm := 0.0
	var space := 0.0
	var inner := 0.0
	var steal := 0.0
	var own := 0.0
	var other := 0.0


static func play(w: World, game: Dictionary, close: bool) -> void:
	var rng := w.rng
	var sides: Array[Five] = [_side(w, game["away"], game, HOME * (-1.0 + Coaches.edge(game["away"], game["home"], false, game))), _side(w, game["home"], game, HOME * (1.0 + Coaches.edge(game["home"], game["away"], true, game)))]
	var many := roundi(rng.randfn(99.3 + (sides[0].plan[0] + sides[1].plan[0] - 2) * 2.6, 3.2))
	var line: Array = [[], []]
	var extra := 0
	var first := rng.randi_range(0, 1)
	var done := 0
	for turn in TURNS:
		var gap := absi(sides[0].score - sides[1].score)
		for side in sides:
			_send(side, turn, gap > 19 and turn >= 14 or gap > 27 and turn >= 12)
		var until := many * (turn + 1) / TURNS
		_run(rng, sides, until - done, first, turn == 15 and gap < 9)
		done = until
		for side in sides:
			for body in side.five:
				body.sec += 180
		if turn % 4 == 3:
			_quarter(sides, line)
	while sides[0].score == sides[1].score:
		extra += 1
		for side in sides:
			_send(side, 15, false)
		_run(rng, sides, 10, rng.randi_range(0, 1), true)
		for side in sides:
			for body in side.five:
				body.sec += 300
		_quarter(sides, line)
	game["away_score"] = sides[0].score
	game["home_score"] = sides[1].score
	for side in sides:
		_write(rng, side, game["day"])
	if close:
		game["box"] = {"line": line, "extra": extra}


static func _quarter(sides: Array[Five], line: Array) -> void:
	for k in 2:
		var before: int = line[k].reduce(func(sum: int, one: int) -> int: return sum + one, 0)
		line[k].append(sides[k].score - before)


# Before the game

static func _side(w: World, club: Club, game: Dictionary, edge: float) -> Five:
	var side := Five.new()
	side.club = club
	side.plan = Hoops.plan_of(w, club)
	side.form = w.rng.randfn(edge, 0.035)
	side.shoot = HOME * 2.0 * Coaches.gives(club, "shoot")
	side.guard = HOME * 2.0 * Coaches.gives(club, "guard")
	side.late = HOME * Coaches.gives(club, "late")
	side.free = Coaches.gives(club, "free")
	var known := {}
	var rows := Hoops.rotation(club)
	for k in 5:
		var men: Array[Body] = []
		var counts: Array[int] = []
		for row: Array in rows[k]:
			var man: Man = row[0]
			if not known.has(man):
				known[man] = _body(w, man, game["day"])
				side.bodies.append(known[man])
			men.append(known[man])
			counts.append(roundi(row[1] / 3.0))
		men[0].starts = true
		# Hands the turns out: the starter sits in the usual ones.
		var plays := PackedInt32Array()
		plays.resize(TURNS)
		var sits := clampi(TURNS - counts[0], 0, TURNS)
		var third := counts[2] if counts.size() > 2 else 0
		for i in mini(sits, TURNS) if men.size() > 1 else 0:
			plays[BENCH[k][i]] = 2 if men.size() > 2 and i >= sits - third else 1
		side.slots.append(men)
		side.turns.append(plays)
	return side


static func _body(w: World, man: Man, day: int) -> Body:
	var body := Body.new()
	body.man = man
	# Tired legs from yesterday, a good or bad mood, and how he feels tonight.
	var legs := w.z(man, "Stamina")
	var less := (0.24 - legs * 0.05 if day - man.last_day == 1 else 0.0) - (man.mood - 65) * 0.0025
	var hand := w.rng.randfn(0, 0.22)
	var head := w.z(man, "Offensive IQ")
	var mind := w.z(man, "Defensive IQ")
	var post := w.z(man, "Post moves") * 0.62 + w.z(man, "Strength") * 0.38
	var drive := w.z(man, "Layup") * 0.56 + w.z(man, "Dunk") * 0.26 + w.z(man, "Speed") * 0.18
	var handle := w.z(man, "Ball handling")
	body.head = head
	body.mind = mind
	body.calm = (float(man.ratings.get("Discipline", 72)) - 72.0) / 14.0
	body.rim = maxf(post, drive) * 0.7 + minf(post, drive) * 0.3 + hand - less
	body.mid = w.z(man, "Mid-range") * 0.8 + handle * 0.1 + post * 0.1 + hand - less
	body.three = w.z(man, "Three-point") + hand - less
	body.free = clampf(0.785 + w.z(man, "Free throw") * 0.075, 0.42, 0.95)
	body.feed = w.z(man, "Passing") * 0.7 + head * 0.3
	body.hold = handle * 0.55 + head * 0.45 - less
	body.steal = w.z(man, "Steal") * 0.75 + mind * 0.25
	body.block = w.z(man, "Block") * 0.8 + w.z(man, "Vertical") * 0.2
	body.own = w.z(man, "Offensive rebound") * 0.75 + w.z(man, "Strength") * 0.15 + w.z(man, "Vertical") * 0.1
	body.other = w.z(man, "Defensive rebound") * 0.75 + mind * 0.15 + w.z(man, "Strength") * 0.1
	body.out = w.z(man, "Perimeter defense") * 0.7 + w.z(man, "Speed") * 0.1 + mind * 0.2 - less
	body.inner = w.z(man, "Interior defense") * 0.6 + body.block * 0.2 + mind * 0.2 - less
	var best := maxf(body.rim, maxf(body.three, body.mid)) - hand
	var mean := (body.rim * 0.4 + body.mid * 0.2 + body.three * 0.4) - hand
	body.call = clampf((head * 0.32 + handle * 0.20 + best * 0.32 + mean * 0.26) * 0.55, -1.2, 1.15)
	# Smart men leave the long twos alone.
	body.paint = 0.33 * exp(clampf(body.rim * 0.32, -0.8, 0.8))
	body.middle = 0.26 * exp(clampf(body.mid * 0.34 - head * 0.16, -0.9, 0.9))
	body.deep = 0.37 * exp(clampf(body.three * 0.62, -2.4, 0.9))
	return body


## The five for the next three minutes.
static func _send(side: Five, turn: int, over: bool) -> void:
	side.five.clear()
	for k in 5:
		var men: Array = side.slots[k]
		var body: Body = men[-1] if over and men.size() > 2 else men[side.turns[k][turn]]
		if body.pf >= 6 or body in side.five:
			for one: Body in men + side.bodies:
				if not one in side.five and one.pf < 6:
					body = one
					break
		side.five.append(body)
	side.calls = 0.0
	side.feed = 0.0
	side.head = 0.0
	side.mind = 0.0
	side.calm = 0.0
	side.space = 0.0
	side.inner = 0.0
	side.steal = 0.0
	side.own = 0.0
	side.other = 0.0
	var tall := -9.0
	var sharp: float = [1.25, 1.0, 0.72][side.plan[2]]
	for body in side.five:
		body.asks = exp(body.call * sharp)
		side.calls += body.asks
		side.feed += body.feed * 0.2
		side.head += body.head * 0.2
		side.mind += body.mind * 0.2
		side.calm += body.calm * 0.2
		side.space += body.three * 0.2
		side.inner += body.inner * 0.1
		tall = maxf(tall, body.inner)
		side.steal += body.steal * 0.2
		side.own += body.own * 0.2
		side.other += body.other * 0.2
	side.inner += tall * 0.5
	# There is only one ball: even the biggest star ends about a third of the attacks.
	var most: float = [0.36, 0.31, 0.27][side.plan[2]]
	for body in side.five:
		var fair := (side.calls - body.asks) * most / (1.0 - most)
		if body.asks > fair:
			side.calls += fair - body.asks
			body.asks = fair


# The possessions

static func _run(rng: RandomNumberGenerator, sides: Array[Five], many: int, first: int, late: bool) -> void:
	var before := sides[0].score - sides[1].score
	for i in many:
		for k in 2:
			_possession(rng, sides[(first + k) % 2], sides[(first + k + 1) % 2], late)
	var more := sides[0].score - sides[1].score - before
	for body in sides[0].five:
		body.pm += more
	for body in sides[1].five:
		body.pm -= more


static func _possession(rng: RandomNumberGenerator, us: Five, them: Five, late: bool) -> void:
	var press: int = them.plan[4] - 1
	var move: int = us.plan[2] - 1
	# Close to the end the clever ones count for more, and nobody plays as hard with a big lead.
	var brain := (us.head - them.mind) * (0.07 if late else 0.045) + us.form - them.form - clampf((us.score - them.score) * 0.0065, -0.14, 0.14)
	brain += us.shoot - them.guard + (us.late - them.late if late else 0.0)
	for shot in 4:
		var who := _caller(rng, us)
		# The ball is lost.
		if rng.randf() < clampf(0.138 + them.steal * 0.007 + them.mind * 0.005 - who.hold * 0.007 - who.calm * 0.008 - us.head * 0.006 + press * 0.011 + move * 0.003, 0.05, 0.26) * (1.0 if shot == 0 else 0.5):
			who.tov += 1
			if rng.randf() < 0.58 + press * 0.03:
				_by(rng, them.five, 0).stl += 1
			return
		# A foul that sends somebody to the line before a shot.
		if rng.randf() < 0.027 + press * 0.007:
			_foul(rng, them)
			if _line(rng, us, who, 2):
				return
			if not _board(rng, us, them):
				return
			continue
		var against: Body = them.five[us.five.find(who)]
		var paint := who.paint * (1.32 if us.plan[1] == 0 else 1.0)
		var middle := who.middle * (0.8 if us.plan[1] != 1 else 1.0)
		var deep := who.deep * (1.32 if us.plan[1] == 2 else 1.0)
		var spot := rng.randf() * (paint + middle + deep)
		var kind := 0 if spot < paint else (1 if spot < paint + middle else 2)
		# Hard shots for a man who takes too many of them.
		var share: float = who.asks / us.calls
		var odds: float = [0.60, -0.36, -0.60][kind] + brain + who.head * 0.035 + us.feed * [0.022, 0.015, 0.026][kind] * (1.0 + move * 0.7) - (share - 0.2) * 0.75 + press * 0.022
		match kind:
			0: odds += who.rim * 0.10 + us.space * 0.025 - them.inner * 0.06 + (them.plan[3] - 1) * 0.075 - (0.05 if us.plan[1] == 0 else 0.0)
			1: odds += who.mid * 0.09 - against.out * 0.03 - against.inner * 0.02
			_: odds += who.three * 0.08 - against.out * 0.042 - against.mind * 0.015 - (them.plan[3] - 1) * 0.065 - (0.045 if us.plan[1] == 2 else 0.0)
		if them.plan[5] == 2:
			odds += 0.022
		elif them.plan[5] == 0:
			odds -= 0.018
		odds += (us.plan[0] - 1) * 0.012 * clampf(us.space + us.feed, -1, 1)
		var good := rng.randf() < 1.0 / (1.0 + exp(-odds))
		var fouled: bool = rng.randf() < ([0.185, 0.050, 0.016][kind] as float) * (1.0 + press * 0.12 - them.mind * 0.05 - against.calm * 0.14 + who.rim * 0.05)
		if fouled:
			_foul(rng, them, against)
			if not good or rng.randf() < 0.45:
				if _line(rng, us, who, 3 if kind == 2 else 2) or not _board(rng, us, them):
					return
				continue
		who.fga += 1
		if kind == 2:
			who.tpa += 1
		if good:
			var worth := 3 if kind == 2 else 2
			who.fgm += 1
			who.pts += worth
			us.score += worth
			if kind == 2:
				who.tpm += 1
			if rng.randf() < clampf([0.58, 0.44, 0.83][kind] + us.feed * 0.05 + move * 0.05 - (share - 0.2) * 0.4, 0.15, 0.96):
				var helper := _by(rng, us.five, 1, who)
				helper.ast += 1
			if fouled and not _line(rng, us, who, 1) and _board(rng, us, them):
				continue
			return
		if kind < 2 and rng.randf() < clampf((0.29 if kind == 0 else 0.11) * (1.0 + them.inner * 0.2), 0.03, 0.6):
			_by(rng, them.five, 2).blk += 1
		if not _board(rng, us, them):
			return


static func _caller(rng: RandomNumberGenerator, side: Five) -> Body:
	var spot := rng.randf() * side.calls
	for body in side.five:
		spot -= body.asks
		if spot <= 0.0:
			return body
	return side.five[4]


## Somebody of five by a skill: 0 steals, 1 passes, 2 blocks, 3 offensive and 4 defensive rebounds.
static func _by(rng: RandomNumberGenerator, five: Array[Body], what: int, but: Body = null) -> Body:
	var sum := 0.0
	var parts := PackedFloat32Array()
	for body in five:
		var value := 0.0
		if body != but:
			match what:
				0: value = exp(body.steal * 0.55)
				1: value = exp(body.feed * 0.85)
				2: value = exp(body.block * 1.2)
				3: value = exp(body.own * 0.75)
				_: value = exp(body.other * 0.62)
		sum += value
		parts.append(value)
	var spot := rng.randf() * sum
	for i in 5:
		spot -= parts[i]
		if spot <= 0.0 and five[i] != but:
			return five[i]
	return five[0] if five[0] != but else five[1]


## Who gets the ball off the rim. True when the shooting side has it again.
static func _board(rng: RandomNumberGenerator, us: Five, them: Five) -> bool:
	if rng.randf() < clampf(0.258 + (us.own - them.other) * 0.032 + (us.plan[5] - 1) * 0.032, 0.10, 0.45):
		if rng.randf() < 0.88:
			_by(rng, us.five, 3).orb += 1
		return true
	if rng.randf() < 0.90:
		_by(rng, them.five, 4).drb += 1
	return false


## Free throws. True when the last one goes in.
static func _line(rng: RandomNumberGenerator, us: Five, who: Body, many: int) -> bool:
	var good := false
	for i in many:
		good = rng.randf() < who.free + us.free
		who.fta += 1
		if good:
			who.ftm += 1
			who.pts += 1
			us.score += 1
	return good


## `close` is who guards the shooter. He often does it himself.
static func _foul(rng: RandomNumberGenerator, side: Five, close: Body = null) -> void:
	(close if close and rng.randf() < 0.4 else _hasty(rng, side)).pf += 1
	# The fouls nobody shoots for.
	if rng.randf() < 0.85 * (1.0 - side.calm * 0.14):
		_hasty(rng, side).pf += 1


## Who of the five fouls: most often the one with the least discipline.
static func _hasty(rng: RandomNumberGenerator, side: Five) -> Body:
	var sum := 0.0
	for body in side.five:
		sum += exp(-0.42 * body.calm)
	var spot := rng.randf() * sum
	for body in side.five:
		spot -= exp(-0.42 * body.calm)
		if spot <= 0.0:
			return body
	return side.five[4]


# After the game

static func _write(rng: RandomNumberGenerator, side: Five, day: int) -> void:
	var playing := side.bodies.filter(func(body: Body) -> bool: return body.sec > 0)
	# Nobody comes out at exactly three minutes.
	for i in playing.size():
		var one: Body = playing[i]
		var two: Body = playing[(i + 1) % playing.size()]
		var more := mini(rng.randi_range(-80, 80), two.sec - 40)
		if one.sec + more > 40:
			one.sec += more
			two.sec -= more
	for body: Body in playing:
		var man := body.man
		man.last_day = day
		man.add("g", 1)
		if body.starts:
			man.add("gs", 1)
		for row: Array in [["sec", body.sec], ["pts", body.pts], ["fgm", body.fgm], ["fga", body.fga], ["tpm", body.tpm], ["tpa", body.tpa], ["ftm", body.ftm], ["fta", body.fta], ["orb", body.orb], ["drb", body.drb], ["ast", body.ast], ["stl", body.stl], ["blk", body.blk], ["tov", body.tov], ["pf", body.pf], ["pm", body.pm]]:
			if row[1] != 0:
				man.add(row[0], row[1])
