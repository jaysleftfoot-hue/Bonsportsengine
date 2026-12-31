class_name AtBat
extends RefCounted
## One pitch and whatever comes of it: nine fielders, a batter and three umpires. Home is at 0, 0; the pitcher is towards +x,
## first base towards +x +z. Nothing about the outcome is chosen beforehand.

const STEP := 1.0 / 60
const BASE := 27.432
const RUBBER := 18.44
const FIRST := Vector3(19.4, 0, 19.4)
const SECOND := Vector3(38.8, 0, 0)
const THIRD := Vector3(19.4, 0, -19.4)
## Where they stand (metres from home, degrees from the middle; right field is positive), and how they are built.
const FIELD: Array = [["P", 0, 0, 75, 215], ["C", 0, 0, 73, 215], ["1B", 32, 36, 75, 226], ["2B", 43, 15, 71, 190], ["3B", 33, -35, 73, 210], ["SS", 45, -14, 73, 194], ["LF", 90, -27, 73, 206], ["CF", 97, 1, 73, 194], ["RF", 89, 27, 74, 212]]
const KNOWS: Array[String] = ["Contact", "Power", "Discipline", "Fielding", "Arm", "Speed", "Hitting IQ", "Fielding IQ"]
const PITCHES := {"four-seam fastball": [0.0, 2260.0, 0.5], "curve": [-7.0, -2500.0, 0.6], "slider": [-4.5, 700.0, -1.3], "changeup": [-4.0, 1700.0, 0.8]}

var crowd := Crowd.new()
var ball := Baseball.new()
var dice: BseStreams
var tick := 0
var time := -0.6
var over := -1.0
var result := ""
var log: Array = []
var checks := false
var worst := {"overlap": 0.0, "what": "", "bone": 0.0, "knee": 0.0, "neck": 0.0, "ball": 0.0, "bat": 0.0}
var batter: Batter
var man_up: Man
var pitcher: Man
var catcher: Man
var gloves := {}
var pitch := ""
var plan := {}
## Who has it, and in which hand: 7 the glove, 8 the bare one.
var holder: Man
var in_hand := 7
var hit := {}
var hit_at := -1.0
var released := -1.0
var facts := {}
var _wants := Vector3.ZERO
var _swings_at := INF
var _path := PackedVector3Array()
var _goes: Man
var _meet_at := Vector3.ZERO
var _meet_time := 0.0
var _covers := {}
var _throws := -1.0
var _to: Man
var _to_base := FIRST
var _faced := -1.0
var _thrown := -1.0
var _free_of := -1.0
var _thrower: Man
var _reach_off := {}
var _safe_at := -1.0
var _out_at := -1.0
var _see := {}


func _init(seed_used := 1) -> void:
	dice = BseStreams.new(seed_used)
	for row: Array in FIELD:
		var man := _new(row[0], row[3], row[4], 1)
		var turn := deg_to_rad(row[2])
		var spot := Vector3(cos(turn), 0, sin(turn)) * float(row[1])
		man.pose = "ready"
		man.lean = 0.55
		man.low = 0.84
		if row[0] == "P":
			spot = Vector3(RUBBER, 0, 0)
			man.lean = 0.10
			man.low = 0.95
			pitcher = man
		elif row[0] == "C":
			spot = Vector3(-1.75, 0, 0)
			man.lean = 0.60
			man.low = 0.60
			catcher = man
		man.stand_at(spot, PI if row[0] == "P" else PI / 2 if row[0] == "C" else atan2(-spot.x, -spot.z))
		var glove := Glove.new(man)
		glove.way = Vector3(-1, 0, 0) if row[0] != "C" else Vector3(1, 0, 0)
		gloves[man.id] = glove
	man_up = _new("Batter", 74, 212, 0)
	batter = Batter.new(man_up)
	batter.ready_up()
	batter.learn()
	crowd.things.append(batter.bat)
	for row: Array in [["Umpire", Vector3(-3.0, 0, -0.45), PI / 2], ["Umpire 1", FIRST + Vector3(4.5, 0, 6.0), -PI * 0.75], ["Umpire 3", THIRD + Vector3(4.5, 0, -6.0), -PI * 0.25]]:
		var man := _new(row[0], 73, 200, 2)
		man.pose = "ready"
		man.lean = 0.45
		man.low = 0.85
		man.stand_at(row[1], row[2])
	batter.bat.men = crowd.men
	holder = pitcher
	in_hand = 7
	_choose()


