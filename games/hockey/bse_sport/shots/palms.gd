extends SceneTree
## Which way the backs of his gloves face in a live game: godot --headless --path . -s res://bse_sport/shots/palms.gd -- [seconds]
## Real players hold the top hand over the stick, its back to the front and outside, and the lower hand under it, its palm to the front.

var _sums := {}

func _initialize() -> void:
	_go.call_deferred()

func _go() -> void:
	var args := OS.get_cmdline_user_args()
	var seconds := int(args[0]) if not args.is_empty() else 15
	if args.size() > 1:
		SkaterFigure.Arm.over_costs = float(args[1])
	var league := LeagueLoader.new().load_pack(LeagueLoader.DEFAULT_PACK, 9)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var view := LiveMatch3D.new()
	view.setup(league.teams[2], league.teams[11], league.rules, rng, league.sponsors)
	root.add_child(view)
	view.set_process(false)
	await process_frame
	for i in 400:
		view.sim.step()
	for figure: SkaterFigure in view._figures.values():
		figure.posed.connect(_look.bind(figure))
	for i in seconds * 30:
		view._process(1.0 / 30.0)
		await process_frame
	for name: String in _sums:
		var all: Array = _sums[name]
		var mean := Vector3.ZERO
		var wrong := 0
		for b: Vector3 in all:
			mean += b
			wrong += int(b.dot(Vector3(0.8, 0.3, 0.5)) < 0.0 if name == "top" else b.dot(Vector3(0.4, -0.3, 0.85)) > 0.35)
		print("PALM %s: the back of the hand faces (out %.2f, up %.2f, front %.2f) on average, the wrong way %.1f%% of %d" % [name, mean.x / all.size(), mean.y / all.size(), mean.z / all.size(), 100.0 * wrong / all.size(), all.size()])
	for list: PackedFloat32Array in [_bend, _tilt]:
		list.sort()
		print("PALM %s of the top wrist: half %d, 97 in 100 %d degrees" % ["bend" if list == _bend else "tilt", rad_to_deg(list[list.size() / 2]), rad_to_deg(list[list.size() * 97 / 100])])
	quit()

var _bend := PackedFloat32Array()
var _tilt := PackedFloat32Array()

func _look(figure: SkaterFigure) -> void:
	var foot := figure._footing
	if foot._time <= 0.0 or not figure.visible or figure.is_goalie() or figure.is_resting() or foot._apart < 1.0 or foot.let_go > 0.0:
		return
	var skeleton := figure._skeleton
	var chest := skeleton.get_bone_global_pose(foot._chest).origin
	var front: Vector3 = foot._front(skeleton)
	front.y = 0.0
	front = front.normalized()
	for limb: PackedInt32Array in [foot._top_arm, foot._arm]:
		var hand := skeleton.get_bone_global_pose(limb[2]).basis.orthonormalized()
		var out := Vector3.UP.cross(front)
		out *= signf(out.dot(skeleton.get_bone_global_pose(limb[0]).origin - chest))
		# The back of the hand: the way it faces on the model, where bone Y runs out of the wrist and Z towards the thumb.
		var back := hand.y.cross(hand.z) * (1.0 if limb == foot._top_arm else -1.0)
		if limb == foot._top_arm:
			var fore := (skeleton.get_bone_global_pose(limb[2]).origin - skeleton.get_bone_global_pose(limb[1]).origin).normalized()
			_bend.append(absf(atan2(fore.dot(hand.y.cross(hand.z)), fore.dot(hand.y))))
			_tilt.append(absf(asin(clampf(fore.dot(hand.z), -1, 1))))
		var right := out if limb == foot._top_arm else -out
		if front.cross(Vector3.UP).dot(right) < 0.0:
			back = -back
		_sums.get_or_add("top" if limb == foot._top_arm else "low", []).append(Vector3(back.dot(out), back.y, back.dot(front)))
