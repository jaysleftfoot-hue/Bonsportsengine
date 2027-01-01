extends SceneTree
## What the nine in the field do on every ball in play: who goes and when, who covers, who backs up, who takes the throw.
## -- [balls in play for each edition, 300] [tell, to name the plays]
const FAR := ["LF", "CF", "RF"]
const RUNNERS := ["B", "R1", "R2", "R3"]
## The most a measure may be. One number for every ball in play, or seconds.
const LIMITS := {"waits before he goes, s": 0.60, "idle men": 0.15, "men without a job": 0.35, "open bases": 0.01, "glove to throw infield, s": 1.10, "glove to throw outfield, s": 1.45, "held over 1.6 s": 0.03, "second man at the ball": 0.005, "about turns": 0.03, "needless dives": 0.0, "long throws without a cut-off man": 0.03, "against the wall": 0.08, "takes a throw on the run": 0.02, "late under a fly": 0.05, "start together": 0.05, "strolls after it": 0.03, "stands with the ball over 1.2 s": 0.03}
var tell := false
var sums := {}
var wrong := 0


func add(what: String, value: float, step: Dictionary = {}, more := "") -> void:
	var row: Array = sums.get_or_add(what, [0.0, 0, 0.0])
	row[0] += value
	row[1] += 1
	row[2] = maxf(row[2], value)
	if tell and value > 0.0 and more != "":
		print("   ", what, ": ", step["kind"], " ", more)


func _initialize() -> void:
	var words := OS.get_cmdline_user_args()
	var many := int(words[0]) if words.size() > 0 else 300
	tell = "tell" in words
	FieldPlan.make()
	for college: bool in [false, true]:
		sums = {}
		var w := World.make(Sport.BASEBALL, college)
		var n := 0
		var pitches := 0
		var longest := 0
		for game in w.games:
			var sim := BallSim.new(w, game)
			sim.told = true
			while not sim.over and n < many:
				var step := sim.step()
				pitches += 1
				if step["kind"] in ["k", "bb", "", "hr"]:
					continue
				var fielders := {"P": step["arm"]}
				for row: Array in sim.orders[1 - int(step["side"])]:
					if row[1] != "DH" and row[1] != "P":
						fielders[row[1]] = row[0]
				var play := PlayPlan.new()
				var began := Time.get_ticks_usec()
				play.set_up(step, fielders, step["man"], step.get("wild_on", step["on"]), pitches)
				play.in_play()
				play.keep_apart()
				longest = maxi(longest, Time.get_ticks_usec() - began)
				n += 1
				_judge(play, step)
			if n >= many:
				break
		print("== %s, %d balls in play, slowest to make %.0f ms" % ["college" if college else "pros", n, longest / 1000.0])
		for what: String in LIMITS:
			var row: Array = sums.get(what, [0.0, 0, 0.0])
			var mean: float = row[0] / maxf(row[1], 1.0)
			var good: bool = mean <= LIMITS[what]
			wrong += 0 if good else 1
			print("%s  %-36s %6.3f  of %4d  most %.2f  (at most %.3f)" % ["PASS" if good else "FAIL", what, mean, row[1], row[2], LIMITS[what]])
		for what: String in sums:
			if not what in LIMITS:
				print("      %-36s %6.3f  of %4d  most %.2f" % [what, sums[what][0] / sums[what][1], sums[what][1], sums[what][2]])
	print("ALL GOOD" if wrong == 0 else "%d WRONG" % wrong)
	quit(wrong)


func _flat(a: Vector3) -> Vector3:
	return Vector3(a.x, 0, a.z)


## Where he is going in the end, as far as this play is concerned.
func _goal(track: ManTrack, by: float) -> Vector3:
	for i in range(track.legs.size() - 1, -1, -1):
		if track.legs[i]["from"] <= by:
			return _flat((track.legs[i]["points"] as PackedVector3Array)[-1])
	return _flat(track.home)


func _starts(track: ManTrack) -> float:
	for leg in track.legs:
		if leg["from"] > 0.0 and not leg.has("hop") and float(leg["far"][-1]) > 0.5:
			return leg["from"]
	return INF


