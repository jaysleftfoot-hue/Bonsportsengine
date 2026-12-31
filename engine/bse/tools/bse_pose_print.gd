class_name BsePosePrint
extends RefCounted
## A print of everybody's bones as they are drawn, to see whether two builds draw exactly the same. It reads a skeleton at the one moment
## the finished pose is in it, after everything that corrects it: later in the picture Godot has taken those corrections out again.
## Run the game with --fixed-fps 60 and give Godot's own random numbers a seed, or every run is another one.

## Says the print so often, in pictures.
var says_every := 300
var pictures := 0
## How many poses are in the print.
var poses := 0
var value := 0
var _known := {}


## Safe to call in every picture: a skeleton is followed once.
func follow(skeleton: Skeleton3D) -> void:
	if skeleton == null or _known.has(skeleton.get_instance_id()):
		return
	_known[skeleton.get_instance_id()] = true
	skeleton.skeleton_updated.connect(_add.bind(skeleton))


func _add(skeleton: Skeleton3D) -> void:
	var all := PackedVector3Array([skeleton.global_position])
	for i in skeleton.get_bone_count():
		var pose := skeleton.get_bone_global_pose(i)
		all.append_array([pose.origin, pose.basis.x, pose.basis.y, pose.basis.z])
	value = hash([value, hash(all.to_byte_array())])
	poses += 1


func next_picture() -> void:
	pictures += 1
	if pictures % says_every == 0:
		say()


func say() -> void:
	print("print after %d pictures, %d poses: %08x" % [pictures, poses, value])
