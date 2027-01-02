class_name PlayPlan
extends RefCounted
## One pitch and all that comes of it. The game engine has decided what happens; this looks for a real ball flight, real chases
## by these fielders and real throws that end that way, and writes down where everybody is at every moment. The ball crosses
## the plate at 0.

const BASES: Array[Vector3] = [Vector3(0, 0, 0), Vector3(19.075, 0, -19.398), Vector3(0, 0, -38.79), Vector3(-19.075, 0, -19.398), Vector3(0, 0, 0)]
## Where they play, in feet.
const SPOTS := {"P": Vector2(0, 60.5), "C": Vector2(0, -5.4), "1B": Vector2(72, 94), "2B": Vector2(38, 138), "SS": Vector2(-38, 140), "3B": Vector2(-72, 100), "LF": Vector2(-135, 265), "CF": Vector2(0, 318), "RF": Vector2(135, 265)}
const FAR := ["LF", "CF", "RF"]
const NEAR := ["1B", "2B", "SS", "3B"]
const RUBBER := Vector3(0, 0.254, -18.44)
## Pitches: how fast next to his best, spin, its lean, how often.
const PITCHES := {"Fastball": [0.985, 2300.0, 0.35, 0.50], "Sinker": [0.96, 2000.0, 1.15, 0.14], "Slider": [0.89, 1500.0, -1.75, 0.18], "Curveball": [0.82, -2400.0, 0.35, 0.09], "Changeup": [0.88, 1500.0, 0.95, 0.09]}

## This long after the release a thrower stands where his step took him.
const HOP := 0.34

var rng := RandomNumberGenerator.new()
## Tracks and the men they belong to: positions, "B", "R1" to "R3", "U0" to "U3".
var men := {}
var who := {}
## The ball: { at, points } in the air, { at, by, how } in somebody's glove or hand.
var ball: Array[Dictionary] = []
var starts := -3.2
var ends := 2.2
var step := {}
var pitch := {}
## "take", "swing", "foul", "contact", "bunt".
var does := "take"
var left := false
var kind := ""
## What the camera needs: when it is decided and where.
## From here on the runner is what matters, not the ball.
var runner_from := INF
var moment := 0.0
var spot := Vector3.ZERO
var gone := false
var tries := 0
## Whoever got to the ball first dived for it.
var dived := false
## Who that was, when and where. INF when nobody did.
var first_by := ""
var first_at := INF
var first_spot := Vector3.ZERO
var close_call := false
## When they walk off, because that was the third out.
var leave_at := INF
## Where the ball meets the bat, as the batter's body has it.
var meets := Vector3(0, 0.80, -0.45)
var bat_at := Vector3(-0.8, 0, 0.12)
## Where this pitcher lets go of the ball. INF for a usual one.
var lets_go := Vector3.INF


static func rate(man: Man, name: String) -> float:
	return float(man.ratings.get(name, 50.0)) if man else 50.0


static func legs(man: Man) -> float:
	return 6.95 + rate(man, "Speed") / 99.0 * 2.0


func _throws(key: String) -> float:
	var man: Man = who.get(key)
	if key == "P":
		return 34.0
	return (34.0 if key in FAR else (35.0 if key == "C" else 31.0)) + rate(man, "Arm strength") / 99.0 * (9.0 if key in FAR else 8.0)


static func flat(spot: Vector3) -> Vector3:
	return Vector3(spot.x, 0, spot.z)


## Everybody at his place. fielders by position; on as the engine has it.
func set_up(new_step: Dictionary, fielders: Dictionary, batter: Man, on: Array, seed_value: int) -> void:
	step = new_step
	rng.seed = seed_value
	kind = step.get("kind", "")
	left = step.get("stands", "R") == "L"
	var middle := Vector3(0, 0, -12)
	for key: String in SPOTS:
		var at := SPOTS[key] as Vector2
		if key in FAR or key in NEAR:
			at += Vector2(rng.randf_range(-6, 6), rng.randf_range(-5, 5)) + Vector2(5 if left else -5, 0)
		if key == "1B" and on[0] != null and on[1] == null:
			at = Vector2(60.5, 67)
		elif key in ["2B", "SS"] and on[0] != null and int(step.get("outs", 0)) < 2:
			at = Vector2(at.x * 0.86, at.y - 6)
		who[key] = fielders.get(key)
		men[key] = ManTrack.new(RUBBER if key == "P" else FieldPlan.at(at), {"P": "set", "C": "crouch"}.get(key, "deep" if key in FAR else "field"), Vector3.ZERO)
	who["B"] = batter
	men["B"] = ManTrack.new(bat_at, "bat", Vector3(0, 0, bat_at.z))
	for k in 3:
		if on[k] == null:
			continue
		var key := "R%d" % (k + 1)
		who[key] = on[k]
		var way := (BASES[k + 2] - BASES[k + 1]).normalized()
		men[key] = ManTrack.new(BASES[k + 1] + way * [3.4, 4.0, 2.8][k], "lead", RUBBER)
	men["U0"] = ManTrack.new(Vector3(-0.35 if not left else 0.35, 0, 2.55), "mask", Vector3(0, 0, -5))
	men["U1"] = ManTrack.new(BASES[1] + Vector3(4.2, 0, -3.4), "knees", Vector3(0, 0, -6))
	men["U2"] = ManTrack.new(Vector3(-5.0, 0, -43.0), "knees", Vector3(0, 0, -6))
	men["U3"] = ManTrack.new(BASES[3] + Vector3(-4.2, 0, -3.4), "knees", Vector3(0, 0, -6))


## The pitch. what: "strike" (looks), "miss" (swings), "ball", "foul", "contact", "bunt", "wild".
func throw_pitch(what: String) -> void:
	var arm: Man = who["P"]
	var lefty := arm != null and arm.hand == "L"
	var names := PITCHES.keys()
	var weights := PackedFloat32Array()
	for name: String in names:
		weights.append(PITCHES[name][3] * (1.0 + (rate(arm, "Break") - 60.0) / 90.0 if name in ["Slider", "Curveball"] else 1.0))
	var name: String = names[rng.rand_weighted(weights)]
	var row: Array = PITCHES[name]
	var mph := (83.0 + rate(arm, "Velocity") / 99.0 * 16.0) * float(row[0]) + rng.randf_range(-1.0, 1.0)
	var hand := 1.0 if lefty else -1.0
	var from := lets_go if lets_go.is_finite() else Vector3(hand * 0.52, 1.86, -16.55)
	var to := Vector3.ZERO
	match what:
		"strike", "miss", "foul":
			to = Vector3(rng.randf_range(-0.22, 0.22), rng.randf_range(0.55, 1.0), 0)
			if what == "miss" and rng.randf() < 0.5:
				to = Vector3(rng.randf_range(-0.36, 0.36), rng.randf_range(0.38, 0.55), 0)
		"ball":
			to = [Vector3(rng.randf_range(0.36, 0.62) * (1 if rng.randf() < 0.5 else -1), rng.randf_range(0.45, 1.1), 0), Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(0.22, 0.36), 0), Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(1.28, 1.5), 0)][rng.randi() % 3]
		"wild":
			to = Vector3(rng.randf_range(0.30, 0.62) * (1 if rng.randf() < 0.5 else -1), 0.05, -0.15)
	does = {"strike": "take", "miss": "swing", "ball": "take", "foul": "foul", "contact": "contact", "bunt": "bunt", "wild": "take"}[what]
	if does in ["contact", "bunt", "foul"]:
		to = Vector3(rng.randf_range(-0.10, 0.10), meets.y + rng.randf_range(-0.10, 0.14), meets.z)
	# Taken balls go on into the glove, so the way is aimed at the glove behind the plate.
	var glove := _gloved(Vector3(to.x * 1.10, maxf(to.y - 0.10, 0.16), 0))
	var ends_at := glove if does in ["take", "swing"] and what != "wild" else to
	var way := BallFlight.thrown(from, ends_at, mph * 0.44704, absf(row[1]), (float(row[2]) * -hand) + (PI if float(row[1]) < 0 else 0.0))
	var time: float = way["time"]
	var over := time * ((from.z - to.z) / (from.z - ends_at.z)) if does in ["take", "swing"] and what != "wild" else time
	pitch = {"name": name, "mph": mph, "to": to, "what": what, "from": -over}
	starts = -over - 2.6
	men["P"].act(-over, "pitch", {"hard": clampf(mph / 91.0, 0.8, 1.15)})
	if not (men.has("R1") or men.has("R2") or men.has("R3")):
		# Nobody to hold on: he takes his time.
		men["P"].acts[-1]["as"] = "windup"
		men["P"].stand(-over - 90.0, "address")
	men["P"].hop(-over + HOP, BallMoves.TRAVEL["pitch"])
	men["P"].face(-over + 0.6, Vector3.INF)
	men["P"].stand(-over + 0.8, "field")
	ball.append({"at": starts, "by": "P", "how": "hand"})
	ball.append({"at": -over, "points": way["points"], "rpm": absf(row[1]), "side": (float(row[2]) * -hand) + (PI if float(row[1]) < 0 else 0.0)})
	for key: String in NEAR + FAR:
		men[key].stand(-over - 1.2, "field" if key in NEAR else "deep")
		men[key].act(-0.06 + _luck(key) * 0.08, "ready", {"as": "ready" if key in NEAR else "ready_deep"})
	if does in ["take", "swing"] and what != "wild":
		var caught := time - over
		# For one at his ankles he goes down on his knees as well, to have his chest behind it.
		men["C"].act(caught, "block" if glove.y < 0.27 else "", {"glove": glove, "from": Vector3(0, 0, -1)})
		ball.append({"at": caught, "by": "C", "how": "glove"})
		moment = caught
		spot = Vector3(0, 1, 0)
	if does == "take":
		men["B"].act(0.0, "take")
	elif does in ["swing", "foul", "contact"]:
		men["B"].act(0.0, "swing", {"meets": to if does != "swing" else Vector3.INF, "hard": 0.92 + rate(who["B"], "Power vs L" if lefty else "Power vs R") / 99.0 * 0.16})
		if does != "contact":
			men["B"].act(0.90, "regrip")
	else:
		men["B"].act(0.0, "bunt", {"meets": to})


