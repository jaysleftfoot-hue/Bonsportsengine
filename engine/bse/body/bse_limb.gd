class_name BseLimb
extends RefCounted
## An arm or a leg: two bones and a hinge between them. Every sport bends its limbs here. A limb is three bones: upper, lower and end.
## Nothing here knows what the hand holds or the foot stands on.


## Axes with y along a bone and x along the hinge it folds about.
static func frame(along: Vector3, hinge: Vector3) -> Basis:
	var x := hinge.slide(along).normalized()
	return Basis(x, along, x.cross(along))


## How near its top the end of a limb gets when the joint in the middle folds this far, in radians. 0 is a straight limb.
static func nearest(a: float, b: float, folds: float) -> float:
	return sqrt(a * a + b * b + 2.0 * a * b * cos(folds))


## Where the elbow or knee is. `line` goes from the top to the end, which is `far` away, and `way` is the side the joint points to.
static func joint(top: Vector3, line: Vector3, far: float, a: float, b: float, way: Vector3) -> Vector3:
	var along := (a * a - b * b + far * far) / (2.0 * far)
	return top + line * along + way * sqrt(maxf(a * a - along * along, 0.0))


## A limb from its top towards a goal, with its joint on the side of `pole`, folded no further than `folds` and `straight` of its length
## at most. Returns [joint, end, hinge].
static func solve(top: Vector3, goal: Vector3, a: float, b: float, pole: Vector3, folds: float, straight := 0.997) -> Array[Vector3]:
	var gap := goal - top
	# As in `nearest` and `joint`, written out because limbs are bent all the time.
	var far := clampf(gap.length(), sqrt(a * a + b * b + 2.0 * a * b * cos(folds)), (a + b) * straight)
	var line := gap.normalized() if gap.length_squared() > 0.0001 else Vector3.DOWN
	var side := pole - line * pole.dot(line)
	side = side.normalized() if side.length_squared() > 0.0001 else line.cross(Vector3.RIGHT).normalized()
	var along := (a * a - b * b + far * far) / (2.0 * far)
	return [top + line * along + side * sqrt(maxf(a * a - along * along, 0.0)), top + line * far, side.cross(line).normalized()]


## How a bone is turned that goes along `along` and folds about `hinge`, from the way it was modelled.
static func turned(along: Vector3, hinge: Vector3, was_along: Vector3, was_hinge: Vector3) -> Basis:
	return frame(along, hinge) * frame(was_along, was_hinge).inverse()


## Turns the joint of a limb this far about the line from its top to its end, which both stay where they are.
static func turn_joint(skeleton: Skeleton3D, limb: PackedInt32Array, angle: float) -> void:
	var upper := skeleton.get_bone_global_pose(limb[0])
	var lower := skeleton.get_bone_global_pose(limb[1])
	var end := skeleton.get_bone_global_pose(limb[2])
	var line := (end.origin - upper.origin).normalized()
	_lay(skeleton, limb, upper, lower, end, upper.origin + (lower.origin - upper.origin).rotated(line, angle), end.origin)


## Moves the end of a limb as far as it reaches, bending the joint the way it already bends.
static func move_end(skeleton: Skeleton3D, limb: PackedInt32Array, end: Transform3D, by: Vector3) -> void:
	var upper := skeleton.get_bone_global_pose(limb[0])
	var lower := skeleton.get_bone_global_pose(limb[1])
	var a := upper.origin.distance_to(lower.origin)
	var b := lower.origin.distance_to(end.origin)
	var line := end.origin + by - upper.origin
	var reach := minf(line.length(), (a + b) * 0.999)
	line = line.normalized()
	var bend := lower.origin - upper.origin
	bend = (bend - line * bend.dot(line)).normalized()
	_lay(skeleton, limb, upper, lower, end, joint(upper.origin, line, reach, a, b, bend), upper.origin + line * reach)


static func _lay(skeleton: Skeleton3D, limb: PackedInt32Array, upper: Transform3D, lower: Transform3D, end: Transform3D, middle: Vector3, target: Vector3) -> void:
	upper.basis = Basis(Quaternion((lower.origin - upper.origin).normalized(), (middle - upper.origin).normalized())) * upper.basis
	lower.basis = Basis(Quaternion((end.origin - lower.origin).normalized(), (target - middle).normalized())) * lower.basis
	lower.origin = middle
	end.origin = target
	skeleton.set_bone_global_pose(limb[0], upper)
	skeleton.set_bone_global_pose(limb[1], lower)
	skeleton.set_bone_global_pose(limb[2], end)
