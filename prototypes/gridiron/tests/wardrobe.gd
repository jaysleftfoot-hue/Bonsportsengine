extends SceneTree
## Puts football players of every build into a range of poses, makes pictures of them and measures their clothes as they are drawn.
## godot --path prototypes/gridiron --script res://tests/wardrobe.gd -- res://out/<folder> [measure] [sheet] [men=LT,HB] [poses=stand,squat] [views=front,side]
## sheet makes one picture a man: a column for every pose and a row for every view. zoom=knee|neck|waist|legs|torso|shoulder goes closer.

const MEN := [["LT", 77, 312], ["DT", 75, 325], ["RE", 77, 268], ["MLB", 74, 242], ["HB", 70, 215], ["TE", 77, 250], ["WR", 76, 205], ["CB", 71, 188], ["QB", 76, 222]]
## lean and head: how far the trunk goes forwards and the face comes up again. legs: left and right, thigh forwards, out to the side, and
## how far the knee is bent. arms: upper arm forwards, out, and the elbow. turn: the whole man round his sides, for lying. In degrees.
const POSES := {
	"stand": {"lean": 3, "legs": [[2, 4, 4], [2, 4, 4]], "arms": [[5, 14, 20], [5, 14, 20]]},
	"ready": {"lean": 32, "legs": [[48, 12, 62], [48, 12, 62]], "arms": [[10, 16, 60], [10, 16, 60]]},
	"sprint": {"lean": 16, "legs": [[78, 3, 105], [-22, 3, 28]], "arms": [[-55, 8, 85], [45, 8, 95]]},
	"heel": {"lean": 14, "legs": [[14, 3, 128], [38, 3, 40]], "arms": [[30, 8, 90], [-40, 8, 80]]},
	"squat": {"lean": 40, "legs": [[98, 14, 138], [98, 14, 138]], "arms": [[40, 20, 50], [40, 20, 50]]},
	"stance": {"lean": 72, "legs": [[62, 10, 98], [40, 10, 82]], "arms": [[75, 5, 15], [20, 15, 80]]},
	"lean": {"lean": 48, "legs": [[30, 8, 40], [-18, 8, 15]], "arms": [[60, 20, 30], [60, 20, 30]]},
	"reach": {"lean": 2, "legs": [[10, 4, 12], [-6, 4, 10]], "arms": [[165, 12, 15], [165, 12, 15]]},
	"wide": {"lean": 5, "legs": [[12, 18, 20], [0, 18, 20]], "arms": [[5, 92, 10], [5, 92, 10]]},
	"prone": {"lean": 0, "legs": [[5, 8, 70], [25, 14, 30]], "arms": [[150, 20, 30], [20, 30, 60]], "turn": 90},
	"back": {"lean": 0, "legs": [[60, 10, 100], [8, 10, 15]], "arms": [[10, 50, 40], [30, 20, 90]], "turn": -90},
}
const VIEWS := {"front": 0.0, "quarter": 38.0, "side": 90.0, "behind": 145.0, "back": 180.0}
const ZOOMS := {"whole": [5.2, 24.0], "knee": [2.6, 15.0], "neck": [2.4, 14.0], "waist": [2.6, 16.0], "legs": [3.2, 20.0], "torso": [3.0, 18.0], "shoulder": [2.4, 14.0]}
var _stage := Node3D.new()
var _camera := Camera3D.new()


func _initialize() -> void:
	_go.call_deferred()


static func _way(ahead: float, out: float, side: float) -> Vector3:
	return Vector3(side * sin(out), -cos(ahead) * cos(out), sin(ahead) * cos(out)).normalized()


