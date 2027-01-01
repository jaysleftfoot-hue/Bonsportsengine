class_name BodyMotion
extends SkeletonModifier3D
## Weight and balance on top of the animations. A body leans as far as its turn or its stop asks for, over skates that stay
## on the ice, and the upper body swings on springs when somebody runs into it. It never decides where a player is.
##
## Put it before SkaterFigure.Footing, which afterwards takes care of skates and stick.

## The turning animations already lean about this far, in radians, and no body goes further over than the last one.
const CLIP_LEAN := 0.24
const MOST_LEAN := 0.5
## How much of the sideways push shows as lean. Players on film stay well short of what the turn alone would ask for:
## their knees and edges take up the rest.
const LEAN_SHARE := 0.7
## Nobody sees a lean smaller than this, so it is left out.
const LEAST := 0.05
## A lean this small (squared) can be dropped without anyone seeing him twitch.
const STILL := 0.000004
const STILL_HIPS := 0.01
## The furthest hips and legs turn away from the chest.
const MOST_HIPS := 0.75
## The most that is added when speeding up and slowing down.
const MOST_PITCH := 0.2
## A body over its skates is a pendulum about this long, in metres, standing on its edges. He leans by letting it fall and
## catches it with the edge, so a lean takes time to build and to come back, and a hard one overshoots a little.
const PENDULUM := 0.95
const LEAN_DAMPING := 0.9
## How quickly the upper body swings back after a hit (radians a second), how much of the swing is lost, and how far a hit
## of 1 m/s sends it.
const SWING := 9.0
const DAMPING := 0.72
const GIVE := 0.97
## How quickly he sits down or straightens up, in metres and radians a second.
const SETTLES := Vector2(0.35, 0.4)
const MOST_SWAY := 0.6
## How quickly he comes up and goes down again, in shares a second, and how straight his longer leg gets for it, as a share of it.
const COMES_UP := 5.0
const STRAIGHT := 0.978
## How quickly he sets himself for a blow and is at ease again, in shares a second, how far he pulls his fists in for it, and how much he
## sits down into it, in metres.
const SETS := Vector2(13.0, 4.0)
const PULLS_IN := 0.07
const SITS_IN := 0.035
## The furthest his shoulders turn for it, in radians.
const SHOULDER_IN := 0.7
## A skater's crouch: how much lower his hips are and how much further back, and how much wider each skate stands, in metres, and how far his
## chest goes down over his knees, in radians. His eyes stay up.
const CROUCH_LOW := 0.065
const CROUCH_BACK := 0.095
const CROUCH_WIDE := 0.085
const CROUCH_FOLD := 0.17
## The furthest a skate ends up from under the middle of his hips by it, in metres, and how quickly he gets into it, in shares a second.
const WIDEST := 0.42
const CROUCHES := 4.0
## How far a shin leans over its boot before he sits back instead, in radians, how far back he sits for each radian more and at most, in
## metres, and how high an ankle is that still has its skate on the ice.
const SHIN_OVER := 0.47
const SITS_BACK := 0.42
const MOST_BACK := 0.07
const ON_SKATE := Vector2(0.16, 0.21)

## What the skates do to him, in m/s², in the world: (x, z).
var accel := Vector2.ZERO
var way := Vector2.ZERO
## How much of the lean the animation shows already, from -1 (left) to 1 (right).
var shown := 0.0
## How far his hips and legs are turned from where he faces, in radians, so that his skates run the way he glides while he
## looks at the puck.
var hips := 0.0
## Where he leans his shoulder in, to push someone, and how hard: up to 1.
var press := Vector2.ZERO
## How his age has him carry himself: how much lower he sits, in metres, and how much straighter his back is, in radians. See AgeLooks.
var carriage := Vector2.ZERO
## How much higher his hips are than the animation has them, in metres. Never so high that a skate would leave the ice for it.
var rises := 0.0
## How far he is in a skater's crouch, on top of what the animation has: deeper in his knees, his hips back, his chest over them and his
## skates well apart. 1 is all of it.
var crouch := 0.0
## How far apart his skates go for it, as a share.
var wide := 0.0
## How he sets himself for somebody who is about to run into him, or he into them: which way they are, in the world (x, z), and how set he
## is, up to 1. The shoulder nearer to them goes in.
var meets := Vector2.ZERO
var braces := 0.0