func _new(place: String, inches: float, pounds: float, team: int) -> Man:
	var its := {}
	for key in KNOWS:
		its[key] = clampf(dice.of("ratings").randfn(76, 8), 45, 99)
	if place == "P":
		for key: String in ["Velocity", "Movement", "Control"]:
			its[key] = clampf(dice.of("ratings").randfn(78, 7), 50, 99)
	var man := crowd.add(Man.new(place, inches, pounds, its))
	man.team = team
	# Sprint speed: 27 feet a second for an ordinary one, 30 for the fastest.
	man.top = 6.3 + man.rating("Speed") * 0.0288
	return man


func man_at(place: String) -> Man:
	for man in crowd.men:
		if man.place == place:
			return man
	return null


func _note(what: String) -> void:
	log.append({"time": time, "what": what})


# --- The pitch ---

func _choose() -> void:
	var luck := dice.of("pitch")
	var draw := luck.randf()
	pitch = "four-seam fastball" if draw < 0.62 else "slider" if draw < 0.78 else "curve" if draw < 0.89 else "changeup"
	var wild := (112.0 - pitcher.rating("Control")) * 0.0040
	_wants = Vector3(0.2, clampf(0.76 + luck.randfn(0, 0.12), 0.5, 1.05) + luck.randfn(0, wild), luck.randf_range(-0.17, 0.17) + luck.randfn(0, wild))


func step() -> void:
	tick += 1
	time += STEP
	_think()
	crowd.tick(STEP, _ball_step)
	_after()


## Where the throwing hand goes: up behind the ear, then over and ahead. `t` runs from the start of the throw.
func _arm(man: Man, t: float, back: float, ahead: float) -> void:
	man.whips = 11.0
	var turn := Basis(Vector3.UP, man._yaw)
	var from := man.x[4]
	if t < back:
		var k := smoothstep(0.0, back, t)
		man.hand_to[1] = from + turn * Vector3(0.05, -0.30, 0.25).lerp(Vector3(-0.32, 0.22, -0.24), k)
	else:
		var k := clampf((t - back) / ahead, 0.0, 1.3)
		man.hand_to[1] = from + turn * Vector3(-0.32, 0.22, -0.24).lerp(Vector3(-0.02, 0.42, 0.45), k)
	man.hand_to[0] = man.chest() + turn * Vector3(0.10, -0.12, 0.28)


func _pitching() -> void:
	var t := time
	pitcher.want = Vector3.ZERO
	if t < -0.12:
		pitcher.face = PI
		pitcher.hand_to[0] = pitcher.chest() + pitcher.facing * Vector3(0.0, -0.05, 0.30)
		pitcher.hand_to[1] = pitcher.chest() + pitcher.facing * Vector3(-0.06, -0.10, 0.27)
		return
	in_hand = 8
	pitcher.want = Vector3(-3.0, 0, 0)
	pitcher.lean = 0.45
	pitcher.low = 0.86
	pitcher.face = -PI / 2 if t > 0.0 else -PI * 0.75 - 0.4
	_arm(pitcher, t + 0.12, 0.30, 0.12)
	if t > 0.31:
		var from := _in(pitcher, 8)
		var its: Array = PITCHES[pitch]
		# A rating of 78 throws 94 mph.
		var fast := (94.0 + (pitcher.rating("Velocity") - 78.0) * 0.28) * 0.44704 + float(its[0])
		var more := 0.75 + pitcher.rating("Movement") * 0.0032
		var how := Baseball.aim(from, _wants, fast, float(its[1]) * more, float(its[2]))
		_let_go(pitcher, from, how["with"], Baseball.whirl(how["with"], float(its[1]) * more, float(its[2])))
		released = time
		facts["release"] = from
		facts["arm"] = pitcher.v[8].length()
		facts["mph"] = fast / 0.44704
		_note("%s, %.0f mph" % [pitch, fast / 0.44704])
		_decide()


