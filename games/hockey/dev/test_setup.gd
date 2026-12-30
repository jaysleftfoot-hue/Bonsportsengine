class_name TestSetup
extends RefCounted
## What is tried on the test rink: which situation, who is in it, and how they come together. The same setup with the same seed always goes the
## same way.

const KINDS := {
	"lanes": "Hits side by side, standing still", "check": "Open-ice hit", "boards": "Hit along the boards", "lines_up": "He lines up the hit himself", "one_on_one": "One on one", "two_on_one": "Two on one",
	"breakaway": "Breakaway", "turns": "Turning on the spot", "back": "There and back", "game": "Full game",
}
## Everything that can be set about a man: { title, least, most }.
const ABOUT := {
	"height": ["Height, cm", 168, 206], "weight": ["Weight, kg", 70, 120], "age": ["Age", 18, 43],
	"strength": ["Strength", 30, 99], "checking_accuracy": ["Checking accuracy", 30, 99], "checking_power": ["Checking power", 30, 99],
	"balance": ["Balance", 30, 99], "defensive_iq": ["Defensive IQ", 30, 99], "offensive_iq": ["Offensive IQ", 30, 99], "skating": ["Skating", 30, 99], "agility": ["Agility", 30, 99],
}
## And about the hit.
const MEETING := {
	"by_speed": ["His speed, m/s", 0.0, 10.0], "on_speed": ["Other's speed, m/s", 0.0, 10.0], "angle": ["From: 0 front, 180 behind", 0.0, 180.0], "beside": ["Off center, m", 0.0, 0.8],
}
## What can be different from lane to lane.
const VARIES := {
	"": "Nothing but luck", "by_speed": "Speed", "beside": "Off center", "angle": "Direction", "by.weight": "Hitter's weight", "by.strength": "Hitter's strength", "by.checking_power": "Hitter's checking power",
	"on.weight": "Weight of the one hit", "on.strength": "Strength of the one hit", "on.balance": "Balance of the one hit",
	"random": "Everything, at random",
}
const LANE := 3.4
## Seconds until they meet.
const MEETS_IN := 1.0

var kind := "lanes"
## How many pairs there are side by side, what differs between them, and from what to what.
var lanes := 4
var vary := "by_speed"
var least := 4.0
var most := 10.0
## With everything at random: what each lane got, see shuffle().
var drawn: Array[Dictionary] = []
var by := {"height": 188, "weight": 98, "age": 27, "strength": 80, "checking_accuracy": 80, "checking_power": 80, "balance": 75, "defensive_iq": 75, "offensive_iq": 65, "skating": 75, "agility": 75}
var on := {"height": 183, "weight": 86, "age": 25, "strength": 65, "checking_accuracy": 60, "checking_power": 60, "balance": 70, "defensive_iq": 65, "offensive_iq": 72, "skating": 78, "agility": 76}
var by_speed := 6.0
var on_speed := 5.0
var angle := 90.0
var beside := 0.0
## Whether the other one sees it coming: "yes", "no" or "" for his own sense.
var sees := "no"
var seed_number := 1


## Words like "kind=boards by.weight=104 angle=180 seed=7".
func read(words: PackedStringArray) -> void:
	for word in words:
		if not word.contains("="):
			continue
		var key := word.get_slice("=", 0)
		var value := word.get_slice("=", 1)
		if key.begins_with("by.") or key.begins_with("on."):
			(by if key.begins_with("by.") else on)[key.substr(3)] = int(value)
		elif key == "seed":
			seed_number = int(value)
		elif key in ["kind", "sees", "vary"]:
			set(key, value)
		elif key == "lanes":
			lanes = clampi(int(value), 1, 6)
		elif key in ["least", "most"]:
			set(key, float(value))
		elif MEETING.has(key):
			set(key, float(value))


