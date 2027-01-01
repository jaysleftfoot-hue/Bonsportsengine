class_name GridGame
extends RefCounted
## A football game that can be played one snap at a time: call_it() says what both coaches want, roll() how it ends by the odds, and
## settle() writes it into the books and moves the ball and the clock. GridSim plays whole games with it. Whoever shows a game gives
## settle() what really happened on the field instead of what the odds said.

var w: World
var game: Dictionary
var close := false
var rng: RandomNumberGenerator
var clubs: Array[Club] = []
var score: Array[int] = [0, 0]
var clock := 3600.0
## Who has the ball, 0 the visitors, where in yards from his own goal line, and what he needs.
var side := 0
var spot := 25
var down := 1
var need := 10
var extra := 0
var over := false
## The men of both clubs by position, best first.
var men: Array[Dictionary] = []
var total: Array[Dictionary] = []
var quarters: Array = [[0, 0, 0, 0, 0], [0, 0, 0, 0, 0]]
var books: Array[Dictionary] = []

var _u: Array[Dictionary] = []
var _throws: Array[float] = []
var _runs: Array[float] = []
var _plans: Array = []
var _decks: Array[Dictionary] = []
var _rust: Array[float] = []
var _ordinary := 0.0
var _minds: GridMinds
var flags: GridFlags
var _reach := 1.0
var _big: Array = []
## Every flag that counted: [quarter, club, what and who, what it did, what it was worth in points].
var _costly: Array = []
var _opened := 0
var _half := false
var _had: Array[int] = [0, 0]


func _init(its_world: World, its_game: Dictionary, in_detail := false) -> void:
	w = its_world
	game = its_game
	close = in_detail
	rng = w.rng
	clubs = [game["away"], game["home"]]
	_u = [w.unit_z(clubs[0]), w.unit_z(clubs[1])]
	# What the coaches add, in parts of what playing at home is worth.
	var staff: Array[float] = [Coaches.edge(clubs[0], clubs[1], false, game), Coaches.edge(clubs[1], clubs[0], true, game)]
	for who in 2:
		_throws.append(GridSim.HOME * (staff[who] - staff[1 - who] + Coaches.gives(clubs[who], "pass") - Coaches.gives(clubs[1 - who], "cover")))
		_runs.append(GridSim.HOME * (staff[who] - staff[1 - who] + Coaches.gives(clubs[who], "run") - Coaches.gives(clubs[1 - who], "stop")))
		if w.college:
			_u[who] = _u[who].duplicate()
			_u[who]["block"] += 0.4 * Coaches.gives(clubs[who], "block")
			_u[who]["rush"] += 0.4 * Coaches.gives(clubs[who], "rush")
	_ordinary = Playbook.ORDINARY[w.college]
	for who in 2:
		_plans.append(w.plan if clubs[who] == w.user else Playbook.plan_against(w, clubs[who], clubs[1 - who]))
		books.append(Playbook.of(clubs[who]))
		_decks.append(Playbook.decks(books[who], w.stars if clubs[who] == w.user else []))
		# A book they don't know yet costs them a little on every play.
		_rust.append((100.0 - clubs[who].known) * 0.0075)
		var mine := {}
		for place: String in Sport.PLACES[Sport.FOOTBALL]:
			mine[place] = clubs[who].fit(place)
			var starts: int = w._starters(place)
			for i in mini(starts, mine[place].size()):
				(mine[place][i] as Man).add("g", 1)
		men.append(mine)
		total.append({"pass": 0, "run": 0, "first": 0, "lost": 0, "sacks": 0, "plays": 0, "flags": 0, "flag_yards": 0, "flag_first": 0})
	_minds = GridMinds.new(w, clubs, men, rng.randi())
	flags = GridFlags.new(self)
	_reach = 0.85 if not w.college else 1.25
	side = rng.randi_range(0, 1)
	_opened = side
	spot = 25 + rng.randi_range(-3, 9)


## One snap by the odds.
func step() -> Dictionary:
	var now := call_it()
	return settle(now, roll(now))


func quarter() -> int:
	return 4 if extra > 0 else clampi(int((3600.0 - clock) / 900.0), 0, 3)


func kicker(who: int) -> Man:
	return men[who]["K"][0] if not men[who]["K"].is_empty() else men[who]["P"][0]


## How often the kick after a touchdown is good. On a field that is really played on, end["after"] says whether it was.
const EXTRA := 0.945


