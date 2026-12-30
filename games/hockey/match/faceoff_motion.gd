class_name FaceoffMotion
extends SkeletonModifier3D
## What a body does at a faceoff, on top of the "draw" and "lined_up" animations: the centres settle and coil over the dot,
## one snaps the puck back with his whole body, the other goes after it and puts his shoulder in, and the wingers push off.
## It shows what the game decided and never decides anything.
##
## Put it before BodyMotion and SkaterFigure.Footing, which afterwards take care of skates and stick.

## Seconds before the drop at which the centres go down over the dot. The visitor has to be there first.
const DOWN_AT: Array[float] = [1.35, 1.75]
## Seconds after the drop at which a centre and a winger are back to skating.
const UP_AFTER := 0.42
const WING_UP_AFTER := 0.06
## Further from his place than this he is still on his way.
const NEAR := 1.1
## The animations that belong to it, and how long it takes to get into one or out of it.
const MOODS: Array[String] = ["draw", "lined_up"]
const EASE := 0.32
## Going into or out of these he eases from pose to pose: the stick is held too differently for the animations to be mixed.
const EASED: Array[String] = ["draw", "lined_up", "thighs", "trail"]
## Farther than this from the others, in radians, a key of an arm is rolled over.
const ROLLED := 1.2
const OVER := 0.95