var _footing: SkaterFigure.Footing
var _pelvis := -1
var _spine := -1
var _chest := -1
var _head := -1
var _stick := -1
## Which way the toes point, told by the bone of the foot.
var _toes := Vector3.BACK
var _lean := Vector2.ZERO
var _lean_speed := Vector2.ZERO
var _sway := Vector2.ZERO
var _sway_speed := Vector2.ZERO
## How he carries himself now, on its way to `carriage`.
var _carries := Vector2.ZERO
var _rise := 0.0
var _crouch := 0.0
var _wide := 0.0
## How far his shoulders are turned for it, to the left above 0, how far they should be, and which shoulder leads: 1 his left one.
var _turned_in := 0.0
var _turns_in := 0.0
var _leads := 0
var _upper_arms: Array[int] = []
var _braced := 0.0


func _init(skeleton: Skeleton3D, footing: SkaterFigure.Footing) -> void:
	_footing = footing
	active = false
	_pelvis = skeleton.find_bone("pelvis")
	_spine = skeleton.find_bone("spine")
	_chest = skeleton.find_bone("chest")
	_head = skeleton.find_bone("head")
	_stick = skeleton.find_bone("stick")
	_toes = skeleton.get_bone_global_rest(skeleton.find_bone("foot_L")).basis.orthonormalized().inverse() * Vector3.BACK
	_upper_arms = [skeleton.find_bone("upper_arm_L"), skeleton.find_bone("upper_arm_R")]


## Someone or something ran into him and changed his speed by this much.
func hit(change: Vector2) -> void:
	_sway_speed += change * GIVE


func still() -> void:
	active = false
	_lean = Vector2.ZERO
	_lean_speed = Vector2.ZERO
	_sway = Vector2.ZERO
	_sway_speed = Vector2.ZERO
	_carries = Vector2.ZERO
	_rise = 0.0
	_crouch = 0.0
	_wide = 0.0
	_turned_in = 0.0
	_turns_in = 0.0
	_leads = 0
	_braced = 0.0
	hips = 0.0


## `share` is 0 when he shouldn't lean at all, such as while he's down. Someone out of the picture keeps his balance too, but
## nothing is drawn of it.
func advance(time: float, share: float, is_seen: bool) -> void:
	# Somebody who loses his feet falls from how he stood: his hips come round by themselves then, and not in one picture.
	if share < 1.0 and not _footing.is_down:
		hips *= share
	var across := way.orthogonal()
	var side := accel.dot(across)
	var turn := signf(side) * minf(atan(absf(side) * LEAN_SHARE / Skating.GRAVITY), MOST_LEAN)
	# orthogonal() points to the player's left as seen from above, where the animation counts right as positive.
	var extra := turn + shown * CLIP_LEAN
	if turn * extra < 0.0:
		extra = 0.0
	var wanted := across * extra + way * clampf(atan(accel.dot(way) / Skating.GRAVITY) * 0.5, -MOST_PITCH, MOST_PITCH)
	wanted = wanted.move_toward(Vector2.ZERO, LEAST)
	# How quickly a pendulum this long swings over, a bit quicker for the push his legs add to it.
	var swing := sqrt(Skating.GRAVITY / PENDULUM) * 1.6
	# Small parts, so that the springs stay calm at any speed of play.
	var left := minf(time, 0.5)
	while left > 0.0:
		var part := minf(left, 0.02)
		_lean_speed += ((wanted * share - _lean) * swing * swing - _lean_speed * 2.0 * LEAN_DAMPING * swing) * part
		_lean = (_lean + _lean_speed * part).limit_length(MOST_LEAN)
		_sway_speed += ((press * 0.3 * share - _sway) * SWING * SWING - _sway_speed * 2.0 * DAMPING * SWING) * part
		_sway = (_sway + _sway_speed * part).limit_length(MOST_SWAY)
		left -= part
	_carries = Vector2(move_toward(_carries.x, carriage.x * share, SETTLES.x * time), move_toward(_carries.y, carriage.y, SETTLES.y * time))
	_rise = lerpf(_rise, rises * share_up(), 1.0 - exp(-COMES_UP * time))
	_crouch = lerpf(_crouch, crouch * share_up(), 1.0 - exp(-CROUCHES * time))
	_wide = lerpf(_wide, wide * share_up(), 1.0 - exp(-CROUCHES * 1.5 * time))
	_braced = lerpf(_braced, braces * share_up(), 1.0 - exp(-(SETS.x if braces > _braced else SETS.y) * time))
	if braces < 0.05:
		_leads = 0
		_turns_in = 0.0
	_turned_in = lerpf(_turned_in, _turns_in * share_up(), 1.0 - exp(-(SETS.x if braces > 0.0 else SETS.y) * time))
	active = is_seen and (_crouch > 0.01 or _braced > 0.01 or absf(_turned_in) > STILL_HIPS or _rise > 0.001 or _carries.length_squared() > STILL or _lean.length_squared() > STILL or _sway.length_squared() > STILL or absf(hips) > STILL_HIPS)


