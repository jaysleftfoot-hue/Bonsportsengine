extends "res://tests/fall_tests.gd"
## The fall test with a print of every bone of every figure in every picture, to see whether two builds draw exactly the same.
## Needs the fixed rate, or every run is another one:
## godot --headless --path . --fixed-fps 60 --script res://tests/pose_print.gd -- [seed]

var _prints := 0
var _pictures := 0


func _initialize() -> void:
	seed(1)
	process_frame.connect(_print_it)
	super()


func _print_it() -> void:
	if _view == null:
		return
	_pictures += 1
	for id in _view._figures:
		var skeleton: Skeleton3D = (_view._figures[id] as SkaterFigure)._skeleton
		var all := PackedVector3Array([skeleton.global_position])
		for i in skeleton.get_bone_count():
			all.append(skeleton.get_bone_global_pose(i).origin)
		_prints = hash([_prints, hash(all.to_byte_array())])
	if _pictures % 400 == 0:
		print("print after %d pictures: %08x" % [_pictures, _prints])