## Where the catcher takes a pitch that comes by there: as far out in front of him as his arm goes without the rest of him.
func _gloved(by: Vector3) -> Vector3:
	var home: Vector3 = men["C"].home
	var side := 1.0 if who["C"] != null and who["C"].hand == "L" else -1.0
	var wide := maxf(absf(by.x - home.x - side * 0.20) - 0.24, 0.0)
	var far := sqrt(maxf(0.27 - wide * wide - pow(maxf(absf(by.y - 0.86) - 0.10, 0.0), 2.0), 0.03))
	return Vector3(by.x, by.y, home.z - 0.02 - far - 0.10)


## A pitch nobody puts in play. last: it ends the time at bat.
func only_pitch(what: String, last := false) -> void:
	throw_pitch(what)
	ends = 1.5
	if what == "foul":
		_foul()
		return
	if what in ["strike", "miss"]:
		men["U0"].act(0.75, "strike")
		if last:
			ends = 3.0
			men["B"].stand(0.9, "carry")
			men["B"].go(1.5, PackedVector3Array([Vector3(men["B"].home.x * 3.0, 0, 4.0)]), 1.5)
			if int(step.get("outs_after", 0)) >= 3:
				_leave(1.3)
	elif last:
		_walk()


func _walk() -> void:
	ends = 4.2
	men["B"].stand(0.9, "carry")
	men["B"].go(1.1, PackedVector3Array([Vector3(1.4, 0, -1.4), BASES[1]]), 3.4)
	var forced := true
	for k in 3:
		var key := "R%d" % (k + 1)
		forced = forced and men.has(key)
		if forced:
			men[key].stand(1.0, "stand")
			men[key].go(1.3, PackedVector3Array([BASES[k + 2]]), 3.2)


func _foul() -> void:
	var from: Vector3 = pitch["to"]
	var turn := deg_to_rad(rng.randf_range(54, 80) * (1 if rng.randf() < 0.5 else -1))
	var up := deg_to_rad(rng.randf_range(12, 58))
	var fast := rng.randf_range(26, 40)
	var way := Vector3(sin(turn) * cos(up), sin(up), -cos(turn) * cos(up))
	var path := BallFlight.hit(from, way * fast, BallFlight.whirl(way, 2200), 3.4)
	ball.append({"at": 0.0, "points": path["points"], "hit": true})
	spot = path["points"][-1]
	moment = 0.6
	ends = 2.4


## The ball got away from the catcher and everybody moves up.
func wild_one() -> void:
	throw_pitch("wild")
	var from: Vector3 = pitch["to"]
	var side := signf(from.x)
	# Out of the dirt against his chest, and off it to the side.
	var chest := Vector3(from.x * 1.08, 0.46, men["C"].home.z - 0.27)
	var till := 0.066
	ball.append({"at": 0.0, "points": BallFlight.hit(from, (chest - from) / till + Vector3(0, BallFlight.G * till * 0.5, 0), Vector3.ZERO, till + 0.05)["points"]})
	var path := BallFlight.hit(chest, Vector3(side * 5.6, 2.8, 2.4), Vector3.ZERO, 1.5)
	ball.append({"at": till, "points": path["points"]})
	# He sees early where it goes, and slides over on his knees.
	men["C"].asides.append([-0.36, -0.02, 90.0, 91.0, Vector3(chest.x, 0, 0)])
	men["C"].act(till, "block")
	var there: Vector3 = path["points"][-1]
	men["C"].stand(0.3, "field")
	var got: float = men["C"].go(0.62, PackedVector3Array([flat(there) + Vector3(0, 0, 0.5)]), 6.5)
	got = maxf(got, 1.6)
	men["C"].face(0.5, there)
	men["C"].act(got, "ground", {"glove": there, "from": Vector3(0, 0.6, -1)})
	ball.append({"at": got, "by": "C", "how": "glove"})
	men["C"].face(got + 0.4, Vector3(0, 0, -5))
	men["P"].go(0.5, PackedVector3Array([Vector3(0.8, 0, -1.2)]), 6.5)
	for k in 3:
		var key := "R%d" % (k + 1)
		if men.has(key):
			men[key].go(0.35, PackedVector3Array([BASES[k + 2]]), legs(who[key]) * 0.93)
	men["B"].stand(0.6, "carry")
	men["B"].go(0.6, PackedVector3Array([Vector3(signf(men["B"].home.x) * 3.2, 0, 1.0)]), 2.5)
	moment = got
	spot = Vector3(0, 0, 1.5)
	ends = got + 1.8


## A thief on the way to second, on a pitch the batter takes.
func steal(safe: bool) -> void:
	throw_pitch("ball" if rng.randf() < 0.5 else "strike")
	var key := "R1"
	var off: float = float(pitch["from"]) - 0.55
	var fast := legs(who[key])
	var base := BASES[2]
	var way := (base - BASES[1]).normalized()
	var got: float = men[key].slide(off, PackedVector3Array([base - way * SHORT]), fast, _style(key, 0.42, 0.25))
	var cover := "SS" if left else "2B"
	men[cover].go(0.1, PackedVector3Array([base]), 7.6)
	# The throw comes just too late, or just in time.
	var there := got + (rng.randf_range(0.10, 0.28) if safe else rng.randf_range(-0.30, -0.12))
	var from := Vector3(-0.4, 1.8, -0.2)
	var fly := from.distance_to(base) / (_throws("C") * 0.94)
	var leaves := maxf(there - fly, moment + 0.62)
	men["C"].stand(moment + 0.1, "field")
	men["C"].face(moment, base)
	_throw_at("C", leaves, cover, _take(cover, 2, from, "tag"), "tag", key)
	# The batter steps back out of the way of the throw.
	men["B"].asides.append([leaves - 0.95, leaves - 0.30, ends + 90.0, ends + 91.0, Vector3(signf(men["B"].home.x) * 0.45, 0, 0)])
	men["U2"].act(ball[-1]["at"] + 0.55, "safe" if safe else "out")
	men["U2"].face(0.0, base)
	moment = ball[-1]["at"]
	spot = base
	close_call = true
	ends = moment + 2.6


func _leave(time: float) -> void:
	for key: String in SPOTS:
		if key != "C" and (men[key].legs.is_empty() or men[key].legs[-1]["to"] < time):
			men[key].stand(time, "stand")
			men[key].go(time + rng.randf_range(0.0, 0.5), PackedVector3Array([Vector3(26, 0, 6)]), 3.4)


## From first base into the field. A runner touches the other side of the bag.
const INNER := Vector3(-0.7071, 0, -0.7071)


## How high the bag is under this place: nothing away from one.
static func bag_high(at: Vector3) -> float:
	for k in [1, 2, 3]:
		var x := absf(at.x - BASES[k].x)
		var z := absf(at.z - BASES[k].z)
		if x + z < 0.50:
			# Its sides run along the lines, so across the axes of the world.
			return 0.067 * (1.0 - smoothstep(0.21, 0.30, maxf(absf(at.x - BASES[k].x + at.z - BASES[k].z), absf(at.x - BASES[k].x - at.z + BASES[k].z)) * 0.7071))
	return 0.0


## Where a foot by this place touches the nearest bag: on its edge.
static func on_bag(near: Vector3) -> Vector3:
	var bag := BASES[1]
	for k in [2, 3]:
		if near.distance_squared_to(BASES[k]) < near.distance_squared_to(bag):
			bag = BASES[k]
	var off := near - bag
	var x := clampf((off.x + off.z) * 0.7071, -0.17, 0.17)
	var z := clampf((off.x - off.z) * 0.7071, -0.17, 0.17)
	return bag + Vector3(x + z, 0, x - z) * 0.7071
## How far the middles of two men stay from each other, how near a runner comes to one who has the bag, and who never minds: the catcher and the umpire behind him, and who bats.
const APART := 0.95
const RUNS_BY := 0.85
const AT_BAG := 0.58
const SLIDES_BY := 0.50
## Where a runner's hips end when his foot is on the bag after a slide.
const SHORT := 0.66


## Nobody walks through anybody. Who has less to do steps aside in time and comes back.
func keep_apart() -> void:
	var keys := men.keys()
	for go in 6:
		var moved := false
		for a in keys.size():
			for b in range(a + 1, keys.size()):
				if _part(keys[a], keys[b]):
					moved = true
		if not moved:
			break
	for key: String in keys:
		if key in SPOTS:
			_makes_room(men[key])


## From his middle to a ball he catches before him.
const ARM_ROOM := 0.47


## A throw that comes to his belt or chest is caught before him: who was pushed too near to it steps back.
func _makes_room(track: ManTrack) -> void:
	for act in track.acts:
		if act["move"] != "catch" or not act.has("glove"):
			continue
		var glove: Vector3 = act["glove"]
		var time: float = act["at"]
		var stands := track.place(time)
		var off := flat(glove - stands)
		var comes := flat(act["from"]).normalized()
		if glove.y - stands.y < 0.4 or glove.y - stands.y > 1.5 or off.length() > ARM_ROOM - 0.02:
			continue
		# So far back along the way of the ball that it is an arm away.
		var along := off.dot(comes)
		var aside := (off - comes * along).length()
		var back := sqrt(maxf(ARM_ROOM * ARM_ROOM - aside * aside, 0.0)) - along
		track.asides.append([time - 0.60, time - 0.08, time + 0.45, time + 1.05, comes * -back])