## The 15 points of the physics for a pose, standing or lying on the ground.
static func points_of(body: BseAthlete, pose: Dictionary) -> PackedVector3Array:
	var p := PackedVector3Array()
	p.resize(BseAthlete.POINTS)
	for i in BseAthlete.POINTS:
		p[i] = BseAthlete.STAND[i] * body.size
	var s := PackedVector3Array(p)
	var lean := deg_to_rad(float(pose["lean"]))
	var hips := (s[9] + s[10]) * 0.5
	var trunk := Basis(Vector3.RIGHT, lean)
	for i in [0, 1, 2, 3, 4]:
		p[i] = hips + trunk * (s[i] - hips)
	p[2] = p[1] + trunk * Basis(Vector3.RIGHT, -lean * 0.45) * (s[2] - s[1])
	for i in 2:
		var side := 1.0 - 2.0 * i
		var arm: Array = pose["arms"][i]
		var ahead := deg_to_rad(float(arm[0]))
		p[5 + i] = p[3 + i] + trunk * _way(ahead, deg_to_rad(arm[1]), side) * s[3].distance_to(s[5])
		p[7 + i] = p[5 + i] + trunk * _way(ahead + deg_to_rad(float(arm[2])), deg_to_rad(float(arm[1]) * 0.6), side) * s[5].distance_to(s[7])
		var leg: Array = pose["legs"][i]
		var thigh := deg_to_rad(float(leg[0]))
		p[11 + i] = p[9 + i] + _way(thigh, deg_to_rad(leg[1]), side) * s[9].distance_to(s[11])
		p[13 + i] = p[11 + i] + _way(thigh - deg_to_rad(float(leg[2])), deg_to_rad(float(leg[1]) * 0.4), side) * s[11].distance_to(s[13])
	if pose.has("turn"):
		var over := Basis(Vector3.RIGHT, deg_to_rad(float(pose["turn"])))
		for i in p.size():
			p[i] = over * p[i]
	var low := INF
	for i in p.size():
		low = minf(low, p[i].y - body.ground[i])
	for i in p.size():
		p[i].y -= low
	return p


func _go() -> void:
	var words := OS.get_cmdline_user_args()
	var to := words[0]
	var some := {"men": PackedStringArray(), "poses": PackedStringArray(POSES.keys()), "views": PackedStringArray(["front", "side", "back"]), "zoom": PackedStringArray(["whole"])}
	for one in MEN:
		some["men"].append(one[0])
	for word in words:
		for key: String in some:
			if word.begins_with(key + "="):
				some[key] = word.trim_prefix(key + "=").split(",")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(to))
	get_root().add_child(_stage)
	_stage.add_child(Stadium.new())
	var show := PlayShow.new(PackedStringArray(["run", "seed=3"]))
	_stage.add_child(show)
	show.process_mode = Node.PROCESS_MODE_DISABLED
	for k in 5:
		await process_frame
	var crew: PlayCrew = show._crew
	for node in crew.men + _stage.find_children("*", "GridironSideline", true, false):
		node.visible = false
	crew.ball.visible = false
	_stage.add_child(_camera)
	_camera.current = true
	_camera.near = 0.05
	var found := {}
	for k in MEN.size():
		var row: Array = MEN[k]
		if not row[0] in some["men"]:
			continue
		var body := Man.new(row[0], row[1], row[2], {})
		body.team = k % 2
		body.id = k
		var man := crew._dressed(body, k, PlayCrew.clubs())
		man.wearer.eyes = Vector3.INF
		var size := Vector2i(460, 700) if some["zoom"][0] == "whole" else Vector2i(620, 620)
		get_root().size = size
		var sheet := Image.create(size.x * some["poses"].size(), size.y * some["views"].size(), false, Image.FORMAT_RGB8)
		for n in some["poses"].size():
			var pose: String = some["poses"][n]
			var p := points_of(body, POSES[pose])
			for i in 24:
				man.wearer.lay(p, false, 0.05)
				man.hang(0.05, Vector3.ZERO)
			await process_frame
			await process_frame
			if "measure" in words:
				_measured(man, row[0], pose, found)
			if "sheet" in words:
				for v in some["views"].size():
					_look(man, p, some["views"][v], some["zoom"][0])
					await process_frame
					await RenderingServer.frame_post_draw
					var image := get_root().get_texture().get_image()
					image.convert(Image.FORMAT_RGB8)
					sheet.blit_rect(image, Rect2i(Vector2i.ZERO, size), Vector2i(n * size.x, v * size.y))
		if "sheet" in words:
			sheet.save_jpg("%s/%s_%s.jpg" % [to, row[0], some["zoom"][0]], 0.92)
		man.queue_free()
		await process_frame
	if "measure" in words:
		_told(found)
	quit()


static func _middle(p: PackedVector3Array) -> Vector3:
	var box := AABB(p[0], Vector3.ZERO)
	for one in p:
		box = box.expand(one)
	return box.get_center() + Vector3.UP * 0.04


