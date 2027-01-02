class_name GridCoverage
extends RefCounted
## Made by tools/football_live.mjs from prototypes/ball_sports/football/coverage.gd. Change that one, not this.
## How the eleven on defense play what was called (DefenseCalls). Nobody is told where a receiver or the ball will go: in man coverage he
## sees his man a moment late, in a zone he looks for who comes into it and for the passer's eyes, and a blitzer runs through his gap.

const YARD := 0.9144
## How long ago what he goes by was, in seconds: for the worst in man coverage, and how much less it is for each point.
const LATE := Vector2(0.40, 0.0028)
## So far he stays off a man who stands or has turned, in metres, and so far inside of one who runs.
const TIGHT := 0.75
const INSIDE := 0.55
## With a safety behind him he runs at the hip, without one a little over the top, in metres.
const TRAILS := -0.10
const ON_TOP := 0.65
## So much room a deep defender keeps to who comes at him, in metres, and more the faster that one runs.
const GIVES := 2.6
## Ticks that are remembered.
const KEEPS := 30

var name := ""
var call := {}
var front := {}
## What each of the eleven does, by his number less 11, and how his zone is.
var jobs := PackedStringArray()
var _was: Array = []
## Who has left his zone to go with a man: number -> number.
var _takes := {}


func calls(what: String) -> void:
	name = what
	call = GridCalls.idea(what)
	front = GridCalls.front(what)
	jobs.clear()
	for k in 11:
		jobs.append(GridCalls.job(what, k))


func comes(man: GridBody) -> bool:
	return jobs[man.id - 11].begins_with("rush")


func lane(man: GridBody) -> float:
	return float(jobs[man.id - 11].substr(5)) * YARD


## Where everybody stands. `rows` is the usual line-up of the defense in yards, with the tight end's side in it, and `ours` the offense's.
## Who reads the game well doesn't show what is coming: `hides` from 0 to 1.
func lines_up(rows: Array, ours: Array, strong: float, hides: float, luck: RandomNumberGenerator, to_go: float) -> void:
	var off: float = GridCalls.CORNERS[call["corners"]]
	var shell: String = call["shell"]
	# Two deep is what they like to show: from there everything is possible.
	var shows := "two" if shell in ["one", "none"] and luck.randf() < hides * 0.5 and to_go > 15.0 else shell
	var deep: Array = GridCalls.SHELLS[shows]
	for k: int in [7, 9]:
		var his: Array = ours[8 if k == 7 else 10]
		rows[k][1] = off + luck.randf_range(-0.2, 0.5) * minf(off * 0.3, 1.0)
		rows[k][2] = his[2] - signf(his[2]) * (0.5 if off < 3.0 else 0.9)
	for k: int in [8, 10]:
		var spot: Array = deep[0 if k == 8 else 1]
		rows[k][1] = spot[0] + luck.randf_range(-0.8, 0.8) * minf(spot[0] * 0.12, 1.0)
		rows[k][2] = spot[1] * strong
		var job := jobs[k]
		if job.begins_with("man") and shows != "two" or job.begins_with("man") and spot[0] < 4.0:
			var his: Array = ours[int(job.substr(4))]
			rows[k][1] = minf(rows[k][1], 2.0 if call["corners"] == "press" else 6.0)
			rows[k][2] = his[2] * (0.93 if absf(his[2]) > 7.0 else 1.12)
	for k in 4:
		rows[k][2] = front["line"][k] * strong
	for k: int in [4, 5, 6]:
		var job := jobs[k]
		var place: Array = front["backs"][k - 4]
		rows[k][1] = place[0] + luck.randf_range(-0.4, 0.4) * minf(place[0] * 0.2, 1.0)
		rows[k][2] = place[1] * strong
		if k == 5 and place[0] < 2.0:
			# On the tight end, if he is where tight ends are.
			rows[k][2] = minf(absf(ours[5][2]) + 1.1, 7.0) * strong
		elif k == 6 and place[1] < -6.0:
			# The extra cornerback stands over the inside receiver, if that one is on his side.
			rows[k][2] = ours[9][2] * 0.92 if ours[9][2] * strong < -6.0 else place[1] * strong * 0.8
		if job.begins_with("man"):
			var his: Array = ours[int(job.substr(4))]
			if int(job.substr(4)) >= 8:
				rows[k][1] = luck.randf_range(3.5, 5.0)
				rows[k][2] = his[2] * 0.9
			elif int(job.substr(4)) == 5 and absf(his[2]) > 6.0:
				rows[k][2] = his[2] * 0.88
		elif job.begins_with("rush") and luck.randf() > hides * 0.6:
			# He gives it away: he is up at the line before the snap.
			rows[k][1] = luck.randf_range(1.9, 2.8)
			rows[k][2] = lerpf(rows[k][2], float(job.substr(5)) * strong, 0.8)
		if call.get("goal", false) or job.begins_with("goal"):
			rows[k][1] = luck.randf_range(1.9, 2.5)
	# Nobody stands behind the end line, and nobody inside a teammate.
	for row: Array in rows:
		row[1] = minf(row[1], to_go + 7.5)
	for round in 4:
		for a in range(4, 11):
			for b in range(0, 11):
				if a != b and absf(rows[a][1] - rows[b][1]) < 1.3 and absf(rows[a][2] - rows[b][2]) < 1.3:
					rows[a][1] += 0.5
					rows[a][2] += 0.35 * (1.0 if rows[a][2] >= rows[b][2] else -1.0)


