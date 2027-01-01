extends SceneTree
## How bodies move in a live game, as they are drawn: feet, knees, stances, bumps, falls and hands on the ball. It isn't a test.
## godot --headless --path . --fixed-fps 60 --script res://tests/measure_body.gd -- [seconds] [seed] [home] [away]

const TICK := 1.0 / 60.0

var _seen := {}


## Runs after LiveBody and keeps where every bone is drawn.
class Spy extends SkeletonModifier3D:
	var world: Array[Transform3D] = []
	func _process_modification_with_delta(_delta: float) -> void:
		var skeleton := get_skeleton()
		world.resize(skeleton.get_bone_count())
		for i in skeleton.get_bone_count():
			world[i] = skeleton.global_transform * skeleton.get_bone_global_pose(i)


func _init() -> void:
	_run.call_deferred()


func _put(what: String, value: float) -> void:
	if not _seen.has(what):
		_seen[what] = PackedFloat32Array()
	_seen[what].append(value)


## Points under a shoe, each with the bones that carry it.
func _soles(figure: LiveFigure) -> Array:
	var out := []
	for side: String in ["_L", "_R"]:
		var points := []
		for name: String in figure._parts:
			if not (name.begins_with("sole") and name.ends_with(side)):
				continue
			var part: MeshInstance3D = figure._parts[name]
			var from := part.mesh.surface_get_arrays(0)
			var spots: PackedVector3Array = from[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = from[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = from[Mesh.ARRAY_WEIGHTS]
			var each := bones.size() / spots.size()
			var lowest := INF
			for spot in spots:
				lowest = minf(lowest, spot.y)
			var flat := []
			for i in spots.size():
				if spots[i].y < lowest + 0.006:
					flat.append(i)
			for k in range(0, flat.size(), maxi(1, flat.size() / 60)):
				var i: int = flat[k]
				var held := []
				for n in each:
					if weights[i * each + n] > 0.001:
						var bind := bones[i * each + n]
						held.append([figure.skeleton.find_bone(part.skin.get_bind_name(bind)), part.skin.get_bind_pose(bind) * spots[i], weights[i * each + n]])
				points.append(held)
			break
		out.append(points)
	return out


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var league := LeagueLoader.new().load_league(LeagueLoader.DEFAULT_PACK, 3)
	var fixture := Fixture.new()
	fixture.home = league.teams[int(args[2]) if args.size() > 2 else 3]
	fixture.away = league.teams[int(args[3]) if args.size() > 3 else 40]
	league.user_team = fixture.home
	for team: Team in [fixture.home, fixture.away]:
		team.set_order()
		team.rotation()
	var view := LiveView.new()
	view.league = league
	view.fixture = fixture
	view.game_seed = int(args[1]) if args.size() > 1 else 5
	view.replays = false
	root.add_child(view)
	while view._settles > 0 or view._cover:
		await process_frame
	var known := {}
	for tick in int(float(args[0]) * 60.0) if args.size() > 0 else 3600:
		await process_frame
		for man: LiveMan in view.sim.men:
			var figure: LiveFigure = view.figures.get(man.player.id)
			if figure == null or figure.pose == null or figure.sits > 0.0:
				continue
			if not known.has(figure.id):
				var new_spy := Spy.new()
				figure.skeleton.add_child(new_spy)
				figure.body.track = BseSmooth.new(figure.skeleton)
				figure.body.measures = BseJoints.new(figure.skeleton)
				known[figure.id] = {"spy": new_spy, "soles": _soles(figure), "was": [], "slid": [0.0, 0.0], "down": [0.0, 0.0], "kind": "", "knees": [[], []], "bumped": 0.0, "lean": 0.0}
				continue
			_look(view, man, figure, known[figure.id])
	var names := _seen.keys()
	names.sort()
	for name: String in names:
		var all: PackedFloat32Array = _seen[name]
		all.sort()
		var sum := 0.0
		for value in all:
			sum += value
		print("%-44s n %6d mean %7.2f | 5%% %7.2f half %7.2f 95%% %7.2f 99%% %7.2f most %7.2f" % [name, all.size(), sum / all.size(), all[int(all.size() * 0.05)], all[all.size() / 2], all[int(all.size() * 0.95)], all[int(all.size() * 0.99)], all[-1]])
	quit()


func _look(view: LiveView, man: LiveMan, figure: LiveFigure, one: Dictionary) -> void:
	var world: Array = one["spy"].world
	if world.is_empty():
		return
	var bones := figure.skeleton
	var at := func(name: String) -> Vector3: return world[bones.find_bone(name)].origin
	var falls: bool = "tumble" in figure and figure.get("tumble") > 0.0
	var fast := figure.pose.speed.length()
	var kind := "still" if fast < 0.3 else ("walk" if fast < 1.8 else ("run" if fast < 4.5 else "sprint"))
	if kind in ["walk", "run"] and absf(figure.pose.speed.normalized().dot(Vector2(sin(figure.hips), cos(figure.hips)))) < 0.5:
		kind = "side"
	# Feet.
	var now := []
	for i in 2:
		var spots := PackedVector3Array()
		var lowest := INF
		for held: Array in one["soles"][i]:
			var spot := Vector3.ZERO
			for by: Array in held:
				spot += (world[by[0]] * (by[1] as Vector3)) * float(by[2])
			spots.append(spot)
			lowest = minf(lowest, spot.y)
		now.append(spots)
		var stands := figure.feet[i].is_down and not figure.aloft and not falls
		if stands:
			_put("shoe above the floor, cm: " + kind, lowest * 100.0)
			_put("shoe more than 2 cm up, %: " + kind, 100.0 * float(lowest > 0.02))
		if stands and not one["was"].is_empty():
			var least := INF
			for k in spots.size():
				if spots[k].y < 0.015 and one["was"][i][k].y < 0.015:
					least = minf(least, Vector2(spots[k].x - one["was"][i][k].x, spots[k].z - one["was"][i][k].z).length())
			if least < INF:
				one["slid"][i] += least
				one["down"][i] += TICK
				one["kind"] = kind
		elif one["down"][i] > 0.05:
			_put("slide in a step, cm: " + str(one["kind"]), one["slid"][i] * 100.0)
			one["slid"][i] = 0.0
			one["down"][i] = 0.0
	one["was"] = now
	# Knees.
	var bent := 0.0
	for i in 2:
		var side: String = ["_L", "_R"][i]
		var knee: Vector3 = at.call("shin" + side)
		var angle := rad_to_deg((knee - (at.call("thigh" + side) as Vector3)).angle_to((at.call("foot" + side) as Vector3) - knee))
		bent += angle / 2.0
		var line: Array = one["knees"][i]
		line.append(angle)
		if line.size() > 3:
			line.pop_front()
		if line.size() == 3 and not falls:
			var jump := absf(line[2] - 2.0 * line[1] + line[0])
			_put("knee jerk, degrees: " + kind, jump)
			_put("knee pops above 15, % of all", 100.0 * float(jump > 15.0))
	var role := "with the ball" if figure.pose.has_ball else ("defence" if man.side != view.sim.attack else "off the ball")
	if role == "defence" and view.sim.holder and man.mark == view.sim.holder:
		role = "on the ball"
	if figure.pose.alert and kind == "still" and not falls and not figure.aloft:
		var apart := (at.call("foot_L") as Vector3) - (at.call("foot_R") as Vector3)
		apart.y = 0.0
		var wide: float = (at.call("upper_arm_L") as Vector3).distance_to(at.call("upper_arm_R"))
		_put("knees bent, standing, degrees: " + role, bent)
		_put("feet apart in shoulders, standing: " + role, apart.length() / wide)
		_put("knees apart for ankles, standing: " + role, ((at.call("shin_L") as Vector3) - (at.call("shin_R") as Vector3)).dot(apart.normalized()) / maxf(apart.length(), 0.05))
	# Bumps: how far the back is from where it was at the bump, in the half second after it.
	var up := ((at.call("neck") as Vector3) - (at.call("pelvis") as Vector3)).normalized()
	if one["bumped"] > 0.0:
		one["bumped"] -= TICK
		one["lean"] = maxf(one["lean"], rad_to_deg(up.angle_to(one["up"])))
		if one["bumped"] <= 0.0:
			_put("back turned after a bump, degrees", one["lean"])
	elif figure.pose.knock.length() > 1.0 and not falls and not figure.aloft:
		one["bumped"] = 0.5
		one["lean"] = 0.0
		one["up"] = up
	_put("on the floor, %", 100.0 * float(falls))
	# Hands.
	for i in 2:
		if figure.hand_ball[i] > 0.999 and figure.body.clear[i] < 1.0:
			var off := figure.body.palms[i].distance_to(figure.ball_at + figure.body.ball_off()) - Ball.RADIUS
			var what := "dribbles" if figure.pose.dribbles else ("holds" if man.act == LiveMan.Do.NOTHING else ("shoots" if man.act == LiveMan.Do.SHOOT else ("passes" if man.act == LiveMan.Do.PASS else "finishes")))
			_put("palm off the ball, cm: " + what, off * 100.0)
			_put("palm more than 3.5 cm off, %: " + what, 100.0 * float(off > 0.035))
			_put("palm more than 3.5 cm off, %: all", 100.0 * float(off > 0.035))
			_put("hand more than 20 cm late, %", 100.0 * float(figure.body.missed[i].length() > 0.2))
	var does := "free hands"
	if figure.pose.has_ball:
		does = "dribbles" if figure.pose.dribbles else "holds"
	for name: String in figure.body.jerks:
		_put("too abrupt, %%: %s, %s" % [name, does], 100.0 * float(figure.body.jerks[name] > BseSmooth.NAMES[name]))
	for name: String in figure.body.measured:
		var joint := name.trim_suffix("_L").trim_suffix("_R")
		var most: Vector2 = BseJoints.RANGES[joint]
		_put("joints too far, %", 100.0 * float(figure.body.measured[name] < most.x - 3.0 or figure.body.measured[name] > most.y + 3.0))
