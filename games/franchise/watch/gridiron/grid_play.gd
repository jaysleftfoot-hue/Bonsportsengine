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
var _all: Array[StringName] = OF_ALL
var _brings_down: Man
var _tipped: Man
var _let_go: Man
## Whether somebody knocks the ball out of the runner's arm this time, who had it then, and since when they have hold of him.
var _strips := false
var _had: Man
var _was_pass := false
var _hit_at := -1.0
## The flag of this play once it has been ruled on (GridFlags), for the referee, and who threw it: when it leaves his hand, from where
## and to where, { at, from, to }.
var flag := {}
var cloth := {}
## A foul before the snap: the ball is never snapped, and this is who moves too early, if anybody does.
var _early := {}
var _jumps: GridBody
var _points: GridBody
## How this quarterback throws and holds the ball.
var throws := GridThrows.new()
## The official who throws it, when he does so at the whistle.
var _thrower: GridBody
const JUMPS_AT := -0.2
const WHISTLE_AFTER := 0.50
## The first steps of somebody who sets off from a low stance.
static var START := BseClip.from_file("res://bse/physics/clips/start_low.json")
## The picture changes from the play to the referee when nobody sees him any more, and he has time to get to an open spot till then.
const STANDS_AT := 2.7
const SIGNALS_AT := 3.3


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
	# With a flag before the snap nobody has called anything yet: -1 is any defense that fits.
	return GridCalls.pick(roll, GridCalls.situation(now["down"], now["need"], 100 - int(now["spot"])), int(now.get("alone", -1)), int(now.get("comes", -1)), late, formation in ["spread", "doubles", "trips"], book)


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
	throws = GridThrows.of(people[6])
	ahead = 100.0 - spot_now
	back = spot_now
	var own := call.duplicate()
	var bodies: Array = [[], []]
	for i in 22:
		var place := _place_of(i)
		bodies[int(i >= 11)].append([people[i].height, people[i].weight, sense(people[i], place, forms.x if i < 11 else forms.y, more)])
	own["men"] = bodies
	_strips = call.get("strips", false)
	super(seed_used, call["kind"], own)
	# Football players are up again quickly.
	for man in crowd.men:
		man.springs = 1.5
	_early = call.get("early", {})
	if _early.is_empty():
		return
	flag = _early
	var guilty: Man = _early.get("man")
	if guilty and not guilty in people:
		# Somebody of the same place who is out there instead.
		for i in 22:
			if (i < 11) == (_early["against"] == "offense") and _place_of(i) == guilty.place:
				guilty = people[i]
				_early["man"] = guilty
				break
	if guilty in people and _early["key"] in ["false start", "neutral zone"]:
		_jumps = crowd.men[people.find(guilty)]
		for man: GridBody in crowd.men:
			if man.team == 1 - _jumps.team and man.place in ["LE", "DT", "RE", "LT", "LG", "RG", "RT"] and (_points == null or man.middle.distance_to(_jumps.middle) < _points.middle.distance_to(_jumps.middle)):
				_points = man


## Before the snap somebody moves who may not, or the clock runs out: the whistle goes and the ball stays where it is.
func step() -> void:
	if all_plant:
		for man in crowd.men:
			if man.limp and man.rises < 0:
				_goes_flat(man)
	# While the play is on everybody wants back into it. After the whistle there is no hurry.
	for man in crowd.men:
		man.hurries = 1.0 if over < 0.0 else 0.5
	if _early.is_empty():
		super()
		return
	tick += 1
	time += STEP
	if over < 0.0:
		man_at("C").hand_to[1] = ball.at + Vector3(0, 0.07, 0)
		_arms_slide()
		if _jumps and time >= JUMPS_AT:
			_sets_off(_jumps, time - JUMPS_AT)
		if time >= JUMPS_AT + WHISTLE_AFTER:
			over = time
			result = _early["name"]
			if _jumps:
				_jumps.clip_ends()
	else:
		_think()
		if _points and not _points.limp and time > over + 0.35 and time < over + 2.3:
			# The one across from him shows everybody who it was.
			var way := _jumps.chest() - _points.x[4]
			_points.pose = "loose"
			_points.want = Vector3.ZERO
			_points.face = atan2(way.x, way.z)
			_points.hand_to[1] = _points.x[4] + way.normalized() * minf(0.62 * _points.size, way.length() - 0.35)
	crowd.tick(STEP, _ball_step)


