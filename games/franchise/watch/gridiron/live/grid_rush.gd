class_name GridRush
extends RefCounted
## Made by tools/football_live.mjs from prototypes/ball_sports/football/pass_rush.gd. Change that one, not this.
## How a rusher tries to beat the man who blocks him. What he can do decides what he tries: strong men with power moves go through him,
## quick hands go round him. A move sets up the next one, and a blocker who has seen a move before is ready for it. A move only frees
## his hands and wins him half a step or moves the blocker's weight back: whether he gets there is up to the bodies.

## Every move: what it takes and what stops it (shares of the ratings), how long it takes in seconds, for whom it is, and what it sets up.
## power: through him, not round him. edge: only from outside. heavy and tall: points for each 10 kg over 120 and each 5 cm over 1.92 m.
const MOVES := {
	"bull": {"takes": {"Power moves": 0.5, "Strength": 0.5}, "stops": {"Strength": 0.5, "Hand use": 0.25, "Pass block": 0.25}, "lasts": 1.10, "power": true, "heavy": 1.6, "tall": -0.8, "sets_up": ["push pull", "swim", "rip"]},
	"long arm": {"takes": {"Power moves": 0.65, "Strength": 0.35}, "stops": {"Strength": 0.4, "Hand use": 0.35, "Pass block": 0.25}, "lasts": 0.90, "power": true, "heavy": 0.3, "tall": 2.0, "sets_up": ["rip", "push pull"]},
	"push pull": {"takes": {"Power moves": 0.45, "Shed blocks": 0.25, "Strength": 0.3}, "stops": {"Footwork": 0.4, "Strength": 0.3, "Pass block": 0.3}, "lasts": 0.70, "heavy": 0.8, "tall": 0.0, "rare": -5.0, "sets_up": ["bull"]},
	"rip": {"takes": {"Power moves": 0.45, "Finesse moves": 0.35, "First step": 0.2}, "stops": {"Hand use": 0.4, "Footwork": 0.3, "Pass block": 0.3}, "lasts": 0.60, "heavy": 0.0, "tall": -0.8, "sets_up": ["spin", "swim"]},
	"swim": {"takes": {"Finesse moves": 0.75, "First step": 0.25}, "stops": {"Footwork": 0.35, "Hand use": 0.35, "Pass block": 0.3}, "lasts": 0.60, "heavy": -0.8, "tall": 1.5, "sets_up": ["bull", "rip"]},
	"swat": {"takes": {"Finesse moves": 0.7, "First step": 0.3}, "stops": {"Hand use": 0.5, "Footwork": 0.3, "Pass block": 0.2}, "lasts": 0.50, "heavy": -0.8, "tall": 0.0, "sets_up": ["spin", "bull"]},
	"speed": {"takes": {"First step": 0.4, "Speed": 0.25, "Finesse moves": 0.35}, "stops": {"Footwork": 0.6, "Pass block": 0.4}, "lasts": 0.90, "edge": true, "heavy": -2.5, "tall": 0.0, "sets_up": ["bull", "spin", "swim"]},
	"spin": {"takes": {"Finesse moves": 0.7, "First step": 0.3}, "stops": {"Footwork": 0.6, "Offensive IQ": 0.4}, "lasts": 1.10, "heavy": -2.0, "tall": -0.5, "rare": -11.0, "sets_up": ["bull"]}}
## A recorded spin move: how far round he is, and where his hands are from the middle of his chest. It goes to the right.
static var SPIN: Dictionary = JSON.parse_string(FileAccess.get_file_as_string((GridRush as Script).resource_path.get_base_dir() + "/clips/spin.json"))
## So many points better at a move make him try it 2.7 times as often.
const LIKES := 6.5
## So many points better than the blocker make it that much likelier to work, and how many points an even man lacks.
const EDGE := 11.0
static var EVEN := 15.0
## Points for a move that the last one has set up, at full football sense, and points off for each time the blocker has seen it.
const SET_UP := 9.0
const SEEN := 6.0
const FADES := 0.9
## Points off for everybody else who has his hands on him.
const DOUBLED := 14.0
## When in the move it is decided, as a share of it, and how long he leans on the blocker after one that failed, in seconds.
const DECIDED := 0.45
const STUCK := Vector2(0.75, 0.30)
## How hard a bull rush shoves, in newtons: at no strength, and for each point of strength and of power moves.
const SHOVES := Vector2(500.0, 9.0)
## How long a beaten blocker needs to get his weight and his feet back, in seconds.
const BEATEN := 0.75
## And how long he stands there when somebody has gone round him, in seconds, for one with bad feet and one with perfect feet.
const LUNGES := Vector2(0.75, 0.30)

