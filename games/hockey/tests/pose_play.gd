extends "res://tests/test_base.gd"
## A print of everybody's bones in ordinary play, to see whether two builds draw exactly the same. See BsePosePrint.
## godot --headless --path . --fixed-fps 60 --script res://tests/pose_play.gd -- [seed] [pictures]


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
	var all: RefCounted = preload("res://bse/tools/bse_pose_print.gd").new()
	for i in int(args[1]) if args.size() > 1 else 1800:
		for id in view._figures:
			all.follow((view._figures[id] as SkaterFigure)._skeleton)
		all.next_picture()
		await process_frame
	all.say()
	quit()