func words() -> String:
	var all: Array[String] = ["kind=" + kind, "seed=%d" % seed_number, "sees=" + sees, "lanes=%d" % lanes, "vary=" + vary, "least=%s" % least, "most=%s" % most]
	for key: String in MEETING:
		all.append("%s=%s" % [key, str(get(key))])
	for key: String in ABOUT:
		all.append("by.%s=%d" % [key, by[key]])
	for key: String in ABOUT:
		all.append("on.%s=%d" % [key, on[key]])
	return " ".join(all)


## Puts it on the ice. The hitter plays for the home team and the other has the puck.
func apply(game: TestGame) -> void:
	if kind == "game":
		return
	if kind == "lanes":
		_in_lanes(game)
		return
	if kind in ["turns", "back"]:
		_in_turns(game)
		return
	var mine := game.sides[0]
	var theirs := game.sides[1]
	var hitter: LiveGame.Man = mine.pairs[0][0]
	var target: LiveGame.Man = theirs.lines[0][0]
	for man: LiveGame.Man in theirs.lines[0]:
		if man.role == "C":
			target = man
	_become(game, hitter, by)
	_become(game, target, on)
	game.is_drill = true
	mine.on.assign([hitter, mine.goalie])
	theirs.on.assign([target, theirs.goalie])
	# The way the other one attacks.
	var up := Vector2(game.dir(1), 0)
	match kind:
		"check", "boards":
			var meet := Vector2.ZERO
			if kind == "boards":
				meet = MatchDirector.inside_rink(Vector2(up.x * 6.0, 99.0), 0.7)
			_run_in(game, hitter, target, meet, up)
		"lines_up":
			target.pos = -up * 5.0
			target.vel = up * on_speed
			hitter.pos = target.pos + up * 7.0 + Vector2(0, 5.0)
			hitter.vel = Vector2(0, -2.0)
			game.tracks = {target: target.vel}
			game.pairs = [[hitter, target]]
			game.sees = sees
		"one_on_one", "two_on_one":
			target.pos = Vector2(up.x * -3.0, -3.0)
			target.vel = up * 6.0
			hitter.pos = target.pos + up * 9.0 + Vector2(0, 2.0)
			hitter.vel = up * 3.5
			if kind == "two_on_one":
				var mate: LiveGame.Man = theirs.lines[0].filter(func(man: LiveGame.Man) -> bool: return man != target)[0]
				mate.pos = target.pos + Vector2(0, 8.0)
				mate.vel = target.vel
				theirs.on.insert(0, mate)
		"breakaway":
			target.pos = up * 4.0
			target.vel = up * 7.0
			hitter.pos = target.pos - up * 5.0
			hitter.vel = up * 6.0
	game.men.assign(mine.on + theirs.on)
	for man in game.men:
		if man.role == "G":
			man.pos = game.net_of(man.side) + Vector2(game.dir(man.side), 0) * 0.8
			man.vel = Vector2.ZERO
			man.facing = Vector2(game.dir(man.side), 0)
		else:
			man.facing = man.vel.normalized() if man.vel.length() > 0.5 else up
		man.want = man.vel
		man.vel_in = man.vel
		man.stick = game._blade(man)
	game.phase = LiveGame.Phase.PLAY
	game._wait = 0.0
	game.puck.launch(Vector3(target.stick.x, 0, target.stick.y), Vector3(target.vel.x, 0, target.vel.y))
	game.puck.trail = PackedVector3Array([game.puck.pos, game.puck.pos])
	game._take(target)


## Both come at the same place at the same moment, in straight lines.
func _run_in(game: TestGame, hitter: LiveGame.Man, target: LiveGame.Man, meet: Vector2, up: Vector2) -> void:
	target.vel = up * on_speed
	hitter.vel = (-up).rotated(-deg_to_rad(angle) * signf(up.x)) * by_speed
	var over := hitter.vel - target.vel
	# Beside the middle of him, as seen along the way they come together.
	var off := over.normalized().orthogonal() * beside
	target.pos = meet - target.vel * MEETS_IN
	hitter.pos = meet + off - hitter.vel * MEETS_IN
	game.tracks = {target: target.vel, hitter: hitter.vel}
	game.pairs = [[hitter, target]]
	game.sees = sees