## Whoever wants to go another way than he runs plants a foot: he brakes the old way and pushes off the new way at the same time, the
## sharper the better he changes direction. Without this he would swing round in a wide arc.
const TURNS_FROM := 0.35
## How far from under himself he sets that foot, in metres for a man of 1.93 m, and how fast it gets there (a tenth of a second is fast).
const PLANTS_OUT := 0.55
const PLANTS_FAST := 12.0
## From this angle on he turns back: he gets rid of his speed before he turns round.
const TURNS_BACK := 1.95
static var plants := true
static var all_plant := true
var _feet := {}


func _think() -> void:
	# A foot is planted for one moment only, so everybody starts from his usual legs.
	for id: int in _feet:
		_firm(crowd.men[id], 0.0)
	super()


func _run_with(man: GridBody) -> void:
	super(man)
	if not plants or result != "caught" and result != "intercepted":
		return
	var to := Vector3(cos(_lane), 0, sin(_lane)) * man.top * WITH_BALL
	var turns := _turns(man, to)
	_firm(man, turns)
	if turns > 0.0:
		man.want = man.want.lerp(to, turns)
		man.face = atan2(man.want.x, man.want.z)
		_plant(man, turns)
		_run_to = _run_to.lerp(_flat(man.speed).move_toward(to, 1.5), turns)


## Everybody without the ball: routes, pursuit, coverage.
func _brakes_first(man: GridBody) -> void:
	_sticks_to_it(man)
	if plants and all_plant and man.team != 2 and man != ball.holder and man.want.length() > 1.0 and man.flies < 0.0:
		var turns := _turns(man, man.want)
		if turns > 0.0:
			_firm(man, turns)
			_plant(man, turns)
			if absf(_flat(man.speed).signed_angle_to(man.want, Vector3.UP)) < TURNS_BACK:
				return
	super(man)


## A defender in coverage who has turned one way stays with that for a moment: he used to change his mind ten times a second and drifted.
const STICKS_FOR := 0.28
var _ways := {}


func _sticks_to_it(man: GridBody) -> void:
	if man.team != 1 or thrown or man.place not in ["CB", "SS", "FS", "LOLB", "ROLB", "MLB"] or man.want.length() < 1.0:
		return
	var way := man.want.normalized()
	var last: Array = _ways.get(man.id, [way, -9.0])
	if way.angle_to(last[0]) < 1.0:
		_ways[man.id] = [way, last[1]]
	elif time - float(last[1]) > STICKS_FOR:
		_ways[man.id] = [way, time]
	else:
		if absf(angle_difference(man.face, atan2(way.x, way.z))) < 0.1:
			man.face = atan2(last[0].x, last[0].z)
		man.want = (last[0] as Vector3) * man.want.length()


## On a short route he runs, too, and brakes for his turn.
func _stem(man: GridBody, turns: float, out_of: float) -> bool:
	var goes_on := super(man, turns, out_of)
	if goes_on and plants and all_plant and turns <= 6.0 and not _brakes.has(man.id):
		man.want = man.want.normalized() * minf(SHORT_STEM, man.top)
	return goes_on


const SHORT_STEM := 6.2


## In the pocket he never stands like a post: small steps up, away from whoever comes, and up past one who comes round the end. And when
## the man who had him has fallen off, he plays on.
var _free_for := 0.0


func _quarterback(qb: GridBody, hb: GridBody) -> void:
	if _covers_up and plants and all_plant:
		_free_for = _free_for + STEP if crowd.held(qb) == 0 and not qb.limp else 0.0
		if _free_for > 0.30:
			_covers_up = false
			_free_for = 0.0
			_note("he is free again")
	super(qb, hb)
	if not plants or not all_plant or kind == "run" or ball.holder != qb or thrown or _wind >= 0.0 or _covers_up or qb.limp or crowd.held(qb) > 0:
		return
	var clock := time if _faked < 0.0 else time - _faked + 0.80
	if clock < 1.70 or kind == "fake" and _faked < 0.0:
		return
	var sees := 2.4 + qb.rating("Offensive IQ") * 0.018
	var near: GridBody
	var ahead_free := 9.0
	for man in crowd.men:
		if man.team == 1 and not man.limp:
			var off := _flat(man.middle - qb.middle)
			if off.x > 0.0 and absf(off.z) < 1.2:
				ahead_free = minf(ahead_free, off.x)
			if off.length() < sees and (near == null or off.length() < _flat(near.middle - qb.middle).length()):
				near = man
	var goes := Vector3(0.45 if clock > 2.1 and ahead_free > 2.5 and qb.middle.x < -4.5 else 0.0, 0, 0)
	if near:
		var from := _flat(qb.middle - near.middle)
		var side := signf(from.z) if absf(from.z) > 0.15 else -signf(qb.middle.z + 0.01)
		if near.middle.x < qb.middle.x + 0.6 and ahead_free > 1.8:
			goes = Vector3(1.9, 0, side * 0.5)
		else:
			goes = Vector3(-0.3, 0, side * 2.0)
	if absf(qb.middle.z + goes.z * 0.5) > 5.0:
		goes.z = 0.0
	if qb.middle.x > -2.0:
		goes.x = minf(goes.x, 0.0)
	if goes.length() < 0.3:
		return
	qb.want = goes
	# His feet go with him.
	qb.foot_to = [Vector3.INF, Vector3.INF]