func _judge(play: PlayPlan, step: Dictionary) -> void:
	var by := play.first_by
	var got := play.first_at
	var air: bool = step["kind"] in ["out", "fly", "move", "dp"] and _caught(play)
	var spot := _flat(play.first_spot)
	var first: ManTrack = play.men[by]
	var until := play.moment
	# The throws: [from whom, when, from where, to whom, when, where].
	var throws: Array = []
	for i in range(1, play.ball.size()):
		var row: Dictionary = play.ball[i]
		if row.has("points") and not row.has("hit") and not row.has("off") and row["at"] > 0.0:
			var to: Dictionary = play.ball[i + 1] if i + 1 < play.ball.size() else {}
			throws.append([play.ball[i - 1]["by"], row["at"], _flat(row["points"][0]), to.get("by", ""), to.get("at", INF), _flat(row["points"][-1])])

	# The one who goes for it.
	if first.home.distance_to(spot) > 2.5:
		add("waits before he goes, s", _starts(first))
	if air and by in FAR:
		var far := first.home.distance_to(_flat(first.place(got)))
		if far > 4.0:
			# He could have been there this long before the ball, and was there so long before it.
			var could := got - _starts(first) - ManTrack.time_for(far, PlayPlan.legs(play.who[by]) * 0.95)
			var was := got
			while was > 0.0 and first.place(was).distance_to(first.place(got)) < 0.9:
				was -= 0.05
			add("late under a fly", 1.0 if could > 0.8 and got - was < 0.35 else 0.0, step, "%s could wait %.1f s, waits %.1f" % [by, could, got - was])
	if first.home.distance_to(spot) > 7.0 and by in FAR:
		var top := 0.0
		for i in int(got / 0.05):
			top = maxf(top, first.pace(i * 0.05).length())
		add("strolls after it", 1.0 if top < PlayPlan.legs(play.who[by]) * 0.65 else 0.0, step, "%s at most %.1f m/s over %.0f m" % [by, top, first.home.distance_to(spot)])
	if play.dived:
		var far := first.home.distance_to(spot)
		var runs := ManTrack.time_for(maxf(far - 0.75, 0.0), PlayPlan.legs(play.who[by]) * 0.95, false)
		add("needless dives", 1.0 if runs < got - _starts(first) - 0.25 else 0.0, step, "%s %.1f m in %.2f s" % [by, far, got])
	add("dives", 1.0 if play.dived else 0.0)
	var wall := FieldPlan.wall[FieldPlan.nearest(Vector2(spot.x, spot.z))]
	if not air and by in FAR and _off_wall(play):
		var room := _flat(first.place(got)).distance_to(Vector3(wall.x, 0, wall.y))
		add("against the wall", 1.0 if room < 1.6 else 0.0, step, "%s %.1f m" % [by, room])
		add("room to the wall off it, m", room)

	# The others.
	var starts: Array = []
	var idle := 0
	var lost := 0
	var near := 0
	var turns := 0
	var said := ""
	for key: String in PlayPlan.SPOTS:
		if key == by:
			continue
		var track: ManTrack = play.men[key]
		if track.place(got).distance_to(spot) < 2.2:
			near += 1
		if key != "C":
			starts.append(snappedf(_starts(track), 0.002))
		var goes := 0.0
		var time := 0.0
		while time < until:
			goes += track.place(time + 0.1).distance_to(track.place(time))
			time += 0.1
		if until > 1.3 and goes < 0.8 and key != "C":
			idle += 1
		for i in range(1, track.legs.size()):
			var a: Dictionary = track.legs[i - 1]
			var b: Dictionary = track.legs[i]
			if a.has("hop") or b.has("hop") or b["from"] <= 0.0 or b["from"] > until:
				continue
			var was := _flat(track._pace(float(b["from"]) - 0.05))
			var will := _flat((b["points"] as PackedVector3Array)[-1] - (b["points"] as PackedVector3Array)[0])
			if was.length() > 2.0 and will.length() > 1.5 and was.normalized().dot(will.normalized()) < -0.5:
				turns += 1
				said += " %s turns at %.1f" % [key, b["from"]]
		if not _has_job(play, key, throws, spot, step):
			lost += 1
			said += " %s to %.0f,%.0f" % [key, _goal(track, until).x, _goal(track, until).z]
	add("second man at the ball", near)
	add("idle men", idle)
	add("men without a job", lost, step, "ball %.0f,%.0f by %s:%s" % [spot.x, spot.z, by, said])
	add("about turns", turns)
	starts.sort()
	var same := 0
	for i in range(1, starts.size()):
		same += 1 if starts[i] == starts[i - 1] and starts[i] < INF else 0
	add("start together", float(same) / starts.size(), step, "%s by %s %s" % [step["kind"], by, starts])

	# Every base somebody comes to has a man at it, unless the ball is still far out.
	for key in RUNNERS:
		if not play.men.has(key):
			continue
		var track: ManTrack = play.men[key]
		for base in [1, 2, 3, 4]:
			var when := INF
			var time := 0.3
			while time < play.ends and when == INF:
				if track.place(time).distance_to(PlayPlan.BASES[base]) < 1.0 and track.home.distance_to(PlayPlan.BASES[base]) > 6.0:
					when = time
				time += 0.05
			if when == INF:
				continue
			var least := INF
			for man: String in PlayPlan.SPOTS:
				least = minf(least, _flat(play.men[man].place(when)).distance_to(PlayPlan.BASES[base]))
			add("open bases", 1.0 if least > 3.6 else 0.0, step, "base %d for %s at %.1f, nearest man %.1f m, ball %.0f,%.0f" % [base, key, when, least, spot.x, spot.z])

	# The throws.
	for i in throws.size():
		var row: Array = throws[i]
		var had := 0.0
		for one in play.ball:
			if one.get("how", "") == "glove" and one["at"] < row[1]:
				had = one["at"]
		var held: float = row[1] - had
		var stood := 0.0
		for k in int(held / 0.05):
			stood += 0.05 if play.men[row[0]].pace(had + k * 0.05).length() < 0.4 else 0.0
		if not (play.dived and i == 0) and not air:
			add("stands with the ball over 1.2 s", 1.0 if stood > 1.2 else 0.0, step, "%s %.1f s" % [row[0], stood])
			add("glove to throw outfield, s" if row[0] in FAR else "glove to throw infield, s", held)
			add("held over 1.6 s", 1.0 if held > 1.6 else 0.0, step, "%s %.1f s" % [row[0], held])
		if row[3] != "":
			var pace: float = play.men[row[3]].pace(row[4]).length()
			add("takes a throw on the run", 1.0 if pace > 2.5 else 0.0, step, "%s %.1f m/s" % [row[3], pace])
		var far: float = (row[2] as Vector3).distance_to(row[5])
		if row[0] in FAR and far > 48.0:
			# Who takes it away from the bags is the cut-off man himself.
			var cut: bool = PlayPlan.BASES.all(func(base: Vector3) -> bool: return base.distance_to(row[5]) > 8.0) and far < 62.0
			for man: String in PlayPlan.SPOTS:
				if man in [row[0], row[3]]:
					continue
				var at := _flat(play.men[man].place(float(row[1]) + 0.5))
				var on := Geometry3D.get_closest_point_to_segment(at, row[2], row[5])
				cut = cut or on.distance_to(at) < 4.0 and on.distance_to(row[2]) > 12.0 and on.distance_to(row[5]) > 8.0
			add("long throws without a cut-off man", 0.0 if cut else 1.0, step, "%s to %s, %.0f m" % [row[0], row[3], far])
		add("longest throws, m", far if row[0] in FAR else 0.0)
	add("throws in a play", throws.size())
	add("ends, s", play.ends)