## What each is doing: id -> { move, by, began, side, done, won, last, rests }.
var doing := {}
## How often a blocker has seen each move: "blocker move" -> times. Somebody who plays more than one down hands it on, and it fades.
var seen := {}
## Everything that was tried: { time, man, by, move, won }.
var tried := []
## Blocker id -> { until, back }: beaten, and how fast he goes back, in m/s.
var beaten := {}


static func skill(man: GridBody, move: String) -> float:
	return _sum(man, MOVES[move]["takes"])


static func _sum(man: GridBody, shares: Dictionary) -> float:
	var sum := 0.0
	for name: String in shares:
		sum += man.rating(name, 60.0) * shares[name]
	return sum


## How much he likes a move, in points: what he is good at, how he is built, what the last one set up and what the blocker knows by now.
func likes(man: GridBody, by: GridBody, move: String, last: String, edge: bool) -> float:
	var m: Dictionary = MOVES[move]
	if m.get("edge", false) and not edge:
		return -99.0
	var points := skill(man, move) + m.get("rare", 0.0) as float
	points += (man.weight - 120.0) * 0.1 * m["heavy"] + (man.size * 1.85 - 1.92) * 20.0 * m["tall"]
	var knows := man.rating("Defensive IQ", 60.0) * 0.01
	if last != "":
		if move in MOVES[last]["sets_up"]:
			points += SET_UP * knows
		elif move == last:
			points -= SET_UP * knows
	return points - SEEN * knows * knowing(by, move)


func _picks(snap: GridSnap, man: GridBody, by: GridBody, last: String, edge: bool) -> String:
	var all := []
	var most := -99.0
	for move: String in MOVES:
		if move == "speed" and last != "":
			continue
		var p := likes(man, by, move, last, edge)
		all.append([move, p])
		most = maxf(most, p)
	var sum := 0.0
	for one: Array in all:
		one[1] = exp((one[1] - most) / LIKES) if one[1] > -90.0 else 0.0
		sum += one[1]
	var luck := snap.dice.of("rush").randf() * sum
	for one: Array in all:
		luck -= one[1]
		if luck <= 0.0:
			return one[0]
	return "bull"


## How much better he is at this move than the blocker is against it, in points.
func edge_of(snap: GridSnap, man: GridBody, by: GridBody, move: String, last: String) -> float:
	var knows := by.rating("Offensive IQ", 60.0) * 0.01
	var points := skill(man, move) - _sum(by, MOVES[move]["stops"])
	points -= SEEN * knows * knowing(by, move)
	if last != "" and move in MOVES[last]["sets_up"]:
		points += SET_UP * man.rating("Defensive IQ", 60.0) * 0.01
	if MOVES[move].get("power", false):
		points += (man.weight - by.weight) * 0.10
	for other: GridBody in snap.crowd.men:
		if other.team == by.team and other != by and not other.limp and snap.crowd.hands_on(other, man) > 0:
			points -= DOUBLED
	return points


## How ready he is for a move by now: from 0 to 3 times seen, more doesn't help.
func knowing(by: GridBody, move: String) -> float:
	return minf(seen.get("%d %s" % [by.id, move], 0.0), 3.0)


## What was seen on the downs before, a little forgotten.
func remembers(before: Dictionary) -> void:
	for key: String in before:
		seen[key] = before[key] * FADES


## His side: outside for who comes from there, otherwise where there is more room beside the blocker.
func _side(snap: GridSnap, man: GridBody, by: GridBody, way: Vector3, edge: bool) -> float:
	var best := 1.0
	var most := -9.0
	for side: float in [1.0, -1.0]:
		var out := Vector3.UP.cross(way) * side
		var there := by.middle + out * 0.9
		var room := 2.5
		for other: GridBody in snap.crowd.men:
			if other != man and other != by and not other.limp:
				room = minf(room, other.middle.distance_to(there))
		room += out.dot(man.middle - by.middle) * 1.5 + snap.dice.of("rush").randf() * 0.6
		if edge and out.z * man.middle.z > 0.0:
			room += 1.2
		if room > most:
			most = room
			best = side
	return best