func _look(man: GridironFigure, p: PackedVector3Array, view: String, zoom: String) -> void:
	var at: Vector3 = {"whole": _middle(p), "knee": p[11], "neck": (p[3] + p[4]) * 0.5 + (p[2] - p[1]) * 0.25, "waist": (p[9] + p[10]) * 0.5 + (p[1] - p[0]) * 0.15, "legs": (p[9] + p[10]) * 0.25 + (p[11] + p[13]) * 0.25, "torso": (p[3] + p[4] + p[9] + p[10]) * 0.25, "shoulder": p[3]}[zoom]
	var turn := deg_to_rad(float(VIEWS[view]))
	_camera.fov = ZOOMS[zoom][1]
	_camera.position = at + Vector3(sin(turn), 0.10, cos(turn)).normalized() * float(ZOOMS[zoom][0])
	_camera.position.y = maxf(_camera.position.y, 0.12)
	_camera.look_at(at)


# --- Measuring ---

## A garment as it is drawn now: its points, where they were made (height in metres), corners and something to shoot rays at.
func _drawn(part: MeshInstance3D) -> Dictionary:
	var mesh := part.bake_mesh_from_current_skeleton_pose()
	var made := part.mesh.surface_get_arrays(0)
	var now := mesh.surface_get_arrays(0)
	var points := PackedVector3Array()
	for p: Vector3 in now[Mesh.ARRAY_VERTEX]:
		points.append(part.global_transform * p)
	var corners: PackedInt32Array = now[Mesh.ARRAY_INDEX]
	var normals := PackedVector3Array()
	normals.resize(points.size())
	for i in range(0, corners.size(), 3):
		# Clockwise is the front.
		var n := (points[corners[i + 2]] - points[corners[i]]).cross(points[corners[i + 1]] - points[corners[i]])
		for k in 3:
			normals[corners[i + k]] += n
	return {"points": points, "normals": normals, "corners": corners, "rest": made[Mesh.ARRAY_VERTEX], "uv": made[Mesh.ARRAY_TEX_UV], "uv2": made[Mesh.ARRAY_TEX_UV2], "color": made[Mesh.ARRAY_COLOR]}


static func _rays(part: Dictionary, keep: Callable) -> TriangleMesh:
	var faces := PackedVector3Array()
	var middle := Vector3.ZERO
	for p: Vector3 in part["points"]:
		middle += p / part["points"].size()
	var corners: PackedInt32Array = part["corners"]
	for i in range(0, corners.size(), 3):
		if keep.call(part, corners[i]) and keep.call(part, corners[i + 1]) and keep.call(part, corners[i + 2]):
			for k in 3:
				faces.append(part["points"][corners[i + k]])
	# Some parts were made with their corners the other way round.
	var out := 0.0
	for i in range(0, faces.size(), 3):
		out += (faces[i + 2] - faces[i]).cross(faces[i + 1] - faces[i]).dot(faces[i] - middle)
	if out < 0.0:
		for i in range(0, faces.size(), 3):
			var kept := faces[i + 1]
			faces[i + 1] = faces[i + 2]
			faces[i + 2] = kept
	var made := TriangleMesh.new()
	made.create_from_faces(faces)
	return made


## Where a ray goes through a garment first: how far, and whether from its inside.
static func _hit(at: TriangleMesh, from: Vector3, way: Vector3, far: float) -> Array:
	var hit := at.intersect_ray(from, way)
	if hit.is_empty():
		return []
	var off := from.distance_to(hit["position"])
	if off > far:
		return []
	var faces := at.get_faces()
	var i: int = hit["face_index"] * 3
	var n := (faces[i + 2] - faces[i]).cross(faces[i + 1] - faces[i])
	return [off, n.dot(way) > 0.0]


