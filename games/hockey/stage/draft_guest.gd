class_name DraftGuest
extends CoachFigure
## The player who was just drafted, in 3D: suit trousers and shoes, and his new team's jersey on top. He walks onto the stage,
## waves and stays. How he moves was recorded (walk.res, made by tests/record_bon.gd of the franchise games), and is fitted to
## his own build here, with his feet where they were.

const WALK := preload("res://stage/walk.res")
## Bones that point the way of the next one. Everything else is turned as it was recorded.
const POINTS := {"upper_arm": "forearm", "forearm": "hand", "thigh": "shin", "shin": "foot", "index_1": "index_2", "index_2": "index_3", "middle_1": "middle_2", "middle_2": "middle_3", "ring_1": "ring_2", "ring_2": "ring_3", "little_1": "little_2", "little_2": "little_3", "thumb_1": "thumb_2", "thumb_2": "thumb_3"}

## For every bone of his: which one of the recording it follows, or -1, and how it lies before it is turned.
var _follows := PackedInt32Array()
var _lies: Array[Basis] = []
## Bones the recording doesn't have keep this turn to the one above them.
var _keeps: Array[Quaternion] = []
var _at: PackedFloat32Array = WALK.get_meta("at")
var _turns: Array = WALK.get_meta("turns")
var _hips: Array = WALK.get_meta("hips")
var _feet: Array = WALK.get_meta("feet")
var _places: Array = WALK.get_meta("places")
var _hip_high := 1.0
## The lower half of the jersey, made once.
static var _hem: ArrayMesh
var _flat := INF


## Everybody drafted wears number one.
func come(player: Player, team: Team, prints: JerseyPrints) -> void:
	var him := Player.from_dict(player.to_dict())
	him.number = 1
	him.looks["jersey_fit"] = "regular"
	him.gear["neck_guard"] = "no"
	him.gear["undershirt"] = "white"
	him.gear["visor"] = "none"
	dress_coach(him, team, prints)
	_tree.advance(0.4)
	_tree.active = false
	process_mode = Node.PROCESS_MODE_DISABLED
	for helper: SkeletonModifier3D in _skeleton.find_children("*", "SkeletonModifier3D", false, false):
		helper.active = false
	_learn()


func _dress_official(model: Node3D, is_referee: bool) -> Dictionary:
	var worn := super(model, is_referee)
	# The same jersey as in the games.
	var main := _coach_team.primary
	var accent := _coach_team.secondary
	if absf(accent.get_luminance() - main.get_luminance()) < 0.18:
		accent = Color(0.86, 0.87, 0.89) if main.get_luminance() < 0.5 else Color(0.08, 0.08, 0.1)
	var stripe := Color(0.86, 0.87, 0.89)
	if absf(stripe.get_luminance() - main.get_luminance()) < 0.18:
		stripe = _coach_team.secondary
	var shirt := ShaderMaterial.new()
	shirt.shader = JERSEY_SHADER
	shirt.set_shader_parameter("base_color", main)
	shirt.set_shader_parameter("stripe_color", stripe)
	shirt.set_shader_parameter("edge_color", accent)
	shirt.set_shader_parameter("print_color", accent)
	shirt.set_shader_parameter("crest", _prints.crest_for(_coach_team))
	shirt.set_shader_parameter("style", Team.JERSEYS.find(_coach_team.jersey))
	shirt.set_shader_parameter("grain", Rink.grain())
	shirt.set_shader_parameter("outline_color", _outline_for(accent, main, stripe))
	TeamArt.paint_jersey(shirt, _coach_team, true)
	var mesh: Array = MATERIALS["mesh"]
	shirt.set_shader_parameter("surface", mesh[0])
	shirt.set_shader_parameter("surface_size", mesh[1])
	shirt.set_shader_parameter("surface_strength", mesh[2])
	_jersey = shirt
	# The lower half that the coaches' jacket has is the hem of the jersey here. The logo is all on the upper half.
	_suit = shirt.duplicate()
	_suit.set_shader_parameter("show_front", false)
	worn["jersey"] = shirt
	worn["collar"] = _gear(accent, 0.8, 0.0, 0.003)
	for surface in _body.mesh.get_surface_count():
		var made_of := _body.mesh.surface_get_material(surface).resource_name
		if made_of in ["jersey", "collar"]:
			_body.set_surface_override_material(surface, worn[made_of])
	return worn


## A jersey hangs over the legs, which the coaches' jacket doesn't have to.
func _hang_skirt() -> void:
	var of_coaches := _skirt
	_skirt = _hem
	super()
	_hem = _skirt
	_skirt = of_coaches


