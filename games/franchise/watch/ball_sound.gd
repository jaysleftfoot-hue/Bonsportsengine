class_name BallSound
extends BseSounds
## What a watched baseball game sounds like. Every scene is read once when it begins: when the bat meets the ball and how
## well, when it bounces, hits the wall or a glove, who slides, what the umpire calls, and how the people take it. Then each
## of these is played when the clock of the picture gets there. Wood in the pros, metal in college. See sounds/CREDITS.txt.

## From this speed of the game on only the murmur is left.
const TOO_FAST := 3.5
## Exit speed (mph) from which a ball was hit well, and the angles at which that is heard.
const WELL_HIT := 82.0
## It takes this long (s) until something that is played comes out, so it starts that much before its moment.
const LEAD := 0.03
const SET := ["wood_barrel", "wood_weak", "wood_tip", "metal_barrel", "metal_weak", "metal_tip", "swing", "mitt", "catch", "ground", "wall", "step", "slide", "roar", "cheer", "ooh", "groan", "boo", "unhappy", "applause", "organ"]

## The sound of every call an umpire makes. One without a sound is not heard, only seen: a recording goes in here when
## somebody has listened to it and knows the words, because a wrong call is worse than none. See tools/cut_sounds.js.
const CALLS := {"strike": "", "strike three": "", "ball four": "", "out": "", "safe": ""}

var metal := false
## How full it is and how much is at stake, from 0 to 1.
var stake := 0.3
var _todo: Array[Dictionary] = []
var _done := 0
var _scene := {}
var _went := {}
var _was := {}
var _held := false


static func make(college: bool, big: float) -> BallSound:
	var made := BallSound.new()
	made.metal = college
	made.stake = big
	made.calm = 0.12 + 0.3 * big
	made.mood = made.calm
	# A college park holds fewer of them.
	made.murmurs = Vector2(-27.0, -11.0) if college else Vector2(-23.0, -7.0)
	return made


func _ready() -> void:
	super()
	prepare(SET.filter(func(what: String) -> bool: return not what.begins_with("wood" if metal else "metal")))


# ---------------------------------------------------------------- what is heard in a scene

## How a ball comes off the bat: [what, dB, pitch].
static func struck(made_of: String, exit: float, angle: float, does := "contact") -> Array:
	if does == "bunt":
		return [made_of + "_weak", -13.0, 1.06]
	# Hit on the nose it is loud and clear; under it or on top of it the same swing sounds dull.
	var square := clampf(1.0 - maxf(absf(angle - 14.0) - 22.0, 0.0) / 30.0, 0.0, 1.0)
	var loud := clampf((exit - 105.0) * 0.2, -10.0, 1.5) - (1.0 - square) * 4.0
	if exit * lerpf(0.82, 1.0, square) >= WELL_HIT:
		return [made_of + "_barrel", loud, remap(clampf(exit, 88.0, 114.0), 88.0, 114.0, 0.94, 1.05)]
	return [made_of + "_weak", loud, remap(clampf(exit, 50.0, 95.0), 50.0, 95.0, 0.90, 1.06)]


## All of it, in the order of time: { at, what, loud, pitch, spot } and for the people { at, what, loud, people }.
static func plan(scene: Dictionary, made_of: String, big := 0.3) -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	var play: PlayPlan = scene["plan"]
	var step: Dictionary = scene["step"]
	var again: bool = scene.has("replay")
	_ball(all, play, made_of)
	for key: String in play.men:
		for act: Dictionary in (play.men[key] as ManTrack).acts:
			if act["move"] == "slide":
				var at: float = act["at"]
				all.append({"at": at - 0.62, "what": "slide", "loud": -7.0, "pitch": 1.0, "spot": play.men[key].place(at)})
			elif act["move"] == "dive":
				all.append({"at": act["at"], "what": "slide", "loud": -9.0, "pitch": 1.1, "spot": play.men[key].place(act["at"])})
				all.append({"at": act["at"], "what": "ground", "loud": -5.0, "pitch": 0.6, "spot": play.men[key].place(act["at"])})
	if not again:
		_umpire(all, play, scene)
		_crowd(all, play, scene, step, big)
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["at"] < b["at"])
	return all