func _part(a: String, b: String) -> bool:
	var one: ManTrack = men[a]
	var two: ManTrack = men[b]
	var pair := [a, b]
	if "U0" in pair and "C" in pair and one.legs.is_empty() and two.legs.is_empty() or one.legs.is_empty() and two.legs.is_empty():
		return false
	var runs := a in ["B", "R1", "R2", "R3"] or b in ["B", "R1", "R2", "R3"]
	var need := RUNS_BY if runs else APART
	var at_bag := SLIDES_BY if runs and (two if a in SPOTS else one).acts.any(func(act: Dictionary) -> bool: return str(act["move"]).begins_with("slide")) else AT_BAG
	var bags := [] if not runs else (one if a in SPOTS else two).acts.filter(func(act: Dictionary) -> bool: return act["move"] in ["catch", "stretch", "tag"])
	var from := INF
	var to := 0.0
	var least := INF
	var worst := 0.0
	var time := starts
	while time < ends + 0.3:
		var off := one.place(time) - two.place(time)
		off.y = 0.0
		var far := off.length()
		if runs:
			need = at_bag if bags.any(func(act: Dictionary) -> bool: return absf(time - float(act["at"])) < 1.2) else RUNS_BY
		if far < need - 0.01 and one.gone > time and two.gone > time:
			from = minf(from, time)
			to = time
			if far < least:
				least = far
				worst = time
		elif from < INF:
			break
		# Nobody comes nearer faster than this.
		time += clampf((far - need) / 17.0, 0.04, 0.8)
	if from == INF:
		return false
	var yields := b if _busy(a, worst) >= _busy(b, worst) else a
	var other := a if yields == b else b
	var track: ManTrack = men[yields]
	var off := track.place(worst) - (men[other] as ManTrack).place(worst)
	var goes := (men[other] as ManTrack).pace(worst) - track.pace(worst)
	off.y = 0.0
	goes.y = 0.0
	# Out of the way of the other: to the side he is on already.
	var side := off
	if goes.length() > 0.8:
		var along := goes.normalized()
		side = off - along * off.dot(along)
		if side.length() < 0.03:
			side = Vector3(-along.z, 0, along.x) * (1.0 if off.x * -along.z + off.z * along.x >= 0.0 else -1.0)
	if side.length() < 0.01:
		side = Vector3.RIGHT
	side = side.normalized()
	# As far as it takes to have the distance at the closest moment.
	var now := off.dot(side)
	var rest := off - side * now
	var step := sqrt(maxf(need * need - rest.length_squared(), 0.0)) - now + 0.03
	step = clampf(step, 0.03, 1.1)
	var takes := 0.35 + step * 0.65
	# He is there a little before and stays a little longer, also when they only pass each other.
	track.asides.append([from - takes - 0.04, from - 0.02, to + 0.06, to + takes + 0.26, side * step])
	return true


## A number from 0 to 1 that is always the same for this man at this pitch. No dice of the play are thrown for it.
func _luck(key: String) -> float:
	var man: Man = who.get(key)
	return float(absi(hash([man.id if man else 0, key, int(float(pitch.get("from", 0.0)) * 1000.0)])) % 1000) / 1000.0


## How long he takes to see where it goes and set off: quick ones first, and never all at once.
func _off(key: String) -> float:
	return 0.20 + (99.0 - rate(who.get(key), "Reaction")) / 99.0 * 0.26 + 0.12 * _luck(key)


## Who steps on second base in a double play, and when.
var turner := ""
var turned := 0.0


## How much it matters that he stays on his way at that moment.
func _busy(key: String, time: float) -> int:
	if key.begins_with("U"):
		return 0
	var track: ManTrack = men[key]
	if key == turner and absf(time - turned) < 0.7:
		# His foot belongs on the bag: who slides in goes beside him.
		return 6
	for act in track.acts:
		if act["move"] == "stretch" and absf(time - float(act["at"])) < 0.9:
			# His foot is on the bag as well: the runner goes by outside.
			return 6
		if time > float(act["at"]) - 0.9 and time < float(act["at"]) + 0.5:
			return 4 if key in SPOTS else 5
	if key == "C" and time < 0.6 or key == "B" and time < 0.6:
		return 6
	if key in SPOTS:
		return 2
	return 3


## Where a man waits at a bag for a throw from there, and where his glove takes it: with a foot on the bag, or beside the way
## of a runner whom he has to tag. He goes there instead of where he was going.
func _take(key: String, base: int, from: Vector3, move: String) -> Vector3:
	var bag := BASES[base]
	var way := flat(from - bag).normalized()
	var at := bag + way * 0.12
	var reach := way * 0.62 + Vector3(0, 1.36, 0)
	if move == "catch" and _stood_on(base):
		# A runner has the bag already: he takes it a step in front of it.
		at = bag + way * 0.98
	elif move == "turn":
		# He throws on to first from beside the way of the runner.
		at = bag + Vector3(-0.7071, 0, 0.7071) * 0.12
	elif move == "tag":
		var along := (bag - BASES[base - 1]).normalized()
		var side := Vector3(-along.z, 0, along.x)
		if side.dot(way) < 0.0:
			side = -side
		at = bag + side * 0.80
		reach = way * 0.45 + Vector3(0, 0.95, 0)
	var track: ManTrack = men[key]
	var off: float = track.legs[-1]["from"] if not track.legs.is_empty() and not track.legs[-1].has("hop") else 0.35
	# Who turns two breaks for the bag at once: he is there before the ball.
	var hurries := key == "P" or move == "turn"
	track.go(minf(off, 0.2) if hurries else off, PackedVector3Array([at]), legs(who[key]) * (1.12 if hurries else 1.0))
	return at + reach


## A throw to somebody who needs only his foot on the bag. No throw comes to the same place: that is up to the arm it comes from and how far
## it has to go. He waits in front of the bag, moves along its edge to the side where the ball will come, and only then goes out to it: a
## long way when it is close, hardly at all when he has time, down for one in the dirt and up on his toes for a high one.
func _on_bag(by: String, leaves: float, key: String, base: int, from: Vector3) -> float:
	var own := RandomNumberGenerator.new()
	own.seed = hash([who[by].id if who.get(by) else 0, int(from.x * 50.0), int(leaves * 200.0), base])
	var bag := BASES[base]
	var way := flat(from - bag).normalized()
	var side := Vector3(-way.z, 0, way.x)
	var far := flat(from - bag).length()
	var loose := lerpf(0.50, 0.17, rate(who.get(by), "Arm accuracy") / 99.0) * clampf(far / 30.0, 0.35, 1.3)
	var off := clampf(own.randfn(0.0, loose * 1.25), -0.85, 0.85)
	var high := 1.28 + own.randfn(0.0, loose * 1.2)
	# One that is short of him comes off the dirt.
	var hops := high < 0.50 and far > 14.0
	high = clampf(high, 0.20 if hops else 0.55, 2.16)
	var quick := key == "P"
	# At first the inner side of the bag is his and the outer one the runner's.
	var mine := INNER * 0.10 if base == 1 else Vector3.ZERO
	var track: ManTrack = men[key]
	var waits := bag + way * (0.34 + 0.16 * own.randf()) + side * own.randf_range(-0.14, 0.14) + mine
	var sets_off: float = track.legs[-1]["from"] if not track.legs.is_empty() and not track.legs[-1].has("hop") else 0.35
	track.go(minf(sets_off, 0.2) if quick else sets_off, PackedVector3Array([waits]), legs(who[key]) * (1.12 if quick else 1.0))
	# How close it will be.
	var comes := maxf(leaves, float(track.legs[-1]["to"]) - 0.3) + _throw_time(by, from, bag)
	var spare := 0.25
	if base == 1 and who.get("B") and men.has("B"):
		spare = 0.42 + ManTrack.time_for((men["B"] as ManTrack).home.distance_to(bag), legs(who["B"]), false) - comes
	var how := "stretch_tall"
	var reach := 0.92
	if high < 0.78:
		how = "stretch_low"
		reach = 1.32
	elif high > 1.78:
		how = "stretch_high"
		reach = 0.42
	elif not quick and (spare < 0.28 + 0.30 * own.randf() or absf(off) > 0.62):
		how = "stretch_long"
		reach = 1.56 + 0.08 * own.randf()
		high = clampf(high, 0.85, 1.50)
	elif not quick and spare < 0.75 + 0.30 * own.randf() or absf(off) > 0.40:
		how = "stretch"
		reach = 1.36 + 0.06 * own.randf()
	off = clampf(off, -reach * 0.62, reach * 0.62)
	# Where he goes out to it, and from which part of the edge.
	var out := (way * sqrt(reach * reach - off * off) + side * off).normalized()
	var at := bag + out * 0.28 + mine
	var to := at + out * reach + Vector3(0, high, 0)
	var there := _throw_at(by, leaves, key, to, "stretch", "", way * own.randf_range(0.5, 1.5) if hops else Vector3.ZERO)
	track.acts[-1]["as"] = how
	var left_hand: float = ball[-2]["at"]
	var moves := maxf(left_hand + 0.10, float(track.legs[-1]["to"]))
	if moves < there - 0.45:
		track.go_by(moves, at, 2.8, there - 0.32)
	else:
		# No time for that: he comes straight to where he needs to be.
		track.go(minf(sets_off, 0.2) if quick else sets_off, PackedVector3Array([at]), legs(who[key]) * (1.12 if quick else 1.0))
	# He turns to where it comes, not to who threw it.
	track.face(maxf(left_hand + 0.12, there - 0.46), at + out * 20.0)
	return there


## Whether a runner ends his way on this base.
func _stood_on(base: int) -> bool:
	for key: String in ["B", "R1", "R2", "R3"]:
		if men.has(key) and flat((men[key] as ManTrack).place(99.0) - BASES[base]).length() < 1.0:
			return true
	return false


# ---------------------------------------------------------------- balls in play

