class_name GridSnap
extends RefCounted
## Made by tools/football_live.mjs from prototypes/ball_sports/football/snap.gd. Change that one, not this.
## One football play, live: 22 men who see, decide and run, a ball, and nothing written down beforehand about how it ends.
## The offense goes towards +x, the ball is snapped at 0, 0. Its left is -z.

const STEP := 1.0 / 60
const FIELD := 24.38
## How many passes are called short and how many deep, as a share: in the professional league about one in nine goes 20 yards or further.
const SHORT := 0.64
const DEEP := 0.17
## Position, how many yards back (minus) or ahead, and to the side.
const OFFENSE: Array = [["LT", -0.9, -3.3], ["LG", -0.7, -1.65], ["C", -0.55, 0.0], ["RG", -0.7, 1.65], ["RT", -0.9, 3.3], ["TE", -0.9, 5.0], ["QB", -5.0, 0.0], ["HB", -5.6, -1.9], ["WR", -0.8, -19.0], ["WR", -1.3, -10.5], ["WR", -0.8, 17.5]]
const DEFENSE: Array = [["LE", 0.95, 4.4], ["DT", 0.85, 0.9], ["DT", 0.85, -1.2], ["RE", 0.95, -4.4], ["MLB", 4.9, 0.4], ["LOLB", 4.6, 4.0], ["ROLB", 4.6, -4.4], ["CB", 6.5, -19.0], ["SS", 10.0, -8.5], ["CB", 6.5, 17.5], ["FS", 12.0, 5.0]]
## The ways the offense lines up: where the tight end, the back and the three receivers stand, as above, with the tight end on the right.
## Seven men are on the line, and a receiver outside the tight end stands off it, or the tight end couldn't go out for a pass.
const FORMATIONS := {
	"doubles": [["TE", -0.9, 5.0], ["HB", -5.6, -1.9], ["WR", -0.8, -19.0], ["WR", -1.8, -10.5], ["WR", -1.8, 17.5]],
	"trips": [["TE", -0.9, 5.0], ["HB", -5.6, -1.9], ["WR", -0.8, -17.5], ["WR", -1.8, 11.0], ["WR", -1.8, 18.5]],
	"twins": [["TE", -0.9, 5.0], ["HB", -7.2, 0.0], ["WR", -0.8, -18.0], ["WR", -1.8, -13.0], ["WR", -1.9, 9.5]],
	"tight": [["TE", -0.9, 5.0], ["HB", -5.6, 1.9], ["WR", -0.8, -10.5], ["WR", -1.9, -7.6], ["WR", -1.9, 9.0]],
	"spread": [["TE", -0.9, 9.0], ["HB", -5.6, 1.9], ["WR", -0.8, -20.0], ["WR", -1.8, -9.0], ["WR", -1.8, 20.0]],
	"back behind": [["TE", -0.9, 5.0], ["HB", -7.2, 0.0], ["WR", -0.8, -16.0], ["WR", -1.9, -8.5], ["WR", -1.8, 16.0]],
}
const BUILD := {"QB": [75, 220], "HB": [70, 212], "WR": [73, 200], "TE": [77, 250], "LT": [78, 316], "LG": [76, 314], "C": [75, 306], "RG": [76, 316], "RT": [77, 318],
	"LE": [77, 272], "DT": [75, 312], "RE": [77, 268], "LOLB": [75, 246], "MLB": [73, 238], "ROLB": [75, 246], "CB": [71, 194], "FS": [72, 202], "SS": [73, 210]}
const KNOWS := {
	"QB": ["Throw power", "Short accuracy", "Deep accuracy", "Speed", "Reading defenses", "Offensive IQ"], "HB": ["Speed", "Acceleration", "Break tackle", "Catching", "Vision", "Offensive IQ"],
	"WR": ["Speed", "Acceleration", "Catching", "Route running", "Offensive IQ"], "OL": ["Strength", "Run block", "Pass block", "Footwork", "Hand use", "Offensive IQ"],
	"DL": ["Strength", "Power moves", "First step", "Tackling", "Play recognition", "Defensive IQ"], "LB": ["Speed", "Tackling", "Hit power", "Shed blocks", "Play recognition", "Defensive IQ"],
	"DB": ["Speed", "Acceleration", "Man coverage", "Tackling", "Ball skills", "Defensive IQ"]}
## How fast the usual man of a place is, as a rating; everybody else's is what the prototype gives all of them. An estimate from 40-yard times.
const FAST := {"WR": 88.0, "CB": 88.0, "FS": 86.0, "SS": 85.0, "HB": 87.0, "TE": 80.0, "MLB": 79.0, "LOLB": 80.0, "ROLB": 80.0, "QB": 76.0}

var crowd := GridCrowd.new()
var ball := GridBall.new()
var dice: BseStreams
var kind := "run"
var tick := 0
var time := -1.0
var snapped := false
var thrown := false
var over := -1.0
var result := ""
var carrier: GridBody
## The referee: a body like the others. He watches from behind the offense and stays out of the way.
var official: GridBody
## All the officials, the referee first: with him the umpire behind the offense, one on each sideline at the ball, and one deep.
## How thick a head is with the helmet on it: the shell is 12 cm wide from its middle, 15 deep, and has a cage in front.
const HELMET := 0.145

var officials: Array[GridBody] = []
var _call := {}
## What a defender can tell apart after a play, and how common each of them is.
enum {RUN_INSIDE, RUN_OUTSIDE, PASS, PLAY_ACTION}
static var USUAL := PackedFloat32Array([0.28, 0.17, 0.42, 0.13])
## What he expects before the snap, by his number: what, how far he goes on it, how much earlier he moves, how long a wrong guess holds him
## up, and whether he jumps at it. Empty for a play that stands alone. Nothing in here comes from what was really called.
var expects := {}
## When the quarterback pulled the ball back out of the runner's arms.
var _faked := -1.0
## Since when the linemen come off the ball as they do for a run. Everybody can see that, and it is what linebackers look at first.
var _fires := -1.0
## How both teams line up in this play, and on which side the tight end is: 1 right, -1 left.
var formation := ""
var front := ""
var strong := 1.0
## Where everybody stood at the snap, by his number.
var _stood := PackedVector3Array()
var target: GridBody
var aims := Vector3.ZERO
var arrives := 0.0
var spot := 0.0
var log: Array = []
var _job := {}
var _routes := {}
## What was called: how far downfield the pass is meant to go, in metres, and who is looked at first.
var _depth := 0.0
var _first := -1
## Who slows down for the turn of his route.
var _brakes := {}
## Where at the line a run is meant to go through, in metres to the side.
var _gap := 0.0
## Who tore himself loose from whom, blocker first, and when.
var _shed := {}
## How the rushers try to beat their blockers.
var rush := GridRush.new()
## What the defense plays, and how. How many yards the offense has to its end zone.
var coverage := GridCoverage.new()
var to_go := 100.0
var _loose_since := -1.0
## The team that fell on a loose ball, or -1.
var recovered := -1
var _broke := {}
var _lane := 0.0
## How good each of the thirteen ways looks to him beyond what it is.
var _seen := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
var _run_to := Vector3.ZERO
var _hand_off := -1.0
var _wind := -1.0
## Where his feet are when he starts to throw, and when the ball left his hand.
var _feet_then: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _threw := -1.0
var _to_him := Vector3.RIGHT
var _steps_to := Vector3.INF
## The ball is still in the center's hand on its way back between his legs, until this long after the start.
const SNAPS := 0.09
const SNAP_FROM := Vector3(-0.38, 0.42, 0)
var _in_snap := false
## The throw: the front foot steps, then the hips turn, then the arm comes.
const STEPS_IN := 0.22
static var THROW := _throw_clip()
const LETS_GO := 0.48
## Held before this moment of the throw, he can't throw any more.
const ARM_GOES := 0.20
var _covers_up := false
## Whether the passer runs with it himself, and for how long nobody has had him.
var _scrambles := false
var _gets_loose := 0.0
var _free_for := 0.0
## How far across his chest his free hand goes along with the ball before it lets go, in metres from the middle.
const REACHES_OVER := 0.10
## After the ball has left: when his arm has come through and he stands balanced again.
const RECOVERS := 0.42
var _tried := {}
## Defenders who have seen where the ball is.
var _saw := {}
## Since when a tackler has hold of the runner, by his id.
var _has_since := {}
var _wrapped := {}
## How hard each tackler came in, in m/s, and what is left of the runner's stand against all who have him, from 0 to 1.
var _hit_with := {}
var _gone := 0.0
## When the passer was caught with the ball, in seconds.
var _caught_at := -1.0
## When a hand last had the passer. Pulled about he can't throw: he has to find his feet and his man anew, which takes this long, in seconds,
## with an Offensive IQ of 0 and of 100; estimates.
var _tugged := -9.0
const FINDS_FEET := Vector2(0.95, 0.60)
var nearest_hands := [99.0, 0.0, 0.0]
var _snap_goal := Vector3.ZERO
## The deepest overlap of two men, the worst bone, knee and neck, and the hardest push, over the whole play.
var worst := {"overlap": 0.0, "what": "", "bone": 0.0, "knee": 0.0, "neck": 0.0, "ball": 0.0}
var checks := false
## How many looks there were, and how many found two men more than 10 and more than 20 mm inside each other.
var looks := Vector3i.ZERO
var _stuck := 0.0
## Where he was when he last gained ground, in yards the way he goes.
var _stuck_at := -99.0
## A catch counts once he has come down in the field with a foot.
var _foot_in := true
var _furthest := -99.0


## Which way the one with the ball wants to go: 1 for the offense, -1 for a defender who caught it.
func _way() -> float:
	return -1.0 if ball.holder and ball.holder.team == 1 else 1.0


func _verdict(man: GridBody, yards: float) -> String:
	if man.team == 1 and recovered < 0:
		return "intercepted, brought back to %.1f yards" % yards
	return "%s, %.1f yards" % ["pass caught" if result == "caught" else "sack" if man.place == "QB" and not (_scrambles and yards > 0.0) else "run", yards]


## `call` sets what a drive keeps from play to play: "teams", the number the players are made from, and "formation", "strong" and "gap".
func _init(seed_used := 1, play := "run", call := {}) -> void:
	dice = BseStreams.new(seed_used)
	kind = play
	_call = call
	if call.has("surface"):
		crowd.surface = call["surface"]
		ball.surface = crowd.surface
	rush.remembers(call.get("moves_seen", {}))
	var people := BseStreams.new(call.get("teams", seed_used))
	to_go = call.get("to_go", 100.0)
	var lines := _line_up()
	for team in 2:
		for row: Array in lines[team]:
			var place: String = row[0]
			var group := place
			if place in ["LT", "LG", "C", "RG", "RT", "TE"]: group = "OL"
			elif place in ["LE", "DT", "RE"]: group = "DL"
			elif place in ["LOLB", "MLB", "ROLB"]: group = "LB"
			elif place in ["CB", "FS", "SS"]: group = "DB"
			var its := {}
			for key: String in KNOWS[group]:
				its[key] = clampf(people.of("ratings").randfn(FAST.get(place, 79.0) if key in ["Speed", "Acceleration"] else 79.0, 5 if key in ["Speed", "Acceleration"] else 7), 50, 99)
			its["Change of direction"] = clampf(people.of("cuts").randfn(FAST.get(place, 62.0) - 4.0, 7), 40, 99)
			if place == "TE":
				its["Catching"] = 74.0
			if group == "DL":
				# One wins with strength, the next with quick hands.
				var hands := people.of("rush").randfn(0, 9)
				its["Shed blocks"] = its["Power moves"]
				its["Finesse moves"] = clampf(its["Power moves"] + hands, 40, 99)
				its["Power moves"] = clampf(its["Power moves"] - hands, 40, 99)
			# No two men of a place are built alike.
			var taller := clampi(roundi(people.of("bodies").randfn(0, 1.2)), -3, 3)
			var heavier := clampf(1.0 + taller * 0.018 + people.of("bodies").randfn(0, 0.035), 0.88, 1.13)
			var its_own: Array = call["men"][team][crowd.men.size() - team * 11] if call.has("men") else [BUILD[place][0] + taller, roundf(BUILD[place][1] * heavier), its]
			var man := crowd.add(GridBody.new(place, its_own[0], its_own[1], its_own[2]))
			man.thick[3] = HELMET
			man.team = team
			match group:
				"OL", "DL":
					_lineman(man)
					if man.id - 11 in coverage.front.get("stands", []):
						man.pose = "wait"
						man.lean = 0.78
						man.low = 0.83
				"QB":
					man.pose = "gun"
					man.lean = 0.24
					man.low = 0.95
					man.front = 0
					man.splits = Vector2(0.06, 0.06)
					man.wider = 0.07
				"HB", "LB", "DB":
					man.pose = "wait"
					# Those who cover stand higher and on their toes: they have to be off with the receiver.
					man.lean = 0.60 if group == "DB" else 0.85
					man.low = 0.88 if group == "DB" else 0.84
					man.wider = 0.05
					if place == "CB":
						_upright(man)
						man.low = 0.90
				_:
					_upright(man)
			man.stand_at(Vector3(row[1] * 0.9144, 0, row[2] * 0.9144), PI / 2 if team == 0 else -PI / 2)
	for row: Array in [["R", 73, 205, Vector3(-12.5, 0, 4.6)], ["U", 72, 214, Vector3(-12.0, 0, -5.4)], ["DJ", 71, 190, Vector3(0.0, 0, -FIELD - 0.7)], ["LJ", 74, 198, Vector3(0.0, 0, FIELD + 0.7)], ["BJ", 70, 184, Vector3(21.0, 0, 1.5 * strong)]]:
		var man := crowd.add(GridBody.new(row[0], row[1], row[2], {"Speed": 55.0}))
		man.team = 2
		man.pose = "ready"
		man.lean = 0.12
		man.low = 0.96
		var at: Vector3 = row[3]
		man.stand_at(at, -PI / 2 if at.x > 10.0 else PI / 2 if at.x < -5.0 else (0.0 if at.z < 0.0 else PI))
		officials.append(man)
	official = officials[0]
	for man in crowd.men:
		_stood.append(man.middle)
	carrier = null
	_closes = null
	ball.holder = null
	ball.at = Vector3(0, GridBall.WIDE, 0)
	ball.turn = Basis(Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1))
	# The center has a hand on it before he snaps it.
	man_at("C").hand_to[1] = ball.at + Vector3(0, 0.07, 0)
	_assign()
	# Inside, off tackle or outside, to either side.
	var hole := dice.of("call").randf()
	_gap = _call["gap"] if _call.has("gap") else (0.9 if hole < 0.40 else 3.6 if hole < 0.76 else 7.0) * (1.0 if dice.of("call").randf() < 0.5 else -1.0)


## The defenders bring along what they remember (BseRecall, by their number). They only see the formation.
func remember(minds: Dictionary) -> void:
	for man in crowd.men:
		if minds.has(man.id):
			var mind: BseRecall = minds[man.id]
			mind.expects(cue(), -1, USUAL)
			expects[man.id] = {"what": mind.what, "stage": mind.stage(), "early": clampf(mind.early(), 0.0, 1.0), "fooled": clampf(mind.fooled(), 0.0, 1.0), "jumps": mind.decides(dice.of("guess").randf())}


func cue() -> int:
	return FORMATIONS.keys().find(formation)


## What came, for those who saw it, once the play is over.
func came() -> int:
	return PLAY_ACTION if kind == "fake" else PASS if kind == "pass" else RUN_INSIDE if absf(_gap) < 2.0 else RUN_OUTSIDE


## The offense sells a run: really, or until the quarterback has pulled the ball back.
func _sells_run() -> bool:
	return kind == "run" or kind == "fake" and (_faked < 0.0 or time < _faked + 0.12)


## Both teams' places for this play. The offense picks its formation and its strong side, and the defense stands over it: each corner
## across from his receiver, a safety over the third one, the other safety on the side that is left.
func _line_up() -> Array:
	var luck := dice.of("formation")
	formation = FORMATIONS.keys()[luck.randi_range(0, FORMATIONS.size() - 1)]
	formation = _call.get("formation", formation)
	luck.randi()
	strong = 1.0 if luck.randf() < 0.5 else -1.0
	strong = _call.get("strong", strong)
	# The defense sees who comes out, not what is called, and answers with a call of its own.
	var shell := dice.of("shell")
	coverage.calls(_call["defense"] if _call.has("defense") else GridCalls.pick(shell.randf(), GridCalls.situation(_call.get("down", 1), _call.get("need", 10), int(to_go)), -1, -1, false, formation in ["spread", "doubles", "trips"]))
	var ours: Array = OFFENSE.duplicate(true)
	for k in 5:
		var row: Array = FORMATIONS[formation][k]
		ours[[5, 7, 8, 9, 10][k]] = [row[0], row[1], row[2] * strong]
	var theirs: Array = DEFENSE.duplicate(true)
	front = GridCalls.CALLS[coverage.name]["front"]
	# The one in the middle of the linebackers stands over the gap the tackles leave.
	theirs[4][1] = luck.randf_range(4.3, 5.2)
	# On the tight end, but never far from the line.
	theirs[5][1] = luck.randf_range(4.0, 4.9)
	theirs[5][2] = minf(absf(ours[5][2]) - 0.8, 6.4) * strong
	theirs[6][1] = luck.randf_range(4.0, 4.9)
	theirs[6][2] = luck.randf_range(-5.2, -3.8) * strong
	theirs[7] = ["CB", luck.randf_range(5.6, 7.4), ours[8][2] * 0.98]
	theirs[9] = ["CB", luck.randf_range(5.6, 7.4), ours[10][2] * 0.98]
	theirs[8] = ["SS", luck.randf_range(8.0, 11.0), ours[9][2] * 0.85]
	# One safety in the middle, or both of them deep with half the field each.
	theirs[10] = ["FS", luck.randf_range(12.0, 14.5), -signf(ours[9][2]) * (5.5 if luck.randf() < 0.6 else 1.0)]
	# Helmets stay out of the length of the ball between the lines, and not only hips; only the center's may be over it.
	for k in 6:
		ours[k][1] -= 0.10 if ours[k][0] == "C" else 0.26
	for k in 4:
		theirs[k][1] += 0.26
	coverage.lines_up(theirs, ours, strong, _call.get("hides", 0.5), shell, to_go)
	return [ours, theirs]


## How a lineman waits for the snap. Back level and the weight over the hand; the left side puts the left hand down and the right side the
## right one. Tackles and ends often stand up with their hands on their thighs, and the inner two of the defense now and then put both down.
func _lineman(man: GridBody) -> void:
	var luck := dice.of("stances")
	var own := luck.randf()
	var deep := luck.randf_range(-1.0, 1.0)
	man.hand = 1
	man.lean = 1.58 + deep * 0.05
	man.low = 0.69 + deep * 0.02
	match man.place:
		"C":
			man.pose = "ready"
			man.lean = 1.60
			man.low = 0.69
			return
		"LT", "LG": man.hand = 0
		"RE": man.hand = 0 if strong > 0.0 else 1
		"LE": man.hand = 1 if strong > 0.0 else 0
		"DT": man.hand = int(own * 7.0) % 2
	man.pose = "three"
	if man.place == "DT" and own < 0.28:
		man.pose = "four"
	elif man.place in ["LT", "RT", "TE"] and own < 0.50 or man.place in ["LE", "RE"] and own < 0.30:
		man.pose = "wait"
		man.lean = 0.78 + deep * 0.06
		man.low = 0.83 + deep * 0.02


## How a receiver or a corner waits: one foot up, the other back on its ball, the weight over the front one, and every man his own way.
func _upright(man: GridBody) -> void:
	var luck := dice.of("upright stances")
	man.pose = "split"
	man.front = luck.randi_range(0, 1)
	man.splits = Vector2(luck.randf_range(0.14, 0.20), luck.randf_range(0.30, 0.42))
	man.lean = luck.randf_range(0.42, 0.62)
	man.low = luck.randf_range(0.91, 0.94)
	man.arms_wait = luck.randi_range(0, 2)


func man_at(place: String, which := 0) -> GridBody:
	for man in crowd.men:
		if man.place == place:
			if which == 0:
				return man
			which -= 1
	return null


## Who blocks whom: whoever is nearest first, then linebackers.
func _assign() -> void:
	var free: Array[GridBody] = []
	for man in crowd.men:
		if man.team == 1 and man.middle.x < 6.0 and absf(man.middle.z) < 6.0:
			free.append(man)
	for man in crowd.men:
		if man.team == 0 and (man.place in ["LT", "LG", "C", "RG", "RT"] or man.place == "TE" and kind == "run"):
			var best: GridBody
			for other in free:
				if best == null or _cost(man, other) < _cost(man, best):
					best = other
			_job[man.id] = best
			free.erase(best)
	# The line talks it over: two swap when that is better for both together, and nobody takes a far one while a worse one comes free.
	var line: Array = _job.keys()
	var better := true
	var rounds := 0
	while better and rounds < 20:
		better = false
		rounds += 1
		for i in line.size():
			var man := crowd.men[line[i]]
			for j in range(i + 1, line.size()):
				var mate := crowd.men[line[j]]
				var now := _pays(man, _job[man.id]) + _pays(mate, _job[mate.id])
				if _pays(man, _job[mate.id]) + _pays(mate, _job[man.id]) < now - 0.01:
					var had: GridBody = _job[man.id]
					_job[man.id] = _job[mate.id]
					_job[mate.id] = had
					better = true
			for other: GridBody in free.duplicate():
				if _pays(man, other) < _pays(man, _job[man.id]) - 0.01:
					free.erase(other)
					if _job[man.id]:
						free.append(_job[man.id])
					_job[man.id] = other
					better = true
	_job[8] = man_at("CB", 0)
	_job[9] = man_at("SS")
	_job[10] = man_at("CB", 1)


## What it costs to give this blocker that man, less what it is worth to have him blocked: a lineman more than a linebacker, and whoever
## stands near the hole more than one on the far side.
func _pays(man: GridBody, other: GridBody) -> float:
	if other == null:
		return 0.0
	var close := 0.0 if kind != "run" else maxf(4.0 - absf(other.middle.z - _gap), 0.0) * 0.5
	return _cost(man, other) - ((9.5 if kind == "run" else 7.0) if other.place in ["LE", "DT", "NT", "RE"] or kind == "run" and other.middle.x < ON_LINE else 3.5 + close)


func _cost(man: GridBody, other: GridBody) -> float:
	var aside := absf(other.middle.z - man.middle.z)
	# Who stands on the line is in the backfield before a blocker comes from far beside him: the one next to him has to take him.
	if kind == "run" and other.middle.x < ON_LINE:
		aside += maxf(aside - 2.0, 0.0) * 3.0
	return aside + maxf(other.middle.x, 0.0) * 0.3


## How far a run blocker keeps his middle on the runner's side of the man he blocks, in metres, when he is good at it.
const INSIDE := 0.55
## Nearer to the ball than this, in metres, a defender counts as on the line.
const ON_LINE := 2.0


