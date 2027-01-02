extends SceneTree
## The same throw by the same man in every style, next to today's. After "--":
## table [ways=a,b] [holds=a,b]        measures them, no window needed
## sheet=<folder> [ways=a,b] [holds=a]  pictures of six moments from the side, from behind and from the front
## film [ways=a,b]                      each one beside today's throw: run with --write-movie x.avi --fixed-fps 30
## who                                  how every quarterback of the pros and the colleges throws, no window needed
## real=<plays> [skip=n] [whole] [ways=mix]  real plays with everybody on the field, each man his own way or all ways in turn
## hands=<folder> [ways=a,b]            the throwing hand up close, three moments from three sides
## look=<jpg> ways=<name> at=<seconds> [from=side|back|front|left]   one picture from close up

const LOOSE := 2.60
const ENDS := 1.1


## A pass with nobody near him, thrown when the test says so.
class Stage extends GridPlay:
	var when := LOOSE
	var moves := Vector3.ZERO
	var hurry := false
	var far := 18.0
	var track: Array = []

	func clear_out() -> void:
		for man: GridBody in crowd.men:
			if man.place != "QB" and man.place != "C" and man.team < 2:
				man.stand_at(man.middle * Vector3(0, 0, 1.0) + Vector3(70.0 + man.id, 0, 0), 0.0)
		# His man stands still downfield, a little to the left.
		for man: GridBody in crowd.men:
			if man.place == "WR":
				man.stand_at(Vector3(far, 0, -3.0), -PI / 2)
				target = man
				break

	func _route(man: GridBody) -> void:
		man.want = Vector3.ZERO

	func _quarterback(qb: GridBody, hb: GridBody) -> void:
		var first := _wind
		super(qb, hb)
		if ball.holder != qb or _threw >= 0.0:
			return
		if first < 0.0 and time >= when - 0.45 and _wind < 0.0:
			_wind = time + (0.10 if hurry else 0.45)
		if moves != Vector3.ZERO and (_wind < 0.0 or time < _wind) and time > 0.9:
			qb.want = moves
			qb.face = atan2(moves.x, moves.z)

	func _still() -> Array:
		var made := super()
		var qb := man_at("QB")
		track.append({"time": time, "x": qb.x.duplicate(), "plant": qb.plant.duplicate(), "facing": qb.facing, "ball": ball.at, "turn": ball.turn, "held": ball.holder == qb, "middle": qb.middle, "limp": qb.limp, "threw": _threw, "wind": _wind, "to": _to_him, "speed": qb.speed, "how": ball.how, "outs": [ball.outside(qb.x[2]), ball.outside(qb.x[1]), ball.outside(qb.x[0])]})
		return made


var _game: GridGame
var _call := {}


func stage(way: String, hold := "") -> Stage:
	var play := Stage.new(5, _call.duplicate(), 40)
	play.throws.forced = way if way != "" else ""
	play.throws.hold = hold if hold != "" else "shoulder"
	match way:
		"on the run right": play.moves = Vector3(1.2, 0, 4.2)
		"on the run left": play.moves = Vector3(1.0, 0, -4.0)
		"off the back foot": play.hurry = true
		"touch": play.far = 38.0
	play.clear_out()
	while play.time < 7.0 and (play._threw < 0.0 or play.time < play._threw + ENDS):
		play.step()
		play.film.append(play._still())
	return play


func setup() -> World:
	var w := World.make(Sport.FOOTBALL, false, "", 11)
	_game = GridGame.new(w, w.games[3], true)
	_game.rng.seed = 5
	while _call.is_empty():
		var now := {"what": "play", "side": _game.side, "spot": 40, "down": 2, "need": 7, "quarter": 1, "clock": 2400.0, "extra": 0, "score": [7, 3], "behind": 4, "used": 5.0}
		now["card"] = Playbook.call_play(_game.rng, _game.books[_game.side], _game._decks[_game.side], 1.0, 2, 7, 0.0, 0.0)
		now["run"] = now["card"]["kind"] in Playbook.RUNS
		if not now["run"] and now["card"]["kind"] != "action":
			_call = GridPlay.plan(now, _game, null, _game.rng)
	return w