func _let_go(man: Man, from: Vector3, with: Vector3, whirl: Vector3) -> void:
	ball.throw_it(from, with, whirl)
	holder = null
	_thrower = man
	_thrown = time


## The batter reads the pitch. How well he reads it and how exactly he times it is Contact and Hitting IQ.
func _decide() -> void:
	var luck := dice.of("batter")
	var tried := Baseball.new()
	tried.throw_it(ball.at, ball.speed, ball.spin)
	var t := 0.0
	var plate := Vector3.INF
	var way := PackedVector3Array()
	while t < 1.0 and tried.at.x > -0.6:
		way.append(tried.at)
		tried.fly(1.0 / 480)
		t += 1.0 / 480
		if not plate.is_finite() and tried.at.x < 0.2:
			plate = tried.at
	facts["plate"] = plate
	var off := (106.0 - man_up.rating("Contact")) * 0.00075
	var eye := (112.0 - man_up.rating("Discipline")) * 0.0022
	var seen := plate + Vector3(0, luck.randfn(0, eye), luck.randfn(0, eye))
	facts["zone"] = absf(plate.z) < 0.253 and plate.y > 0.44 and plate.y < 1.08
	if absf(seen.z) > 0.27 or seen.y < 0.44 or seen.y > 1.10:
		return
	var late := luck.randfn(0, (112.0 - man_up.rating("Hitting IQ")) * 0.00018)
	# He tries to hit it a little under its middle.
	var goal := plate
	var wrong := Vector3(0, luck.randfn(-0.018, off), luck.randfn(0, off))
	batter.part = 0.0
	for round in 5:
		batter.aim_at(goal + wrong)
		for i in way.size():
			if way[i].x < batter.meets.x:
				goal = way[i]
				t = i / 480.0
				break
		# A swing starts when it has to, also between two ticks: he moves as he has practised it for that.
		batter.part = fposmod(time + t - batter.takes + late, STEP)
	batter.aim_at(goal + wrong)
	_swings_at = time + t - batter.takes + late


# --- The ball in every short step ---

func _in(man: Man, hand: int) -> Vector3:
	if hand == 7 and gloves.has(man.id):
		var glove: Glove = gloves[man.id]
		return glove.at + glove.way * 0.03
	return man.x[hand] + (man.x[hand] - man.x[hand - 2]).normalized() * 0.075


func _ball_step(h: float) -> void:
	for id: int in gloves:
		var man := crowd.men[id]
		gloves[id].follow(ball.at if holder != man else man.x[7] + man.facing.z, h, ball.speed - man.speed if holder == null else Vector3.ZERO)
	if holder:
		ball.was = ball.at
		ball.at = _in(holder, in_hand)
		ball.speed = holder.v[in_hand]
		return
	ball.fly(h)
	if batter.bat.held and hit.is_empty() and ball.at.x < 3.0:
		var sweet := batter.bat.spot(Bat.SWEET)
		if ball.at.distance_to(sweet) < facts.get("nearest", [9.0])[0]:
			facts["nearest"] = [ball.at.distance_to(sweet), ball.at - sweet, batter.swings]
		var came := batter.bat.meet(ball, h)
		if came:
			hit = came
			hit_at = time
			_goes = null
			var level := Vector2(ball.speed.x, ball.speed.z).length()
			hit["mph"] = ball.speed.length() * 2.23694
			hit["up"] = rad_to_deg(atan2(ball.speed.y, level))
			hit["aside"] = rad_to_deg(atan2(ball.speed.z, ball.speed.x))
			ball.bounces = 0
			ball.landed = Vector3.INF
			_note("hit at %.0f mph, %.0f degrees up" % [hit["mph"], hit["up"]])
	for id: int in gloves:
		var man := crowd.men[id]
		if man == _thrower and time < _thrown + 0.4:
			continue
		if man.middle.distance_squared_to(ball.at) > 4.0:
			continue
		var how: String = gloves[id].meet(ball, h)
		if how == "in":
			_caught(man)
			return
		elif how != "":
			_note("off the %s of %s's glove" % [how, man.place])
	for man in crowd.men:
		if man == _thrower and time < _thrown + 0.4 or man == man_up and not hit.is_empty() and time < hit_at + 0.3:
			continue
		if ball.meet_man(man, h, 6 if gloves.has(man.id) else -1):
			_note("off %s" % ball.hits[-1])
	ball.ground(h, dirt)
	_fence()


