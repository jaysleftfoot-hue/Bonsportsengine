extends SceneTree
## Looks for things that go through each other in what is DRAWN: every visible mesh, skinned on the processor with the weights the renderer
## has, against the drawn ball, the ground, the man's other parts, his own clothes and other men. Run it with clip_check.sh.
## Words: skins (needs a window; writes out/clip_skins.bin) | run|pass seeds=2,10 [every=6] [after=2.5] [noball] [nomen] [rows=file]  after= beyond 2.5 also looks at the getting up.

const CACHE := "res://out/clip_skins.bin"
const CELL := 0.07
## In millimetres: what counts as in, and as off.
const LIMITS: Array[int] = [5, 10, 20]
## The same for jumps, which are big whenever somebody runs.
const JUMPS: Array[int] = [50, 100, 200]

var crew: PlayCrew
var snap: Snap
var kind := "run"
var seeds: Array[int] = []
var every := 6
var after := 2.5
var until := 9.0
var ball_on := true
var men_on := true
var n := 0
var tick := 0
var skins := {}
var saving := false
var unknown := {}
var shapes: Array[Worn] = []
var oval := Oval.new()
## key: [worst, seed, time, looks, over 5, over 10, over 20, who]
var deep := {}
var gaps := {}
var jumps := {}
var rows: FileAccess
var was := {}


## The drawn football: a spindle round its own x, with the same formula as GridironFigure.football().
class Oval:
	const S := 0.004
	const M := 64
	var table := PackedFloat32Array()
	var skin := PackedVector3Array()
	func _init() -> void:
		var line := PackedVector2Array()
		for i in 161:
			var x := 1.0 - pow(1.0 - i / 160.0, 2.0)
			line.append(Vector2(x * 0.140, 0.085 * pow(maxf(1.0 - x * x, 0.0), 0.72)))
		for a in M:
			for r in M:
				var p := Vector2(a * S, r * S)
				var best := 9.0
				for i in 160:
					best = minf(best, Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1]).distance_squared_to(p))
				var u := p.x / 0.140
				table.append(sqrt(best) * (-1.0 if u < 1.0 and p.y < 0.085 * pow(1.0 - u * u, 0.72) else 1.0))
		for i in 17:
			var x := -0.98 + i * 0.1225
			var w := 0.085 * pow(1.0 - x * x, 0.72)
			var many := maxi(int(w * 220.0), 4)
			for k in many:
				var t := TAU * (k + 0.5 * (i % 2)) / many
				skin.append(Vector3(x * 0.140, cos(t) * w, sin(t) * w))
	## How far a point of its own space is outside what is drawn, in metres.
	func outside(own: Vector3) -> float:
		var a := absf(own.x) / S
		var r := sqrt(own.y * own.y + own.z * own.z) / S
		if a > M - 2 or r > M - 2:
			return Vector2(maxf(a * S - 0.14, 0.0), maxf(r * S - 0.085, 0.0)).length()
		var i := int(a); var k := int(r)
		var u := a - i; var w := r - k
		var at := i * M + k
		return lerpf(lerpf(table[at], table[at + 1], w), lerpf(table[at + M], table[at + M + 1], w), u)


## Everything one man wears that can be seen.
class Worn:
	var sk: Skeleton3D
	var binds: Array[Transform3D] = []
	var bones := PackedInt32Array()
	var now: Array[Transform3D] = []
	## [group, bind, middle in the model's rest, radius, points, normals, indices4, weights4]
	var chunks: Array = []
	## By group: [points, normals, indices, weights], thinned out.
	var coarse := {}
	## By mesh: [points, normals, indices, weights, cells], all of them, for what lies under what.
	var whole := {}
	## [name, inner points, inner indices, inner weights, outer points, outer normals, outer indices, outer weights, how far under as made]
	var layers: Array = []
	## The rim of the collar and the neck: [points, indices, weights, neck points, neck indices, neck weights, gaps as made]
	var collar: Array = []
	## What swings by itself: [number of its bind, node].
	var swings: Array = []
	func pose() -> void:
		for one: Array in swings: binds[one[0]] = (one[1] as Node3D).transform
		var world := sk.global_transform
		now.resize(binds.size())
		var got := {}
		for i in binds.size():
			var b := bones[i]
			if not got.has(b): got[b] = world * sk.get_bone_global_pose(b)
			now[i] = (got[b] as Transform3D) * binds[i]
	func laid(points: PackedVector3Array, which: PackedInt32Array, much: PackedFloat32Array) -> PackedVector3Array:
		var out := PackedVector3Array()
		out.resize(points.size())
		for i in points.size():
			var p := points[i]
			var k := i * 4
			var w := much[k]
			if w > 0.995:
				out[i] = now[which[k]] * p
				continue
			var q := now[which[k]] * p * w
			for j in range(k + 1, k + 4):
				w = much[j]
				if w > 0.0: q += now[which[j]] * p * w
			out[i] = q
		return out
	func turned(normals: PackedVector3Array, which: PackedInt32Array, much: PackedFloat32Array) -> PackedVector3Array:
		var out := PackedVector3Array()
		out.resize(normals.size())
		for i in normals.size():
			var q := now[which[i * 4]].basis * normals[i] * much[i * 4]
			if much[i * 4 + 1] > 0.0: q += now[which[i * 4 + 1]].basis * normals[i] * much[i * 4 + 1]
			out[i] = q.normalized()
		return out