## Seconds from the drop, and then: how far his hips go down and ahead (metres), how far his chest bends down and turns with
## the puck (radians), how far his blade goes ahead and with the puck, and how high it is lifted (metres).
const WAITS: Array[Array] = [
	[-3.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
	[-0.55, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
	[-0.12, 0.045, 0.05, 0.10, 0.0, 0.0, 0.0, 0.0],
	[0.0, 0.055, 0.06, 0.12, 0.0, 0.0, 0.0, 0.0],
]
## The ways to win one: snapped straight back, swept round wide, pulled out from between two bodies, and chopped at first.
const WINS: Array[Array] = [
	[
		[0.0, 0.055, 0.06, 0.12, 0.0, 0.0, 0.0, 0.0],
		[0.05, 0.075, 0.08, 0.16, -0.12, 0.0, 0.0, 0.0],
		[0.20, 0.06, -0.13, -0.10, 0.46, 0.0, 0.0, 0.0],
		[0.34, 0.03, -0.17, -0.20, 0.56, 0.0, 0.0, 0.0],
		[0.52, 0.02, -0.08, -0.08, 0.30, 0.0, 0.0, 0.0],
		[OVER, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
	],
	[
		[0.0, 0.055, 0.06, 0.12, 0.0, 0.0, 0.0, 0.0],
		[0.06, 0.09, 0.05, 0.18, -0.22, 0.0, 0.0, 0.0],
		[0.20, 0.10, -0.02, 0.10, 0.55, 0.0, 0.04, 0.0],
		[0.38, 0.06, -0.06, 0.0, 0.85, 0.0, 0.08, 0.0],
		[0.60, 0.02, -0.03, 0.0, 0.40, 0.0, 0.0, 0.0],
		[OVER, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
	],
	[
		[0.0, 0.055, 0.06, 0.12, 0.0, 0.0, 0.0, 0.0],
		[0.07, 0.08, 0.15, 0.20, 0.10, 0.0, 0.0, 0.0],
		[0.20, 0.09, 0.19, 0.22, 0.28, 0.0, 0.0, 0.0],
		[0.40, 0.06, 0.12, 0.10, 0.45, 0.0, 0.0, 0.0],
		[0.62, 0.03, 0.02, 0.02, 0.25, 0.0, 0.0, 0.0],
		[OVER, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
	],
	[
		[0.0, 0.055, 0.06, 0.12, 0.0, 0.0, 0.0, 0.0],
		[0.04, 0.05, 0.05, 0.06, -0.25, 0.0, 0.0, 0.05],
		[0.12, 0.09, 0.06, 0.20, 0.20, 0.0, 0.0, 0.0],
		[0.28, 0.04, -0.12, -0.05, 0.50, 0.0, 0.0, 0.0],
		[0.50, 0.02, -0.06, -0.04, 0.22, 0.0, 0.0, 0.0],
		[OVER, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
	],
]
## And to lose one: lunging after it, putting a shoulder into the winner, going for his stick, and caught too late.
const LOSES: Array[Array] = [
	[
		[0.0, 0.055, 0.06, 0.12, 0.0, 0.0, 0.0, 0.0],
		[0.07, 0.07, 0.09, 0.16, 0.10, 0.05, 0.06, 0.03],
		[0.17, 0.08, 0.16, 0.20, 0.30, 0.26, 0.14, 0.0],
		[0.32, 0.06, 0.20, 0.14, -0.22, 0.22, 0.10, 0.0],
		[0.52, 0.03, 0.11, 0.06, -0.26, 0.06, 0.0, 0.0],
		[OVER, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
	],
	[
		[0.0, 0.055, 0.06, 0.12, 0.0, 0.0, 0.0, 0.0],
		[0.08, 0.09, 0.12, 0.12, -0.20, 0.0, 0.0, 0.0],
		[0.22, 0.08, 0.24, 0.06, -0.50, 0.06, 0.0, 0.0],
		[0.42, 0.04, 0.22, -0.02, -0.55, 0.04, 0.0, 0.0],
		[0.64, 0.02, 0.08, 0.0, -0.25, 0.0, 0.0, 0.0],
		[OVER, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
	],
	[
		[0.0, 0.055, 0.06, 0.12, 0.0, 0.0, 0.0, 0.0],
		[0.06, 0.06, 0.08, 0.10, -0.15, 0.10, 0.0, 0.0],
		[0.16, 0.05, 0.12, 0.04, 0.25, 0.22, 0.10, 0.14],
		[0.30, 0.02, 0.12, -0.08, 0.40, 0.16, 0.12, 0.20],
		[0.50, 0.01, 0.06, -0.04, 0.15, 0.04, 0.0, 0.04],
		[OVER, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
	],
	[
		[0.0, 0.055, 0.06, 0.12, 0.0, 0.0, 0.0, 0.0],
		[0.12, 0.05, 0.05, 0.10, 0.0, 0.0, 0.0, 0.0],
		[0.24, 0.02, 0.02, -0.06, 0.20, 0.10, 0.10, 0.0],
		[0.40, -0.03, 0.02, -0.18, 0.48, 0.05, 0.08, 0.0],
		[0.60, -0.01, 0.0, -0.08, 0.25, 0.0, 0.0, 0.0],
		[OVER, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
	],
]
const WINGS: Array[Array] = [
	[-3.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
	[-0.5, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
	[-0.05, 0.05, 0.03, 0.08, 0.0, 0.0, 0.0, 0.0],
	[0.08, 0.08, 0.06, 0.14, 0.0, 0.0, 0.0, 0.0],
	[0.24, 0.02, 0.14, 0.20, 0.0, 0.10, 0.0, 0.03],
	[0.50, 0.0, 0.05, 0.08, 0.0, 0.0, 0.0, 0.0],
	[OVER, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
]
const PARTS := 7
## How quickly he follows the figures above, in a second. A draw is quick, and the wait before it isn't.
const PACE := 9.0
const SNAP_PACE := 34.0

## How far the blade goes from where it is held, in the world, and how high.
var reach := Vector2.ZERO
var lift := 0.0

var _footing: SkaterFigure.Footing
var _pelvis := -1
var _chest := -1
var _spine := -1
var _stick := -1
var _now := PackedFloat32Array()
var _ahead := Vector2.ZERO
var _turns := 1.0
var _roll := 0.0
## How he stands over the dot, from 0 when he isn't, and what is his own about this one.
var _stands := 0.0
var _salt := 0
var _id := 0
var _table: Array[Array] = []
var _made_for := []
var _slow := 1.0
## The turn of every joint, and where the hips were, when he left the last pose, and how much of that still shows.
var _from: Array[Quaternion] = []
var _from_at: Array[Vector3] = []
var _easing := 0.0


func _init(skeleton: Skeleton3D, footing: SkaterFigure.Footing) -> void:
	_footing = footing
	active = false
	_now.resize(PARTS)
	_pelvis = skeleton.find_bone("pelvis")
	_spine = skeleton.find_bone("spine")
	_chest = skeleton.find_bone("chest")
	_stick = skeleton.find_bone("stick")


## What someone does with himself before and just after a drop: one of the moods, or "" to skate. `at` is the time from the
## drop, below zero before it, and `off` how far he is from his place. `salt` is different for every faceoff there ever is.
static func mood(player: int, role: String, side: int, at: float, off: float, speed: float, salt: int) -> String:
	if role == "G":
		return ""
	var own := chance(player, salt, "down")
	if at >= 0.0:
		return "draw" if role == "C" and at < UP_AFTER * lerpf(0.8, 1.25, own) else ("lined_up" if role in ["LW", "RW"] and at < WING_UP_AFTER else "")
	if off > NEAR or speed > 2.5:
		return ""
	var left := -at
	if role == "C":
		if left < DOWN_AT[side] + 0.5 * own - 0.15:
			return "draw"
	elif role in ["LW", "RW"]:
		if left < 0.75 + 0.7 * own:
			return "lined_up"
	elif left < 0.5 + 0.5 * own:
		return ""
	# Standing about until then, each in the way he is used to.
	var habit := absi(hash([player, "waits"])) % 10
	return "thighs" if habit < 4 else ("trail" if habit < 7 else "easy")


## His right arm is nearly straight in this animation, and in some of its keys the forearm is rolled half a turn with the
## hand rolled back. The keys are right, but between two of them the stick goes up in the air. Those keys follow the others.
static func mend(clip: Animation) -> void:
	for track in clip.get_track_count():
		var keys := clip.track_get_key_count(track)
		if clip.track_get_type(track) != Animation.TYPE_ROTATION_3D or keys < 3:
			continue
		var turns: Array[Quaternion] = []
		for key in keys:
			turns.append(clip.track_get_key_value(track, key))
		# The turn that most of the others are near.
		var usual := turns[0]
		var most := -1
		for turn in turns:
			var near := turns.filter(func(other: Quaternion) -> bool: return other.angle_to(turn) < ROLLED).size()
			if near > most:
				most = near
				usual = turn
		if most == keys:
			continue
		var good := range(keys).filter(func(key: int) -> bool: return turns[key].angle_to(usual) < ROLLED)
		for key in keys:
			if key in good:
				continue
			var before: int = good[-1]
			var after: int = good[0]
			for other: int in good:
				if other < key:
					before = other
				elif other > key:
					after = other
					break
			var gap := posmod(after - before, keys)
			var share := float(posmod(key - before, keys)) / gap if gap > 0 else 0.0
			clip.track_set_key_value(track, key, turns[before].slerp(turns[after], share))


## Goes over from the pose he is in now to the next one, joint by joint, each the short way round.
func ease_from_here() -> void:
	var skeleton := get_skeleton()
	var turns: Array[Quaternion] = []
	var places: Array[Vector3] = []
	for bone in skeleton.get_bone_count():
		var turn := skeleton.get_bone_pose_rotation(bone)
		var place := skeleton.get_bone_pose_position(bone)
		if _easing > 0.0 and not _from.is_empty():
			# Still on his way from the one before.
			var share := _still_shows()
			turn = turn.slerp(_from[bone], share)
			place = place.lerp(_from_at[bone], share)
		turns.append(turn)
		places.append(place)
	_from = turns
	_from_at = places
	_easing = 1.0
	# From this frame on, also when he has nothing else to do at this faceoff.
	active = true


func is_easing() -> bool:
	return _easing > 0.0


func _still_shows() -> float:
	return smoothstep(0.0, 1.0, _easing)


## A number from 0 to 1 that belongs to this player at this faceoff, or with a salt of 0 to him at all of them.
static func chance(player: int, salt: int, what: String) -> float:
	return float(absi(hash([player, salt, what])) % 1000) / 999.0


## Half of it is how he always does it, and half how it goes this time.
func _own(what: String) -> float:
	return (chance(_id, 0, what) + chance(_id, _salt, what)) / 2.0


## Two of the ways above in a mixture of its own, each part of it a bit more or less than usual.
func _mix(ways: Array[Array], first: int) -> Array[Array]:
	var other := (first + 1 + int(chance(_id, _salt, "other") * 2.99)) % ways.size()
	var share := chance(_id, _salt, "share") * 0.45
	var mixed: Array[Array] = []
	for i in ways[first].size():
		var row: Array = []
		for part in PARTS + 1:
			var value := lerpf(ways[first][i][part], ways[other][i][part], share)
			if part > 0 and i > 0:
				value *= lerpf(0.7, 1.3, chance(_id, _salt, "part %d" % part))
			row.append(value)
		mixed.append(row)
	return mixed


## Which way he wins or loses this one. A puck that comes out slowly was fought for, and one that goes wide was swept.
func _way_for(wins: bool, way: Vector2, speed: float) -> int:
	var pick := chance(_id, _salt, "way") * 0.6 + chance(_id, 0, "way") * 0.4
	if wins:
		if speed < 5.2 and pick < 0.75:
			return 2
		if absf(way.dot(_ahead.orthogonal())) > 0.45 and pick < 0.7:
			return 1
		return 0 if pick < 0.6 else 3
	if speed < 5.2 and pick < 0.7:
		return 1
	return clampi(int((pick - 0.15) / 0.7 * 4.0), 0, 3)


## `at` as above, or INF when no faceoff is near. `last` is MatchDirector.last_draw().
func advance(skater: MatchDirector.Skater, at: float, last: Array, time: float) -> void:
	_easing = maxf(_easing - time / EASE, 0.0)
	var table: Array[Array] = []
	var won: int = last[0]
	var speed: float = (last[1] as Vector2).length()
	var way := (last[1] as Vector2).normalized()
	_salt = last[2]
	_id = skater.player.id
	if at < OVER and at > -3.0 and skater.down <= 0.0:
		if skater.role == "C":
			table = WAITS
			if at >= 0.0:
				var wins := skater.side == won
				if _made_for != [_id, _salt, wins]:
					_made_for = [_id, _salt, wins]
					_table = _mix(WINS if wins else LOSES, _way_for(wins, way, speed))
					_slow = lerpf(0.82, 1.22, chance(_id, _salt, "pace"))
				table = _table
		elif skater.role in ["LW", "RW"]:
			table = WINGS
	var draws: bool = skater.role == "C" and skater.mood == "draw"
	_stands = move_toward(_stands, 1.0 if draws else 0.0, time * 3.0)
	if table.is_empty() and not active and _easing <= 0.0:
		reach = Vector2.ZERO
		lift = 0.0
		return
	var seen := maxf(_stands, _easing)
	# His own pace: a longer or shorter coil before the drop, and a quicker or slower draw after it.
	var when := at / (_slow if at >= 0.0 else lerpf(0.7, 1.7, _own("coil")))
	var eager := lerpf(0.6, 1.35, _own("eager"))
	var rocks := lerpf(4.5, 9.0, _own("rocks"))
	for i in PARTS:
		var wanted := _read(table, when, i + 1) * (eager if at < 0.0 or skater.role != "C" else 1.0) if not table.is_empty() else 0.0
		if i == 2 and at < 0.0 and draws:
			# Never quite still: he rocks and looks for his moment.
			wanted += lerpf(0.01, 0.045, _own("rock")) * sin(at * rocks + TAU * chance(_id, _salt, "rock at"))
		_now[i] = lerpf(_now[i], wanted, 1.0 - exp(-(PACE if at < 0.0 or at > 0.5 else SNAP_PACE) * time))
		seen = maxf(seen, absf(_now[i]))
	active = seen > 0.002
	if at < 0.0 or at > OVER:
		_ahead = skater.facing
	var across := _ahead.orthogonal()
	if at >= 0.0 and way != Vector2.ZERO:
		_turns = clampf(way.dot(across) * 2.5, -1.0, 1.0)
		if absf(_turns) < 0.35:
			# Straight back: round to the side his stick is on.
			_turns = -0.6 if chance(_id, _salt, "round") < 0.7 else 0.6
	_roll = 0.0
	if draws and at < 0.0:
		_roll = lerpf(0.01, 0.055, _own("sway")) * sin(at * rocks * 0.45 + TAU * chance(_id, _salt, "sway at"))
	reach = _ahead * _now[4] + way * _now[5]
	lift = maxf(_now[6], 0.0)
	# He knocks his blade on the ice before he is ready: not at all, or up to three times.
	if draws and at < 0.0:
		var taps := int(_own("taps") * 3.99)
		var tap := -at - lerpf(0.55, 0.85, chance(_id, _salt, "tap at"))
		if tap > 0.0 and tap < taps * 0.3:
			lift += lerpf(0.04, 0.10, _own("tap")) * pow(sin(fposmod(tap, 0.3) / 0.3 * PI), 2.0)


func still() -> void:
	active = false
	_stands = 0.0
	_easing = 0.0
	_now.fill(0.0)
	reach = Vector2.ZERO
	lift = 0.0


static func _read(table: Array[Array], at: float, part: int) -> float:
	if at <= float(table[0][0]):
		return table[0][part]
	for i in range(1, table.size()):
		if at < float(table[i][0]):
			var from: Array = table[i - 1]
			return lerpf(from[part], table[i][part], smoothstep(0.0, 1.0, (at - float(from[0])) / (float(table[i][0]) - float(from[0]))))
	return table[-1][part]


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton := get_skeleton()
	if _easing > 0.0 and not _from.is_empty():
		var share := _still_shows()
		for bone in skeleton.get_bone_count():
			skeleton.set_bone_pose_rotation(bone, skeleton.get_bone_pose_rotation(bone).slerp(_from[bone], share))
			skeleton.set_bone_pose_position(bone, skeleton.get_bone_pose_position(bone).lerp(_from_at[bone], share))
	var to_local := skeleton.global_basis.orthonormalized().inverse()
	var ahead := to_local * Vector3(_ahead.x, 0, _ahead.y)
	var side := Vector3.UP.cross(ahead)
	var feet: Array[Transform3D] = []
	for leg in _footing.legs:
		feet.append(skeleton.get_bone_global_pose(leg[2]))
	var blade := _footing.blade_height(skeleton.get_bone_global_pose(_stick))
	var pelvis := skeleton.get_bone_global_pose(_pelvis)
	# Hips over the skates, which stay where they stand.
	# Lower or higher, wider or narrower, and with one skate in front of the other or not.
	pelvis.origin += ahead * _now[1] + side * _roll + Vector3.DOWN * (_now[0] + _stands * lerpf(-0.05, 0.05, _own("low")))
	var wide := _stands * lerpf(-0.07, 0.07, _own("wide"))
	var step := _stands * lerpf(-0.14, 0.14, _own("step"))
	pelvis.basis = Basis(Vector3.UP, _now[3] * _turns * 0.35) * pelvis.basis
	skeleton.set_bone_global_pose(_pelvis, pelvis)
	for i in 2:
		var foot := skeleton.get_bone_global_pose(_footing.legs[i][2])
		var apart := signf((feet[i].origin - feet[1 - i].origin).dot(side))
		_footing.move_end(skeleton, _footing.legs[i], Transform3D(feet[i].basis, foot.origin), feet[i].origin - foot.origin + side * wide * apart + ahead * step * (0.5 if i == 0 else -0.5))
	var bend := Basis(Vector3.UP, _now[3] * _turns * 0.35) * Basis(side, _now[2] * 0.5)
	for bone: int in [_spine, _chest]:
		var pose := skeleton.get_bone_global_pose(bone)
		pose.basis = bend * pose.basis
		skeleton.set_bone_global_pose(bone, pose)
	_footing.lay_stick(skeleton, blade)
