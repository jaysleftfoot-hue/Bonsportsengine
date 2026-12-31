extends "res://tests/fall_tests.gd"
## The fall test with a print of every bone of every figure in every picture, to see whether two builds draw exactly the same.
## Needs the fixed rate, or every run is another one:
## godot --headless --path . --fixed-fps 60 --script res://tests/pose_print.gd -- [seed]

var _print: RefCounted = preload("res://bse/tools/bse_pose_print.gd").new()


func _initialize() -> void:
	seed(1)
	process_frame.connect(_print_it)
	super()


func _print_it() -> void:
	if _view == null:
		return
	for id in _view._figures:
		_print.follow((_view._figures[id] as SkaterFigure)._skeleton)
	_print.next_picture()