static func _ball(all: Array[Dictionary], play: PlayPlan, made_of: String) -> void:
	var meets: Vector3 = play.pitch.get("to", Vector3(0, 0.8, -0.4))
	if play.does == "swing":
		all.append({"at": -0.10, "what": "swing", "loud": -11.0, "pitch": 1.0, "spot": meets})
	for i in play.ball.size():
		var row: Dictionary = play.ball[i]
		var at: float = row["at"]
		if not row.has("points"):
			if i > 0 and row.get("how", "") == "glove" and play.ball[i - 1].has("points"):
				var came: Dictionary = play.ball[i - 1]
				var fast := _speed(came["points"], at - float(came["at"]) - 0.03).length()
				var spot := BallFlight.place(came["points"], at - float(came["at"]))
				if fast > 28.0:
					all.append({"at": at, "what": "mitt", "loud": clampf((fast - 42.0) * 0.45 - 2.0, -9.0, 1.0), "pitch": remap(clampf(fast, 28.0, 46.0), 28.0, 46.0, 0.92, 1.05), "spot": spot})
				elif fast > 4.0:
					all.append({"at": at, "what": "catch", "loud": clampf((fast - 28.0) * 0.5 - 6.0, -18.0, -6.0), "pitch": 1.0, "spot": spot})
			continue
		var points: PackedVector3Array = row["points"]
		var until: float = (float(play.ball[i + 1]["at"]) if i + 1 < play.ball.size() else play.ends) - at
		if row.has("hit"):
			var off := _speed(points, 0.02)
			var exit: float = play.pitch.get("exit", off.length() * 2.237)
			var angle := rad_to_deg(asin(clampf(off.normalized().y, -1.0, 1.0)))
			var blow := struck(made_of, exit, angle, play.does)
			if play.does == "foul":
				# Most of them are only nicked. The same one sounds the same in every look at it.
				blow = [made_of + "_tip", clampf((exit - 90.0) * 0.15 - 6.0, -12.0, -5.0), 1.0] if absi(hash(points[-1])) % 100 < 60 else [made_of + "_weak", -6.0, 1.05]
			all.append({"at": at, "what": blow[0], "loud": blow[1], "pitch": blow[2], "spot": points[0]})
		_bounces(all, points, at, until, play.gone)


static func _speed(points: PackedVector3Array, time: float) -> Vector3:
	var i := clampi(int(time / BallFlight.STEP), 0, points.size() - 2)
	return (points[i + 1] - points[i]) / BallFlight.STEP if points.size() > 1 else Vector3.ZERO


## Where it comes up again it was on the ground, and where it suddenly goes another way the wall was.
static func _bounces(all: Array[Dictionary], points: PackedVector3Array, from: float, until: float, gone: bool) -> void:
	var heard_last := -1.0
	var many := 0
	for i in range(1, mini(points.size() - 1, int(until / BallFlight.STEP))):
		var into := (points[i] - points[i - 1]) / BallFlight.STEP
		var out := (points[i + 1] - points[i]) / BallFlight.STEP
		var time := i * BallFlight.STEP
		if time - heard_last < 0.09:
			continue
		var spot := points[i]
		var turn := Vector2(out.x - into.x, out.z - into.z).length()
		if not gone and spot.length() > 60.0 and turn > 4.0 and turn > absf(out.y - into.y):
			all.append({"at": from + time, "what": "wall", "loud": clampf(turn * 0.35 - 11.0, -10.0, 0.0), "pitch": 1.0, "spot": spot})
			heard_last = time
		elif out.y - into.y > 1.6 and spot.y < 0.45 and many < 6:
			var dirt := BallFlight.on_dirt(spot)
			all.append({"at": from + time, "what": "ground", "loud": clampf((out.y - into.y) * 0.9 - 17.0, -17.0, -3.0) - (0.0 if dirt else 3.0), "pitch": 1.0 if dirt else 0.84, "spot": spot})
			heard_last = time
			many += 1


## What the umpire has to say about it, and when and where: [call, at, spot], or nothing.
static func called(play: PlayPlan, scene: Dictionary) -> Array:
	var plate := Vector3(0, 1.6, 1.9)
	var kind: String = scene["step"]["kind"] if scene.has("after") else ""
	if kind == "bb":
		return ["ball four", play.moment + 0.42, plate]
	if play.pitch.get("what", "") == "strike" and play.does == "take":
		return ["strike three" if kind == "k" else "strike", play.moment + 0.42, plate]
	if not play.close_call:
		return []
	for key: String in ["U0", "U1", "U2", "U3"]:
		if not play.men.has(key):
			continue
		for act: Dictionary in (play.men[key] as ManTrack).acts:
			if act["move"] in ["out", "safe"] and float(act["at"]) > 0.0:
				return [act["move"], float(act["at"]) - 0.12, play.men[key].home + Vector3(0, 1.6, 0)]
	return []