func _caught(play: PlayPlan) -> bool:
	var points: PackedVector3Array = play.ball[2]["points"]
	for i in range(1, mini(points.size(), int(play.first_at / BallFlight.STEP))):
		if points[i].y < 0.05:
			return false
	return true


func _off_wall(play: PlayPlan) -> bool:
	var points: PackedVector3Array = play.ball[2]["points"]
	for i in range(60, mini(points.size() - 1, int(play.first_at / BallFlight.STEP) + 1)):
		var near := FieldPlan.wall[FieldPlan.nearest(Vector2(points[i].x, points[i].z))]
		if points[i].length() > 60.0 and Vector2(points[i].x, points[i].z).distance_to(near) < 1.0:
			return true
	return false


## At a base, in line behind a throw or the one who fields it, on the way of a throw, or behind the runner.
func _has_job(play: PlayPlan, key: String, throws: Array, spot: Vector3, step: Dictionary) -> bool:
	var goal := _goal(play.men[key], play.moment)
	for base in PlayPlan.BASES:
		if goal.distance_to(base) < 3.6:
			return not key in FAR
	for act in play.men[key].acts:
		if act["at"] > 0.0 and act["move"] in ["catch", "tag", "stretch", "dive", "ground", "fly"]:
			return true
	var wall := FieldPlan.wall[FieldPlan.nearest(Vector2(spot.x, spot.z))]
	if key in FAR and spot.length() > 60.0 and spot.distance_to(Vector3(wall.x, 0, wall.y)) < 13.0 and goal.distance_to(spot) < 11.0:
		# Beside him, where the wall leaves no room behind.
		return true
	if not play.first_by in FAR:
		# The pitcher stays near the mound, or breaks for first on a ball to the right side and pulls up.
		if key == "P" and (goal.distance_to(PlayPlan.RUBBER) < 4.5 or play.first_by in ["1B", "2B"] and goal.distance_to(PlayPlan.BASES[1]) < 5.5):
			return true
		if key in FAR:
			# In to the infield, behind second or third.
			for base in [2, 3]:
				if goal.distance_to(PlayPlan.BASES[base]) < 19.0 and goal.z < PlayPlan.BASES[base].z - 8.0:
					return true
	var ways: Array = [[Vector3.ZERO, spot]]
	for base in [1, 2, 3]:
		ways.append([spot, PlayPlan.BASES[base]])
	for row: Array in throws:
		ways.append([row[2], row[5]])
		if row[3] == key:
			return true
	for way: Array in ways:
		var along: Vector3 = (way[1] as Vector3) - (way[0] as Vector3)
		var off: Vector3 = goal - (way[1] as Vector3)
		# Behind it, in case it gets by.
		if off.length() < 32.0 and off.length() > 2.0 and off.normalized().dot(along.normalized()) > 0.75:
			return true
		if way[0] != Vector3.ZERO:
			var on := Geometry3D.get_closest_point_to_segment(goal, way[0], way[1])
			if on.distance_to(goal) < 4.0 and on.distance_to(way[1]) > 5.0:
				return true
	# Out for the ball between it and the infield.
	if spot.length() > 55.0:
		for base in [2, 3, 4]:
			var on := Geometry3D.get_closest_point_to_segment(goal, spot, PlayPlan.BASES[base])
			if on.distance_to(goal) < 4.0 and on.distance_to(spot) > 8.0:
				return true
	return false
