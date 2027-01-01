extends SceneTree
## Wonky motion anywhere in the body, and what makes it. Everybody who is on his feet and isn't touched is watched, every joint of him:
##   jerks   - a part that shakes about its own way, as seen from his middle
##   snaps   - a joint whose bend changes faster than people bend theirs
##   goals   - the place a muscle aims for jumps while nothing else about him changed
##   flips   - his mind changes back and forth: where to go, where to look, what he does
## For each it says what had changed just before, because that is where the fault is.
##   sh run.sh 110 res://tests/check_motion.gd pass 1 6
const NAMES := ["back", "breast", "head", "L shoulder", "R shoulder", "L elbow", "R elbow", "L hand", "R hand", "L hip", "R hip", "L knee", "R knee", "L ankle", "R ankle"]
## How far, in metres, a part may shake about its own smooth path.
const SHAKES := 0.006
## Joint speeds in radians a second nobody runs or plays with: a sprinter's knee does about 20, a thrower's elbow 40.
const KNEE := 24.0
const ELBOW := 30.0
const TRUNK := 6.5
## How far a goal may jump off its own way in one tick, in metres.
const GOAL := 0.07

var seen := {}
var why := {}
var ticks := 0


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	for n in range(int(a[1]), int(a[2]) + 1):
		_play(a[0], n)
	var keys := seen.keys()
	keys.sort_custom(func(one: String, two: String) -> bool: return seen[one] > seen[two])
	print("MOTION %s %s-%s: %d man-seconds watched" % [a[0], a[1], a[2], ticks / 60])
	for k: String in keys:
		var all: Dictionary = why[k]
		var parts := all.keys()
		parts.sort_custom(func(one: String, two: String) -> bool: return all[one] > all[two])
		var says := ""
		for p: String in parts.slice(0, 6):
			says += " %s %d," % [p, all[p]]
		print("  %-18s %5d (%.1f a man-minute) |%s" % [k, seen[k], seen[k] * 3600.0 / ticks, says])
	quit()


func _count(what: String, causes: Array) -> void:
	seen[what] = seen.get(what, 0) + 1
	if not why.has(what):
		why[what] = {}
	for c: String in causes:
		why[what][c] = why[what].get(c, 0) + 1


func _play(kind: String, n: int) -> void:
	var s := Snap.new(n, kind)
	s.checks = false
	var had := {}
	var close := {}
	while s.time < 7.0 and s.over < 0.0:
		s.step()
		for k in s.crowd.pushes:
			close[int(k) / 100] = s.time
			close[int(k) % 100] = s.time
		for m: Man in s.crowd.men:
			if m.id > 21:
				continue
			if m.limp or m.rises >= 0 or s.crowd.held(m) > 0 or m.flies >= 0.0 or s.time < 0.15 or s.time - close.get(m.id, -9.0) < 0.5:
				had.erase(m.id)
				continue
			ticks += 1
			var now := _look(m)
			if had.has(m.id):
				(had[m.id] as Array).append(now)
				_judge(s, m, had[m.id])
				if had[m.id].size() > 12:
					(had[m.id] as Array).pop_front()
			else:
				had[m.id] = [now]


func _look(m: Man) -> Dictionary:
	var own := Basis(Vector3.UP, m._yaw).inverse()
	var at := PackedVector3Array()
	var goal := PackedVector3Array()
	for i in 15:
		at.append(m.x[i] - m.middle)
		goal.append(own * (m._goal[i] - (m._goal[9] + m._goal[10]) * 0.5))
	var bends := [0.0, 0.0, 0.0, 0.0]
	for i in 2:
		bends[i] = (m.x[9 + i] - m.x[11 + i]).angle_to(m.x[13 + i] - m.x[11 + i])
		bends[2 + i] = (m.x[3 + i] - m.x[5 + i]).angle_to(m.x[7 + i] - m.x[5 + i])
	return {"at": at, "goal": goal, "bends": bends, "up": m.facing.y, "face": m.face, "want": m.want, "pose": m.pose, "clip": m.clip != null, "lean": m.lean, "low": m.low,
		"hand": [m.hand_to[0].is_finite(), m.hand_to[1].is_finite()], "plant": [m.plant[0].is_finite(), m.plant[1].is_finite()], "shift": [m._shift[0] >= 0.0, m._shift[1] >= 0.0],
		"ground": m.on_feet, "gait": m._gait, "strides": m._strides, "chops": m._chops, "grips": m.grips}