## What is different in this lane.
func value_in(lane: int) -> float:
	return lerpf(least, most, float(lane) / maxf(lanes - 1, 1.0))


## Other men, other speeds and another way of meeting in every lane. They all come from the same side, or they would get in each other's way.
func shuffle(dice: RandomNumberGenerator) -> void:
	drawn.clear()
	angle = roundf(dice.randf_range(0.0, 180.0))
	sees = "yes" if dice.randf() < 0.25 else "no"
	for i in lanes:
		var lane := {"by": {}, "on": {}, "by_speed": snappedf(dice.randf_range(2.5, 10.0), 0.1), "angle": angle, "beside": snappedf(dice.randf_range(0.0, 0.7), 0.01)}
		for who in ["by", "on"]:
			for key: String in ABOUT:
				lane[who][key] = dice.randi_range(ABOUT[key][1], ABOUT[key][2])
			# A body that goes with the height.
			lane[who]["weight"] = clampi(int(lane[who]["height"]) - 96 + dice.randi_range(-11, 13), ABOUT["weight"][1], ABOUT["weight"][2])
		drawn.append(lane)


## What a lane got, in words.
func drawn_words(lane: int) -> String:
	var it := drawn[lane]
	var men: Array[String] = []
	for who in ["by", "on"]:
		var man: Dictionary = it[who]
		men.append("%d cm %d kg, strength %d, power %d, balance %d" % [man["height"], man["weight"], man["strength"], man["checking_power"], man["balance"]])
	return "%s  HITS  %s  at %.1f m/s, %.2f m off center" % [men[0], men[1], it["by_speed"], it["beside"]]


## Men who stand still in a row, and one who comes at each of them.
func _in_lanes(game: TestGame) -> void:
	var comers: Array = []
	for pair: Array in game.sides[0].pairs:
		comers.append_array(pair)
	var standing: Array = game.sides[1].lines[0] + game.sides[1].lines[1]
	var up := Vector2(game.dir(1), 0)
	game.is_drill = true
	game.in_lanes = true
	game.sees = sees
	game.sides[0].on.assign([game.sides[0].goalie])
	game.sides[1].on.assign([game.sides[1].goalie])
	for i in mini(lanes, mini(comers.size(), standing.size())):
		var hitter: LiveGame.Man = comers[i]
		var target: LiveGame.Man = standing[i]
		var here := {"by": by.duplicate(), "on": on.duplicate(), "by_speed": by_speed, "beside": beside, "angle": angle}
		if vary == "random":
			if drawn.size() < lanes:
				var dice := RandomNumberGenerator.new()
				dice.seed = seed_number
				shuffle(dice)
			here = drawn[i]
		elif vary.contains("."):
			here[vary.get_slice(".", 0)][vary.get_slice(".", 1)] = roundi(value_in(i))
		elif vary != "":
			here[vary] = value_in(i)
		_become(game, hitter, here["by"])
		_become(game, target, here["on"])
		var way := (-up).rotated(-deg_to_rad(here["angle"]) * signf(up.x))
		target.pos = (-up).rotated(-deg_to_rad(angle) * signf(up.x)).orthogonal() * (i - (lanes - 1) * 0.5) * LANE
		target.vel = Vector2.ZERO
		target.facing = up
		hitter.vel = way * here["by_speed"]
		hitter.pos = target.pos + way.orthogonal() * here["beside"] - hitter.vel * MEETS_IN
		hitter.facing = way
		game.tracks[hitter] = hitter.vel
		game.tracks[target] = Vector2.ZERO
		game.pairs.append([hitter, target])
		game.sides[0].on.insert(0, hitter)
		game.sides[1].on.insert(0, target)
	game.men.assign(game.sides[0].on + game.sides[1].on)
	for man in game.men:
		if man.role == "G":
			man.pos = game.net_of(man.side) + Vector2(game.dir(man.side), 0) * 0.8
			man.vel = Vector2.ZERO
		man.want = man.vel
		man.vel_in = man.vel
		man.stick = game._blade(man)
	# The puck lies out of the way.
	game.phase = LiveGame.Phase.PLAY
	game._wait = 0.0
	game.owner = null
	game.puck.launch(Vector3(up.x * 20.0, 0, 11.0), Vector3.ZERO)
	game.puck.trail = PackedVector3Array([game.puck.pos, game.puck.pos])