func _initialize() -> void:
	for word in OS.get_cmdline_user_args():
		if word in ["run", "pass"]: kind = word
		elif word == "skins": saving = true; seeds = [2]
		elif word == "noball": ball_on = false
		elif word == "nomen": men_on = false
		elif word.begins_with("seeds="):
			for s in word.trim_prefix("seeds=").split(","): seeds.append(int(s))
		elif word.begins_with("every="): every = int(word.trim_prefix("every="))
		elif word.begins_with("after="): after = float(word.trim_prefix("after="))
		elif word.begins_with("until="): until = float(word.trim_prefix("until="))
		elif word.begins_with("rows="): rows = FileAccess.open("res://out/" + word.trim_prefix("rows="), FileAccess.WRITE)
	if not saving:
		if not FileAccess.file_exists(CACHE):
			print("CLIP no skins: run with the word skins in a window first"); quit(2); return
		skins = FileAccess.open(CACHE, FileAccess.READ).get_var()
	_start()


func _start() -> void:
	if crew: crew.queue_free()
	snap = Snap.new(seeds[0], kind)
	crew = PlayCrew.new(snap)
	root.add_child(crew)
	n = 0
	tick = 0
	shapes.clear()
	was.clear()


func _process(_d: float) -> bool:
	n += 1
	if n < 4: return false
	if n == 4:
		var at := Time.get_ticks_usec()
		for man in crew.men: shapes.append(_undress(man))
		if _new: FileAccess.open(WORN, FileAccess.WRITE).store_var(_kept); _new = false
		_spent("undress", at)
		if saving:
			FileAccess.open(CACHE, FileAccess.WRITE).store_var(skins)
			print("CLIP skins of %d surfaces saved" % skins.size())
			quit()
			return true
		if not unknown.is_empty(): print("CLIP WARNING no saved skin for: ", unknown.keys())
	for k in 4:
		if _look(): return false
	return false


func _look() -> bool:
	var at := Time.get_ticks_usec()
	crew.remember(); snap.step()
	at = _spent("step", at)
	crew.draw(1.0, 1.0 / 60)
	at = _spent("draw", at)
	tick += 1
	var all := men_on and tick % every == 0
	for i in shapes.size():
		if all or (ball_on and snap.crowd.men[i].middle.distance_to(snap.ball.at) < 1.6): shapes[i].pose()
	at = _spent("pose", at)
	if ball_on: _ball()
	at = _spent("ball", at)
	_flicker()
	at = _spent("flicker", at)
	if all: _men()
	at = _spent("men", at)
	if all: _clothes()
	at = _spent("clothes", at)
	if snap.over >= 0.0 and snap.time > snap.over + after or snap.time > until:
		print("CLIP %s %d: %s, over at %.2f, looked until %.2f" % [kind, seeds[0], snap.result, snap.over, snap.time])
		seeds.pop_front()
		if seeds.is_empty():
			_tell()
			quit()
		else: _start()
		return true
	return false


# --- What he wears ---

func _side(group: String) -> String:
	return group.right(2) if group.right(2) in ["_L", "_R"] else ""


const HAND: Array[String] = ["palm", "thumb", "index", "middle", "ring", "pinky"]


func _plain(group: String) -> String:
	var base := group.trim_suffix(_side(group))
	return "hand" if base in HAND else base


func _group(mesh: String, bone: String) -> String:
	var side := _side(bone)
	var base := bone.trim_suffix(side)
	if mesh == "shirt": return "sleeve" + side if base in ["upper_arm", "forearm"] else "shirt"
	if mesh.begins_with("trousers"): return "trouser leg" + side if base in ["thigh", "shin"] else "trouser seat"
	if mesh == "Head": return "face"
	if mesh.begins_with("cleats"): return "shoe" + side
	if mesh.begins_with("stirrup"): return "sock" + side
	if mesh == "belt" or mesh == "towel": return mesh
	if mesh.begins_with("wristband") or mesh.begins_with("elbow"): return "forearm" + side if base != "upper_arm" else "upper arm" + side
	if base in ["forearm", "twist"]: return "forearm" + side
	if base == "upper_arm": return "upper arm" + side
	if base == "hand": return "palm" + side
	for f in ["thumb", "index", "middle", "ring", "pinky"]:
		if base.begins_with(f): return f + side
	return "neck"


var _kept := {}
const WORN := "res://out/clip_worn.bin"


## Working out what a man wears takes two seconds, so it is kept for the next play and the next run, as long as his clothes stay the same.
func _undress(man: GridironFigure) -> Worn:
	if _kept.is_empty() and FileAccess.file_exists(WORN): _kept = FileAccess.open(WORN, FileAccess.READ).get_var()
	var key := [man is GridironOfficial]
	for part: MeshInstance3D in man.find_children("*", "MeshInstance3D", true, false):
		if not part.is_visible_in_tree(): continue
		var mat := part.material_override as ShaderMaterial
		key.append(str(part.name).get_slice("@", 0))
		for s in part.mesh.get_surface_count(): key.append(hash(part.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]))
		if mat: for what in ["strong", "under_sleeve", "gloved", "outward", "part", "size"]: key.append(str(mat.get_shader_parameter(what)))
	var number := hash(key)
	if not saving and _kept.has(number):
		var made := Worn.new()
		made.sk = man.skeleton
		_dressed_in(man, made)
		made.chunks = _kept[number][0]; made.coarse = _kept[number][1]; made.layers = _kept[number][2]; made.collar = _kept[number][3]
		return made
	var made := _take_off(man)
	_kept[number] = [made.chunks, made.coarse, made.layers, made.collar]
	_new = not saving
	return made


var _new := false


func _dressed_in(man: GridironFigure, made: Worn) -> void:
	for part: MeshInstance3D in man.find_children("*", "MeshInstance3D", true, false):
		if part.is_visible_in_tree(): _binds(part, made)