func step() -> void:
	tick += 1
	time += STEP
	if not snapped and time >= 0.0:
		snapped = true
		man_at("C").foot_to = [Vector3.INF, Vector3.INF]
		var qb := man_at("QB")
		_snap_goal = qb.chest() + Vector3(0.38, -0.12, 0)
		_in_snap = true
		_note("snap")
	if _in_snap:
		var k := clampf(time / SNAPS, 0.0, 1.0)
		ball.at = Vector3(0, GridBall.WIDE, 0).lerp(SNAP_FROM, k * k)
		if k >= 1.0:
			_in_snap = false
			var how := GridBall.aim(SNAP_FROM, _snap_goal, 11.5)
			ball.throw_it(SNAP_FROM, how["with"], 250)
	coverage.looks(self)
	if snapped:
		_think()
	if ball.holder and (ball.how == 1 and ball.holder.place != "QB" and (ball.holder.limp or over >= 0.0) or ball.how != 0 and ball.holder.limp):
		# Going down with it, and afterwards: he pulls it in.
		ball.arm = 1 if ball.how == 2 else (ball.holder as GridBody).tucks
		if ball.holder.place != "QB" or ball.pulled_in(0.60 * (time - over) if over >= 0.0 else 0.0):
			ball.regrip(0)
	if ball.holder:
		ball.carried()
	if not snapped:
		# The center has his hand on it before anybody moves.
		var center := man_at("C")
		center.hand_to[1] = ball.at + Vector3(0, 0.07, 0)
		# And once he is down over it his feet stay where they are.
		if time > -0.5:
			for i in 2:
				if not center.foot_to[i].is_finite() and center.x[13 + i].y < 0.095:
					center.foot_to[i] = Vector3(center.x[13 + i].x, 0.09, center.x[13 + i].z)
	_arms_slide()
	_hindered()
	_is_tackled()
	_open_hands()
	crowd.tick(STEP, _ball_step)
	_after()


func _ball_step(h: float) -> void:
	if not snapped or _in_snap:
		return
	if ball.holder:
		ball.carried()
		for man in crowd.men:
			if man != ball.holder:
				ball.parts_from(man)
		return
	var parts := maxi(ceili(ball.speed.length() * h / 0.03), 1)
	for i in parts:
		ball.fly(h / parts)
		if _closes:
			if _closed():
				return
			continue
		ball.ground()
		for man in crowd.men:
			# The center just let go of it and his arms are still round it.
			if time < 0.25 and man.team == 0 and man.place != "QB":
				continue
			if thrown and man.place == "QB":
				continue
			if _catch(man):
				return
			ball.meet(man, h)


## Both hands have to be at the ball, and he has to see it. Then it is his hands against how hard it comes.
func _catch(man: GridBody) -> bool:
	if ball.touched_ground or man.limp or _tried.has(man.id):
		return false
	if not (man == target or man.place == "QB" and not thrown or man.team == 1 and thrown):
		return false
	var near := maxf(ball.at.distance_to(man.x[7]), ball.at.distance_to(man.x[8]))
	if man == target and near < nearest_hands[0]:
		nearest_hands = [near, (ball.at - man.x[2]).dot(man.facing.z), ball.at.y]
	var closest := minf(ball.at.distance_to(man.x[7]), ball.at.distance_to(man.x[8]))
	# Both hands at it, or against his chest with one.
	var chest_catch := closest < 0.26 and near < 0.55 and ball.at.distance_to(man.chest().lerp(man.hips(), 0.3)) < 0.42
	# With one hand, when the other doesn't get there: that works now and then, and mostly he only tips it.
	var one_hand := near > 0.32 and not chest_catch
	if (one_hand and closest > 0.13) or (ball.at - man.x[2]).dot(man.facing.z) < -0.05:
		return false
	if one_hand and (ball.speed - man.speed).dot(ball.at - man.chest()) < 0.0 and man == target:
		# The other hand may still come: he waits as long as it is on its way to him.
		return false
	var hard := (ball.speed - man.speed).length()
	var hands := man.rating("Catching", man.rating("Ball skills", 80.0) - 25.0)
	var chance := clampf(0.60 + hands * 0.0045 - maxf(hard - 18.0, 0.0) * 0.012 - (0.15 if man.dazed > 0.0 else 0.0), 0.05, 0.99)
	if one_hand:
		chance *= 0.45
	if man == target and ball.speed.y < 0.0:
		# Somebody at his shoulder takes his eyes and a hand off it, worst on a long one that comes down over them both.
		var beside := 9.0
		var spoils := 0.0
		for other in crowd.men:
			if other.team == 1 and not other.limp and other.chest().distance_to(ball.at) < beside:
				beside = other.chest().distance_to(ball.at)
				spoils = other.rating("Ball skills", 55.0)
		chance *= 1.0 - smoothstep(1.9, 0.8, beside) * (0.20 + 0.003 * spoils) * (1.0 + 0.5 * smoothstep(1.2, 2.2, time - _threw))
	if man.team == 1:
		# Most balls a defender gets to he knocks away.
		chance *= 0.62 if not _call.has("blind") else 1.0
	if man.place == "QB":
		chance = 0.995
	_tried[man.id] = true
	if dice.of("hands").randf() > chance:
		_note("%s gets hands on it and drops it" % man.place)
		# It comes off his hands.
		ball.speed = man.speed + (ball.speed - man.speed) * -0.12 + Vector3(0, 1.4, 0)
		ball.turning += Vector3(dice.of("hands").randfn(0, 0.02), 0, dice.of("hands").randfn(0, 0.02))
		return false
	_closes = man
	_closes_at = time
	_closes_far = 9.0
	return _closed()


## Whose hands close on it now: it still flies until it is in them.
var _closes: GridBody
var _closes_at := 0.0
var _closes_far := 9.0


func _closed() -> bool:
	var man := _closes
	var one := ball.outside(man.x[7])
	var two := ball.outside(man.x[8])
	var far := minf(one, two)
	var side := man.facing.x * (GridBall.WIDE + 0.02)
	man.hand_to[0] = _in_front(man, ball.at + ball.speed * 0.02 + side)
	man.hand_to[1] = _in_front(man, ball.at + ball.speed * 0.02 - side)
	if far > 0.03 and far < _closes_far and time < _closes_at + 0.08 and not man.limp:
		_closes_far = far
		return false
	_closes = null
	ball.taken_by(man, 1)
	if man.place != "QB":
		_note("%s catches it at %.0f yards" % [man.place, man.middle.x / 0.9144])
		carrier = man
		_furthest = -99.0
		result = "caught" if man.team == 0 else "intercepted"
		_foot_in = false
		_run_to = _flat(man.speed)
		_lane = 0.0 if man.team == 0 else PI
	else:
		_note("the quarterback has it")
	return true


func _note(what: String) -> void:
	log.append({"what": what, "time": time})


func _after() -> void:
	if checks and tick % 2 == 0:
		var now := crowd.deepest()
		looks += Vector3i(1, int(now["deep"] > 0.010), int(now["deep"] > 0.020))
		if now["deep"] > worst["overlap"]:
			worst["overlap"] = now["deep"]
			worst["what"] = now["what"]
	if checks:
		for man in crowd.men:
			worst["bone"] = maxf(worst["bone"], man.strain())
			worst["knee"] = maxf(worst["knee"], man.wrong_knee())
			worst["neck"] = maxf(worst["neck"], man.neck())
	if over >= 0.0 or not snapped:
		return
	if ball.holder:
		var man := ball.holder
		spot = ball.at.x / 0.9144
		# Held and no longer gaining ground: the whistle goes, also when he still sways to and fro. So it does for whoever lies on top of others.
		if spot * _way() > _stuck_at + 0.25 or not man.limp and (crowd.held(man) == 0 or man == man_at("QB")) or _flat(man.speed).length() > STILL_GOES:
			_stuck = 0.0
			_stuck_at = spot * _way()
		else:
			_stuck += STEP
		_furthest = maxf(_furthest, spot * _way())
		if not _foot_in:
			for i in 2:
				_foot_in = _foot_in or absf(man.x[13 + i].z) < FIELD - SHOE and man.x[13 + i].y < man.ground[13 + i] + 0.03
		if not _foot_in and _steps_out(man):
			over = time
			_note("%s comes down out of bounds: incomplete" % man.place)
			result = "incomplete"
		elif _on_ground(man):
			over = time
			_note("%s is down after %.1f yards" % [man.place, spot])
			if man == man_at("QB") and man.team == 0 and not _sells_run():
				# Whoever has him comes down with him.
				for hold in crowd.holds:
					if hold.on == man and hold.man.team == 1 and not hold.man.limp and hold.man.speed.length() > 1.0:
						hold.man.goes_down(crowd.now)
			result = "fumble, %s has it" % ["the offense", "the defense"][recovered] if recovered >= 0 else _verdict(man, spot)
		elif _stuck > STOPPED:
			over = time
			_note("%s is stopped, forward progress %.1f yards" % [man.place, _furthest * _way()])
			result = _verdict(man, _furthest * _way())
		elif _steps_out(man) or absf(ball.at.x) > 48.0:
			over = time
			_note("out of bounds after %.1f yards" % spot)
			result = "out after %.1f yards" % spot if man.team == 0 else _verdict(man, spot)
	elif thrown and ball.touched_ground:
		over = time
		_note("incomplete")
		result = "incomplete"


## A foot that touches the line or what lies beyond it is out, wherever the ball is. In the air over it he is still in.
const SHOE := 0.05
func _steps_out(man: GridBody) -> bool:
	for i in 2:
		if absf(man.x[13 + i].z) > FIELD - SHOE and man.x[13 + i].y < man.ground[13 + i] + 0.03:
			return true
	return false


## Down is who touches the ground with a knee, an elbow or his body. Hands and feet don't count.
func _on_ground(man: GridBody) -> bool:
	for i in [0, 1, 2, 3, 4, 5, 6, 9, 10, 11, 12]:
		if man.x[i].y < man.ground[i] + 0.012:
			return true
	return false


# --- Heads ---

func _think() -> void:
	if _fires < 0.0 and time > 0.0 and time < 1.2:
		var goes := 0
		for i in 5:
			goes += int(crowd.men[i].middle.x > _stood[i].x + 0.35)
		if goes >= 3:
			_fires = time
	var qb := man_at("QB")
	var hb := man_at("HB")
	for man in crowd.men:
		if man.limp:
			man.want = Vector3.ZERO
			if man.rises < 0:
				# Whoever he was after has gone on: his arms reach for nobody, unless what follows gives them somebody to hold now.
				man.hand_to = [Vector3.INF, Vector3.INF]
				man.hugs = false
			# Nobody stays down who can get up; whoever still holds on to the runner or lies under somebody can't yet.
			if (man != ball.holder and not _lies_on(man) or over >= 0.0 and time > over + LIES_FOR) and crowd.now > man.down_at + lerpf(0.45, 0.15, man.hurries) and tick % 6 == 0 and (ball.holder == null or crowd.hands_on(man, ball.holder) == 0):
				man.get_up()
			continue
		man.drives = false
		man.in_both = false
		man.elbows = Vector3.INF
		man.elbow_ways = [Vector3.INF, Vector3.INF]
		man.coils = 0.0
		man.tilts = Vector3.ZERO
		man.hand_to[0] = Vector3.INF
		man.hand_to[1] = Vector3.INF
		man.hugs = false
		man.dips = false
		if over >= 0.0:
			_after_whistle(man)
			_keeps_to_grass(man)
			continue
		if man.team == 2:
			_officiate(man)
		elif _is_loose() and _falls_on_it(man):
			continue
		elif ball.holder and ball.holder.team == 1:
			_turnover(man)
		elif man.team == 0:
			_offense(man, qb, hb)
		else:
			_defense(man, qb, hb)
		_room(man)
		_not_into_his_own(man)
		_keeps_to_grass(man)
	# Nobody carries a man who has lost his feet.
	if ball.holder != null:
		for hold in crowd.holds:
			if hold.on == ball.holder and hold.man.team != hold.on.team and not _in_pocket(ball.holder):
				hold.lifts = LIFTS if hold.on.limp else LIFTS_UP
	# Who goes down with him keeps squeezing until they both lie there.
	if over < 0.0 and ball.holder != null and _in_pocket(ball.holder):
		for hold in crowd.holds.duplicate():
			if hold.man.limp and hold.on == ball.holder and hold.man.team != hold.on.team and crowd.hands_on(hold.man, hold.on) == 1:
				_other_arm(hold.man, ball.holder, hold)
		_grabs_legs(ball.holder)
	if KEEPS_ON > 0.0 and over < 0.0 and ball.holder != null and not _in_pocket(ball.holder):
		for hold in crowd.holds.duplicate():
			if hold.man.limp and hold.on == ball.holder and hold.man.team != hold.on.team:
				if crowd.hands_on(hold.man, hold.on) == 1:
					_other_arm(hold.man, ball.holder, hold)
				hold.man.hand_to[hold.hand] = _slides_round(hold.man, ball.holder, hold)
				hold.man.hugs = true
				if crowd.hands_on(hold.man, hold.on) < 2 or hold.man.middle.y < hold.on.middle.y - UNDER_HIM:
					continue
				crowd.pull_in(hold.man, hold.on, hold.part, hold.most * ARMS_PULL * KEEPS_ON)
				_closes_round(hold, ball.holder)
	_keeps_arms_round()
	if over >= 0.0:
		for i in range(crowd.holds.size() - 1, -1, -1):
			# He lies there, so the arms round him go loose and don't drag him up off the grass again. But they stay where they are.
			var hold := crowd.holds[i]
			var lies: bool = hold.man.limp and hold.on.limp and hold.on == ball.holder
			if lies:
				hold.lifts = 0.0
				hold.rests = true
				hold.most = maxf(hold.most * 0.90, RESTS)
			else:
				hold.most *= LOOSENS
			if time > over + (ARMS_STAY if lies else 0.25):
				crowd.holds.remove_at(i)


## How long after the whistle the men of a tackle lie there before they get up, how long the arms stay round the runner, in seconds, and how
## hard arms hold that only rest on him, in newtons. Estimates; the times from Madden 13, where both stay down for about a second.
const LIES_FOR := 0.9
const ARMS_STAY := 0.7
const RESTS := 120.0
const STAYS_BY := 900.0
## Who had him and went down with him, and where his arms go: round him, even where a hand was torn off.
var _down_with := {}


func _lies_on(man: GridBody) -> bool:
	return _down_with.has(man.id)


## Who brings a man down doesn't stay standing over him: this long after the runner has lost his feet, in seconds, the nearest two who have
## him or lean on him give up their own feet too. Their weight is part of the tackle. Estimates.
const GIVES_UP_FEET := 0.12
const TOUCHES := 0.12


func over_or(otherwise: float) -> float:
	return over if over >= 0.0 else otherwise


func _go_along(has: GridBody) -> void:
	var near: Array[GridBody] = []
	var down := 0
	for man in crowd.men:
		if man.team != 1 - has.team:
			continue
		if man.limp:
			down += int(_down_with.has(man.id))
		elif crowd.hands_on(man, has) > 0 or _has_since.has(man.id) and _body_gap(man, has) < TOUCHES:
			near.append(man)
	near.sort_custom(func(a: GridBody, b: GridBody) -> bool: return crowd.hands_on(a, has) * 10.0 - _body_gap(a, has) > crowd.hands_on(b, has) * 10.0 - _body_gap(b, has))
	for man: GridBody in near.slice(0, maxi(0, 2 - down)):
		var part := 2
		for hold in crowd.holds:
			if hold.man == man and hold.on == has:
				part = hold.part
		man.goes_down(crowd.now)
		_down_with[man.id] = part


## A runner who is going down covers the ball with his free hand as well, as far as that hand can get there.
func _covers_ball(has: GridBody) -> void:
	var has_it := 0 if has.x[7].distance_to(ball.at) < has.x[8].distance_to(ball.at) else 1
	var k := 1 - has_it
	for i in 2:
		has.hand_to[i] = Vector3.INF
	if _in_pocket(has) or has.rises >= 0:
		return
	var from := has.x[3 + k]
	var to := ball.at + (from - ball.at).normalized() * 0.11
	has.hand_to[k] = from + (to - from).limit_length((has.long[15 + k] + has.long[17 + k]) * 0.9)
	has.hugs = true


## Whoever brought him down lands with his arms round him and leaves them there. Nobody lets go in mid-fall to prop himself up.
func _keeps_arms_round() -> void:
	var has: GridBody = ball.holder
	if has == null or not has.limp:
		_down_with.clear()
		return
	for hold in crowd.holds:
		if hold.on == has and hold.man.team != has.team and hold.man.limp:
			_down_with[hold.man.id] = hold.part
	if crowd.now > has.down_at + GIVES_UP_FEET and time < over_or(INF) + 0.1:
		_go_along(has)
	_covers_ball(has)
	if over >= 0.0 and time <= over + STEP * 1.5:
		# The runner has landed, and whoever still has both arms round him comes down with him.
		for man in crowd.men:
			if man.team == 1 - has.team and not man.limp and crowd.hands_on(man, has) == 2 and _lands_with(man, has):
				man.goes_down(crowd.now)
				_down_with[man.id] = 2
	if over >= 0.0 and time > over + ARMS_STAY:
		return
	for man in crowd.men:
		if not man.limp or not _down_with.has(man.id) or man.rises >= 0:
			continue
		if crowd.hands_on(man, has) > 0 or _body_gap(man, has) < 0.3:
			# His chest stays against him: arms that hold are bent, and only who lies away from him would have to stretch them.
			crowd.pull_in(man, has, _down_with[man.id], lerpf(STAYS_BY, 0.0, smoothstep(0.25, ARMS_STAY, time - over)) if over >= 0.0 else STAYS_BY, true)
		for k in 2:
			var held := false
			for hold in crowd.holds:
				held = held or hold.man == man and hold.hand == k
			if held and over < 0.0 and not _in_pocket(has):
				continue
			var part: int = _down_with[man.id]
			for hold in crowd.holds:
				if hold.man == man and hold.hand == k and hold.on == has:
					part = hold.part
			var at := BseSolid.nearest(man.x[3 + k], man.x[3 + k], has.x[GridBody.PARTS[part * 2]], has.x[GridBody.PARTS[part * 2 + 1]])
			var mid := has.x[GridBody.PARTS[part * 2]].lerp(has.x[GridBody.PARTS[part * 2 + 1]], at.y)
			if man.x[3 + k].distance_to(mid) > ARMS_LENGTH * man.size:
				continue
			# From his own side round the far side of him, in whatever way the two of them lie.
			var far := (mid - man.chest()).normalized()
			var own := (man.x[3 + k] - man.x[4 - k]).slide(far).normalized()
			var past := smoothstep(0.02, 0.10, (man.x[7 + k] - mid).dot(far) + 0.06)
			man.hand_to[k] = mid + (own * lerpf(1.0, 0.5, past) + far * lerpf(0.2, 0.9, past)) * (BseCrowd.skin_of(has, part) + 0.04)
			man.hand_to[k].y = maxf(man.hand_to[k].y, man.ground[7 + k] + 0.05)
			_opens_elbows(man)
			man.hugs = true
			if not held and (over < 0.0 or time < over + 0.3):
				crowd.take_hold(man, k, has, RESTS * 2.0, ON_SHINS if part >= 10 else ON_HIM, 0.05)
				if over >= 0.0 and not crowd.holds.is_empty() and crowd.holds.back().man == man:
					crowd.holds.back().rests = true


## Behind the sidelines stand his team, benches and a wall. Whoever runs out sees them coming: he brakes and turns along the line in time.
func _keeps_to_grass(man: GridBody) -> void:
	var side := signf(man.middle.z)
	var out := man.speed.z * side
	var room := GRASS - absf(man.middle.z)
	if room > 14.0 or man.want.z * side <= 0.0 and out <= 0.0:
		return
	# So fast he may still go and stop in the room that is left.
	var may := sqrt(2.0 * BRAKES * maxf(room - 0.25 * maxf(out, 0.0) * 0.3, 0.0))
	if room <= 0.0:
		man.want.z = -side * 1.5
	elif maxf(out, man.want.z * side) > may:
		var spare := maxf(out, man.want.z * side) - may
		# He bends off along the line, which takes less room than stopping dead.
		man.want.z = side * (may - minf(spare * 2.5, may + 4.0))
		var along := signf(man.speed.x) if absf(man.speed.x) > 0.3 else float(_way())
		man.want.x = along * maxf(absf(man.want.x), minf(spare * 1.5, 4.5))
		man.face = atan2(man.want.x, man.want.z)
		# Stopping takes his weight back and down, his feet go out ahead of it.
		var hard := smoothstep(0.0, 2.5, spare) * smoothstep(1.0, 4.0, out)
		man.lean = lerpf(man.lean, SITS_BACK, hard)
		man.low = lerpf(man.low, SITS_LOW, hard)


## Where the men on the sidelines begin, with room for a shoulder, and how hard a man brakes before them, in m/s2.
const GRASS := 28.9
const BRAKES := 3.6
const SITS_BACK := -0.22
const SITS_LOW := 0.88


## A runner doesn't run up the back of his own man, nor into one who is driven across his way. He takes off so much speed that he comes to
## him softly: a good one sees it earlier.
const SEES_BACKS := Vector2(0.16, 0.30)
const CROSSES := 0.6
## How hard a runner brakes for a back in front of him, in m/s2; an estimate.
const BRAKES_BEHIND := 4.0
## Passing closer than this, in metres from middle to middle, two men of the same side run into each other.
const SHOULDERS := 0.85
func _runs_behind(man: GridBody) -> void:
	var fast := man.want.length()
	if fast < 2.0:
		return
	var way := man.want / fast
	for other in crowd.men:
		if other.team != man.team or other == man or other.limp:
			continue
		var to := _flat(other.middle - man.middle)
		var ahead := to.dot(way)
		var at := to.normalized()
		var by := man.want - _flat(other.speed)
		var soon := to.dot(by) / maxf(by.length_squared(), 0.04)
		if ahead > 0.1 and soon > 0.0 and soon < CROSSES and (to - by * soon).length() < 0.80 and at.dot(way) < 0.85:
			# He comes from the side: only what brings the two together is too much.
			var closing := by.dot(at) - 0.8 - maxf(_body_gap(man, other) - 0.10, 0.0) / lerpf(SEES_BACKS.y, SEES_BACKS.x, man.rating("Offensive IQ") * 0.01)
			if closing > 0.0:
				man.want -= at * closing
				fast = minf(fast, man.want.length())
				way = man.want.normalized() if fast > 0.5 else way
			continue
		# He may want to go round him already, but his weight still goes where it went.
		var goes := _flat(man.speed) - _flat(other.speed)
		var until := to.dot(goes) / maxf(goes.length_squared(), 0.04)
		var hits := until > 0.0 and until < CROSSES and (to - goes * until).length() < SHOULDERS
		if (ahead < 0.1 or ahead > 3.0 or (to - way * ahead).length() > 0.55) and not hits:
			continue
		var room := maxf(_body_gap(man, other) - 0.10, 0.0)
		var sees := lerpf(SEES_BACKS.y, SEES_BACKS.x, man.rating("Offensive IQ") * 0.01)
		# No faster than his feet can still take off in the room that is left.
		fast = minf(fast, maxf(_flat(other.speed).dot(way), 0.0) + 0.8 + minf(room / sees, sqrt(2.0 * BRAKES_BEHIND * room)))
	man.want = way * fast


## Whoever stands against a man of his own doesn't push on into him, whatever is behind him: he keeps the speed that one has, and goes round.
const AGAINST := 0.15
func _not_into_his_own(man: GridBody) -> void:
	if man.team > 1 or over >= 0.0 or man == ball.holder and _in_pocket(man):
		return
	for other in crowd.men:
		if other == man or other.team != man.team or other.limp or _body_gap(man, other) > AGAINST:
			continue
		var to := _flat(other.middle - man.middle).normalized()
		var into := man.want.dot(to) - maxf(_flat(other.speed).dot(to), 0.0)
		if into > 0.0:
			man.want -= to * into