## Men beside each other who only differ in agility. All are told at the same moment to turn right round, and on the spot a quarter back.
func _in_turns(game: TestGame) -> void:
	var row: Array = game.sides[0].lines[0] + game.sides[0].lines[1]
	var up := Vector2(game.dir(1), 0)
	game.is_drill = true
	game.in_lanes = true
	game.sides[0].on.clear()
	game.sides[1].on.clear()
	for i in mini(lanes, row.size()):
		var man: LiveGame.Man = row[i]
		var about := on.duplicate()
		about["agility"] = roundi(value_in(i))
		_become(game, man, about)
		man.pos = up.orthogonal() * (i - (lanes - 1) * 0.5) * (2.2 if kind == "turns" else 3.0) - (up * 7.0 if kind == "back" else Vector2.ZERO)
		man.vel = up * 6.0 if kind == "back" else Vector2.ZERO
		man.facing = up
		game.turners.append({"man": man, "way": up, "goes": 7.0 if kind == "back" else 0.0, "turns": [[1.0, up.rotated(PI * 0.999)]] if kind == "back" else [[0.8, up.rotated(PI * 0.999)], [2.4, up.orthogonal() * -1.0]], "took": []})
		game.sides[0].on.append(man)
	game.men.assign(game.sides[0].on)
	for man in game.men:
		man.want = man.vel
		man.vel_in = man.vel
		man.stick = game._blade(man)
	game.phase = LiveGame.Phase.PLAY
	game._wait = 0.0
	game.owner = null
	game.puck.launch(Vector3(up.x * 20.0, 0, 11.0), Vector3.ZERO)
	game.puck.trail = PackedVector3Array([game.puck.pos, game.puck.pos])


static func _become(game: TestGame, man: LiveGame.Man, about: Dictionary) -> void:
	var player := man.player
	player.age = about["age"]
	player.form = 0.0
	player.looks["height"] = about["height"]
	player.looks["weight"] = about["weight"]
	for key: String in about:
		if key == "agility":
			continue
		if not key in ["height", "weight", "age"]:
			player.set_rating(key, about[key])
	# Last, because the others move it.
	if about.has("agility"):
		player.stamina_given = about["agility"]
		player.stamina_age = player.age
		player.set_rating("agility", about["agility"])
	# No better or worse night here: only what was asked for.
	var fresh := game._man(player, man.role, man.side)
	fresh.play_at(-fresh.luck, Vector4.ZERO)
	for key in ["skate", "quick", "agile", "hands", "passing", "shooting", "wrist", "slap", "checking", "guard", "reads", "decides", "places", "defends", "calm", "minds_goalie", "body", "shot", "blocks"]:
		man.set(key, fresh.get(key))
	man.usual = PackedFloat32Array([man.skate, man.quick, man.hands, man.passing, man.shooting, man.wrist, man.slap, man.checking, man.guard, man.reads, man.decides, man.places, man.defends, man.agile])


## What came of the hit, or {}: the note of it, whether he went down, and the foul if it was one.
static func outcome(game: LiveGame, by_whom: LiveGame.Man = null) -> Dictionary:
	for i in game.events.size():
		var event := game.events[i]
		if event["what"] != "hit" or by_whom and event["player"] != by_whom.player.id:
			continue
		var found := event.duplicate()
		found["foul"] = ""
		for later in game.events.slice(i):
			if later["what"] == "foul" and later["player"] == event["player"] and later["time"] - event["time"] < 0.5:
				found["foul"] = str(later["foul"]) + ("" if later["called"] else " (missed)")
		return found
	return {}


## What should never happen and did, and how often.
var odd := {}
var tries := 0