## Its bones; false when it hangs on none.
func _binds(part: MeshInstance3D, made: Worn) -> bool:
	var hung := part.get_parent() as BoneAttachment3D
	if part.skin:
		for i in part.skin.get_bind_count():
			made.binds.append(part.skin.get_bind_pose(i))
			var b := made.sk.find_bone(part.skin.get_bind_name(i))
			made.bones.append(b if b >= 0 else part.skin.get_bind_bone(i))
	elif hung:
		if hung.bone_name == "pelvis": made.swings.append([made.binds.size(), part])
		made.binds.append(part.transform)
		made.bones.append(made.sk.find_bone(hung.bone_name))
	else: return false
	return true


func _take_off(man: GridironFigure) -> Worn:
	var made := Worn.new()
	made.sk = man.skeleton
	var gathered := {}
	var rim := {}
	for part: MeshInstance3D in man.find_children("*", "MeshInstance3D", true, false):
		if not part.is_visible_in_tree(): continue
		var hung := part.get_parent() as BoneAttachment3D
		var name := str(part.name)
		var first := made.binds.size()
		if not _binds(part, made): continue
		var mat := part.material_override as ShaderMaterial
		var file := mat.shader.resource_path.get_file() if mat and mat.shader else ""
		for s in part.mesh.get_surface_count():
			var arrays := part.mesh.surface_get_arrays(s)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var which := PackedInt32Array()
			var much := PackedFloat32Array()
			if part.skin:
				var key := hash(points)
				if saving: skins[key] = [arrays[Mesh.ARRAY_BONES], arrays[Mesh.ARRAY_WEIGHTS]]
				if not skins.has(key):
					unknown[name] = true
					skins[key] = [arrays[Mesh.ARRAY_BONES], arrays[Mesh.ARRAY_WEIGHTS]]
				which = skins[key][0]; much = skins[key][1]
			if name == "shirt": rim = _rim(points, arrays[Mesh.ARRAY_INDEX])
			# How much of the surface each point stands for.
			var areas := {}
			var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(points.size()))
			for t in range(0, order.size(), 3):
				var size := (points[order[t + 1]] - points[order[t]]).cross(points[order[t + 2]] - points[order[t]]).length() / 6.0
				for k in 3:
					var cell := Vector3i((points[order[t + k]] * 2000.0).round())
					areas[cell] = areas.get(cell, 0.0) + size
			var seen := {}
			for i in points.size():
				var p := points[i]
				var cell := Vector3i((p * 2000.0).round())
				if seen.has(cell): continue
				seen[cell] = true
				# What the shaders leave out.
				if name == "shirt" and p.y < 1.088 and not man is GridironOfficial: continue
				if file == "helmet.gdshader":
					var at := p / (mat.get_shader_parameter("size") as Vector3)
					var low := smoothstep(-0.25, -0.75, at.y)
					if minf(0.30 - at.y - 0.10 * absf(at.x), at.z - lerpf(0.42, 0.62, low)) > 0.0 or at.y < -0.80 + 0.22 * smoothstep(-0.2, -0.9, at.z): continue
				var bind := first
				var i4 := [first, first, first, first]
				var w4 := [1.0, 0.0, 0.0, 0.0]
				if part.skin:
					var top := 0
					for k in range(1, 4):
						if much[i * 4 + k] > much[i * 4 + top]: top = k
					for k in 4:
						var from := i * 4 + (top if k == 0 else 0 if k == top else k)
						i4[k] = first + which[from]
						w4[k] = much[from]
					bind = i4[0]
				var bone := made.sk.get_bone_name(made.bones[bind])
				var group := _group(name, bone)
				if hung:
					group = "towel" if bone == "pelvis" else "helmet"
				p += normals[i] * _puffed(file, mat, arrays, i)
				var chunk := "%s %d %s" % [group, bind, Vector3i((p / CELL).floor())]
				if not gathered.has(chunk):
					gathered[chunk] = [group, bind, Vector3.ZERO, 0.0, PackedVector3Array(), PackedVector3Array(), PackedInt32Array(), PackedFloat32Array()]
				var into: Array = gathered[chunk]
				into[4].append(p); into[5].append(normals[i]); into[6].append_array(i4); into[7].append_array(w4)
				var kept := name.get_slice("_", 0)
				if kept in ["shirt", "trousers", "stirrup", "arms", "Head", "cleats"]:
					if not made.whole.has(kept): made.whole[kept] = [PackedVector3Array(), PackedVector3Array(), PackedInt32Array(), PackedFloat32Array(), {}]
					var all: Array = made.whole[kept]
					all[4].get_or_add(Vector3i((p / 0.02).floor()), []).append(all[0].size())
					all[0].append(p); all[1].append(normals[i]); all[2].append_array(i4); all[3].append_array(w4)
					if rim.has(cell) and name == "shirt":
						if made.collar.is_empty(): made.collar = [PackedVector3Array(), PackedInt32Array(), PackedFloat32Array()]
						made.collar[0].append(p); made.collar[1].append_array(i4); made.collar[2].append_array(w4)
				# Thinned: one point for every 24 mm.
				if not made.coarse.has(group): made.coarse[group] = [PackedVector3Array(), PackedVector3Array(), PackedInt32Array(), PackedFloat32Array(), {}, PackedFloat32Array()]
				var thin: Array = made.coarse[group]
				var wide := 0.012 if group.get_slice("_", 0) in HAND else 0.024
				var spot := [Vector3i((p / wide).floor()), Vector3i((normals[i] * 1.5).round())]
				if thin[4].has(spot): thin[5][thin[4][spot]] += areas.get(cell, 0.0)
				else:
					thin[4][spot] = thin[5].size()
					thin[5].append(areas.get(cell, 0.0))
					thin[0].append(p); thin[1].append(normals[i]); thin[2].append_array(i4); thin[3].append_array(w4)
	for chunk: Array in gathered.values():
		var middle := Vector3.ZERO
		for p: Vector3 in chunk[4]: middle += p / chunk[4].size()
		var far := 0.0
		for p: Vector3 in chunk[4]: far = maxf(far, p.distance_to(middle))
		chunk[2] = middle; chunk[3] = far
		made.chunks.append(chunk)
	if not saving and not man is GridironOfficial:
		for pair: Array in [["sock through the trousers", "stirrup", "trousers"], ["arm or neck through the shirt", "arms", "shirt"], ["sock through the shoe", "stirrup", "cleats"]]:
			made.layers.append(_layer(pair[0], made.whole[pair[1]], made.whole[pair[2]]))
		_neck(made)
	made.whole.clear()
	return made


