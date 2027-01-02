extends SceneTree
## Do tackles look like tackles? Every play that ends with a runner brought down is measured from the last unbroken touch to the ground.
## check_tackles.gd run|pass from to       one TACKLE line for each fall, and the faults that may never happen
## The shares over all of them are held against their limits by tests/tackle_verdict.mjs, which takes the lines of several parts.

func flat(a: Vector3) -> Vector3:
	return Vector3(a.x, 0, a.z)


func tilt(m: Man) -> float:
	return rad_to_deg(m.facing.y.angle_to(Vector3.UP))


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	for n in range(int(a[1]), int(a[2]) + 1):
		_play(a[0], n)
	quit()


func _play(kind: String, n: int) -> void:
	var s := Snap.new(n, kind)
	var rows := []
	var last: Man = null
	var limp_at := -1.0
	var stuck := 0.0
	var fast := 0.0
	var loose := -1.0
	while s.time < 14.0:
		s.step()
		var has: Man = s.ball.holder
		if s._is_loose():
			loose = s.time
		if limp_at < 0.0 and has and (has.place != "QB" or has.team == 1 or s._sells_run()):
			if has != last:
				rows.clear()
			last = has
		if last == null:
			if s.over >= 0.0:
				break
			continue
		rows.append(_row(s, last))
		if s._stuck > 0.5:
			stuck = s._stuck
			fast = maxf(fast, flat(last.speed).length())
		if limp_at < 0.0 and last.limp:
			# Who throws himself on a loose ball isn't brought down by anybody.
			if loose >= 0.0 and s.time < loose + 1.0:
				print("NOFALL %s %d fell on the loose ball" % [kind, n])
				return
			limp_at = s.time
		if limp_at >= 0.0 and (s._on_ground(last) or s.time > limp_at + 2.0) or s.over >= 0.0:
			break
	if last == null or limp_at < 0.0:
		print("NOFALL %s %d %s" % [kind, n, s.result])
		return
	var end: Dictionary = rows[-1]
	# Back to the first touch of the last stretch in which somebody had him or pushed him.
	var from := rows.size() - 1
	var quiet := 0
	for i in range(rows.size() - 1, -1, -1):
		if rows[i].men.is_empty():
			quiet += 1
			if quiet > 15:
				break
		else:
			quiet = 0
			from = i
	var work := {}
	for i in range(from, rows.size()):
		for id: int in rows[i].men:
			var m: Dictionary = rows[i].men[id]
			work[id] = work.get(id, 0.0) + m.hands + m.push * 0.02
	var who := -1
	for id: int in work:
		if who < 0 or work[id] > work[who]:
			who = id
	var out := {"play": "%s %d" % [kind, n], "who": last.place, "yards": snappedf(s.spot, 0.1), "tilt": roundi(end.tilt), "limp": snappedf(limp_at, 0.01), "down": snappedf(s.time, 0.01)}
	if who < 0:
		out["by"] = "nobody"
		# Nobody had him in the last quarter of a second before he fell. Somebody clipped him up to 0.75 s before, he ran into a man of his
		# own, or he fell over somebody who lay there: only the last one excuses the fall, the others are told.
		var before := {"clipped": false, "own": 0.0, "trips": false}
		for i in range(maxi(rows.size() - 75, 0), rows.size()):
			if rows[i].time < limp_at - 0.75 or rows[i].time > limp_at:
				continue
			before.trips = before.trips or rows[i].over_body
			before.own += rows[i].own
			before.clipped = before.clipped or not rows[i].men.is_empty()
		out.merge(before)
		print("TACKLE ", JSON.stringify(out))
		return
	var by: Man = s.crowd.men[who]
	var sums := {"body": 0.0, "near": 0, "two": 0, "round": 0, "hands": 0, "force": 0.0, "out": 0.0, "tied": false, "all": 0.0}
	var air := false
	var seen := false
	for i in range(from, rows.size()):
		for id: int in rows[i].men:
			sums.all += rows[i].men[id].body
		sums.force = maxf(sums.force, rows[i].force)
		sums.out = maxf(sums.out, rows[i].out)
		sums.tied = sums.tied or rows[i].tied
		if not rows[i].men.has(who):
			continue
		var m: Dictionary = rows[i].men[who]
		if not seen:
			seen = true
			air = m.flies
		sums.body += m.body
		sums.near += int(m.gap < 0.02)
		sums.two += int(m.hands == 2)
		sums.round += int(m.hands == 2 and m.span >= 120.0)
		sums.hands = maxi(sums.hands, m.hands)
	out.merge({"by": by.place, "tackling": roundi(by.rating("Tackling", 55.0)), "breaks": roundi(last.rating("Break tackle", 60.0)), "time": snappedf(s.time - rows[from].time, 0.01), "body": roundi(sums.body), "all": roundi(sums.all),
		"near": snappedf(sums.near / 60.0, 0.01), "two": snappedf(sums.two / 60.0, 0.01), "round": snappedf(sums.round / 60.0, 0.01), "hands": sums.hands, "air": air, "tied": sums.tied, "many": work.size(),
		"far": snappedf(flat(by.middle - last.middle).length(), 0.01), "force": snappedf(sums.force, 0.01), "reach": snappedf(sums.out, 0.01), "ran": snappedf(fast, 0.1) if stuck > 0.0 else 0.0, "goes": snappedf(end.goes, 0.1), "after": snappedf(s.time - limp_at, 0.01)})
	out.merge(_loose(s, last, rows, from, limp_at))
	print("TACKLE ", JSON.stringify(out))


