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

var _footing: SkaterFigure.Footing
var _pelvis := -1
var _spine := -1
var _chest := -1
var _stick := -1
var _lean := Vector2.ZERO
var _lean_speed := Vector2.ZERO
var _sway := Vector2.ZERO
var _sway_speed := Vector2.ZERO
## How he carries himself now, on its way to `carriage`.
var _carries := Vector2.ZERO
var _rise := 0.0


func _init(skeleton: Skeleton3D, footing: SkaterFigure.Footing) -> void:
	_footing = footing
	active = false
	_pelvis = skeleton.find_bone("pelvis")
	_spine = skeleton.find_bone("spine")
	_chest = skeleton.find_bone("chest")
	_stick = skeleton.find_bone("stick")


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
	active = is_seen and (_rise > 0.001 or _carries.length_squared() > STILL or _lean.length_squared() > STILL or _sway.length_squared() > STILL or absf(hips) > STILL_HIPS)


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
	if _lean.length_squared() > STILL or _carries.x > 0.001 or up > 0.001:
		var pivot := (feet[0].origin + feet[1].origin) / 2.0
		pivot.y = 0.0
		var pelvis := skeleton.get_bone_global_pose(_pelvis)
		skeleton.set_bone_global_pose(_pelvis, Transform3D(tilt * pelvis.basis, pivot + tilt * (pelvis.origin - pivot) + Vector3.UP * (up - _carries.x)))
		for i in 2:
			# The skates tip over onto their edges with him, where they stood.
			var foot := skeleton.get_bone_global_pose(_footing.legs[i][2])
			BseLimb.move_end(skeleton, _footing.legs[i], Transform3D(tilt * feet[i].basis, foot.origin), feet[i].origin - foot.origin)
	if _sway.length_squared() > STILL or _carries.y > 0.002:
		# Straightening up is leaning back a little from where he faces.
		var back := skeleton.global_basis.z
		var bend := _tilt(to_local, _sway * 0.5 + Vector2(back.x, back.z).normalized() * _carries.y * 0.5)
		for bone: int in [_spine, _chest]:
			var pose := skeleton.get_bone_global_pose(bone)
			pose.basis = bend * pose.basis
			skeleton.set_bone_global_pose(bone, pose)
	_footing.lay_stick(skeleton, blade)


## The rotation that tips what stands upright towards a direction in the world, by its length in radians.
func _tilt(to_local: Basis, towards: Vector2) -> Basis:
	var angle := towards.length()
	if angle < 0.0001:
		return Basis()
	return Basis(Vector3.UP.cross(to_local * Vector3(towards.x, 0, towards.y)).normalized(), angle)