## The points at the open edge of the shirt round the neck, by cell.
func _rim(points: PackedVector3Array, order: PackedInt32Array) -> Dictionary:
	var edges := {}
	var cells: Array[Vector3i] = []
	for p in points: cells.append(Vector3i((p * 2000.0).round()))
	for t in range(0, order.size(), 3):
		for k in 3:
			var a := cells[order[t + k]]; var b := cells[order[t + (k + 1) % 3]]
			if a == b: continue
			var edge := [a, b] if a < b else [b, a]
			edges[edge] = edges.get(edge, 0) + 1
	var out := {}
	for edge: Array in edges:
		if edges[edge] == 1:
			for cell: Vector3i in edge:
				if cell.y > 1.40 * 2000 and absi(cell.x) < 0.15 * 2000: out[cell] = true
	return out


## What lies under what as they are made: every 10 mm a point of the inner one with the three nearest points of the outer one.
func _layer(name: String, inner: Array, outer: Array) -> Array:
	var out := [name, PackedVector3Array(), PackedInt32Array(), PackedFloat32Array(), PackedVector3Array(), PackedVector3Array(), PackedInt32Array(), PackedFloat32Array(), PackedFloat32Array()]
	var hem := INF
	var wide := 0.0
	for p: Vector3 in outer[0]: hem = minf(hem, p.y); wide = maxf(wide, absf(p.x))
	var seen := {}
	for i in inner[0].size():
		var p: Vector3 = inner[0][i]
		var cell := Vector3i((p / 0.010).floor())
		if seen.has(cell): continue
		if name.ends_with("shirt") and Vector2(p.x, p.z).length() < 0.16 and p.y > 1.45: continue
		if name.ends_with("trousers") and p.y < hem + 0.02 or name.ends_with("shirt") and absf(p.x) > wide - 0.02: continue
		var found := []
		for x in range(-1, 2):
			for y in range(-1, 2):
				for z in range(-1, 2):
					for k: int in outer[4].get(Vector3i((p / 0.02).floor()) + Vector3i(x, y, z), []):
						found.append([outer[0][k].distance_squared_to(p), k])
		if found.size() < 3: continue
		found.sort()
		var near: int = found[0][1]
		var off: Vector3 = outer[0][near] - p
		var under := off.dot(outer[1][near])
		if under < 0.0005 or off.length() > 0.03 or under < 0.6 * off.length(): continue
		seen[cell] = true
		out[1].append(p); out[8].append(under)
		for q in 4: out[2].append(inner[2][i * 4 + q]); out[3].append(inner[3][i * 4 + q])
		for m in 3:
			var k: int = found[m][1]
			out[4].append(outer[0][k]); out[5].append(outer[1][k])
			for q in 4: out[6].append(outer[2][k * 4 + q]); out[7].append(outer[3][k * 4 + q])
	return out


func _neck(made: Worn) -> void:
	if made.collar.is_empty(): return
	var neck := [PackedVector3Array(), PackedInt32Array(), PackedFloat32Array()]
	for mesh in ["arms", "Head"]:
		var all: Array = made.whole[mesh]
		var seen := {}
		for i in all[0].size():
			var p: Vector3 = all[0][i]
			if p.y < 1.38 or p.y > 1.74 or absf(p.x) > 0.17: continue
			var cell := Vector3i((p / 0.010).floor())
			if seen.has(cell): continue
			seen[cell] = true
			neck[0].append(p)
			for q in 4: neck[1].append(all[2][i * 4 + q]); neck[2].append(all[3][i * 4 + q])
	# Thirty points of the rim are enough.
	var thin := [PackedVector3Array(), PackedInt32Array(), PackedFloat32Array()]
	var each := maxi(made.collar[0].size() / 36, 1)
	for i in range(0, made.collar[0].size(), each):
		thin[0].append(made.collar[0][i])
		for q in 4: thin[1].append(made.collar[1][i * 4 + q]); thin[2].append(made.collar[2][i * 4 + q])
	var gap := PackedFloat32Array()
	for p: Vector3 in thin[0]:
		var best := 9.0
		for q: Vector3 in neck[0]: best = minf(best, p.distance_to(q))
		gap.append(best)
	made.collar = thin + neck + [gap]