## How far his knees and hips are bent, in degrees, both legs together: a runner always has one leg bent.
func _bend(h: Man) -> Vector2:
	var sum := Vector2.ZERO
	var up := h.chest() - h.hips()
	for i in 2:
		var thigh := h.x[11 + i] - h.x[9 + i]
		sum += Vector2(rad_to_deg(thigh.angle_to(h.x[13 + i] - h.x[11 + i])), rad_to_deg(thigh.angle_to(-up)))
	return sum * 0.5


## When a part of him turns fastest, in seconds, from where it starts to where it ends: between half a second before he lands and a quarter after.
func _peak(rows: Array, landed: float, one: int, two: int) -> float:
	var best := 0.0
	var at := landed
	for i in range(2, rows.size() - 2):
		if rows[i].time < landed - 0.5 or rows[i].time > landed + 0.25:
			continue
		var fast: float = (rows[i - 2].x[two] - rows[i - 2].x[one]).angle_to(rows[i + 2].x[two] - rows[i + 2].x[one])
		if fast > best:
			best = fast
			at = rows[i].time
	return at


## What makes a fall loose and not stiff: how far his legs give before he lands, how long after his trunk his head, hands and feet follow,
## and how long he still moves once he lies. Plays on for a second.
func _loose(s: Snap, h: Man, rows: Array, from: int, limp_at: float) -> Dictionary:
	var knee := 0.0
	var hip := 0.0
	var both := 0.0
	for i in range(maxi(rows.size() - 12, 0), rows.size()):
		knee = maxf(knee, rows[i].bend.x)
		hip = maxf(hip, rows[i].bend.y)
		both = maxf(both, minf(rows[i].bend.x, rows[i].bend.y))
	var falls := 0.0
	for i in range(from, rows.size()):
		if rows[i].time >= limp_at - 0.1:
			falls = maxf(falls, minf(rows[i].bend.x, rows[i].bend.y))
	# The same while he still ran free, to see that running alone doesn't reach it.
	var ran := 0.0
	for i in range(maxi(from - 30, 0), from):
		ran = maxf(ran, minf(rows[i].bend.x, rows[i].bend.y))
	var landed := s.time
	var moves := 0.0
	while s.time < landed + 1.0:
		s.step()
		rows.append({"time": s.time, "x": h.x.duplicate()})
		var fast := 0.0
		for p in h.v.size():
			fast += h.v[p].length() / h.v.size()
		if fast > 0.5 and moves >= s.time - landed - 0.05:
			moves = s.time - landed
	var late := []
	var trunk := (_peak(rows, landed, 9, 3) + _peak(rows, landed, 10, 4)) * 0.5
	for two: Vector2i in [Vector2i(1, 2), Vector2i(5, 7), Vector2i(6, 8), Vector2i(11, 13), Vector2i(12, 14)]:
		late.append(snappedf(_peak(rows, landed, two.x, two.y) - trunk, 0.01))
	return {"knee": roundi(knee), "hip": roundi(hip), "bends": roundi(both), "falls": roundi(falls), "free": roundi(ran), "late": late, "moves": snappedf(moves, 0.01)}


func _row(s: Snap, h: Man) -> Dictionary:
	var row := {"time": s.time, "tilt": tilt(h), "men": {}, "force": 0.0, "out": 0.0, "tied": h.tied[0] or h.tied[1], "goes": flat(h.speed).length(), "over_body": false, "own": 0.0, "bend": _bend(h), "x": h.x.duplicate()}
	for m: Man in s.crowd.men:
		if m == h or m.middle.distance_to(h.middle) > 3.0:
			continue
		var key := mini(m.id, h.id) * 100 + maxi(m.id, h.id)
		var push: float = s.crowd.pushes.get(key, 0.0)
		if m.limp and push > 0.0:
			row.over_body = true
		if m.team > 1 or m.team == h.team:
			row.own += push
			continue
		var hands := 0
		for hold in s.crowd.holds:
			if hold.man == m and hold.on == h:
				hands += 1
				row.force = maxf(row.force, hold.real / maxf(hold.most, 1.0))
				var part := h.x[Man.PARTS[hold.part * 2]].lerp(h.x[Man.PARTS[hold.part * 2 + 1]], hold.at)
				row.out = maxf(row.out, m.x[7 + hold.hand].distance_to(part) - BseCrowd.skin_of(h, hold.part) - 0.06)
		if hands == 0 and push < 0.5:
			continue
		row.men[m.id] = {"hands": hands, "push": push, "body": s.crowd.bodies.get(key, 0.0), "gap": Snap._body_gap(m, h), "span": rad_to_deg(flat(m.x[7] - h.middle).angle_to(flat(m.x[8] - h.middle))), "flies": m.flies >= 0.0}
	return row