## What comes next. "what" is "play", "goal" for a field goal, "punt", or "flag" when somebody moves before the ball does. With a play: "card" from the playbook and how the defense stands,
## "alone" man against man and "comes" with a blitz.
func call_it() -> Dictionary:
	var foe := 1 - side
	var plan: Array = _plans[side]
	var guard: Array = _plans[foe]
	var behind := score[foe] - score[side]
	var now := {"what": "play", "side": side, "spot": spot, "down": down, "need": need, "quarter": quarter(), "clock": clock, "extra": extra, "score": score.duplicate(), "behind": behind}
	var jumps := flags.before(side)
	if not jumps.is_empty():
		now.merge({"what": "flag", "flag": jumps, "used": 5.0}, true)
		if close:
			# Only for whoever shows them lined up. Nobody learns anything from a play that never was.
			now["card"] = Playbook.call_play(rng, books[side], _decks[side], 1.0, down, need, plan[1], 0.0)
			now["run"] = now["card"]["kind"] in Playbook.RUNS
		return now
	now["used"] = (32.5 if not w.college else 29.5) + [5.0, 0.0, -6.0][plan[2]] + float(books[side]["seconds"]) * 0.8
	if down == 4:
		var far := 100 - spot + 17
		var go := need <= 2 and spot > 45 and rng.randf() < 0.35 or behind > 0 and clock < 240 and (behind > 3 or far > 56)
		if not go:
			now["used"] = 8.0
			now["what"] = "goal" if far <= 55 or far <= 60 and behind <= 3 and behind >= 0 and clock < 60 else "punt"
			now["far"] = far
			now["foot"] = kicker(side) if now["what"] == "goal" else (men[side]["P"][0] if not men[side]["P"].is_empty() else kicker(side))
			return now
	# Runs by the book, more of them with a lead and few on a long third down.
	var shift: float = [1.6, 1.0, 0.62][plan[0]]
	if down == 3 and need > 5 or behind > 8 and clock < 900:
		shift *= 0.31
	elif behind < -8 and clock < 900:
		shift *= 2.4
	# Running it again and again sets up the fake. How much they make of that is the plan's.
	var bait: float = _minds.shown(side) * ([0.0, 0.9, 2.4][plan[6]] if plan.size() > 6 else 0.9)
	var card := Playbook.call_play(rng, books[side], _decks[side], shift, down, need, plan[1], bait)
	_minds.meet(side, card, GridMinds.situation(down, need))
	now["card"] = card
	now["run"] = card["kind"] in Playbook.RUNS
	# What the defense shows on this play.
	now["alone"] = rng.randf() < [0.70, 0.45, 0.20][guard[4]]
	now["comes"] = rng.randf() < [0.12, 0.25, 0.42][guard[5]]
	return now


## How it ends by the odds. Nothing is written down yet. "how" is run, sack, caught, missed or stolen, and good or wide for a kick.
func roll(now: Dictionary) -> Dictionary:
	if now["what"] == "flag":
		return {"how": "flag", "gain": 0, "lost": false}
	if now["what"] == "goal":
		var good := chance(now)
		if rng.randf() < good:
			return {"how": "good", "to": _fresh()}
		return {"how": "wide", "to": clampi(100 - spot + 7, 20, 99)}
	if now["what"] == "punt":
		var foot: Man = now["foot"]
		var ahead := 100 - spot
		var to := 0
		if goes_for_corner(foot, ahead, rng.randf()):
			to = roundi(corner(foot, rng))
		else:
			to = ahead - roundi(rng.randfn(41.0 + (float(foot.ratings.get("Kick power", 77)) - 77.0) * 0.14, 7.0))
			if to < 5 and to > 0 and rng.randf() < 0.6:
				to = 0
		return {"how": "punt", "to": 20 if to <= 0 else clampi(to, 1, 95)}
	return _roll_run(now) if now["run"] else _roll_pass(now)


## How often a field goal goes in from there with this man.
static func chance(now: Dictionary) -> float:
	var far: int = now["far"]
	var foot: Man = now["foot"]
	return clampf(0.99 - pow(maxf(far - 20, 0) / 38.0, 1.7) * 0.36 + (float(foot.ratings.get("Kick accuracy", 70)) - Gridder.shape(foot.place, "Kick accuracy") - 73) * 0.0042 + (float(foot.ratings.get("Kick power", 70)) - 80) * 0.004 * clampf((far - 32) / 20.0, 0.0, 1.0), 0.05, 0.99)


