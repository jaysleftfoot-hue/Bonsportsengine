class_name GridPlay
extends GridSnap
## One snap of a franchise game, played live by the bodies of the real men. It knows who is who, where the goal lines are and, at the
## end, what it was in the words of GridGame. Every step is kept, so that it can be worked out ahead of time and shown, also again.

## What a play of the book is for the bodies: how far downfield it is meant to go, in metres.
const DEPTHS := {"quick": 4.6, "middle": 10.5, "deep": 24.0, "screen": 1.0, "action": 12.0}
const LATE := 11.0
## What is kept of every man, besides the points of his body, and of the ball.
const OF_MAN: Array[StringName] = [&"pose", &"limp", &"speed", &"facing", &"middle", &"tucks", &"phase", &"hangs", &"hand_to", &"in_both"]
const OF_BALL: Array[StringName] = [&"at", &"turn", &"speed", &"holder", &"how", &"arm", &"grips", &"points", &"laces", &"fingers", &"tailwards", &"raised", &"_turned", &"_off"]
const OF_ALL: Array[StringName] = [&"time", &"tick", &"snapped", &"thrown", &"over", &"_in_snap", &"target", &"spot", &"carrier", &"result", &"_hand_off"]

## The men of the franchise by the number of their body: eleven of the offense, eleven of the defense.
var people: Array[Man] = []
## Yards to the goal line ahead and to his own behind him.
var ahead := 75.0
var back := 25.0
var scored := false
var safety := false
## The defense ran it into the other end zone.
var taken_home := false
## What is no football the game knows, such as a ball nobody gets hold of: then it is played again.
var void_ := false
var film: Array = []
var _brings_down: Man
var _tipped: Man
var _let_go: Man
## Whether somebody knocks the ball out of the runner's arm this time, who had it then, and since when they have hold of him.
var _strips := false
var _had: Man
var _was_pass := false
var _hit_at := -1.0


## The call, from what GridGame.call_it() said, for GridSnap. `wants` is whom the passer looks at first.
static func plan(now: Dictionary, game: GridGame, wants: Man, dice: RandomNumberGenerator) -> Dictionary:
	var side: int = now["side"]
	var ours: Dictionary = game.men[side]
	var theirs: Dictionary = game.men[1 - side]
	var card: Dictionary = now["card"]
	var wide: Array = _some(ours, ["WR", "TE", "HB"], 3)
	var tight: Man = _some(ours, ["TE", "FB", "WR"], 1, wide)[0]
	var runner: Man = _some(ours, ["HB", "FB", "WR"], 1, wide + [tight])[0]
	if wants:
		# He is on the field.
		if wants.place in ["HB", "FB"]: runner = wants
		elif wants.place == "TE": tight = wants
		elif wants.place == "WR" and not wants in wide: wide[dice.randi_range(1, 2)] = wants
	if wide.size() == 3 and dice.randf() < 0.5:
		wide = [wide[1], wide[2], wide[0]]
	var men: Array = []
	for place: String in ["LT", "LG", "C", "RG", "RT"]:
		men.append(_some(ours, [place, "C", "RG", "LG", "RT", "LT"], 1, men)[0])
	men.append_array([tight, _some(ours, ["QB"], 1)[0], runner])
	men.append_array(wide)
	var formation := _formation(str(card.get("formation", "")))
	var guard := defends(now, formation, DefenseBook.of(game.clubs[1 - int(now["side"])])["calls"])
	for place: String in GridCalls.people(guard):
		men.append(_some(theirs, [place] + {"LE": ["RE", "DT"], "RE": ["LE", "DT"], "DT": ["LE", "RE"], "MLB": ["LOLB", "ROLB"], "LOLB": ["ROLB", "MLB"], "ROLB": ["LOLB", "MLB"], "CB": ["FS", "SS"], "SS": ["FS", "CB"], "FS": ["SS", "CB"]}[place], 1, men)[0])
	var kind: String = card["kind"]
	var call := {"people": men, "kind": "run" if now["run"] else ("fake" if kind == "action" else "pass"), "formation": formation, "defense": guard, "down": now["down"], "need": now["need"], "to_go": float(100 - int(now["spot"]))}
	if now["run"]:
		call["gap"] = {"inside": 0.9, "outside": 7.0}.get(kind, 3.6) * (1.0 if dice.randf() < 0.5 else -1.0)
	else:
		var number := men.find(wants) if wants else -1
		call["first"] = number if number in [5, 7, 8, 9, 10] else [8, 9, 10, 5][dice.randi_range(0, 3)]
		call["depth"] = DEPTHS[kind]
	call["surface"] = ground(game.clubs[1], int(now["spot"]))
	return call


