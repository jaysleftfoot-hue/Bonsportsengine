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
## With somebody on him, and for a long ball with air under it.
const RUSHED := "off the back foot"
const DEEP := "touch"
## Who throws like this anyway needs no other way then.
const QUICK_ANYWAY: Array[String] = ["quick", "flick"]
const DEEP_ANYWAY: Array[String] = ["over the top", "long windup"]
## How near the nearest one is when he begins, and how far away it is to come down, in metres. In 32 real passes the nearest was 1.8 to
## 8.3 away.
const TOO_NEAR := 3.0
const FAR := 30.0
## How he waits for his throw: where the ball is, from where it was before, to his left, up and ahead in metres. His feet stay as they
## are: a wider stance was tried, and the step into it held up one throw in three by up to 0.4 s.
const HOLDS := {
	"shoulder": {"often": 0.40, "ball": Vector3.ZERO},
	"by the ear": {"often": 0.30, "ball": Vector3(-0.05, 0.10, -0.02)},
	"chest": {"often": 0.30, "ball": Vector3(0.07, -0.13, 0.04)},
}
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
		_clips[name] = BseClip.from_file(FOLDER + name.replace(" ", "_") + ".json")
	return _clips[name]


## His way in this moment.
func _fits(near: float, far: float) -> String:
	if forced != "":
		return forced
	if near < TOO_NEAR and not way in QUICK_ANYWAY:
		return RUSHED
	if far > FAR and not way in DEEP_ANYWAY:
		return DEEP
	return way


## All of him at one moment of the throw: `t` is 0 when the ball leaves, and `into` how far he is out of his stance.
func throws(snap: GridSnap, qb: GridBody, yaw: float, t: float, into: float, parted: bool) -> void:
	if now == "":
		var near := 99.0
		for man in snap.crowd.men:
			if man.team == 1 and not man.limp:
				near = minf(near, man.middle.distance_to(qb.middle))
		now = _fits(near, (snap._lead(qb, snap.target)["to"] as Vector3).distance_to(qb.middle) if snap.target else 0.0)
	qb.plays(clip_of(now), t, yaw, into, true)
	qb.clip_arm(1, into, 0.04)
	if parted:
		qb.clip_arm(0, into)


## Where he holds the ball while he waits, after GridSnap put it where everybody has it.
func holds(qb: GridBody) -> void:
	# The other hand goes to where the ball is, so it comes along by itself.
	qb.hand_to[1] += qb.facing * (HOLDS[hold]["ball"] as Vector3)