## Whether the punter goes for the coffin corner: out of bounds as close to the goal line as he dares, so that nobody can bring it back.
## Only near enough, and the better he knows the game, the more often he sees it. Others just kick it as far as they can. `ahead` is how
## far it is to the goal line, `roll` a random number from 0 to 1.
static func goes_for_corner(foot: Man, ahead: int, roll: float) -> bool:
	var reach := 50.0 + (float(foot.ratings.get("Kick power", 77)) - 77.0) * 0.25
	return roll < smoothstep(55.0, 92.0, float(foot.ratings.get("Awareness", 76))) * (1.0 - smoothstep(reach, reach + 10.0, float(ahead)))


## How many yards from the goal line it goes out. At 0 or less it is too far, and a touchback. An accurate leg dares to aim closer.
static func corner(foot: Man, dice: RandomNumberGenerator) -> float:
	var sharp := clampf((float(foot.ratings.get("Kick accuracy", 76)) - 58.0) / 37.0, 0.0, 1.0)
	return dice.randfn(lerpf(13.0, 7.2, sharp), lerpf(8.0, 4.4, sharp))


func _fresh() -> int:
	return 25 + rng.randi_range(-3, 9)


## Whether the play is made to beat what the defense shows.
func _trick(now: Dictionary) -> float:
	match now["card"]["about"]["beats"]:
		"man": return 1.1 if now["alone"] else -0.9
		"zone": return 0.9 if not now["alone"] else -1.1
		"blitz": return 1.8 if now["comes"] else -0.6
	return 0.0


func _edge() -> float:
	return (1.0 if side == 1 else -1.0) * GridSim.HOME


func _roll_run(now: Dictionary) -> Dictionary:
	var foe := 1 - side
	var a := _u[side]
	var d := _u[foe]
	var kind: String = now["card"]["kind"]
	var about: Dictionary = now["card"]["about"]
	var lean: float = books[side]["run"] - _ordinary
	var sort: Array = GridSim.RUNS[kind]
	var carrier := GridSim._pick(rng, men[side]["HB"], [0.66, 0.24, 0.10])
	if about["who"] == "QB" and (kind != "option" or rng.randf() < 0.5) or rng.randf() < 0.05:
		carrier = men[side]["QB"][0]
	elif about["who"] in ["FB", "WR"] and not men[side][about["who"]].is_empty():
		carrier = GridSim._pick(rng, men[side][about["who"]], [0.5, 0.3, 0.2])
	var watch: float = [-0.55, 0.0, 0.50][_plans[foe][3]]
	# Doing one thing all day makes a team very good at it, and the other thing a surprise.
	var mean: float = (4.0 if not w.college else 4.25) + 0.32 * _reach * (a["run"] - d["stop"] - _rust[side]) + _edge() + _runs[side] + watch + float(sort[0]) + 0.13 * a[Playbook.NEEDS[kind]] + 0.22 * _trick(now) + GridSim.REHEARSED[w.college][0] * maxf(lean, 0.0) + GridMinds.RUN_YARDS * (_minds.wrong * (0.8 + 0.4 * (float(carrier.ratings.get("Ball carrier vision", 75)) - 50.0) / 49.0) - _minds.right) + GridSim.READ[0]
	var gain := roundi(mean - 1.6 + rng.randfn(0, 2.4) * float(sort[1]) + (-log(maxf(rng.randf(), 0.0001)) * 1.6))
	if rng.randf() < 0.022 * float(sort[1]):
		gain += rng.randi_range(8, 45)
	gain = clampi(gain, -5, 100 - spot)
	var lost: bool = rng.randf() < 0.0085 * float(sort[2]) * exp(0.16 * float(d["hit"])) * (1.3 - (float(carrier.ratings.get("Carrying", 60)) - 60) * 0.012)
	return {"how": "run", "gain": gain, "lost": lost, "carrier": carrier, "tackler": GridSim.tackler(rng, men[foe], "run")}