## One step of a man who wants the quarterback. False: nobody is in his way, he just runs.
func rushes(snap: GridSnap, man: GridBody, by: GridBody, goal: Vector3) -> bool:
	var gap := goal - man.middle
	gap.y = 0.0
	var way := gap.normalized()
	var to_him := by.middle - man.middle
	to_him.y = 0.0
	var far := to_him.length()
	var now: Dictionary = doing.get(man.id, {})
	if far > 2.0 or to_him.dot(way) < 0.10 * far and far > 0.5:
		return false
	var edge := man.place in ["LE", "RE", "LOLB", "ROLB"] and absf(man.middle.z) > 2.5
	if now.is_empty() or now["by"] != by.id or snap.time >= now["rests"]:
		var last: String = now.get("move", "")
		var move := _picks(snap, man, by, last, edge)
		now = {"move": move, "by": by.id, "began": -1.0, "side": _side(snap, man, by, way, edge), "done": false, "won": false, "last": last, "rests": 99.0, "face": 0.0}
		doing[man.id] = now
	var m: Dictionary = MOVES[now["move"]]
	if now["began"] < 0.0 and far < (1.9 if now["move"] == "speed" else 1.25):
		now["began"] = snap.time
		now["face"] = atan2(to_him.x, to_him.z)
	var u: float = (snap.time - now["began"]) / m["lasts"] if now["began"] >= 0.0 else 0.0
	if u >= DECIDED and not now["done"]:
		_decides(snap, man, by, now)
	if u >= 1.0 and now["rests"] > 90.0:
		var knows := man.rating("Defensive IQ", 60.0) * 0.01
		now["rests"] = snap.time + (0.0 if now["won"] else lerpf(STUCK.x, STUCK.y, knows))
	_moves(snap, man, by, now, u, way, to_him, far)
	return true


func _decides(snap: GridSnap, man: GridBody, by: GridBody, now: Dictionary) -> void:
	var points := edge_of(snap, man, by, now["move"], now["last"]) - EVEN
	now["done"] = true
	now["won"] = snap.dice.of("rush").randf() < 1.0 / (1.0 + exp(-points / EDGE))
	tried.append({"time": snap.time, "man": man.id, "by": by.id, "move": now["move"], "won": now["won"]})
	var key := "%d %s" % [by.id, now["move"]]
	seen[key] = (seen.get(key, 0.0) as float) + 1.0
	if not now["won"]:
		return
	var power: bool = MOVES[now["move"]].get("power", false)
	beaten[by.id] = {"who": man.id, "power": power, "since": snap.time, "until": snap.time + BEATEN, "back": clampf(1.6 + points * 0.03, 1.2, 2.8) if power else 0.0}
	if not power:
		# His hands are off, and for a moment he gets no new hold.
		for hold in snap.crowd.holds:
			if hold.on == man and hold.man == by:
				hold.most = 0.0
		snap._shed[Vector2i(by.id, man.id)] = snap.time