func _look_for_odd(pair: Array, came: Dictionary, lane: int) -> void:
	if pair[0] == null:
		return
	var found: Array[String] = []
	for man: LiveGame.Man in pair:
		if not man.pos.is_finite() or not man.vel.is_finite():
			found.append("a man is nowhere")
		elif man.vel.length() > 12.0:
			found.append("a man flies off at over 12 m/s")
	if came.is_empty():
		if pair[1].falls > 0:
			found.append("down without a hit")
		if vary == "random" and drawn[lane]["by_speed"] > HitForce.LEAST + 0.6 and drawn[lane]["beside"] < 0.35:
			found.append("ran right into him and it is no hit")
	else:
		if came["speed"] <= HitForce.LEAST:
			found.append("a nudge counts as a hit")
		if came["contact"] < 0.3 and pair[1].falls > 0:
			found.append("a scrape puts him down")
		if came["force"] > came["speed"] * 2.2:
			found.append("much harder than he came in")
		if came["contact"] > 0.8 and came["speed"] > 7.0 and came["kind"] == "glancing" and sees != "yes":
			found.append("fast and dead on, and he hardly feels it")
	for what in found:
		var key := "lane %d: %s" % [lane + 1, what]
		odd[key] = int(odd.get(key, 0)) + 1


## Tries it many times without showing it, each with other luck, and says in words how it went, for each lane by itself.
func many(home: Team, away: Team, rules: Dictionary, times: int) -> String:
	return in_words(tally(home, away, rules, times, 0), times)


## The sums of many tries, for each lane: so many of them, or as many as there is time for, in milliseconds.
func tally(home: Team, away: Team, rules: Dictionary, times: int, time: int) -> Dictionary:
	var lines := {}
	var began := Time.get_ticks_msec()
	odd.clear()
	tries = 0
	for i in (times if time == 0 else 1000000):
		if time > 0 and Time.get_ticks_msec() - began > time:
			break
		tries += 1
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_number + i
		var game := TestGame.new(home, away, rules, rng)
		apply(game)
		while game.played < (1.8 if kind == "lanes" else 5.0) and not game.is_done():
			game.step()
		for more in 4:
			game.step()
		var pairs: Array = game.pairs if not game.pairs.is_empty() else [[null, null]]
		for lane in pairs.size():
			if not lines.has(lane):
				lines[lane] = {"hits": 0.0, "down": 0.0, "fouls": 0.0, "force": 0.0, "hardest": 0.0, "speed": 0.0, "contact": 0.0, "hurts": 0.0, "bounce": 0.0}
			var sums: Dictionary = lines[lane]
			var came := outcome(game, pairs[lane][0])
			_look_for_odd(pairs[lane], came, lane)
			if came.is_empty():
				continue
			sums["hits"] += 1.0
			sums["down"] += float(pairs[lane][1] != null and pairs[lane][1].falls > 0)
			sums["bounce"] += float(pairs[lane][0] != null and pairs[lane][0].stagger > 0.0)
			sums["fouls"] += float(came["foul"] != "")
			sums["hardest"] = maxf(sums["hardest"], came["force"])
			for key: String in ["force", "speed", "contact", "hurts"]:
				sums[key] += float(came[key])
	return lines


func in_words(lines: Dictionary, times: int) -> String:
	var words: Array[String] = []
	for lane: int in lines:
		var sums: Dictionary = lines[lane]
		var each := maxf(sums["hits"], 1.0)
		var name := ""
		if kind == "lanes":
			name = "%d. %s\n" % [lane + 1, "" if vary == "" else drawn_words(lane) if vary == "random" else "%s %s" % [VARIES[vary], str(snappedf(value_in(lane), 0.01))]]
		words.append("%s%d hits of %d, %d%% down, force %.1f (most %.1f), met at %.1f m/s, %d%% of him, injury %.2f, hitter shaken %d%%, fouls %d" % [
			name, int(sums["hits"]), times, roundi(100.0 * sums["down"] / each), sums["force"] / each, sums["hardest"], sums["speed"] / each, roundi(100.0 * sums["contact"] / each), sums["hurts"] / each, roundi(100.0 * sums["bounce"] / each), int(sums["fouls"])])
	return "\n".join(words)