## What the defensive coordinator calls out of his own book, as the plan against this club wants it and the down asks for. The same play always gets the
## same call, and the odds know nothing of it, so that a game comes out alike watched or not.
static func defends(now: Dictionary, formation: String, book := {}) -> String:
	var roll := absi(hash([now["clock"], now["spot"], now["down"], now["need"], now["side"], now["score"]])) % 10007 / 10007.0
	var left := fposmod(float(now["clock"]), 1800.0)
	var late: bool = left < 60.0 and int(now["behind"]) >= 0 and int(now["spot"]) < 65
	return GridCalls.pick(roll, GridCalls.situation(now["down"], now["need"], 100 - int(now["spot"])), int(now["alone"]), int(now["comes"]), late, formation in ["spread", "doubles", "trips"], book)


## What the home club plays on. About half of the real ones have grass; a club never changes it.
static func field_of(home: Club) -> String:
	return "grass" if absi((home.id + home.city).hash()) % 100 < 48 else "turf"


## Its field as this play sees it, with the line of scrimmage at 0.
static func ground(home: Club, spot_now: int) -> BseSurface:
	var made := BseSurface.new(field_of(home), 0.0, absi(home.id.hash()) % 100000)
	made.middle = Vector2((50 - spot_now) * 0.9144, 0.0)
	return made


static func _some(from: Dictionary, places: Array, many: int, but := []) -> Array:
	var made: Array = []
	for place: String in places:
		for man: Man in from[place]:
			if made.size() < many and not man in made and not man in but:
				made.append(man)
	return made if not made.is_empty() else [from["QB"][0]]


static func _formation(name: String) -> String:
	for pair: Array in [["Trips", "trips"], ["Bunch", "trips"], ["Twins", "twins"], ["Tight", "tight"], ["Spread", "spread"], ["Empty", "spread"], ["Doubles", "doubles"], ["Shoot", "spread"], ["Gun", "doubles"], ["Pistol", "back behind"]]:
		if pair[0] in name:
			return pair[1]
	return "back behind"


