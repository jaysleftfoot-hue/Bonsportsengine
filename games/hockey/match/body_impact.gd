class_name BodyImpact
extends SkeletonModifier3D
## Shows a blow on a body: where it landed, which way and how hard, as numbers from the game. The part that was hit is driven
## back, the joints between it and the ice give by as much as the weight beyond them allows, what hangs off it (head, arms)
## stays behind and whips after it, his skates are left behind and he steps to catch himself, and when the game says so he
## goes down the way he was hit, arms out to break it. It never decides anything: the game says what hit him and whether
## he falls.
##
## The weights, sizes and limits come from the model (RigData). Put it after BodyMotion and before SkaterFigure.Footing, which
## afterwards takes care of skates and stick.
##
##     figure.impact.strike("upper_arm_L", push, spot)    # a shoulder: push in N·s, spot in the world
##     figure.impact.knock(change, height)                # or: his speed changed by this much (m/s), hit this high (m)
##     figure.impact.go_down(way)                         # he loses his feet that way, until get_up() or rise()
##
## The game moves a player on at his new speed from the moment he is hit, and this draws him on top of that: so on him his
## skates trail behind. Shown on a figure that nothing moves, they slide the other way.

## What a player weighs in his gear when nobody says, in kg.
const WEIGHT := 92.0
## The joints that give, from the ice up. Each turns everything beyond it.
const CHAIN: Array[String] = ["spine", "chest", "neck", "head", "upper_arm_L", "forearm_L", "upper_arm_R", "forearm_R"]
## How easily the whole body tips over its skates, next to the "held" of the joints: he braces, but ice gives no grip sideways.
const FEET_HELD := 0.5
const LEGS_TAKE := 0.5
## A blow is over in a few hundredths of a second, and a body shows it for much longer than a spring would. How much more
## of it is shown than plain springs and weights give, so that a check reads from the stands.
const OOMPH := 1.95
## How quickly a joint that is held loosely (0) and firmly (1) swings back, in radians a second, and how much of each swing
## is lost.
const SLOW := 5.0
const QUICK := 15.0
const DAMPING := 0.58
## The whole body over its skates, and the hips across them.
const TIP_SWING := 5.5
const TIP_DAMPING := 0.8
const SHIFT_SWING := 7.0
const SHIFT_DAMPING := 0.75
## How much of a blow goes into knocking the hips sideways and into buckling the knees, and the furthest they go, in metres.
const SHIFT_SHARE := 0.3
const MOST_SHIFT := 0.22
const DIP_SHARE := 0.2
const MOST_DIP := 0.16
## The furthest the body tips before he has lost his feet, in radians: see reeling().
const MOST_TIP := 0.52
## The harder he was hit the longer he takes to find himself: how much slower everything swings back when he is reeling.
const DAZED := 1.3
## His body is driven on and his skates are left behind for this long (seconds of the change in his speed), at most this
## far (metres). Left further behind than STEP_FROM they come back under him in steps, one skate at a time; nearer, they glide.
const FEET_BEHIND := 0.075
const MOST_BEHIND := 0.42
const STEP_FROM := 0.1
const STEP_TIME := 0.2
const STEP_HIGH := 0.07
## The first step of a stagger lands a little past where he stands, to catch him.
const STEP_PAST := 0.3
## A blow that changes his speed by this much (m/s) knocks his lower hand off the stick for a moment.
const HAND_OFF := 3.0
## How much of the turn of what carries them the head and arms miss at first, by how loosely they are held.
const LAG := 1.3
## Nothing smaller than this (radians, squared) is drawn.
const STILL := 0.000002
## The longest step the springs are moved on by at once, in seconds, for someone in the picture and for someone out of it.
const MOST_STEP := 0.025
const UNSEEN_STEP := 0.07
## A fall: how long the legs take to give way, and how far from upright his back ends up, in radians.
const GIVE_WAY := 0.45
const LYING := 1.45
## What must stay above the ice when he is tipped or down, with how far its middle is from its surface, in metres.
const KEPT_UP := {"head": 0.13, "chest": 0.17, "pelvis": 0.17}
## Arms reaching for the ice in a fall: how far out from the shoulder, as a share of the arm, and how high a palm lies.
const SKATES_DOWN := 0.14
## How much of the lean he stood with his back takes out as he goes down. His hips do the rest.
const UNBENDS := 0.7
const ARM_OUT := 0.93
const PALM := 0.06
## Going over, his skates go out from under him: his hips stay near where he was, and come down there.
const HIPS_BACK := 0.55
const FEET_OUT := 0.55
## How long it takes him, of the game, to get from how he landed into the move that gets him up.
const RISE_TIME := 0.5