## Once a tick: what everybody of the offense did, for those who see it later.
func looks(snap: GridSnap) -> void:
	var now := PackedVector3Array()
	for k in 11:
		var man := snap.crowd.men[k]
		now.append(_flat(man.middle))
		now.append(_flat(man.speed))
	_was.append(now)
	if _was.size() > KEEPS:
		_was.remove_at(0)


## Where he takes him to be, and how he takes him to move: as it was a moment ago, gone on since.
func _sees(other: GridBody, late: float) -> Array:
	var then: PackedVector3Array = _was[maxi(_was.size() - 1 - int(late * 60.0), 0)]
	var moves := then[other.id * 2 + 1]
	return [then[other.id * 2] + moves * late, moves]


## His part while the quarterback has the ball. `read` is how long he needs to see what the play is.
func plays(snap: GridSnap, man: GridBody, qb: GridBody, hb: GridBody, read: float) -> void:
	var job := jobs[man.id - 11]
	if job.begins_with("rush"):
		_blitzes(snap, man, qb)
		return
	var passes := is_pass(snap, qb, read)
	if job.begins_with("man"):
		var mine := snap.crowd.men[int(job.substr(4))]
		if mine.place == "HB" and mine.middle.x < 1.0 or mine.place == "TE" and mine.middle.x < 1.5 and mine.speed.x < 2.0:
			_waits_for(snap, man, mine, qb, passes)
		else:
			mans(snap, man, mine, qb)
		return
	_zones(snap, man, job, qb, passes, read)


## Whether he has seen by now that it is a pass: the quarterback goes back with the ball and nobody came out to block.
func is_pass(snap: GridSnap, qb: GridBody, read: float) -> bool:
	if snap._faked >= 0.0:
		return snap.time > snap._faked + read * 0.7
	return qb.middle.x < snap._stood[qb.id].x - 0.7 and snap.time > 0.25 + read * 0.6 and snap._fires < 0.0 or snap.time > 1.25 + read * 0.3


func _blitzes(snap: GridSnap, man: GridBody, qb: GridBody) -> void:
	var gap := lane(man) * snap.strong
	# Through his gap first, and then to the ball.
	if man.middle.x > 1.1 and absf(man.middle.z - gap) < 7.0:
		man.pose = "ready"
		snap._go(man, Vector3(0.3, 0, gap), 99.0 if absf(man.middle.z - gap) < 1.6 or man.middle.x > 2.5 else 5.0)
		return
	if snap.ball.holder:
		snap._chase(man, qb, true)
	else:
		snap._go(man, qb.middle)


## His man is a back or a tight end who may still block: he keeps his place in front of him, mirrors him, and comes when he stays in.
func _waits_for(snap: GridSnap, man: GridBody, mine: GridBody, qb: GridBody, passes: bool) -> void:
	var seen: Array = _sees(mine, 0.18)
	var at: Vector3 = seen[0]
	var moves: Vector3 = seen[1]
	if passes and snap.time > 1.7 and moves.length() < 1.6 and snap.ball.holder == qb:
		# He blocks: nobody to cover, so he goes too.
		snap._chase(man, qb, true)
		return
	var deep := clampf(man.middle.x, 2.6, 4.4)
	var wide := clampf(at.z + moves.z * 0.45, -9.0, 9.0)
	if mine.place == "TE":
		wide = snap.strong * minf(at.z * snap.strong + 0.4, maxf(snap._stood[mine.id].z * snap.strong + 0.3, 4.0))
	else:
		wide = lerpf(wide * 0.8, wide, float(passes))
	snap._go(man, Vector3(deep, 0, wide), 3.2 if absf(wide - man.middle.z) < 2.0 else 5.5, qb.middle)