static func _umpire(all: Array[Dictionary], play: PlayPlan, scene: Dictionary) -> void:
	var call := called(play, scene)
	if not call.is_empty() and CALLS[call[0]] != "":
		all.append({"at": call[1], "what": CALLS[call[0]], "call": true, "loud": -11.0 if call[0] == "strike" else -7.0, "pitch": 1.0, "spot": call[2], "varies": 0.02})


## How they take it. Those at home are the many; the few who came along are heard when everybody else is quiet.
static func _crowd(all: Array[Dictionary], play: PlayPlan, scene: Dictionary, step: Dictionary, big: float) -> void:
	var say := func(at: float, what: String, loud: float, stirs := 0.0) -> void:
		all.append({"at": at, "what": what, "loud": loud + big * 4.0, "people": true, "stirs": stirs})
	var bats: bool = int(step["side"]) == 1
	var score: Array = step.get("score", [0, 0])
	var inning := int(step.get("inning", 1))
	# The later and the closer, the more it means.
	var heat := clampf((inning - 4) / 5.0, 0.0, 1.0) * clampf(1.0 - (absi(int(score[0]) - int(score[1])) - 1) / 4.0, 0.0, 1.0)
	var out_for := int(step.get("outs_after", 0)) >= 3
	var on: Array = step.get("on", [])
	var men_on := on.filter(func(one: Variant) -> bool: return one != null).size()
	if scene.has("after_steal"):
		var good: bool = (int(step["steal"]) > 0) == bats
		say.call(play.moment - 0.9, "ooh", -13.0, 0.1)
		say.call(play.moment + 0.35, "cheer" if good else "groan", -8.0, 0.25 if good else -0.1)
		return
	if scene.has("after_wild"):
		say.call(0.5, "ooh", -12.0)
		return
	if not scene.has("after"):
		var strikes := int((scene["count"] as Array)[1])
		if play.does == "foul" and float(play.spot.length()) > 45.0:
			say.call(0.55, "ooh", -17.0)
		elif play.does in ["take", "swing"] and strikes == 1 and play.pitch.get("what", "") in ["strike", "miss"] and not bats:
			say.call(play.moment + 0.3, "applause", -19.0 + heat * 6.0, 0.08)
		if strikes == 2 and not bats and (heat > 0.5 or int(step.get("outs", 0)) == 2):
			say.call(play.starts + 0.3, "applause", -17.0 + heat * 7.0, 0.15)
		return
	var when := play.moment
	var ends_it: bool = step.get("over", false)
	var runs := (step.get("scored", []) as Array).size()
	match step["kind"]:
		"k":
			if bats:
				say.call(when + 0.45, "boo" if play.does == "take" and heat + big > 0.6 else "groan", -11.0 + heat * 4.0, -0.05)
			else:
				# A swing and a miss they see themselves, for the other they wait for the umpire's arm.
				say.call(when + (0.95 if play.does == "take" else 0.25), "cheer", -11.0 + heat * 5.0 + (2.0 if out_for else 0.0), 0.25)
				if out_for:
					say.call(when + 1.7, "applause", -11.0)
		"bb":
			say.call(when + 0.5, "applause" if bats else "groan", -15.0 + heat * 4.0, 0.05)
		"hr":
			# They know it from the sound of the bat, and wait for it to come down.
			say.call(0.30, "ooh", -9.0, 0.35)
			if bats:
				say.call(maxf(when - 0.9, 0.6), "roar", -1.5, 0.6)
				say.call(when + 0.4, "cheer", -3.0, 0.3)
				say.call(when + 3.2, "applause", -7.0)
			else:
				say.call(when + 0.15, "groan", -6.0, -0.35)
				say.call(when + 0.8, "cheer", -19.0)
				if runs > 1 or heat > 0.5:
					say.call(when + 2.0, "unhappy", -12.0)
		"1b", "2b", "3b", "drag", "err":
			var falls := minf(when, 1.0)
			if bats:
				say.call(falls, "cheer", -10.0 + {"2b": 3.0, "3b": 5.0}.get(step["kind"], 0.0) + heat * 3.0, 0.3)
				if runs > 0:
					say.call(maxf(when + 0.2, falls + 1.2), "roar" if heat > 0.5 or runs > 1 else "cheer", -4.5 + heat * 3.0, 0.35)
			else:
				say.call(falls + 0.1, "unhappy" if step["kind"] == "err" else "groan", -12.0 + heat * 4.0, -0.05)
				if runs > 0:
					say.call(when + 0.3, "unhappy", -10.0 + heat * 3.0, -0.15)
		_:
			# An out, and how good a piece of work it was.
			var exit: float = play.pitch.get("exit", 80.0)
			var deep: bool = play.spot.length() > 75.0 and play.ball.size() > 2 and play.pitch.get("angle", 0.0) > 15.0
			if deep and exit > 92.0:
				say.call(0.5, "ooh" if bats else "groan", -11.0, 0.25)
			var loud := -15.0 + heat * 4.0 + (4.0 if play.dived else 0.0) + (4.0 if step["kind"] == "dp" else 0.0) + (2.0 if out_for and men_on > 0 else 0.0)
			if not bats:
				say.call(when + 0.2, "cheer" if loud > -12.0 else "applause", loud, 0.15)
			elif runs > 0:
				say.call(when + 0.5, "applause", -11.0, 0.1)
			elif men_on > 0 or play.close_call or deep:
				say.call(when + 0.3, "groan", -14.0 + heat * 4.0, -0.05)
				if play.close_call and heat > 0.4:
					say.call(when + 1.3, "boo", -11.0)
			if bats and play.dived:
				say.call(when + 1.2, "applause", -15.0)
	if ends_it:
		var after: Array = step.get("score_after", score)
		if int(after[1]) > int(after[0]):
			say.call(when + 0.5, "roar", -2.0, 0.7)
			say.call(when + 1.8, "applause", -6.0)
		else:
			say.call(when + 0.8, "unhappy", -12.0, -0.4)