## His ratings by the names the live play uses. `form` is how well this play goes for him, in points.
static func sense(man: Man, place: String, form := 0.0, more := {}) -> Dictionary:
	var r := func(names: Array) -> float:
		var sum := 0.0
		for name: String in names:
			sum += float(man.ratings.get(name, man.overall))
		return clampf(sum / names.size() + form, 20.0, 99.0)
	# Speed is part of the body and has no good or bad days.
	var made := {"Speed": float(man.ratings.get("Speed", 62)), "Acceleration": float(man.ratings.get("Acceleration", 66)), "Strength": float(man.ratings.get("Strength", 65)), "Offensive IQ": r.call(["Awareness"]), "Defensive IQ": r.call(["Awareness", "Play recognition"]), "Play recognition": r.call(["Play recognition"])}
	# How fast he turns and cuts is a gift like his speed.
	if man.ratings.has("Change of direction") or man.ratings.has("Agility"):
		var agile := float(man.ratings.get("Agility", man.ratings.get("Change of direction", 66)))
		made["Change of direction"] = float(man.ratings.get("Change of direction", agile)) * 0.7 + agile * 0.3
	match place:
		"QB":
			made.merge({"Throw power": r.call(["Throw power"]), "Short accuracy": r.call(["Short throw accuracy", "Medium throw accuracy"]), "Deep accuracy": r.call(["Deep throw accuracy"]), "Reading defenses": r.call(["Awareness", "Throw under pressure"])})
		"HB", "WR", "TE":
			made.merge({"Break tackle": r.call(["Break tackle", "Trucking"]) if place == "HB" else 62.0 + form, "Catching": r.call(["Catching"]), "Vision": r.call(["Ball carrier vision"]), "Route running": r.call(["Short route running", "Medium route running"])})
			if place == "TE":
				made.merge({"Run block": r.call(["Run block"]), "Pass block": r.call(["Pass block"])})
		"LT", "LG", "C", "RG", "RT":
			made.merge({"Run block": r.call(["Run block", "Run block power", "Run block finesse"]), "Pass block": r.call(["Pass block", "Pass block power", "Pass block finesse"]), "Footwork": r.call(["Pass block finesse", "Run block finesse"]), "Hand use": r.call(["Pass block power", "Run block power"])})
		_:
			made.merge({"Power moves": r.call(["Power moves"]), "Finesse moves": r.call(["Finesse moves"]), "First step": made["Acceleration"], "Tackling": r.call(["Tackle", "Pursuit"]), "Hit power": r.call(["Hit power"]), "Shed blocks": r.call(["Block shedding"]), "Man coverage": r.call(["Man coverage"]), "Zone coverage": r.call(["Zone coverage"]), "Ball skills": r.call(["Catching", "Zone coverage"])})
	if place in ["LE", "DT", "RE", "LOLB", "MLB", "ROLB"]:
		made.erase("Ball skills")
	for name: String in more:
		if made.has(name):
			made[name] = clampf(float(made[name]) + more[name], 10.0, 99.0)
	return made


## forms: how well this play goes for the offense and for the defense, in points, and for single ratings in `more`.
func _init(seed_used: int, call: Dictionary, spot_now: int, forms := Vector2.ZERO, more := {}) -> void:
	people.assign(call["people"])
	ahead = 100.0 - spot_now
	back = spot_now
	var own := call.duplicate()
	var bodies: Array = [[], []]
	for i in 22:
		var place: String = (OFFENSE[i] if i < 11 else DEFENSE[i - 11])[0]
		bodies[int(i >= 11)].append([people[i].height, people[i].weight, sense(people[i], place, forms.x if i < 11 else forms.y, more)])
	own["men"] = bodies
	_strips = call.get("strips", false)
	super(seed_used, call["kind"], own)


func _after() -> void:
	if _strips and over < 0.0 and ball.holder and ball.holder == carrier and carrier.team == 0:
		_strip()
	super()
	if not snapped:
		return
	if over < 0.0 and ball.holder:
		var along := ball.at.x / 0.9144
		if ball.holder.team == 0 and along >= ahead:
			over = time
			scored = true
			spot = ahead
			_note("touchdown")
			result = "touchdown"
		elif ball.holder.team == 1 and along <= -back:
			taken_home = true
			over = time
			spot = -back
			_note("touchdown the other way")
			result = "intercepted, touchdown"
	if over < 0.0 and time > LATE:
		void_ = true
		over = time
	if over >= 0.0 and over == time:
		safety = not scored and ball.holder != null and ball.holder.team == 0 and spot <= -back
		_who_did_it()


## Hit hard enough, he loses it: the ball springs out of his arm with the speed he had.
func _strip() -> void:
	if crowd.held(carrier) == 0:
		return
	if _hit_at < 0.0:
		_hit_at = time
	if time < _hit_at + 0.12:
		return
	_strips = false
	_had = people[carrier.id]
	_was_pass = thrown
	thrown = false
	var luck := dice.of("strip")
	ball.throw_it(ball.at + carrier.ahead() * 0.12, carrier.speed * 0.7 + Vector3(luck.randf_range(-1.0, 1.5), 1.8, luck.randf_range(-2.2, 2.2)), 90, Vector3(luck.randf(), luck.randf(), luck.randf()) * 9.0)
	_note("%s loses the ball" % carrier.place)