## The jacket's lower half, wider, and moved by the shirt and the legs under it, so that no thigh comes through when he walks.
func _make_skirt(pelvis: int, spine: int) -> ArrayMesh:
	var arrays := super(pelvis, spine).surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	# What is under it, by height and side.
	var under: Array[Array] = []
	for surface in _body.mesh.get_surface_count():
		if not _body.mesh.surface_get_material(surface).resource_name in ["jersey", "pants"]:
			continue
		var worn := _body.mesh.surface_get_arrays(surface)
		var spots: PackedVector3Array = worn[Mesh.ARRAY_VERTEX]
		var parts: PackedVector2Array = worn[Mesh.ARRAY_TEX_UV2]
		var bones: PackedInt32Array = worn[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = worn[Mesh.ARRAY_WEIGHTS]
		var each := bones.size() / spots.size()
		for i in spots.size():
			if spots[i].y < SKIRT_FROM + 0.03 and spots[i].y > SKIRT_TO - 0.06 and parts[i].x <= 0.001:
				under.append([spots[i], bones.slice(i * each, i * each + each), weights.slice(i * each, i * each + each)])
	var all_bones := PackedInt32Array()
	var all_weights := PackedFloat32Array()
	for i in points.size():
		var at := points[i]
		# Everything within a hand's width has a say, what is nearest the most. That bridges the gap between the legs.
		var says := {}
		for one in under:
			var far := at.distance_squared_to(one[0])
			if far > 0.0081:
				continue
			var much := exp(-far / 0.0012)
			for k in (one[1] as PackedInt32Array).size():
				if one[2][k] > 0.0:
					says[one[1][k]] = float(says.get(one[1][k], 0.0)) + much * one[2][k]
		if says.is_empty():
			says[pelvis] = 1.0
		var order := says.keys()
		order.sort_custom(func(a: int, b: int) -> bool: return says[a] > says[b])
		var sum := 0.0
		for bone: int in order.slice(0, 4):
			sum += says[bone]
		for k in 4:
			all_bones.append(order[k] if k < order.size() else 0)
			all_weights.append(says[order[k]] / sum if k < order.size() else 0.0)
		var down := clampf((SKIRT_FROM - at.y) / (SKIRT_FROM - SKIRT_TO), 0.0, 1.0)
		var out := Vector3(at.x, 0.0, at.z).normalized()
		points[i] = at + out * (0.016 * smoothstep(0.0, 0.3, down) + 0.012 * down)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_BONES] = all_bones
	arrays[Mesh.ARRAY_WEIGHTS] = all_weights
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return made


## How his own bones lie next to those of the recording, both standing upright.
func _learn() -> void:
	var names: Array = Array(WALK.get_meta("names")).map(func(name: String) -> String: return name.replace("pinky", "little"))
	var theirs := {}
	# The recording has the American name for the small finger.
	for name: String in WALK.get_meta("rests"):
		theirs[name.replace("pinky", "little")] = WALK.get_meta("rests")[name]
	var model: Node3D = OFFICIAL_MODEL.instantiate()
	var upright: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	for bone in _skeleton.get_bone_count():
		var name := _skeleton.get_bone_name(bone)
		var same := upright.find_bone(name)
		_follows.append(names.find(name) if same >= 0 else -1)
		_keeps.append((upright.get_bone_rest(same) if same >= 0 else _skeleton.get_bone_rest(bone)).basis.get_rotation_quaternion())
		var mine := upright.get_bone_global_rest(same).basis.orthonormalized() if same >= 0 else Basis.IDENTITY
		if _follows[bone] >= 0:
			var side := name.right(2) if name.ends_with("_L") or name.ends_with("_R") else ""
			var short := name.trim_suffix(side)
			if short == "hand":
				mine = _palm(func(one: String) -> Vector3: return (theirs[one + side] as Transform3D).origin) * _palm(func(one: String) -> Vector3: return upright.get_bone_global_rest(upright.find_bone(one + side)).origin).inverse() * mine
			elif POINTS.has(short):
				var next: String = POINTS[short] + side
				var own := upright.get_bone_global_rest(upright.find_bone(next)).origin - upright.get_bone_global_rest(same).origin
				var wanted := (theirs[next] as Transform3D).origin - (theirs[name] as Transform3D).origin
				mine = Basis(Quaternion(own.normalized(), wanted.normalized())) * mine
		_lies.append(mine)
	# How high his hips are above his ankles, with his own legs.
	_hip_high = upright.get_bone_global_rest(upright.find_bone("pelvis")).origin.y - upright.get_bone_global_rest(upright.find_bone("foot_L")).origin.y
	model.free()
	for side in 2:
		for spot: Vector3 in _feet[side]:
			_flat = minf(_flat, spot.y)


