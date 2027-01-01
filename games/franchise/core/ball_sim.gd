class_name BallSim
extends RefCounted
## One baseball game, batter by batter. Rates come from real averages, moved by how far a man is from an ordinary starter.
## Every rating does its own job, as in MLB The Show: contact and power against the pitcher's hand, plate vision against
## strikeouts, plate discipline for walks, clutch with men on second or third, H/9, K/9, BB/9 and HR/9 for the same on the mound,
## a glove by how much its position has to do, a catcher's hands and throw against wild pitches and thieves.

const STRIKEOUT := 0.222
const WALK := 0.071
const HOMER := 0.0272
const ON_GRASS := 0.286
## What playing a position for one game is worth, in thousandths of a run: a shortstop is harder to find than a first baseman.
const POSITION := {"C": 77, "SS": 46, "2B": 15, "3B": 15, "CF": 15, "LF": -46, "RF": -46, "1B": -77, "DH": -108}
## How far ratings move the rates. Lower means closer races.
const REACH := 0.47
## What playing at home is worth, in the same measure as the ratings.
const HOME := 0.26


static func _less(rates: Array) -> Array:
	return rates.map(func(rate: float) -> float: return rate * REACH)


## What a hitter does to strikeouts, walks, homers and hits against a hand, and his clutch.
static func _bat(w: World, man: Man, hand: String, home: float) -> Array:
	var contact := w.z(man, "Contact vs " + hand)
	var vision := w.z(man, "Plate vision")
	return _less([-0.15 * contact - 0.19 * vision - 0.10 * home, 0.26 * w.z(man, "Plate discipline") + 0.05 * vision + 0.09 * home, 0.44 * w.z(man, "Power vs " + hand) + 0.05 * vision + 0.09 * home,
		0.075 * contact + 0.022 * vision + 0.015 * w.z(man, "Speed") + 0.05 * home, 0.055 * w.z(man, "Batting clutch")])


## The same for a pitcher against batters from one side.
static func _arm(w: World, man: Man, side: String, home: float) -> Array:
	var control := w.z(man, "Control")
	var bends := w.z(man, "Break")
	var hard := w.z(man, "Velocity")
	return _less([0.23 * w.z(man, "K/9 vs " + side) + 0.09 * hard + 0.07 * bends + 0.10 * home, -0.29 * w.z(man, "BB/9") - 0.14 * control - 0.10 * home, -0.22 * w.z(man, "HR/9") - 0.07 * control - 0.06 * bends - 0.12 * home,
		-0.085 * w.z(man, "H/9 vs " + side) - 0.02 * bends - 0.018 * hard - 0.018 * control - 0.045 * home, -0.07 * w.z(man, "Pitching clutch")])


static func _both(w: World, man: Man, home: float) -> Dictionary:
	return {"R": _arm(w, man, "R", home), "L": _arm(w, man, "L", home)}


## Playing at home, and the coaches.
func _edge(who: int) -> float:
	return HOME * ((1.0 if who == 1 else -1.0) + staff[who] - staff[1 - who])


func _throws(man: Man, who: int) -> Dictionary:
	var both := _both(w, man, _edge(who))
	for hand: String in both:
		_taught(both[hand], who, "arm")
	return both


## Adds what the hitting and the pitching coach teach: strikeouts, walks, home runs, hits.
func _taught(effect: Array, who: int, what: String) -> Array:
	var club := clubs[who]
	if club.gives.is_empty():
		return effect
	var side_ := 1.0 if what == "arm" else -1.0
	effect[0] += side_ * HOME * 0.10 * Coaches.gives(club, what + "_k")
	effect[1] -= side_ * HOME * 0.10 * Coaches.gives(club, what + "_bb")
	effect[2] -= side_ * HOME * 0.11 * Coaches.gives(club, what + "_hr")
	effect[3] -= side_ * HOME * 0.048 * Coaches.gives(club, what + "_hit")
	return effect


## The whole game at once.
static func play(w: World, game: Dictionary, close := false) -> void:
	var sim := BallSim.new(w, game, close)
	while not sim.over:
		sim.step()