# --- Numbers ---

static func bend(p: PackedVector3Array, i: int) -> float:
	return 180.0 - rad_to_deg((p[5 + i] - p[3 + i]).angle_to(p[7 + i] - p[5 + i]))


static func spread(p: PackedVector3Array, i: int) -> float:
	return rad_to_deg((p[3 + i] - p[5 + i]).angle_to(p[7 + i] - p[5 + i]))


static func to_line(at: Vector3, a: Vector3, b: Vector3) -> float:
	var on := Geometry3D.get_closest_point_to_segment(at, a, b)
	return at.distance_to(on)


func numbers(play: Stage) -> Dictionary:
	var t := play.track
	var z := 0
	while z < t.size() and t[z]["threw"] < 0.0: z += 1
	if z >= t.size():
		return {}
	var qb := play.man_at("QB")
	var size := qb.size
	var to: Vector3 = t[z]["to"]
	var right := to.cross(Vector3.UP)
	var n := {"release": t[z]["time"] - t[z]["wind"]}
	var was: Dictionary = t[z - 1]
	var p: PackedVector3Array = was["x"]
	var out: Vector3 = was["ball"] - p[4]
	n["high"] = was["ball"].y / (size * 1.93)
	n["aside"] = out.dot(right)
	n["ahead"] = out.dot(to)
	n["slot"] = rad_to_deg(atan2((p[8] - p[4]).y, (p[8] - p[4]).dot(right)))
	n["tilt"] = rad_to_deg(atan2(-(p[1] - p[0]).dot(right), (p[1] - p[0]).y))
	n["head"] = 9.0; n["body"] = 9.0; n["tight"] = 180.0; n["open"] = 0.0; n["behind"] = -90.0; n["layback"] = 0.0
	n["fast"] = 0.0; n["jump"] = 0.0; n["slide"] = 0.0; n["knee"] = 180.0; n["arm_head"] = 9.0; n["twist"] = 0.0
	n["front"] = -9.0
	for k in range(maxi(z - 42, 3), mini(z + 42, t.size() - 1)):
		var now: Dictionary = t[k]
		var x: PackedVector3Array = now["x"]
		var then: PackedVector3Array = t[k - 1]["x"]
		var older: PackedVector3Array = t[k - 2]["x"]
		var since := (k - z) / 60.0
		if now["held"]:
			if now["outs"][0] - GridSnap.HELMET < n["head"]:
				n["head"] = now["outs"][0] - GridSnap.HELMET
				n["head_when"] = since
			var deep: float = 9.0
			for j in 5: deep = minf(deep, ball_out(now, x[1].lerp(x[0], j / 4.0)))
			if deep - 0.125 * size < n["body"]:
				n["body"] = deep - 0.125 * size
				n["body_when"] = since
		for i in 2:
			for j in 4:
				n["arm_head"] = minf(n["arm_head"], x[5 + i].lerp(x[7 + i], j / 3.0).distance_to(x[2]) - GridSnap.HELMET - 0.045)
		var a := spread(x, 1)
		n["tight"] = minf(n["tight"], a)
		n["open"] = maxf(n["open"], maxf(a, spread(x, 0)))
		for i in 2: n["knee"] = minf(n["knee"], rad_to_deg((x[9 + i] - x[11 + i]).angle_to(x[13 + i] - x[11 + i])))
		# The elbow behind the plane of his chest, and how far the forearm lies back of the line of the trunk.
		var f: Basis = now["facing"]
		var across := (x[4] - x[3]).normalized()
		var chest_up := ((x[3] + x[4]) * 0.5 - (x[9] + x[10]) * 0.5).slide(across).normalized()
		var chest := across.cross(chest_up) * -1.0
		if chest.dot(f.z) < 0.0: chest = -chest
		var arm := (x[6] - x[4]).normalized()
		n["behind"] = maxf(n["behind"], rad_to_deg(asin(clampf(-arm.dot(chest), -1, 1))))
		if since < 0.01 and since > -0.3 and arm.dot(across) > 0.3:
			var fore := (x[8] - x[6]).slide(arm).normalized()
			n["layback"] = maxf(n["layback"], rad_to_deg(atan2(-fore.dot(chest.slide(arm).normalized()), fore.dot(chest_up.slide(arm).normalized()))))
		n["twist"] = maxf(n["twist"], absf(rad_to_deg(Vector2((x[3] - x[4]).x, (x[3] - x[4]).z).angle_to(Vector2((x[9] - x[10]).x, (x[9] - x[10]).z)))))
		var mid: Vector3 = (x[9] + x[10]) * 0.5
		var mid_then: Vector3 = (then[9] + then[10]) * 0.5
		if absf(since) < 0.06:
			n["fast"] = maxf(n["fast"], ((x[8] - mid) - (then[8] - mid_then)).length() * 60.0)
		for j in [2, 3, 4, 5, 6, 7, 8, 11, 12, 13, 14]:
			var hop: float = ((x[j] - then[j]) - (then[j] - older[j])).length() * 60.0
			if hop > n["jump"]:
				n["jump"] = hop
				n["jumps"] = "%s %.2f" % [["back", "breast", "head", "sho L", "sho R", "elb L", "elb R", "hand L", "hand R", "hip L", "hip R", "knee L", "knee R", "foot L", "foot R"][j], since]
		# How far a foot that stands on the ground goes along it, all in all.
		for i in 2:
			var went := Vector2(x[13 + i].x - then[13 + i].x, x[13 + i].z - then[13 + i].z).length()
			if x[13 + i].y < 0.105 and then[13 + i].y < 0.105:
				n["slide"] += went
				if went > n.get("glides", 0.0):
					n["glides"] = went
					n["glide"] = "%s %.2f" % ["LR"[i], since]
		if n["front"] < -8.0 and since > -0.45 and x[13].y < 0.125 and (x[13] - x[14]).dot(to) > 0.25 * size and (x[13] - then[13]).length() * 60.0 < 1.2:
			n["front"] = since
	var end: Dictionary = t[-1]
	n["fell"] = end["limp"] or (end["x"] as PackedVector3Array)[9].y < 0.6
	var e: PackedVector3Array = end["x"]
	var feet: Vector3 = (e[13] + e[14]) * 0.5
	n["off"] = Vector2(end["middle"].x - feet.x, end["middle"].z - feet.z).length()
	# What turns first: the moment hips and shoulders turn fastest, and the forearm.
	var most := [0.0, 0.0, 0.0]
	var at := [0.0, 0.0, 0.0]
	for k in range(maxi(z - 24, 1), mini(z + 8, t.size())):
		var x: PackedVector3Array = t[k]["x"]
		var then: PackedVector3Array = t[k - 1]["x"]
		for j in 3:
			var line := func(q: PackedVector3Array) -> Vector3: return (q[9] - q[10]).slide(Vector3.UP) if j == 0 else (q[3] - q[4]).slide(Vector3.UP) if j == 1 else q[8] - q[6]
			var by: float = line.call(x).angle_to(line.call(then))
			if by > most[j] and (j < 2 or k > z - 15):
				most[j] = by
				at[j] = (k - z) / 60.0
	n["order"] = at
	return n


