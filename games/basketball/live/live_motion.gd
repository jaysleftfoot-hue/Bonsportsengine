class_name LiveMotion
extends RefCounted
## How real players move their bodies: steps, hips, back and arms, worked out from recordings of basketball players (see
## CREDITS.md and motion.json). The engine says where he is, how fast he goes and which foot is down. This says what the rest of
## him does meanwhile. Everything is made for a step cycle that starts as the left foot lands, from 0 to 1.

const FILE := "res://live/motion.json"
const TRUNK := 9
const ARMS := 12
const FEET := 4
const SHOT := 6
## How many parts a shot has: up to the moment he leaves the floor, and after it, four frames of a 60th apart.
const SHOT_UP := 10
const SHOT_PART := 4.0 / 60.0

## One way to get over the floor.
class Gait:
	var speed := 1.0
	## Double steps a second at that speed, how much of one a foot is down, and how much later the second foot lands.
	var pace := 1.0
	var stand := 0.5
	var gap := 0.5
	## How far in front of him a foot lands, as a share of what he covers while it is down.
	var land := 0.4
	## How far a foot is on its way to the next place, in even parts of the time.
	var path: PackedFloat32Array
	var trunk: PackedFloat32Array
	var feet: PackedFloat32Array
	var arms: PackedFloat32Array


const NAMES: Array[String] = ["walk", "back", "run", "drive", "step", "slide"]
enum {WALK, BACK, RUN, DRIVE, STEP, SLIDE}

static var _gaits: Array[Gait] = []
static var _loops := {}
static var _shots := {}
static var _parts := 32
static var _landing := PackedFloat32Array()
## The body of a jump, a few takes of each way to leave the floor (see mocap/make_motion/jumps.mjs).
static var _jumps := {}
## What both hands do in a pass, a layup and a ball that is brought down: [rows, which row is the moment that counts].
static var _moves := {}

## How much of each way he moves now, and how much the recordings decide at all.
var shares := PackedFloat32Array([1, 0, 0, 0, 0, 0])
var weight := 0.0
## Above 0 he goes to his left, below to his right.
var sideways := 0.0
var upright := 1.0
var pace := 1.0
var stand := 0.5
var land := 0.4
## How much later than the left foot the right one lands.
var gap := 0.5
## The hips: aside, up and ahead in legs. Then hips and back: turned, bent forward and to the side, in radians.
var trunk := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0, 0])
## Upper arm and forearm of both sides, seen from the chest.
var arms := PackedFloat32Array([0, -1, 0, 0, -1, 0, 0, -1, 0, 0, -1, 0])

## His own way: how much he swings, and how far he leans.
var _much := 1.0
var _leans := 0.0
var _legs := 1.0


static var _loaded := false
static var _loads := Mutex.new()


static func _load() -> void:
	# Many games can begin at once, each in a thread of its own.
	if not _loaded:
		_loads.lock()
		if not _loaded:
			_read()
			_loaded = true
		_loads.unlock()


static func _read() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	_parts = int(data["samples"])
	_landing = PackedFloat32Array(data["landing"])
	for name in NAMES:
		var from: Dictionary = data["gaits"][name]
		var one := Gait.new()
		one.speed = from["speed"]
		one.pace = from["pace"]
		one.stand = from["stand"]
		one.gap = from["gap"]
		one.land = from["land"]
		one.path = PackedFloat32Array(from["path"])
		one.trunk = PackedFloat32Array(from["trunk"])
		one.feet = PackedFloat32Array(from["feet"])
		one.arms = PackedFloat32Array(from["arms"])
		_gaits.append(one)
	for name: String in data["dribble"]:
		_loops[name] = PackedFloat32Array(data["dribble"][name])
	for name: String in data["moves"]:
		_moves[name] = [PackedFloat32Array(data["moves"][name]["hands"]), int(data["moves"][name]["zero"])]
	for name: String in data["jumps"]:
		_jumps[name] = (data["jumps"][name] as Array).map(func(rows: Array) -> PackedFloat32Array: return PackedFloat32Array(rows))
	for name: String in data["shots"]:
		_shots[name] = PackedFloat32Array(data["shots"][name])


func _init(id := 0, legs := 1.0) -> void:
	_load()
	_much = lerpf(0.85, 1.20, fmod(id * 0.618, 1.0))
	_leans = lerpf(-0.05, 0.05, fmod(id * 0.381, 1.0))
	_legs = legs