## [exit speed m/s, angle up, angle to the right] of a ball that may end the way it has to.
func _shape(want: String) -> Array:
	var pull := 1.0 if left else -1.0
	var side := rng.randfn(12.0 * pull, 22.0)
	match want:
		"hr":
			return [rng.randf_range(42.5, 50.0), rng.randf_range(23, 36), clampf(rng.randfn(18.0 * pull, 17.0), -43, 43)]
		"air":
			var roll := rng.randf()
			if roll < 0.15:
				return [rng.randf_range(24, 33), rng.randf_range(52, 68), clampf(side, -40, 40)]
			if roll < 0.33:
				return [rng.randf_range(34, 45), rng.randf_range(8, 17), clampf(side, -40, 40)]
			return [rng.randf_range(35, 44), rng.randf_range(24, 46), clampf(side, -41, 41)]
		"deep":
			return [rng.randf_range(38, 44), rng.randf_range(28, 42), clampf(side, -36, 36)]
		"right":
			return [rng.randf_range(38, 44), rng.randf_range(28, 42), rng.randf_range(14, 36)]
		"liner":
			return [rng.randf_range(36, 46), rng.randf_range(4, 11), clampf(side, -34, 34)]
		"ground", "err":
			return [rng.randf_range(26, 43), rng.randf_range(-14, 5), clampf(side, -40, 40)]
		"middle":
			return [rng.randf_range(28, 40), rng.randf_range(-14, 3), rng.randf_range(-34, 28)]
		"move":
			return [rng.randf_range(26, 38), rng.randf_range(-14, 3), rng.randf_range(12, 40)]
		"1b":
			var roll := rng.randf()
			if roll < 0.45:
				return [rng.randf_range(32, 46), rng.randf_range(-8, 6), clampf(side, -42, 42)]
			if roll < 0.75:
				return [rng.randf_range(34, 45), rng.randf_range(8, 17), clampf(side, -42, 42)]
			return [rng.randf_range(27, 33), rng.randf_range(24, 38), clampf(side, -40, 40)]
		"2b":
			var way := (1.0 if rng.randf() < 0.5 else -1.0) * (rng.randf_range(12, 27) if rng.randf() < 0.55 else rng.randf_range(35, 44))
			return [rng.randf_range(40, 47), rng.randf_range(9, 24), way]
		"3b":
			return [rng.randf_range(41, 48), rng.randf_range(10, 24), rng.randf_range(12, 44) if rng.randf() < 0.75 else rng.randf_range(-24, -10)]
	return [rng.randf_range(5, 9), rng.randf_range(-12, 6), rng.randf_range(-24, 24)]


## Who gets to it first, and when: { by, i, air }.
func _chase(path: Dictionary, only := []) -> Dictionary:
	var points: PackedVector3Array = path["points"]
	var lands: int = path["lands"]
	var best := {}
	# Pitchers leave high balls to the others.
	var high := lands > 1.5 / BallFlight.STEP
	for key: String in SPOTS:
		if not only.is_empty() and not key in only or key == "C" and only.is_empty() or key == "P" and high:
			continue
		var track: ManTrack = men[key]
		var fast := legs(who[key]) * (0.95 if key in FAR else 0.9)
		var late := 0.24 + (99.0 - rate(who[key], "Reaction")) / 99.0 * 0.34 + (0.5 if key == "P" else 0.0)
		var up := fast / (2.0 * ManTrack.PUSH)
		for i in range(12, points.size(), 3):
			if not best.is_empty() and i >= best["i"]:
				break
			var p := points[i]
			if p.y > 2.45:
				continue
			var far := maxf(Vector2(p.x - track.home.x, p.z - track.home.z).length() - 0.75, 0.0)
			var need := late + (far / fast + up if far > fast * up else sqrt(2.0 * far / ManTrack.PUSH))
			if need <= i * BallFlight.STEP:
				best = {"by": key, "i": i, "air": lands < 0 or i < lands, "late": late}
				break
	if not best.is_empty() and best["air"]:
		# He waits for it to come down to his glove.
		var i: int = best["i"]
		while i + 1 < points.size() and i + 1 < lands and points[i].y > 2.0 and points[i + 1].y < points[i].y:
			i += 1
		best["i"] = i
	elif not best.is_empty() and best["by"] in FAR:
		# At the wall he doesn't run into it: he waits a few steps before it and lets the ball come back to him.
		var i: int = best["i"]
		while i + 1 < points.size() and i < int(best["i"]) + 80 and _room(points[i]) < OFF_WALL and points[i + 1].distance_squared_to(points[i]) > 0.0004:
			i += 1
		while i + 1 < points.size() and points[i].y > 1.5:
			i += 1
		best["i"] = i
	return best


## How far a ball has to be from the wall before somebody takes it, when it comes back so far.
const OFF_WALL := 3.2


## From there to the wall.
static func _room(at: Vector3) -> float:
	var flat := Vector2(at.x, at.z)
	if flat.length() < 60.0:
		return INF
	var near := FieldPlan.nearest(flat)
	return -(flat - FieldPlan.wall[near]).dot(FieldPlan.out[near])


func _throw_time(by: String, from: Vector3, to: Vector3) -> float:
	return flat(from).distance_to(to) / (_throws(by) * 0.92)


## Looks until a ball flight ends the way it has to. want as in _shape.
func _search(want: String, from: Vector3) -> Dictionary:
	var fast := legs(who["B"])
	var first := 0.42 + ManTrack.time_for(27.4, fast, false)
	var second := first + 29.0 / fast
	var third := second + 28.4 / fast
	var kept := {}
	for go in 260:
		tries = go + 1
		var shape := _shape(want)
		var up := deg_to_rad(shape[1])
		var turn := deg_to_rad(shape[2])
		var way := Vector3(sin(turn) * cos(up), sin(up), -cos(turn) * cos(up))
		var rpm := clampf(1000.0 + float(shape[1]) * 45.0, -800.0, 3000.0) if want != "bunt" else 200.0
		var path := BallFlight.hit(from, way * float(shape[0]), BallFlight.whirl(way, rpm, rng.randf_range(-0.2, 0.2)), 7.0 if want != "hr" else 8.0)
		if not path["fair"]:
			continue
		path["shape"] = shape
		if want == "hr":
			if path["gone"]:
				return path
			continue
		if path["gone"]:
			continue
		var got := _chase(path, ["P", "C", "1B", "3B"] if want == "bunt" else [])
		if got.is_empty():
			continue
		path.merge(got)
		var by: String = got["by"]
		var time: float = got["i"] * BallFlight.STEP
		var there: Vector3 = path["points"][got["i"]]
		var loose := go * (0.006 if want != "3b" else 0.012)
		var good := false
		var to_first := time + 0.95 + _throw_time(by, there, BASES[1])
		match want:
			"air":
				good = got["air"] and by != "C"
			"deep", "right":
				good = got["air"] and by in FAR and there.length() > (78.0 if want == "deep" else 70.0)
			"liner":
				good = got["air"] and by in NEAR and there.y < 2.3 + loose * 0.5 and time < 1.0 + loose
			"ground":
				good = not got["air"] and by in NEAR and to_first < first - 0.10 + loose
			"middle":
				good = not got["air"] and by in ["2B", "SS", "3B"] and time < 1.7 + loose
			"move":
				good = not got["air"] and by in ["1B", "2B"] and to_first < first - 0.05 + loose
			"err":
				good = not got["air"] and by in NEAR and time < 2.0
			"bunt":
				good = not got["air"] and time < 3.0 and there.length() < 14.0
			"1b":
				good = not got["air"] and by in FAR and time + 1.0 + _throw_time(by, there, BASES[2]) < second + 0.6 + loose
			"2b":
				good = not got["air"] and by in FAR and time + 1.1 + _throw_time(by, there, BASES[2]) > second + 0.15 - loose and time + 1.1 + _throw_time(by, there, BASES[3]) < third + 0.9 + loose
			"3b":
				good = not got["air"] and by in FAR and time + 1.2 + _throw_time(by, there, BASES[3]) > third + 0.1 - loose
		if good:
			return path
		if kept.is_empty() or want == "liner" and got["air"] and not kept["air"] or want in ["1b", "2b", "3b"] and not got["air"] and by in FAR and (kept["air"] or not kept["by"] in FAR):
			kept = path
	return kept


## Where each man ends: 4 has scored, 0 is out.
func _ends(man: Man, after: Array) -> int:
	if man in (step.get("scored", []) as Array):
		return 4
	for k in 3:
		if after[k] == man:
			return k + 1
	return 0


func _name(track_key: String) -> Man:
	return who.get(track_key)


## A ball in play, from the contact to the end.
func in_play() -> void:
	var on := [who.get("R1"), who.get("R2"), who.get("R3")]
	var outs: int = step["outs"]
	var want: String = {"hr": "hr", "1b": "1b", "2b": "2b", "3b": "3b", "dp": "middle", "fly": "deep", "err": "err", "bunt": "bunt", "bad_bunt": "bunt", "drag": "bunt", "bad_drag": "bunt"}.get(kind, "air")
	if kind == "dp" and on[1] != null:
		want = "liner"
	elif kind == "move":
		want = "right" if on[0] != null else "move"
	elif kind == "out" and (on[0] == null or outs == 2):
		want = "ground" if rng.randf() < 0.55 else "air"
	throw_pitch("bunt" if want == "bunt" else "contact")
	var path := _search(want, pitch["to"])
	if path.is_empty():
		path = _search("air", pitch["to"])
	ball.append({"at": 0.0, "points": path["points"], "hit": true})
	pitch["exit"] = float(path["shape"][0]) * 2.237
	pitch["angle"] = path["shape"][1]
	pitch["far"] = flat(path["points"][-1] if path["gone"] else path["points"][maxi(path["lands"], 0)]).length() / FieldPlan.FOOT
	gone = path["gone"]
	if gone:
		_homer(path)
		return
	_fielders(path)
	_outcome(path, want, on, outs)
	_jobs()
	if leave_at < INF:
		_leave(leave_at)
	for key: String in ["U1", "U2", "U3", "U0"]:
		if men[key].faces.size() < 2:
			men[key].face(0.2, Vector3.INF)
		men[key].stand(0.4, "stand" if key == "U0" else "deep")
		if key != "U0" and men[key].legs.is_empty():
			# They open up to the ball and go a few steps for a better look.
			var to: Vector3 = flat(spot) - men[key].home
			var aside: Vector3 = Vector3(-to.z, 0, to.x).normalized() * (1.0 if _luck(key) < 0.5 else -1.0)
			men[key].go(0.55 + _luck(key) * 0.3, PackedVector3Array([men[key].home + to.normalized() * 1.2 + aside * 1.1]), 2.6)