## Which way the quarterbacks of a whole league throw, and whether it is the same when it is worked out again and after a summer.
func who() -> void:
	for college: bool in [false, true]:
		var w := World.make(Sport.FOOTBALL, college, "", 11)
		var ways := {}
		var all := 0
		var same := 0
		var later := 0
		for club in w.clubs:
			var first := true
			for man in club.men:
				if man.place != "QB":
					continue
				var his := GridThrows.of(man)
				all += 1
				if first:
					print("WHO %s %s, %s, %d in, %d lb: %s / %s" % [man.first, man.last, club.name, man.height, man.weight, his.way, his.hold])
				first = false
				for part: String in [his.way, "holds " + his.hold]:
					ways[part] = ways.get(part, 0) + 1
				var again := GridThrows.of(man)
				same += int(again.way == his.way and again.hold == his.hold)
				var power: float = man.ratings["Throw power"]
				man.ratings["Throw power"] = power + 3
				later += int(GridThrows.of(man).way == his.way)
				man.ratings["Throw power"] = power
		print("WHO college %s: %d quarterbacks, %d the same again, %d the same with 3 more throw power, %s" % [college, all, same, later, ways])


## Real plays with everybody on the field: how it ends, how he stands afterwards, and how fast he moves when he winds up.
func real(count: int, way: String, hold: String, whole: bool, skip: int) -> void:
	var w := World.make(Sport.FOOTBALL, false, "", 11)
	var g := GridGame.new(w, w.games[3], true)
	g.rng.seed = 77
	var sum := {"passes": 0, "down": 0, "pushed": 0, "down alone": 0, "fast": 0, "time": 0.0}
	var ways := {}
	var tells := ""
	var k := 0
	while k < count:
		var now := {"what": "play", "side": g.side, "spot": 40, "down": 2, "need": 7, "quarter": 1, "clock": 2400.0, "extra": 0, "score": [7, 3], "behind": 4, "used": 5.0}
		now["card"] = Playbook.call_play(g.rng, g.books[g.side], g._decks[g.side], 1.0, 2, 7, 0.0, 0.0)
		now["run"] = now["card"]["kind"] in Playbook.RUNS
		if now["run"]:
			continue
		k += 1
		var call := GridPlay.plan(now, g, null, g.rng)
		if k <= skip:
			continue
		var play := GridPlay.new(k, call, 40)
		if way == "mix":
			# Another man's way every time.
			play.throws.way = GridThrows.WAYS.keys()[k % GridThrows.WAYS.size()]
			play.throws.hold = GridThrows.HOLDS.keys()[k % GridThrows.HOLDS.size()]
		elif way != "":
			play.throws.forced = way
			play.throws.hold = hold
		var thrown_at := -1.0
		var low := 9.0
		var push := 0.0
		var quick := 0.0
		var near := 0.0
		var far := 0.0
		var qb := play.man_at("QB")
		while play.over < 0.0 and play.time < 12.0 and (whole or thrown_at < 0.0 or play.time < thrown_at + 1.3):
			play.step()
			if play._wind > 0.0 and play.time < play._wind + 0.02:
				quick = qb.speed.length()
				far = (play._lead(qb, play.target)["to"] as Vector3).distance_to(qb.middle) if play.target else 0.0
				near = 99.0
				for man in play.crowd.men:
					if man.team == 1 and not man.limp: near = minf(near, man.middle.distance_to(qb.middle))
			if play._threw >= 0.0 and thrown_at < 0.0: thrown_at = play.time
			if play._wind > 0.0 and play.time > play._wind: push += play._shoved(qb)
			if thrown_at >= 0.0 and play.time < thrown_at + 1.2: low = minf(low, qb.x[0].y / qb.size)
		if thrown_at < 0.0: continue
		sum["passes"] += 1
		sum["time"] += thrown_at
		if play.throws.now != "": ways[play.throws.now] = ways.get(play.throws.now, 0) + 1
		if quick > 1.5: sum["fast"] += 1
		if push > 0.5: sum["pushed"] += 1
		if low < 0.75:
			sum["down"] += 1
			if push <= 0.5: sum["down alone"] += 1
		print("PLAY %d thrown %.2f moving %.1f nearest %.1f ball goes %.0f m low %.2f push %.2f %s / %s ends %s %.1f" % [k, thrown_at, quick, near, far, low, push, play.throws.now, play.throws.hold, play.result, play._furthest])
		tells += "%d:%.2f:%s:%.2f " % [k, thrown_at, play.result, play._furthest]
	print("REAL|", way, "|", sum, "|", ways)
	print("PLAYS|", tells.sha256_text().left(12), "|", tells.left(400))