## A blocker on his way to somebody never goes through his own runner. Who would be in his way within this time, in seconds, stops and
## steps out of his lane, to the side he is on.
const SEES_HIM_COME := 0.8
func _clears_the_lane(man: GridBody) -> bool:
	var has := ball.holder
	if has == null or has == man or has.team != man.team or _in_pocket(has) or man.drives or over >= 0.0:
		return false
	var runs := _flat(has.speed)
	var to := _flat(man.middle - has.middle)
	if runs.length() < 2.5 or to.length() > 6.0 or to.dot(runs) < 0.0:
		return false
	var by := runs - _flat(man.speed)
	var soon := clampf(to.dot(by) / maxf(by.length_squared(), 0.04), 0.0, SEES_HIM_COME)
	if soon >= SEES_HIM_COME or (to - by * soon).length() > 1.0:
		return false
	var lane := runs.normalized()
	var side := Vector3(lane.z, 0, -lane.x)
	man.want = side * (signf(to.dot(side)) if absf(to.dot(side)) > 0.02 else 1.0) * minf(man.top, 5.0) + lane * 1.0
	return true


## Whoever runs looks where he runs: he goes round a man he would run into, and round one who lies there. Not round the one he
## is after: the runner he tackles, or the man he blocks.
func _room(man: GridBody) -> void:
	if man == ball.holder and over < 0.0:
		_runs_behind(man)
	var fast := man.want.length()
	# The runner is going down and others have him: whoever comes late doesn't run into the pile.
	if over < 0.0 and ball.holder and ball.holder.limp and man != ball.holder and crowd.held(ball.holder) > 0 and crowd.hands_on(man, ball.holder) == 0 and not man.drives:
		if _steps_off(man):
			return
	if _clears_the_lane(man):
		return
	if fast < 2.5 or man == ball.holder or man.drives or man.pose == "block":
		return
	# With a runner to stop nobody goes round a blocker: he takes him on.
	var fights := ball.holder != null and ball.holder.place != "QB"
	var aside := Vector3.ZERO
	for other in crowd.men:
		if other == man or other == ball.holder and other.team != man.team and over < 0.0 or fights and other.team != man.team and not other.limp:
			continue
		var to := _flat(other.middle - man.middle)
		var far := to.length()
		if far > 6.0 or far < 0.01:
			continue
		# When are they closest, and how far apart is that? Beside each other they also need room for elbows and strides.
		var by := _flat(man.speed - other.speed)
		var soon := clampf(to.dot(by) / maxf(by.length_squared(), 0.04), 0.0, 0.8)
		var miss := to - by * soon
		var needs := 1.15 if other.limp else 0.95
		if miss.length() >= needs:
			continue
		var way := man.want / fast
		var side := Vector3(way.z, 0, -way.x)
		var off := miss.dot(side)
		# Always the same way round when he is straight ahead.
		var turn := -signf(off) if absf(off) > 0.02 else (1.0 if man.id % 2 else -1.0)
		if miss.dot(way) > -0.35:
			aside += side * turn * (needs - miss.length()) / needs * (1.0 - soon * 0.6)
	if aside != Vector3.ZERO:
		man.want = (man.want + aside.limit_length(1.0) * minf(fast, 6.0) * 0.8).limit_length(fast)


## A ball that somebody dropped and that nobody has: not a pass, that is over when it touches the ground.
func _is_loose() -> bool:
	return snapped and ball.holder == null and not thrown and ball.touched_ground


## The three nearest of each team go for it and fall on it. Who sees it late starts late. False for everybody else.
func _falls_on_it(man: GridBody) -> bool:
	var way := _flat(ball.at - man.middle)
	var nearer := 0
	for other in crowd.men:
		if other.team == man.team and other != man and not other.limp and _flat(ball.at - other.middle).length() < way.length():
			nearer += 1
	if nearer > 2:
		return false
	if _loose_since < 0.0:
		_loose_since = time
	if time < _loose_since + 0.45 - man.rating("Offensive IQ" if man.team == 0 else "Defensive IQ") * 0.003:
		return false
	man.pose = "run"
	# He slows down on the last steps: nobody bends down to the ground at a run.
	var far := way.length()
	_go(man, ball.at + ball.speed * 0.2, 0.6 + far * 1.2, ball.at)
	# Down to the ball while he still comes, both hands to it.
	man.low = lerpf(0.55, 0.92, smoothstep(0.5, 1.6, far))
	man.lean = lerpf(1.0, 0.30, smoothstep(0.4, 1.5, far))
	if far < 1.3:
		var side := man.facing.x * 0.09
		man.hand_to[0] = ball.at + side
		man.hand_to[1] = ball.at - side
		if minf(ball.at.distance_to(man.x[7]), ball.at.distance_to(man.x[8])) < 0.24 and ball.speed.length() < 6.0:
			ball.taken_by(man, 1)
			carrier = man
			_note("%s falls on the loose ball" % man.place)
			recovered = man.team
			man.goes_down(crowd.now)
	return true


## Whistle: everybody eases up, looks where the ball is, and then jogs back to his own huddle.
func _after_whistle(man: GridBody) -> void:
	man.foot_to = [Vector3.INF, Vector3.INF]
	man.lean = 0.06
	man.low = 0.99
	var since := time - over
	# Everybody comes down from the play in his own way: hands on the hips, on the knees or just hanging.
	var own := man.id * 0.618 - floorf(man.id * 0.618)
	man.pose = "carry" if man == ball.holder else "run"
	if man != ball.holder and since > 0.35 + own * 0.5 and man.speed.length() < 1.2:
		man.pose = "hips" if own < 0.34 else "wait" if own < 0.55 else "loose"
		if man.pose == "wait":
			man.lean = 0.55
			man.low = 0.90
	if man.team == 2:
		_after_play(man, own)
		return
	if _steps_off(man):
		return
	# Nobody turns round the moment the whistle goes, and not all at once.
	if since < 1.1 + own or crowd.held(man) > 0:
		# Whoever still stands chest to chest with somebody lets go of him and steps back.
		var near := _nearest(man, 1 - man.team)
		if since > 0.25 and near and near.middle.distance_to(man.middle) < 1.05 and man != ball.holder:
			man.want = _flat(man.middle - near.middle).normalized() * 1.3
			man.face = atan2(near.middle.x - man.middle.x, near.middle.z - man.middle.z)
			if since < 0.3:
				_hands_on(man, near)
			return
		# He lets himself run out over some steps.
		var goes := _flat(man.speed)
		man.want = goes.move_toward(Vector3.ZERO, 0.38) if goes.length() > 0.7 else Vector3.ZERO
		# Not over those who lie there.
		if man.want != Vector3.ZERO:
			var fast := man.want.length()
			_gives_way(man)
			if fast > 1.9 and man.want.length() < fast:
				man.want = man.want.normalized() * maxf(man.want.length(), fast * 0.8)
		return
	var middle := Vector3(spot * 0.9144 + (-7.5 if man.team == 0 else 5.5), 0, clampf(ball.at.z, -3.0, 3.0))
	var turn := (man.id % 11) * TAU / 11.0
	var place := middle + Vector3(cos(turn), 0, sin(turn)) * 1.9
	if _flat(place - man.middle).length() < 0.35:
		man.want = Vector3.ZERO
		man.face = atan2(middle.x - man.middle.x, middle.z - man.middle.z)
		return
	_go(man, place, 2.3 + (man.id % 5) * 0.25)
	_gives_way(man)


## Nobody stays standing over, on or astride somebody who lies there: he steps back from him, unless he still has him in his hands. From how
## close on, in metres from his middle to the other one's trunk or legs, and how fast.
const STANDS_OVER := 0.75
const STEPS_OFF := 2.2


func _steps_off(man: GridBody) -> bool:
	if man == ball.holder or crowd.held(man) > 0:
		return false
	for hold in crowd.holds:
		if hold.man == man:
			return false
	var off := Vector3.ZERO
	for other in crowd.men:
		if other == man or not other.limp or _flat(other.middle - man.middle).length() > 2.0:
			continue
		var closest := Vector3.INF
		for part: int in [0, 3, 8, 9, 10, 11]:
			var a := _flat(other.x[BseAthlete.PARTS[part * 2]])
			var b := _flat(other.x[BseAthlete.PARTS[part * 2 + 1]])
			var from := _flat(man.middle) - Geometry3D.get_closest_point_to_segment(_flat(man.middle), a, b)
			if from.length() < closest.length():
				closest = from
		if closest.length() < STANDS_OVER:
			# Right over him he goes the way his own middle is from the other one's.
			var way := closest.normalized() if closest.length() > 0.08 else _flat(man.middle - other.middle).normalized()
			off += way * (STANDS_OVER - closest.length() + 0.1)
	if off.length() < 0.02:
		return _stops_short(man)
	man.want = off.normalized() * STEPS_OFF
	return true


## Whoever still comes at a run sees them lying there as far ahead as he needs to stop: he runs past beside them, or pulls up when they lie
## right in his way. How hard he can brake, in metres a second squared, and how much room he leaves them, in metres.
const PULLS_UP := 5.0
const LEAVES_ROOM := 0.85


func _stops_short(man: GridBody) -> bool:
	var goes := _flat(man.speed)
	var fast := goes.length()
	if fast < 1.5:
		return false
	var way := goes / fast
	var side := Vector3(way.z, 0, -way.x)
	var sees := fast * fast / (2.0 * PULLS_UP) + STANDS_OVER
	var left := -INF
	var right := INF
	var first := INF
	for other in crowd.men:
		if other == man or not other.limp:
			continue
		for i: int in [1, 2, 9, 10, 11, 12, 13, 14]:
			var to := _flat(other.x[i] - man.middle)
			var ahead := to.dot(way)
			if ahead < 0.0 or ahead > sees or absf(to.dot(side)) > LEAVES_ROOM:
				continue
			first = minf(first, ahead)
			left = maxf(left, to.dot(side))
			right = minf(right, to.dot(side))
	if first == INF:
		return false
	# How far he has to go aside to get past on either side of all of them.
	var by_left := left + LEAVES_ROOM
	var by_right := LEAVES_ROOM - right
	var least := minf(by_left, by_right)
	var turn := side if by_left < by_right else -side
	if least < first * 0.7:
		man.want = (way + turn * clampf(least / maxf(first - STANDS_OVER * 0.5, 0.2), 0.3, 1.2)).normalized() * fast * 0.85
	else:
		man.want = (turn * 0.5 - way) * 1.2
	return true


## After the whistle nobody pushes anybody: he goes round men who stand or lie in his way, and waits when there is no way round.
func _gives_way(man: GridBody) -> void:
	var goes := man.want.normalized()
	var off := Vector3.ZERO
	for other in crowd.men:
		if other == man:
			continue
		var from := _flat(man.middle - other.middle)
		if other.limp:
			for i: int in [1, 9, 11, 13, 14]:
				var gap := _flat(man.middle - other.x[i])
				if gap.length() < from.length():
					from = gap
		var far := from.length()
		if far > 1.3 or far < 0.01 or from.dot(goes) > 0.3:
			continue
		# Past him on the side he is already on, and away from him when he is close.
		var side := goes.cross(Vector3.UP) * (1.0 if from.dot(goes.cross(Vector3.UP)) >= 0.0 else -1.0)
		off += (side * 1.2 + from / far * 1.4) * smoothstep(1.3, 0.6, far)
	if off != Vector3.ZERO:
		man.want = (man.want + off * 1.6).limit_length(1.9)


## The referee stays behind the offense on the quarterback's throwing side and the umpire on the other, then both come after the play, never
## closer than a few strides. Those on the sidelines go along with the ball, and the deep one keeps everybody in front of him.
func _officiate(man: GridBody) -> void:
	man.pose = "run"
	man.lean = 0.12
	man.low = 0.96
	var watched := ball.holder.middle if ball.holder else ball.at
	var to := Vector3.ZERO
	match man.place:
		"R": to = Vector3(maxf(watched.x - 7.5, -12.5), 0, clampf(watched.z + 4.6, -20.0, 20.0))
		"U": to = Vector3(maxf(watched.x - 9.5, -12.0), 0, clampf(watched.z - 5.4, -20.0, 20.0))
		"DJ", "LJ":
			var side := -1.0 if man.place == "DJ" else 1.0
			# He gives way to who comes at him, and is a step behind the ball.
			to = Vector3(maxf(watched.x - 1.5, 0.0), 0, side * (FIELD + 0.7 + 2.2 * smoothstep(6.0, 2.0, FIELD - watched.z * side)))
		_: to = Vector3(maxf(maxf(watched.x + 11.0, _deepest_man().middle.x + 7.0), 21.0), 0, clampf(watched.z * 0.4, -9.0, 9.0))
	if _flat(to - man.middle).length() > 0.8:
		# Sideways he only goes in short steps; to run he turns the way he goes.
		var way := _flat(to - man.middle)
		var aside := way.normalized().dot(_flat(watched - man.middle).normalized()) < 0.6
		_go(man, to, 3.2 if aside and way.length() < 3.0 else 5.5 if man.place in ["R", "U"] else 7.0, watched if not aside or way.length() < 3.0 else null)
	else:
		man.want = Vector3.ZERO
		man.face = atan2(watched.x - man.middle.x, watched.z - man.middle.z)


## Whistle: the nearer one from the sidelines runs in and marks the spot, the referee and the umpire come up, the others stay where they see.
func _after_play(man: GridBody, own: float) -> void:
	man.pose = "run" if man.speed.length() > 1.0 else "loose"
	var x := spot * 0.9144
	var to := Vector3(x - 3.0, 0, clampf(ball.at.z, -12.0, 12.0) + 3.5)
	match man.place:
		"U": to = Vector3(x - 4.2, 0, clampf(ball.at.z, -12.0, 12.0) - 3.2)
		"DJ", "LJ":
			var side := -1.0 if man.place == "DJ" else 1.0
			to = Vector3(x, 0, side * FIELD)
			if ball.at.z * side > 0.0 or ball.at.z == 0.0 and side > 0.0:
				to.z = side * minf(absf(ball.at.z) + 3.5, FIELD)
		"BJ": to = Vector3(x + 9.0, 0, clampf(ball.at.z * 0.5, -8.0, 8.0))
	if time < over + own * 0.4 or _flat(to - man.middle).length() < 0.5:
		man.want = Vector3.ZERO
		man.face = atan2(ball.at.x - man.middle.x, ball.at.z - man.middle.z)
		return
	_go(man, to, 4.5)


func _flat(way: Vector3) -> Vector3:
	return Vector3(way.x, 0, way.z)


func _go(man: GridBody, to: Vector3, fast := 99.0, looks: Variant = null) -> void:
	var way := _flat(to - man.middle)
	man.want = way.normalized() * minf(minf(fast, man.top), way.length() * 4.0)
	var see: Vector3 = _flat(looks - man.middle) if looks != null else way
	if see.length() > 0.3:
		man.face = atan2(see.x, see.z)
	_brakes_first(man)


## Whoever still moves away from where he wants to go gets rid of that speed first, still looking the old way: turned round at once, his
## weight would be behind his feet and he would sit down.
func _brakes_first(man: GridBody) -> void:
	var goes := _flat(man.speed)
	if goes.length() < 1.5 or man.want.length() < 1.0 or man.flies >= 0.0:
		return
	if goes.normalized().dot(man.want.normalized()) < -0.45 and man.ahead().dot(Vector3(sin(man.face), 0, cos(man.face))) < 0.0:
		man.want = man.want.limit_length(1.5)
		man.face = atan2(man.ahead().x, man.ahead().z)


func _offense(man: GridBody, qb: GridBody, hb: GridBody) -> void:
	if man == ball.holder and man != qb:
		_run_with(man)
		return
	if man == qb:
		_quarterback(qb, hb)
	elif man == hb and kind == "fake" and _faked >= 0.0:
		# Into the line as if he had it, folded over nothing, then he blocks whoever comes.
		man.pose = "run"
		man.lean = 0.45
		man.low = 0.86
		if time < _faked + 0.55:
			man.want = Vector3(4.6, 0, clampf(_gap - man.middle.z, -2.0, 2.0))
			man.hand_to[0] = man.chest() + man.ahead() * 0.22 - man.facing.x * 0.06 + Vector3(0, -0.16, 0)
			man.hand_to[1] = man.chest() + man.ahead() * 0.24 + man.facing.x * 0.06 + Vector3(0, -0.08, 0)
		else:
			_block(man, _nearest(man, 1))
	elif man == hb and kind != "pass":
		# Past the quarterback on the side he stands on, then the hole. From behind him on the side away from it, so that he takes it on his way.
		var by := signf(_stood[hb.id].z) if absf(_stood[hb.id].z) > 0.5 else -signf(_gap)
		man.pose = "run"
		man.lean = 0.25
		man.low = 0.92
		if _hand_off < 0.0:
			if time > STARTS:
				# He comes to the quarterback's side early and takes the ball already running downfield, not across.
				var aside := qb.middle.z + (BESIDE + 0.10) * by - man.middle.z
				# Across only as fast as he can still turn upfield in time.
				man.want = Vector3(lerpf(4.6, 0.8, clampf((absf(aside) - 0.25) * 1.5, 0.0, 1.0)), 0, clampf(aside * 4.0 - man.speed.z * 0.6, -4.2, 4.2))
				man.face = atan2(4.0, -0.8 * by)
				if man.middle.distance_to(qb.middle) < 1.4:
					# The pocket: the elbow on the quarterback's side up and that forearm across his chest, the other arm below across his
					# belly. It is open to him, and closes when the ball is in it.
					# It goes under the arm on the quarterback's side.
					man.tucks = 1 if by < 0.0 else 0
					var nest := BseOval.tucked(man, man.tucks)
					var over := 1 - man.tucks
					var out := man.facing.x * (1.0 if man.tucks == 0 else -1.0)
					man.hand_to[over] = _from_below(man, nest[0], over)
					man.hand_to[man.tucks] = nest[0] + (Vector3.UP * 0.21 - out * 0.16 + man.facing.z * 0.03) * man.size
					man.elbow_ways[man.tucks] = (out * 0.85 + man.facing.z * 0.45 - Vector3.UP * 0.10).normalized()
	elif man.place in ["WR", "HB"] or man.place == "TE" and (kind == "pass" or kind == "fake"):
		# He runs his route until somebody has the ball, thrown to him or not.
		if kind == "run" or thrown and man != target and ball.holder:
			_block(man, _job.get(man.id, _nearest(man, 1)))
		elif man == hb and not thrown and _stays_in(man):
			_block(man, _job.get(man.id))
		else:
			_route(man)
	else:
		_block(man, _job.get(man.id) if _sells_run() else _protects(man, _job.get(man.id)))
		if _in_snap and man.place == "C":
			man.hand_to[1] = ball.at + Vector3(0, 0.07, 0)



## Who comes at the quarterback now and has nobody on him, as this blocker sees it; the nearest to him, or null.
func _free_rusher(man: GridBody, wide: float) -> GridBody:
	var best: GridBody
	var least := 99.0
	var qb := man_at("QB")
	for other in crowd.men:
		if other.team != 1 or other.limp or other.middle.x > 2.6 or other.middle.x < qb.middle.x - 0.5:
			continue
		if other.speed.dot(_flat(qb.middle - other.middle).normalized()) < 1.0 and other.middle.x > 1.6:
			continue
		var far := _flat(other.middle - man.middle).length()
		if absf(other.middle.z - man.middle.z) > wide or far >= least:
			continue
		var alone := true
		for mate in crowd.men:
			if mate != man and mate.team == 0 and mate != qb and not mate.limp and (crowd.hands_on(mate, other) > 0 or _job.get(mate.id) == other and _flat(mate.middle - other.middle).length() < 1.6):
				alone = false
		if alone:
			best = other
			least = far
	return best


## Whoever blocks for a pass lets a man go who only drops back, and looks for one who comes: first his own, then whoever is free beside him.
## How soon he sees that is a matter of football sense.
func _protects(man: GridBody, mine: GridBody) -> GridBody:
	var knows := man.rating("Offensive IQ", 60.0) * 0.01
	if mine and not mine.limp and (mine.middle.x < 2.2 or coverage.comes(mine) and mine.middle.x < 3.5):
		return mine
	if time < lerpf(0.55, 0.20, knows):
		return mine
	if tick % 4 != 0 and _helps.has(man.id):
		var had: GridBody = _helps[man.id]
		return had if had and not had.limp else mine
	var free := _free_rusher(man, 4.5)
	if free:
		_helps[man.id] = free
		_job[man.id] = free
		return free
	# Nobody for him: he helps the neighbour who has the nearest one, and stays where he is. He only leaves that one for somebody who is
	# clearly nearer. And what he made up his mind to holds until he looks again: else he would be after two men by turns.
	var now: GridBody = _helps.get(man.id)
	if now and (now.limp or now.middle.x >= 1.8):
		now = null
	var least := _flat(now.middle - man.middle).length() - HELPS_ON if now else 99.0
	for other in crowd.men:
		if other.team == 1 and not other.limp and other.middle.x < 1.8 and _flat(other.middle - man.middle).length() < least:
			now = other
			least = _flat(other.middle - man.middle).length()
	_helps[man.id] = now if now else mine
	return _helps[man.id]


var _helps := {}
## So much nearer, in metres, somebody else has to be before he leaves the one he helps with.
const HELPS_ON := 0.7
## How long he has waited to get his feet under him before the throw, and how long he can.
var _sets_late := 0.0
const SETS_FOR := 0.6


## The back looks for a blitz before he goes out. Who knows the game sees him early; who doesn't runs past him.
func _stays_in(man: GridBody) -> bool:
	if _job.has(man.id):
		var his: GridBody = _job[man.id]
		return not his.limp and his.middle.x < 3.0
	var knows := man.rating("Offensive IQ", 60.0) * 0.01
	if man.middle.x > -2.2 or time < lerpf(0.65, 0.20, knows) or time > 1.5:
		return false
	var free := _free_rusher(man, 7.0)
	if free == null:
		return false
	_job[man.id] = free
	return true


func _nearest(man: GridBody, team: int) -> GridBody:
	var best: GridBody
	for other in crowd.men:
		if other.team == team and not other.limp and (best == null or other.middle.distance_to(man.middle) < best.middle.distance_to(man.middle)):
			best = other
	return best