## Falling, nobody straightens his legs.
func share_up() -> float:
	return 0.0 if _footing.is_down or _footing.falls else 1.0


## How far his hips can go up before one of his legs is as straight as it gets.
func _room_up(skeleton: Skeleton3D) -> float:
	var room := _rise
	for leg in _footing.legs:
		var hip := skeleton.get_bone_global_pose(leg[0]).origin
		var knee := skeleton.get_bone_global_pose(leg[1]).origin
		var ankle := skeleton.get_bone_global_pose(leg[2]).origin
		var long := (hip.distance_to(knee) + knee.distance_to(ankle)) * STRAIGHT
		var aside := Vector2(hip.x - ankle.x, hip.z - ankle.z).length_squared()
		room = minf(room, sqrt(maxf(long * long - aside, 0.0)) - (hip.y - ankle.y))
	return maxf(room, 0.0)


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton := get_skeleton()
	var to_local := skeleton.global_basis.orthonormalized().inverse()
	var feet: Array[Transform3D] = []
	if absf(hips) > STILL_HIPS:
		var spine := skeleton.get_bone_global_pose(_spine)
		var middle := skeleton.get_bone_global_pose(_pelvis)
		middle.basis = Basis(Vector3.UP, hips) * middle.basis
		skeleton.set_bone_global_pose(_pelvis, middle)
		spine.origin = skeleton.get_bone_global_pose(_spine).origin
		skeleton.set_bone_global_pose(_spine, spine)
	for leg in _footing.legs:
		feet.append(skeleton.get_bone_global_pose(leg[2]))
	var blade := _footing.blade_height(skeleton.get_bone_global_pose(_stick))
	var tilt := _tilt(to_local, _lean)
	var up := _room_up(skeleton) if _rise > 0.001 else 0.0
	if _lean.length_squared() > STILL or _carries.x > 0.001 or up > 0.001 or _braced > 0.01 or _crouch > 0.01:
		var pivot := (feet[0].origin + feet[1].origin) / 2.0
		pivot.y = 0.0
		var pelvis := skeleton.get_bone_global_pose(_pelvis)
		skeleton.set_bone_global_pose(_pelvis, Transform3D(tilt * pelvis.basis, pivot + tilt * (pelvis.origin - pivot) + Vector3.UP * (up - _carries.x - SITS_IN * _braced - CROUCH_LOW * _crouch) - _ahead(skeleton) * CROUCH_BACK * _crouch))
		var aside := _ahead(skeleton).cross(Vector3.UP)
		for i in 2:
			# The skates tip over onto their edges with him, where they stood.
			var foot := skeleton.get_bone_global_pose(_footing.legs[i][2])
			BseLimb.move_end(skeleton, _footing.legs[i], Transform3D(tilt * feet[i].basis, foot.origin), feet[i].origin - foot.origin + _stands_wide(feet[i].origin, pivot, aside))
		_sit_back(skeleton)
	if _sway.length_squared() > STILL or absf(_carries.y) > 0.002 or _crouch > 0.01:
		# Straightening up is leaning back a little from where he faces.
		var back := skeleton.global_basis.z
		var bend := _tilt(to_local, _sway * 0.5 + Vector2(back.x, back.z).normalized() * (CROUCH_FOLD * _crouch - _carries.y) * 0.5)
		var eyes := skeleton.get_bone_global_pose(_head).basis
		for bone: int in [_spine, _chest]:
			var pose := skeleton.get_bone_global_pose(bone)
			pose.basis = bend * pose.basis
			skeleton.set_bone_global_pose(bone, pose)
		if _crouch > 0.01:
			skeleton.set_bone_global_pose(_head, Transform3D(skeleton.get_bone_global_pose(_head).basis.slerp(eyes, _crouch), skeleton.get_bone_global_pose(_head).origin))
	if _braced > 0.01 or absf(_turned_in) > STILL_HIPS:
		_set_himself(skeleton)
	_footing.lay_stick(skeleton, blade)