static func ball_out(now: Dictionary, spot: Vector3) -> float:
	var own: Vector3 = (spot - now["ball"]) * (now["turn"] as Basis)
	var on := Vector3(own.x / BseOval.WIDE, own.y / BseOval.LONG, own.z / BseOval.WIDE)
	var far := on.length()
	return far * (far - 1.0) / maxf(Vector3(on.x / BseOval.WIDE, on.y / BseOval.LONG, on.z / BseOval.WIDE).length(), 0.001)


const HEADS := ["release s", "ball high", "ball aside", "ball ahead", "slot", "trunk tilt", "hand m/s", "elbow least", "elbow most", "elbow behind", "lay-back", "hip-shoulder", "knee least", "front foot", "hips/sho/arm", "ball-helmet", "ball-trunk", "arm-helmet", "foot slide", "jump m/s", "where", "off feet", "fell"]


func tell(name: String, n: Dictionary) -> void:
	if n.is_empty():
		print("ROW|%s|never thrown" % name)
		return
	print("ROW|%s|%.2f|%.2f|%.2f|%.2f|%.0f|%.0f|%.1f|%.0f|%.0f|%.0f|%.0f|%.0f|%.0f|%.2f|%.2f %.2f %.2f|%.0f at %.2f|%.0f at %.2f|%.0f|%.0f %s|%.1f|%s|%.2f|%s" % [name, n["release"], n["high"], n["aside"], n["ahead"], n["slot"], n["tilt"], n["fast"], n["tight"], n["open"], n["behind"], n["layback"], n["twist"], n["knee"], n["front"], n["order"][0], n["order"][1], n["order"][2], n["head"] * 1000, n["head_when"], n["body"] * 1000, n["body_when"], n["arm_head"] * 1000, n["slide"] * 1000, n.get("glide", ""), n["jump"], n["jumps"], n["off"], "YES" if n["fell"] else "no"])