## How much of a turn it is, from 0 to 1.
func _turns(man: GridBody, to: Vector3) -> float:
	var goes := _flat(man.speed)
	if man.limp or goes.length() < 1.5 or crowd.held(man) > 0:
		return 0.0
	return smoothstep(TURNS_FROM, TURNS_FROM + 0.35, goes.angle_to(_flat(to))) * smoothstep(1.5, 3.0, goes.length())


## The outside foot goes out to where the push needs it, and quickly.
func _plant(man: GridBody, turns: float) -> void:
	var push := (_flat(man.want) - _flat(man.speed)).limit_length(man.cuts) * (PLANTS_OUT * man.size / man.cuts)
	var out := Vector3(-push.x, 0, -push.z).rotated(Vector3.UP, -man._yaw)
	man._feet = man._feet.lerp(Vector2(out.x, out.z), turns * (1.0 - exp(-PLANTS_FAST * STEP)))


func _firm(man: GridBody, turns: float) -> void:
	if not _feet.has(man.id):
		if turns <= 0.0:
			return
		_feet[man.id] = [man.cuts, man.brakes, man.base]
	var sharp := clampf((man.rating("Change of direction", man.rating("Agility", 75.0)) - 50.0) / 49.0, 0.0, 1.0)
	man.cuts = lerpf(_feet[man.id][0], lerpf(7.0, 9.3, sharp), turns)
	man.brakes = lerpf(_feet[man.id][1], lerpf(5.6, 7.6, sharp), turns)
	man.base = lerpf(_feet[man.id][2], PLANTS_OUT * man.size, turns)


func _throwing_arm(qb: GridBody, yaw: float, t: float, into: float, parted: bool) -> void:
	throws.throws(self, qb, yaw, t, into, parted)


var _fore_was := Vector3.INF
var _fore_at := -9.0


func _grips(qb: GridBody, to_him: Vector3, into: float, goes: float) -> void:
	super(qb, to_him, into, throws.rolls(goes))
	# The ball is laid where the forearm is before this step; when the arm whips through, it has turned on by the time he is drawn.
	var fore := (qb.x[8] - qb.x[6]).normalized()
	if _fore_was.is_finite() and time - _fore_at < 0.03 and time > _fore_at:
		var turns := Quaternion(_fore_was, fore)
		var on := Basis(turns.slerp(Quaternion.IDENTITY, 1.0 - into))
		ball.points = on * ball.points
		ball.grips = on * ball.grips
		ball.fingers = on * ball.fingers
		ball.laces = on * ball.laces
	_fore_was = fore
	_fore_at = time


func _holds_high(qb: GridBody) -> void:
	super(qb)
	throws.holds(qb)


func _sets_off(man: GridBody, since: float) -> void:
	var way := PI / 2.0 if man.team == 0 else -PI / 2.0
	man.pose = "ready"
	if man.place == "WR":
		man.pose = "run"
		man.lean = 0.35
		man.low = 0.95
		man.want = Vector3(3.4 * smoothstep(0.0, 0.35, since), 0, 0)
		return
	man.lean = lerpf(man.lean, 0.9, 0.12)
	man.low = lerpf(man.low, 0.82, 0.12)
	# Only his first push and a step: then he hears the whistle.
	man.plays(START, -0.05 + since, way, smoothstep(0.0, 0.10, since), true)
	man.want = man.want.limit_length(2.6)