static func dirt(at: Vector3) -> bool:
	var from_home := Vector2(at.x, at.z).length()
	if from_home < 4.0 or Vector2(at.x - RUBBER, at.z).length() < 2.75:
		return true
	# The infield dirt reaches 29 m from the rubber; the grass inside the bases is a square.
	if Vector2(at.x - RUBBER, at.z).length() > 28.96 or at.x < absf(at.z) - 1.0:
		return false
	return absf(at.x - 19.4) + absf(at.z) > 17.4


## The fence is 100 m away down the lines and 122 m in the middle, 2.4 m high.
static func fence(at: Vector3) -> float:
	return lerpf(122.0, 100.0, pow(clampf(absf(atan2(at.z, at.x)) / (PI / 4), 0, 1), 1.4))


func _fence() -> void:
	var from_home := Vector2(ball.at.x, ball.at.z).length()
	if from_home < 90.0 or absf(atan2(ball.at.z, ball.at.x)) > PI / 4:
		return
	if from_home > fence(ball.at) - Baseball.ROUND and Vector2(ball.was.x, ball.was.z).length() <= fence(ball.was):
		if ball.at.y > 2.44:
			if ball.bounces == 0 and over < 0.0:
				result = "home run"
				_note("over the fence")
				over = time
			return
		var out := -Vector3(ball.at.x, 0, ball.at.z).normalized()
		ball.meet(out, Vector3.ZERO, 0.0, 0.35, 0.4)
		ball.at = ball.at + out * (from_home - fence(ball.at) + 0.05)
		_note("off the wall")


func _caught(man: Man) -> void:
	holder = man
	in_hand = 7
	_free_of = time
	_throws = -1.0
	if hit.is_empty():
		var good: bool = facts.get("zone", false)
		_done("ball in the catcher's glove: %s" % ("swinging strike" if batter.swung else "called strike" if good else "ball"))
	elif ball.bounces == 0 and not hit.has("held"):
		hit["held"] = true
		_done("foul tip" if man == catcher else "%s catches it in the air, out" % man.place)
	elif over < 0.0:
		hit["held"] = true
		_note("%s has it" % man.place)
		facts["fielded"] = facts.get("fielded", time)


func _done(what: String) -> void:
	if over < 0.0:
		over = time
		result = what
		_note(what)


# --- What they do ---

func _think() -> void:
	if released < 0.0:
		_pitching()
	elif time > released + 0.12 and _goes != pitcher and holder != pitcher:
		pitcher.want = pitcher.want.move_toward(Vector3.ZERO, 0.3)
		pitcher.whips = 0.0
		pitcher.hand_to = [Vector3.INF, Vector3.INF]
		pitcher.lean = 0.45
	elif released > 0.0 and time <= released + 0.12:
		_arm(pitcher, time + 0.12, 0.30, 0.12)
	_batting()
	# Who is about to take it doesn't change his mind any more.
	var about_to := _goes != null and _meet_time - time < 0.4 and _meet_time > time - 0.1
	if not hit.is_empty() and tick % 6 == 0 and not about_to and holder == null and over < 0.0 and _thrown < hit_at:
		_judge()
	for man in crowd.men:
		# Whoever fell gets up again once he lies still.
		if man.limp and time > man.down_at + 0.4:
			man.get_up()
		if gloves.has(man.id) and not man.limp and (man != pitcher or released > 0.0 and time > released + 0.25):
			_field(man)