## A boot is stiff: where a knee would go too far over his toes his hips go back, and the skates stay where they are.
## For one that is in the air see Footing._hang_toes.
func _sit_back(skeleton: Skeleton3D) -> void:
	var back := Vector3.ZERO
	for leg in _footing.legs:
		var foot := skeleton.get_bone_global_pose(leg[2])
		var toes := (foot.basis.orthonormalized() * _toes).normalized()
		var over := asin(clampf(foot.origin.direction_to(skeleton.get_bone_global_pose(leg[1]).origin).dot(toes), -1.0, 1.0)) - SHIN_OVER
		if over > 0.0:
			var by := minf(over * SITS_BACK, MOST_BACK) * (1.0 - smoothstep(ON_SKATE.x, ON_SKATE.y, foot.origin.y))
			if by > back.length():
				back = -(toes * Vector3(1, 0, 1)).normalized() * by
	if back == Vector3.ZERO:
		return
	var feet: Array[Transform3D] = [skeleton.get_bone_global_pose(_footing.legs[0][2]), skeleton.get_bone_global_pose(_footing.legs[1][2])]
	var pelvis := skeleton.get_bone_global_pose(_pelvis)
	pelvis.origin += back
	skeleton.set_bone_global_pose(_pelvis, pelvis)
	for i in 2:
		var foot := skeleton.get_bone_global_pose(_footing.legs[i][2])
		BseLimb.move_end(skeleton, _footing.legs[i], Transform3D(feet[i].basis, foot.origin), feet[i].origin - foot.origin)


## Which way his hips face, over the ice.
func _ahead(skeleton: Skeleton3D) -> Vector3:
	var turned := skeleton.get_bone_global_pose(_pelvis).basis.orthonormalized() * skeleton.get_bone_global_rest(_pelvis).basis.orthonormalized().inverse()
	return (turned * Vector3.BACK * Vector3(1, 0, 1)).normalized()


## How far out a skate goes to stand wide. One that is out in a push already stays where it is, and one that crosses over isn't moved.
func _stands_wide(foot: Vector3, middle: Vector3, aside: Vector3) -> Vector3:
	if _wide <= 0.01:
		return Vector3.ZERO
	var out := (foot - middle).dot(aside)
	return aside * signf(out) * minf(CROUCH_WIDE * _wide * smoothstep(0.03, 0.12, absf(out)), maxf(WIDEST - absf(out), 0.0))


## The near shoulder goes in first, his head stays on the man, and his fists come in to his chest with the stick.
func _set_himself(skeleton: Skeleton3D) -> void:
	if braces >= 0.05:
		# From how he stands already: whichever shoulder has less far to go, and then that one stays it.
		var line := skeleton.get_bone_global_pose(_upper_arms[0]).origin - skeleton.get_bone_global_pose(_upper_arms[1]).origin
		var man := skeleton.global_basis.inverse() * Vector3(meets.x, 0, meets.y)
		var left := (line * Vector3(1, 0, 1)).signed_angle_to(man * Vector3(1, 0, 1), Vector3.UP)
		if _leads == 0:
			_leads = 1 if absf(left) < PI / 2.0 else -1
		_turns_in = clampf(left if _leads == 1 else wrapf(left - PI, -PI, PI), -SHOULDER_IN, SHOULDER_IN) * braces
	var head := skeleton.get_bone_global_pose(_head).basis
	for bone: int in [_spine, _chest]:
		var pose := skeleton.get_bone_global_pose(bone)
		pose.basis = Basis(pose.basis.y.normalized(), _turned_in * 0.5) * pose.basis
		skeleton.set_bone_global_pose(bone, pose)
	skeleton.set_bone_global_pose(_head, Transform3D(head, skeleton.get_bone_global_pose(_head).origin))
	if _footing.carrying or _footing.empty > 0.0:
		return
	var fist := skeleton.get_bone_global_pose(_footing._top_arm[2])
	var in_to := (skeleton.get_bone_global_pose(_chest).origin - fist.origin).limit_length(PULLS_IN * _braced)
	BseLimb.move_end(skeleton, _footing._top_arm, fist, in_to)
	var stick := skeleton.get_bone_global_pose(_stick)
	stick.origin += in_to
	skeleton.set_bone_global_pose(_stick, stick)


## The rotation that tips what stands upright towards a direction in the world, by its length in radians.
func _tilt(to_local: Basis, towards: Vector2) -> Basis:
	var angle := towards.length()
	if angle < 0.0001:
		return Basis()
	return Basis(Vector3.UP.cross(to_local * Vector3(towards.x, 0, towards.y)).normalized(), angle)