func _roll_pass(now: Dictionary) -> Dictionary:
	var foe := 1 - side
	var a := _u[side]
	var d := _u[foe]
	var guard: Array = _plans[foe]
	var card: Dictionary = now["card"]
	var kind: String = card["kind"]
	var lean: float = books[side]["run"] - _ordinary
	var trick := _trick(now)
	var thrower: Man = men[side]["QB"][0]
	var sort: Array = GridSim.PASSES[kind]
	var blitz: int = guard[5]
	var saw := _minds.reads_defense(side, GridMinds.situation(down, need), now["alone"], now["comes"])
	var moves := _minds.rushes(side)
	# A blitz hurts a passer who can't feel it and feeds one who can.
	var heat: float = [-0.013, 0.0, 0.020][blitz] - (0.010 * a["sense"] - 0.008 * d["blitz"] if blitz == 2 else 0.0)
	var sacked: float = clampf((0.066 + heat + 0.016 * (d["rush"] - a["block"]) * _reach - 0.006 * a["sense"]) * float(sort[1]) * clampf(1.0 - 0.45 * saw.x + 0.35 * moves + 0.5 * _minds.right, 0.4, 1.8) - 0.004 * trick, 0.008, 0.2)
	if rng.randf() < sacked:
		var back := maxi(-rng.randi_range(4, 10), 1 - spot)
		var by := GridSim.tackler(rng, men[foe], "sack")
		return {"how": "sack", "gain": back, "thrower": thrower, "tackler": by, "lost": rng.randf() < 0.05}
	var depth: float = sort[0]
	var skill: float = a["run"] if kind == "action" else (a["deep"] if depth > 0 else (a["short"] if depth < 0 else 0.0))
	var match_up: float = ([d["man"], 0.0, d["zone"]][guard[4]] as float) * 0.012
	var watch: float = [0.030, 0.0, -0.022][guard[3]]
	var worth: float = (a["pass"] - d["cover"] - _rust[side]) * _reach + _edge() + _throws[side] + 0.35 * trick + (3.6 if lean > 0.0 else GridSim.REHEARSED[w.college][1]) * lean
	var caught: float = clampf(0.635 + 0.030 * worth - 0.05 * depth + 0.008 * skill * absf(depth) + float(sort[2]) + watch - match_up + (0.022 if blitz == 2 else 0.0) + GridMinds.CAUGHT * (_minds.wrong - _minds.right) + 0.012 * saw.y + GridSim.READ[1], 0.35, 0.88)
	var stolen: float = clampf(0.0235 * exp(-0.22 * worth + 0.18 * depth) * (1.45 if int(now["behind"]) > 8 and clock < 600 else 1.0) * (1.0 + 1.6 * _minds.right - 0.8 * minf(_minds.wrong, 0.6)), 0.004, 0.10)
	var dice := rng.randf()
	if dice < stolen:
		var thief := GridSim.thief(rng, men[foe])
		return {"how": "stolen", "gain": rng.randi_range(5, 22), "thrower": thrower, "thief": thief, "lost": true}
	if dice >= stolen + caught:
		var made := {"how": "missed", "gain": 0, "thrower": thrower, "lost": false}
		if rng.randf() < 0.07:
			made["dropped"] = GridSim._pick(rng, men[side]["WR"], [0.4, 0.3, 0.2, 0.1])
		made["defended"] = GridSim.defender(rng, men[foe])
		return made
	var pool: Array = []
	var shares: Array = []
	for one: Array in card["to"]:
		if one[1] < men[side][one[0]].size():
			var man: Man = men[side][one[0]][one[1]]
			if man in pool:
				continue
			pool.append(man)
			# Whoever bites leaves the tight end and the crossing men behind him alone.
			shares.append(float(one[2]) * (1.0 + 2.5 * _minds.wrong * float(one[0] == "TE")) * exp((float(man.ratings.get("Awareness", 70)) + float(man.ratings.get("Catching", 70)) - Gridder.shape(man.place, "Catching") - 150.0) * 0.012))
	var target := GridSim._pick(rng, pool, shares) if not pool.is_empty() else men[side]["WR"][0] as Man
	var long := (11.3 if not w.college else 12.1) + 2.2 * depth + 0.42 * worth
	long *= 1.0 + GridMinds.LONGER * (_minds.wrong - 0.5 * _minds.right) + GridSim.READ[2]
	if target.place == "HB" and kind != "screen":
		long *= 0.68
	var gain := clampi(roundi(-log(maxf(rng.randf(), 0.00001)) * long * 0.62 + long * 0.38 + rng.randfn(0, 2.0)), -3, 100 - spot)
	return {"how": "caught", "gain": gain, "thrower": thrower, "target": target, "lost": false, "tackler": GridSim.tackler(rng, men[foe], "pass")}