var w: World
var rng: RandomNumberGenerator
var game: Dictionary
var close := false
## Somebody is watching: every step then tells what happened.
var told := false
var over := false
var clubs: Array[Club] = []
## Batting orders as [player, place], away first.
var orders: Array = []
var bats: Array = []
var gloves: Array[float] = [0.0, 0.0]
## What the coaches of each side add, in parts of what playing at home is worth.
var staff: Array[float] = [0.0, 0.0]
var arms: Array = [[], []]
var effects: Array = [[], []]
var left: Array[float] = [0.0, 0.0]
## The catchers: [balls in the dirt, thieves].
var behind: Array = [[0.0, 0.0], [0.0, 0.0]]
var free := WALK
var deep := HOMER
var grass := ON_GRASS
var score: Array[int] = [0, 0]
var hits: Array[int] = [0, 0]
var line: Array = [[], []]
var up: Array[int] = [0, 0]
var allowed: Array[int] = [0, 0]
var holder: Array = [null, null]
var lead := -1
var inning := 1
## Who bats: 0 the visitors, 1 the home club.
var side := 0
var outs := 0
var on: Array = [null, null, null]
var before := 0
# For the advanced stats: what the moment was worth, who batted, and each pitcher's game so far.
var odds: BallOdds
var _re := 0.0
var _we := 0.5
var _sum := 0
var _batted: Man = null
var _stands := "R"
var _pressed := false
var _faced := [0, 0]
var _starts: Array = []
var _stints: Array = [{}, {}]


func _init(world: World, new_game: Dictionary, new_close := false) -> void:
	w = world
	game = new_game
	close = new_close
	rng = w.rng
	clubs = [game["away"], game["home"]]
	for who in 2:
		staff[who] = Coaches.edge(clubs[who], clubs[1 - who], who == 1, game)
	for who in 2:
		var edge := _edge(who)
		var order := clubs[who].ready_lineup()
		orders.append(order)
		var mine: Array = []
		for row: Array in order:
			var man: Man = row[0]
			mine.append({"R": _taught(_bat(w, man, "R", edge), who, "bat"), "L": _taught(_bat(w, man, "L", edge), who, "bat")})
			if row[1] != "DH":
				gloves[who] += (0.9 * w.z(man, "Fielding") + 1.2 * w.z(man, "Reaction") + 0.35 * w.z(man, "Arm strength") + 0.45 * w.z(man, "Arm accuracy")) * 0.125 * (0.4 + 0.6 * float(Ballplayer.GLOVE[row[1]]))
			if row[1] == "C":
				behind[who] = [w.z(man, "Blocking"), 0.7 * w.z(man, "Pop time") + 0.35 * w.z(man, "Arm accuracy")]
			# A man out of his own position costs outs, hardly any where he has played before.
			var step := Ballplayer.away(man, row[1])
			if step >= 0:
				gloves[who] -= Ballplayer.LOST[step]
			man.add("g", 1)
		gloves[who] += 0.38 * Coaches.gives(clubs[who], "glove")
		bats.append(mine)
		var starter := clubs[who].next_starter(game["day"])
		arms[who].append(starter)
		starter.add("g", 1)
		starter.add("gs", 1)
		starter.last_day = game["day"]
		effects[who] = _throws(starter, who)
		left[who] = rng.randfn(21.6 + clampf(w.z(starter, "Stamina") * 0.7, -1.8, 1.4), 2.4)
	# College games have more walks and more balls that find grass.
	free = WALK * (1.22 if w.college else 1.0)
	deep = HOMER * (1.12 if w.college else 1.0)
	grass = ON_GRASS + (0.032 if w.college else 0.0)
	odds = BallOdds.of(w.college)
	for who in 2:
		var man: Man = arms[who][0]
		_starts.append(["outs", "er", "ur", "h", "bb", "k"].map(func(key: String) -> int: return int(man.raw.get(key, 0))))