## Man against man. Off him he goes back as the receiver comes and lets him come closer; before he is past he turns and runs at his hip;
## and when the receiver breaks off, he plants his foot and drives on him.
func mans(snap: GridSnap, man: GridBody, mine: GridBody, qb: GridBody) -> void:
	var skill := man.rating("Man coverage", 60.0)
	var seen: Array = _sees(mine, maxf(LATE.x - LATE.y * skill, 0.08))
	var at: Vector3 = seen[0]
	var moves: Vector3 = seen[1]
	var out := signf(at.z) if absf(at.z) > 2.0 else signf(snap._stood[mine.id].z)
	var help: bool = call["cover"] > 0 and call["cover"] < 4
	var cushion := man.middle.x - at.x
	var aside := at.z - out * INSIDE
	# It takes a while to get to his speed: who knows routes turns in time.
	var needs := 1.1 + maxf(moves.x - man.speed.x, 0.0) * (0.45 + skill * 0.0035)
	if snap._broke.has(mine.id) and snap.time > snap._broke[mine.id] + LATE.x - LATE.y * skill and moves.x < 3.5:
		# He has turned: to him by the shortest way, to the side where the ball will come from.
		var ball_way := _flat(qb.middle - at).normalized()
		var to := at + moves * minf(_flat(at - man.middle).length() / maxf(man.top, 1.0), 0.6) + ball_way * 0.25 + Vector3(TIGHT, 0, 0)
		var gap := to - _flat(man.middle)
		if gap.length() < 1.2:
			var with_him := moves + gap * 3.0
			snap._go(man, man.middle + with_him, with_him.length(), mine.middle)
		else:
			snap._go(man, to, 99.0, mine.middle if gap.length() < 3.0 else null)
	elif moves.length() < 2.0 and snap.time < 0.8:
		# Still at the line.
		snap._go(man, Vector3(maxf(man.middle.x - 0.3, 1.4), 0, aside), 1.5, mine.middle)
	elif cushion > needs and moves.x > 2.0:
		# Backwards, his eyes on him, and a little slower than he comes.
		snap._go(man, Vector3(man.middle.x + 4.0, 0, aside), clampf(moves.x - 1.6, 1.2, 5.2), mine.middle)
	elif moves.length() > 2.0:
		# Beside him, as fast as he is: what is missing he makes up, and no more.
		var off := Vector3(TRAILS if help else ON_TOP, 0, 0) if moves.x > 3.0 else Vector3(0.35, 0, 0)
		var runs := moves + (at + off - Vector3(0, 0, out * TIGHT * 0.9) - _flat(man.middle)) * 2.2
		snap._go(man, man.middle + runs, runs.length())
	else:
		snap._go(man, Vector3(at.x + TIGHT + 0.4, 0, aside), 99.0, mine.middle)