## How much of the `under` part comes out of the `over` part: [points under it, points that came out, the furthest, in metres].
func _comes_out(under: Dictionary, keep: Callable, over: TriangleMesh, deep := 0.06) -> Array:
	var covered := 0
	var out := 0
	var worst := 0.0
	for i in under["points"].size():
		var n: Vector3 = under["normals"][i].normalized()
		if n == Vector3.ZERO or not keep.call(under, i):
			continue
		var p: Vector3 = under["points"][i]
		var ahead := _hit(over, p, n, deep)
		if not ahead.is_empty() and ahead[1]:
			covered += 1
			continue
		var behind := _hit(over, p, -n, deep)
		if behind.is_empty() or behind[1]:
			continue
		covered += 1
		if behind[0] > 0.0003:
			out += 1
			worst = maxf(worst, behind[0])
	return [covered, out, worst]


func _add(found: Dictionary, what: String, who: String, pose: String, one: Array) -> void:
	if not found.has(what):
		found[what] = []
	found[what].append([who, pose, one])


func _measured(man: GridironFigure, who: String, pose: String, found: Dictionary) -> void:
	var all := func(_part: Dictionary, _i: int) -> bool: return true
	var parts := {}
	for name: String in ["shirt", "trousers_short", "belt", "stirrup_L", "stirrup_R", "arms"]:
		if man._parts.has(name) and man._parts[name].visible and man._parts[name].mesh:
			parts[name] = _drawn(man._parts[name])
	var shirt: Dictionary = parts["shirt"]
	var legs: Dictionary = parts["trousers_short"]
	var low := 1.120
	var shown := func(part: Dictionary, i: int) -> bool: return 1.0 - part["uv"][i].y > low
	var trousers := _rays(legs, all)
	var cloth := _rays(shirt, shown)
	for name: String in ["stirrup_L", "stirrup_R"]:
		if parts.has(name):
			_add(found, "sock through trousers", who, pose, _comes_out(parts[name], all, trousers))
	_add(found, "arm through sleeve", who, pose, _comes_out(parts["arms"], func(part: Dictionary, i: int) -> bool: return absf(part["rest"][i].x) > 0.20, _rays(shirt, func(part: Dictionary, i: int) -> bool: return 1.0 - part["uv2"][i].y > 0.02), 0.03))
	_add(found, "chest and neck through shirt", who, pose, _comes_out(parts["arms"], func(part: Dictionary, i: int) -> bool: return absf(part["rest"][i].x) <= 0.20, cloth))
	# The strap itself: buckle and loops stand on it.
	var strap := _rays(parts["belt"], func(part: Dictionary, i: int) -> bool: return part["color"][i].g < 0.1)
	var near := func(part: Dictionary, i: int) -> bool: return part["rest"][i].y > low and part["rest"][i].y < 1.140
	_add(found, "shirt through belt", who, pose, _comes_out(shirt, near, strap, 0.03))
	_add(found, "trousers through belt", who, pose, _comes_out(legs, func(part: Dictionary, i: int) -> bool: return part["rest"][i].y > 1.116 and part["rest"][i].y < 1.140, strap, 0.03))
	# The head, with its neck, has other shapes than the bodies, but hangs on the same bones.
	var head := _drawn(man.looks.head)
	_add(found, "neck through collar", who, pose, _comes_out(head, func(part: Dictionary, i: int) -> bool: return part["rest"][i].y < 1.66, cloth, 0.05))
	var neck := _rays(head, func(part: Dictionary, i: int) -> bool: return part["rest"][i].y < 1.72)
	var bones := man.skeleton
	var place := func(bone: String, up: float) -> Vector3:
		var own := bones.global_transform * bones.get_bone_global_pose(bones.find_bone(bone))
		return own.origin + own.basis.y.normalized() * up
	var from: Vector3 = place.call("neck", 0.0)
	var up: Vector3 = (place.call("head", 0.0) - from).normalized()
	var ahead: Vector3 = bones.global_transform.basis * bones.get_bone_global_pose(bones.find_bone("chest")).basis * bones.get_bone_global_rest(bones.find_bone("chest")).basis.inverse() * Vector3.BACK
	var gaps := {"collar off the neck, behind and beside": [0, 0.0, 0.0], "collar off the neck, in front": [0, 0.0, 0.0]}
	for i in shirt["points"].size():
		# The outer row of the edge: the row turned inside is at the same distance but lower.
		if shirt["color"][i].g > 0.004 or shirt["rest"][i].y < 1.40:
			continue
		var p: Vector3 = shirt["points"][i]
		var middle := from + up * clampf((p - from).dot(up), 0.0, 0.08)
		var hit := neck.intersect_ray(p, (middle - p).normalized())
		if hit.is_empty() or p.distance_to(hit["position"]) > p.distance_to(middle):
			continue
		var gap := p.distance_to(hit["position"])
		var one: Array = gaps["collar off the neck, in front" if (p - middle).normalized().dot(ahead.normalized()) > 0.6 else "collar off the neck, behind and beside"]
		one[0] += 1
		one[1] += gap
		one[2] = maxf(one[2], gap)
	for what: String in gaps:
		if gaps[what][0] > 0:
			_add(found, what, who, pose, gaps[what])
	# The belt: from the inside of the strap to the cloth under it.
	var both := [trousers, cloth]
	var hips: Vector3 = place.call("pelvis", 0.0)
	var upright: Vector3 = ((parts["belt"]["points"] as PackedVector3Array)[0] - hips)
	var gap := [0, 0.0, 0.0]
	var basis: Basis = (bones.global_transform.basis * bones.get_bone_global_pose(bones.find_bone("pelvis")).basis * bones.get_bone_global_rest(bones.find_bone("pelvis")).basis.inverse()).orthonormalized()
	for i in parts["belt"]["points"].size():
		if parts["belt"]["color"][i].g > 0.1:
			continue
		var p: Vector3 = parts["belt"]["points"][i]
		var middle: Vector3 = hips + basis.y * (p - hips).dot(basis.y)
		var way: Vector3 = (middle - p).normalized()
		var best := INF
		for under: TriangleMesh in both:
			var hit := under.intersect_ray(p - way * 0.012, way)
			if not hit.is_empty():
				best = minf(best, maxf((hit["position"] as Vector3).distance_to(p - way * 0.012) - 0.012, 0.0))
		if best < 0.15:
			gap[0] += 1; gap[1] += best; gap[2] = maxf(gap[2], best)
	_add(found, "belt off the cloth", who, pose, gap)
	_add(found, "belly and back outside the solid body", who, pose, _outside(shirt, man, who))