## How far the shader moves a point out of the skin, which depends on where it is on the body only.
func _puffed(file: String, mat: ShaderMaterial, arrays: Array, i: int) -> float:
	if file == "shoe.gdshader":
		var part: int = mat.get_shader_parameter("part")
		return float(_or(mat.get_shader_parameter("outward"), 0.0)) + (0.0024 if part == 4 else 0.0)
	if not file in ["gear.gdshader", "limb.gdshader"]: return 0.0
	var uv: Vector2 = arrays[Mesh.ARRAY_TEX_UV][i]
	if file == "gear.gdshader" and int(_or(mat.get_shader_parameter("part"), 0)) == 2:
		return -0.0045 * smoothstep(0.445, 0.462, 1.0 - uv.y)
	if file != "limb.gdshader": return 0.0
	var uv2: Vector2 = arrays[Mesh.ARRAY_TEX_UV2][i]
	uv2.y = 1.0 - uv2.y
	if uv.x < 0.0: return 0.0
	var tint: float = arrays[Mesh.ARRAY_COLOR][i].b if arrays[Mesh.ARRAY_COLOR] != null else 0.0
	var out := 0.0
	var m := _muscle(uv.x, uv2)
	var strong: float = _or(mat.get_shader_parameter("strong"), 0.0)
	var under: float = _or(mat.get_shader_parameter("under_sleeve"), 0.0)
	out += strong * (0.55 * m + _forearm(uv.x, uv2))
	if under > 0.0: out -= 0.0095 * smoothstep(under + 0.030, under - 0.005, uv.x)
	var tip := (uv.x - 0.5) / 0.05
	out += m + 0.0040 * exp(-pow((uv.x - 0.60) / 0.060, 2)) - 0.0022 * exp(-pow((uv.x - 0.90) / 0.080, 2)) + 0.0045 * tint * exp(-tip * tip)
	if float(_or(mat.get_shader_parameter("gloved"), 0.0)) > 0.5 and uv.x > 0.931:
		out += 0.0012 + 0.0022 * smoothstep(0.935, 0.941, uv.x) * smoothstep(1.045, 1.035, uv.x)
	return out


func _or(value: Variant, other: Variant) -> Variant:
	return other if value == null else value


func _forearm(down: float, spot: Vector2) -> float:
	var round_it := clampf((spot.y + (down - 0.5) * 0.36) / 0.040, -1.2, 1.2)
	var full := exp(-pow((down - 0.62) / 0.13, 2))
	var groove := round_it - 0.15 + (down - 0.6) * 1.2
	return 0.0040 * full * smoothstep(0.1, 0.9, absf(groove)) - 0.0035 * full * exp(-groove * groove / 0.05)


func _muscle(down: float, spot: Vector2) -> float:
	var ahead := clampf((0.030 - spot.y) / 0.05, -1.2, 1.2)
	var out_ := clampf((absf(spot.x) - lerpf(0.193, 0.388, down * 2.0)) / 0.037, -1.2, 1.2)
	var high := 0.0065 * exp(-pow((down - 0.09) / 0.105, 2)) * smoothstep(-0.4, 0.7, out_)
	high -= 0.0050 * exp(-pow((down - 0.265 + 0.075 * absf(ahead)) / 0.036, 2)) * smoothstep(-0.1, 0.7, out_)
	high += 0.0065 * exp(-pow((down - 0.315) / 0.085, 2)) * smoothstep(0.0, 0.9, ahead)
	high += 0.0060 * exp(-pow((down - 0.275) / 0.100, 2)) * smoothstep(0.0, 0.9, -ahead)
	high -= 0.0035 * exp(-pow(ahead / 0.26, 2)) * smoothstep(0.20, 0.28, down) * smoothstep(0.46, 0.36, down)
	return high


# --- The ball ---

func _hold() -> String:
	if snap._in_snap or not snap.snapped: return "on the ground, snap"
	if snap.ball.holder == null: return "in flight" if not snap.ball.touched_ground else "loose"
	var how: String = ["tucked", "two hands", "throwing", "held out"][snap.ball.how]
	if snap.ball._settles > 0.0: how = "being taken (to %s)" % how
	if snap.ball.holder.limp: how += ", down"
	if snap.over >= 0.0 and snap.time > snap.over + PLAY_ENDS or snap.time > 9.0: how = "late: " + how
	return how


## The rules of a play look at this many seconds after the whistle. What comes later has rows of its own ("late: ..."), and every second from his fall on also counts in "ball after: ...".
const PLAY_ENDS := 2.5


## What the man with the ball does from his fall until he stands and goes again.
func _phase(man: Man) -> String:
	if man.limp: return "falling or lying" if man.rises < 0 else "getting up"
	if man._stands_up > 0.0: return "getting up"
	return "on his feet after the whistle" if snap.over >= 0.0 else ""