## One batter. Decided here and now, by who bats, who throws, who fields and luck. Tells what happened when somebody watches:
## kind is k, bb, 1b, 2b, 3b, hr, out, dp, fly (a run scores on it), move (a man goes to third on it), err, bunt, bad_bunt, drag, bad_drag.
func step() -> Dictionary:
	if over:
		return {}
	var tells := {}
	if told:
		tells = {"inning": inning, "side": side, "outs": outs, "on": on.duplicate(), "score": score.duplicate(), "kind": "", "scored": [], "wild": false, "steal": 0}
	_batted = null
	_mark()
	var stake := odds.stake[BallOdds.at(inning, side, score[1] - score[0], outs, BallOdds.bases(on))]
	var ended := _batter(tells)
	_settle(_batted, arms[1 - side][-1], stake)
	if _batted != null:
		_count(_batted, arms[1 - side][-1], tells)
	if told:
		tells["after"] = on.duplicate()
		tells["outs_after"] = outs
		tells["score_after"] = score.duplicate()
	if ended or outs >= 3:
		_next_half()
	if told:
		tells["half_over"] = ended or tells["outs_after"] >= 3
		tells["over"] = over
	return tells


func _next_half() -> void:
	line[side].append(score[side] - before)
	outs = 0
	on = [null, null, null]
	side += 1
	if side == 2 or side == 1 and inning >= 9 and score[1] > score[0]:
		if inning >= 9 and score[0] != score[1]:
			_finish()
			return
		side = 0
		inning += 1
	before = score[side]


func _scores(man: Man, tells: Dictionary) -> void:
	man.add("r", 1)
	if told:
		(tells["scored"] as Array).append(man)


func _mark() -> void:
	var there := BallOdds.bases(on)
	_re = odds.runs[outs * 8 + there]
	_we = odds.wins[BallOdds.at(inning, side, score[1] - score[0], outs, there)]
	_sum = score[side]


## Shares out what has changed since _mark: runs in thousandths, chances to win in ten-thousandths.
func _settle(man: Man, now: Man, stake: float) -> void:
	var there := BallOdds.bases(on)
	var gain := roundi(1000.0 * ((odds.runs[outs * 8 + there] if outs < 3 else 0.0) - _re + score[side] - _sum))
	var chance := roundi(10000.0 * (odds.home_wins(inning, side, score[1] - score[0], outs, there) - _we) * (1 if side == 1 else -1))
	if gain != 0:
		now.add("re", -gain)
	if chance != 0:
		now.add("wpa", -chance)
		var stint: Dictionary = _stints[1 - side]
		stint["wpa"] = int(stint.get("wpa", 0)) - chance
		# He came in to protect a lead, and it is gone.
		if stint.get("chance", false) and score[1 - side] <= score[side]:
			stint["chance"] = false
			now.add("bs", 1)
	if man == null:
		return
	if gain != 0:
		man.add("re", gain)
	if chance != 0:
		man.add("wpa", chance)
		var calm := roundi(chance / maxf(stake, 0.1))
		man.add("calm", calm)
	man.add("li", roundi(100.0 * stake))
	now.add("li", roundi(100.0 * stake))


## The small print of one batter, for the advanced stats. No dice in here.
func _count(man: Man, now: Man, tells: Dictionary) -> void:
	var kind: String = tells["kind"]
	man.add("npa", 1)
	now.add("bf", 1)
	var worth: int = {"1b": 1, "drag": 1, "2b": 2, "3b": 3, "hr": 4}.get(kind, 0)
	var at_bat := not kind in ["bb", "fly", "bunt"]
	if kind in ["2b", "3b", "hr"]:
		now.add({"2b": "da", "3b": "ta", "hr": "hra"}[kind], 1)
	elif kind in ["dp", "fly", "bunt", "err"]:
		man.add({"dp": "gdp", "fly": "sf", "bunt": "sh", "err": "roe"}[kind], 1)
		if kind == "fly":
			now.add("sfa", 1)
	if not kind in ["k", "bb", "hr", "bunt", "bad_bunt"]:
		_faced[1 - side] += 1
	if _pressed and at_bat:
		man.add("pab", 1)
		now.add("pab", 1)
		if worth:
			man.add("ph", 1)
			now.add("ph", 1)
	# Against left-handers: the rest was against right-handers.
	for row: Array in [[man, now.hand == "L"], [now, _stands == "L"]]:
		if row[1]:
			var one: Man = row[0]
			if at_bat:
				one.add("lab", 1)
			if worth:
				one.add("lh", 1)
				one.add("ltb", worth)
			elif kind == "bb":
				one.add("lbb", 1)