## Which way of moving fits: ahead and aside are his speed seen from his hips, low is how deep his stance is, from 0 to 1.
## pushes is how hard he speeds up, in metres per second and per second: short quick steps then, and his body ahead of them. Once he
## is fast he is nearly upright.
func choose(ahead: float, aside: float, low: float, time: float, pushes := 0.0) -> void:
	var fast := Vector2(ahead, aside).length()
	weight = move_toward(weight, smoothstep(0.35, 1.15, fast), time * 5.0)
	if fast > 0.05:
		var front := ahead * absf(ahead) / (fast * fast)
		var side := aside * aside / (fast * fast)
		var quick := smoothstep(1.7, 3.5, fast)
		var deep := clampf(low * 1.2, 0.0, 0.85) * (1.0 - 0.6 * smoothstep(5.2, 7.0, fast))
		var glide := maxf(smoothstep(0.10, 0.50, low), smoothstep(1.6, 2.6, fast))
		var to := PackedFloat32Array([maxf(front, 0.0) * (1.0 - quick), maxf(-front, 0.0), maxf(front, 0.0) * quick * (1.0 - deep), maxf(front, 0.0) * quick * deep, side * (1.0 - glide), side * glide])
		var share := 1.0 - exp(-time * 9.0)
		for i in 6:
			shares[i] = lerpf(shares[i], to[i], share)
		sideways = lerpf(sideways, signf(aside) * smoothstep(0.15, 0.7, side), share)
	pace = 0.0
	stand = 0.0
	land = 0.0
	var late := 0.0
	for i in 6:
		var gait := _gaits[i]
		pace += shares[i] * gait.pace * clampf(sqrt(fast / gait.speed), 0.65, 1.45)
		stand += shares[i] * gait.stand
		land += shares[i] * gait.land
		late += shares[i] * (gait.gap - 0.5)
	pace *= 1.0 + 0.22 * clampf(pushes / 4.0, 0.0, 1.0) * smoothstep(7.0, 3.5, fast)
	upright = lerpf(upright, lerpf(1.0, 0.55, smoothstep(3.5, 6.0, fast) * clampf(1.0 - pushes / 4.0, 0.0, 1.0)), 1.0 - exp(-time * 6.0))
	# Long legs take longer steps, and fewer of them.
	pace /= sqrt(_legs)
	gap = 0.5 + late * sideways


## The body at this point of the cycle.
## Which values of the trunk and the arms change sides when a recording is turned to the other side.
static var _trunk_sides := PackedFloat32Array([-1, 1, 1, -1, 1, -1, -1, 1, -1])
static var _arm_sides := PackedFloat32Array([-1, 1, 1, -1, 1, 1, -1, 1, 1, -1, 1, 1])


func feel(phase: float) -> void:
	trunk.fill(0.0)
	arms.fill(0.0)
	for i in 6:
		if shares[i] < 0.02:
			continue
		var gait := _gaits[i]
		# Recorded to the left: to the right it is the other way round, and the right foot is the first one.
		var other := i >= STEP and sideways < 0.0
		var at := fposmod(phase - gap if other else phase, 1.0) * _parts
		var from := int(at) % _parts
		var to := (from + 1) % _parts
		var on := at - int(at)
		var most := shares[i] * (1.0 if i < STEP else absf(sideways))
		var rows := gait.trunk
		var a := from * TRUNK
		var b := to * TRUNK
		if other:
			for k in TRUNK:
				trunk[k] += lerpf(rows[a + k], rows[b + k], on) * most * _trunk_sides[k]
		else:
			for k in TRUNK:
				trunk[k] += lerpf(rows[a + k], rows[b + k], on) * most
		rows = gait.arms
		a = from * ARMS
		b = to * ARMS
		if other:
			for k in ARMS:
				var here := (k + 6) % ARMS
				arms[k] += lerpf(rows[a + here], rows[b + here], on) * most * _arm_sides[k]
		else:
			for k in ARMS:
				arms[k] += lerpf(rows[a + k], rows[b + k], on) * most
	for k: int in [0, 3, 5, 6, 8]:
		trunk[k] *= _much
	trunk[7] += _leans
	trunk[4] *= upright
	trunk[7] *= upright


## How far a foot is on its way, how high it is (legs) and how far the toes point down, for a part of its step in the air.
func swing(foot: int, share: float) -> Vector3:
	var out := Vector3.ZERO
	for i in 6:
		if shares[i] < 0.02:
			continue
		var gait := _gaits[i]
		var second := 2 if (foot == 1) != (i >= STEP and sideways < 0.0) else 0
		var on := share * (gait.path.size() - 1)
		var part := mini(int(on), gait.path.size() - 2)
		var found := _foot(gait, second, gait.stand + share * (1.0 - gait.stand))
		out += Vector3(lerpf(gait.path[part], gait.path[part + 1], on - part), found.x, found.y) * shares[i]
	var all := 0.0
	for one in shares:
		all += one if one >= 0.02 else 0.0
	return out / maxf(all, 0.01)


## How far the heel is up, for a part of the time a foot is down.
func rolls(foot: int, share: float) -> float:
	var out := 0.0
	for i in 6:
		if shares[i] >= 0.02:
			out += shares[i] * _foot(_gaits[i], 2 if (foot == 1) != (i >= STEP and sideways < 0.0) else 0, share * _gaits[i].stand).y
	return out


static func _foot(gait: Gait, second: int, when: float) -> Vector2:
	var at := fposmod(when, 1.0) * _parts
	var from := int(at) % _parts
	var to := (from + 1) % _parts
	var on := at - int(at)
	return Vector2(lerpf(gait.feet[from * FEET + second], gait.feet[to * FEET + second], on), lerpf(gait.feet[from * FEET + second + 1], gait.feet[to * FEET + second + 1], on))


