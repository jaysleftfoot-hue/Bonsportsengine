class_name BallGrip
extends SkeletonModifier3D
## Keeps the ball in the hands of players of every size. The animations were made for one body, so the ball is moved along with
## the hand that holds it, and when both hold it they are brought back onto it. The hands lead: a ball nobody touches flies on.

const RADIUS := 0.121
## From the wrist to the middle of the palm: along the hand, and out of it to the middle of a ball lying on it.
const ALONG := 0.088
const OUT := 0.147
## From the bones of the hand to the skin of the palm.
const SKIN := 0.022

var shape: BodyShape
## Hidden while a move has no ball.
var picture: Node3D
## The rests as they were modelled, by bone.
var rest := {}

var _ball := -1
var _hands: Array[int] = []
var _chains: Array = []
var _fingers: Array[Vector3] = []
var _folds: HandFingers


func set_up(skeleton: Skeleton3D) -> void:
	_ball = skeleton.find_bone("ball")
	_folds = HandFingers.new(skeleton)
	for side: String in ["_L", "_R"]:
		_hands.append(skeleton.find_bone("hand" + side))
		var chain: Array[int] = []
		var bone: int = _hands[-1]
		while bone >= 0:
			chain.push_front(bone)
			bone = skeleton.get_bone_parent(bone)
		_chains.append(chain)
		var hand := skeleton.get_bone_global_rest(_hands[-1])
		_fingers.append((hand.affine_inverse() * skeleton.get_bone_global_rest(skeleton.find_bone("middle_1" + side)).origin).normalized())


func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	if shape == null or skeleton == null or _ball < 0:
		return
	var from := skeleton.get_bone_pose_position(_ball) / skeleton.motion_scale
	if picture:
		picture.visible = from.y >= -0.5
	if from.y < -0.5:
		# No ball in this one.
		skeleton.set_bone_pose_position(_ball, from)
		for i in 2:
			_folds.fold(skeleton, i, false, Vector3.ZERO, RADIUS, delta)
		return
	var size := 1.0 / shape.even
	var shift := Vector3.ZERO
	var total := 0.0
	var wanted := Vector3.ZERO
	var held := 0.0
	var touches: Array[float] = [0.0, 0.0]
	var spots: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	for i in 2:
		# Where this hand is on the body the animation was made for.
		var there := Transform3D()
		for bone: int in _chains[i]:
			var own: Transform3D = rest[skeleton.get_bone_name(bone)]
			there *= Transform3D(Basis(skeleton.get_bone_pose_rotation(bone)), skeleton.get_bone_pose_position(bone) / skeleton.motion_scale if skeleton.get_bone_parent(bone) < 0 else own.origin)
		var here := skeleton.get_bone_global_pose(_hands[i])
		var way := there.basis.inverse() * (from - there.origin)
		var out := (way - _fingers[i] * way.dot(_fingers[i])).normalized()
		var off := (way - _fingers[i] * ALONG - out * OUT).length()
		touches[i] = 1.0 - smoothstep(0.015, 0.11, off)
		spots[i] = here * (way - out * RADIUS * (1.0 - size))
		held += touches[i]
		wanted += spots[i] * touches[i]
		# A loose ball stays as far from the nearest hand as it was, and still bounces on the floor.
		var near := 1.0 / maxf((from - there.origin).length_squared(), 0.0004)
		var palm := there * (_fingers[i] * ALONG)
		var palm_now := here * (_fingers[i] * ALONG)
		var moved := palm_now - palm
		if from.y < palm.y:
			var share := clampf((from.y - RADIUS) / maxf(palm.y - RADIUS, 0.05), 0.0, 1.0)
			moved.y = shape.floor_height() + RADIUS * size + share * (palm_now.y - shape.floor_height() - RADIUS * size) - from.y
		shift += moved * near
		total += near
	var free := from + shift / total
	var place := free
	if held > 0.0:
		place = free.lerp(wanted / held, clampf(held, 0.0, 1.0))
	if maxf(touches[0], touches[1]) > 0.5 and minf(touches[0], touches[1]) <= 0.0:
		# It lies on the palm, not in it.
		var hand := skeleton.get_bone_global_pose(_hands[0 if touches[0] > 0.0 else 1])
		var palm := hand.origin + hand.basis.orthonormalized() * _fingers[0 if touches[0] > 0.0 else 1] * ALONG
		var least := RADIUS * size + SKIN
		if place.distance_to(palm) < least:
			place = palm + (place - palm).normalized() * least
	skeleton.set_bone_global_pose(_ball, Transform3D(skeleton.get_bone_global_pose(_ball).basis.orthonormalized().scaled(Vector3.ONE * size), place))
	if touches[0] > 0.0 and touches[1] > 0.0:
		for i in 2:
			_reach(skeleton, _chains[i], (place - spots[i]) * touches[i])
	for i in 2:
		_folds.fold(skeleton, i, touches[i] > 0.4, place, RADIUS * size, delta)


## Moves a hand by this much, with the elbow staying on its own side.
func _reach(skeleton: Skeleton3D, chain: Array, by: Vector3) -> void:
	var count := chain.size()
	var upper: int = chain[count - 4]
	var fore: int = chain[count - 3]
	var hand: int = chain[count - 1]
	var held := skeleton.get_bone_global_pose(hand)
	var shoulder := skeleton.get_bone_global_pose(upper)
	var elbow := skeleton.get_bone_global_pose(fore)
	var a := shoulder.origin.distance_to(elbow.origin)
	var b := elbow.origin.distance_to(held.origin)
	var goal := held.origin + by
	var way := goal - shoulder.origin
	var far := clampf(way.length(), absf(a - b) + 0.01, (a + b) * 0.998)
	way = way.normalized()
	goal = shoulder.origin + way * far
	var side := elbow.origin - shoulder.origin
	side = (side - way * side.dot(way)).normalized()
	var along := (a * a - b * b + far * far) / (2.0 * far)
	var bent := shoulder.origin + way * along + side * sqrt(maxf(a * a - along * along, 0.0))
	var first := Basis(Quaternion((elbow.origin - shoulder.origin).normalized(), (bent - shoulder.origin).normalized()))
	skeleton.set_bone_global_pose(upper, Transform3D(first * shoulder.basis, shoulder.origin))
	elbow = skeleton.get_bone_global_pose(fore)
	var end := skeleton.get_bone_global_pose(hand).origin
	var second := Basis(Quaternion((end - elbow.origin).normalized(), (goal - elbow.origin).normalized()))
	skeleton.set_bone_global_pose(fore, Transform3D(second * elbow.basis, elbow.origin))
	skeleton.set_bone_global_pose(hand, Transform3D(held.basis, skeleton.get_bone_global_pose(hand).origin))