## Arms, height and steps of every move. `u` runs from 0 to 1.
func _moves(snap: GridSnap, man: GridBody, by: GridBody, now: Dictionary, u: float, way: Vector3, to_him: Vector3, far: float) -> void:
	var side: float = now["side"]
	var out := Vector3.UP.cross(way) * side
	# The hand next to the blocker when he goes by, and the other one. The blocker's shoulder on that side.
	var near := 1 if side > 0.0 else 0
	var free := 1 - near
	var theirs := 0 if (by.x[3] - by.x[4]).dot(out) > 0.0 else 1
	var shoulder := by.x[3 + theirs]
	var beats: bool = now["won"]
	var failed: bool = now["done"] and not beats
	man.pose = "block"
	man.drives = true
	man.lean = 0.60
	man.low = 0.82
	man.face = atan2(to_him.x, to_him.z)
	if now["began"] < 0.0 or failed and now["move"] != "bull":
		# On the way to him, or stopped: hands inside, feet driving, and he thinks of the next one.
		man.work(by, way, 3.0 if now["began"] < 0.0 else 2.2)
		snap._hands_on(man, by)
		return
	var by_him := (way * 3.4 + out * 2.6).limit_length(4.4)
	match now["move"]:
		"bull":
			# Lower than he is, both hands on his chest, and straight back into the quarterback.
			man.low = 0.76
			man.lean = 0.70
			man.work(by, way, 3.4 if beats else 2.6)
			snap._hands_on(man, by)
			_shoves(snap, man, by, 1.5 if beats else 1.0, GridSnap.ARMS_OUT - 0.06)
		"long arm":
			# One stiff arm in the middle of his chest: longer than both of his. The other hand stays free.
			man.low = 0.80
			man.work(by, way + out * 0.25, 3.2 if beats else 2.4)
			man.hand_to[near] = by.chest() - to_him.normalized() * 0.16
			man.hand_to[free] = man.chest() + out * 0.30 * man.size + way * 0.25 + Vector3.DOWN * 0.10
			_shoves(snap, man, by, 1.3 if beats else 0.9, GridSnap.ARMS_OUT + 0.10)
		"push pull":
			if u < DECIDED:
				man.low = 0.78
				man.work(by, way, 3.0)
				snap._hands_on(man, by)
				_shoves(snap, man, by, 0.9, GridSnap.ARMS_OUT)
			else:
				# The blocker leans against him: he pulls him on and steps past.
				man.lean = 0.35
				man.want = by_him
				man.hand_to[near] = shoulder - to_him.normalized() * 0.14 + Vector3.DOWN * 0.08
				man.hand_to[free] = man.chest() + out * 0.20 + way * 0.28 + Vector3.DOWN * 0.12
		"rip":
			# The near arm comes from his hip up under the blocker's arm.
			man.low = 0.77
			man.want = by_him if u > 0.2 else way * 2.5
			if u < 0.35:
				man.hand_to[near] = man.hips() + way * 0.28 - out * 0.16
				man.hand_to[free] = by.x[5 + theirs]
			else:
				man.hand_to[near] = shoulder + way * 0.16 + Vector3.UP * lerpf(-0.18, 0.16, smoothstep(0.35, 0.75, u))
		"swim":
			# The free hand clubs his arm aside, the near one goes over the top of his shoulder and down behind it.
			man.low = 0.92
			man.lean = 0.30
			man.want = by_him if u > 0.2 else way * 2.5
			if u < 0.40:
				man.hand_to[free] = by.x[5 + theirs]
				man.hand_to[near] = man.x[3 + near] + Vector3.UP * 0.32 * man.size + way * 0.16
			else:
				var over := smoothstep(0.40, 0.85, u)
				man.hand_to[near] = shoulder + Vector3.UP * lerpf(0.26, -0.02, over) + way * lerpf(0.02, 0.28, over)
		"swat":
			# Both hands down on his wrists, and past him while they are away.
			man.low = 0.84
			man.lean = 0.40
			man.want = by_him if u > 0.35 else way * 2.5
			if u < 0.62:
				var down := Vector3.DOWN * 0.22 * smoothstep(0.25, 0.60, u) - out * 0.14 * smoothstep(0.25, 0.60, u)
				var higher := 1 if by.x[7].distance_to(man.x[7]) + by.x[8].distance_to(man.x[8]) > by.x[8].distance_to(man.x[7]) + by.x[7].distance_to(man.x[8]) else 0
				man.hand_to[0] = by.x[7 + higher] + Vector3.UP * 0.05 + down
				man.hand_to[1] = by.x[8 - higher] + Vector3.UP * 0.05 + down
		"speed":
			# Round him in an arc, low, with the near shoulder dipped under his hands.
			man.pose = "run"
			man.drives = false
			man.low = 0.80
			man.lean = 0.45
			var bends := smoothstep(0.35, 1.0, u)
			man.want = (way * lerpf(4.0, 5.6, bends) + out * lerpf(4.2, 1.0, bends)).limit_length(man.top * 0.85)
			man.face = atan2(man.want.x, man.want.z)
			if far < 1.3:
				man.hand_to[near] = man.chest() + way * 0.30 - out * 0.05 + Vector3.DOWN * 0.22
		"spin":
			# A step at him, then all the way round on the near foot with his back to him.
			man.low = 0.88
			man.lean = 0.15
			man.want = way * 2.0 + out * 2.4
			var k: float = clampf(u, 0.0, 1.0) * (SPIN["turn"].size() - 1)
			var i: int = mini(int(k), SPIN["turn"].size() - 2)
			man.face = (now["face"] as float) + side * TAU * lerpf(SPIN["turn"][i], SPIN["turn"][i + 1], k - i)
			for h in 2:
				# To the left it is the same the other way round.
				var from: Array = SPIN["right" if (h == 1) == (side < 0.0) else "left"][i]
				man.hand_to[h] = man.chest() + man.facing * (Vector3(from[0] * -side, from[1], from[2]) * man.size)
	if beats and not MOVES[now["move"]].get("power", false) and now["move"] != "spin" and u > 0.65:
		# Hips through, eyes on the quarterback.
		man.face = atan2(way.x, way.z)


func _shoves(snap: GridSnap, man: GridBody, by: GridBody, share: float, arms: float) -> void:
	if snap.crowd.hands_on(man, by) > 0 or man.x[7].distance_to(by.chest()) < 0.40 or man.x[8].distance_to(by.chest()) < 0.40:
		snap.crowd.prop_off(man, by, arms * (man.size + by.size) * 0.5, share * (SHOVES.x + SHOVES.y * (man.rating("Strength", 60.0) + man.rating("Power moves", 60.0))))


## Has this rusher just gone round him?
func gone_by(by: GridBody, man: GridBody, time: float) -> bool:
	var b: Dictionary = beaten.get(by.id, {})
	return not b.is_empty() and b["who"] == man.id and not b["power"] and time < b["since"] + lerpf(LUNGES.x, LUNGES.y, by.rating("Footwork", 60.0) * 0.01)


## How much of his strength a blocker has just now, 0 to 1, and how fast he is going back, in m/s.
func left_of(by: GridBody, time: float) -> Vector2:
	var b: Dictionary = beaten.get(by.id, {})
	if b.is_empty() or time > b["until"]:
		return Vector2(1.0, 0.0)
	return Vector2(0.45, b["back"])