func _batting() -> void:
	if not batter.swung and time + STEP >= _swings_at and hit.is_empty() and batter.bat.held:
		# Inside this tick: a tick is 0.6 m of a fastball.
		batter.swing(clampf(time + STEP - _swings_at, 0.0, STEP) - STEP)
		_swings_at = INF
	if batter.bat.held and (batter.swings < 0.42 or hit.is_empty()):
		batter.think()
		return
	if batter.bat.held:
		batter.bat.held = false
		man_up.grips = false
		man_up.whips = 0.0
		man_up.pose = "run"
		man_up.lean = 0.12
		man_up.low = 0.94
		man_up.hand_to = [Vector3.INF, Vector3.INF]
	if man_up.limp or hit.get("foul", false):
		man_up.want = Vector3.ZERO
		return
	var past := FIRST + Vector3(0.3, 0, 0.1) + FIRST.normalized() * (0.0 if _safe_at < 0.0 else 7.0)
	if _safe_at < 0.0:
		_go(man_up, past + FIRST.normalized() * 2.0)
	else:
		_go(man_up, past, 3.0)


static func _flat(way: Vector3) -> Vector3:
	return Vector3(way.x, 0, way.z)


func _go(man: Man, to: Vector3, fast := 99.0, looks: Variant = null) -> void:
	var way := _flat(to - man.middle)
	# Slows down in time, and changes what he is after no faster than feet follow.
	var wish := way.normalized() * minf(minf(fast, man.top), minf(sqrt(2.0 * 3.2 * way.length()), way.length() * 3.0))
	man.want = man.want.move_toward(wish, 11.0 * STEP)
	var see: Vector3 = _flat(looks - man.middle) if looks != null else way
	# At speed he looks where he runs; he only turns to something else once he is slow.
	if looks != null and _flat(man.speed).length() > 1.3:
		see = _flat(man.speed)
	if see.length() > 0.3:
		man.face = atan2(see.x, see.z)


## Where the ball will be, as far as anybody can tell, and who gets there first.
func _judge() -> void:
	var tried := Baseball.new()
	tried.throw_it(ball.at, ball.speed, ball.spin)
	_path = PackedVector3Array([tried.at])
	var lands := -1
	for i in 330:
		for k in 2:
			tried.fly(1.0 / 60)
			tried.ground(1.0 / 60, dirt)
		_path.append(tried.at)
		if lands < 0 and tried.bounces > 0:
			lands = i + 1
	if not hit.has("lands"):
		hit["lands"] = tried.landed
		hit["far"] = Vector2(tried.landed.x, tried.landed.z).length()
	var best := INF
	var since := time - hit_at
	for man in crowd.men:
		if not gloves.has(man.id) or man == catcher and hit["far"] > 14.0:
			continue
		var knows := man.rating("Fielding IQ")
		var react := maxf(0.42 - knows * 0.0028 - since, 0.0)
		var wrong: float = _see.get_or_add(man.id, dice.of("judging").randfn(0, 1)) * (112.0 - knows) * 0.03
		for i in range(1, _path.size()):
			var t := i / 30.0
			var p := _path[i]
			if p.y > 2.3 or t >= best:
				continue
			# From far away he is off by some metres, close by he isn't.
			var far := _flat(p - man.middle).length() + (absf(wrong) * minf(t * 0.3, 1.0) if t > 1.0 else 0.0) - 0.5
			var needs := react + maxf(far, 0.0) / (man.top * 0.93) + (0.45 if far > 1.0 else 0.0)
			if needs < t - (0.0 if man == _goes else 0.12):
				best = t
				_goes = man
				var aside := _flat(p).cross(Vector3.UP).normalized()
				_meet_at = p + aside * (wrong * minf(maxf(t - 0.8, 0.0) * 0.25, 1.0))
				_meet_time = time + t
				break
	if best == INF and _goes == null or best == INF:
		# Nobody cuts it off: whoever is nearest to where it stops.
		var least := INF
		for man in crowd.men:
			if gloves.has(man.id) and man != catcher and _flat(_path[-1] - man.middle).length() < least:
				least = _flat(_path[-1] - man.middle).length()
				_goes = man
		_meet_at = _path[-1]
		_meet_time = time + 11.0
	var out_there: bool = hit["far"] > 48.0 or _goes.place in ["LF", "CF", "RF"]
	_to_base = SECOND if out_there else FIRST
	_covers.clear()
	_covers[(pitcher if _goes.place == "1B" else man_at("1B")).id] = FIRST
	_covers[(man_at("SS") if _goes.place == "2B" or hit["aside"] > 0.0 and _goes.place != "SS" else man_at("2B")).id] = SECOND
	_covers[man_at("3B").id] = THIRD if _goes.place != "3B" else Vector3.INF


