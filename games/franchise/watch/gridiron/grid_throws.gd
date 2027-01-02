class_name GridThrows
extends RefCounted
## How one quarterback throws, and how he stands and holds the ball before it. Every man has one way of his own, the same in every game,
## and a few situations change it. It is only looks: when the ball leaves, where it is aimed and how well he throws come from GridSnap.
##
## The movements are recorded ones, put together by tools/clips/throws.mjs from throws/throws.recipe.json. The throw the game had
## before is one of them.

const FOLDER := "res://watch/gridiron/throws/"
const TODAY := "three quarter"
## His own way to throw: how common it is, and how much more a tall man, a heavy one and one with a strong arm tends to it. Estimates:
## most professionals throw three quarter, tall ones come over the top more often, and few throw from the side.
const WAYS := {
	"three quarter": {"often": 0.28, "tall": 0.0, "heavy": 0.0, "arm": 0.0},
	"over the top": {"often": 0.17, "tall": 0.7, "heavy": 0.1, "arm": 0.1},
	"low three quarter": {"often": 0.18, "tall": -0.3, "heavy": 0.0, "arm": 0.0},
	"quick": {"often": 0.14, "tall": -0.3, "heavy": -0.1, "arm": -0.1},
	"flick": {"often": 0.08, "tall": 0.0, "heavy": 0.2, "arm": 0.5},
	"long windup": {"often": 0.09, "tall": 0.3, "heavy": 0.3, "arm": 0.3},
	"sidearm": {"often": 0.06, "tall": -0.4, "heavy": -0.1, "arm": 0.3},
}
## With somebody on him he gets rid of it quickly. And for a ball that has to come down behind a defender.
const RUSHED := "quick"
const OVER := "touch"
## Who throws like this anyway needs no other way then.
const QUICK_ANYWAY: Array[String] = ["quick", "flick"]
## How near the nearest one is when he begins, and how far a ball over a defender goes, in metres. In 32 real passes the nearest was 1.8 to
## 8.3 away.
const TOO_NEAR := 3.0
const OVER_FROM := 15.0
const OVER_TO := 28.0
## How near to the line of the throw that defender is.
const IN_THE_WAY := 1.6
## How he waits for his throw: where the ball is, from where it was before, to his left, up and ahead in metres. His feet stay as they
## are: a wider stance was tried, and the step into it held up one throw in three by up to 0.4 s.
const HOLDS := {
	"shoulder": {"often": 0.40, "ball": Vector3.ZERO},
	"by the ear": {"often": 0.30, "ball": Vector3(-0.05, 0.10, -0.02)},
	"chest": {"often": 0.30, "ball": Vector3(0.03, -0.055, 0.05)},
}
const SIDE_ROLLS := 0.6
static var _clips := {}

var way := TODAY
var hold := "shoulder"
## Made to throw one way, whatever happens: for tests and pictures.
var forced := ""
## The way he throws this time, once he has begun.
var now := ""


## What is his, from what never changes about him: his number in the league and his name. His build and his arm only lean it one way or
## the other, in big steps, so that a better rating after a summer hardly ever changes a man's throw.
static func of(man: Man) -> GridThrows:
	var made := GridThrows.new()
	if man == null:
		return made
	var who := "%d %s %s" % [man.id, man.first, man.last]
	var tall := clampf((man.height - 75) / 2.0, -1.5, 1.5)
	var heavy := clampf((man.weight - 220) / 15.0, -1.5, 1.5)
	var power := float(man.ratings.get("Throw power", 75))
	var arm := 1.0 if power >= 88.0 else -1.0 if power < 70.0 else 0.0
	var best := -99.0
	for name: String in WAYS:
		var one: Dictionary = WAYS[name]
		var worth: float = _luck(who + name) + log(one["often"]) + one["tall"] * tall + one["heavy"] * heavy + one["arm"] * arm
		if worth > best:
			best = worth
			made.way = name
	best = -99.0
	for name: String in HOLDS:
		var worth: float = _luck(who + "holds" + name) + log(HOLDS[name]["often"])
		if worth > best:
			best = worth
			made.hold = name
	return made