func _homer(path: Dictionary) -> void:
	var points: PackedVector3Array = path["points"]
	var time := (points.size() - 1) * BallFlight.STEP
	spot = points[-1]
	moment = path["wall"] * BallFlight.STEP
	pitch["far"] = flat(points[-1]).length() / FieldPlan.FOOT + 24.0
	var near := ""
	for key: String in FAR:
		if near == "" or men[key].home.distance_to(spot) < men[near].home.distance_to(spot):
			near = key
	var wall := FieldPlan.wall[FieldPlan.nearest(Vector2(spot.x, spot.z))]
	var stop := Vector3(wall.x, 0, wall.y) * 0.97
	men[near].go_by(0.45, stop, legs(who[near]) * 0.9, moment + 0.2)
	men[near].face(0.4, Vector3.INF)
	for key: String in SPOTS:
		if key != "C":
			men[key].face(0.2, Vector3.INF)
			men[key].stand(1.2, "deep")
			men[key].stand(moment + 0.8, "easy")
	men["C"].stand(0.4, "stand")
	men["B"].stand(0.4, "stand")
	men["B"].go(0.55, ManTrack.bases(men["B"].home, [BASES[1], BASES[2], BASES[3], BASES[4] + Vector3(0, 0, -0.2)]), 5.4, true)
	men["B"].act(time + 1.0, "cheer", {"legs": true})
	for k in 3:
		var key := "R%d" % (k + 1)
		if men.has(key):
			var over: Array = []
			for b in range(k + 2, 5):
				over.append(BASES[b])
			men[key].stand(0.4, "stand")
			men[key].go(0.8 if k < 2 else 1.2, ManTrack.bases(men[key].home, over), 5.4)
	men["U0"].stand(0.4, "stand")
	men["U1"].act(moment + 0.6, "homer")
	men["U1"].face(0.3, Vector3.INF)
	ends = time + 3.6


## An infielder throws himself at a ball that goes past him and comes up short. Who that is, or nobody.
func _misses(path: Dictionary) -> String:
	var covers: Array = step["covers"].values()
	for key: String in ["SS", "2B", "3B", "1B"]:
		if key in covers or _luck(key) > 0.7:
			continue
		var track: ManTrack = men[key]
		var late: float = path["late"]
		for i in range(int(late / BallFlight.STEP), int(path["i"]), 3):
			var ball_there: Vector3 = path["points"][i]
			var way := flat(ball_there) - track.home
			# It goes by low and to his side.
			if ball_there.y > 0.9 or way.length() > 7.5 or way.length() < 2.6 or way.normalized().dot(flat(ball_there).normalized()) > 0.6:
				continue
			var time := i * BallFlight.STEP
			for short: float in [1.35, 1.8, 2.4, 3.0]:
				if track.dive(late, track.home + way.normalized() * (way.length() - short), legs(who[key]) * 0.95, time + 0.05):
					track.face(late, Vector3.INF)
					track.act(time + 0.05, "dive")
					track.stand(time + 1.0, "field")
					return key
	return ""


## The first man to the ball, and what the others do meanwhile.
func _fielders(path: Dictionary) -> void:
	var by: String = path["by"]
	var time: float = path["i"] * BallFlight.STEP
	var there: Vector3 = path["points"][path["i"]]
	var before: Vector3 = path["points"][maxi(path["i"] - 3, 0)]
	var came := flat(there - before)
	came = came.normalized() if came.length() > 0.02 else flat(there).normalized()
	var track: ManTrack = men[by]
	var body := flat(there) + (came * (0.76 if there.y < 0.75 else 0.42) if not path["air"] or there.y < 1.0 else flat(there).normalized() * 0.28)
	# A ball far to his side is taken on the run, with an arm out.
	var fast := legs(who[by]) * (0.95 if by in FAR else 0.9)
	var late: float = path["late"]
	var far := track.home.distance_to(body)
	if by == "C":
		track.stand(0.2, "field")
	# What he can't get in front of he dives for.
	var short := ManTrack.time_for(far, fast, false) - (time - late)
	var dives := false
	if by != "C" and by != "P" and there.y < 0.62 and short > -0.30 and _luck(by) < 0.45 and (by in NEAR or path["air"]) and far > 3.0:
		var along := (flat(there) - track.home).normalized()
		dives = track.dive(late, flat(there) - along * 0.24, fast, time)
	if dives:
		track.face(late, Vector3.INF)
	elif ManTrack.time_for(far, fast) <= time - late - 0.12:
		# He runs at once and then waits for it, and doesn't stroll along below it.
		var runs := fast * (0.62 if far < 3.0 else 0.86)
		track.go_by(late, body, fast, minf(time - 0.18, late + ManTrack.time_for(far, runs)))
		track.face(late, Vector3.INF)
	else:
		var way := (body - track.home).normalized()
		var most := far
		while most > 0.0 and ManTrack.time_for(most, fast, false) > time - late:
			most -= 0.05
		track.go(late, PackedVector3Array([track.home + way * maxf(most, 0.1)]), fast, false)
		var now := track.pace(time - 0.05).length()
		track.go(time, PackedVector3Array([track.place(time) + way * (now * now / (2.0 * ManTrack.STOP) + 0.15)]), maxf(now, 1.0))
		track.face(late, Vector3.INF)
	var move := "ground" if there.y < 0.75 else ("catch" if there.y < 1.55 else "fly")
	var drawn := move
	if dives:
		move = "dive"
		drawn = "dive"
	elif move == "ground":
		if by in FAR and kind == "1b" and track.pace(time).length() < 2.0:
			drawn = "ground_knee"
		elif track.pace(time).length() > 2.4 or _luck(by) < 0.25:
			drawn = "ground_reach"
	elif move == "fly" and (track.pace(time).length() > 3.0 or _luck(by) < 0.4):
		drawn = "fly_one"
	elif move == "catch" and there.y < 1.1:
		drawn = "catch_low"
	dived = dives
	first_by = by
	first_at = time
	first_spot = there
	track.act(time, move, {"as": drawn, "glove": there, "from": -came if there.y < 1.5 else (Vector3(0, 0.75, 0) - came).normalized()})
	ball.append({"at": time, "by": by, "how": "glove"})
	moment = time
	spot = there
	ends = time + 2.0
	var right := there.x > 0.0
	var deep := by in FAR
	# Bags are never left alone.
	var covers := {1: "1B", 2: "SS" if right else "2B", 3: "3B", 4: "C"}
	if by == "1B" or kind in ["bunt", "bad_bunt", "drag", "bad_drag"]:
		covers[1] = "2B" if kind in ["bunt", "bad_bunt", "drag", "bad_drag"] else "P"
		if covers[1] == "2B":
			covers[2] = "SS"
	if by == covers[2]:
		covers[2] = "2B" if by == "SS" else "SS"
	if by == "3B":
		covers[3] = "P" if kind in ["bunt", "bad_bunt"] else "SS"
		covers[2] = "2B"
	if by == "C":
		covers[4] = "P"
	step["covers"] = covers
	for base: int in covers:
		var key: String = covers[base]
		if key == by:
			continue
		var at := BASES[base] + ({2: Vector3(-0.2, 0, -0.95), 3: Vector3(0.7, 0, -0.8)}[base] if deep and base in [2, 3] else {1: Vector3(-0.35, 0, -0.25), 2: Vector3(0.0, 0, 0.35), 3: Vector3(0.3, 0, -0.3), 4: Vector3(-0.5, 0, -0.55)}[base]) as Vector3
		if base == 2 and not deep and (step["on"] as Array)[0] == null and flat(there).distance_to(BASES[2]) < 5.0:
			# Nobody comes to second: he leaves the one who fields it next to the bag room to throw.
			var clear: Vector3 = men[key].home - flat(there)
			at = flat(there) + clear.normalized() * minf(4.0, clear.length())
		if key == "C":
			men[key].stand(0.35, "field")
		men[key].go(_off(key), PackedVector3Array([at]), legs(who[key]) * 0.88)
		men[key].face(_off(key), there if not path["air"] else Vector3.INF)
		men[key].stand(0.8, "chest" if base != 4 else "field")
	var misses := _misses(path) if deep else ""
	for key: String in SPOTS:
		if key == by or key in covers.values() or key == misses:
			continue
		men[key].face(_off(key), Vector3.INF)


## Sends somebody who has nothing to do with the ball to where he belongs. Nobody gets in the way of the one who takes it.
func _job(key: String, to: Vector3, hurry := 0.85) -> void:
	var clear := flat(to - first_spot)
	if clear.length() < 4.0:
		to = flat(first_spot) + (clear.normalized() if clear.length() > 0.1 else (men[key].home - flat(first_spot)).normalized()) * 4.0
	var track: ManTrack = men[key]
	track.go(_off(key), PackedVector3Array([to]), legs(who[key]) * hurry)
	track.face(_off(key), Vector3.INF)


## A spot so far behind a base for a ball that comes from there.
static func _behind(base: int, from: Vector3, far: float) -> Vector3:
	return BASES[base] + flat(BASES[base] - from).normalized() * far