## How far the shirt between belt and pads stands off the solid trunk of the physics.
func _outside(shirt: Dictionary, man: GridironFigure, who: String) -> Array:
	var body: BseAthlete
	for k in MEN.size():
		if MEN[k][0] == who:
			body = Man.new(MEN[k][0], MEN[k][1], MEN[k][2], {})
	var bones := man.skeleton
	var at := func(bone: String) -> Vector3: return bones.global_transform * bones.get_bone_global_pose(bones.find_bone(bone)).origin
	var hips: Vector3 = (at.call("thigh_L") + at.call("thigh_R")) * 0.5
	var chest: Vector3 = (at.call("upper_arm_L") + at.call("upper_arm_R")) * 0.5
	var far := [0, 0.0, 0.0]
	for i in shirt["points"].size():
		var high: float = shirt["rest"][i].y
		if high < 1.10 or high > 1.36 or absf(shirt["rest"][i].x) > 0.21:
			continue
		var p: Vector3 = shirt["points"][i]
		var off := p.distance_to(Geometry3D.get_closest_point_to_segment(p, hips, chest)) - body.thick[0]
		far[0] += 1; far[1] += maxf(off, 0.0); far[2] = maxf(far[2], off)
	return far


func _told(found: Dictionary) -> void:
	print("WARDROBE millimetres; share is how much of what should be covered came out")
	for what: String in found:
		var through := "through" in what
		var covered := 0.0
		var out := 0.0
		var worst := [0.0, "", ""]
		var bad := 0
		for one: Array in found[what]:
			covered += one[2][0]
			out += one[2][1]
			bad += int(one[2][2] > 0.002)
			if one[2][2] > worst[0]:
				worst = [one[2][2], one[0], one[1]]
		if through:
			print("WARDROBE %-40s %6.2f %% out, worst %5.1f (%s, %s), seen in %d of %d" % [what, 100.0 * out / maxf(covered, 1.0), worst[0] * 1000.0, worst[1], worst[2], bad, found[what].size()])
		else:
			print("WARDROBE %-40s mean %5.1f, worst %5.1f (%s, %s)" % [what, 1000.0 * out / maxf(covered, 1.0), worst[0] * 1000.0, worst[1], worst[2]])