## A number that is always the same for the same words. With the most of these on top of the logarithms of some shares, each comes up as
## often as its share says.
static func _luck(words: String) -> float:
	return -log(-log((float(words.md5_text().left(8).hex_to_int()) + 0.5) / 4294967296.0))


static func clip_of(name: String) -> BseClip:
	if name == TODAY:
		return GridSnap.THROW
	if not _clips.has(name):
		var file := FOLDER + name.replace(" ", "_") + ".json"
		# Without the file he throws like before, and the game goes on.
		_clips[name] = BseClip.from_file(file) if FileAccess.file_exists(file) else GridSnap.THROW
	return _clips[name]


## His way in this moment.
func _fits(near: float, over: bool) -> String:
	if forced != "":
		return forced
	if near < TOO_NEAR and not way in QUICK_ANYWAY:
		return RUSHED
	return OVER if over else way


## Whether somebody stands in the way of a ball of medium length, so that it has to go over him.
static func _over(snap: GridSnap, qb: GridBody) -> bool:
	if snap.target == null:
		return false
	var from := qb.middle.slide(Vector3.UP)
	var goes: Vector3 = (snap._lead(qb, snap.target)["to"] as Vector3).slide(Vector3.UP) - from
	var far := goes.length()
	if far < OVER_FROM or far > OVER_TO:
		return false
	for man in snap.crowd.men:
		if man.team != 1 or man.limp:
			continue
		var at := man.middle.slide(Vector3.UP) - from
		var along := at.dot(goes / far)
		if along > far * 0.4 and along < far - 2.5 and at.distance_to(goes / far * along) < IN_THE_WAY:
			return true
	return false


## All of him at one moment of the throw: `t` is 0 when the ball leaves, and `into` how far he is out of his stance.
func throws(snap: GridSnap, qb: GridBody, yaw: float, t: float, into: float, parted: bool) -> void:
	if now == "":
		var near := 99.0
		for man in snap.crowd.men:
			if man.team == 1 and not man.limp:
				near = minf(near, man.middle.distance_to(qb.middle))
		now = _fits(near, _over(snap, qb))
	qb.plays(clip_of(now), t, yaw, into, true)
	qb.clip_arm(1, into, 0.04)
	if parted:
		qb.clip_arm(0, into)
		_keeps_up(qb, t)


## The recorded men are pitchers, who tuck the other hand away behind them. A passer keeps it up: bent in front of his chest and open until
## the ball is gone, then it sinks. Measured on a football throw filmed from the front.
func _keeps_up(qb: GridBody, t: float) -> void:
	var share := smoothstep(-0.26, -0.13, t) * (1.0 - smoothstep(0.14, 0.50, t))
	if share <= 0.0:
		return
	var spot := qb.x[3] + qb.facing * Vector3(0.10, -0.18 - 0.12 * smoothstep(0.05, 0.30, t), 0.34)
	qb.hand_to[0] = qb.hand_to[0].lerp(spot, share)
	qb.elbow_ways[0] = qb.elbow_ways[0].normalized().slerp((qb.facing * Vector3(0.45, -0.85, -0.25)).normalized(), share)


## How far his hand turns the ball to his man before it leaves, from 0 to 1. From the side the ball already points across him, and his wrist
## can only follow part of the way.
func rolls(goes: float) -> float:
	return goes * (SIDE_ROLLS if now == "sidearm" else 1.0)


## Where he holds the ball while he waits, after GridSnap put it where everybody has it.
func holds(qb: GridBody) -> void:
	# The other hand goes to where the ball is, so it comes along by itself.
	qb.hand_to[1] += qb.facing * (HOLDS[hold]["ball"] as Vector3)