func _field(man: Man) -> void:
	if holder == man:
		_with_ball(man)
		return
	var glove: Glove = gloves[man.id]
	man.hand_to = [Vector3.INF, Vector3.INF]
	man.whips = 0.0
	if man == catcher and hit.is_empty():
		man.want = Vector3.ZERO
		man.hand_to[0] = man.chest() + Vector3(0.42, -0.18, 0.0)
		if released > 0.0:
			_reach(man, glove, 0.45)
		return
	if hit.is_empty() or hit.get("foul", false):
		return
	if time < hit_at + 0.42 - man.rating("Fielding IQ") * 0.0028:
		return
	if man == _goes and holder == null and _thrown < hit_at:
		var left := _meet_time - time
		var stands := _meet_at + _flat(ball.speed).limit_length(0.55)
		var far := _flat(stands - man.middle).length()
		var ball_way := _flat(ball.at - man.middle)
		var close := left < 0.75 or ball_way.length() < 2.5
		man.pose = "run" if far > 1.5 else "ready"
		man.lean = 0.12 if far > 1.5 else 0.35
		man.low = 0.94 if far > 1.5 else 0.88
		if ball.speed.length() < 2.0:
			# A ball that lies there he takes in front of him, not from between his feet.
			stands = ball.at - (ball_way.normalized() if ball_way.length() > 0.30 else man.ahead()) * 0.45
		_go(man, stands, maxf(far / maxf(left - 0.45, 0.1), 4.0), ball.at if far < 1.5 else null)
		if _meet_at.y < 0.9 and close and far < 2.2:
			man.lean = lerpf(1.35, 0.5, clampf(_meet_at.y / 0.9, 0, 1))
			man.low = lerpf(0.48, 0.85, clampf(_meet_at.y / 0.9, 0, 1))
			man.pose = "ready"
		_reach(man, glove, 0.6)
	elif _covers.has(man.id) and _covers[man.id].is_finite():
		var bag: Vector3 = _covers[man.id]
		var there := bag - bag.normalized() * 0.35 if bag != SECOND else bag
		man.lean = 0.25
		man.low = 0.90
		_go(man, there, 99.0, ball.at if _flat(there - man.middle).length() < 2.5 else null)
		if _flat(there - man.middle).length() < 2.0:
			man.pose = "ready"
		if _thrown > hit_at and hit_at > 0.0:
			_reach(man, glove, 0.6)
	else:
		_go(man, man.middle, 0.0, ball.at if _flat(man.speed).length() < 1.5 else null)