## Writes down how a snap ended, for the men, the score and the clock, and gets the next one ready. Returns what somebody who shows the
## game wants to know: what was called, how it ended and where things stand now. Flags are ruled on here, unless end["flag"] has been.
func settle(now: Dictionary, end: Dictionary) -> Dictionary:
	if not end.has("flag"):
		end["flag"] = flags.judge(now, end)
	var flag: Dictionary = end["flag"]
	var taken: bool = not flag.is_empty() and flag["ruling"] == "taken"
	var foe := 1 - side
	var behind: int = now["behind"]
	var quarter_then: int = now["quarter"]
	var used: float = now["used"]
	var points := 0
	var words := ""
	var change := -1
	var told := {"now": now, "end": end, "points": 0, "after": -1, "safety": false, "first": false}
	if not flag.is_empty():
		told["flag"] = flag
	if not flag.is_empty() and flag["voids"]:
		change = _step_off(now, end, flag, told)
		used = 7.0 if end["how"] == "missed" else minf(used, 15.0)
	elif now["what"] == "goal":
		var foot: Man = now["foot"]
		foot.add("fga", 1)
		if end["how"] == "good":
			points = 3
			foot.add("fgm", 1)
			foot.raw["long"] = maxi(int(foot.raw.get("long", 0)), now["far"])
			words = "%s kicks it from %d yards" % [foot.full(), now["far"]]
		change = end["to"]
	elif now["what"] == "punt":
		change = end["to"]
		if taken:
			change += -int(flag["moved"]) if flag["by"] == foe else int(flag["moved"])
	else:
		_book(now, end)
		if end["how"] == "missed":
			used = 7.0
		var gain: int = end["gain"]
		if gain >= 100 - spot and not end["lost"]:
			if end["how"] == "run":
				words = "%s runs it in from %d yard%s" % [end["carrier"].full(), gain, "" if gain == 1 else "s"]
			elif end["how"] == "caught":
				words = "%s to %s, %d yard%s" % [end["thrower"].full(), end["target"].full(), gain, "" if gain == 1 else "s"]
		spot += gain
		if end["lost"]:
			total[side]["lost"] += 1
			change = clampi(100 - spot, 1, 97)
			if end.get("six"):
				# Only on a field that is really played on: the odds know no such thing.
				var theirs := 7 if (end["after"] == 1 if end.has("after") else rng.randf() < EXTRA) else 6
				score[foe] += theirs
				quarters[foe][quarter_then] += theirs
				told["six"] = theirs
				if close:
					_big.append([quarter_then, foe, "%s takes an interception back" % end["thief"].full() if end.get("thief") else "The defense takes the ball back", score[0], score[1]])
				# The ball goes back to whoever lost it.
				side = foe
				change = _fresh()
		elif spot >= 100:
			points = 6
			told["after"] = 0
			var its_kicker: Man = men[side]["K"][0] if not men[side]["K"].is_empty() else null
			if behind - 6 == 2 and clock < 700:
				told["two"] = true
				told["after"] = 2 if rng.randf() < 0.47 else 0
			elif its_kicker != null and (end["after"] == 1 if end.has("after") else rng.randf() < EXTRA):
				told["after"] = 1
				its_kicker.add("xpm", 1)
			points += told["after"]
			change = _fresh()
		elif spot <= 0:
			score[foe] += 2
			quarters[foe][quarter_then] += 2
			told["safety"] = true
			change = 35
		else:
			need -= gain
			if need <= 0:
				total[side]["first"] += 1
				told["first"] = true
				down = 1
				need = mini(10, 100 - spot)
			else:
				down += 1
			if taken:
				_on_top(flag, told)
			if down > 4:
				change = 100 - spot
	if points > 0:
		score[side] += points
		quarters[side][quarter_then] += points
		if close:
			_big.append([quarter_then, side, words, score[0], score[1]])
	if taken:
		_charge(flag)
		if close:
			_costly.append([quarter_then, flag["by"], "%s, %s" % [flag["name"], flag["man"].short()] if flag["man"] else flag["name"], GridFlags.did(flag, now, end), flag["cost"]])
	told["points"] = points
	clock -= used if clock > 300 or behind <= 0 else used * 0.62
	if taken and flag["by"] == foe and flag["voids"] and extra == 0 and change < 0:
		# Time never runs out on a foul of the defense.
		if clock <= 0.0: clock = 1.0
		elif clock <= 1800.0 and not _half: clock = 1801.0
	_go_on(change)
	told["changed"] = change >= 0
	told["score"] = score.duplicate()
	told["clock"] = clock
	told["quarter"] = quarter()
	told["over"] = over
	return told


## The play never was: the ball goes where the flag takes it. Returns where the other side gets it, or -1 when it stays with this one.
func _step_off(now: Dictionary, _end_: Dictionary, flag: Dictionary, told: Dictionary) -> int:
	var to: Dictionary = flag["to"]
	if to.get("safety", false):
		score[1 - side] += 2
		quarters[1 - side][now["quarter"]] += 2
		told["safety"] = true
		return 35
	spot = to["spot"]
	down = to["down"]
	need = to["need"]
	if to["first"]:
		_moves_chains(told)
	return 100 - spot if down > 4 else -1