func _block(man: GridBody, other: GridBody) -> void:
	if other == null or other.limp or (_sells_run() and other.middle.x < man.middle.x - 1.0):
		other = _nearest(man, 1)
		if other == null or other.middle.distance_to(man.middle) > 9.0:
			man.want = Vector3(1.5, 0, 0)
			return
	if _is_past(man, other):
		_goes_on(man, other)
		return
	var guards: Vector3 = ball.holder.middle if ball.holder else man_at("QB").middle
	var way := _flat(other.middle - man.middle)
	var far := way.length()
	man.pose = "block"
	var skill := man.rating("Run block" if _sells_run() else "Pass block", 60.0)
	if not _sells_run() and man.place != "WR":
		# Between him and the quarterback, waiting for him: he sits in it, knees bent and the back nearly straight.
		var line := _flat(guards - other.middle).normalized()
		var to := other.middle + other.speed * 0.25 + line * 0.85
		# A lineman doesn't go out to meet him: he sets back first and lets him come, on the line between him and the quarterback.
		var holds_at := _sets_at(man)
		if to.x > holds_at and line.x < -0.2 and other.middle.x > holds_at:
			to = other.middle + line * ((holds_at - other.middle.x) / line.x)
		man.lean = SITS.x
		man.low = SITS.y
		_go(man, to, 3.4, other.middle)
		if rush.gone_by(man, other, time):
			# His hands grab at nothing and his weight is on the wrong foot: he has to catch himself before he can go after him.
			man.want = _flat(man.speed).limit_length(0.8)
			man.lean = 0.45
			return
		if far < 1.25:
			# Beaten by strength he is walked back.
			var goes := rush.left_of(man, time).y
			# Otherwise he holds his ground where he has set, and pushes back the harder the further he has been moved from there.
			var holds := lerpf(HOLDS.x, HOLDS.y, smoothstep(-0.2, HOLDS.z, holds_at - man.middle.x))
			man.work(other, -_flat(guards - other.middle) if goes == 0.0 else _flat(guards - other.middle), holds if goes == 0.0 else goes)
	else:
		var ahead_of := other.middle + other.speed * clampf(far * 0.12, 0.0, 0.5)
		if man.place != "WR" or far > 1.4:
			# Not to where he is but into his way to the runner, and the better he knows it the more so.
			var runner := man_at("HB") if ball.holder == null or ball.holder.place == "QB" else ball.holder
			var his := _flat(runner.middle + _flat(runner.speed) * 0.4 - other.middle)
			# Chest to chest he keeps his own body on that side too, so that the other one has to go through him.
			ahead_of += his.normalized() * minf(minf(maxf(far * 0.45, INSIDE), his.length() * 0.5), 2.2) * clampf(skill * 0.0125, 0.3, 1.0)
		# Upright while he has to run there, low when he gets to him.
		man.lean = lerpf(0.62, 0.30, smoothstep(1.6, 3.5, far))
		man.low = lerpf(0.98 - skill * 0.0022, 0.92, smoothstep(1.6, 3.5, far))
		_go(man, ahead_of, 6.0, other.middle)
		# In the open field he gathers himself before he gets to him: two men who run into each other at a sprint both go down.
		var meets := _flat(man.speed - other.speed).dot(way / maxf(far, 0.1))
		if far < 1.2 + meets * GATHERS and far > 0.9 and meets > 3.0:
			man.want = _flat(other.speed).limit_length(3.0) * 0.4 + man.want.limit_length(2.2)
			man.lean = 0.30
			man.low = 0.84
		if far < 1.3:
			# Off the line of the hole, and downfield.
			var hole := _gap if man_at("HB").middle.x < 0.5 else man_at("HB").middle.z
			# Who wins turns him out of the hole, who loses has him sliding into it.
			var edge := block_edge(man, other, skill)
			var away := signf(other.middle.z - hole) * clampf(0.5 + 0.035 * edge, -0.35, 1.2) * smoothstep(5.0, 2.5, absf(other.middle.z - hole))
			# How fast he moves him is a matter of who is stronger and better at it; an even one he only moves slowly.
			man.work(other, Vector3(1.0, 0, away), clampf(1.85 + 0.05 * edge, 0.4, 3.3))
	if time < _finish.get(Vector2i(man.id, other.id), -9.0) and far < 1.7:
		_drives_through(man, other, skill)
		return
	# Whoever has just been shaken off doesn't have him again at once.
	if far < 1.35 and time > _shed.get(Vector2i(man.id, other.id), -9.0) + 0.9:
		_hands_on(man, other)
		# Fists inside his frame, which is allowed.
		for k in 2:
			crowd.take_hold(man, k, other, (260.0 + 3.2 * man.rating("Hand use", 50.0)) * (0.6 if man.place == "WR" else 1.0), [0, 1], 0.07)
		if crowd.hands_on(man, other) == 2 and man.hand_to[0].is_finite():
			# Elbows in and the arms half out: whoever is strong keeps him at that length, and a stronger one bends them.
			crowd.prop_off(man, other, ARMS_OUT * (man.size + other.size) * 0.5, (500.0 + 6.5 * (man.rating("Strength", 60.0) + skill)) * rush.left_of(man, time).x)
			_finishes(man, other, skill)


## The runner is past the man he blocks, or that one has turned after him: from here on it would be holding, or a block in the back.
func _is_past(man: GridBody, other: GridBody) -> bool:
	var has := ball.holder
	if has == null or has.place == "QB" or has.team != man.team:
		return false
	var to_him := _flat(has.middle - other.middle)
	if to_him.x * _way() > 1.0:
		return true
	var back := _flat(man.middle - other.middle)
	return back.length() < 1.5 and to_him.length() > 1.5 and back.normalized().dot(to_him.normalized()) < -0.35


## He lets go and looks for the next one who can still get to the runner, ahead of him and from the front; if there is none he runs along.
func _goes_on(man: GridBody, was: GridBody) -> void:
	for hold in crowd.holds:
		if hold.man == man and hold.on == was:
			hold.most = 0.0
	man.hand_to = [Vector3.INF, Vector3.INF]
	man.drives = false
	man.pose = "ready"
	man.lean = 0.30
	man.low = 0.92
	var has := ball.holder
	var best: GridBody
	var least := 9.0
	for other in crowd.men:
		if other.team == man.team or other.team > 1 or other.limp or other == was or _is_past(man, other):
			continue
		var far := _flat(other.middle - man.middle).length() + 0.5 * _flat(other.middle - has.middle).length()
		if far < least:
			least = far
			best = other
	if best:
		_job[man.id] = best
		var way := _flat(has.middle - best.middle)
		_go(man, best.middle + best.speed * 0.4 + way.normalized() * minf(1.5, way.length() * 0.4), 99.0, best.middle)
	else:
		_go(man, has.middle + _flat(has.speed) * 0.5 - _flat(has.middle - man.middle).normalized() * 3.0, 5.5)
	# Out of a drive his weight still goes the old way: his feet take that off first, only then is he under way to the next one.
	var goes := _flat(man.speed)
	man.want = goes.move_toward(man.want, _cuts(goes.length(), man) * TURNS_IN)


## How far ahead of his feet a blocker leans when he leaves one man for the next, in seconds.
const TURNS_IN := 0.30
## How often a blocker looks for the moment to put his man on his back, in ticks, and how long he drives through him then, in seconds.
const FINISH_EVERY := 12
const FINISHES_FOR := 0.70
## The chance each time against an even opponent who stands well, and how much more it is against one who is off balance.
static var FINISH := Vector2(0.003, 0.024)
## So many points better make that chance 2.7 times as big.
const FINISH_EDGE := 12.0
## How hard his arms shove then, in newtons: at no strength, for each point of strength and of blocking, and for each point he is better.
const SHOVES := Vector3(900.0, 14.0, 30.0)
## How long he has him off balance, in seconds: against an even one, and for each point he is better.
const ROCKS := Vector2(0.30, 0.008)
var _finish := {}
## Every pancake block: { time, by, on }, when he drives through him. Whether the other one goes down the bodies decide.
var finishes := []


## How much better he blocks than the other one gets off blocks, in points: run or pass blocking and strength against shedding and strength.
func block_edge(man: GridBody, other: GridBody, skill: float) -> float:
	return 0.6 * skill + 0.4 * man.rating("Strength", 60.0) - 0.5 * other.rating("Shed blocks", other.rating("Power moves", 55.0)) - 0.5 * other.rating("Strength", 60.0)


## With both hands inside on a man he is stronger than he looks for the moment that one is off balance, comes up and drives through him.
func _finishes(man: GridBody, other: GridBody, skill: float) -> void:
	if tick % FINISH_EVERY != 0 or man.place == "WR" or man.team != 0:
		return
	var off := acos(clampf(other.facing.y.dot(other._trunk_goal.y), -1.0, 1.0))
	var chance := (FINISH.x + FINISH.y * smoothstep(0.12, 0.45, off)) * exp(clampf(block_edge(man, other, skill), -40.0, 40.0) / FINISH_EDGE)
	if dice.of("finish").randf() < chance:
		_finish[Vector2i(man.id, other.id)] = time + FINISHES_FOR
		finishes.append({"time": time, "by": man.id, "on": other.id})


func _drives_through(man: GridBody, other: GridBody, skill: float) -> void:
	man.work(other, _flat(other.middle - man.middle), 4.2)
	man.lean = 0.50
	crowd.prop_off(man, other, (ARMS_OUT + 0.30) * (man.size + other.size) * 0.5, maxf(SHOVES.x + SHOVES.y * (man.rating("Strength", 60.0) + skill) + SHOVES.z * block_edge(man, other, skill), 600.0))
	_hands_on(man, other)
	# Rocked back onto his heels: for that moment his back and his feet don't have him. The better the blocker, the longer.
	var began: float = _finish[Vector2i(man.id, other.id)] - FINISHES_FOR
	if time - began < clampf(ROCKS.x + ROCKS.y * block_edge(man, other, skill), 0.05, FINISHES_FOR):
		other.dazed = maxf(other.dazed, 0.05)


## So many seconds before they meet a blocker in the open field shortens his steps, and so does the defender who sees him coming.
const GATHERS := 0.42
## How far a blocker keeps the other one's chest from his, in metres for a man of 1.85 m; an estimate from pictures.
const ARMS_OUT := 0.70
## Lean and height of a pass blocker who waits for his man.
const SITS := Vector2(0.28, 0.74)


## How far behind his stance a pass blocker sets, in metres, and how long he takes to get there, in seconds.
const SETS_BACK := {"LT": 1.3, "LG": 0.75, "C": 0.55, "RG": 0.75, "RT": 1.3, "TE": 1.0}
const SETS_IN := 0.75
## How fast he pushes forward when he stands where he has set, and when he has been moved back by the third number, in m/s and metres.
const HOLDS := Vector3(0.3, 1.6, 0.8)


## The depth a pass blocker keeps to now. Who is no lineman has none: he steps up to whoever comes.
func _sets_at(man: GridBody) -> float:
	if man.team != 0 or not SETS_BACK.has(man.place):
		return INF
	return _stood[man.id].x - (SETS_BACK[man.place] as float) * smoothstep(0.0, SETS_IN, time)


func _hands_on(man: GridBody, other: GridBody) -> void:
	if man.team == 0 and _lets_go(man, other):
		return
	var side := man.facing.x
	var from := other.chest() * 0.80 + other.hips() * 0.20 - (other.chest() - man.chest()).normalized() * 0.17
	man.hand_to[0] = from + side * 0.13
	man.hand_to[1] = from - side * 0.13


## When the runner sets off, in seconds after the snap.
static var STARTS := 0.07
## His hands come after what they reach for: so many seconds ahead of the runner he puts the ball.
static var GIVES_AHEAD := 0.05
## How fast he steps to him, in m/s, and how he gets down to him: his lean and how high he stays.
static var STEPS_IN_BY := 2.4
static var BENDS := Vector2(0.20, 0.93)
## How far beside the quarterback the runner comes by, in metres from middle to middle: shoulder to shoulder, near enough to put it in his arms.
static var BESIDE := 0.60
## So long the runner keeps the other hand on a ball he has just been given, in seconds.
const CLAMPS := 0.40


func _quarterback(qb: GridBody, hb: GridBody) -> void:
	qb.pose = "set"
	qb.lean = 0.14
	qb.low = 0.93
	qb.face = PI / 2
	if ball.holder != qb:
		# Who gave it away gets out of the other one's way.
		# With the ball gone he is in no hurry: he comes out of his way ahead over a few steps and trots off.
		qb.want = Vector3.ZERO if _hand_off < 0.0 else _flat(qb.speed).move_toward(Vector3(-0.8, 0, signf(qb.middle.z - hb.middle.z) * 2.2), 0.40)
		if thrown and _threw >= 0.0:
			_follows_through(qb)
			return
		if not thrown and _hand_off < 0.0:
			# Hands to where the snap comes.
			var to := _snap_goal if ball.at.x > qb.middle.x + 1.2 else ball.at + ball.speed * 0.03
			qb.hand_to[0] = to + Vector3(0, 0, -0.108)
			qb.hand_to[1] = to + Vector3(0, 0, 0.108)
		return
	if _hand_off >= 0.0:
		# His hand lets go last, and stays out open for a moment.
		if time < _hand_off + STAYS_ON:
			qb.hand_to[1] = ball.at + ball.turn * _gave_from
			_gave_at = (qb.hand_to[1] - qb.chest()).limit_length(REACHES * qb.size * 0.75)
		elif time < _hand_off + TRAILS:
			qb.hand_to[1] = qb.chest() + _gave_at
		# Out of his way first, to the side away from him; then back, and he looks after him.
		var clear := signf(qb.middle.z - hb.middle.z)
		qb.want = Vector3(-0.9, 0, 2.6 * clear) if hb.middle.x < qb.middle.x + 0.9 and absf(qb.middle.z - hb.middle.z) < 1.3 else Vector3(-1.5, 0, 0.6 * clear)
		return
	if ball.how == 0:
		# He went down with it, or they have him, and pulled it in: there it stays.
		qb.want = Vector3.ZERO
		_gets_loose = _gets_loose + STEP if crowd.held(qb) == 0 and not qb.limp else 0.0
		if _gets_loose > 0.30 and not _scrambles:
			# Nobody has him any more, and the ball is tucked away: he takes off with it.
			_scrambles = true
			_covers_up = false
			_note("the quarterback runs")
		if _scrambles:
			_run_with(qb)
		elif _covers_up:
			_is_sacked(qb)
		return
	if kind == "run" or kind == "fake" and _faked < 0.0:
		# He puts it where the other one will carry it.
		var nest := BseOval.tucked(hb, hb.tucks)[0]
		var to := nest + (hb.speed - qb.speed) * GIVES_AHEAD
		var far := qb.chest().distance_to(to)
		qb.want = Vector3.ZERO
		if far < 2.2:
			qb.face = atan2(to.x - qb.middle.x, to.z - qb.middle.z)
			# He steps to him and gets down to where he will carry it.
			qb.want = _flat(to - qb.chest()).limit_length(1.0) * (STEPS_IN_BY * smoothstep(0.30, 0.55, _flat(to - qb.chest()).length()))
			# Not into his way: a shoulder's breadth stays between them.
			var aside_now := hb.middle.z - qb.middle.z
			if absf(aside_now) < BESIDE and hb.middle.x > qb.middle.x - 0.9:
				qb.want.z = -signf(aside_now) * (BESIDE - absf(aside_now)) * 6.0
			qb.lean = BENDS.x
			qb.low = BENDS.y
			# A hand on either side of it, until it lies in the other one's arms.
			# He turns to him first: until then it stays in front of his chest.
			var reach := to - qb.chest()
			var sees := smoothstep(0.55, 0.90, _flat(reach).normalized().dot(qb.ahead()))
			to = qb.chest() + (qb.ahead() * 0.34 + Vector3.DOWN * CARRIED_LOW).lerp(reach.limit_length(0.72 if ball.how != 3 else REACHES), sees)
			# It goes there on one steady way, seen from his chest.
			if _way_out == Vector3.ZERO:
				_way_out = ball.at - qb.chest()
			_way_out = _way_out.move_toward(to - qb.chest(), HOLDS_OUT_BY * STEP)
			to = qb.chest() + _way_out + qb.speed * STEP
			if ball.how == 3 or sees > 0.75 and _flat(reach).length() < ONE_HAND:
				# Then he holds it out in one hand, lying as the other one will carry it, and the other arm stays out of the way.
				ball.offers()
				qb.hand_to[1] = to - ball.from_hand()
				qb.hand_to[0] = qb.chest() + qb.ahead() * 0.16 + qb.facing.x * 0.30 - qb.facing.y * 0.30
			elif ball.how == 1:
				for i in 2:
					qb.hand_to[i] = to + ball.place_of(i) - ball.at
		if kind == "fake":
			# He only shows it there.
			if far < 0.62 or hb.middle.x > qb.middle.x + 0.30:
				_faked = time
				_note("play action")
			return
		if ball.at.distance_to(nest) < LAID_IN or hb.middle.x > qb.middle.x + 0.45:
			_gave_from = (qb.x[8] - ball.at) * ball.turn
			ball.arm = hb.tucks
			ball.taken_by(hb, 0)
			carrier = hb
			_furthest = -99.0
			_hand_off = time
			_note("handoff")
		return
	# Passing: three steps back, read, throw. After a fake all of that starts later.
	var clock := time if _faked < 0.0 else time - _faked + 0.80
	var run_over := qb.left_alone < 0.05 and _flat(qb.speed).length() > (1.6 if crowd.held(qb) > 0 else 2.8)
	if not _covers_up and (crowd.held(qb) >= 2 or run_over) and (_wind < 0.0 or time < _wind + ARM_GOES):
		# Caught before his arm is on its way: now he only keeps the ball.
		_covers_up = true
		_note("the quarterback is caught")
		qb.clip_ends()
		qb.elbow_ways = [Vector3.INF, Vector3.INF]
		qb.foot_to = [Vector3.INF, Vector3.INF]
		ball.arm = qb.tucks
		ball.regrip(1)
	# Whoever had him has fallen off: he plays on.
	_free_for = _free_for + STEP if _covers_up and crowd.held(qb) == 0 and not qb.limp else 0.0
	if _free_for > 0.30:
		_covers_up = false
		_free_for = 0.0
		_note("he is free again")
	if _covers_up:
		_run_with(qb)
		_is_sacked(qb)
		return
	_holds_high(qb)
	var pressed := 99.0
	# How long until somebody is on him, from what he sees and feels.
	var soon := 99.0
	var feels := false
	for man in crowd.men:
		if man.team == 1 and not man.limp:
			var off := man.middle.distance_to(qb.middle)
			pressed = minf(pressed, off)
			var his := maxf(off - 0.7, 0.0) / maxf((man.speed - qb.speed).dot((qb.middle - man.middle) / maxf(off, 0.1)), 0.8)
			soon = minf(soon, his)
			# He looks downfield: who comes from ahead he sees early, who comes round behind him he only feels when he is there.
			var seen := smoothstep(-0.35, 0.45, _flat(man.middle - qb.middle).normalized().dot((qb.facing.z + Vector3.RIGHT).normalized()))
			feels = feels or his < lerpf(0.10, 0.28, seen) + qb.rating("Offensive IQ") * lerpf(0.0018, 0.0042, seen)
	# He needs a moment to take it in, the less the better he knows the game.
	_felt = _felt + STEP if feels else 0.0
	feels = _felt > lerpf(0.42, 0.14, qb.rating("Offensive IQ") * 0.01)
	if feels and _wind > time + 0.06 and target:
		_wind = time + 0.06
	if _wind > 0.0 and time >= _wind and target and not feels and _sets_late < SETS_FOR:
		# Still drifting back he has nothing to step into: first he stops, then he throws.
		var at_him := _flat(target.middle - qb.middle).normalized()
		if _flat(qb.speed).dot(at_him) < -0.35:
			_wind = time + STEP
			_sets_late += STEP
	if crowd.held(qb) > 0 and (_wind < 0.0 or time < _wind + ARM_GOES):
		_tugged = time
	if time < _tugged + lerpf(FINDS_FEET.x, FINDS_FEET.y, qb.rating("Offensive IQ") * 0.01):
		_wind = -1.0
		target = null
	if _wind < 0.0 or time < _wind:
		# He pedals back square to the line, one foot after the other, and turns his left shoulder downfield with the last step.
		qb.face = PI / 2 - 0.85 * smoothstep(TURNS_SIDE.x, TURNS_SIDE.y, clock)
		# The last steps get shorter, and then both feet are down wide under him.
		qb.want = Vector3(-minf(maxf(clock - DROPS_FROM, 0.0) * GETS_GOING, DROPS) * (1.0 - smoothstep(1.20, 1.55, clock)), 0, 0)
		qb.stands_tall = 0.65
		qb.feet_ahead = FEET_UNDER
		qb.low = lerpf(PEDALS_HIGH, 0.91, smoothstep(1.2, 1.6, clock))
		if _wind > 0.0:
			# He sets his feet before he throws, and turns his side to his man.
			var to := _flat(_lead(qb, target)["to"] - qb.middle)
			qb.face = atan2(to.x, to.z) - 1.0
			qb.want = Vector3.ZERO
			if qb.speed.length() < 0.45 and qb.plant[0].is_finite() and qb.plant[1].is_finite():
				_wind = time
		if clock > 1.10:
			_sets_feet(qb)
		if _wind < 0.0 and clock > float(_call.get("waits", 1.15)) and time >= _tugged + lerpf(FINDS_FEET.x, FINDS_FEET.y, qb.rating("Offensive IQ") * 0.01):
			var best := -99.0
			var pick: GridBody
			for man in crowd.men:
				if man.team == 0 and man.place in ["WR", "TE", "HB"]:
					var how := _lead(qb, man)
					if how["short"]:
						continue
					var open := 9.0
					for other in crowd.men:
						if other.team == 1:
							open = minf(open, (other.middle + other.speed * how["time"] * 0.7).distance_to(how["to"]))
					var worth: float = minf(open, 4.0) - absf((how["to"] as Vector3).x - _depth) * (0.10 if _depth < 20.0 else 0.19) - (maxf((how["to"] as Vector3).x - _depth - 4.0, 0.0) * 0.22 + maxf(how["time"] - 1.1, 0.0) * 2.0 if _depth < 20.0 else 0.0) + (1.2 if man.id == _first else 0.0) + dice.of("reads").randfn(0, (100.0 - qb.rating("Reading defenses")) * 0.02)
					# He waits for the turn: before it he can't know where the receiver will be. Reading the game well shows him earlier.
					var turned: float = time - _broke[man.id] if _broke.has(man.id) else -1.0
					if _routes.has(man.id) and _routes[man.id][0] != "":
						var ready := 0.45 - qb.rating("Offensive IQ") * 0.0025
						if turned < (ready if _routes[man.id][0] != "slant" else ready * 0.4) or _routes[man.id][0] == "curl" and man.speed.length() > 4.5:
							worth -= 3.0
					elif not _broke.has(man.id):
						worth -= 3.0
					# Nobody catches one that comes down beyond the sideline.
					if absf((how["to"] as Vector3).z) > FIELD - 0.8:
						worth -= 6.0
					if _call.has("blind"):
						worth -= minf(open, 4.0) * 1.8
					if worth > best:
						best = worth
						pick = man
			if pick and (best > 4.95 - (clock - 1.5) * lerpf(0.25, 0.60, qb.rating("Reading defenses") * 0.01) or feels or clock > 4.2):
				target = pick
				# At the latest then; a rushed one throws with whatever his feet do.
				_wind = time + (0.45 if pressed > 1.5 and not feels else 0.10)
		return
	qb.foot_to = [Vector3.INF, Vector3.INF]
	qb.stands_tall = 0.0
	qb.feet_ahead = 9.0
	# The arm: back past the ear, then ahead. The ball leaves the hand in front of the shoulder.
	var how := _lead(qb, target)
	var to_him := _flat(how["to"] - qb.middle).normalized()
	var since := time - _wind
	_to_him = to_him
	# Side on until the front foot is down, then the hips open and the shoulders and the arm come after them.
	var yaw := atan2(to_him.x, to_him.z)
	qb.pose = "set"
	qb.low = 0.88
	var up := Vector3.UP
	var right := to_him.cross(up)
	# The other hand stays on the ball until the arm goes back, then reaches to his man and comes in to the chest.
	_throwing_arm(qb, yaw, since - LETS_GO, smoothstep(0.02, 0.20, since), since > 0.10 or (qb.x[7] - qb.chest()).dot(qb.facing.x) < -REACHES_OVER)
	_grips(qb, to_him, smoothstep(0.0, 0.16, since), smoothstep(LETS_GO - 0.16, LETS_GO - 0.01, since))
	if since >= LETS_GO:
		var leaves := ball.at
		how = _lead(qb, target, leaves)
		# A long one is another skill, and every quarterback misses more of them: where a runner will be in two seconds is a guess.
		var long := smoothstep(18.0, 34.0, _flat((how["to"] as Vector3) - leaves).length())
		# The further, the more every small error at release costs, most of all a passer without the arm for it.
		var off := deg_to_rad((101.0 - lerpf(qb.rating("Short accuracy"), qb.rating("Deep accuracy", 70.0), long)) * (0.04 + 0.04 * long) + 1.3 * long)
		# Somebody hangs on him.
		off *= 1.0 + 0.7 * minf(crowd.held(qb), 2)
		var with: Vector3 = how["with"]
		if _call.has("blind"):
			var theirs := _reads_wrong(how)
			with += theirs / float(how["time"])
			how["to"] += theirs
		with = with.rotated(up, dice.of("throw").randfn(0, off)).rotated(right, dice.of("throw").randfn(0, off * 0.8))
		var shakes := (100.0 - qb.rating("Short accuracy")) * 0.05
		ball.throw_it(leaves, with, 600, (right * dice.of("throw").randfn(0, 1) + up * dice.of("throw").randfn(0, 1)) * shakes)
		thrown = true
		_threw = time
		aims = how["to"]
		arrives = time + how["time"]
		if how["short"]:
			# Further than his arm reaches: everybody sees it come down sooner, and nobody runs to where he wished it.
			var seen := GridBall.new()
			seen.throw_it(leaves, how["with"], 600)
			var flew := 0.0
			while (seen.at.y > 1.25 or seen.speed.y > 0.0) and flew < 5.0:
				seen.fly(1.0 / 120)
				flew += 1.0 / 120
			aims = Vector3(seen.at.x, 1.25, seen.at.z)
			arrives = time + flew
		_note("throws to %s at %.0f mph, %.0f yards in the air" % [target.place, with.length() * 2.237, _flat(aims - leaves).length() / 0.9144])