## The glove goes to where the ball will come past him, if he sees it and his arm is long enough.
func _reach(man: Man, _glove: Glove, soon: float) -> void:
	var tried := Baseball.new()
	tried.throw_it(ball.at, ball.speed, ball.spin)
	var from := man.x[3]
	var arm := man.long[15] + man.long[17] + 0.07
	var least := INF
	var to := Vector3.INF
	var t := 0.0
	while t < soon:
		var goes := _flat(man.speed) * minf(t, 0.2)
		var best_ahead := man.chest() + goes + (from - man.chest()) * 0.5 + man.ahead() * 0.42
		best_ahead.y = clampf(tried.at.y, man.chest().y - 0.55, man.chest().y + 0.45)
		# Between two moments of the prediction the ball goes a long way: the nearest place on that line, not the nearer end.
		var before := tried.at
		tried.fly(1.0 / 60)
		tried.ground(1.0 / 60, dirt)
		var line := tried.at - before
		var place := before + line * clampf((best_ahead - before).dot(line) / maxf(line.length_squared(), 0.000001), 0, 1)
		var off := place.distance_to(best_ahead)
		if off < least:
			least = off
			to = place - goes
		t += 1.0 / 60
	if least > arm + 0.25 or not to.is_finite():
		return
	# He has to see it: nothing is caught behind his back.
	if (to - man.chest()).dot(man.ahead()) < -0.05:
		return
	var sure := (108.0 - man.rating("Fielding")) * 0.0011
	var off: Vector3 = _reach_off.get_or_add([man.id, int(_thrown * 60)], Vector3(dice.of("hands").randfn(0, sure), dice.of("hands").randfn(0, sure), dice.of("hands").randfn(0, sure)))
	var way := to + off - from
	# The glove is 14 cm beyond the wrist, in line with the forearm.
	man.hand_to[0] = from + way.limit_length(arm) - (man.x[7] - man.x[5]).normalized() * Glove.BEYOND


func _with_ball(man: Man) -> void:
	man.lean = 0.2
	man.low = 0.90
	man.pose = "ready"
	if over >= 0.0 or hit.is_empty() or hit.get("foul", false):
		man.want = man.want.move_toward(Vector3.ZERO, 0.25)
		man.whips = 0.0
		in_hand = 7
		man.hand_to = [man.chest() + man.facing * Vector3(0.05, -0.18, 0.32), Vector3.INF]
		return
	if _flat(man.middle - _to_base).length() < 1.6 and _covers.get(man.id, Vector3.INF) == _to_base:
		_go(man, _to_base, 3.0, ball.at + man.facing.z)
		if _on_bag(man, _to_base) and _to_base == FIRST:
			if _out_at < 0.0: _out_at = time
		return
	_to = null
	for id: int in _covers:
		if _covers[id] == _to_base and crowd.men[id] != man:
			_to = crowd.men[id]
	if _to == null or _to.limp:
		return
	var aims := _to_base + Vector3(0, 1.25, 0) + _flat(_to.chest() - _to_base).limit_length(0.8)
	if _flat(_to.middle - _to_base).length() > 7.0:
		aims = _to.chest()
	# Up first, then round, then the throw: turning while he is bent over throws him down.
	if man._low < 0.76:
		man.want = man.want.move_toward(Vector3.ZERO, 0.18)
		man.whips = 0.0
		man.hand_to = [man.chest() + man.facing * Vector3(0.05, -0.18, 0.32), Vector3.INF]
		return
	var way := _flat(aims - man.middle)
	if _throws < 0.0:
		_throws = 0.0
		_faced = -1.0
	_throws += STEP
	man.want = man.want.move_toward(way.normalized() * 2.2, 0.35)
	man.face = atan2(way.x, way.z)
	man.whips = 8.0
	if _faced < 0.0:
		# Glove and hand come together while he turns round. Nobody throws before he faces it.
		var both := man.chest() + man.facing * Vector3(-0.04, -0.12, 0.28)
		man.hand_to = [both, both + man.facing * Vector3(-0.07, 0, 0.02)]
		if _throws > 0.26 and absf(angle_difference(man._yaw, man.face)) < 0.45 and absf(man.facing.z.signed_angle_to(way, Vector3.UP)) < 0.7:
			_faced = _throws
			in_hand = 8
		return
	_arm(man, _throws - _faced, 0.20, 0.11)
	if _throws - _faced > 0.30:
		var luck := dice.of("throws")
		var far := way.length()
		# 85.7 mph on average for a shortstop's hard throws.
		var fast := (86.0 + (man.rating("Arm") - 76.0) * 0.35) * 0.44704 * clampf(0.55 + far / 60.0, 0.55, 1.0)
		var wild := (110.0 - man.rating("Arm") * 0.3 - man.rating("Fielding") * 0.7) * 0.00028
		var to := aims + Vector3(0, luck.randfn(0, wild * far), luck.randfn(0, wild * far))
		var from := _in(man, 8)
		var how := Baseball.aim(from, to, fast, 1700)
		facts["throwing arm"] = man.v[8].length()
		facts["throw"] = fast / 0.44704
		_let_go(man, from, how["with"], Baseball.whirl(how["with"], 1700))
		_note("%s throws to %s, %.0f mph" % [man.place, _to.place, fast / 0.44704])