## A reliever is done: did he hold the lead, did he help?
func _done(who: int, ends: bool) -> void:
	var stint: Dictionary = _stints[who]
	if not stint.has("came"):
		return
	var man: Man = arms[who][-1]
	if stint["chance"] and not ends and int(man.raw.get("outs", 0)) > int(stint["came"]):
		man.add("hld", 1)
	var much := int(stint.get("wpa", 0))
	if absi(much) >= 600:
		man.add("sd" if much > 0 else "md", 1)


## What the starters did, and what every glove was worth.
func _close_books() -> void:
	for who in 2:
		_done(who, true)
		var man: Man = arms[who][0]
		var did: Array = []
		for i in 6:
			did.append(int(man.raw.get(["outs", "er", "ur", "h", "bb", "k"][i], 0)) - int(_starts[who][i]))
		man.add("souts", did[0])
		if did[0] >= 18 and did[1] <= 3:
			man.add("qs", 1)
		if arms[who].size() == 1:
			man.add("cg", 1)
			if score[1 - who] == 0:
				man.add("sho", 1)
		man.add("game", 50 + did[0] + 2 * maxi(0, did[0] / 3 - 4) + did[5] - 2 * did[3] - 4 * did[1] - 2 * did[2] - did[4])
		for row: Array in orders[who]:
			man = row[0]
			man.add("pos", POSITION[row[1]])
			if row[1] == "DH":
				continue
			var good := (0.9 * w.z(man, "Fielding") + 1.2 * w.z(man, "Reaction") + 0.35 * w.z(man, "Arm strength") + 0.45 * w.z(man, "Arm accuracy")) * 0.125 * (0.4 + 0.6 * float(Ballplayer.GLOVE[row[1]]))
			var step := Ballplayer.away(man, row[1])
			if step >= 0:
				good -= Ballplayer.LOST[step]
			# A hit taken away is worth about three quarters of a run.
			man.add("glove", roundi(1000.0 * 0.034 * good * grass * 0.75 * _faced[who]))