# --- Pictures ---

## The crew with nobody but the quarterback and the ball.
class Alone extends GridCrew:
	func bring(play: GridPlay, side: int) -> void:
		snap = play
		for k in men.size():
			men[k] = null
		for man: GridironFigure in _kept.values():
			man.visible = false
		men[6] = prepare(play.people[6], side, "QB")
		men[6].visible = true
		ball.visible = true

	func draw(share: float, delta: float) -> void:
		ball.transform = _ball_then.interpolate_with(_ball_now(), share)
		var body := snap.crowd.men[6]
		var p := PackedVector3Array()
		for i in BseAthlete.POINTS:
			p.append(_then[6][i].lerp(body.x[i], share))
		_hands(men[6].wearer, body, p, ball.transform.origin)
		men[6].wearer.lay(p, body.limp, delta)
		men[6].hang(delta, body.speed)


## A place of its own with one quarterback in it and as many cameras as one wants.
class Booth extends RefCounted:
	var crew: Alone
	var play: Stage
	var views: Array[SubViewport] = []
	var eyes: Array[Camera3D] = []
	var released := 0.0
	var spot := Vector3.ZERO
	var follows := true

	func _init(on: Node, w: World, game: GridGame, sizes: Array) -> void:
		for size: Vector2i in sizes:
			var view := SubViewport.new()
			view.size = size
			view.msaa_3d = Viewport.MSAA_4X
			view.mesh_lod_threshold = 0.5
			view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			if views.is_empty(): view.own_world_3d = true
			on.add_child(view)
			if not views.is_empty(): view.world_3d = views[0].find_world_3d()
			views.append(view)
			var eye := Camera3D.new()
			eye.fov = 22.0
			view.add_child(eye)
			eyes.append(eye)
		var air := WorldEnvironment.new()
		air.environment = Environment.new()
		air.environment.background_mode = Environment.BG_COLOR
		air.environment.background_color = Color(0.60, 0.66, 0.70)
		air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		air.environment.ambient_light_color = Color(0.85, 0.9, 1.0)
		air.environment.ambient_light_energy = 0.55
		air.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		views[0].add_child(air)
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-48, 40, 0)
		sun.light_energy = 1.15
		sun.shadow_enabled = true
		sun.directional_shadow_max_distance = 20.0
		views[0].add_child(sun)
		var grass := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(120, 120)
		grass.mesh = plane
		grass.material_override = Build.paint(Color(0.25, 0.38, 0.20), 1.0)
		views[0].add_child(grass)
		for k in range(-20, 10):
			var line := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(0.10, 0.004, 40)
			line.mesh = box
			line.material_override = Build.paint(Color(0.86, 0.88, 0.86), 1.0)
			line.position.x = k * 0.9144
			if k % 5 == 0: views[0].add_child(line)
		crew = Alone.new(game.clubs[0], game.clubs[1])
		views[0].add_child(crew)

	var looks_on := Vector3.ZERO

	func puts(play_: Stage) -> void:
		play = play_
		crew.bring(play, 1)
		released = play._threw + 1.0
		at(-1.3, 0.0)

	## Time from the moment the ball leaves. The film began a second before the snap.
	func at(t: float, delta: float) -> void:
		crew.show_at(released + t, delta)
		var body := play.crowd.men[6]
		spot = Vector3((body.x[9].x + body.x[10].x) * 0.5, 0.0, (body.x[9].z + body.x[10].z) * 0.5)

	func look(k: int, from: String, far := 6.2, high := 1.02) -> void:
		var yaw := atan2(play._to_him.x, play._to_him.z)
		var way := Basis(Vector3.UP, yaw) * ({"side": Vector3(-1, 0.06, 0.10), "back": Vector3(-0.15, 0.10, -1), "front": Vector3(-0.35, 0.06, 1), "left": Vector3(1, 0.06, 0.1)}[from] as Vector3).normalized()
		var on := spot + Vector3(0, high, 0)
		if from in ["side", "left"]: on += Basis(Vector3.UP, yaw) * Vector3(0, 0, 0.12)
		looks_on = on
		eyes[k].look_at_from_position(on + way * far, on)