func _note(what: String) -> void:
	super(what)
	if what.ends_with("drops it"):
		var near: GridBody
		for man: GridBody in crowd.men:
			if man.team < 2 and _tried.has(man.id) and (near == null or man.chest().distance_to(ball.at) < near.chest().distance_to(ball.at)):
				near = man
		if near and near.id < 22:
			if near.team == 1: _tipped = people[near.id]
			else: _let_go = people[near.id]


func _who_did_it() -> void:
	if ball.holder == null or ball.holder.id >= 22:
		return
	var nearest := 1.6
	for hold in crowd.holds:
		if hold.on == ball.holder and hold.man.team == 1 - ball.holder.team:
			_brings_down = people[hold.man.id]
			return
	for man: GridBody in crowd.men:
		if man.team == 1 - ball.holder.team and man.middle.distance_to(ball.holder.middle) < nearest:
			nearest = man.middle.distance_to(ball.holder.middle)
			_brings_down = people[man.id]


## How it ended, as GridGame.settle() takes it.
func ending() -> Dictionary:
	var gain := clampi(roundi(spot), -int(back), int(ahead))
	if not scored and gain >= int(ahead):
		gain = int(ahead) - 1
	if not safety and gain <= -int(back):
		gain = 1 - int(back)
	var thrower := people[6]
	var made := {"gain": gain, "thrower": thrower, "lost": false}
	if _brings_down and not scored:
		made["tackler"] = _brings_down
	var holder: Man = people[ball.holder.id] if ball.holder and ball.holder.id < 22 else null
	if result == "incomplete" or holder == null and thrown:
		made.merge({"how": "missed", "gain": 0}, true)
		if _let_go: made["dropped"] = _let_go
		if _tipped: made["defended"] = _tipped
		return made
	if taken_home:
		made["six"] = true
	if recovered >= 0:
		made["lost"] = recovered == 1
	elif holder and ball.holder.team == 1:
		made.erase("tackler")
		made.merge({"how": "stolen", "thief": holder, "lost": true}, true)
		return made
	if _had:
		made["how"] = "caught" if _was_pass else "run"
		made["target" if _was_pass else "carrier"] = _had
	elif thrown:
		made.merge({"how": "caught", "target": people[carrier.id] if carrier and carrier.team == 0 else people[target.id]})
	elif kind != "run" and holder == thrower and gain <= 0:
		made["how"] = "sack"
	else:
		made.merge({"how": "run", "carrier": people[carrier.id] if carrier and carrier.team == 0 else (thrower if holder == thrower else people[7])})
	return made


# --- Keeping it and showing it ---

## Plays it to the whistle and keeps every step. False when it is nothing the game knows, or when `stop` says so.
func play_out(stop := Callable()) -> bool:
	while over < 0.0:
		step()
		film.append(_still())
		if tick % 20 == 0 and stop.is_valid() and stop.call():
			return false
	return not void_


## And on for so many seconds after the whistle.
func go_on(seconds: float) -> void:
	while time < over + seconds:
		step()
		film.append(_still())


func _still() -> Array:
	var men := []
	for man in crowd.men:
		var row := [man.x.duplicate()]
		for name in OF_MAN:
			row.append(_own(man.get(name)))
		men.append(row)
	return [men, OF_BALL.map(func(name: StringName) -> Variant: return _own(ball.get(name))), OF_ALL.map(func(name: StringName) -> Variant: return get(name))]


## Lists are copied, or the next step would write into what was kept.
static func _own(what: Variant) -> Variant:
	return what.duplicate() if typeof(what) >= TYPE_ARRAY else what


## Puts everybody back where he was at that step.
func rewind(to: int) -> void:
	var still: Array = film[clampi(to, 0, film.size() - 1)]
	for i in crowd.men.size():
		var man := crowd.men[i]
		var row: Array = still[0][i]
		man.x = (row[0] as PackedVector3Array).duplicate()
		for k in OF_MAN.size():
			if row[k + 1] != null:
				man.set(OF_MAN[k], _own(row[k + 1]))
	for k in OF_BALL.size():
		ball.set(OF_BALL[k], _own(still[1][k]))
	for k in OF_ALL.size():
		set(OF_ALL[k], still[2][k])