## How far each foot of a passer is from his middle while he looks for his man, in metres for a man of 1.93 m: a little wider than his
## shoulders.
const BASE := 0.26
## From this speed on, in m/s, he can put both feet down where he is going to stand.
const SETTLES := 1.7
## How fast he drops back, in m/s: three to five quick steps and not a run.
const DROPS := 1.9
## How far ahead of his weight his feet land at most while he pedals, in metres.
const FEET_UNDER := 0.02
## How tall he stays while he pedals.
const PEDALS_HIGH := 0.97
## From when, in seconds, and how hard he gets going, in m/s each second. Any harder, and he hangs behind his own feet to push himself off.
const DROPS_FROM := 0.25
const GETS_GOING := 2.4
## When he turns from his backpedal into his throwing stance, in seconds after he has the ball.
const TURNS_SIDE := Vector2(1.15, 1.50)


## Both feet down where his weight comes to rest, wide and under him, the front one towards the line. When he has turned or was moved off
## that place he sets them anew, one after the other.
func _sets_feet(qb: GridBody) -> void:
	var goes := _flat(qb.speed)
	if goes.length() > SETTLES or qb.want.length() > SETTLES * 0.4:
		qb.foot_to = [Vector3.INF, Vector3.INF]
		return
	var turn := Basis(Vector3.UP, qb._yaw)
	var rests := _flat(qb.middle) + goes * 0.30 - turn.z * BseAthlete.OVER_FEET * qb.size
	if qb.foot_to[0].is_finite():
		var mid := (qb.foot_to[0] + qb.foot_to[1]) * 0.5
		var line := (qb.foot_to[0] - qb.foot_to[1]).normalized()
		if _flat(mid - rests).length() < 0.14 and line.dot(turn.x) > 0.90 or qb._shift[0] >= 0.0 or qb._shift[1] >= 0.0:
			return
	qb.foot_to = [rests + turn.x * BASE * qb.size + Vector3(0, 0.09, 0), rests - turn.x * BASE * qb.size + Vector3(0, 0.09, 0)]


## From where he should throw it to where the nearest defender will be, whom he takes for no danger.
func _reads_wrong(how: Dictionary) -> Vector3:
	var off := Vector3(99, 0, 0)
	for man in crowd.men:
		if man.team == 1 and not man.limp:
			var to := _flat(man.middle + man.speed * float(how["time"]) * 0.8 - (how["to"] as Vector3))
			if to.length() < off.length():
				off = to
	return off * 0.9 if off.length() < 6.0 else Vector3.ZERO


## The ball high in front of the throwing shoulder, nose down and out, both hands on its upper half, a hand on either side of it and the laces under the fingers of the right.
func _holds_high(qb: GridBody) -> void:
	var left := qb.facing.x
	var ahead := qb.facing.z
	var up := qb.facing.y
	# Elbows down, so that the forearms come up to the ball from below.
	qb.elbows = Vector3(0.30, -1.0, -0.10)
	if ball.how != 2:
		ball.points = up
		ball.grips = left
		ball.regrip(2)
	ball.points = (-up * 0.80 - left * 0.38 + ahead * 0.46).normalized()
	ball.fingers = (ahead * 0.72 - left * 0.42 + up * 0.38).normalized()
	ball.grips = (-ball.points).slide(ball.fingers).normalized().cross(ball.fingers).normalized()
	ball.tailwards = REAR
	ball.raised = RAISED
	ball.laces = ball.fingers
	_laces_under()
	var spot := qb.chest() + ahead * 0.27 - left * 0.15 - up * 0.05
	qb.hand_to[1] = spot - ball.from_hand()
	# The other hand lies easy on the upper half too, on the side of his chest.
	qb.hand_to[0] = ball.at - ball.points * 0.035 + (left * 0.66 + ahead * 0.70).slide(ball.points).normalized() * GridBall.PALM


## How the ball lies in a throwing hand: its nose goes out past the little finger, this far from where the fingers point, and the palm is
## on its rear half.
const NOSE_OFF := deg_to_rad(84.0)
const REAR := 0.045
## And so far up in the fingers that the thumb gets under it.
const RAISED := 0.032
## How far a forearm rolls so that the palm comes to the biceps, and how much of the rest the ball turns off the fingers as it leaves.
const SUPINES := deg_to_rad(75.0)


## The ball goes with the hand and the hand with the forearm, so that it never lies on the palm like on a tray. `into` is how far he has come
## from holding it with both hands, `goes` how far the arm is on its way ahead: only then the forearm rolls and turns the nose to his man.
func _grips(qb: GridBody, to_him: Vector3, into: float, goes: float) -> void:
	var fingers := (qb.x[8] - qb.x[6]).normalized()
	var thumb := (qb.x[4] - qb.x[6]).slide(fingers)
	if thumb.length() < 0.02:
		return
	thumb = thumb.normalized()
	var ahead := to_him.slide(fingers)
	if ahead.length() > 0.1:
		# Turned about the forearm, the little finger comes round to his man.
		var rolls := clampf((-thumb).signed_angle_to(ahead, fingers), -0.3, SUPINES)
		thumb = thumb.rotated(fingers, rolls * goes)
	var palm := thumb.cross(fingers)
	var nose := fingers * cos(NOSE_OFF) - thumb * sin(NOSE_OFF)
	# The last of it is the ball rolling off the fingers.
	var off := nose.angle_to(to_him)
	if off > 0.001 and off < 3.1:
		nose = nose.slerp(to_him, goes * goes * goes * minf(0.5 / off, 1.0))
	ball.points = ball.points.normalized().slerp(nose, into)
	ball.grips = ball.grips.lerp(palm, into).slide(ball.points).normalized()
	ball.fingers = fingers if not ball.fingers.is_finite() else ball.fingers.lerp(fingers, into).normalized()
	ball.tailwards = REAR
	ball.raised = RAISED
	var over := fingers.slide(ball.points).slide(ball.grips).normalized()
	ball.laces = ball.laces.lerp(-ball.grips * cos(FINGERS_REACH) + over * sin(FINGERS_REACH), into)
	_laces_under()


## The laces lie under the fingertips of the throwing hand, and not further round the ball than fingers reach.
const FINGERS_REACH := deg_to_rad(66.0)


func _laces_under() -> void:
	var nose := ball.points.normalized()
	var palm := (-ball.grips).slide(nose).normalized()
	var goes := palm.signed_angle_to(ball.laces.slide(nose).normalized(), nose)
	ball.laces = palm.rotated(nose, signf(goes) * FINGERS_REACH)



## The arm goes on across his body to the other hip, and the back foot comes after it.
func _follows_through(qb: GridBody) -> void:
	var since := time - _threw
	if since < RECOVERS and _shoved(qb) > 0.9:
		# Hit in the middle of it he lets the throw go and looks after his feet.
		_threw = time - RECOVERS
		since = RECOVERS + STEP
	if since > RECOVERS:
		qb.clip_ends()
		qb.elbow_ways = [Vector3.INF, Vector3.INF]
		qb.foot_to = [Vector3.INF, Vector3.INF]
		# He stands up again and looks after the ball: the low stance is for those who wait for somebody.
		qb.pose = "run" if qb.speed.length() > 1.0 else "loose"
		# What is left of his way ahead he walks off over a step or two.
		qb.want = _flat(qb.speed).move_toward(Vector3.ZERO, 0.30) if qb.speed.length() > 0.5 else Vector3.ZERO
		qb.lean = 0.05
		qb.low = 1.0
		return
	var right := _to_him.cross(Vector3.UP)
	qb.pose = "set"
	qb.lean = 0.06
	qb.low = 0.88
	_throwing_arm(qb, atan2(_to_him.x, _to_him.z), since, 1.0, true)


## How much of somebody else's push he took in the last tick, in metres a second.
func _shoved(man: GridBody) -> float:
	var sum := 0.0
	for key: int in crowd.pushes:
		if key / 100 == man.id or key % 100 == man.id:
			sum += crowd.pushes[key]
	return sum / man.weight


## All of him at that moment of the throw: 0 is when the ball leaves. `into` is how far he has gone from his hold into it.
func _throwing_arm(qb: GridBody, yaw: float, t: float, into: float, parted: bool) -> void:
	qb.plays(THROW, t, yaw, into, true)
	qb.clip_arm(1, into, 0.04)
	if parted:
		qb.clip_arm(0, into)


## The man who was recorded tips far over to the side after his throw. A passer stays on his feet and sees where the ball goes.
static func _throw_clip() -> BseClip:
	var made := BseClip.from_file((GridSnap as Script).resource_path.get_base_dir() + "/clips/throw.json")
	made.leans_most = deg_to_rad(25.0)
	return made


## How hard a receiver comes out of his turn, in m/s2, as the quarterback knows him.
const TURNS_BY := 4.0


func _lead(qb: GridBody, to: GridBody, from := Vector3.INF) -> Dictionary:
	if not from.is_finite():
		from = qb.chest() + Vector3(0.2, 0.35, 0)
	var fast := 15.0 + qb.rating("Throw power") * 0.095
	var how := {}
	var spot_at := to.middle
	var aimed := spot_at
	for round in 4:
		aimed = spot_at
		var far := _flat(spot_at - from).length()
		# Not every ball is thrown as hard as he can.
		how = GridBall.aim(from, Vector3(spot_at.x, 1.25, spot_at.z), minf(fast, 14.0 + far * 0.42))
		# He knows the route, so he sees where a turn that has begun leads: to what the receiver wants, as fast as feet can turn him.
		var turns := (_flat(to.want) if _broke.has(to.id) else _flat(to.speed)) - _flat(to.speed)
		var left := float(how["time"])
		var takes := minf(turns.length() / TURNS_BY, left)
		spot_at = to.middle + _flat(to.speed) * left + turns.normalized() * (0.5 * TURNS_BY * takes * takes + turns.length() * (left - takes))
	how["to"] = Vector3(aimed.x, 1.25, aimed.z)
	return how


## A receiver runs his route and turns to the ball when it is on its way.
func _route(man: GridBody) -> void:
	man.pose = "run"
	man.lean = 0.2
	man.low = 0.95
	if man == target and thrown:
		_get_ball(man)
		return
	if not _routes.has(man.id):
		_routes[man.id] = _pick_route(man)
	if man.place == "HB" and man.middle.x < -2.0 and absf(man.middle.z) < 1.7:
		# Out from behind the quarterback first, who is about to drop back.
		_go(man, man.middle + Vector3(1.2, 0, 4.0 * (signf(_stood[man.id].z) if absf(_stood[man.id].z) > 0.5 else strong)))
		return
	var out := signf(man.middle.z)
	var turns: float = _routes[man.id][1]
	if _routes[man.id][0] != "":
		if _routes[man.id][0] == "seam":
			# He gets off the line round the outside of the end, then straight up behind the linebackers and a little to the middle.
			var wide := _stood[man.id].z + out * 1.9
			if man.middle.x < 1.6:
				_go(man, Vector3(man.middle.x + 1.6, 0, wide))
				return
			if man.middle.x > turns and not _broke.has(man.id):
				_broke[man.id] = time
			_go(man, man.middle + Vector3(5, 0, -out * (1.6 if man.middle.x > 4.5 else 0.3)), 6.8 if man.middle.x < 7.0 else 5.6)
			return
		if _routes[man.id][0] == "go":
			# Straight past everybody, a little to the outside where only he can get it.
			if man.middle.x > turns and not _broke.has(man.id):
				_broke[man.id] = time
			_go(man, man.middle + Vector3(5, 0, out * 0.35 if absf(man.middle.z) < FIELD - 4.0 else 0.0))
			return
		if _stem(man, turns, {"slant": 4.4, "out": 4.4, "curl": 2.6}[_routes[man.id][0]]):
			return
		match _routes[man.id][0]:
			"slant": _go(man, man.middle + Vector3(1.7 if turns > 3.0 else 0.7, 0, -out * 4.5))
			"out": _go(man, man.middle + (Vector3(0.3, 0, out * 5.0) if absf(man.middle.z) < FIELD - 4.0 else Vector3(4, 0, 0)))
			"curl":
				# Stops, turns round to the quarterback and comes back a step.
				_go(man, Vector3(turns - 0.8, 0, man.middle.z - out * 0.4), 3.5, ball.at)
		return
	# A post after 12 yards, a crossing route, ten yards and out, and a tight end across the middle: where each one turns, how fast he
	# is there, and where to.
	var plan: Array = {8: [11.0, 6.2, Vector3(4, 0, -out * 2.4)], 9: [5.0, 4.8, Vector3(1.0, 0, -out * 5)], 10: [9.5, 4.4, Vector3(0.3, 0, out * 5)]}.get(man.id, [4.0, 4.8, Vector3(1.5, 0, -out * 4)])
	if _stem(man, plan[0], plan[1]):
		return
	var goes: Vector3 = plan[2]
	if man.middle.z * goes.z > 0.0 and absf(man.middle.z) > FIELD - 4.0:
		# Up the sideline, not over it.
		goes = Vector3(4, 0, 0)
	_go(man, man.middle + goes)


## On a short route he never gets up to a sprint: he would only coast past his turn.
## Straight ahead at full speed up to `turns`, where he is down to `out_of` metres a second, for nobody turns sharply out of a sprint. He
## sinks and brakes on his last steps; who runs routes well does it later and comes out faster. False once he has turned.
func _stem(man: GridBody, turns: float, out_of: float) -> bool:
	if _broke.has(man.id):
		return false
	var skill := man.rating("Route running", 55.0)
	var left := turns - man.middle.x
	out_of *= 0.80 + 0.0027 * skill
	if left <= 0.15:
		_broke[man.id] = time
		return false
	var fast := maxf(man.speed.x, 0.0)
	# His feet have to get ahead of him before they can brake.
	if fast * fast - out_of * out_of > 2.0 * (3.5 + 0.014 * skill) * maxf(left - fast * 0.28, 0.05):
		_brakes[man.id] = true
	if _brakes.has(man.id):
		man.low = 0.86
	_go(man, man.middle + Vector3(5, 0, 0), maxf(out_of - 2.5, 0.5) if _brakes.has(man.id) and man.speed.x > out_of else out_of if _brakes.has(man.id) else 99.0 if turns > 6.0 else 4.8)
	return true


## What the play tells him to run: short, middle or deep, and after how many metres he turns.
func _pick_route(man: GridBody) -> Array:
	if _first < 0 and _call.has("first"):
		_first = _call["first"]
		_depth = _call["depth"]
	if _first < 0:
		var call := dice.of("call").randf()
		_depth = 5.0 if call < SHORT else 13.0 if call < 1.0 - DEEP else 26.0
		# Deep it goes to a receiver, short and in the middle the tight end is asked as well.
		_first = [8, 9, 10, man_at("TE").id][dice.of("call").randi_range(0, 2 if _depth > 20.0 else 3)]
	if kind == "fake" and _first != man_at("TE").id:
		# Behind those who came up for the run.
		_first = man_at("TE").id
		_depth = 12.0
	var luck := dice.of("routes").randf()
	var more := dice.of("routes").randf()
	if man.id == _first:
		if kind == "fake":
			return ["seam", 4.5]
		if _depth > 20.0:
			return ["go", 12.0]
		if _depth < 10.0:
			return [["slant", 1.6], ["curl", 4.0 + 1.5 * more], ["out", 2.6 + 1.6 * more]][int(luck * 2.99)]
	elif man.place == "WR" and luck > 0.92:
		return ["go", 12.0]
	if man.place == "HB":
		# Into the flat, where he is the short way out when nobody else is open.
		return ["out", 0.8 + 2.0 * more]
	if _depth < 10.0 and luck < 0.80:
		# A short call is short for everybody: the ball has to be out quickly.
		return ["slant", 1.8 + more] if luck < 0.28 else ["curl", 3.4 + 2.2 * more] if luck < 0.56 else ["out", 2.4 + 2.4 * more]
	if luck < 0.26:
		return ["slant", 2.6]
	if luck < 0.50:
		return ["curl", 5.5 + 3.0 * dice.of("routes").randf()]
	if luck < 0.70:
		return ["out", 5.0 + 4.0 * dice.of("routes").randf()]
	return ["", 0.0]


## From how near a defender stays with the receiver while the ball is in the air, and how far beside him he runs, in metres.
const CONTESTS := 4.0
const AT_HIS_HIP := 0.62
var _misjudges := {}


## He can't get to the ball before the receiver, so he plays the receiver: at his hip on the side the ball comes from, no faster and no
## slower than he is, and when the man reaches for it he gets a hand in between. He reads that from the receiver's eyes and hands. Who
## has the skill for it puts the hand where the ball comes, others miss it by a hand's width or more.
func _contests(man: GridBody, left: float) -> void:
	var from := _flat(ball.at - target.middle).normalized()
	var beside := _flat(man.middle - target.middle)
	beside = (beside.normalized() + from * 0.8).normalized()
	var with_him := _flat(target.speed) + _flat(target.middle + beside * AT_HIS_HIP * man.size - man.middle) * 2.5
	_go(man, man.middle + with_him, with_him.length())
	if left > 0.45 or _tried.has(man.id):
		return
	man.face = atan2((target.middle - man.middle).x, (target.middle - man.middle).z) if man.speed.length() < 3.0 else man.face
	var by := ball.speed - target.speed
	var t := (target.chest() + _flat(ball.at - target.middle).normalized() * 0.45 - ball.at).dot(by) / maxf(by.length_squared(), 1.0)
	if t < 0.0 or t > 0.30:
		return
	if not _misjudges.has(man.id):
		var skill := (man.rating("Ball skills", 55.0) + man.rating("Man coverage", 60.0)) * 0.5
		var d := dice.of("contests")
		_misjudges[man.id] = Vector3(d.randfn(0, 1), d.randfn(0, 1), d.randfn(0, 1)) * (100.0 - skill) * 0.0035
	var to: Vector3 = ball.at + by * t + (_misjudges[man.id] as Vector3)
	var hand := 0 if to.distance_to(man.x[3]) < to.distance_to(man.x[4]) else 1
	man.hand_to[hand] = _in_front(man, to)


func _get_ball(man: GridBody) -> void:
	# Where does it come down to his chest? He sees how it flies, nobody tells him. A slower one judges it later.
	var high := 1.30
	var fall := ball.speed.y
	var left := (fall + sqrt(maxf(fall * fall + 2.0 * GridBody.G * (ball.at.y - high), 0.0))) / GridBody.G
	left = maxf(left, 0.0)
	var meets := ball.at + ball.speed * left * (1.0 - 0.02 * left)
	meets.y = high
	# He doesn't stand on the spot, he has it come to him: hands are half a metre ahead of his middle. One that comes from behind he
	# lets pass his shoulder and takes in front of him.
	var from := _flat(ball.speed).normalized()
	var along := from.dot(_flat(man.speed).normalized()) * smoothstep(2.0, 5.0, man.speed.length())
	# One that comes from behind must not come at his back: he runs beside its path, so that it comes past the shoulder he looks over.
	var past := man.facing.x * (1.0 if (ball.at - man.middle).dot(man.facing.x) > 0.0 else -1.0)
	past = _flat(past - from * past.dot(from)).normalized() * PAST_SHOULDER * man.size * maxf(along, 0.0)
	man.want = (_flat(meets + from * (0.1 - 0.5 * maxf(along, 0.0)) - past - man.middle) / maxf(left, 0.10)).limit_length(man.top)
	var run := atan2(man.speed.x, man.speed.z)
	var see := _flat(ball.at - man.middle)
	if man.speed.length() < 2.5:
		man.face = atan2(see.x, see.z)
	elif left < 0.8:
		# Shoulders turn to the ball while the legs keep running.
		man.face = run + clampf(angle_difference(run, atan2(see.x, see.z)), -0.75, 0.75)
	else:
		man.face = atan2(man.want.x, man.want.z)
	var near := ball.at.distance_to(man.chest())
	# One that pops up right in front of him he goes for at once.
	if left < 0.55 or near < 1.1:
		var to := meets
		if near < 4.5:
			# The hands go to where it passes him.
			var by := ball.speed - man.speed
			var there := man.chest() + man.facing.z * 0.12 - ball.at
			var t := there.dot(by) / by.length_squared()
			# Out in front of him, before it can hit his arms or his chest.
			var gone_by := (there - by * t).length()
			var out := MEETS_AT * man.size
			if gone_by < out:
				t -= sqrt(out * out - gone_by * gone_by) / by.length()
			to = ball.at + by * clampf(t, 0.0, 0.3)
		# He shows his hands with bent elbows first and goes out to the ball in the last moment.
		var comes := maxf((ball.speed - man.speed).dot((man.chest() - ball.at).normalized()), 3.0)
		var shown := smoothstep(SHOWS.x, SHOWS.y, near / comes)
		to = to.lerp(man.chest() + (to - man.chest()).limit_length(SHOWN * man.size) + Vector3.UP * 0.08 * man.size, shown)
		var line := ball.speed.normalized().cross(Vector3.UP).normalized() * 0.09
		if line.dot(man.facing.x) < 0.0:
			line = -line
		man.hand_to[0] = _in_front(man, to + line)
		man.hand_to[1] = _in_front(man, to - line)


## From so long before the ball is there his hands go out to it, in seconds, and how far before his chest they are at most until then, in metres for a man of 1.85 m.
static var SHOWS := Vector2(0.13, 0.30)
static var SHOWN := 0.34


## How far from a spot just before his chest hands meet the ball, in metres for a man of 1.85 m: nearly at arm's length, so that the arms can give.
static var MEETS_AT := 0.50


## How far beside the middle of his body one from behind comes past him, in metres for a man of 1.85 m: just outside the shoulder.
const PAST_SHOULDER := 0.34


## Hands meet a ball in front of him or beside him. One that is still behind his back he waits for: no arm goes through him to it.
func _in_front(man: GridBody, spot: Vector3) -> Vector3:
	var from := spot - man.chest()
	var aside := absf(from.dot(man.facing.x)) / man.size
	var up := from.dot(man.facing.y) / man.size
	var least := lerpf(FRONT, -0.05, maxf(smoothstep(0.25, 0.50, aside), 0.7 * smoothstep(0.30, 0.55, up))) * man.size
	return spot + man.facing.z * maxf(least - from.dot(man.facing.z), 0.0)