func _ball() -> void:
	var inverse := crew.ball.global_transform.affine_inverse()
	var world := crew.ball.global_transform
	var hold := _hold()
	var has := snap.ball.holder
	var low := 0.0
	for p in oval.skin: low = minf(low, (world * p).y)
	_put(deep, "ball %s | ground" % hold, -low * 1000.0, "")
	var others := 0.0
	var other := ""
	for id in shapes.size():
		var body := snap.crowd.men[id]
		if body.middle.distance_to(snap.ball.at) > 1.6: continue
		var it := shapes[id]
		var near := {}
		var patch := {}
		for chunk: Array in it.chunks:
			var middle: Vector3 = inverse * (it.now[chunk[1]] * (chunk[2] as Vector3))
			if oval.outside(middle) > chunk[3] * 1.15 + (0.06 if has == body else 0.01): continue
			var group: String = chunk[0]
			var laid := it.laid(chunk[4], chunk[6], chunk[7])
			var least: float = near.get(group, 9.0)
			for p in laid: least = minf(least, oval.outside(inverse * p))
			near[group] = least
			if not _plain(group) in ["hand", "towel", "sleeve"]:
				if not patch.has(group): patch[group] = [PackedVector3Array(), PackedVector3Array()]
				patch[group][0].append_array(inverse * laid)
				patch[group][1].append_array(it.turned(chunk[5], chunk[6], chunk[7]))
		# The other way round: how much of the skin of the ball is under his cloth or his skin, and how deep.
		var hidden := {}
		for group: String in patch:
			if near[group] > 0.0: continue
			var at: PackedVector3Array = patch[group][0]
			var ways: PackedVector3Array = patch[group][1]
			var count := 0
			var most := 0.0
			for p in oval.skin:
				var best := 0.0016
				var who := -1
				for i in at.size():
					var d := at[i].distance_squared_to(p)
					if d < best: best = d; who = i
				if who < 0: continue
				var under := (at[who] - p).dot((inverse.basis * ways[who]).normalized())
				if under > 0.0: count += 1; most = maxf(most, under)
			hidden[group] = [count / float(oval.skin.size()), most]
		var whose := "" if has == body else "OTHER MAN "
		for group: String in near:
			if has != body and near[group] > 0.0: continue
			_put(deep, "ball %s | %s%s" % [hold, whose, group], -near[group] * 1000.0, (body as Man).place)
			if has != body and -near[group] > others: others = -near[group]; other = "%s %d %s" % [(body as Man).place, id, group]
		if has != body: continue
		if snap.ball.how == 0: _after(body as Man, near, low)
		if body.limp: continue
		var shown := 0.0
		for group: String in hidden:
			shown += hidden[group][0]
			_put(deep, "ball %s | percent of its skin under his %s" % [hold, group], hidden[group][0] * 100.0, (body as Man).place)
		if snap.ball._settles > 0.0: continue
		var get := func(g: String) -> float: return near.get(g, 0.10) * 1000.0
		var who: String = (body as Man).place
		# The arm it is in, as the ball itself knows it.
		var s := "_L" if snap.ball.how == 0 and snap.ball.arm == 0 else "_R"
		var trunk := minf(get.call("shirt"), minf(get.call("sleeve" + s), get.call("upper arm" + s)))
		var touch := {"_L": 0, "_R": 0}
		for side: String in touch:
			for f in ["index", "middle", "ring", "pinky"]:
				if get.call(f + side) < 6.0: touch[side] += 1
		var checks := {}
		for side: String in (["_L", "_R"] if snap.ball.how == 1 else [s]):
			var mark := side if snap.ball.how == 1 else ""
			checks["palm" + mark] = get.call("palm" + side)
			checks["thumb" + mark] = get.call("thumb" + side)
			checks["fingers that don't touch, of 4 (x10)" + mark] = 40 - 10 * touch[side]
			var grip := _grip(it.sk, side, inverse)
			checks["fist: most any finger is bent while its tip is off the ball, degrees (-90)" + mark] = grip[0] - 90.0
			checks["thumb on the same side as the fingers, degrees short of 60" + mark] = 60.0 - grip[1]
		if snap.ball.how == 1:
			# Both hands belong beside it, across from each other, not at its two ends.
			var line := ((body as Man).x[7] - (body as Man).x[8]).normalized()
			checks["hands on its ends, degrees past 45"] = rad_to_deg(asin(minf(absf(line.dot(snap.ball.axis())), 1.0))) - 45.0
		if snap.ball.how == 0:
			checks["ribs or upper arm"] = trunk
			checks["forearm"] = get.call("forearm" + s)
			checks["ball outside the arm that should be round it"] = _past_arm(body)
		for key: String in checks: _put(gaps, "ball %s | %s" % [hold, key], checks[key], who)
		if rows:
			var grip := _grip(it.sk, s, inverse)
			rows.store_line("%s %d %.3f %s %s shirt %.0f sleeve %.0f uparm %.0f fore %.0f palm %.0f thumb %.0f idx %.0f mid %.0f ring %.0f pky %.0f | bent %.0f thumb angle %.0f | L palm %.0f thumb %.0f idx %.0f fore %.0f | hidden %.0f%% under shirt %.0f" % [kind, seeds[0], snap.time, who, hold.replace(" ", "_"), get.call("shirt"), get.call("sleeve" + s), get.call("upper arm" + s), get.call("forearm" + s), get.call("palm" + s), get.call("thumb" + s), get.call("index" + s), get.call("middle" + s), get.call("ring" + s), get.call("pinky" + s), grip[0], grip[1], get.call("palm_L"), get.call("thumb_L"), get.call("index_L"), get.call("forearm_L"), shown * 100.0, hidden.get("shirt", [0, 0])[1] * 1000.0])
	_put(deep, "ball %s | in any OTHER MAN" % hold, others * 1000.0, other)
	if has and snap.ball.how == 0 and _phase(has as Man) != "": _put(deep, "ball after: %s | in another man" % _phase(has as Man), others * 1000.0, other)


## How far the middle of a tucked ball is further out than the forearm round it, in mm: above nought the arm is between him and the ball.
func _past_arm(body: BseAthlete) -> float:
	var a := snap.ball.arm
	var out := (body.x[3 + a] - body.x[4 - a]).normalized()
	return (snap.ball.at - body.x[5 + a].lerp(body.x[7 + a], 0.35)).dot(out) * 1000.0


## The tucked ball from his fall on, also while he lies and gets up.
func _after(man: Man, near: Dictionary, low: float) -> void:
	var phase := _phase(man)
	if phase == "": return
	var s := "_L" if snap.ball.arm == 0 else "_R"
	var own := -0.10
	var hand := -0.10
	var what := ""
	for group: String in near:
		if _plain(group) == "hand": hand = maxf(hand, -near[group])
		elif -near[group] > own: own = -near[group]; what = group
	var key := "ball after: %s | " % phase
	_put(deep, key + "in his body or clothes", own * 1000.0, "%s %s" % [man.place, what])
	_put(deep, key + "in his hands", hand * 1000.0, man.place)
	_put(deep, key + "in the turf", -low * 1000.0, man.place)
	_put(gaps, key + "palm", near.get("palm" + s, 0.10) * 1000.0, man.place)
	_put(gaps, key + "forearm", near.get("forearm" + s, 0.10) * 1000.0, man.place)
	_put(gaps, key + "ribs or upper arm", minf(near.get("shirt", 0.10), minf(near.get("sleeve" + s, 0.10), near.get("upper arm" + s, 0.10))) * 1000.0, man.place)
	_put(gaps, key + "ball outside the arm that should be round it", _past_arm(man), man.place)