## When everybody who has the ball is known: what the others do. They stand in the way of a long throw, back up the throw
## and the one who goes for it, and take over the bags of those who left theirs.
func _jobs() -> void:
	var from := flat(first_spot)
	var deep := first_by in FAR
	var covers: Dictionary = step["covers"]
	var busy := {first_by: true}
	var source := from
	var target := 0
	for key: String in SPOTS:
		for act in men[key].acts:
			if act["at"] > 0.0 and act["move"] in ["catch", "tag", "stretch", "dive", "ground", "fly", "throw"]:
				busy[key] = true
	for i in range(3, ball.size()):
		if ball[i].has("points") and not ball[i].has("off"):
			source = flat(ball[i]["points"][0])
			for base in [1, 2, 3, 4]:
				if flat(ball[i]["points"][-1]).distance_to(BASES[base]) < 3.0:
					target = base
	var free := func(key: String) -> bool: return not busy.has(key)
	var out := from.normalized()
	var bags: Array = covers.values()
	if deep:
		var to := target if target > 0 else 2
		var middle: String = "2B" if covers[2] == "SS" else "SS"
		if to == 4 and flat(source).distance_to(BASES[4]) > 30.0 and free.call(middle):
			# A throw home: a corner man cuts it off before the plate and a middle man has his bag.
			var cut: String = "1B" if from.x > -8.0 else "3B"
			if free.call(cut):
				_job(cut, from.normalized() * 15.0 + Vector3(-out.z, 0, out.x) * 0.9, 0.95)
				_job(middle, BASES[1 if cut == "1B" else 3] + Vector3(-0.35 if cut == "1B" else 0.3, 0, -0.3), 0.95)
				bags.append(middle)
		elif free.call(middle):
			# He goes out for the ball, on the way to where it has to go.
			var far := from.distance_to(BASES[to])
			_job(middle, from.lerp(BASES[to], clampf(minf(far * 0.55, 42.0), 0.0, maxf(far - 11.0, 4.0)) / maxf(far, 1.0)) + Vector3(-out.z, 0, out.x) * 0.7, 0.95)
		if free.call("P"):
			_job("P", _behind(to, source, {1: 8.0, 2: 11.0, 3: 9.0, 4: 7.0}[to]), 0.85)
		for key: String in FAR:
			if not free.call(key):
				continue
			var beside := signf(men[key].home.x - from.x)
			if first_by == "CF" or key == "CF":
				# Behind the one who goes for it, and beside him where the wall leaves no room.
				_job(key, from + out * 9.0 + Vector3(beside * 3.5, 0, 0) if _room(from + out * 9.0) > 1.5 else from - out * 2.5 + Vector3(beside * 8.0, 0, 0))
			else:
				_job(key, _behind(to if to != 4 else 2, source if to != 4 else from, 22.0), 0.75)
	else:
		var to := target if target > 0 else 1
		var behind := from + out * 17.0
		var near := ""
		for key: String in FAR:
			if near == "" or men[key].home.distance_to(behind) < men[near].home.distance_to(behind):
				near = key
		for key: String in FAR:
			if key == near:
				_job(key, behind)
			elif key == "RF":
				_job(key, _behind(1, source, 15.0), 0.75)
			elif key == "CF":
				_job(key, _behind(2, source, 15.0) if to == 2 else BASES[2] + Vector3(0, 0, -15.0), 0.75)
			else:
				_job(key, BASES[3] + Vector3(-3.0, 0, -16.0), 0.70)
		if free.call("P") and not "P" in bags and first_by in ["1B", "2B"] and to == 1:
			# On everything to the right side he breaks for first, and lets the first baseman do it who can.
			_job("P", BASES[1] + Vector3(-4.6, 0, 0.9), 0.88)
			men["P"].stand(float(men["P"].legs[-1]["to"]) - 0.1, "easy")
		elif free.call("P") and not "P" in bags:
			# A few steps towards it, out of the way of the throw.
			var line := flat(BASES[to] - source).normalized()
			var spot := RUBBER * Vector3(1, 0, 1)
			var steps := spot + (from - spot).normalized() * 2.4
			if Geometry3D.get_closest_point_to_segment(steps, source, BASES[to]).distance_to(steps) < 1.8:
				steps = spot - (from - spot).normalized() * 1.2 + Vector3(-line.z, 0, line.x) * 1.5
			_job("P", steps, 0.6)
		for key: String in NEAR:
			if free.call(key) and not key in bags:
				_job(key, from + out * 7.0, 0.85)
		if to == 1 and target == 1 and free.call("C") and not "C" in [covers[1], first_by] and (step["on"] as Array).all(func(one: Variant) -> bool: return one == null):
			# Nobody can score: he runs along and is there if the throw gets by.
			_job("C", _behind(1, source, 7.0) + Vector3(1.5, 0, 1.5), 0.85)


## The ball comes in over the man who went out for it, because it is too far for one throw. He throws on when it still makes
## sense there and tells when that is over. INF when nobody is free for it.
func _relay(by: String, leaves: float, base: int, base_there: float, last: String) -> float:
	var covers: Dictionary = step["covers"]
	var relay: String = "2B" if covers[2] == "SS" else "SS"
	if relay == by or relay in covers.values() or not by in FAR:
		return INF
	var from := men[by].place(leaves) as Vector3
	var far := from.distance_to(BASES[base])
	var track: ManTrack = men[relay]
	track.go(_off(relay), PackedVector3Array([from.lerp(BASES[base], clampf(minf(far * 0.5, 45.0), 0.0, maxf(far - 14.0, 8.0)) / far)]), legs(who[relay]))
	var goes := track.place(leaves + 1.0)
	goes = track.place(leaves + _throw_time(by, from, goes))
	goes = track.place(leaves + _throw_time(by, from, goes))
	var has := _throw_at(by, leaves, relay, goes + flat(from - goes).normalized() * 0.5 + Vector3(0, 1.5, 0))
	spot = goes
	moment = has
	var fly := _throw_time(relay, goes, BASES[base])
	var on := maxf(has + 0.74, base_there + 0.12 - fly)
	if on > has + 1.25 or on + fly > base_there + 1.3:
		# Too early to let go of it or too late to catch anybody: he keeps it.
		runner_from = has + 0.5
		return has
	var near := arrives_near(on + fly, base_there)
	if near:
		_into(last, base)
	var cover: String = covers[base]
	moment = _throw_at(relay, on, cover, _take(cover, base, goes, "tag" if near else "catch"), "tag" if near else "catch", last if near else "")
	spot = BASES[base]
	close_call = near
	if near:
		_call(base, moment, false)
	return moment


## Farther than this (m) nobody throws to a base alone. Home is worth a longer one, past a corner man who may cut it off.
const ONE_THROW := 60.0
const ONE_THROW_HOME := 82.0


func _throw_at(by: String, leaves: float, to_key: String, to: Vector3, move := "catch", tags := "", hops := Vector3.ZERO) -> float:
	var track: ManTrack = men[by]
	# Who turns two stands on the bag before the ball is there.
	if to_key != "" and not men[to_key].legs.is_empty():
		# He holds the ball for a moment when nobody is there yet to take it.
		var late: float = float(men[to_key].legs[-1]["to"]) + (0.16 if move == "turn" else -0.08) - leaves - _throw_time(by, track.place(leaves), to)
		leaves += clampf(late, 0.0, 1.7)
	var body := track.place(leaves)
	var way := flat(to - body).normalized()
	var man: Man = who.get(by)
	var hand := -1.0 if man == null or man.hand != "L" else 1.0
	# Seen from behind him his right is this way.
	var right := Vector3(-way.z, 0, way.x)
	var from := body + way * 1.24 + right * (-hand * 0.04) + Vector3(0, 1.57, 0)
	var way_there := BallFlight.thrown(from, to, _throws(by), 1700.0) if hops == Vector3.ZERO else _off_the_dirt(from, to, hops, _throws(by))
	var there: float = leaves + float(way_there["time"])
	# He turns to it as soon as he has the ball.
	var had := -INF
	for act in track.acts:
		if act["at"] < leaves:
			had = maxf(had, act["at"])
	track.face(clampf(had + 0.08, leaves - 0.85, leaves - 0.55), to)
	track.act(leaves, "throw", {"hard": clampf(_throws(by) / 37.0, 0.85, 1.15), "short": flat(to - body).length() < 34.0})
	track.hop(leaves + HOP, way * (BallMoves.TRAVEL["throw"] as Vector3).z)
	# And walks out of it after the ball.
	track.go_by(leaves + 0.52, track.place(leaves + 0.5) + way * 1.5, 2.2, leaves + 1.9, true)
	ball.append({"at": leaves - 0.42, "by": by, "how": "hand"})
	ball.append({"at": leaves, "points": way_there["points"]})
	if to_key != "":
		var other: ManTrack = men[to_key]
		other.face(minf(maxf(leaves - 0.4, 0.3), there - 0.6), body)
		var does := {"glove": to, "from": -((to - from).normalized())}
		if tags != "" and there > _slid(tags) + 0.40:
			# He has long been safe.
			move = "catch"
		elif tags != "":
			# With the ball he turns to the runner and puts the glove on him.
			does["tags"] = tags
			var bag := BASES[2]
			for spot in BASES:
				if spot.distance_to(to) < bag.distance_to(to):
					bag = spot
			_beside(tags, there, flat(bag - other.place(there + 0.3)).normalized() * 0.15)
			other.face(there + 0.04, to + (men[tags].place(there - 0.5) - to) * Vector3(0.5, 0, 0.5))
		if move == "tag" and to_key == "C" and _luck(tags) < 0.5:
			does["as"] = "tag_down"
		elif move in ["catch", "turn"]:
			move = "catch"
			does["as"] = "catch_step" if _luck(to_key) < 0.6 else "catch"
		other.act(there, move, does)
		ball.append({"at": there, "by": to_key, "how": "glove"})
	return there


## A throw that is too short: to the ground so far in front of him, and up from there into his glove.
static func _off_the_dirt(from: Vector3, to: Vector3, before: Vector3, fast: float) -> Dictionary:
	var down := flat(to) + before + Vector3(0, 0.037, 0)
	var first := BallFlight.thrown(from, down, fast, 1700.0)
	var hit: float = first["time"]
	var long := maxf(flat(to - down).length() / (fast * 0.62), 0.03)
	var up := (to.y - down.y) / long + 4.905 * long
	var points := PackedVector3Array()
	for i in ceili((hit + long) / BallFlight.STEP) + 2:
		var now := i * BallFlight.STEP
		if now < hit:
			points.append(BallFlight.place(first["points"], now))
		else:
			var since := now - hit
			points.append(down + flat(to - down) * (since / long) + Vector3(0, up * since - 4.905 * since * since, 0))
	return {"points": points, "time": hit + long}


## Runs a man to a base, the way he would: through first and home, sliding or standing up at the others.
func _run(key: String, off: float, base: int, slides := false, more := []) -> float:
	var track: ManTrack = men[key]
	var fast := legs(who[key])
	var over: Array = more + [base]
	var spots: Array = over.map(func(b: int) -> Vector3: return BASES[b] + (Vector3(0.25, 0, 0) if b == 4 else Vector3.ZERO))
	var from := track.place(off)
	var points := ManTrack.bases(from, spots) if spots.size() > 1 else PackedVector3Array([spots[0]])
	if base in [1, 4] and not slides:
		var there := track.go(off, points, fast, false)
		var way := (points[-1] - (from if points.size() < 2 else points[-2])).normalized()
		if base == 1 and more.is_empty():
			track.go(there, PackedVector3Array([points[-1] + way * 6.5]), fast)
		else:
			track.go(there, PackedVector3Array([points[-1] + way * 5.0]), fast)
		return there
	if slides:
		var way := (points[-1] - (from if points.size() < 2 else points[-2])).normalized()
		points[-1] -= way * SHORT
		return track.slide(off, points, fast, _style(key, 0.12 if base == 4 else 0.25, 0.0 if base == 4 else 0.35))
	return track.go(off, points, fast)