## How far in front of the middle of his chest hands are at least, in metres for a man of 1.85 m.
const FRONT := 0.24


## A runner looks for the way with the most room, and sees it as well as his vision allows.
## How hard a runner cuts, in m/s2, and how he looks ahead: so many looks, so many seconds apart.
const CUTS_BY := 9.0
## At a sprint each foot is on the ground so shortly that it can push him aside only about half as hard; an estimate.
const SPRINT_CUTS := 0.5


## His rating for changes of direction makes it up to a third more or less.
static func _cuts(fast: float, man: GridBody) -> float:
	return CUTS_BY * lerpf(1.0, SPRINT_CUTS, smoothstep(4.5, 8.5, fast)) * (1.0 + (man.sharp - 79.0) * 0.008)


## How much running right into a man of his own counts against a way; an estimate.
const OWN_MEN := 2.0
const LOOKS := 10
const LOOK := 0.12


## A defender has it: he runs it back, his side gets in the way of whoever is nearest to him, and everybody else goes after him.
func _turnover(man: GridBody) -> void:
	var has := ball.holder
	if man == has:
		_run_with(man)
		return
	man.pose = "ready"
	man.lean = 0.30
	man.low = 0.90
	if man.team != has.team:
		_chase(man, has, false)
		return
	var other: GridBody
	for one in crowd.men:
		if one.team == 0 and not one.limp and one.middle.x < has.middle.x + 1.0 and (other == null or one.middle.distance_to(man.middle) + one.middle.distance_to(has.middle) < other.middle.distance_to(man.middle) + other.middle.distance_to(has.middle)):
			other = one
	if other == null:
		_go(man, has.middle + Vector3(-4.0, 0, signf(man.middle.z - has.middle.z) * 2.0), 6.0)
		return
	var far := _flat(other.middle - man.middle).length()
	_go(man, other.middle + _flat(has.middle - other.middle).limit_length(minf(far * 0.45, 2.0)), 6.5, other.middle)
	if far < 1.3:
		man.pose = "block"
		man.lean = 0.55
		man.low = 0.84
		man.work(other, _flat(other.middle - has.middle).normalized(), 2.5)
		_hands_on(man, other)


## How near its place the ball is when the other one has it.
const LAID_IN := 0.16
## From how near he holds it out in one hand, in metres from his chest to where it goes.
const ONE_HAND := 1.5
## How fast he brings it there, in m/s, and how far it is from his chest by now.
static var HOLDS_OUT_BY := 3.2
## How far under the middle between his shoulders he has it on its way there, in metres.
static var CARRIED_LOW := 0.36
## So long his hand stays on it after the other one's arms have closed, and then open where it was, in seconds.
const STAYS_ON := 0.10
const TRAILS := 0.35
var _gave_from := Vector3.ZERO
var _gave_at := Vector3.ZERO
var _way_out := Vector3.ZERO
## And how far out he can hold it then, from his chest.
static var REACHES := 0.92
## How near somebody is when he has the ball in both arms, and when he starts to, in metres.
const COVERS := Vector2(1.1, 2.6)
var _tight := 0.0


## Where the other hand lies on a ball in his belly: on its skin from below and ahead and from its own side.
func _from_below(man: GridBody, spot: Vector3, hand: int) -> Vector3:
	var way := (man.facing.z * 0.60 - Vector3.UP * 0.65 + man.facing.x * (0.45 - 0.90 * hand)).normalized()
	return spot + way * (BseOval.WIDE + 0.03)


## How far two hands bring a caught ball down in one step, in metres.
const BRINGS := 0.008
## How fast both hands bring it in, in m/s, and where it should be before his chest by now.
const BRINGS_BY := 2.2
var _way_in := Vector3.ZERO
var _brings := -1
var _brings_in := 0.0
var _brought := -9.0
var _takes_over := -9.0
## How long the passer has felt somebody come, in seconds.
var _felt := 0.0


func _run_with(man: GridBody) -> void:
	var goal := 0.0 if man.team == 0 else PI
	man.pose = "carry"
	man.in_both = ball.how == 1
	# In the open he comes up and runs. With somebody in front of him he gets his pads down and puts the other hand over the ball.
	var tight := 0.0
	for other in crowd.men:
		if other.team == 1 - man.team and not other.limp:
			var to := _flat(other.middle - man.middle)
			if to.dot(man.ahead()) > -0.3:
				tight = maxf(tight, 1.0 - smoothstep(COVERS.x, COVERS.y, to.length()))
	_tight = move_toward(_tight, tight, 4.0 * STEP)
	# Pads down only as far as his feet can follow: stuck in the crowd he would go over his own toes.
	man.lean = lerpf(0.50, lerpf(SLOW_LEAN, 0.72, smoothstep(1.5, 4.0, _flat(man.speed).length())), _tight)
	man.low = lerpf(0.90, 0.83, _tight)
	man.pads_down = _tight
	if man.place == "HB" and _hand_off >= 0.0 and time < _hand_off + CLAMPS:
		# Just given to him: both arms close on it, and it is his.
		var low := 1 - man.tucks
		man.hand_to[low] = _from_below(man, ball.at, low)
	elif _tight > 0.35:
		# On the skin of it, from above and from his other side.
		var free := 1 - man.tucks
		var side := (man.facing.z * 0.55 + Vector3.UP * 0.55 + man.facing.x * (0.65 - 1.30 * free)).normalized()
		var over := ball.at + ball.edge(side) + side * 0.022
		man.hand_to[free] = man.x[7 + free].lerp(over, smoothstep(0.35, 0.75, _tight))
	if ball.how == 1:
		# Both hands bring it down to his ribs, and only there does one arm take it.
		_brings_in = _brings_in + STEP if _brings == man.id and time - _brought < 0.1 else 0.0
		_brings = man.id
		_brought = time
		ball.arm = man.tucks
		# Straight there before his chest, however he turns meanwhile.
		var nest := man.facing.transposed() * (GridBall.tucked(man, man.tucks)[0] - man.chest())
		if _brings_in == 0.0:
			_way_in = man.facing.transposed() * (ball.at - man.chest())
		_way_in = _way_in.move_toward(nest, BRINGS_BY * smoothstep(-0.08, 0.16, _brings_in) * STEP)
		var to := man.chest() + man.facing * _way_in + man.speed * STEP
		for i in 2:
			man.hand_to[i] = to + ball.place_of(i) - ball.at
		if ball.pulled_in(0.6 * maxf(_brings_in - 0.42, 0.0) - 0.05, BRINGS):
			ball.regrip(0)
			man.in_both = false
			_takes_over = time
	elif ball.how == 0 and time < _takes_over + 0.35 and not man.limp:
		# The other hand stays on it until the arm is round it.
		if ball.outside(man.x[7 + man.tucks]) > 0.045:
			_takes_over = maxf(_takes_over, time - 0.20)
		var stays := 1 - man.tucks
		if time < _takes_over + 0.12 or ball.outside(man.x[7 + man.tucks]) > 0.045:
			var skin := (man.x[7 + stays] - ball.at).normalized()
			man.hand_to[stays] = ball.at + man.speed * STEP + skin * (ball.at.distance_to(man.x[7 + stays]) - ball.outside(man.x[7 + stays]) + 0.03)
	elif ball.how == 2:
		ball.arm = man.tucks
		ball.regrip(0)
	var to_hole := kind == "run" and man.team == 0 and man.middle.x < -0.6
	var fast := man.top * WITH_BALL if man.middle.x > 0.0 or man.team == 1 else (6.2 + absf(_gap) * 0.12) * man.top / 10.0 * lerpf(0.92, 1.06, clampf((man.rating("Acceleration", 79.0) - 60.0) / 39.0, 0.0, 1.0))
	if _run_to == Vector3.ZERO:
		_run_to = _flat(man.speed)
	if tick % 6 == 0:
		var best := -999.0
		var sees := (100.0 - man.rating("Vision", man.rating("Offensive IQ"))) * 0.03
		for k in range(-6, 7):
			var angle := goal + k * 0.19
			var way := Vector3(cos(angle), 0, sin(angle))
			# How he sees a hole changes slowly: he doesn't guess anew with every look.
			_seen[k + 6] = lerpf(_seen[k + 6], dice.of("vision").randfn(0, sees), 0.25)
			var worth := cos(angle - goal) * 5.0 - absf(angle_difference(angle, _lane)) * 1.1 + _seen[k + 6] * 1.6
			# The way his feet can really take from the speed he has now, and how close it leads past everybody.
			var moves := _run_to
			var at := man.middle
			var near := PackedFloat32Array()
			near.resize(crowd.men.size())
			near.fill(99.0)
			var after := PackedFloat32Array()
			after.resize(crowd.men.size())
			for i in LOOKS:
				moves = moves.move_toward(way * fast, _cuts(moves.length(), man) * LOOK)
				at += moves * LOOK
				for other in crowd.men:
					if other == man:
						continue
					var gap := _flat(other.middle + other.speed * minf((i + 1) * LOOK, 0.4) - at).length_squared()
					if gap < near[other.id]:
						near[other.id] = gap
						after[other.id] = float(i) / LOOKS
			for other in crowd.men:
				if other != man:
					var weighs := (3.4 if other.team == 1 - man.team else 1.5) * (0.35 if other.limp else 1.0)
					worth -= weighs * exp(-near[other.id] / 1.1) * (1.25 - after[other.id])
					# Nobody runs into the back of his own man.
					if other.team == man.team and not other.limp:
						worth -= OWN_MEN * (1.0 - smoothstep(0.45, 0.85, sqrt(near[other.id]))) * (1.25 - after[other.id])
			if to_hole:
				# The play goes through one hole; he only leaves it when it is shut.
				worth -= minf(absf(man.middle.z - man.middle.x * way.z / maxf(way.x, 0.3) - _gap), 5.0) * 0.9
			var edge_z := man.middle.z + way.z * 6.0
			worth -= maxf(absf(edge_z) - 22.5, 0.0) * 1.5
			if worth > best:
				best = worth
				_lane = angle
	# One step after the other: a cut is a push of the feet, not a new direction at once.
	_run_to = _run_to.move_toward(Vector3(cos(_lane), 0, sin(_lane)) * fast, _cuts(_flat(man.speed).length(), man) * STEP)
	man.want = _run_to
	if man.place == "HB" and kind == "run":
		# Past the quarterback first, then to the hole.
		var giver := man_at("QB")
		var by := man.middle - giver.middle
		if giver != man and by.x < 0.25 and absf(by.z) < 0.85:
			man.want = Vector3(maxf(man.want.x, 3.5), 0, signf(by.z) * (0.85 - absf(by.z)) * 6.0)
			_run_to = man.want
	man.face = atan2(man.want.x, man.want.z)
	if crowd.held(man) > 0:
		# Whoever hangs on him shortens his steps and bends him down.
		var hang := minf(crowd.held(man), 4) * (1.15 - man.rating("Break tackle", 60.0) * 0.006)
		man.drives = true
		man.lean = 0.42 + 0.06 * hang
		man.low = 0.90 - 0.035 * hang
		man.want *= 1.0 - 0.13 * hang
		_legs_give(man)
	else:
		_carried = maxf(_carried - STEP * 0.5, 0.0)


## Nobody runs on for long with men hanging on him. Each one who has lost his feet and holds on counts with all he weighs, one who stands and
## has both arms round him with a part of it. So long do the runner's legs take one man of his own weight, in seconds: at no rating, and for
## each point of breaking tackles and of strength. He sinks as they tire, and then they give. Estimates.
const LEGS_TAKE := Vector3(0.10, 0.0040, 0.0015)
const STANDS_ON_HIM := 0.60
const SINKS := 0.22
var _carried := 0.0
func _legs_give(man: GridBody) -> void:
	var load := 0.0
	for other in crowd.men:
		if other.team == man.team:
			continue
		var hands := crowd.hands_on(other, man)
		if hands > 0 and other.limp or hands == 2:
			load += other.weight / man.weight * (1.0 if other.limp else STANDS_ON_HIM)
	_carried = _carried + STEP * load if load > 0.0 else maxf(_carried - STEP * 0.5, 0.0)
	var takes := LEGS_TAKE.x + man.rating("Break tackle", 60.0) * LEGS_TAKE.y + man.rating("Strength", 60.0) * LEGS_TAKE.z
	man.low -= SINKS * smoothstep(0.2, 1.0, _carried / takes)
	if _carried > takes:
		_carried = 0.0
		man.goes_down(crowd.now)


func _defense(man: GridBody, qb: GridBody, hb: GridBody) -> void:
	var has := ball.holder
	var read := 0.62 - man.rating("Play recognition", man.rating("Defensive IQ")) * 0.004
	var guess: Dictionary = expects.get(man.id, {})
	var runs: bool = not guess.is_empty() and guess["what"] in [RUN_INSIDE, RUN_OUTSIDE]
	if not guess.is_empty() and has and has != qb:
		# It is what he waited for, or it isn't.
		read = read * (1.0 - 0.5 * guess["early"]) if runs else read + 0.30 * guess["fooled"]
	# He stays down in his stance until he has read the snap.
	var waits := time < (0.10 if man.place in ["CB", "SS", "FS"] else read * 0.5) and man.pose in ["wait", "split"]
	if not waits:
		man.pose = "ready"
		man.lean = 0.30
		man.low = 0.90
	# Whoever comes is a rusher, wherever he lined up, and an end who drops is none.
	var comes := coverage.comes(man)
	var line := man.id < 15 and comes
	if thrown and has == null:
		if not comes or man.middle.x > 1.5:
			var left := maxf(arrives - time, 0.05)
			if _plays_ball(man, left):
				_get_ball(man)
			elif man.middle.x > aims.x and _is_last(man, target):
				# Nobody is behind him and the ball isn't his: he stays over the top, between the catch and the end zone, and is already
				# on his way back when the receiver turns upfield. Who knows the game less comes up too far.
				var knows := man.rating("Defensive IQ") * 0.01
				# The receiver goes on the way he runs now: that is where he will have to be, not where the ball is caught.
				var leads := target.speed.z * lerpf(0.2, 1.0, smoothstep(0.35, 0.85, knows))
				var over := aims + Vector3(lerpf(1.6, 3.6, smoothstep(0.35, 0.85, knows)) * clampf(target.speed.length() / 5.0, 0.5, 1.3), 0, leads)
				_go(man, over, clampf(_flat(over - man.middle).length() / maxf(left, 0.25), 1.5, 99.0), aims)
			elif target and _flat(target.middle - man.middle).length() < CONTESTS:
				_contests(man, left)
			elif man.middle.distance_to(aims) < left * man.top + 3.0:
				_go(man, aims, 99.0)
			else:
				# Too far for the ball: he goes where the receiver would run after the catch, and saw the ball leave.
				var after := aims + Vector3(clampf((man.middle.distance_to(aims) - left * man.top) * 0.9, 2.0, 11.0), 0, 0)
				_go(man, after, 99.0, aims)
		elif _sees_it_gone(man):
			_pulls_up(man, qb)
		return
	if line and time > 0.12 and _sells_run() and (has == qb or has == hb and time < _hand_off + read * 0.5) and _flat(has.middle - man.middle).length() > 2.2:
		_holds_gap(man)
		return
	if has and has != qb or has == qb and line and time > 0.12:
		if has != qb and time < _hand_off + read * (0.4 if _fires >= 0.0 else 1.0) and not line and result != "caught":
			# He hasn't seen yet who has the ball, but he sees who comes at him.
			_meets_block(man, has)
			return
		_chase(man, has, line)
		return
	if comes and not line:
		if not waits:
			coverage.plays(self, man, qb, hb, read)
		return
	if not line and _bites(man, qb, hb, guess, runs, read):
		return
	if line:
		if time >= read * 0.5:
			_go(man, qb.middle, 5.0)
		return
	if time < read * (0.35 if man.id >= 18 else 0.8):
		return
	coverage.plays(self, man, qb, hb, read)


## The line in front of him fires out low: that is a run. Until he sees who has the ball he stays in his gap, goes into the blocker across
## from him and a step over the line, and the ends don't let anybody outside. Running at the passer there would open the gap.
func _holds_gap(man: GridBody) -> void:
	var at: float = _gap_of.get(man.id, NAN)
	if is_nan(at):
		at = man.middle.z + (0.3 * signf(man.middle.z) if absf(man.middle.z) > 2.5 else 0.0)
		_gap_of[man.id] = at
	_go(man, Vector3(-0.4, 0, at), 3.2, Vector3(-4.0, 0, at * 0.6))
	man.lean = 0.42
	man.low = 0.80
var _gap_of := {}


## A rusher needs a moment to see that the ball is gone; who reads the game well sees it in the quarterback's arm.
func _sees_it_gone(man: GridBody) -> bool:
	return time > _threw + 0.30 - man.rating("Play recognition", man.rating("Defensive IQ")) * 0.002


## The ball is gone, so the quarterback may not be hit any more: he lets go of him, stops if he can or goes past him, and then trots
## after the ball.
func _pulls_up(man: GridBody, qb: GridBody) -> void:
	for hold in crowd.holds:
		if hold.man == man:
			hold.most = 0.0
	man.hand_to = [Vector3.INF, Vector3.INF]
	man.drives = false
	var gap := _flat(qb.middle - man.middle)
	var goes := _flat(man.speed)
	var closing := goes.dot(gap.normalized())
	if gap.length() > 2.5 or closing < 0.3 and gap.length() > 0.9:
		_go(man, aims, 3.5)
		if gap.length() < 3.0 and man.want.dot(gap) > 0.0:
			man.want = man.want.slide(gap.normalized())
		return
	# In his way: aside on the side he is on already, as hard as his feet brake.
	var aside := gap.normalized().cross(Vector3.UP)
	if aside.dot(goes) < 0.0:
		aside = -aside
	man.pose = "loose"
	man.low = 0.97
	man.lean = 0.05
	man.face = atan2(gap.x, gap.z)
	man.want = (aside * 1.6 - gap.normalized() * 1.2).limit_length(2.0)


## He goes up for a run he only expects, or for one he believes he has seen. He finds out with his eyes, like everybody: the quarterback
## drops back, or still has the ball after the runner has gone by.
func _bites(man: GridBody, qb: GridBody, hb: GridBody, guess: Dictionary, runs: bool, read: float) -> bool:
	if not man.place in ["MLB", "LOLB", "ROLB", "SS"]:
		return false
	var deep := 3.0 if man.place == "SS" else 0.0
	var at := clampf(hb.middle.z + hb.speed.z * 0.4, -5.0, 5.0)
	if man.place != "MLB":
		# Each has his own gap to fill, the ones outside outside.
		at = lerpf(man.middle.z, at, 0.45)
	var te := man_at("TE")
	if man.place == "LOLB" and te.middle.x > 0.3 and te.speed.x > 2.5 and (not runs or guess["stage"] < BseRecall.ANTICIPATES):
		# His own man runs a route: that he sees at once, unless he was already sure of the run.
		return false
	var primed: float = guess["early"] if runs else 0.0
	# Linemen come out of their stance on every play. By now a runner would have the ball: whoever reads the game well sees that first.
	var still_his := time > GIVEN_BY + (1.0 - man.rating("Play recognition", man.rating("Defensive IQ")) * 0.01) * 0.6
	if _fires >= 0.0 and _faked < 0.0 and not still_his and time > _fires + read * 0.7 * (1.0 - 0.6 * primed) + (0.0 if guess.is_empty() or runs else 0.3 * guess["fooled"] as float):
		# The line comes at him: he steps up into his gap, the further the surer he is.
		var reads := smoothstep(0.35, 0.90, man.rating("Play recognition", man.rating("Defensive IQ")) * 0.01)
		_go(man, Vector3(lerpf(lerpf(3.0, 2.0, reads), 1.6, primed) + deep, 0, at), lerpf(lerpf(3.5, 5.2, reads), 5.8, primed), hb.middle)
		_meets_block(man, hb)
		return true
	if _faked >= 0.0 and time > _faked + read * (0.4 if _fires >= 0.0 else 1.0) * (1.0 - 0.5 * primed):
		var eyes := 0.28 + (100.0 - man.rating("Play recognition", man.rating("Defensive IQ"))) * 0.006
		var sure: float = 0.0 if guess.is_empty() else guess["early"] * (0.55 if runs else -0.5)
		if time < _faked + read + maxf(eyes + sure, 0.0):
			_go(man, Vector3(1.2 + deep, 0, at), 5.5)
			return true
		return false
	if not runs or guess["stage"] < BseRecall.LEANS or _faked >= 0.0:
		return false
	# Nothing handed off by now: he sees that he was wrong, later the surer he was.
	if time < (0.22 if guess["jumps"] else 0.32) or time > 1.05 + 0.5 * guess["fooled"]:
		return false
	_go(man, Vector3((1.4 if guess["jumps"] else 2.7) + deep, 0, at), 5.0 if guess["jumps"] else 3.0, qb.middle)
	return true


## Seconds after the snap by which the quarterback has handed the ball off in any run.
const GIVEN_BY := 1.10


## A blocker comes at him: he does not run into him upright. He shortens his steps, sinks, turns to him and gets his hands on him first.
func _meets_block(man: GridBody, has: GridBody) -> void:
	var by := _nearest(man, has.team)
	if by == null or by == has or by.limp:
		return
	var gap := _flat(by.middle - man.middle)
	var far := gap.length()
	var closing := -_flat(by.speed - man.speed).dot(gap.normalized())
	if far > 1.0 + maxf(closing, 0.0) * 0.35 or far > 2.6:
		return
	var near := 1.0 - smoothstep(0.9, 2.2, far)
	man.low = minf(man.low, lerpf(0.90, 0.80, near))
	man.lean = lerpf(man.lean, 0.42, near)
	man.face = atan2(gap.x, gap.z)
	# Enough toward him to stand up to the push, no more.
	man.want = man.want.lerp(gap.normalized() * 1.6, near)
	if far < 1.35:
		# As in any block: feet driving, hands on him, and he holds his ground.
		man.work(by, gap.normalized(), 2.5)
		man.drives = true
		man.pose = "block"
		man.lean = 0.60
		man.low = 0.82
		_hands_on(man, by)


## Does a defender go for the ball with his hands? He has to have seen it in the air: who has it in his eyes does, and who runs with his
## back to it looks round for it, sooner with better ball skills and a better eye for the play. And he has to get there as soon as the
## receiver; otherwise he goes on to the man.
func _plays_ball(man: GridBody, left: float) -> bool:
	var skill := (man.rating("Ball skills", 55.0) + man.rating("Play recognition", man.rating("Defensive IQ", 60.0))) * 0.5
	if not _saw.has(man.id):
		if time < _threw + 0.42 - skill * 0.003:
			return false
		var to_ball := (ball.at - man.x[2]).normalized()
		if to_ball.dot(man.facing.z) < 0.15 and left > 0.15 + skill * 0.006:
			return false
		_saw[man.id] = true
	if left > 0.75 or _tried.has(man.id):
		return false
	var spot := Vector3(aims.x, 0, aims.z)
	var mine := (_flat(man.middle + man.speed * left * 0.6) - spot).length()
	var his := (_flat(target.middle + target.speed * left * 0.6) - spot).length() if target else 9.0
	return mine < his + 0.1 + skill * 0.004 and mine < 1.2 + left * man.top * 0.5


func _deepest_man() -> GridBody:
	var far: GridBody = crowd.men[8]
	for man in crowd.men:
		if man.team == 0 and man.middle.x > far.middle.x:
			far = man
	return far