# ---------------------------------------------------------------- hearing it

func begin(scene: Dictionary) -> void:
	_scene = scene
	_done = 0
	_went.clear()
	_was.clear()
	_todo.clear()
	if scene.has("break"):
		var step: Dictionary = scene["step"]
		_todo.append({"at": 0.2, "what": "applause", "loud": -17.0, "people": true, "stirs": 0.0})
		# An organ is a thing of the big parks.
		if _rng.randf() < (0.3 if metal else 0.75) and not step.get("over", false):
			_todo.append({"at": 0.5, "what": "organ", "loud": -19.0, "people": true, "stirs": 0.05})
		return
	_todo = plan(scene, "metal" if metal else "wood", stake)
	# What lies before the first picture of it is over.
	while _done < _todo.size() and float(_todo[_done]["at"]) < float(scene["from"]):
		_done += 1


## Everything up to this moment of the scene that wasn't heard yet.
func run(clock: float, speed: float, camera: Camera3D) -> void:
	var again := _scene.has("replay")
	while _done < _todo.size() and float(_todo[_done]["at"]) <= clock + LEAD * speed * float(_scene.get("rate", 1.0)):
		var one := _todo[_done]
		_done += 1
		if speed >= TOO_FAST:
			continue
		if one.has("people"):
			stir(one["stirs"])
			shout(one["what"], one["loud"], 5.0 if one["what"] == "organ" else 1.5)
			continue
		if speed > 1.5 and one.has("call"):
			continue
		var loud: float = float(one["loud"]) + lost(camera, one["spot"])
		# Shown again slowly, it is further away and lower.
		play(one["what"], one["spot"], loud - (7.0 if again else 0.0), float(one["pitch"]) * (0.82 if again else 1.0), one.get("varies", 0.04))


## The feet of those who run near the middle of the picture.
func feet(actors: Dictionary, clock: float, speed: float, camera: Camera3D) -> void:
	if speed > 1.5 or _scene.has("replay"):
		return
	for key: String in actors:
		var man: Node3D = actors[key]
		var now := man.position
		var far: float = now.distance_to(_was.get(key, now))
		var time: float = clock - float(_was.get(key + "@", clock))
		_was[key] = now
		_was[key + "@"] = clock
		if time <= 0.0 or far > 1.0 or not man.visible:
			continue
		var pace := far / time
		if pace < 3.2:
			continue
		_went[key] = float(_went.get(key, 0.0)) + far
		if float(_went[key]) > 0.75 + pace * 0.14:
			_went[key] = 0.0
			var loud := -30.0 + pace * 1.1 + lost(camera, now)
			if loud > -38.0:
				play("step", now, loud - (0.0 if BallFlight.on_dirt(now) else 4.0), 1.0 if BallFlight.on_dirt(now) else 0.85, 0.08)


func still(paused: bool, delta: float, speed: float) -> void:
	if paused != _held:
		_held = paused
		hold(paused)
	breathe(delta, 8.0 if paused else (10.0 if speed >= TOO_FAST else 0.0))