func _zones(snap: GridSnap, man: GridBody, job: String, qb: GridBody, passes: bool, read: float) -> void:
	var its := GridCalls.zone(job)
	var knows := man.rating("Defensive IQ", 60.0) * 0.01
	var skill := man.rating("Zone coverage", man.rating("Man coverage", 60.0)) * 0.01
	var most_deep := (snap.to_go + 8.5) * YARD
	var spot := Vector3(minf(its[0] * YARD, most_deep), 0, its[1] * YARD * snap.strong)
	spot.z = clampf(spot.z, 2.5 - GridSnap.FIELD, GridSnap.FIELD - 2.5)
	var wide: float = its[2] * YARD
	var deep: bool = its[3]
	var line := man.id < 15
	if not passes and not deep and not line and absf(spot.z) < 11.0 and not job.begins_with("goal"):
		# He holds his ground until he has seen that it is a pass.
		snap._go(man, Vector3(clampf(man.middle.x, 3.2, 4.6) if man.id < 18 else man.middle.x, 0, lerpf(snap._stood[man.id].z, spot.z, 0.25)), 2.8, qb.middle)
		return
	if line and snap.time < 0.35:
		# One hit at the line, so that they think he comes.
		snap._go(man, Vector3(0.9, 0, man.middle.z), 2.5)
		return
	# Who comes into his zone? In a zone that matches, whoever is deep in it is his man from then on.
	var late := maxf(0.34 - 0.22 * skill, 0.08)
	var best: GridBody
	var most := -99.0
	# A corner outside only goes as deep as those in front of him make him; the middle of the field is never left open.
	var outside := deep and (job.begins_with("third") or job.begins_with("outside quarter"))
	var far_back := spot.x
	var deep_for := 7.5
	var low := 99.0
	var high := -99.0
	var deepest := 0
	for id: int in [5, 7, 8, 9, 10]:
		var other := snap.crowd.men[id]
		if other.limp:
			continue
		var seen: Array = _sees(other, late)
		var at: Vector3 = seen[0] + (seen[1] as Vector3) * 0.45
		if at.x < (3.0 if deep else -0.5):
			continue
		var off := absf(at.z - spot.z)
		if off > wide + 1.5:
			continue
		var worth := at.x * (0.9 if deep else -0.15) - off * (0.25 if deep else 0.7) - (0.0 if deep else absf(at.x - spot.x) * 0.45)
		if deep:
			deep_for = maxf(deep_for, minf((seen[0] as Vector3).x + GIVES + maxf((seen[1] as Vector3).x, 0.0) * 0.40, most_deep))
			low = minf(low, at.z)
			high = maxf(high, at.z)
			# Whoever has turned off in front of him goes deep no more.
			deepest += int(not _has_turned(snap, other, late))
		if worth > most:
			most = worth
			best = other
	if deep:
		far_back = deep_for if outside and best else maxf(far_back, deep_for)
	if call["plays"] == "match" and deep and best and not _taken(best.id, man.id) and best.middle.x > 6.5 and absf(best.middle.z - man.middle.z) < 7.0:
		_takes[man.id] = best.id
	if _takes.has(man.id):
		var mine := snap.crowd.men[_takes[man.id]]
		if absf(mine.middle.z - spot.z) < wide + 4.0:
			mans(snap, man, mine, qb)
			return
		_takes.erase(man.id)
	var to := spot
	if deep:
		to.x = far_back
		if high > -90.0:
			# Between those he has to answer for, nearer to the one who is further.
			to.z = lerpf(spot.z, lerpf((low + high) * 0.5, _sees(best, late)[0].z, 0.5), 0.35 + 0.5 * knows)
		var target := _eyes(snap, man, knows)
		if target.is_finite() and absf(target.z - spot.z) < wide + 3.0:
			to.z = lerpf(to.z, target.z, 0.4 * knows)
		if best and deepest == 0 and passes and (not target.is_finite() or snap.target == best):
			# His man has turned in front of him and nobody else comes deep: he plants his foot and drives on him.
			mans(snap, man, best, qb)
			return
		var fast := 0.0
		if best:
			fast = maxf((_sees(best, late)[1] as Vector3).x, 0.0)
		if fast > 5.5 and best.middle.x > man.middle.x - 5.5 and _flat(to - man.middle).length() > 2.0:
			# Backwards nobody keeps up with a sprinter: he turns his hips and runs.
			snap._go(man, to, clampf(fast + 1.0, 4.0, 99.0))
		else:
			snap._go(man, to, clampf(maxf(fast + 0.5, absf(to.z - man.middle.z) * 0.9), 2.2 if snap.time < 2.0 else 1.2, 6.0), qb.middle)
		return
	if best:
		# Under him and inside, near enough to break on the ball and to hit him when he catches it.
		var seen: Array = _sees(best, late)
		var at: Vector3 = seen[0] + (seen[1] as Vector3) * 0.25
		var ball_way := _flat(qb.middle - at).normalized()
		to = spot.lerp(at + ball_way * 0.5 + Vector3(0.9, 0, 0), 0.60 + 0.40 * skill)
		to = spot + (to - spot).limit_length(wide + 2.0)
	elif snap.time > 2.0:
		# Nobody there: he looks for work instead of guarding grass.
		var near := 99.0
		for id: int in [5, 7, 8, 9, 10]:
			var at := _flat(snap.crowd.men[id].middle)
			if at.x > 0.5 and (at - spot).length() < near:
				near = (at - spot).length()
				to = spot + (at - spot).limit_length(4.5 * knows)
	var target := _eyes(snap, man, knows)
	if target.is_finite() and _flat(target - man.middle).length() < 11.0:
		to = to.lerp(_flat(target), 0.55 * knows)
	var gap := _flat(to - man.middle).length()
	if best and passes and _has_turned(snap, best, late) and gap > 0.8:
		# The receiver has turned into his zone: he closes as fast as he can, with his eyes on him.
		snap._go(man, to, 99.0, best.middle if gap < 3.0 else null)
		return
	# Far to go he turns and runs, and the last metres he squares up to the passer.
	snap._go(man, to, clampf(gap * 2.5, 0.0, 6.5 if gap > 3.5 else 5.0), null if gap > 6.0 else qb.middle)


## Whether he can see by now that the receiver has made his turn and doesn't go deep.
func _has_turned(snap: GridSnap, other: GridBody, late: float) -> bool:
	if not snap._broke.has(other.id) or snap.time < snap._broke[other.id] + late:
		return false
	var goes := _flat(_sees(other, late)[1])
	return goes.x < 3.0 or goes.x < goes.length() * 0.78


func _taken(id: int, by: int) -> bool:
	for k: int in _takes:
		if k != by and _takes[k] == id:
			return true
	return false


## Where the passer looks once he sets himself to throw. Only who reads the game sees it, the better the sooner.
func _eyes(snap: GridSnap, man: GridBody, knows: float) -> Vector3:
	if snap._wind < 0.0 or snap.target == null or snap.time < snap._wind + lerpf(0.55, 0.08, knows) or knows < 0.5:
		return Vector3.INF
	return snap.target.middle + snap.target.speed * 0.5


static func _flat(way: Vector3) -> Vector3:
	return Vector3(way.x, 0, way.z)