func _on_bag(man: Man, bag: Vector3) -> bool:
	for i in [13, 14]:
		if _flat(man.x[i] - bag).length() < 0.42 and man.x[i].y < 0.30:
			return true
	return false


# --- What came of it ---

func _after() -> void:
	if checks:
		_check()
	if over >= 0.0:
		return
	if hit.is_empty():
		if released > 0.0 and (ball.at.x < -6.0 or time > released + 2.5):
			_done("past the catcher")
		return
	# Foul: where it is as it passes the bases, or where it stops or is touched before.
	if not hit.get("foul", false) and holder == null and not hit.has("fair"):
		var aside := absf(ball.at.z) - ball.at.x
		if ball.bounces > 0:
			if ball.landed.is_finite() and Vector2(ball.landed.x, ball.landed.z).length() > BASE and ball.bounces == 1:
				hit["fair"] = absf(ball.landed.z) <= ball.landed.x
			elif Vector2(ball.at.x, ball.at.z).length() > BASE or ball.speed.length() < 0.3:
				hit["fair"] = aside <= 0.0
		if hit.get("fair", true) == false:
			hit["foul"] = true
			_done("foul ball")
			return
	if _safe_at < 0.0:
		for i in [13, 14]:
			if _flat(man_up.x[i] - FIRST).length() < 0.40:
				_safe_at = time
				facts["home to first"] = time - hit_at
	if _to_base == FIRST:
		if _out_at >= 0.0 and (_safe_at < 0.0 or _out_at < _safe_at):
			_done("out at first" + (", by %.2f s" % (_safe_at - _out_at) if _safe_at > 0.0 else ""))
		elif _safe_at >= 0.0:
			_done("safe at first")
	elif holder and _flat(holder.middle - SECOND).length() < 3.0 and _safe_at > 0.0:
		_done("single, held at first by the throw")
	# As long as somebody has the ball or it is on its way, the play goes on.
	if time > hit_at + (20.0 if holder or ball.speed.length() > 4.0 else 14.0):
		_done("nobody finishes the play")


func _check() -> void:
	if tick % 2 == 0:
		var now := crowd.deepest()
		if now["deep"] > worst["overlap"]:
			worst["overlap"] = now["deep"]
			worst["what"] = now["what"]
	for man in crowd.men:
		worst["bone"] = maxf(worst["bone"], man.strain())
		worst["knee"] = maxf(worst["knee"], man.wrong_knee())
		worst["neck"] = maxf(worst["neck"], man.neck())
		if holder == null and man.middle.distance_squared_to(ball.at) < 4.0:
			for part in Man.THICK.size():
				var deep := man.thick[part] + Baseball.ROUND - BseSolid.gap(ball.at, man.x[Man.PARTS[part * 2]], man.x[Man.PARTS[part * 2 + 1]])
				if deep > worst["ball"] and not (gloves.has(man.id) and part == 6):
					worst["ball"] = deep
		var deep := batter.bat.deep_in(man)
		if deep > worst["bat"]:
			worst["bat"] = deep
			worst["bat what"] = man.place + " " + batter.bat.where