const MOMENTS: Array[float] = [-0.62, -0.30, -0.12, 0.0, 0.10, 0.34]
## For how he waits with it.
const WAITS: Array[float] = [-1.15, -0.90, -0.70, -0.50, -0.38, -0.25]


func _initialize() -> void:
	var o := {}
	for word in OS.get_cmdline_user_args():
		o[word.get_slice("=", 0)] = word.get_slice("=", 1)
	var w := setup()
	var ways: Array = (o["ways"] as String).replace("_", " ").split(",", false) if o.has("ways") else [GridThrows.TODAY]
	var holds: Array = (o["holds"] as String).replace("_", " ").split(",", false) if o.has("holds") else []
	if o.has("who"):
		who()
		quit()
		return
	if o.has("real"):
		real(int(o["real"]), ways[0] if o.has("ways") else "", holds[0] if holds else "shoulder", o.has("whole"), int(o.get("skip", "0")))
		quit()
		return
	if o.has("table"):
		print("ROW|way|" + "|".join(HEADS))
		for way: String in ways:
			tell(way, numbers(stage(way, o.get("hold", ""))))
		for hold: String in holds:
			tell("hold " + hold, numbers(stage(ways[0], hold)))
		quit()
		return
	Look.make(Sport.FOOTBALL, false, w.user)
	if o.has("sheet"):
		await sheets(w, o["sheet"], ways, holds, o)
	elif o.has("hands"):
		await hands(w, o["hands"], ways)
	elif o.has("look"):
		var booth := Booth.new(root, w, _game, [Vector2i(900, 900)])
		booth.puts(stage(ways[0], o.get("hold", "")))
		await process_frame
		var t := -0.9
		while t < float(o["at"]):
			t += 1.0 / 60
			booth.at(t, 1.0 / 60)
		booth.look(0, o.get("from", "side"), float(o.get("far", "3.0")), float(o.get("high", "1.6")))
		for k in 3: await process_frame
		booth.views[0].get_texture().get_image().save_jpg(o["look"], 0.93)
	elif o.has("film"):
		await film(w, ways, holds)
	quit()