## What he weighs, in kg. Heavier players are moved less by the same blow.
var weight := WEIGHT
## How far his hips were turned under him as he lost his feet, in radians, see BodyMotion.hips. They come round while he falls.
var hips_were := 0.0

var _footing: SkaterFigure.Footing
var _rig: RigData
var _pelvis := -1
var _head := -1
## For every joint of CHAIN: its bone, what carries it (-1 for the hips), how firmly it is held, the furthest it goes
## (radians), how far it is turned from the animation and how fast, both as a turn in the skeleton's space.
var _bones := PackedInt32Array()
var _carried_by := PackedInt32Array()
var _held := PackedFloat32Array()
var _most := PackedFloat32Array()
var _turn: Array[Vector3] = []
var _speed: Array[Vector3] = []
## The parts beyond each joint, as [bone, the middle in the bone's space, kg share], and beyond the skates: all of them.
var _beyond: Array[Array] = []
var _all: Array = []
## The whole body tipped over its skates, and the hips knocked across them (x, z) and down (y), with their speeds.
var _tip := Vector3.ZERO
var _tip_speed := Vector3.ZERO
var _shift := Vector3.ZERO
var _shift_speed := Vector3.ZERO
## Going down: which way (in the skeleton's space, level) and how far along, 0 to 1.
var _down_way := Vector3.ZERO
var _down := 0.0
var _is_down := false
## How he stood when he lost his feet: nobody skates on while he is falling. And how he was drawn last, lying there.
var _stood: Array[Transform3D] = []
var _lay: Array[Transform3D] = []
## 1 as he starts getting up from how he lies, 0 once the animation has him.
## Where the animation had each bone turned a moment ago, while he gets up.
var _gets_to: Array[Quaternion] = []
var _rising := 0.0
## How far each skate is from where the animation has it (in the skeleton's space, level), how fast they are being left
## behind, and the step each is taking: -1 for none, else 0 to 1, with where it started and where it lands.
var _foot: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _feet_speed := Vector3.ZERO
var _step := PackedFloat32Array([-1.0, -1.0])
var _step_from: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _step_to: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _steps_taken := 0
## The lower hand knocked off the stick, 0 to 1.
var _hand_off := 0.0
## Nothing has touched him, or it has all died away: then nothing at all is worked out for him.
var _at_rest := true
## Looked up once: the bones and middles of what must stay above the ice, the top of his head, and which side each arm is on.
var _kept: Array[Array] = []
var _top := -1
var _top_at := Vector3.ZERO
var _arm_side := PackedFloat32Array()


func _init(skeleton: Skeleton3D, footing: SkaterFigure.Footing, is_goalie := false) -> void:
	_footing = footing
	active = false
	_rig = RigData.of("goalie" if is_goalie else "skater")
	_pelvis = skeleton.find_bone("pelvis")
	_head = skeleton.find_bone("head")
	for part: String in KEPT_UP:
		_kept.append([skeleton.find_bone(part), _rig.centre(part), float(KEPT_UP[part])])
	if _rig.has_point("head_top"):
		_top = skeleton.find_bone(_rig.bone_of("head_top"))
		_top_at = _rig.local("head_top")
	for arm: PackedInt32Array in [footing._arm, footing._top_arm]:
		_arm_side.append(signf(skeleton.get_bone_global_rest(arm[0]).origin.x))
	var joints := _rig.joints()
	var parts := _rig.parts()
	for part: String in parts:
		if parts[part].has("mass"):
			_all.append([skeleton.find_bone(parts[part]["bone"]), _rig.centre(part), float(parts[part]["mass"])])
	for name in CHAIN:
		var bone := skeleton.find_bone(name)
		_bones.append(bone)
		_carried_by.append(CHAIN.find(joints[name]["parent"]))
		_held.append(joints[name]["held"])
		var most := 0.0
		for axis: String in joints[name]["limits"]:
			most = maxf(most, maxf(absf(_rig.limit(name, axis).x), absf(_rig.limit(name, axis).y)))
		# Nobody is bent as far as a joint can go by a blow and gets up again.
		_most.append(most * 0.7)
		_turn.append(Vector3.ZERO)
		_speed.append(Vector3.ZERO)
		var beyond: Array = []
		for part: Array in _all:
			var up: int = part[0]
			while up >= 0 and up != bone:
				up = skeleton.get_bone_parent(up)
			if up == bone:
				beyond.append(part)
		_beyond.append(beyond)