func _judge(s: Snap, m: Man, was: Array) -> void:
	var c := was.size()
	if c < 7:
		return
	var causes := _causes(was)
	var who := m.place
	var mid: Dictionary = was[c - 3]
	for i in 15:
		# What is left of five ticks when every smooth movement is taken out, a leg at full swing too: the shaking, in metres.
		var shakes: Vector3 = (was[c - 5]["at"][i] - was[c - 4]["at"][i] * 4.0 + mid["at"][i] * 6.0 - was[c - 2]["at"][i] * 4.0 + was[c - 1]["at"][i]) / 16.0
		if shakes.length() > SHAKES:
			_count("jerk " + NAMES[i], causes + [who])
		# A goal that isn't where its own way was taking it.
		var jumps: Vector3 = was[c - 1]["goal"][i] - was[c - 2]["goal"][i] * 2.0 + was[c - 3]["goal"][i]
		if jumps.length() > GOAL:
			_count("goal " + NAMES[i], causes + [who])
	for i in 4:
		var fast := absf(was[c - 1]["bends"][i] - was[c - 2]["bends"][i]) * 60.0
		if fast > (KNEE if i < 2 else ELBOW):
			_count(["snap L knee", "snap R knee", "snap L elbow", "snap R elbow"][i], causes + [who])
	if (was[c - 1]["up"] as Vector3).angle_to(was[c - 2]["up"]) * 60.0 > TRUNK:
		_count("snap trunk", causes + [who])
	# Back and forth within a fifth of a second.
	var a: Vector3 = was[0]["want"]
	var b: Vector3 = was[c / 2]["want"]
	var d: Vector3 = was[c - 1]["want"]
	if a.distance_to(d) < 1.0 and a.distance_to(b) > 3.0:
		_count("flip want", causes + [who])
	if absf(angle_difference(was[0]["face"], was[c - 1]["face"])) < 0.2 and absf(angle_difference(was[0]["face"], was[c / 2]["face"])) > 0.7:
		_count("flip face", causes + [who])
	if was[0]["pose"] == was[c - 1]["pose"] and was[0]["pose"] != was[c / 2]["pose"]:
		_count("flip pose", ["%s>%s" % [was[0]["pose"], was[c / 2]["pose"]], who])


## What changed in the last ticks.
func _causes(was: Array) -> Array:
	var out := []
	for k in range(maxi(was.size() - 7, 1), was.size()):
		var one: Dictionary = was[k - 1]
		var two: Dictionary = was[k]
		for key: String in ["pose", "clip", "ground", "gait", "grips"]:
			if one[key] != two[key] and not out.has(key):
				out.append(key)
		for side in 2:
			if one["plant"][side] != two["plant"][side]:
				var what := ("lands" if two["plant"][side] else "lifts") + (" early" if two["shift"][side] else "") + ("" if two["strides"] > 0.8 else " chops" if two["chops"] > 0.3 else " no stride")
				if not out.has(what):
					out.append(what)
		for key: String in ["hand", "shift"]:
			if (one[key][0] != two[key][0] or one[key][1] != two[key][1]) and not out.has(key):
				out.append(key)
		if absf(angle_difference(one["face"], two["face"])) > 0.35 and not out.has("face"):
			out.append("face")
		if (one["want"] as Vector3).distance_to(two["want"]) > 2.0 and not out.has("want"):
			out.append("want")
		if absf(one["lean"] - two["lean"]) > 0.15 and not out.has("lean"):
			out.append("lean")
	return out if out else ["nothing"]