## His throwing hand and arm up close, with the ball back, on its way up and just before it goes.
func hands(w: World, folder: String, ways: Array) -> void:
	var cell := Vector2i(480, 480)
	var booth := Booth.new(root, w, _game, [cell, cell, cell])
	for way: String in ways:
		booth.puts(stage(way, ""))
		await process_frame
		var sheet := Image.create_empty(cell.x * 3, cell.y * 3, false, Image.FORMAT_RGB8)
		var t := -1.3
		for m in 3:
			while t < [-0.30, -0.14, -0.04][m]:
				t += 1.0 / 60
				booth.at(t, 1.0 / 60)
			for k in 3:
				booth.look(k, ["side", "back", "front"][k], 2.6)
				var on: Vector3 = booth.play.ball.at - Vector3(0, 0.12, 0)
				booth.eyes[k].position += on - booth.looks_on
			for k in 3: await process_frame
			for k in 3:
				var shot := booth.views[k].get_texture().get_image()
				shot.convert(Image.FORMAT_RGB8)
				sheet.blit_rect(shot, Rect2i(Vector2i.ZERO, cell), Vector2i(cell.x * m, cell.y * k))
		sheet.save_jpg(folder + "/hand_" + way.replace(" ", "_") + ".jpg", 0.92)
		print("SHEET ", way)


func sheets(w: World, folder: String, ways: Array, holds: Array, o: Dictionary) -> void:
	var cell := Vector2i(330, 420)
	var booth := Booth.new(root, w, _game, [cell, cell, cell])
	var all: Array = []
	for way: String in ways: all.append([way, ""])
	for hold: String in holds: all.append([ways[0], hold])
	for one: Array in all:
		booth.puts(stage(one[0], one[1]))
		await process_frame
		var times := MOMENTS if one[1] == "" else WAITS
		var sheet := Image.create_empty(cell.x * MOMENTS.size(), cell.y * 3, false, Image.FORMAT_RGB8)
		var t := -1.3
		for m in MOMENTS.size():
			while t < times[m] - 0.001:
				t += 1.0 / 60
				booth.at(t, 1.0 / 60)
			for k in 3: booth.look(k, ["side", "back", "front"][k], 6.0)
			for k in 3: await process_frame
			for k in 3:
				var got := booth.views[k].get_texture().get_image()
				got.convert(Image.FORMAT_RGB8)
				sheet.blit_rect(got, Rect2i(Vector2i.ZERO, cell), Vector2i(m * cell.x, k * cell.y))
		sheet.save_jpg("%s/%s.jpg" % [folder, (one[0] if one[1] == "" else "hold " + one[1]).replace(" ", "_")], 0.9)
		print("SHEET ", one)


## Every way beside today's throw: from the side above, from behind below, once as fast as it is and once at a third of that.
func film(w: World, ways: Array, holds: Array) -> void:
	var size := Vector2i(640, 360)
	root.size = size * 2
	var booths: Array[Booth] = []
	var names: Array[Label] = []
	for side in 2:
		var booth := Booth.new(root, w, _game, [size, size])
		booths.append(booth)
		for k in 2:
			var shown := TextureRect.new()
			shown.texture = booth.views[k].get_texture()
			shown.position = Vector2(side * size.x, k * size.y)
			shown.size = size
			root.add_child(shown)
		var name := Label.new()
		name.position = Vector2(side * size.x + 14, 8)
		name.add_theme_font_size_override("font_size", 26)
		name.add_theme_color_override("font_color", Color.WHITE)
		name.add_theme_color_override("font_outline_color", Color.BLACK)
		name.add_theme_constant_override("outline_size", 8)
		root.add_child(name)
		names.append(name)
	booths[0].puts(stage(GridThrows.TODAY))
	var all: Array = []
	for way: String in ways: all.append([way, ""])
	for hold: String in holds: all.append(["", hold])
	for one: Array in all:
		booths[1].puts(stage(one[0] if one[0] != "" else GridThrows.TODAY, one[1]))
		names[1].text = (one[0] as String).capitalize() if one[1] == "" else "Holds it: " + one[1]
		for pace: float in [1.0, 0.33]:
			names[0].text = "Today's throw" + ("" if pace == 1.0 else "  (slow)")
			var t := -1.3 if pace == 1.0 or one[1] != "" else -0.56
			var ends := 0.95 if pace == 1.0 else 0.55
			for booth in booths:
				booth.at(t, 0.0)
			while t < ends:
				t += pace / 30.0
				for booth in booths:
					booth.at(t, pace / 30.0)
					booth.look(0, "side", 5.6, 1.08)
					booth.look(1, "back", 5.6, 1.08)
				await process_frame
		print("FILM ", one)
