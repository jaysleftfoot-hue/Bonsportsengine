extends "res://tests/test_base.gd"
## Losing his feet and getting up again, as it is drawn in a live game: he ends up lying on the ice, never through it, gets
## up without a jump, and stands when the game lets him skate again.
## Godot --headless --path . --fixed-fps 60 --script res://tests/fall_tests.gd -- [seed]

const WAYS: Array[String] = ["from the front", "from behind", "from the side", "tripped"]

var _view: LiveMatch3D
var _heads := {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var league := _new_league(1)
	var rng := RandomNumberGenerator.new()
	var args := OS.get_cmdline_user_args()
	rng.seed = int(args[0]) if args.size() > 0 else 53
	_view = LiveMatch3D.new()
	_view.is_test = true
	_view.setup(league.teams[10], league.teams[11], league.rules, rng)
	root.add_child(_view)
	await process_frame
	for way in WAYS:
		await _test_fall(way)
	await _test_cut_short()
	await _test_fast()
	_finish()


## Somebody skating with the puck, away from the boards.
func _someone() -> LiveGame.Man:
	var live := _view.sim.live
	_view._speed = 16
	var from := live.clock + 3.0
	for i in 6000:
		await process_frame
		var man := live.owner
		if live.phase == LiveGame.Phase.PLAY and live.clock > from and man and man.role != "G" and man.down <= 0.0 and man.vel.length() > 2.0 and absf(man.pos.y) < 9.0 and absf(man.pos.x) < 22.0:
			_view._speed = 1
			for j in 10:
				await process_frame
			return man
	return null


func _put_down(man: LiveGame.Man, way: String) -> void:
	var live := _view.sim.live
	var push := Vector2.ZERO
	match way:
		"from the front": push = -man.facing * 4.5
		"from behind": push = man.facing * 4.5
		"from the side": push = man.facing.orthogonal() * 4.5
	man.knock += push
	man.vel += push
	live.pens._fall(live, man, live.sides[1 - man.side].on[0])


## Where some parts of him are, on him, as drawn: [head, hips, hands, elbows, knees].
func _spots(figure: SkaterFigure) -> Array[Vector3]:
	var skeleton := figure._skeleton
	var spots: Array[Vector3] = []
	for bone: String in ["head", "pelvis", "hand_L", "hand_R", "forearm_L", "forearm_R", "shin_L", "shin_R"]:
		spots.append(skeleton.get_bone_global_pose(skeleton.find_bone(bone)).origin)
	return spots


## How his legs are bent, each in degrees: which way the knee points off straight ahead (out is more), how far the thigh is out
## to the side, how far the knee folds, how far the foot is turned on the shin, and how far the knee is from a clean hinge.
func _legs(figure: SkaterFigure) -> Array:
	var sk := figure._skeleton
	var out: Array = []
	var p := sk.find_bone("pelvis")
	var turn := sk.get_bone_global_pose(p).basis.orthonormalized() * sk.get_bone_global_rest(p).basis.orthonormalized().inverse()
	for leg in figure._footing.legs:
		var hip := sk.get_bone_global_pose(leg[0])
		var knee := sk.get_bone_global_pose(leg[1])
		var foot := sk.get_bone_global_pose(leg[2])
		var side := signf(sk.get_bone_global_rest(leg[0]).origin.x)
		var line := (foot.origin - hip.origin).normalized()
		var across := turn * Vector3.RIGHT
		var ahead := line.cross(across).normalized()
		var outside := across.slide(line).normalized() * side
		var way := (knee.origin - hip.origin).slide(line)
		var points := rad_to_deg(atan2(way.dot(outside), way.dot(ahead))) if way.length() > 0.03 else 0.0
		var thigh := (knee.origin - hip.origin).normalized()
		var fold := rad_to_deg(thigh.angle_to((foot.origin - knee.origin).normalized()))
		var bent := (sk.get_bone_rest(leg[1]).basis.orthonormalized().inverse() * (hip.basis.orthonormalized().inverse() * knee.basis.orthonormalized())).get_rotation_quaternion()
		var crook := rad_to_deg(2.0 * asin(clampf(Vector2(bent.y, bent.z).length(), 0.0, 1.0)))
		var ankle := (sk.get_bone_rest(leg[2]).basis.orthonormalized().inverse() * (knee.basis.orthonormalized().inverse() * foot.basis.orthonormalized())).get_rotation_quaternion()
		out.append({"knee": points, "side": rad_to_deg(asin(clampf(thigh.dot(across) * side, -1.0, 1.0))), "fold": fold, "ankle": rad_to_deg(ankle.get_angle()) if ankle.w >= 0 else 360.0 - rad_to_deg(ankle.get_angle()), "crook": crook})
	return out


## `tries` is how often another one is taken if the one who fell is called off the ice before he lies there: then there is nothing to see.
func _test_fall(way: String, tries := 3) -> void:
	var man: LiveGame.Man = await _someone()
	_check(man != null, "%s: somebody to knock over" % way)
	if man == null:
		return
	var figure: SkaterFigure = _view._figures[man.player.id]
	var drawn := {"spots": _spots(figure)}
	var worst := {"knee": 0.0, "in": 0.0, "side": 0.0, "fold": 0.0, "ankle": 0.0, "crook": 0.0}
	var note := func() -> void:
		drawn["spots"] = _spots(figure)
		if man.down <= 0.0:
			return
		for leg: Dictionary in _legs(figure):
			for what: String in leg:
				worst[what] = maxf(worst[what], leg[what])
			worst["in"] = maxf(worst["in"], -float(leg["knee"]))
	figure.posed.connect(note)
	_put_down(man, way)
	var lowest := INF
	var lying := INF
	var furthest := 0.0
	var limbs := 0.0
	var bent := INF
	var before: Array[Vector3] = []
	var was := _view.sim.live.clock
	var ends := man.down_for
	var stood := 0.0
	var fell := false
	while _view.sim.live.clock < was + ends + 0.3 and not man.leaving:
		await process_frame
		var spots: Array[Vector3] = drawn["spots"]
		var passed := maxf(_view.get_process_delta_time(), 1.0 / 120.0)
		if not before.is_empty():
			for i in spots.size():
				var pace := spots[i].distance_to(before[i]) / passed
				if i < 2:
					furthest = maxf(furthest, pace)
				else:
					limbs = maxf(limbs, pace)
		before = spots.duplicate()
		for i in spots.size():
			if i < 4:
				lowest = minf(lowest, spots[i].y)
			else:
				bent = minf(bent, spots[i].y)
		if man.down > 0.0:
			fell = true
			if man.down > man.up_for and man.down < man.up_for + 0.1:
				lying = minf(lying, spots[0].y)
		else:
			stood = spots[0].y
	figure.posed.disconnect(note)
	if lying == INF and man.leaving and tries > 0:
		await _test_fall(way, tries - 1)
		return
	_check(fell and lying < 0.45, "%s: he ends up lying on the ice (his head %.2f m up)" % [way, lying])
	_check(lowest > -0.02 and bent > -0.12, "%s: and never through it (%.2f m, elbows and knees %.2f)" % [way, lowest, bent])
	_check(furthest < 10.0 and limbs < 20.0, "%s: down and up without a jump (at most %.1f m/s, arms and legs %.1f)" % [way, furthest, limbs])
	_check(worst["crook"] < 10.0 and worst["knee"] < 52.0 and worst["in"] < 25.0 and worst["side"] < 52.0 and worst["fold"] < 160.0 and worst["ankle"] < 45.0,
			"%s: his legs bend as legs do (knee %.0f out, %.0f in, %.0f off its hinge, folds %.0f, thigh %.0f out, ankle %.0f degrees)" % [way, worst["knee"], worst["in"], worst["crook"], worst["fold"], worst["side"], worst["ankle"]])
	_check(man.leaving or stood > 1.1, "%s: on his feet again when he may skate (his head %.2f m up)" % [way, stood])
	_check(man.leaving or (not figure.impact.is_down() and figure._fall_way == Vector2.ZERO), "%s: and it is over" % way)


## A whistle or a new faceoff can put him back on his feet in the middle of it.
func _test_cut_short() -> void:
	var man: LiveGame.Man = await _someone()
	if man == null:
		_check(false, "somebody to put back on his feet")
		return
	var figure: SkaterFigure = _view._figures[man.player.id]
	_put_down(man, "from behind")
	for i in 40:
		await process_frame
	man.down = 0.0
	for i in 90:
		await process_frame
	_check(not figure.impact.is_down() and figure.impact.lets_go() < 0.01 and figure._fall_way == Vector2.ZERO, "put back on his feet halfway, he stands")


## At 16x a whole fall is a few frames.
func _test_fast() -> void:
	var man: LiveGame.Man = await _someone()
	if man == null:
		_check(false, "somebody to knock over at 16x")
		return
	var figure: SkaterFigure = _view._figures[man.player.id]
	_put_down(man, "from the side")
	_view._speed = 16
	var until := _view.sim.live.clock + 4.0
	while _view.sim.live.clock < until:
		await process_frame
	_check(not figure.impact.is_down() and figure._fall_way == Vector2.ZERO, "at 16x he is up again too")