## Makes the batter fast or slow enough for what happens at first. gap: how much later than the ball he is.
func _to_first(ball_there: float, out: bool) -> void:
	var track: ManTrack = men["B"]
	var fast := legs(who["B"])
	var own := 0.42 + ManTrack.time_for(track.home.distance_to(BASES[1]), fast, false)
	var wanted := maxf(own, ball_there + 0.12) if out else minf(own, ball_there - 0.10)
	for round in 14:
		var now := 0.42 + ManTrack.time_for(track.home.distance_to(BASES[1]), fast, false)
		fast *= clampf(now / wanted, 0.9, 1.1)
	fast = clampf(fast, 4.5, 9.2)
	track.stand(0.35, "stand")
	var there := track.go(0.42, PackedVector3Array([BASES[1] - INNER * 0.16]), fast, false)
	track.go(there, PackedVector3Array([BASES[1] + BASES[1].normalized() * 6.5]), fast)
	close_call = absf(there - ball_there) < 0.35


func _call(base: int, time: float, out: bool) -> void:
	var key: String = {1: "U1", 2: "U2", 3: "U3", 4: "U0"}[base]
	men[key].face(0.4, BASES[base])
	men[key].act(time + 0.5, "out" if out else "safe")


## What comes after somebody has the ball: throws, runners, calls.
func _outcome(path: Dictionary, want: String, on: Array, outs: int) -> void:
	var by: String = path["by"]
	var time: float = path["i"] * BallFlight.STEP
	var covers: Dictionary = step["covers"]
	var after: Array = step.get("on_hit", step["after"])
	var set_feet := maxf(men[by].legs[-1]["to"] if not men[by].legs.is_empty() else time, time)
	var quick := minf(maxf(time + 0.72, set_feet + 0.42), time + 1.3)
	if dived:
		# He has to get up first.
		quick = time + 1.55
	if path["air"]:
		_caught(path, want, on, outs, time, quick)
		return
	if want in ["1b", "2b", "3b"]:
		_hit(path, on, after, time, quick)
		return
	if kind in ["err", "drag"]:
		if kind == "err":
			# It bounces off his glove.
			var there: Vector3 = path["points"][path["i"]]
			ball.pop_back()
			# In front of him or to his side, never through him.
			var ahead := -flat(there).normalized()
			var across := Vector3(-ahead.z, 0, ahead.x)
			var kicks := rng.randf_range(-1.6, 1.6)
			kicks += 1.1 * (1.0 if across.dot(flat(there) - men[by].place(time)) >= 0.0 else -1.0)
			var side := across * kicks + ahead * rng.randf_range(1.2, 2.2) + Vector3(0, 1.7, 0)
			var off := BallFlight.hit(there, side, Vector3.ZERO, 1.1)
			ball.append({"at": time, "points": off["points"], "off": by})
			var lies: Vector3 = off["points"][-1]
			var got: float = maxf(men[by].go(time + 0.45, PackedVector3Array([flat(lies) - (flat(lies) - men[by].place(time + 0.45)).normalized() * 0.42]), 5.0), time + 1.15)
			men[by].face(time + 0.3, lies)
			var outward: Vector3 = (flat(lies) - men[by].place(got)).normalized()
			men[by].act(got, "ground", {"glove": lies, "from": outward * 0.8 + Vector3(0, 0.6, 0), "scoops": outward * 0.20})
			ball.append({"at": got, "by": by, "how": "glove"})
			quick = got + 0.8
		var there := _on_bag(by, quick, covers[1], 1, men[by].place(quick))
		_to_first(there, false)
		_call(1, there, false)
		moment = there
		spot = BASES[1]
		_others(on, after, 0.5)
		ends = there + 2.0
		return
	if kind == "dp":
		_two(by, quick, covers)
		return
	if kind == "bad_bunt":
		# The man in front is out: at third when second was taken too.
		var base := 3 if on[1] != null else 2
		var cover: String = covers[base]
		var there := _on_bag(by, quick, cover, base, men[by].place(quick))
		_forced("R%d" % (base - 1), base, there, 0.35)
		# He slides in on the side away from the throw, past the foot on the bag.
		var along := (BASES[base] - BASES[base - 1]).normalized()
		var side := Vector3(-along.z, 0, along.x)
		_beside("R%d" % (base - 1), there, side * (-0.32 if side.dot(men[by].place(quick) - BASES[base]) > 0.0 else 0.32))
		_call(base, there, true)
		if base == 3:
			_run("R1", 0.3, 2)
		men["B"].stand(0.35, "stand")
		_run("B", 0.5, 1)
		moment = there
		spot = BASES[base]
		ends = there + 2.2
		return
	# Out at first.
	var there := 0.0
	var alone := INF
	if by == "1B":
		# The bag is near: he goes there himself, unless the pitcher is there much earlier.
		var at := BASES[1] + INNER * 0.14
		alone = maxf(time + 0.45, set_feet) + ManTrack.time_for(men[by].place(time + 0.4).distance_to(at), legs(who[by]) * 0.95)
		var pitcher := _off("P") + ManTrack.time_for(men["P"].place(0.3).distance_to(BASES[1]), legs(who["P"]) * 1.12)
		if alone < maxf(quick + 0.5, pitcher) + 0.45:
			there = men[by].go(maxf(time + 0.45, set_feet), PackedVector3Array([at]), legs(who[by]) * 0.95)
			men[by].stand(there, "stand")
			covers[1] = by
	if there > 0.0:
		pass
	elif by == covers[1]:
		there = quick
	else:
		if by == "1B":
			# He comes towards the bag with it until the pitcher is there to take it.
			men[by].go(time + 0.5, PackedVector3Array([men[by].place(time + 0.5).lerp(BASES[1], 0.4)]), 3.0)
		there = _on_bag(by, quick, covers[1], 1, men[by].place(quick))
	_to_first(there, true)
	_call(1, there, true)
	moment = there
	spot = BASES[1]
	_others(on, after, 0.6)
	ends = there + 2.0
	if int(step["outs_after"]) >= 3:
		leave_at = there + 0.9
		ends = there + 2.4


## Sends every runner where the engine has him, starting then.
func _others(on: Array, after: Array, off: float) -> void:
	for k in 3:
		if on[k] == null:
			continue
		var to := _ends(on[k], after)
		if to > k + 1:
			var more: Array = range(k + 2, to)
			_run("R%d" % (k + 1), off, to, false, more)
		elif int(step["outs"]) == 2:
			_run("R%d" % (k + 1), 0.25, k + 2)
		else:
			men["R%d" % (k + 1)].go(off + 0.5, PackedVector3Array([BASES[k + 1]]), 4.0)


## A runner who is out on a force: he comes just after the ball.
func _forced(key: String, base: int, there: float, off: float) -> void:
	var track: ManTrack = men[key]
	var way := (BASES[base] - track.home).normalized()
	var to := BASES[base] - way * SHORT
	var fast := legs(who[key])
	var got := off + ManTrack.time_for(track.home.distance_to(to), fast, false)
	if got < there + 0.12:
		off += there + 0.12 - got
	if off > 1.1:
		# So slow a ball: he waits for a moment to see it go through, and isn't in front of it either.
		off = 1.1
		for round in 20:
			got = off + ManTrack.time_for(track.home.distance_to(to), fast, false)
			if got > there + 0.12 or fast < 4.8:
				break
			fast *= 0.97
		off += maxf(there + 0.12 - got, 0.0)
	track.slide(off, PackedVector3Array([to]), fast, _style(key, 0.0, 0.40))


## Two outs on one ball: second, then first.
func _two(by: String, quick: float, covers: Dictionary) -> void:
	var pivot: String = covers[2]
	var second := quick if pivot == by else _throw_at(by, quick - 0.12, pivot, _take(pivot, 2, men[by].place(quick), "turn"), "turn")
	turner = pivot
	turned = second
	_forced("R1", 2, second, 0.3)
	_beside("R1", second, Vector3(0.7071, 0, -0.7071) * 0.32)
	_call(2, second, true)
	var there := _on_bag(pivot, second + 0.66, covers[1], 1, BASES[2])
	_clears(pivot, second)
	_to_first(there, true)
	_call(1, there, true)
	if men.has("R3"):
		men["R3"].go(0.8, PackedVector3Array([BASES[3]]), 4.0)
	moment = there
	spot = BASES[1]
	close_call = true
	ends = there + 2.4
	if int(step["outs_after"]) >= 3:
		leave_at = there + 1.0


## Who turns two gets out of the way of the man who slides in: with the ball he comes across the bag to its inner side, and when the
## runner arrives about when he throws, he jumps and lets him through below.
func _clears(pivot: String, second: float) -> void:
	var track: ManTrack = men[pivot]
	var lets: float = track.acts[-1]["at"]
	var comes := _slid("R1")
	var inside := Vector3(-0.7071, 0, 0.7071)
	track.asides.append([second + 0.14, lets - 0.08, ends + 9.0, ends + 10.0, inside * (0.34 if comes > lets - 0.25 else 0.66)])
	if comes > lets - 0.25 and comes < lets + 0.75:
		var up := clampf(comes - 0.20, lets - 0.05, lets + 0.45)
		track.leaps = [up, 0.20 + 0.05 * _luck(pivot)]
		track.asides.append([up, up + 0.42, ends + 9.0, ends + 10.0, inside * 0.22])