## A blow on one part of his body. `part` is a bone ("chest", "head", "upper_arm_L" for a shoulder, "pelvis", "thigh_R" ...),
## `push` what it gave him in newton seconds (the other man's weight times how much speed he lost on him), in the world.
## `spot` is where it landed, in the world; without it, the middle of the part.
func strike(part: String, push: Vector3, spot: Variant = null) -> void:
	var skeleton := get_skeleton()
	if skeleton == null or not _rig.parts().has(part):
		return
	var to_local := skeleton.global_transform.affine_inverse()
	var hit := skeleton.find_bone(part)
	var at: Vector3 = to_local * (spot as Vector3) if spot is Vector3 else skeleton.get_bone_global_pose(hit) * _rig.centre(part)
	_take(skeleton, hit, to_local.basis.orthonormalized() * push, at)


## The same from what the game knows about a collision: his speed changed by `change` (m/s, along the ice: x and z in the
## world) and it landed `height` metres above the ice. Finds the part of him that is there.
func knock(change: Vector2, height: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null or change.length_squared() < 0.0001:
		return
	var to_local := skeleton.global_transform.affine_inverse()
	var push := to_local.basis.orthonormalized() * Vector3(change.x, 0, change.y) * weight
	# The part whose middle is nearest that height, on the side the blow came from.
	var best := -1
	var best_at := Vector3.ZERO
	var nearest := INF
	for part: Array in _all:
		var middle: Vector3 = skeleton.get_bone_global_pose(part[0]) * (part[1] as Vector3)
		var off := absf(middle.y - height) - middle.dot(-push.normalized()) * 0.3
		if off < nearest:
			nearest = off
			best = part[0]
			best_at = middle
	_take(skeleton, best, push, Vector3(best_at.x, height, best_at.z))


## He loses his feet and goes over that way (along the ice, in the world), from however he was standing. Blows still land.
func go_down(way: Vector2) -> void:
	var skeleton := get_skeleton()
	if skeleton == null or way.length_squared() < 0.0001:
		return
	_down_way = (skeleton.global_basis.orthonormalized().inverse() * Vector3(way.x, 0, way.y)).normalized()
	_is_down = true
	_stood.clear()
	_lay.clear()
	_gets_to.clear()
	_rising = 0.0
	_at_rest = false
	active = true


func get_up() -> void:
	_is_down = false


## Whether he has only just lost his feet, and is about to be held in how he stands.
func is_new() -> bool:
	return _is_down and _stood.is_empty()


func is_down() -> bool:
	return _is_down


## He starts getting up, and the animation takes over from here: it is eased in from however he was lying.
func rise() -> void:
	var from := _lay.duplicate()
	_settle()
	if not from.is_empty():
		_lay = from
		_rising = 1.0
		_at_rest = false
		active = true


## How far he is from standing as the animation has him: 0 untouched, 1 about to lose his feet. For the game to read if it
## wants to (a stagger, a missed pass), never to be decided here.
func reeling() -> float:
	return clampf(maxf(_tip.length() / MOST_TIP, maxf(_foot[0].length(), _foot[1].length()) / MOST_BEHIND), 0.0, 1.0)


## How far his lower hand is off the stick, 0 to 1: SkaterFigure.Footing.loose is kept at this.
func lets_go() -> float:
	var gone := _down * _down * (3.0 - 2.0 * _down)
	return clampf(maxf(maxf(_hand_off, _rising), smoothstep(0.05, 0.4, gone)), 0.0, 1.0)


## How many steps he has taken to stay on his feet since still().
func steps() -> int:
	return _steps_taken


func still() -> void:
	active = false
	_steps_taken = 0
	if not _at_rest:
		_settle()


## Everything has died away: he is as the animation has him, and nothing more is worked out until he is touched again.
func _settle() -> void:
	_at_rest = true
	_tip = Vector3.ZERO
	_tip_speed = Vector3.ZERO
	_shift = Vector3.ZERO
	_shift_speed = Vector3.ZERO
	_down = 0.0
	_is_down = false
	_stood.clear()
	_lay.clear()
	_gets_to.clear()
	_rising = 0.0
	_feet_speed = Vector3.ZERO
	_hand_off = 0.0
	_footing.loose = 0.0
	_footing.falls = false
	_footing.strained = false
	for i in 2:
		_foot[i] = Vector3.ZERO
		_step[i] = -1.0
	for i in _turn.size():
		_turn[i] = Vector3.ZERO
		_speed[i] = Vector3.ZERO


## Lets the springs run for this long, in seconds of the game. Someone out of the picture is not drawn but keeps swinging.
func advance(time: float, is_seen := true) -> void:
	if _at_rest:
		return
	var left := minf(time, 0.5)
	var busy := false
	# In steps short enough for the stiffest spring. Nobody sees someone out of the picture: his springs only have to keep
	# their place, in the fewest steps that hold.
	var most := MOST_STEP if is_seen else UNSEEN_STEP
	while left > 0.0:
		var part := minf(left, most)
		left -= part
		var dazed := 1.0 / (1.0 + DAZED * reeling())
		for i in _turn.size():
			var swing := lerpf(SLOW, QUICK, _held[i]) * (0.45 if _is_down else dazed)
			_speed[i] += (-_turn[i] * swing * swing - _speed[i] * 2.0 * DAMPING * swing) * part
			_turn[i] += _speed[i] * part
			if _turn[i].length() > _most[i]:
				# Against the end of the joint: it stops there, and springs back.
				_turn[i] = _turn[i].limit_length(_most[i])
				_speed[i] -= _turn[i].normalized() * maxf(_speed[i].dot(_turn[i].normalized()), 0.0)
		var tip_swing := TIP_SWING * dazed
		_tip_speed += (-_tip * tip_swing * tip_swing - _tip_speed * 2.0 * TIP_DAMPING * tip_swing) * part
		_tip = (_tip + _tip_speed * part).limit_length(MOST_TIP)
		_shift_speed += (-_shift * SHIFT_SWING * SHIFT_SWING - _shift_speed * 2.0 * SHIFT_DAMPING * SHIFT_SWING) * part
		_shift += _shift_speed * part
		var across := Vector2(_shift.x, _shift.z).limit_length(MOST_SHIFT)
		_shift = Vector3(across.x, clampf(_shift.y, -MOST_DIP, 0.03), across.y)
		_down = move_toward(_down, 1.0 if _is_down else 0.0, part / (GIVE_WAY if _is_down else GIVE_WAY * 1.6))
		_move_feet(part)
		_hand_off = move_toward(_hand_off, 0.0, part / 0.45)
	_footing.loose = lets_go()
	_footing.falls = _is_down
	_footing.went_by += minf(time, 0.5)
	_footing.strained = true
	_rising = move_toward(_rising, 0.0, minf(time, 0.5) / RISE_TIME)
	busy = _rising > 0.0 or _foot[0].length_squared() > STILL or _foot[1].length_squared() > STILL or _feet_speed.length_squared() > 0.0004 or _hand_off > 0.0
	for i in _turn.size():
		busy = busy or _turn[i].length_squared() > STILL or _speed[i].length_squared() > 0.0004
	busy = busy or _tip.length_squared() > STILL or _shift.length_squared() > STILL or _tip_speed.length_squared() > 0.0004 or _down > 0.0
	active = is_seen and busy
	if not busy:
		_settle()


## His skates: left behind while the blow carries him on, then back under him, in steps if they are far behind.
func _move_feet(part: float) -> void:
	var left := _feet_speed * part
	_feet_speed *= exp(-part / FEET_BEHIND)
	var carried := _feet_speed.length() > 0.5
	var stepping := _step[0] >= 0.0 or _step[1] >= 0.0
	for i in 2:
		if _step[i] >= 0.0:
			_step[i] += part / STEP_TIME
			var along := minf(_step[i], 1.0)
			_foot[i] = _step_from[i].lerp(_step_to[i], along * along * (3.0 - 2.0 * along))
			if _step[i] >= 1.0:
				_step[i] = -1.0
			continue
		_foot[i] = (_foot[i] + left).limit_length(MOST_BEHIND)
		if carried or _is_down:
			continue
		if _foot[i].length() <= STEP_FROM:
			# Near enough to glide back.
			_foot[i] *= exp(-part * 5.0)
		elif not stepping and _foot[i].length() >= _foot[1 - i].length():
			# The one furthest behind goes first, and lands past where he stands if it is the first of them.
			_step[i] = 0.0
			_step_from[i] = _foot[i]
			_step_to[i] = -_foot[i] * STEP_PAST if _foot[1 - i].length() > STEP_FROM else Vector3.ZERO
			_steps_taken += 1
			stepping = true


## What a blow of `push` (N·s, in the skeleton's space) at `at` does, landing on the bone `hit`.
func _take(skeleton: Skeleton3D, hit: int, push: Vector3, at: Vector3) -> void:
	var along := Vector3(push.x, 0.0, push.z) / weight
	push *= OOMPH
	# Everything between the ice and the part that was hit gives: the skates first, then each joint on the way up.
	var path: Array[int] = []
	var up := hit
	while up >= 0:
		var joint := _bones.find(up)
		if joint >= 0:
			path.push_front(joint)
		up = skeleton.get_bone_parent(up)
	# His legs take up a part of every blow, whatever it lands on.
	var loose := 1.0 - FEET_HELD + LEGS_TAKE
	for joint in path:
		loose += 1.0 - _held[joint]
	# The whole of him, about the ice under his skates.
	var feet := _under_feet(skeleton)
	var given := _spin(skeleton, _all, feet, at, push) * (1.0 - FEET_HELD) / loose
	_tip_speed += Vector3(given.x, 0.0, given.z)
	# What has turned so far carries everything above it along, so what hangs off it is left behind by that much.
	var carried := {-1: Vector3(given.x, 0.0, given.z)}
	for joint in path:
		var pivot := skeleton.get_bone_global_pose(_bones[joint]).origin
		var own := _spin(skeleton, _beyond[joint], pivot, at, push) * (1.0 - _held[joint]) / loose
		_speed[joint] += own
		carried[joint] = (carried[_carried_by[joint]] as Vector3) + own
	for joint in _bones.size():
		if joint in path:
			continue
		# The last joint on the way to the blow that also carries this one.
		var by := _carried_by[joint]
		while by >= 0 and not by in path:
			by = _carried_by[by]
		_speed[joint] -= (carried[by] as Vector3) * LAG * (1.0 - _held[joint])
	# And his hips go with it, over skates that stay where they are, while his knees take some of it.
	_shift_speed += along * SHIFT_SHARE + Vector3.DOWN * along.length() * DIP_SHARE
	# The game moves him on at his new speed from this moment. His skates do not know yet.
	_feet_speed -= along
	if along.length() > HAND_OFF:
		_hand_off = 1.0
	_at_rest = false
	active = true


## How fast a blow turns these parts about a pivot, in radians a second: its moment over how hard they are to turn.
func _spin(skeleton: Skeleton3D, parts: Array, pivot: Vector3, at: Vector3, push: Vector3) -> Vector3:
	var inertia := 0.0
	for part: Array in parts:
		var middle: Vector3 = skeleton.get_bone_global_pose(part[0]) * (part[1] as Vector3)
		# A part is not a point: its own size counts a little.
		inertia += float(part[2]) * weight * (middle.distance_squared_to(pivot) + 0.01)
	return (at - pivot).cross(push) / maxf(inertia, 0.05)


func _under_feet(skeleton: Skeleton3D) -> Vector3:
	var between := (skeleton.get_bone_global_pose(_footing.legs[0][2]).origin + skeleton.get_bone_global_pose(_footing.legs[1][2]).origin) / 2.0
	return Vector3(between.x, 0.0, between.z)


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton := get_skeleton()
	if _is_down:
		_hold_still(skeleton)
	var tip := _tip
	var shift := _shift
	var unbend := Vector3.ZERO
	if _down > 0.0:
		# Going over: he tips that way about his skates and his legs give.
		var gone := _down * _down * (3.0 - 2.0 * _down)
		# From however he stood: bent forwards he has less far to go onto his front, and further onto his back.
		var back := skeleton.get_bone_global_pose(_head).origin - skeleton.get_bone_global_pose(_pelvis).origin
		var leans := atan2(back.dot(_down_way), back.y)
		# His hips go most of the way and his back straightens for the rest, so that he ends laid out, not folded.
		tip += Vector3.UP.cross(_down_way) * (LYING - leans * (1.0 - UNBENDS)) * gone
		unbend = Vector3.UP.cross(_down_way) * -leans * UNBENDS * gone / 2.0
		shift += Vector3.DOWN * 0.25 * sin(gone * PI) + _down_way * -HIPS_BACK * gone
	# Onto his front his legs stretch out behind him. Any other way they fold and come with him.
	var front := clampf(_down_way.dot(Vector3.FORWARD) * 1.5 - 0.3, 0.0, 1.0)
	var stepped := _foot[0].length_squared() > STILL or _foot[1].length_squared() > STILL
	var moves := tip.length_squared() > STILL or shift.length_squared() > STILL or stepped
	var feet: Array[Transform3D] = []
	for leg in _footing.legs:
		feet.append(skeleton.get_bone_global_pose(leg[2]))
	if moves:
		var pivot := _under_feet(skeleton) + (_foot[0] + _foot[1]) / 2.0
		var turn := _basis(tip)
		var pelvis := skeleton.get_bone_global_pose(_pelvis)
		skeleton.set_bone_global_pose(_pelvis, Transform3D(turn * pelvis.basis, pivot + turn * (pelvis.origin - pivot) + shift))
	for i in 2:
		if unbend != Vector3.ZERO:
			# CHAIN begins with the lower and the upper back.
			var pose := skeleton.get_bone_global_pose(_bones[i])
			pose.basis = _basis(unbend) * pose.basis
			skeleton.set_bone_global_pose(_bones[i], pose)
	for i in _bones.size():
		if _turn[i].length_squared() <= STILL:
			continue
		var pose := skeleton.get_bone_global_pose(_bones[i])
		# On the ice there is nothing left for a head or an arm to whip against.
		pose.basis = _basis(_turn[i] * (1.0 - 0.85 * _down)) * pose.basis
		skeleton.set_bone_global_pose(_bones[i], pose)
	if moves:
		# Never through the ice, however he is bent. And once he is down he lies on it, not above it.
		var gone := _down * _down * (3.0 - 2.0 * _down)
		var clear := INF
		for part: Array in _kept:
			clear = minf(clear, (skeleton.get_bone_global_pose(part[0]) * (part[1] as Vector3)).y - float(part[2]))
		if _top >= 0:
			clear = minf(clear, (skeleton.get_bone_global_pose(_top) * _top_at).y - 0.03)
		if clear < 0.0 or gone > 0.0:
			var pelvis := skeleton.get_bone_global_pose(_pelvis)
			pelvis.origin.y -= clear if clear < 0.0 else clear * gone
			skeleton.set_bone_global_pose(_pelvis, pelvis)
		for i in 2:
			# His skates stay where they stood, or where his steps have put them, for as long as his legs reach. Once he is
			# going down they come with him.
			var foot := skeleton.get_bone_global_pose(_footing.legs[i][2])
			var planted := feet[i].origin + _foot[i]
			if _step[i] >= 0.0:
				planted.y += sin(minf(_step[i], 1.0) * PI) * STEP_HIGH
			var stays := planted.lerp(foot.origin, _down * lerpf(0.7, 0.1, front))
			# Out from under him, the other way from his shoulders, one a little further than the other.
			stays -= _down_way * (FEET_OUT + 0.12 * i) * gone * (1.0 - front)
			stays.y = maxf(stays.y, planted.y * (1.0 - _down))
			# Down, his skates are on the ice or near it, not in the air.
			stays.y = lerpf(stays.y, minf(stays.y, SKATES_DOWN), gone)
			_footing.move_end(skeleton, _footing.legs[i], Transform3D(feet[i].basis.slerp(foot.basis, _down), foot.origin), stays - foot.origin)
	# No blow bends his back or his neck further than they go.
	TrueJoints.column(skeleton)
	if _down > 0.0:
		_reach_for_ice(skeleton)
	if _is_down:
		_lay.resize(skeleton.get_bone_count())
		for bone in _lay.size():
			_lay[bone] = skeleton.get_bone_pose(bone)
	elif _rising > 0.0:
		var share := smoothstep(0.0, 1.0, _rising)
		var is_first := _gets_to.is_empty()
		if is_first:
			_gets_to.resize(_lay.size())
		for bone in _lay.size():
			var from := _lay[bone].basis.get_rotation_quaternion()
			var to := skeleton.get_bone_pose_rotation(bone)
			# An arm that has half a circle to go keeps going round the way it began.
			if to.dot(from if is_first else _gets_to[bone]) < 0.0:
				to = -to
			_gets_to[bone] = to
			skeleton.set_bone_pose_rotation(bone, to.slerpni(from, share).normalized())
			skeleton.set_bone_pose_position(bone, skeleton.get_bone_pose_position(bone).lerp(_lay[bone].origin, share))


## The pose he lost his feet in, whatever his legs would be doing by now.
func _hold_still(skeleton: Skeleton3D) -> void:
	if _stood.is_empty():
		for bone in skeleton.get_bone_count():
			_stood.append(skeleton.get_bone_pose(bone))
		return
	for bone in _stood.size():
		skeleton.set_bone_pose(bone, _stood[bone])
	if absf(hips_were) > BodyMotion.STILL_HIPS:
		# The way BodyMotion turned them: only his hips and his legs, not his back.
		var spine := skeleton.get_bone_global_pose(_bones[0])
		var pelvis := skeleton.get_bone_global_pose(_pelvis)
		pelvis.basis = Basis(Vector3.UP, -hips_were * smoothstep(0.0, 1.0, _down)) * pelvis.basis
		skeleton.set_bone_global_pose(_pelvis, pelvis)
		spine.origin = skeleton.get_bone_global_pose(_bones[0]).origin
		skeleton.set_bone_global_pose(_bones[0], spine)


## Falling, his arms go out to where he is going to land, and fold under him as he gets there.
func _reach_for_ice(skeleton: Skeleton3D) -> void:
	var gone := _down * _down * (3.0 - 2.0 * _down)
	var share := smoothstep(0.0, 1.0, _down / 0.85)
	for which in 2:
		var arm: PackedInt32Array = _footing._arm if which == 0 else _footing._top_arm
		var shoulder := skeleton.get_bone_global_pose(arm[0]).origin
		var hand := skeleton.get_bone_global_pose(arm[2])
		var side := _arm_side[which]
		# The arm on the side he falls to does most of it. Forwards and backwards both do.
		var uses := clampf(1.0 - absf(_down_way.x) + _down_way.x * side, 0.25, 1.0)
		var long := shoulder.distance_to(skeleton.get_bone_global_pose(arm[1]).origin) + skeleton.get_bone_global_pose(arm[1]).origin.distance_to(hand.origin)
		var out := (_down_way * 0.66 + Vector3.DOWN + Vector3(side * 0.34, 0, 0)).normalized()
		var palm := shoulder + out * long * ARM_OUT
		if palm.y < PALM:
			# The ice is nearer than his arm is long: the hand stays on it, out in front, and the elbow folds.
			palm = shoulder + (_down_way * 0.45 + Vector3(side * 0.34, 0, 0)) * long
			palm.y = PALM
		var to := hand.origin.lerp(palm, share * uses)
		# The other hand lies where it falls, on the ice and not in it.
		to.y = maxf(to.y, PALM * share)
		_footing.move_end(skeleton, arm, hand, to - hand.origin)


static func _basis(turn: Vector3) -> Basis:
	var angle := turn.length()
	return Basis(turn / angle, angle) if angle > 0.0001 else Basis()