## The seconds until somebody this fast can be where a man will be who is `gap` away and moves this fast; 4 if he never catches him.
static func _meets(gap: Vector3, moves: Vector3, fast: float) -> float:
	gap.y = 0.0
	var a := moves.length_squared() - fast * fast
	var b := gap.dot(moves)
	var c := gap.length_squared()
	if absf(a) < 0.01:
		return clampf(-c / (2.0 * b), 0.0, 4.0) if b < -0.01 else 4.0
	var under := b * b - a * c
	if under < 0.0:
		return 4.0
	var root := sqrt(under)
	var one := (-b - root) / a
	var two := (-b + root) / a
	var first := minf(one, two) if minf(one, two) > 0.0 else maxf(one, two)
	return clampf(first, 0.0, 4.0) if first > 0.0 else 4.0


## The last man between the runner and the end of the field.
func _is_last(man: GridBody, has: GridBody) -> bool:
	var ahead := _way()
	if (man.middle.x - has.middle.x) * ahead < 2.0:
		return false
	for other in crowd.men:
		# Somebody deeper but far out at the sideline is no help.
		if other != man and other.team == man.team and not other.limp and (other.middle.x - man.middle.x) * ahead > 0.0 and absf(other.middle.z - has.middle.z) < LAST_WIDE:
			return false
	return true


const LAST_WIDE := 3.5
## The last man has to be on his way back when the runner gets to him: so many seconds ahead he starts, and at this share of his speed.
const BACKS_UP := 1.25
const GOES_BACK := 0.80
## Nobody runs quite as fast with a ball under his arm and only the other one to swing. An estimate.
const WITH_BALL := 0.92


## Across to the runner's line no faster than he needs to be there when the runner is: who gets there at a run can't stop and goes past him.
static var TIMES_IT := true
func _cuts_off(man: GridBody, has: GridBody, otherwise: Vector3) -> Vector3:
	var line := _flat(has.speed)
	if line.length() < 2.0:
		return otherwise
	line = line.normalized()
	var gap := _flat(has.middle - man.middle)
	var left := -gap.dot(line)
	if left < 0.3:
		return otherwise
	var off := gap + line * left
	var until := clampf(left / maxf(_flat(has.speed - man.speed).dot(line), 1.0), 0.20, 1.5)
	return line * otherwise.dot(line) + (off / until).limit_length(man.top * 0.85)


## The last metres to a runner who comes toward him: he looks how far the two would miss each other, the way they run and the way the
## runner speeds up, and pushes off to that side now, not when it is too late. Who knows the game less sees it later and less well.
const STEERS := 3.5
func _steers(man: GridBody, has: GridBody, gap: Vector3, knows: float) -> void:
	var far := gap.length()
	var line := gap / maxf(far, 0.1)
	var meets := _flat(man.speed - has.speed).dot(line)
	if far > 9.0 or far < 0.5 or meets < 2.5 or has.place == "QB" and has.team == 0:
		return
	var left := clampf(far / meets, 0.18, 1.4)
	var miss := gap + _flat(has.speed - man.speed) * left + _flat(has.wishes) * (0.5 * left * left * knows)
	miss -= line * miss.dot(line)
	var push := (miss * STEERS / (left * left)).limit_length(9.0)
	var now := _flat(man.speed)
	var sees := smoothstep(0.30, 0.75, knows) * (1.0 - smoothstep(6.0, 9.0, far))
	var steers := line * man.want.dot(line) + (now - line * now.dot(line)) + push / 7.0
	man.want = man.want.lerp(steers.limit_length(man.top), sees)


## Does he leave his feet for him? Only when he won't get there running, and when a dive reaches him. A good tackler judges that well.
func _dives(man: GridBody, has: GridBody, gap: Vector3) -> bool:
	var far := gap.length()
	# The faster the two come together, the earlier he has to leave the ground.
	var comes := _flat(man.speed - has.speed).dot(gap / maxf(far, 0.01))
	if far < 0.75 or far > 2.3 + clampf(comes - 2.0, 0.0, 9.0) * 0.22 or has.speed.length() < 3.0 or not man.on_feet or man.dazed > 0.0:
		return false
	if gap.normalized().dot(man.ahead()) < 0.1 or crowd.hands_on(man, has) > 0:
		return false
	for hold in crowd.holds:
		if hold.on == man and hold.man.team != man.team:
			return false
	var by := _flat(has.speed - man.speed) + _flat(has.wishes) * (0.15 * man.rating("Tackling", 55.0) * 0.01)
	var when := clampf(-gap.dot(by) / maxf(by.length_squared(), 0.01), 0.0, 1.0)
	var passes := (gap + by * when).length()
	if when > 0.36 or passes < DIVE_MISS and when > 0.02:
		# Not yet, or he runs right into his arms.
		return false
	var there := gap + by * DIVE_TAKES
	var short := maxf(there.length() - 0.80, 0.0)
	# It is now or never when the runner is about to be past him: then he throws himself at his legs from further off, too.
	if short > (DIVE_LAST if when < 0.26 and gap.dot(by) < 0.0 else DIVE_FAR) or there.normalized().dot(man.ahead()) < 0.2:
		return false
	var errs := (105.0 - man.rating("Tackling", 55.0)) * 0.006
	man.dive(there.rotated(Vector3.UP, dice.of("dives").randfn(0.0, errs)))
	return man.flies >= 0.0


## How long until a dive arrives, in seconds, and how far beyond his arms it takes him in that time, in metres.
const DIVE_TAKES := 0.30
## How long he lets himself be dragged before he hangs on with all his weight, in seconds, less what a good tackler knows; an estimate.
const HANGS_ON := 0.65
const DRAGGED := 1.3
## How much more two arms closed round a man hold than each hand alone; an estimate.
const WRAP := 2.2
## How fast arms slide down a leg, in lengths of a thigh or shin a second; an estimate.
const SLIDES := 1.6
## How long a held runner who gains nothing may still fight before the whistle goes, in seconds.
const WHISTLE := 0.9
## Faster than this, in m/s, nobody is stopped, whichever way he goes.
const STILL_GOES := 1.0
## And after how long the officials blow it dead even if he still doesn't fall.
const STOPPED := 1.8
static var DIVE_FAR := 0.45
## Passing closer than this, in metres from middle to middle, a shoulder gets there and nobody has to dive.
const DIVE_MISS := 0.95
const DIVE_LAST := 1.10
## How fast a tackler who has shortened his steps still comes at the runner, in m/s.
const COMES_ON := 4.6
## From how far off he gets his pads down for the hit, in metres.
const STRIKES := 1.9


## Whoever has him doesn't run along: he sinks, digs his feet in and pulls. If that is not enough he goes down and hangs on with all he
## weighs. A good tackler does it at once.
const GOES_ALONG := 0.12
## A tackler who lies further under the runner than this, in metres, no longer squeezes: the runner rolls off him.
const UNDER_HIM := 0.15
## When the runner last stood.
var has_gone := 0.0
func _drag_down(man: GridBody, has: GridBody) -> void:
	if crowd.hands_on(man, has) == 0:
		_has_since.erase(man.id)
		return
	if not _has_since.has(man.id):
		_has_since[man.id] = time
		_hit_with[man.id] = maxf(_flat(man.speed - has.speed).dot(_flat(has.middle - man.middle).normalized()), 0.0)
	var sacks := _in_pocket(has)
	var since: float = time - _has_since[man.id]
	# After the hit his hips come in under him and his chest comes up: so he can drive.
	var rises := smoothstep(0.10, 0.60, since)
	man.low = 0.74 if sacks else lerpf(STRIKES_LOW, 0.74, rises)
	man.lean = 0.62 if sacks else lerpf(STRIKES_LEAN, LEANS_ON, rises)
	man.dips = not sacks
	man.drives = true
	# He keeps his feet going and runs through him, and pulls the thighs in to his own chest.
	var through := _flat(has.middle - man.middle).normalized()
	man.want = through * SACKS_AT + _flat(has.speed) * 0.5 if sacks else _flat(has.speed) + through * DRIVES_ON
	man.face = atan2(through.x, through.z)
	# Only with both arms round him: one hand alone would only tear itself off. Closed arms hold better than a hand full of cloth.
	if crowd.hands_on(man, has) == 2:
		var pulls := man.chest().lerp(man.hips(), 0.45) + through * 0.26
		for hold in crowd.holds:
			if hold.man == man and hold.on == has:
				if not sacks and not man.limp and (not has.limp or man.middle.y > has.middle.y - UNDER_HIM):
					crowd.pull_in(man, has, hold.part, hold.most * ARMS_PULL)
				man.hand_to[hold.hand] = pulls + man.facing.x * (0.14 - 0.28 * hold.hand) if sacks else _slides_round(man, has, hold)
				_closes_round(hold, has)
	elif sacks:
		# One hand on the passer is no sack: the other arm comes round him too.
		for hold in crowd.holds.duplicate():
			if hold.man == man and hold.on == has:
				_other_arm(man, has, hold)
	if sacks:
		# With one hand on his sleeve he doesn't throw himself down: he stays on his feet and closes in.
		if since > LANDS_ON_HIM - man.rating("Tackling", 55.0) * 0.002 and (crowd.hands_on(man, has) == 2 or _body_gap(man, has) < TOUCHES):
			man.goes_down(crowd.now)
		return
	# The runner has lost his feet: nobody holds him up. Whoever has him keeps driving over him, lower and lower, and lands on top: he lets
	# himself go only once the runner is under him.
	if has.limp:
		var gone := time - has_gone
		man.low = lerpf(man.low, 0.50, smoothstep(0.0, 0.25, gone))
		man.lean = lerpf(man.lean, 1.0, smoothstep(0.0, 0.25, gone))
		if has.hips().y < man.hips().y - 0.10 or has.hips().y < 0.50 or gone > GOES_ALONG:
			man.goes_down(crowd.now)
		return
	has_gone = time
	# He stays on his feet and drives. Only with his arms locked round him does he let his weight hang, or when he has been dragged along
	# behind him for a while and can't run with it any more.
	var locked := false
	for hold in crowd.holds:
		locked = locked or hold.man == man and hold.on == has and _wrapped.has(hold)
	var dragged := _flat(has.speed).dot(through) > 1.5
	var tackles := man.rating("Tackling", 55.0) * 0.003
	if since > (DRAGGED if dragged else 1.6) - tackles and has.speed.length() > 1.0 or locked and since > HANGS_ON - tackles:
		man.goes_down(crowd.now)


## His lean while he has him, in radians, and how much of what his hands hold his arms pull with; estimates.
## How far over and how low a sure tackler is when his shoulder meets the runner, and how long before that he starts down, in seconds.
const STRIKES_LEAN := 1.0
const STRIKES_LOW := 0.66
const STRIKES_FOR := 0.28
const LEANS_ON := 0.8
## How much of what his hands pull can lift the runner, once he has lost his feet and before; estimates.
const LOOSENS := 0.7
const LIFTS := 0.0
const LIFTS_UP := 0.5
const KEEPS_ON := 1.0
const ARMS_PULL := 0.8
## How much faster than the runner a tackler who has him drives his feet into him, in m/s; an estimate.
const DRIVES_ON := 4.5
## How far his hands have to be round the man, in radians, and how near his own body, in metres, before two arms hold as a ring does.
const ROUND_HIM := 2.0
const AGAINST_HIM := 0.06


## A hand that has him doesn't stay where it landed: it slides along his body, each on its own side, until the two meet behind him.
const SLIDES_ROUND := 0.95
const HANDS_MEET := 0.35
## The runner's lean in the crowd while he hardly gets ahead, in radians; an estimate.
const SLOW_LEAN := 0.50
## How far apart two legs may be for arms to close round both, half of it, in metres.
const BOTH_LEGS := 0.16
## Where sliding hands may get to: from the shins up to the thighs, and from the thighs up to hips and trunk.
const ON_SHINS: Array[int] = [8, 9, 10, 11]
const ON_HIM: Array[int] = [8, 9, 2, 0]
## Which way the elbows of arms go that close round somebody, in his own space, x to the outside: out, so that the forearm goes round him and
## not into him.


## Who goes down with one arm round him brings the other one round as well, on its own side.
func _other_arm(man: GridBody, has: GridBody, hold: BseCrowd.Hold) -> void:
	var k := 1 - hold.hand
	var at := has.x[GridBody.PARTS[hold.part * 2]].lerp(has.x[GridBody.PARTS[hold.part * 2 + 1]], hold.at)
	if man.x[3 + k].distance_to(at) > ARMS_LENGTH * man.size:
		return
	_opens_elbows(man)
	var far := _flat(at - man.chest()).normalized()
	var own := Vector3(far.z, 0, -far.x) * (1.0 - 2.0 * k)
	var wide := BseCrowd.skin_of(has, hold.part) + 0.04
	# Beside him first, and behind him once the hand is past his side.
	var past := smoothstep(0.02, 0.10, _flat(man.x[7 + k] - at).dot(far) + 0.06)
	man.hand_to[k] = at + (own * lerpf(1.0, 0.5, past) + far * lerpf(0.2, 0.9, past)) * wide
	man.hugs = true
	crowd.take_hold(man, k, has, hold.most, ON_SHINS if hold.part >= 10 else ON_HIM, _grabs_from(man))
## Who had the passer, slipped off and lies at his feet still gets an arm round his legs, as long as he is that near, in metres.
const AT_HIS_FEET := 0.30
func _grabs_legs(has: GridBody) -> void:
	for man in crowd.men:
		if man.team == has.team or man.team > 1 or not man.limp or man.rises >= 0 or not _has_since.has(man.id) or crowd.hands_on(man, has) > 0 or _body_gap(man, has) > AT_HIS_FEET:
			continue
		for k in 2:
			var from := man.x[3 + k]
			var best := INF
			for part: int in [8, 9, 10, 11]:
				var at := Geometry3D.get_closest_point_to_segment(from, has.x[GridBody.PARTS[part * 2]], has.x[GridBody.PARTS[part * 2 + 1]])
				var far := from.distance_to(at)
				# In front of him, and no further than a bent arm gets.
				if far < best and far < ARMS_LENGTH * man.size and (at - from).dot(man.facing.z) > 0.0:
					best = far
					man.hand_to[k] = at + (at - from).normalized() * BseCrowd.skin_of(has, part)
			if best < INF:
				man.hugs = true
				crowd.take_hold(man, k, has, GRABS_WITH, [8, 9, 10, 11], _grabs_from(man))


## How hard such an arm holds, in newtons; an estimate.
const GRABS_WITH := 900.0
## How near, in metres for a man of 1.85 m, a shoulder has to be for its arm to get round something.
const ARMS_LENGTH := 0.75
const ROUND_ELBOWS := Vector3(1.0, -0.25, 0.0)
func _opens_elbows(man: GridBody) -> void:
	man.elbows = ROUND_ELBOWS


func _slides_round(man: GridBody, has: GridBody, hold: BseCrowd.Hold) -> Vector3:
	_opens_elbows(man)
	crowd.slides_on(hold, ON_SHINS if hold.part >= 10 else ON_HIM)
	var at := has.x[GridBody.PARTS[hold.part * 2]].lerp(has.x[GridBody.PARTS[hold.part * 2 + 1]], hold.at)
	var wide := BseCrowd.skin_of(has, hold.part) + 0.04
	if hold.part >= 8:
		# Round both legs, not round one of them.
		var other := hold.part ^ 1
		var beside := has.x[GridBody.PARTS[other * 2]].lerp(has.x[GridBody.PARTS[other * 2 + 1]], hold.at)
		wide += minf(at.distance_to(beside) * 0.5, BOTH_LEGS)
		at = at.move_toward(beside, minf(at.distance_to(beside) * 0.5, BOTH_LEGS))
	var far := _flat(at - man.chest()).normalized()
	var own := Vector3(far.z, 0, -far.x) * (1.0 - 2.0 * hold.hand)
	var lies := _flat(man.x[7 + hold.hand] - at)
	var turn := maxf(atan2(maxf(lies.dot(own), 0.0), lies.dot(far)) - SLIDES_ROUND, HANDS_MEET)
	return at + (far * cos(turn) + own * sin(turn)) * wide


## Two arms only hold better than two hands when they are really round him, with the tackler's body against his.
func _closes_round(hold: BseCrowd.Hold, has: GridBody) -> void:
	if _wrapped.has(hold) or crowd.hands_on(hold.man, has) < 2:
		return
	var man: GridBody = hold.man
	if _flat(man.x[7] - has.middle).angle_to(_flat(man.x[8] - has.middle)) < ROUND_HIM or _body_gap(man, has) > AGAINST_HIM:
		return
	_wrapped[hold] = true
	hold.wraps = true
	hold.most *= WRAP


## How far the tackler's trunk and shoulders are from the runner's trunk, hips and legs, in metres.
static func _body_gap(man: GridBody, has: GridBody) -> float:
	var best := 9.0
	for a: int in [0, 1]:
		var p := man.x[GridBody.PARTS[a * 2]]
		var q := man.x[GridBody.PARTS[a * 2 + 1]]
		for b: int in [0, 1, 2, 8, 9]:
			var r := has.x[GridBody.PARTS[b * 2]]
			var s := has.x[GridBody.PARTS[b * 2 + 1]]
			var at := BseSolid.nearest(p, q, r, s)
			best = minf(best, p.lerp(q, at.x).distance_to(r.lerp(s, at.y)) - man.thick[a] - has.thick[b])
	return best


## How hard a rusher keeps running through the passer he has, in m/s, and after how long, in seconds, all his weight goes down with him.
const SACKS_AT := 6.0
const LANDS_ON_HIM := 0.60


## Hands on a man who already runs past or away are a foul: the blocker opens them. Only who is still in the way may hold on.
func _lets_go(blocker: GridBody, on: GridBody) -> bool:
	var goes := _flat(on.speed)
	return ball.holder != null and goes.length() > 3.0 and goes.normalized().dot(_flat(blocker.middle - on.middle).normalized()) < 0.45


func _open_hands() -> void:
	for i in range(crowd.holds.size() - 1, -1, -1):
		var hold := crowd.holds[i]
		if hold.man.team == 0 and hold.on.team == 1 and not hold.on.limp and _lets_go(hold.man, hold.on):
			crowd.holds.remove_at(i)


## Is this the passer with the ball, still behind the line?
func _in_pocket(has: GridBody) -> bool:
	return has.place == "QB" and has.team == 0 and has == ball.holder and not _sells_run() and not _scrambles


## Nobody has to guess where a passer will be: whoever is free runs through him and not up to him, pads low, and only his arms close.
const RUNS_THROUGH := 3.4
## How much of his sideways speed a rusher steers against, with a Defensive IQ of 0 and of 100; estimates.
const TAKES_OFF := Vector2(0.8, 2.6)
func _hits_passer(man: GridBody, has: GridBody, gap: Vector3, far: float) -> void:
	var way := gap / maxf(far, 0.1)
	man.want = way * man.top + _flat(has.speed) * 0.5
	# Whoever comes round a blocker still goes sideways. He takes that off on the way, or it carries him past: the smarter, the sooner.
	var aside := _flat(man.speed - has.speed)
	aside -= way * aside.dot(way)
	man.want -= aside * lerpf(TAKES_OFF.x, TAKES_OFF.y, man.rating("Defensive IQ") * 0.01)
	man.face = atan2(way.x, way.z)
	man.lean = lerpf(0.66, 0.50, smoothstep(0.9, 2.4, far))
	man.low = lerpf(0.78, 0.90, smoothstep(0.9, 2.4, far))


## Somebody has the passer. He didn't see it coming or has no room: he braces nothing, his knees give and he folds over the ball.
const KNEES_GIVE := 0.55
## How long two arms have to be round him before the weight on them tells, in seconds.
const PULLS_AFTER := 0.15
func _is_sacked(qb: GridBody) -> void:
	if _caught_at < 0.0:
		_caught_at = time
	var gives := smoothstep(0.05, KNEES_GIVE, time - _caught_at)
	qb.want = Vector3.ZERO
	qb.drives = false
	qb.stands_tall = 0.0
	qb.feet_ahead = 9.0
	qb.swept = Vector3.ZERO
	var goes := _flat(qb.speed)
	if qb.left_alone < 0.15 and goes.length() > 1.2:
		qb.swept = goes
	else:
		# Nobody came at full speed, but two arms round his waist and all the weight behind them take him over as well.
		for man in crowd.men:
			if man.team == 1 and crowd.hands_on(man, qb) == 2 and _has_since.has(man.id) and time - _has_since[man.id] > PULLS_AFTER:
				qb.swept = _flat(qb.middle - man.middle).normalized() * lerpf(1.8, 3.0, clampf((man.weight - 90.0) / 60.0, 0.0, 1.0))
				break
	qb.low = lerpf(0.88, 0.62, gives)
	qb.lean = lerpf(0.20, 0.50, gives)


## How fast a tackler goes over on top of the man he brought down, in m/s at his middle; an estimate.
const FALLS_ON := 2.4
## With his hips lower than this, in metres for a man of normal size, a tackler who is being pulled along hangs on and no longer runs.
const HANGS_BELOW := 0.54


## What happens to tacklers round the runner: who hangs on is dragged, who has him when he falls lands on him. The runner himself goes down
## when the push of a shoulder, arms round his legs and the weight on him take his feet from under him, and never by a clock.
func _is_tackled() -> void:
	var has: GridBody = ball.holder
	for man in crowd.men:
		man.trails = Vector3.ZERO
		if has and man.team == 1 - has.team:
			man.swept = Vector3.ZERO
			if has.limp and not man.limp and not _in_pocket(has) and crowd.hands_on(man, has) == 2 and _lands_with(man, has):
				# He had him, so he goes over with him, forward and on top of him.
				man.swept = _flat(has.middle - man.middle).normalized() * FALLS_ON
	for hold in crowd.holds:
		if hold.on == has and hold.man.team != has.team and not hold.man.limp and hold.man.hips().y < HANGS_BELOW * hold.man.size and _flat(has.speed).length() > 1.5:
			# Pulled down this low he can't run along any more: his legs go and drag behind him, they don't split.
			hold.man.goes_down(crowd.now)
		if hold.man.limp and hold.on == has and hold.man.team != has.team:
			var pulled := _flat(has.hips() - hold.man.hips())
			if pulled.length() > 0.25 and _flat(has.speed).dot(pulled.normalized()) > 1.2:
				hold.man.trails = pulled.normalized()
	if has == null or has.limp or has.flies >= 0.0 or not _in_pocket(has):
		_gone = 0.0
		return
	# A passer is run over, which needs no help, but nobody drags a fallen man along by the leg.
	var pulls := 0.0
	var first: GridBody = null
	for man in crowd.men:
		if man.team != has.team and man.team < 2 and man.limp and _has_since.has(man.id) and crowd.hands_on(man, has) > 0:
			pulls += 1.0
			first = man
	_gone = clampf(_gone + (pulls / 0.38 if pulls > 0.0 else -1.5) * STEP, 0.0, 1.0)
	if _gone >= 1.0 and first:
		has.swept = _flat(has.middle - first.middle).normalized() * 2.4


## The first two who have their arms round him land with him; the others stay up.
func _lands_with(man: GridBody, has: GridBody) -> bool:
	var before := 0
	for mate in crowd.men:
		if mate != man and mate.team == man.team and _has_since.has(mate.id) and crowd.hands_on(mate, has) == 2 and _has_since[mate.id] <= _has_since.get(man.id, INF):
			before += 1
	return before < 2


## How much of what his feet can hold is left to a runner somebody has hold of, with hands on him and with arms locked round him.
const KEEPS_UP := 1.0
const KEEPS_LOCKED := 0.4