## A hockey jersey is wide, and a raised elbow would drag all of it along. So he waves with the elbow low: from some way
## below level it goes up only a quarter as far. The forearm and the hand stay as recorded.
static func _lower(arm: Basis, along: Vector3) -> Basis:
	var way := (arm * along).normalized()
	if way.y <= -0.75:
		return arm
	var high := -0.75 + (way.y + 0.75) * 0.25
	var flat := Vector3(way.x, 0.0, way.z).normalized() * sqrt(1.0 - high * high)
	return Basis(Quaternion(way, Vector3(flat.x, high, flat.z))) * arm


## Which way a hand lies, from its knuckles.
static func _palm(where: Callable) -> Basis:
	var along: Vector3 = (where.call("middle_1") - where.call("hand")).normalized()
	var across: Vector3 = (where.call("index_1") - where.call("little_1")).slide(along).normalized()
	return Basis(across, along, across.cross(along))


## When he is at his mark.
static func arrives() -> float:
	return WALK.get_meta("arrives")


## The recording is over after a while. Then its last seconds go back and forth.
static func folded(clock: float) -> float:
	var end: float = (WALK.get_meta("at") as PackedFloat32Array)[-1]
	if clock <= end:
		return maxf(clock, 0.0)
	var since := fmod(clock - end, 6.0)
	return end - (since if since < 3.0 else 6.0 - since)


## Where he is then, on the floor.
func spot(clock: float) -> Vector3:
	var i := _before(folded(clock))
	return (_places[i][1] as Vector3).lerp(_places[i + 1][1], _share(i, folded(clock)))


func _before(time: float) -> int:
	return clampi(_at.bsearch(time) - 1, 0, _at.size() - 2)


func _share(i: int, time: float) -> float:
	return clampf((time - _at[i]) / maxf(_at[i + 1] - _at[i], 0.0001), 0.0, 1.0)


func show_at(clock: float) -> void:
	var time := folded(clock)
	var i := _before(time)
	var share := _share(i, time)
	var place := Transform3D(Basis(Vector3.UP, lerp_angle(_places[i][2], _places[i + 1][2], share)), (_places[i][1] as Vector3).lerp(_places[i + 1][1], share))
	# The recorded figure looks along z, this one the other way.
	transform = Transform3D(place.basis * Basis(Vector3.UP, PI), place.origin)
	var into := _skeleton.global_transform.affine_inverse() * (get_parent() as Node3D).global_transform * place
	var size := into.basis.get_scale().y
	var from: PackedVector4Array = _turns[i]
	var to: PackedVector4Array = _turns[i + 1]
	var rest: Vector3 = WALK.get_meta("rest_hip")
	var hips: Vector3 = (_hips[i] as Vector3).lerp(_hips[i + 1], share)
	var sole := into * Vector3(0, ANKLES, 0)
	var all: Array[Transform3D] = []
	for bone in _skeleton.get_bone_count():
		var above := _skeleton.get_bone_parent(bone)
		var under := all[above] if above >= 0 else Transform3D.IDENTITY
		var now := Transform3D(Basis(_keeps[bone]), _skeleton.get_bone_rest(bone).origin)
		if _follows[bone] >= 0:
			var a := from[_follows[bone]]
			var b := to[_follows[bone]]
			var turn := Quaternion(a.x, a.y, a.z, a.w).slerp(Quaternion(b.x, b.y, b.z, b.w), share)
			var lies := Basis(turn) * _lies[bone]
			if _skeleton.get_bone_name(bone).begins_with("upper_arm"):
				lies = _lower(lies, _skeleton.get_bone_rest(_skeleton.find_bone("forearm" + _skeleton.get_bone_name(bone).right(2))).origin)
			now.basis = under.basis.inverse() * lies
		if _skeleton.get_bone_name(bone) == "pelvis":
			# As low in his knees as the recorded man, for the length of his own legs.
			var high := sole.y + _hip_high * (hips.y - _flat) / (rest.y - _flat) - 0.004 * size
			now.origin = under.affine_inverse() * Vector3((into * hips).x, high, (into * hips).z)
		all.append(under * now)
		_skeleton.set_bone_pose_position(bone, now.origin)
		_skeleton.set_bone_pose_rotation(bone, now.basis.get_rotation_quaternion())
	_skeleton.force_update_all_bone_transforms()
	for side in 2:
		var letter: String = ["_L", "_R"][side]
		var goal: Vector3 = (_feet[side][i] as Vector3).lerp(_feet[side][i + 1], share)
		goal.y += ANKLES - _flat
		var leg := PackedInt32Array([_skeleton.find_bone("thigh" + letter), _skeleton.find_bone("shin" + letter), _skeleton.find_bone("foot" + letter)])
		var end := _skeleton.get_bone_global_pose(leg[2])
		BseLimb.move_end(_skeleton, leg, end, into * goal - end.origin)
	_skeleton.force_update_all_bone_transforms()