## True when the winning run has come in.
func _batter(tells: Dictionary) -> bool:
	var field := 1 - side
	# A new pitcher when this one is tired, hit hard, or the closer's moment has come.
	var ahead := score[field] - score[side]
	var now: Man = arms[field][-1]
	var last := inning >= 9 and ahead > 0 and ahead <= 3 and outs == 0 and on == [null, null, null]
	if left[field] <= 0 or allowed[field] >= 6 or last and now != clubs[field].closer():
		var next := clubs[field].next_reliever(game["day"], arms[field], last)
		if next != null and next != now:
			_done(field, false)
			arms[field].append(next)
			_stints[field] = {"came": int(next.raw.get("outs", 0)), "chance": ahead > 0 and ahead <= 3}
			next.add("g", 1)
			next.last_day = game["day"]
			effects[field] = _throws(next, field)
			left[field] = rng.randf_range(3.5, 7.5)
			allowed[field] = 0
			now = next
			tells["change"] = next
		else:
			left[field] = 4
			allowed[field] = 0
	left[field] -= 1.0
	var tired := 0.0 if left[field] > 4 or arms[field].size() > 1 else 0.05
	var man: Man = orders[side][up[side]][0]
	# Where he stands and who throws. A switch hitter always takes the better side.
	var stands := man.bats if man.bats != "S" else ("L" if now.hand == "R" else "R")
	var bat: Array = bats[side][up[side]]["L" if now.hand == "L" else "R"]
	_stands = stands
	if told:
		tells["man"] = man
		tells["arm"] = now
		tells["stands"] = stands
		tells["spot"] = up[side]
	up[side] = (up[side] + 1) % 9
	var arm: Array = effects[field]["L" if stands == "L" else "R"]
	# One in the dirt: everybody moves up.
	if on != [null, null, null] and rng.randf() < 0.0125 * exp(-0.35 * behind[field][0] - 0.2 * w.z(now, "Control")):
		if on[2] != null:
			_scores(on[2], tells)
			now.add("er", 1)
			allowed[field] += 1
			score[side] += 1
			var now_ahead := 0 if score[0] > score[1] else (1 if score[1] > score[0] else -1)
			if now_ahead != lead:
				lead = now_ahead
				if lead >= 0:
					holder = [arms[lead][-1], arms[1 - lead][-1]]
		on = [null, on[0], on[1]]
		tells["wild"] = true
		_settle(null, now, 1.0)
		_mark()
		if told:
			tells["wild_scored"] = (tells["scored"] as Array).duplicate()
			(tells["scored"] as Array).clear()
			tells["wild_on"] = on.duplicate()
		if side == 1 and inning >= 9 and score[1] > score[0]:
			up[side] = (up[side] + 8) % 9
			return true
	man.add("pa", 1)
	_batted = man
	_pressed = on[1] != null or on[2] != null
	# A bunt to move the man on first, late in a close game.
	if on[0] != null and on[2] == null and outs == 0 and absi(score[0] - score[1]) <= 1 and inning >= (4 if w.college else 7) and rng.randf() < 0.17 * exp(0.6 * w.z(man, "Bunting") - 0.55 * w.z(man, "Power vs R")):
		outs += 1
		now.add("outs", 1)
		if rng.randf() < 0.76 + 0.07 * w.z(man, "Bunting"):
			tells["kind"] = "bunt"
			on = [null, on[0], on[1]]
		else:
			tells["kind"] = "bad_bunt"
			man.add("ab", 1)
			on[0] = man
		return false
	# A fast man bunts for a hit.
	if on == [null, null, null] and rng.randf() < 0.004 * exp(0.9 * w.z(man, "Drag bunting") - 0.4 * w.z(man, "Power vs R")):
		man.add("ab", 1)
		if rng.randf() < clampf(0.34 + 0.06 * w.z(man, "Drag bunting") + 0.05 * w.z(man, "Speed") - 0.03 * gloves[field], 0.1, 0.7):
			man.add("h", 1)
			now.add("h", 1)
			hits[side] += 1
			tells["kind"] = "drag"
			on[0] = man
		else:
			tells["kind"] = "bad_drag"
			outs += 1
			now.add("outs", 1)
		return false
	var strike := STRIKEOUT * exp(bat[0] + arm[0] - tired)
	var walk := free * exp(bat[1] + arm[1] + tired)
	var homer := deep * exp(bat[2] + arm[2] + tired)
	# Men in scoring position: who keeps his head?
	var nerves := 0.0 if on[1] == null and on[2] == null else float(bat[4]) + float(arm[4])
	var roll := rng.randf()
	var runs := 0
	if roll < strike:
		man.add("ab", 1)
		tells["kind"] = "k"
		man.add("so", 1)
		now.add("k", 1)
		now.add("outs", 1)
		outs += 1
		return false
	roll -= strike
	if roll < walk:
		tells["kind"] = "bb"
		man.add("bb", 1)
		now.add("bb", 1)
		if on[0] != null:
			if on[1] != null:
				if on[2] != null:
					_scores(on[2], tells)
					runs += 1
				on[2] = on[1]
			on[1] = on[0]
		on[0] = man
	elif roll < walk + homer:
		man.add("ab", 1)
		man.add("h", 1)
		tells["kind"] = "hr"
		man.add("hr", 1)
		now.add("h", 1)
		hits[side] += 1
		for k in 3:
			if on[k] != null:
				_scores(on[k], tells)
				runs += 1
				on[k] = null
		_scores(man, tells)
		runs += 1
	else:
		var falls := grass * exp(bat[3] + arm[3] + tired + nerves - 0.034 * gloves[field])
		man.add("ab", 1)
		if rng.randf() < falls:
			man.add("h", 1)
			now.add("h", 1)
			hits[side] += 1
			var kind := rng.randf()
			if kind < 0.215:
				tells["kind"] = "2b"
				man.add("d", 1)
				for k: int in [2, 1]:
					if on[k] != null:
						_scores(on[k], tells)
						runs += 1
						on[k] = null
				if on[0] != null:
					if rng.randf() < 0.45 + 0.04 * w.z(on[0], "Speed") + 0.05 * w.z(on[0], "Baserunning"):
						_scores(on[0], tells)
						runs += 1
					else:
						on[2] = on[0]
				on[0] = null
				on[1] = man
			elif kind < 0.215 + 0.020 * exp(0.5 * w.z(man, "Speed")):
				tells["kind"] = "3b"
				man.add("t", 1)
				for k in 3:
					if on[k] != null:
						_scores(on[k], tells)
						runs += 1
						on[k] = null
				on[2] = man
			else:
				tells["kind"] = "1b"
				if on[2] != null:
					_scores(on[2], tells)
					runs += 1
					on[2] = null
				if on[1] != null:
					if rng.randf() < 0.60 + 0.04 * w.z(on[1], "Speed") + 0.05 * w.z(on[1], "Baserunning"):
						_scores(on[1], tells)
						runs += 1
					else:
						on[2] = on[1]
					on[1] = null
				if on[0] != null:
					if on[2] == null and rng.randf() < 0.28 + 0.05 * w.z(on[0], "Baserunning"):
						on[2] = on[0]
					else:
						on[1] = on[0]
				on[0] = man
				# He may run for second.
				if told:
					tells["on_hit"] = on.duplicate()
				if on[1] == null and rng.randf() < 0.125 * exp(0.65 * w.z(man, "Stealing") + 0.15 * w.z(man, "Speed") - 0.2 * behind[field][1]):
					if rng.randf() < 0.77 + 0.035 * w.z(man, "Stealing") - 0.045 * behind[field][1]:
						tells["steal"] = 1
						man.add("sb", 1)
						on[1] = man
						on[0] = null
					else:
						tells["steal"] = -1
						man.add("cs", 1)
						on[0] = null
						outs += 1
						now.add("outs", 1)
		elif rng.randf() < 0.020 * exp(-0.25 * gloves[field]):
			# An error puts him on first.
			tells["kind"] = "err"
			if on[2] != null:
				_scores(on[2], tells)
				now.add("ur", 1)
				score[side] += 1
				on[2] = null
			if on[1] != null:
				on[2] = on[1]
				on[1] = null
			if on[0] != null:
				on[1] = on[0]
			on[0] = man
		else:
			tells["kind"] = "out"
			outs += 1
			now.add("outs", 1)
			if on[0] != null and outs < 3 and rng.randf() < 0.13:
				tells["kind"] = "dp"
				on[0] = null
				outs += 1
				now.add("outs", 1)
			elif outs < 3 and on[2] != null and rng.randf() < 0.40:
				tells["kind"] = "fly"
				_scores(on[2], tells)
				on[2] = null
				runs += 1
				man.add("ab", -1)
			elif outs < 3 and on[1] != null and on[2] == null and rng.randf() < 0.25:
				tells["kind"] = "move"
				on[2] = on[1]
				on[1] = null
	if runs > 0:
		man.add("rbi", runs)
		now.add("er", runs)
		allowed[field] += runs
		score[side] += runs
	var front := 0 if score[0] > score[1] else (1 if score[1] > score[0] else -1)
	if front != lead:
		lead = front
		if front >= 0:
			holder = [arms[front][-1], arms[1 - front][-1]]
	return side == 1 and inning >= 9 and score[1] > score[0]


func _finish() -> void:
	over = true
	_close_books()
	game["away_score"] = score[0]
	game["home_score"] = score[1]
	var best := 0 if score[0] > score[1] else 1
	var winner: Man = holder[0]
	if winner == arms[best][0] and arms[best].size() > 1 and (inning * 3 - _pen_outs(arms[best])) < 15:
		winner = arms[best][1]
	winner.add("w", 1)
	(holder[1] as Man).add("l", 1)
	var ends: Man = arms[best][-1]
	if ends != winner and absi(score[0] - score[1]) <= 3:
		ends.add("sv", 1)
	if close:
		game["box"] = {"line": line, "hits": hits, "winner": winner, "loser": holder[1]}


static func _pen_outs(arms: Array) -> int:
	return (arms.size() - 1) * 3