## How much one arm on a part takes from the stride of who is held: round the trunk or hips little, round a thigh more, round a shin most.
## Estimates; held against how often a wrapped runner gets away.
const HINDERS := {0: 0.20, 1: 0.12, 2: 0.30, 4: 0.03, 5: 0.03, 8: 0.36, 9: 0.36, 10: 0.45, 11: 0.45}


## Arms round his legs shorten the runner's steps: nobody sprints with a man hanging on his thigh. Strong runners keep their feet going
## longer, and good tacklers hold tighter.
func _hindered() -> void:
	for man in crowd.men:
		man.stride_left = 1.0
		man.on_his_feet = 0.0
	var has := ball.holder
	if has == null:
		return
	for hold in crowd.holds:
		if hold.on != has or hold.man.team == has.team:
			continue
		if not has.limp and not _in_pocket(has) and crowd.hands_on(hold.man, has) == 1:
			# He slips past the shoulder and one stretched arm is left: see FINGERS.
			hold.most = minf(hold.most, GRABS_WITH * _reaches_only(hold.man, has))
		# Both arms closed round him hold better than two hands full of cloth, whether the tackler stands, dives or hangs on.
		_closes_round(hold, has)
		if not _in_pocket(has):
			has.on_his_feet = KEEPS_UP if not _wrapped.has(hold) and has.on_his_feet != KEEPS_LOCKED else KEEPS_LOCKED
		var tight: float = 1.0 + ((hold.man as GridBody).rating("Tackling", 55.0) - has.rating("Break tackle", 40.0)) * 0.006
		has.stride_left *= 1.0 - clampf(HINDERS.get(hold.part, 0.05) * tight, 0.0, 0.6)


## The arms of a man who lies or hangs slide down what they hold: from the hips to the thighs, to the knees and to the ankles.
func _arms_slide() -> void:
	for hold in crowd.holds:
		if not hold.man.limp or hold.on.limp or hold.on.team == hold.man.team:
			continue
		if hold.man.x[7 + hold.hand].y > hold.on.hips().y + 0.15:
			continue
		if hold.part in [0, 2]:
			var near := 0 if hold.man.x[7 + hold.hand].distance_to(hold.on.x[9]) < hold.man.x[7 + hold.hand].distance_to(hold.on.x[10]) else 1
			hold.part = 8 + near
			hold.at = 0.10
		elif hold.part in [8, 9]:
			hold.at += SLIDES * STEP
			if hold.at >= 1.0:
				hold.part += 2
				hold.at = 0.0
		elif hold.part in [10, 11]:
			hold.at = minf(hold.at + SLIDES * STEP, 0.8)


## Runs to where the ball will be, gets low, and wraps up. If a blocker is on him he works past the blocker's shoulder.
## Is that blocker his to deal with? One who has hold of him or stands between him and the runner is; who is busy with somebody else beside
## him is not.
## Is he the last one on his side of a runner who still has to come by?
func _keeps_edge(man: GridBody, has: GridBody) -> bool:
	var side := signf(man.middle.z - has.middle.z)
	if (man.middle.x - has.middle.x) * _way() < -1.0 or absf(man.middle.z - has.middle.z) < 1.0:
		return false
	for mate in crowd.men:
		if mate != man and mate.team == man.team and not mate.limp and (mate.middle.z - man.middle.z) * side > 0.5 and (mate.middle.x - has.middle.x) * _way() > -1.0:
			return false
	return true


## Whoever comes across to a runner who comes toward him has to be able to stop in front of him: he goes across no faster than his feet
## can brake. Who knows the game less comes too fast and flies past.
const STOPS := 2.6
func _comes_square(man: GridBody, has: GridBody, to: Vector3, knows: float) -> void:
	var runs := _flat(has.speed)
	if runs.length() < 3.0:
		return
	var along := runs.normalized()
	var gap := _flat(man.middle - has.middle)
	if gap.dot(along) < 1.0:
		return
	var across := Vector3(-along.z, 0, along.x)
	var left := _flat(to - man.middle).dot(across)
	var goes := man.want.dot(across)
	var most := sqrt(2.0 * STOPS * maxf(absf(left) - 0.1, 0.02)) * lerpf(1.35, 1.0, smoothstep(0.35, 0.75, knows))
	if absf(goes) > most and goes * left > 0.0:
		man.want += across * (signf(goes) * most - goes)
		if absf(left) < 2.0:
			man.face = atan2(-gap.x, -gap.z)


func _in_my_way(man: GridBody, by: GridBody, gap: Vector3, line: bool) -> bool:
	var to_him := _flat(by.middle - man.middle).normalized()
	var pair := Vector2i(man.id, by.id)
	var least := 0.0
	if not line and crowd.hands_on(by, man) == 0:
		# Who was in his way a moment ago still is, until he is clearly past him: else he would fight and run by turns.
		least = 0.25 if time < _busy.get(pair, -9.0) + KEEPS_TO_IT else 0.62
	if to_him.dot(gap.normalized()) <= least:
		return false
	_busy[pair] = time
	return true


## So long, in seconds, somebody who was in his way counts as being there still, and so many metres nearer another one has to be before he
## has to do with that one instead.
const KEEPS_TO_IT := 0.25
const CLEARLY_NEARER := 0.25
## How far to the other side, as the sine of the angle, a blocker has to be before he goes round him that way after all.
const OTHER_SIDE := 0.45
var _busy := {}
var _fights := {}
var _rounds := {}


## The blocker he has to do with: the nearest, but he doesn't change from one to another for a hand's breadth.
func _blocker_of(man: GridBody, team: int) -> GridBody:
	var near := _nearest(man, team)
	var had: GridBody = _fights.get(man.id)
	if near and had and had != near and had.team == team and not had.limp and near != ball.holder and had != ball.holder:
		if had.middle.distance_to(man.middle) < minf(near.middle.distance_to(man.middle) + CLEARLY_NEARER, 1.6):
			return had
	_fights[man.id] = near
	return near


## On which side he goes round a blocker, 1 or -1: the one the runner is on, and with the two in line the one he has chosen before.
func _round(man: GridBody, by: GridBody, gap: Vector3) -> float:
	var turn := gap.normalized().cross(_flat(by.middle - man.middle).normalized()).y
	var side := 1.0 if turn < 0.0 else -1.0
	var pair := Vector2i(man.id, by.id)
	var had: float = _rounds.get(pair, side)
	if had != side and absf(turn) < OTHER_SIDE:
		return had
	_rounds[pair] = side
	return side


func _chase(man: GridBody, has: GridBody, line: bool) -> void:
	_runs_down(man, has, line)
	# Whoever keeps his chest to the runner has to be able to go the other way with the next step, so sideways and backwards he goes no
	# faster than that allows, however fast his feet could.
	var goes := man.want.normalized()
	# Where he has to go faster than sideways steps are, he turns his hips and runs, and looks over his shoulder.
	var to := wrapf(atan2(goes.x, goes.z) - man.face, -PI, PI)
	if man.flies < 0.0 and absf(to) > 0.9 and man.want.length() > lerpf(3.6, 5.2, smoothstep(1.8, 2.8, absf(to))):
		man.face += to - signf(to) * 0.9
	if goes != Vector3.ZERO:
		man.want *= lerpf(0.55, 1.0, goes.dot(Vector3(sin(man.face), 0, cos(man.face))) * 0.5 + 0.5)


## The chance, each time he tries with one hand, that he gets off a blocker while the run isn't near him yet: of a lineman and of the
## others, when both are as good. An even lineman is held for more than two seconds about three times in four.
const TEARS_OFF := Vector2(0.014, 0.030)
## So many points better at it make that chance 2.7 times as big.
const TEARS_EDGE := 16.0
func _tears_off(blocker: GridBody, man: GridBody, line: bool) -> float:
	var edge := block_edge(blocker, man, blocker.rating("Run block", 60.0))
	return (TEARS_OFF.x if line else TEARS_OFF.y) * exp(clampf(-edge, -40.0, 40.0) / TEARS_EDGE)


## How hard a defender plans to brake when he crosses in front of a runner, in m/s2: at a high and at a low football IQ. His feet can do about 6.
const BRAKES_IN := Vector2(3.0, 8.0)


## The last man between the runner and the end zone, the last metres: square to him, feet under him, inside his frame. He gives ground in
## short steps and goes along with every step to the side, never turns his hips, and comes up into him when he is there. Who knows the
## game less sees the steps later and less well.
const MIRRORS := Vector2(4.0, 9.0)
func _mirrors(man: GridBody, has: GridBody, gap: Vector3, far: float, knows: float) -> void:
	if has.team != 0 or has == man_at("QB") and _in_pocket(has) or not _is_last(man, has) and not _mirroring.has(man.id):
		return
	var closing := _flat(has.speed - man.speed).dot(-gap / maxf(far, 0.1))
	if far > MIRRORS.y or closing < 1.0 or (man.middle.x - has.middle.x) * _way() < 0.3 or absf(gap.z) > far * 0.75:
		_mirroring.erase(man.id)
		return
	_mirroring[man.id] = true
	var sees := lerpf(0.35, 1.0, smoothstep(0.30, 0.80, knows))
	var until := clampf(far / maxf(closing, 1.0), 0.15, 1.2)
	# Where the two would miss each other, and over there with everything short steps have.
	var miss := gap.z + (has.speed.z - man.speed.z) * until * 0.9
	var aside := clampf(has.speed.z + (miss / until) * 1.6 * sees, -5.5, 5.5)
	var gives := clampf(absf(has.speed.x) * 0.42, 0.0, 3.6) * smoothstep(1.8, MIRRORS.x, far) * _way()
	man.want = Vector3(gives, 0, aside)
	man.face = atan2(gap.x, gap.z)
	# Once he strikes, the shoulder goes down, in front of him or not.
	if not man.dips:
		man.low = 0.82
		man.lean = 0.42
var _mirroring := {}


func _runs_down(man: GridBody, has: GridBody, line: bool) -> void:
	var gap := _flat(has.middle - man.middle)
	var far := gap.length()
	if man.flies >= 0.0 or _dives(man, has, gap):
		man.lean = 1.30
		man.low = 0.80
		man.drives = false
		# Arms round whatever he gets: hips, thighs or an ankle.
		var low := has.hips().lerp(has.middle, 0.2) + Vector3(0, -0.22, 0) + _flat(has.speed - man.speed) * 0.05
		# Open on the way in, one on each side of him, and round him as soon as the shoulder is there: two hands on the same spot in front of
		# him only meet his arm and the ball.
		var near := 1.0 - smoothstep(0.02, 0.30, _body_gap(man, has))
		var on_line := gap.normalized()
		var side := Vector3(on_line.z, 0, -on_line.x) * lerpf(0.30, 0.20, near)
		low += on_line * 0.20 * near
		man.hand_to[0] = low + side
		man.hand_to[1] = low - side
		_opens_elbows(man)
		man.face = atan2(gap.x, gap.z)
		var grabs := 420.0 + 12.0 * man.rating("Tackling", 55.0) - 4.0 * has.rating("Break tackle", 40.0)
		grabs *= _reaches_only(man, has)
		for k in 2:
			crowd.take_hold(man, k, has, grabs, [8, 9, 10, 11, 2, 0], _grabs_from(man), true)
		return
	var knows := man.rating("Defensive IQ") * 0.01
	# Whoever knows the game runs to where they will meet; others run to where he is, and come too late.
	var time_to := _meets(has.middle - man.middle, _flat(has.speed), man.top * 0.92)
	var to := has.middle + _flat(has.speed) * minf(time_to * lerpf(0.70, 1.0, knows), 3.5)
	# The sideline helps: nobody has to run where the runner can't.
	to.z = clampf(to.z, 0.8 - FIELD, FIELD - 0.8)
	if far > 5.0 and has.middle.x > man.middle.x - 1.0:
		# Already past him or level: only an angle ahead of him helps.
		to.x += 1.5
	if far > 3.0 and _keeps_edge(man, has):
		# Nobody is outside of him: he keeps the runner inside, where the others are.
		to.z += signf(man.middle.z - has.middle.z) * lerpf(0.4, 1.7, knows)
	_go(man, to)
	if _is_last(man, has) and far > 3.5:
		# Nobody is behind him: he stays in front of the runner, gives ground and lets him come, so that no cut gets past him. How well
		# he does that depends on how he knows the game.
		var ahead := _way()
		# First across to where he runs, then back with him.
		var aside := has.middle.z + has.speed.z * 0.6 - man.middle.z
		# Far away and in line with him he comes up, so that it doesn't end 20 yards downfield; close to him he gives way.
		var comes := maxf(has.speed.x * ahead, 0.0)
		var gives := comes * GOES_BACK if far < 3.0 + comes * BACKS_UP else -1.5 * clampf(1.2 - absf(aside) / 4.0, 0.0, 1.0)
		# In front of him he goes along sideways in short steps, no faster than he can turn back when the runner cuts.
		var off := has.middle.z - man.middle.z
		var most := maxf(4.5, absf(has.speed.z) + 2.2)
		var along := clampf(has.speed.z * 0.95 + off * 2.5, -most, most)
		var square := (1.0 - smoothstep(1.2, 3.0, absf(off))) * (1.0 - smoothstep(9.0, 12.0, far))
		# Across to where he runs, and there slow enough sideways that one cut doesn't beat him.
		var wide := aside * 1.5 + has.speed.z * 0.4
		# Is that further than short steps get him in time, he turns his hips and runs there, and squares up again when he is in front.
		var runs := smoothstep(4.0, 6.5, absf(wide)) * smoothstep(5.0, 8.0, far)
		var over := clampf(wide, -lerpf(5.0, man.top, runs), lerpf(5.0, man.top, runs))
		var stays := Vector3(ahead * gives, 0, lerpf(over, along, square))
		if TIMES_IT and far < 9.0:
			stays = stays.lerp(_cuts_off(man, has, stays), 1.0 - smoothstep(6.0, 9.0, far))
		man.want = man.want.lerp(stays.limit_length(man.top), smoothstep(0.35, 0.80, knows))
		# Coming at a sprint he slows down over some steps.
		var goes := _flat(man.speed)
		man.want = goes + (man.want - goes).limit_length(6.0)
		man.face = lerp_angle(atan2(gap.x, gap.z), atan2(man.want.x, man.want.z), runs * 0.9) if man.want.length() > 1.0 else atan2(gap.x, gap.z)
	if not line and (man.middle.x - has.middle.x) * _way() > 2.0:
		# In front of him he crosses no faster than he can still brake before he is past him: whoever runs by on the inside never tackles
		# him. Who knows the game less brakes too late.
		var off := has.middle.z - man.middle.z
		var most := sqrt(2.0 * lerpf(BRAKES_IN.y, BRAKES_IN.x, smoothstep(0.35, 0.85, knows)) * absf(off)) + 0.6
		var over := (man.want.z - has.speed.z) * signf(off) - most
		if over > 0.0:
			man.want.z -= over * signf(off)
	_comes_square(man, has, to, knows)
	if far < 4.5 and _flat(man.speed - has.speed).dot(gap) > 0.0:
		# Close to him he turns to where the runner will be, not to where he is.
		var soon := gap + _flat(has.speed - man.speed) * minf(0.30, far / 14.0)
		if soon.length() > 0.4:
			man.face = atan2(soon.x, soon.z)
	# The same goes for who is behind the runner by now, linemen too: nobody stays on a block that is over.
	# And once it is clear where the runner goes, whoever is far from there stops wrestling and runs, the sooner the better he reads it.
	var clear := has.place != "QB" and far > 4.0 and time > _hand_off + 1.0 - 0.5 * knows and not line
	var breaks := clear or not line and has.middle.x * _way() > 1.5 or has.place != "QB" and (has.middle.x - man.middle.x) * _way() > 1.0
	# Shedding: strong hands tear his grip off.
	var sheds := man.rating("Shed blocks", man.rating("Power moves", 55.0))
	var rusher := has.place == "QB" and has.team == 0 and man.team == 1 and not _sells_run() and not _scrambles
	for hold in crowd.holds:
		if not rusher and hold.on == man and hold.man.team == has.team and tick % 12 == 0 and dice.of("shed").randf() < (_tears_off(hold.man, man, line) * 4.0 if line else sheds * (0.0130 if breaks else 0.0040) if far < (2.6 if line else 3.5) else sheds * (0.0060 + 0.0060 * knows) if breaks else _tears_off(hold.man, man, line)):
			hold.most = 0.0
			_shed[Vector2i(hold.man.id, man.id)] = time
	# Whoever is in the way is hit with the hands first.
	var by := _blocker_of(man, has.team)
	if rusher and by and by != has and far > 1.3 and rush.rushes(self, man, by, has.middle):
		return
	if by and by != has and by.middle.distance_to(man.middle) < 1.2 and far > 1.3 and _in_my_way(man, by, gap, line):
		var side := _round(man, by, gap)
		var past := gap.normalized().rotated(Vector3.UP, side * -0.75)
		# The runner is through the line: who is in the open field breaks off and runs, the sooner the better he reads it. A blocker
		# who still held on then would be flagged.
		if breaks:
			man.want = past * 6.0
		elif far > 4.0:
			# Holds his ground, but works along the block to where the runner is going to come through: nobody stands and watches.
			var through := Vector3(-0.5 * _way(), 0, clampf(has.middle.z + has.speed.z * 0.5 - man.middle.z, -2.5, 2.5) * lerpf(0.5, 1.0, knows))
			man.work(by, through.normalized(), lerpf(2.2, 3.4, knows))
		else:
			man.want = past * 4.0
		man.drives = true
		man.pose = "block"
		man.lean = 0.60
		man.low = 0.82
		_hands_on(man, by)
		man.face = atan2(by.middle.x - man.middle.x, by.middle.z - man.middle.z) + (side * -0.3 if far < 4.0 else 0.0)
		return
	if by and by != has and not line and not breaks and far > 2.6 and _in_my_way(man, by, gap, line):
		_meets_block(man, has)
	# A blocker comes at him in the open field: he doesn't run into him but round him, on the side the runner is on, and not at a sprint.
	# The better he knows the game, the earlier he sees him.
	if by and by != has and not line and far > 2.5:
		var to_him := _flat(by.middle - man.middle)
		var near := to_him.length()
		var comes_on := _flat(man.speed - by.speed).dot(to_him / maxf(near, 0.1))
		if near < 1.4 + comes_on * lerpf(0.25, 0.60, knows) and comes_on > 3.0 and to_him.normalized().dot(man.want.normalized()) > 0.5:
			var round_side := _round(man, by, gap)
			man.want = man.want.rotated(Vector3.UP, round_side * -0.85 * smoothstep(5.0, 2.0, near)).limit_length(lerpf(3.5, 5.5, smoothstep(1.5, 4.5, near)))
			man.low = 0.84
	# The runner comes at him: he shortens his steps, sinks and stays in front, so that a cut doesn't leave him standing. How early and
	# how well depends on how he knows the game. Whoever doesn't, runs at full speed and flies past.
	var closing := _flat(man.speed - has.speed).dot(gap) / maxf(far, 0.1)
	# By time, not by distance: feet need most of a second to slow down, however fast the two come together.
	if far > 2.2 and far < 1.5 + closing * (0.15 + 0.60 * knows) and closing > 5.0 and has.speed.dot(gap) < 0.0:
		var calm := smoothstep(0.35, 0.90, knows)
		var aside := _flat(has.speed) - gap / far * _flat(has.speed).dot(gap / far)
		var steady := (aside * 1.05).limit_length(6.5) + gap / far * COMES_ON
		man.want = man.want.lerp(steady, calm)
		man.lean = 0.35
		man.low = 0.82
	if far < 2.6:
		man.lean = 0.55
		man.low = 0.84
		# Moves along with him and closes the last metres, so that a cut doesn't leave him standing.
		# Only what goes sideways or away from him: whoever also gave way to a runner who comes at him would be run over. He steps into him.
		var on_him := _flat(has.speed).dot(gap / far)
		var along_with := _flat(has.speed) - gap / far * minf(on_him, 0.0)
		man.want = (along_with * lerpf(0.5, 1.0, knows) + gap / far * 5.0).limit_length(man.top)
	# By time: whoever comes fast has to start down earlier, or he is still upright when they meet.
	var strikes := maxf(STRIKES, 1.0 + clampf(closing, 0.0, 10.0) * STRIKES_FOR)
	if far < strikes and not _in_pocket(has):
		# Pads under his pads: he sinks on the last step, back nearly level, and hits him with the shoulder at the belt. Who tackles badly
		# stays up and hits him high.
		var sure := smoothstep(35.0, 80.0, man.rating("Tackling", 55.0))
		var at := smoothstep(strikes, lerpf(1.0, strikes, 0.4), far)
		# The lower the runner comes himself, the lower he has to go.
		man.lean = lerpf(man.lean, lerpf(0.62, STRIKES_LEAN, sure), at)
		man.low = lerpf(man.low, lerpf(0.84, STRIKES_LOW, sure), at)
		man.dips = true
	if _in_pocket(has) and far < RUNS_THROUGH:
		_hits_passer(man, has, gap, far)
	_steers(man, has, gap, knows)
	_mirrors(man, has, gap, far, knows)
	# His arms come up early enough to be there when the two meet.
	if far < 1.35 + clampf(closing, 0.0, 9.0) * 0.10 and gap.normalized().dot(man.ahead()) > 0.3:
		# Open on both sides of him until the shoulder is there, then round him and together behind him.
		var body := _body_gap(man, has)
		var there := 1.0 - smoothstep(0.0, 0.20, body)
		var on_line := gap.normalized()
		var round_him := has.hips() + Vector3(0, -0.10, 0) + on_line * lerpf(0.0, 0.24, there) + _flat(has.speed - man.speed) * 0.04
		var side := Vector3(on_line.z, 0, -on_line.x) * lerpf(0.36, 0.13, there)
		man.hand_to[0] = round_him + side
		man.hand_to[1] = round_him - side
		if not _in_pocket(has):
			_opens_elbows(man)
		man.drives = true
		var most := 500.0 + 13.0 * man.rating("Tackling", 55.0) - 4.0 * has.rating("Break tackle", 40.0)
		# The shoulder comes first and the arms close round him when it is there. Only when he is getting away does a hand grab what it can.
		var opens := _flat(man.speed - has.speed).dot(gap) < 0.3 * far
		var round := _flat(man.x[7] - has.middle).angle_to(_flat(man.x[8] - has.middle)) > ROUND_HIM
		if body > 0.20:
			_at_him.erase(man.id)
		elif not _at_him.has(man.id):
			_at_him[man.id] = time
		most *= _reaches_only(man, has)
		if opens or body < CLOSES_AT and (round or time - _at_him[man.id] > CLOSES_IN):
			for k in 2:
				crowd.take_hold(man, k, has, most, [8, 9, 2, 0], _grabs_from(man))
	_drag_down(man, has)


## What is left of his grip on a runner he only reaches with stretched arms: fingers full of cloth slow a man down and slip off, they
## don't throw him.
const FINGERS := 0.35
func _reaches_only(man: GridBody, has: GridBody) -> float:
	return lerpf(1.0, FINGERS, smoothstep(0.20, 0.50, _body_gap(man, has)))


## How near a tackler's shoulder has to be before his arms close, in metres.
## How long his arms have at most to get round him before they hold what they have, in seconds.
const CLOSES_IN := 0.15
var _at_him := {}
const CLOSES_AT := 0.12


## From how far off his body a tackler's hand closes on the runner, in metres: open fingers reach further than the palm, and a sure tackler
## misses less cloth.
static func _grabs_from(man: GridBody) -> float:
	return lerpf(0.08, 0.17, clampf(man.rating("Tackling", 55.0) * 0.01, 0.0, 1.0))