## [the most degrees a finger is bent whose tip is more than 10 mm off the ball, degrees round the ball between thumb and fingers]
func _grip(sk: Skeleton3D, side: String, inverse: Transform3D) -> Array:
	var bent := 0.0
	var ends := Vector3.ZERO
	var world := inverse * sk.global_transform
	for f in ["index", "middle", "ring", "pinky"]:
		var one := world * sk.get_bone_global_pose(sk.find_bone(f + "_1" + side))
		var three := world * sk.get_bone_global_pose(sk.find_bone(f + "_3" + side))
		var hand := world * sk.get_bone_global_pose(sk.find_bone("hand" + side))
		var tip := three.origin + three.basis.y.normalized() * 0.018
		ends += tip * 0.25
		if oval.outside(tip) > 0.018:
			bent = maxf(bent, rad_to_deg((one.origin - hand.origin).angle_to(three.basis.y)))
	var thumb := world * sk.get_bone_global_pose(sk.find_bone("thumb_3" + side))
	var end := thumb.origin + thumb.basis.y.normalized() * 0.02
	return [bent, rad_to_deg(end.angle_to(ends))]


func _put(into: Dictionary, key: String, much: float, who: String) -> void:
	var one: Array = into.get_or_add(key, [-999.0, 0, 0.0, 0, 0, 0, 0, ""])
	one[3] += 1
	for k in 3:
		if much > (JUMPS if into == jumps else LIMITS)[k]: one[4 + k] += 1
	if much > one[0]:
		one[0] = much; one[1] = seeds[0]; one[2] = snap.time; one[7] = who


# --- Jumps from one picture to the next ---

func _flicker() -> void:
	for id in shapes.size():
		var sk := shapes[id].sk
		var body := snap.crowd.men[id]
		if body.team == 2: continue
		var chest := (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("chest"))).affine_inverse()
		for bone in ["hand_L", "hand_R", "middle_3_L", "middle_3_R", "thumb_3_L", "thumb_3_R", "forearm_L", "forearm_R", "head", "shin_L", "shin_R", "foot_L", "foot_R", "toe_L", "toe_R"]:
			var at: Vector3 = chest * (sk.global_transform * sk.get_bone_global_pose(sk.find_bone(bone))).origin
			_jump("%d %s" % [id, bone], at, "%s%s" % [_plain(bone), ", down or getting up" if body.limp or body.rises >= 0 else ""], "%s %d" % [body.place, id])
		if snap.ball.holder == body:
			_jump("ball %d" % id, chest * crew.ball.global_position, "ball held, %s" % _hold(), body.place)


func _jump(key: String, at: Vector3, name: String, who: String) -> void:
	var before: Array = was.get_or_add(key, [])
	if before.size() == 2:
		# How far it is from where its last two pictures said it would be.
		_put(jumps, name, at.distance_to(before[1] * 2.0 - before[0]) * 1000.0, who)
		before.pop_front()
	before.append(at)


# --- Men ---

## Which of his own parts may never be in each other: [what, what it would be in].
func _own(a: String, b: String) -> bool:
	var x := _plain(a); var y := _plain(b)
	var same := _side(a) == _side(b)
	if x == "hand": return y in ["shirt", "trouser seat", "trouser leg", "helmet", "face", "sock"] or y in ["forearm", "upper arm", "hand", "sleeve"] and not same
	if x == "forearm": return y in ["shirt", "trouser seat", "trouser leg", "helmet", "face"] or y in ["forearm", "upper arm", "sleeve"] and not same
	if x == "upper arm": return y == "helmet"
	if x in ["shoe", "sock"]: return y in ["shoe", "sock", "trouser leg"] and not same or y in ["trouser seat", "shirt"]
	if x == "trouser leg": return y == "trouser leg" and not same or y in ["shirt", "helmet"]
	if x == "helmet": return y in ["shirt", "sleeve", "neck"]
	if x == "towel": return y in ["trouser leg", "trouser seat", "shirt"]
	return false


func _state(body: BseAthlete) -> String:
	return "down or getting up" if body.limp or body.rises >= 0 else "before the snap" if not snap.snapped else "on his feet"


var spent := {}


func _spent(what: String, since: int) -> int:
	var now := Time.get_ticks_usec()
	spent[what] = spent.get(what, 0) + now - since
	return now


func _men() -> void:
	var laid: Array = []
	for it in shapes:
		var mine := {}
		for group: String in it.coarse:
			var thin: Array = it.coarse[group]
			var at := it.laid(thin[0], thin[2], thin[3])
			var box := AABB(at[0], Vector3.ZERO)
			for p in at: box = box.expand(p)
			mine[group] = [at, null, box, null]
		laid.append(mine)
	for a in shapes.size():
		var body := snap.crowd.men[a] as Man
		var state := _state(body)
		var sunk := {}
		for group: String in laid[a]: sunk[_plain(group)] = maxf(sunk.get(_plain(group), -9.0), -laid[a][group][2].position.y * 1000.0)
		for what: String in sunk: _put(deep, "ground (%s) | %s" % [state, what], sunk[what], "%s %d" % [body.place, a])
		if body.team == 2: continue
		var own := {}
		for g: String in laid[a]:
			for h: String in laid[a]:
				if g != h and _own(g, h):
					var pair := "%s in %s" % [_plain(g), _plain(h)]
					own[pair] = maxf(own.get(pair, 0.0), _in(laid, a, g, a, h) * 1000.0)
		for pair: String in own: _put(deep, "himself (%s) | %s" % [state, pair], own[pair], "%s %d" % [body.place, a])
		for b in shapes.size():
			if b == a or snap.crowd.men[b].middle.distance_to(body.middle) > 2.3: continue
			var most := {}
			for g: String in laid[a]:
				if g == "towel": continue
				for h: String in laid[b]:
					if h in ["towel", "belt"] or _plain(h) == "hand": continue
					var d := _in(laid, a, g, b, h) * 1000.0
					if d <= 0.0: continue
					var pair := "%s in %s" % [_plain(g), _plain(h)]
					most[pair] = maxf(most.get(pair, 0.0), d)
			var mate := "own team" if snap.crowd.men[b].team == body.team else "other team"
			var who := "%s %d in %s %d" % [body.place, a, snap.crowd.men[b].place, b]
			for pair: String in most: _put(deep, "two men, %s (%s) | %s" % [mate, state, pair], most[pair], who)
			_put(deep, "two men within 2.3 m, %s | deepest of all" % state, most.values().max() if not most.is_empty() else 0.0, who)