## Yards that come on top of what the play gained.
func _on_top(flag: Dictionary, told: Dictionary) -> void:
	if flag["by"] == side:
		spot -= flag["moved"]
		if not told["first"]:
			need += flag["moved"]
		return
	spot += flag["moved"]
	if not told["first"]:
		_moves_chains(told)
	down = 1
	need = mini(10, 100 - spot)


func _moves_chains(told: Dictionary) -> void:
	total[side]["first"] += 1
	total[side]["flag_first"] += 1
	told["first"] = true


## Into the books of the man and his club.
func _charge(flag: Dictionary) -> void:
	total[flag["by"]]["flags"] += 1
	total[flag["by"]]["flag_yards"] += flag["moved"]
	var man: Man = flag["man"]
	if man == null:
		return
	man.add("pen", 1)
	man.add("peny", flag["moved"])
	if GridFlags.FOULS[flag["key"]].get("off", false):
		# He has seen enough of this game, if there is somebody else for his place.
		for place: String in men[flag["by"]]:
			var some: Array = men[flag["by"]][place]
			if some.size() > 1 and man in some:
				some.erase(man)
				flag["sent off"] = true


func _go_on(change: int) -> void:
	if change >= 0:
		_had[side] += 1
		side = 1 - side
		spot = change
		down = 1
		need = mini(10, 100 - spot)
		if extra > 0 and score[0] != score[1] and (_had[0] == _had[1] or _had[0] + _had[1] >= 3):
			_end()
			return
	if extra == 0 and not _half and clock <= 1800:
		_half = true
		side = 1 - _opened
		spot = _fresh()
		down = 1
		need = 10
	if extra == 0 and clock <= 0:
		if score[0] != score[1]:
			_end()
			return
		extra = 1
		_had = [0, 0]
		side = rng.randi_range(0, 1)
		spot = 30
		down = 1
		need = 10


## What everybody gets for it in the books.
func _book(now: Dictionary, end: Dictionary) -> void:
	var gain: int = end["gain"]
	var score_it: bool = gain >= 100 - spot and not end["lost"]
	total[side]["plays"] += 1
	match end["how"]:
		"run":
			var carrier: Man = end["carrier"]
			carrier.add("car", 1)
			carrier.add("ryds", gain)
			total[side]["run"] += gain
			if gain >= 100 - spot:
				carrier.add("rtd", 1)
		"sack":
			end["thrower"].add("sk", 1)
			total[side]["sacks"] += 1
		"stolen":
			end["thrower"].add("att", 1)
			end["thrower"].add("int", 1)
			if end["thief"]:
				end["thief"].add("dint", 1)
		"caught":
			end["thrower"].add("att", 1)
			end["thrower"].add("cmp", 1)
			end["thrower"].add("yds", gain)
			end["target"].add("rec", 1)
			end["target"].add("cyds", gain)
			total[side]["pass"] += gain
			if score_it:
				end["thrower"].add("td", 1)
				end["target"].add("ctd", 1)
		"missed":
			end["thrower"].add("att", 1)
			if end.get("dropped"):
				end["dropped"].add("drop", 1)
			if end.get("defended"):
				end["defended"].add("pd", 1)
	if end.get("tackler"):
		end["tackler"].add("tkl", 1)
		if end["how"] == "sack":
			end["tackler"].add("sack", 1)
		if gain < 0:
			end["tackler"].add("tfl", 1)
	var card: Dictionary = now["card"]
	_minds.learn(side, card, GridMinds.situation(down, need))
	if close and not end["lost"]:
		_minds.note(card, gain, now["quarter"])
	if clubs[side] == w.user:
		var line: Array = w.calls.get_or_add(card["play"], [0, 0, 0])
		line[0] += 1
		if end["how"] != "stolen":
			line[1] += gain
			line[2] += int(score_it)


func _end() -> void:
	over = true
	_minds.put_away(clubs)
	game["away_score"] = score[0]
	game["home_score"] = score[1]
	if close:
		_costly.sort_custom(func(a: Array, b: Array) -> bool: return a[4] > b[4])
		game["box"] = {"flags": _costly.slice(0, 3), "line": quarters, "extra": extra > 0, "total": total, "big": _big, "heads": _minds.told}
