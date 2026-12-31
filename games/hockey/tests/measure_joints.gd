extends "res://tests/test_base.gd"
## The joints of everybody on the ice, measured by the judge all sports share (BseJoints), in ordinary play. It isn't a test.
## godot --headless --path . --fixed-fps 60 --script res://tests/measure_joints.gd -- [seed] [pictures]

var _judges := {}
var _seen := {}


func _initialize() -> void:
	seed(1)
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var league := _new_league(1)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(args[0]) if not args.is_empty() else 60
	var view := LiveMatch3D.new()
	view.is_test = true
	view.setup(league.teams[10], league.teams[11], league.rules, rng)
	root.add_child(view)
	await process_frame
	view._speed = 1
	for i in int(args[1]) if args.size() > 1 else 1200:
		for id in view._figures:
			var skeleton: Skeleton3D = (view._figures[id] as SkaterFigure)._skeleton
			if skeleton and not _judges.has(skeleton):
				_judges[skeleton] = BseJoints.new(skeleton)
				# The finished pose is only in it at this moment.
				skeleton.skeleton_updated.connect(_note.bind(skeleton))
		await process_frame
	for joint: String in BseJoints.RANGES:
		var list: Array = _seen.get(joint, [])
		if list.is_empty():
			print("%-16s not in this skeleton" % joint)
			continue
		list.sort()
		var most: Vector2 = BseJoints.RANGES[joint]
		var bad := list.filter(func(one: float) -> bool: return one < most.x or one > most.y).size()
		print("%-16s %6.0f to %4.0f, may %4.0f to %4.0f, past it %.2f%%" % [joint, list[0], list[-1], most.x, most.y, 100.0 * bad / list.size()])
	quit()


func _note(skeleton: Skeleton3D) -> void:
	var all: Dictionary = _judges[skeleton].measure()
	for name: String in all:
		_seen.get_or_add(name.trim_suffix("_L").trim_suffix("_R"), []).append(all[name])