## The referee with something to say comes to a spot where everybody sees him, and shows it to the stand.
func _after_whistle(man: GridBody) -> void:
	super(man)
	var since := time - over
	if man == _thrower and since < 0.9:
		# Up over his shoulder and out it goes.
		var goes := smoothstep(0.20, 0.50, since)
		man.hand_to[1] = man.x[4] + Basis(Vector3.UP, man._yaw) * Vector3(-0.16, lerpf(0.36, 0.12, goes), lerpf(-0.04, 0.50, goes))
	if shows_points(man) and since > 0.15 and since < 2.9 and not man.limp:
		var up := GridSignals.points(safety, since)
		var under := Vector3(man.hips().x, 0, man.hips().z)
		for i in 2:
			man.hand_to[i] = under + Basis(Vector3.UP, man._yaw) * (up[0][i] * man.size)
			if since > 0.3:
				man.elbow_ways[i] = Basis(Vector3.UP, man._yaw) * (up[1][i] as Vector3).normalized()
		if man.speed.length() < 1.5:
			man.want = Vector3.ZERO
			man.pose = "loose"
	if flag.is_empty() or man.limp:
		return
	if man != official:
		# Everybody leaves him room, and nobody walks through between him and the camera.
		var off := _flat(man.middle - official.middle)
		if since >= STANDS_AT + STEP and since < STANDS_AT + STEP * 2.0 and off.z > -1.5 and off.z < 9.0 and absf(off.x) < 6.0:
			# The picture changes to the referee now: whoever would be in front of him stands behind him.
			man.stand_at(Vector3(official.middle.x + (signf(off.x) if off.x != 0.0 else 1.0) * (2.2 + absf(off.x) * 0.5), 0, official.middle.z - 4.0 - man.id % 7 * 1.3), man._yaw)
			off = _flat(man.middle - official.middle)
		if since > STANDS_AT and (off.length() < 2.8 or off.z > 0.0 and off.z < 7.5 and absf(off.x) < 1.6 + off.z * 0.35):
			man.want = (Vector3(signf(off.x) if absf(off.x) > 0.05 else 1.0, 0, -0.6)).normalized() * 1.6
			man.face = atan2(man.want.x, man.want.z)
		return
	if since < STANDS_AT:
		return
	if since < STANDS_AT + STEP:
		man.stand_at(_open_spot(), 0.0)
	man.want = Vector3.ZERO
	man.face = 0.0
	man.lean = 0.03
	man.low = 1.0
	man.pose = "loose"
	var to := GridSignals.hands(flag["signal"], GridSignals.then_of(flag), since - SIGNALS_AT)
	var from := Vector3(man.hips().x, 0, man.hips().z)
	for i in 2:
		if to[i].is_finite():
			man.hand_to[i] = from + Basis(Vector3.UP, man._yaw) * (to[i] * man.size)
			var elbow := GridSignals.elbow(flag["signal"], GridSignals.then_of(flag), since - SIGNALS_AT, i)
			if elbow.is_finite():
				man.elbow_ways[i] = Basis(Vector3.UP, man._yaw) * elbow.normalized()


## Everybody in stripes but the umpire shows a touchdown or a safety, unless a flag takes it back.
func shows_points(man: GridBody) -> bool:
	return man.team == 2 and man.place != "U" and (scored or taken_home or safety) and not flag.get("voids", false)


## Near the ball, on the side of the cameras, and nobody within an arm's length or two.
func _open_spot() -> Vector3:
	var best := Vector3.ZERO
	var most := -INF
	for k in 24:
		var at := Vector3(spot * 0.9144 + [-1.0, -3.0, 1.0][k % 3], 0, clampf(ball.at.z, -12.0, 8.0) + 6.0 + floorf(k / 3.0) * 0.8)
		var room := 9.0
		for man: GridBody in crowd.men:
			if man != official:
				room = minf(room, _flat(man.middle - at).length())
				# And nobody between him and the camera.
				if man.middle.z > at.z and absf(man.middle.x - at.x) < 1.6 + (man.middle.z - at.z) * 0.35 and man.middle.z < at.z + 7.0:
					room = minf(room, 0.5)
		if minf(room, 2.5) - k * 0.02 > most:
			most = minf(room, 2.5) - k * 0.02
			best = at
	return best