func _caught(path: Dictionary, want: String, on: Array, outs: int, time: float, quick: float) -> void:
	var by: String = path["by"]
	# The batter runs till he sees it is caught.
	men["B"].stand(0.35, "stand")
	var most := clampf((time - 0.6) * 6.0, 2.0, 27.0)
	men["B"].go(0.5, PackedVector3Array([BASES[1].normalized() * most]), 6.6)
	men["B"].go(time + 0.6, PackedVector3Array([Vector3(12, 0, 3)]), 2.6)
	_call_catch(by, time)
	if kind == "dp":
		# Off the bat and back to first: too late.
		var there := 0.0
		if by == "1B":
			# He goes to the bag himself.
			there = men[by].go(time + 0.30, PackedVector3Array([BASES[1] + INNER * 0.20]), legs(who[by]))
		else:
			there = _on_bag(by, time + 0.62, "1B", 1, men[by].place(time))
		men["R1"].go(0.2, PackedVector3Array([men["R1"].home + (BASES[2] - BASES[1]).normalized() * 3.5]), 6.0)
		var back: Vector3 = men["R1"].place(minf(time + 0.15, there - 0.2))
		men["R1"].slide(minf(time + 0.15, there - 0.2), PackedVector3Array([BASES[1] + (back - BASES[1]).normalized() * SHORT]), 5.6, "_head")
		# He dives for the outer corner of the bag: on the inner one stands the man with the ball.
		_beside("R1", there, INNER * -0.32)
		# With the ball he comes off the bag into the field, out of the way of the one who dives.
		men["1B"].go(there + 0.38, PackedVector3Array([BASES[1] + INNER * 1.35]), 3.4)
		_call(1, there + 0.25, true)
		moment = there
		spot = BASES[1]
		ends = there + 2.2
		if men.has("R2"):
			men["R2"].go(time, PackedVector3Array([BASES[2]]), 5.0)
		return
	var goes := -1
	for k in 3:
		if on[k] == null:
			continue
		var key := "R%d" % (k + 1)
		var track: ManTrack = men[key]
		if outs == 2:
			_run(key, 0.2, k + 2)
		elif kind == "fly" and k == 2 or kind == "move" and k == 1:
			# He waits on the bag and goes with the catch.
			track.go(0.5, PackedVector3Array([BASES[k + 1]]), 4.0)
			track.stand(0.8, "lead")
			goes = k
		elif time > 1.4:
			track.go(0.35, PackedVector3Array([track.home + (BASES[k + 2] - BASES[k + 1]).normalized() * (6.0 if by in FAR else 1.0)]), 4.0)
			track.face(0.35, Vector3.INF)
			track.go(time + 0.25, PackedVector3Array([BASES[k + 1]]), 5.0)
		else:
			track.go(time + 0.1, PackedVector3Array([BASES[k + 1]]), 5.0)
	if goes >= 0:
		var home := goes == 2
		var runner := "R%d" % (goes + 1)
		var cover := "C" if home else "3B"
		var base := BASES[4 if home else 3]
		var own: float = ManTrack.time_for(men[runner].place(time).distance_to(base), legs(who[runner]), false)
		# When the throw comes near him he slides.
		var there := _run(runner, time + 0.08, goes + 2, goes == 1 or quick + _throw_time(by, spot, base) < time + own + 0.45)
		if flat(spot).distance_to(base) > (ONE_THROW_HOME if home else ONE_THROW):
			var over := _relay(by, quick, 4 if home else 3, there, runner)
			if over < INF:
				ends = maxf(over, there) + 1.7
				return
		var arrives := _throw_at(by, maxf(quick, there - _throw_time(by, spot, base) + 0.12), cover, _take(cover, 4 if home else 3, spot, "tag"), "tag", runner)
		_call(4 if home else 3, arrives, false)
		moment = arrives
		spot = base
		close_call = arrives - there < 0.5
		ends = arrives + 2.0
	elif by in FAR and outs < 2:
		# In to the middle man who has come out for it. The other one is on second.
		var comes: String = "2B" if (step["covers"] as Dictionary)[2] == "SS" else "SS"
		var from := flat(spot)
		var far := from.distance_to(BASES[2])
		men[comes].go(_off(comes), PackedVector3Array([from.lerp(BASES[2], clampf(minf(far * 0.55, 42.0), 0.0, maxf(far - 11.0, 4.0)) / maxf(far, 1.0))]), legs(who[comes]) * 0.95)
		men[comes].stand(0.8, "chest")
		var leaves := time + 1.0 + 0.4 * _luck(by)
		var meets_at: Vector3 = men[comes].place(leaves + 0.9)
		meets_at = men[comes].place(leaves + _throw_time(by, from, meets_at))
		_throw_at(by, leaves, comes, meets_at + flat(from - meets_at).normalized() * 0.5 + Vector3(0, 1.45, 0))
		ends = time + 1.9
	elif int(step["outs_after"]) >= 3:
		leave_at = time + 0.7
		ends = time + 2.2


func _call_catch(by: String, time: float) -> void:
	var key: String = {"RF": "U1", "1B": "U1", "LF": "U3", "3B": "U3"}.get(by, "U2")
	men[key].face(0.4, Vector3.INF)
	men[key].act(time + 0.45, "out")


func _hit(path: Dictionary, on: Array, after: Array, time: float, quick: float) -> void:
	var by: String = path["by"]
	var many: int = {"1b": 1, "2b": 2, "3b": 3}[kind]
	men["B"].stand(0.35, "stand")
	var off := 0.42
	var there := 0.0
	var fast := legs(who["B"])
	if many == 1:
		# He rounds first, looks, and goes back.
		there = men["B"].go(off, ManTrack.bases(men["B"].home, [BASES[1], BASES[1] + (BASES[2] - BASES[1]).normalized() * 5.0]), fast)
		men["B"].face(there, Vector3.INF)
		men["B"].go(there + 0.35, PackedVector3Array([BASES[1]]), 3.0)
	else:
		there = _run("B", off, many, false, range(1, many))
	var best := many
	var last := "B"
	var base_there := there
	for k in range(2, -1, -1):
		if on[k] == null:
			continue
		var to := _ends(on[k], after)
		var got := _run("R%d" % (k + 1), 0.1 if int(step["outs"]) == 2 else 0.4, to, false, range(k + 2, to))
		if to > best or to == best and got > base_there:
			best = to
			base_there = got
			last = "R%d" % (k + 1)
	# The throw goes where it could still catch somebody, and is late.
	var base := best if best > 1 else 2
	var by_home := base == 4 and time + 1.0 + _throw_time(by, path["points"][path["i"]], BASES[4]) < base_there + 1.6
	if base == 4 and not by_home:
		base = maxi(many, 2)
		base_there = there
		last = "B"
	var covers: Dictionary = step["covers"]
	var cover: String = covers[base]
	var from := flat(path["points"][path["i"]])
	var fly := _throw_time(by, from, BASES[base])
	var leaves := maxf(quick + 0.15, base_there + 0.10 - fly if best > 1 else quick)
	if leaves > quick + 0.6 or from.distance_to(BASES[base]) > (ONE_THROW_HOME if base == 4 else ONE_THROW):
		var over := _relay(by, quick + 0.1, base, base_there, last)
		if over < INF:
			ends = maxf(over, base_there) + 1.7
			return
		leaves = minf(leaves, quick + 0.6)
	var near := best > 1 and arrives_near(leaves + fly, base_there)
	if near:
		_into(last, base)
	var arrives := _throw_at(by, leaves, cover, _take(cover, base, from, "tag" if near else "catch"), "tag" if near else "catch", last if near else "")
	close_call = near
	if close_call:
		_call(base, arrives, false)
	moment = arrives
	spot = BASES[base]
	ends = maxf(arrives, base_there) + 1.7


## A runner on his way to that base slides into it instead of standing up.
func _into(key: String, base: int) -> void:
	var track: ManTrack = men[key]
	if track.legs.is_empty():
		return
	var leg: Dictionary = track.legs[-1]
	var points: PackedVector3Array = leg["points"]
	if base == 4 and points[-1].distance_to(BASES[4]) > 2.0 and track.legs.size() > 1:
		# He doesn't run on past home then.
		track.legs.pop_back()
		leg = track.legs[-1]
		points = leg["points"]
	if points[-1].distance_to(BASES[base]) > 1.0:
		return
	var over := points.slice(1)
	over[-1] = BASES[base] - (BASES[base] - BASES[base - 1]).normalized() * SHORT
	var off: float = leg["from"]
	track.slide(off, over, leg["fast"], _style(key, 0.10 if base == 4 else 0.25, 0.0 if base == 4 else 0.30))


## Which way he slides: each man has his own, and changes it now and then. No dice of the play are thrown for it.
func _style(key: String, heads: float, pops: float) -> String:
	var luck := float(absi(hash([who[key].id, key, int(men[key].home.x * 10.0), int(pitch.get("from", 0.0) * 1000.0)])) % 1000) / 1000.0
	return "_head" if luck < heads else "_pop" if luck < heads + pops else ""


## When a runner's foot got to the bag in a slide.
func _slid(key: String) -> float:
	for act in men[key].acts:
		if act["move"] == "slide":
			return act["at"]
	return -INF


## A runner comes in on the far side of the bag, away from the man who waits there.
func _beside(key: String, time: float, by: Vector3) -> void:
	men[key].asides.append([time - 1.6, time - 0.5, ends + 9.0, ends + 10.0, by])


func arrives_near(a: float, b: float) -> bool:
	return absf(a - b) < 0.6


## How far somebody is in taking the ball out of his own glove with his bare hand: 0 to 1, when he has it. He takes this long at most.
func takes(key: String, time: float, long := 0.26) -> float:
	for i in range(1, ball.size()):
		var row: Dictionary = ball[i]
		if row["at"] > time and ball[i - 1]["at"] <= time:
			if row.get("by", "") != key or row["how"] != "hand" or ball[i - 1].get("by", "") != key:
				return 0.0
			var span := minf(long, float(row["at"]) - float(ball[i - 1]["at"]))
			return clampf(1.0 - (float(row["at"]) - time) / maxf(span, 0.02), 0.0, 1.0)
	return 0.0


## The glove that has the ball in less than that time, or nothing.
func taken_soon(time: float, less: float) -> Dictionary:
	for row in ball:
		if row["at"] > time:
			return row if row["at"] < time + less and row.get("how", "") == "glove" else {}
	return {}


## Where the ball is: { at, by, how } or { at }.
func ball_at(time: float) -> Dictionary:
	var now: Dictionary = ball[0]
	for row in ball:
		if row["at"] <= time:
			now = row
	if now.has("points"):
		return {"at": BallFlight.place(now["points"], time - float(now["at"])), "row": now}
	return {"by": now["by"], "how": now["how"], "row": now}