## What one bounce does to a body that dribbles on the spot with the right hand: hips aside and up (legs), then chest turned, bent
## and to the side. on goes from 0, as he pushes the ball down, to 1.
static func bounce(on: float, low: float) -> PackedFloat32Array:
	_load()
	var out := PackedFloat32Array([0, 0, 0, 0, 0])
	var at := fposmod(on, 1.0) * 16.0
	var from := int(at) % 16
	var to := (from + 1) % 16
	for k in 5:
		var calm: PackedFloat32Array = _loops["calm"]
		var deep: PackedFloat32Array = _loops["low"]
		out[k] = lerpf(lerpf(calm[from * 5 + k], calm[to * 5 + k], at - int(at)), lerpf(deep[from * 5 + k], deep[to * 5 + k], at - int(at)), low)
	return out


## Where a hand is this many seconds after the moment that counts (see mocap/make_motion/moves.mjs): to his left, up and ahead of the
## middle between his shoulders, in lengths of his arm.
static func hand(kind: String, which: int, when: float) -> Vector3:
	_load()
	var rows: PackedFloat32Array = _moves[kind][0]
	var last := rows.size() / 6 - 1
	var at := clampf(when * 30.0 + int(_moves[kind][1]), 0.0, float(last))
	var from := mini(int(at), last - 1)
	var a := from * 6 + which * 3
	return Vector3(rows[a], rows[a + 1], rows[a + 2]).lerp(Vector3(rows[a + 6], rows[a + 7], rows[a + 8]), at - from)


## Where the middle between both hands is then.
static func hands(kind: String, when: float) -> Vector3:
	return (hand(kind, 0, when) + hand(kind, 1, when)) * 0.5


## How long after the start of that recording the hands are this far over his shoulders (lengths of his arm) on their way down.
static func down_from(up: float) -> float:
	var when := 0.0
	while when < 0.55 and hands("down", when).y > up:
		when += 1.0 / 60.0
	return when


## How far a ball that he caught is on its way down in front of him after this many seconds: up and ahead, from 0 to 1. He starts
## where the recording is as high as he got it.
## The ball stops in his hands before it comes down, and the higher he got it the longer that takes: eases is that time.
static func brings(starts: float, since: float, eases := 0.0) -> Vector2:
	since = since * since / (2.0 * eases) if since < eases else since - eases * 0.5
	var first := hands("down", starts)
	var last := hands("down", 9.0)
	var now := hands("down", starts + since)
	return Vector2(clampf((now.y - first.y) / minf(last.y - first.y, -0.001), 0.0, 1.0), clampf((now.z - first.z) / minf(last.z - first.z, -0.001), 0.0, 1.0))


## How much lower his hips are this long after his feet came down, for every metre he fell.
static func landing(since: float) -> float:
	_load()
	var at := since * 15.0
	var from := int(at)
	if from >= _landing.size() - 1:
		return 0.0
	return lerpf(_landing[from], _landing[from + 1], at - from)



## Off one foot, off both on the run, or from a stand.
const JUMPS: Array[String] = ["one", "two", "stand"]
## What one moment of a jump has: the six numbers of a shot, then ahead, up, out and toes of the leg that goes up first and of the
## one he jumps off, then out, up and ahead of the hand on the side of the first leg and of the other one.
const JUMP := 20
enum {FIRST_LEG = 6, LAST_LEG = 10, FIRST_HAND = 14, LAST_HAND = 17}


static func takes(kind: int) -> int:
	_load()
	return _jumps[JUMPS[kind]].size()


## A moment of a recorded jump off the left foot. when goes from -1, a third of a second before he leaves the floor, to 0 as he leaves
## it, 1 at the top, 2 as he comes down, and 3 at 0.4 seconds after that.
static func jump(kind: int, take: int, when: float) -> PackedFloat32Array:
	_load()
	var list: Array = _jumps[JUMPS[kind]]
	var rows: PackedFloat32Array = list[take % list.size()]
	var last := rows.size() / JUMP - 1
	var at := clampf((when + 1.0) * 8.0 if when < 2.0 else 24.0 + (when - 2.0) * 6.0, 0.0, float(last))
	var from := mini(int(at), last - 1)
	var out := PackedFloat32Array()
	out.resize(JUMP)
	for k in JUMP:
		out[k] = lerpf(rows[from * JUMP + k], rows[(from + 1) * JUMP + k], at - from)
	return out


## The body of a right-handed shooter: hips ahead of his feet (legs), hips and back bent, hips and back turned, and to the side.
## share goes from 0 to 1 as he leaves the floor, after is the time since.
static func shot(kind: String, share: float, after: float) -> PackedFloat32Array:
	_load()
	var rows: PackedFloat32Array = _shots[kind]
	var last := rows.size() / SHOT - 1
	var at := minf(share * SHOT_UP + after / SHOT_PART, float(last))
	var from := mini(int(at), last - 1)
	var out := PackedFloat32Array([0, 0, 0, 0, 0, 0])
	for k in SHOT:
		out[k] = lerpf(rows[from * SHOT + k], rows[(from + 1) * SHOT + k], at - from)
	return out