## Who sees it throws his flag: the official nearest to it, towards the spot of the foul. Worked out from the film of the play.
func throw_flag(luck: RandomNumberGenerator) -> void:
	if flag.is_empty() or film.is_empty():
		return
	var ends := film.size() - 1
	var at := ends
	match str(flag["when"]):
		"during": at = mini(roundi((1.0 + luck.randf_range(0.7, 1.7)) * 60.0), ends)
		"punt": at = maxi(ends - roundi(luck.randf_range(0.4, 1.4) * 60.0), 60)
	# Where somebody was then: read, not put back, because the play still goes on from here.
	var then: Array = film[at][0]
	var who := people.find(flag.get("man"))
	var to := _flat(then[who][0][1] if who >= 0 else film[at][1][0])
	var near := officials[0]
	for man in officials:
		if _flat(then[man.id][0][1]).distance_to(to) < _flat(then[near.id][0][1]).distance_to(to):
			near = man
	var hand: Vector3 = then[near.id][0][8]
	if at == ends:
		_thrower = near
		hand += Vector3(0, 0.55, 0)
	# Somewhere on the way to him, in the open, and not further than such a cloth flies.
	var way := to - _flat(hand)
	cloth = {"at": at / 60.0 + (0.38 if at == ends else 0.0), "from": hand, "to": _flat(hand) + way.normalized() * clampf(way.length() - 1.6, 1.2, 9.0), "turn": luck.randf() * TAU}


## Who may have done what, by the signal of the foul and the side, from how the play ended.
func did() -> Dictionary:
	var made := {}
	if _brings_down:
		for what: String in ["mask", "collar", "targeting", "chop"]:
			made[what + " def"] = _brings_down
	if thrown and target:
		made["push off"] = people[target.id]
		var near := _nearest(target, 1)
		if near and near.middle.distance_to(target.middle) < 3.5:
			for what: String in ["push", "wrist", "contact"]:
				made[what + " def"] = people[near.id]
	if thrown:
		var near := _nearest(man_at("QB"), 1)
		if near:
			made["rough def"] = people[near.id]
	return made


## How many yards past the line the pass was meant to come down.
func air() -> int:
	return clampi(roundi(aims.x / 0.9144), 1, 99)


func _place_of(i: int) -> String:
	return (OFFENSE[i] if i < 11 else DEFENSE[i - 11])[0]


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
	return [men, OF_BALL.map(func(name: StringName) -> Variant: return _own(ball.get(name))), _all.map(func(name: StringName) -> Variant: return get(name))]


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
	for k in _all.size():
		set(_all[k], still[2][k])


## How fast a falling man may turn over, in radians a second, as long as his back is no lower than level.
const TURNS_IN_A_FALL := 6.5
## Past level, so that his legs would go over his head.
const TURNS_ON_HIS_HEAD := 0.6


## Somebody who is knocked off his feet lands flat on his back, his front or his side. A real man spreads his arms and arches his back
## against it, so he hardly ever goes head over heels. This takes away only the turning that is too much, and nothing of where he goes.
func _goes_flat(man: BseAthlete) -> void:
	var middle := Vector3.ZERO
	var goes := Vector3.ZERO
	for i in BseAthlete.POINTS:
		middle += man.x[i] * BseAthlete.SHARE[i]
		goes += man.v[i] * BseAthlete.SHARE[i]
	var turns := Vector3.ZERO
	for i in BseAthlete.POINTS:
		turns += (man.x[i] - middle).cross(man.v[i] - goes) * BseAthlete.SHARE[i]
	turns.y = 0.0
	if turns.length_squared() < 0.0001:
		return
	var around := turns.normalized()
	var heavy := 0.0
	for i in BseAthlete.POINTS:
		heavy += (man.x[i] - middle).cross(around).length_squared() * BseAthlete.SHARE[i]
	var fast := turns.length() / maxf(heavy, 0.02)
	var back := (man.x[BseAthlete.BREAST] - (man.x[BseAthlete.HIP_L] + man.x[BseAthlete.HIP_R]) * 0.5).normalized()
	var most := TURNS_IN_A_FALL
	if around.cross(back).y < 0.0:
		most = lerpf(TURNS_IN_A_FALL, TURNS_ON_HIS_HEAD, smoothstep(0.35, -0.25, back.y))
	if fast <= most:
		return
	for i in BseAthlete.POINTS:
		man.v[i] -= around.cross(man.x[i] - middle) * (fast - most)