## How deep the furthest point of one part is under the surface of another, in metres, or 0.
func _in(laid: Array, a: int, g: String, b: int, h: String) -> float:
	var one: Array = laid[a][g]
	var two: Array = laid[b][h]
	var box: AABB = two[2]
	if not box.intersects(one[2]): return 0.0
	if two[3] == null:
		var cells := {}
		var thin: Array = shapes[b].coarse[h]
		two[1] = shapes[b].turned(thin[1], thin[2], thin[3])
		for i in two[0].size():
			cells.get_or_add(Vector3i((two[0][i] / 0.05).floor()), []).append(i)
		two[3] = cells
	var at: PackedVector3Array = two[0]
	var ways: PackedVector3Array = two[1]
	var found := []
	for p: Vector3 in one[0]:
		if not box.has_point(p): continue
		var cell := Vector3i((p / 0.05).floor())
		var best := 0.010
		var who := -1
		for x in range(-1, 2):
			for y in range(-1, 2):
				for z in range(-1, 2):
					for i: int in two[3].get(cell + Vector3i(x, y, z), []):
						var d := at[i].distance_squared_to(p)
						if d < best: best = d; who = i
		if who < 0: continue
		var gap := at[who] - p
		var under := gap.dot(ways[who])
		# Beside the hem of a sleeve or a shirt is not under it.
		if under > 0.003 and under > 0.72 * gap.length(): found.append([under, p])
	if found.is_empty(): return 0.0
	# Only a point that this part is really all round counts; its surface may be open at the ends.
	found.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	var areas: PackedFloat32Array = shapes[b].coarse[h][5]
	for k in mini(found.size(), 12):
		var p: Vector3 = found[k * found.size() / mini(found.size(), 12)][1]
		var round_it := 0.0
		for i in at.size():
			var off := at[i] - p
			round_it += off.dot(ways[i]) * areas[i] / pow(off.length_squared() + areas[i] * 0.16, 1.5)
		if round_it > 0.55 * TAU * 2.0: return found[k * found.size() / mini(found.size(), 12)][0]
	return 0.0


# --- His clothes: what comes through them, and how far the collar stands open ---

func _clothes() -> void:
	for id in shapes.size():
		var it := shapes[id]
		var body := snap.crowd.men[id] as Man
		var who := "%s %d" % [body.place, id]
		var state := _state(body)
		for layer: Array in it.layers:
			var inner := it.laid(layer[1], layer[2], layer[3])
			var outer := it.laid(layer[4], layer[6], layer[7])
			var ways := it.turned(layer[5], layer[6], layer[7])
			var most := -99.0
			var where := Vector3.ZERO
			var which_one := 0
			for i in inner.size():
				# Out past all three of the nearest points above it, not one of them only.
				var out := INF
				for m in 3: out = minf(out, (inner[i] - outer[i * 3 + m]).dot(ways[i * 3 + m]))
				if out > maxf(most, 0.002):
					# Cloth slides and folds: nor may any other cloth lie over it there.
					var near := 9.0
					for k in outer.size():
						var d := outer[k].distance_squared_to(inner[i])
						if d < near: near = d; which_one = k
					out = minf(out, (inner[i] - outer[which_one]).dot(ways[which_one]))
				if out > most: most = out; where = layer[1][i]
			_put(deep, "clothes (%s) | %s" % [state, layer[0]], most * 1000.0, "%s at %.2f aside, %.2f up, %.2f ahead as made" % [who, where.x, where.y, where.z])
		if it.collar.size() == 7:
			var rim := it.laid(it.collar[0], it.collar[1], it.collar[2])
			var neck := it.laid(it.collar[3], it.collar[4], it.collar[5])
			var most := 0.0
			var more := 0.0
			var where := Vector3.ZERO
			for i in rim.size():
				var best := 9.0
				for p in neck: best = minf(best, p.distance_squared_to(rim[i]))
				more = maxf(more, sqrt(best) - it.collar[6][i])
				if best > most: most = best; where = it.collar[0][i]
			_put(gaps, "collar (%s) | further from the skin than it was sewn" % state, more * 1000.0, who)
			_put(gaps, "collar (%s) | furthest from the skin" % state, sqrt(most) * 1000.0, "%s at %.2f %.2f %.2f as made" % [who, where.x, where.y, where.z])


func _tell() -> void:
	print("CLIP seconds spent: ", spent.keys().map(func(k: String) -> String: return "%s %.1f" % [k, spent[k] / 1000000.0]))
	for one: Array in [["IN", deep], ["OFF", gaps], ["JUMP", jumps]]:
		var keys: Array = one[1].keys()
		keys.sort()
		for key: String in keys:
			var w: Array = one[1][key]
			print("%s\t%s\t%.0f\t%s %d\t%.2f\t%s\t%d\t%d\t%d\t%d" % [one[0], key, w[0], kind, w[1], w[2], w[7], w[3], w[4], w[5], w[6]])
