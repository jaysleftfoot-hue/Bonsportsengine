class_name BonCup
extends RefCounted
## The league's trophy as a solid thing: a polished silver cup in the tradition of hockey's championship cups, with a
## wide shallow bowl on a stepped collar, rounded shoulders and a tall barrel of bands. It is the BonsterCup and no other:
## four bands instead of five, a knob under the bowl, a small copy of itself on a medallion on the front, and the
## only words on it are the cup's name in this save and this save's champions.
##
## BonCup.make() gives a Node3D at real size (metres), standing on its base at the origin, its front towards -Z.
## It needs no environment to look like silver: the material paints a studio's reflections itself, so it reads the
## same in a lit 3D scene and in the newspaper's ink print.
## drawing() and mark() are the same cup as flat pictures, for the ice and for TV. They follow the same outline.

## Metres.
const HEIGHT := 0.90
const BARREL_ACROSS := 0.44
const BOWL_ACROSS := 0.29
const BASE_ACROSS := 0.476
const BANDS := 4
const BAND_HIGH := 0.108
const BARREL_FROM := 0.040
const BARREL_TO := 0.512
const ROW_HIGH := 0.012
## How many slices round, by detail 0 (far away), 1 (normal) and 2 (close up).
const SLICES: Array[int] = [20, 40, 72]
## Where hands go, in the cup's own space: under the base, round the collar, and the two sides of the bowl's lip.
const GRIPS := {"base": Vector3(0, 0.03, 0), "collar": Vector3(0, 0.63, 0), "lip_left": Vector3(0.15, 0.885, 0), "lip_right": Vector3(-0.15, 0.885, 0)}

const SILVER := "
shader_type spatial;
// Rows of engraving are cut from the top of the barrel down to this height (metres). The barrel's top: none.
uniform float engraved_to = 0.512;
// Half the width, in turns, of the plain window left on the front of the top band for real lettering.
uniform float window = 0.0;
uniform float glow = 0.6;
varying float band;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	band = COLOR.r;
}

void fragment() {
	// What a polished surface would show of a photographer's studio: a bright ceiling, two tall lamps, a dark
	// line where the walls meet the floor, and a grey floor.
	vec3 back = reflect(-normalize(VIEW), normalize(NORMAL));
	vec3 way = normalize((INV_VIEW_MATRIX * vec4(back, 0.0)).xyz);
	float up = way.y;
	float round_about = atan(way.x, way.z);
	float ceiling = mix(0.46, 0.96, smoothstep(0.0, 0.85, up));
	float floor_tone = mix(0.10, 0.36, smoothstep(-0.8, 0.0, up));
	float tone = up > -0.02 ? ceiling : floor_tone;
	tone = mix(0.10, tone, smoothstep(0.0, 0.05, abs(up + 0.02)));
	// The room is not the same all the way round: dark walls between the lamps, which is what puts the long
	// upright streaks on a polished barrel.
	tone *= 0.50 + 0.50 * smoothstep(-0.55, 0.55, sin(round_about * 2.0 + 0.9));
	float lamps = pow(abs(sin(round_about * 1.5 + 0.6)), 12.0) * smoothstep(-0.45, 0.0, up);
	tone = clamp(tone + lamps * 0.7, 0.0, 1.0);
	// Polished metal goes dark where it turns away from the eye, which also draws its edge.
	tone *= mix(0.35, 1.0, smoothstep(0.0, 0.45, dot(normalize(NORMAL), normalize(VIEW))));
	// Engraving: rows of small marks in columns, like names, on the bands of the barrel.
	float row = floor(UV.y / 0.012);
	float in_row = fract(UV.y / 0.012);
	float column = fract(UV.x * 11.0);
	float mark = step(0.5, hash(vec2(floor(UV.x * 520.0), row)));
	float cut = band * step(engraved_to, UV.y) * step(0.3, in_row) * step(in_row, 0.72) * step(0.1, column) * mark;
	cut *= 1.0 - step(abs(UV.x - 0.75), window) * step(0.394, UV.y);
	tone *= 1.0 - 0.45 * cut;
	vec3 silver = vec3(0.93, 0.95, 0.98) * tone;
	ALBEDO = silver * 0.4;
	METALLIC = 0.85;
	ROUGHNESS = 0.22;
	EMISSION = silver * glow;
}
"

static var _meshes := {}
static var _shader: Shader


## The trophy. about may hold "title" (the cup's name in this league), "champions" (texts, oldest first, such as
## "2026-27 Seattle Ospreys"), and "outline" (metres; a dark line round it for print, 0 for none).
static func make(detail := 1, about := {}) -> Node3D:
	detail = clampi(detail, 0, 2)
	var cup := Node3D.new()
	cup.name = "BonsterCup"
	var champions: Array = about.get("champions", [])
	var metal := silver()
	metal.set_shader_parameter("engraved_to", BARREL_TO - minf(champions.size() * ROW_HIGH, BARREL_TO - BARREL_FROM))
	metal.set_shader_parameter("window", 0.09 if detail == 2 and not champions.is_empty() else 0.0)
	var body := MeshInstance3D.new()
	body.name = "Body"
	body.mesh = mesh(detail)
	body.material_override = metal
	cup.add_child(body)
	var parts: Array[MeshInstance3D] = [body]
	if detail >= 1:
		var plain := silver()
		plain.set_shader_parameter("engraved_to", 9.0)
		parts.append_array(_medallion(cup, plain))
		# The cup's name under the mark, smaller when the league has given it a long one.
		var title := str(about.get("title", "BonsterCup")).to_upper()
		_letter(cup, title, Vector3(0, 0.218, -(BARREL_ACROSS / 2.0 + 0.0135)), minf(0.019, 0.115 / maxf(title.length() * 0.62, 1.0)))
	if detail == 2:
		# The newest champions in real letters on the front of the top band, newest at the top.
		var top := BARREL_TO - 0.020
		for index in mini(champions.size(), 6):
			_letter(cup, str(champions[champions.size() - 1 - index]).to_upper(), Vector3(0, top - index * 0.0145, -(BARREL_ACROSS / 2.0 + 0.0015)), 0.0085)
	var outline := float(about.get("outline", 0.0))
	if outline > 0.0:
		var line := StandardMaterial3D.new()
		line.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		line.albedo_color = Color(0.03, 0.03, 0.03)
		line.cull_mode = BaseMaterial3D.CULL_FRONT
		line.grow = true
		line.grow_amount = outline
		for part in parts:
			var hull := MeshInstance3D.new()
			# The body's line is drawn from a copy with rounded corners, so that it does not break up at the ribs.
			hull.mesh = mesh(detail, true) if part == body else part.mesh
			hull.material_override = line
			part.add_child(hull)
	return cup


## Every word on a trophy made here, for anyone who wants to check what it says.
static func words(cup: Node3D) -> PackedStringArray:
	var found := PackedStringArray()
	for label: Label3D in cup.find_children("*", "Label3D", true, false):
		found.append(label.text)
	return found


## The silver. One material for each cup, so that each can carry its own engraving.
static func silver() -> ShaderMaterial:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SILVER
	var metal := ShaderMaterial.new()
	metal.shader = _shader
	return metal


## The outline of half the cup from the middle of the base, up the outside, over the lip and down inside the bowl:
## x is the distance from the axis, y the height.
static func profile() -> PackedVector2Array:
	var line := PackedVector2Array([Vector2(0, 0), Vector2(0.232, 0), Vector2(0.238, 0.006), Vector2(0.238, 0.030), Vector2(0.232, 0.038), Vector2(0.224, BARREL_FROM)])
	var barrel := BARREL_ACROSS / 2.0
	var y := BARREL_FROM
	# The barrel: bands with a thin raised rib over each.
	for index in BANDS:
		line.append(Vector2(barrel, y))
		y += BAND_HIGH
		line.append(Vector2(barrel, y))
		line.append(Vector2(barrel + 0.0085, y + 0.002))
		line.append(Vector2(barrel + 0.0085, y + 0.008))
		y += 0.010
	line.append(Vector2(barrel, y))
	# Rounded shoulders.
	var collar: Array[float] = [0.128, 0.110, 0.094, 0.080]
	for step in range(1, 9):
		var turn := step / 8.0 * PI / 2.0
		line.append(Vector2(collar[0] + (barrel - collar[0]) * cos(turn), y + 0.075 * sin(turn)))
	y += 0.075
	# The collar: four rings, each narrower than the one under it.
	var high: Array[float] = [0.026, 0.022, 0.019, 0.017]
	for index in collar.size():
		line.append(Vector2(collar[index], y + 0.002))
		y += high[index]
		line.append(Vector2(collar[index], y - 0.002))
		line.append(Vector2(collar[index] - 0.003, y))
	# The neck with its knob, and the bowl: shallow and wide, with a rolled lip.
	line.append_array(PackedVector2Array([Vector2(0.058, y), Vector2(0.050, y + 0.010), Vector2(0.049, 0.700), Vector2(0.060, 0.704), Vector2(0.065, 0.712), Vector2(0.060, 0.720), Vector2(0.052, 0.724)]))
	var bowl := BOWL_ACROSS / 2.0
	for step in range(1, 11):
		var turn := step / 10.0 * PI / 2.0
		line.append(Vector2(0.052 + (bowl - 0.052) * sin(turn), 0.728 + 0.152 * (1.0 - cos(turn))))
	line.append_array(PackedVector2Array([Vector2(0.151, 0.884), Vector2(0.154, 0.891), Vector2(0.151, 0.898), Vector2(0.144, HEIGHT), Vector2(0.138, 0.894)]))
	for step in range(9, -1, -1):
		var turn := step / 10.0 * PI / 2.0
		line.append(Vector2(0.046 + (0.136 - 0.046) * sin(turn), 0.742 + 0.148 * (1.0 - cos(turn))))
	line.append(Vector2(0, 0.742))
	return line


## The profile turned round the axis. Made once for each detail and kept.
static func mesh(detail := 1, rounded := false) -> ArrayMesh:
	detail = clampi(detail, 0, 2)
	var key := detail + (10 if rounded else 0)
	if _meshes.has(key):
		return _meshes[key]
	var line := profile()
	var slices := SLICES[detail]
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var places := PackedVector2Array()
	var colors := PackedColorArray()
	var order := PackedInt32Array()
	# Which way each stretch of the outline faces.
	var faces: Array[Vector2] = []
	for index in line.size() - 1:
		var along := line[index + 1] - line[index]
		faces.append(Vector2(along.y, -along.x).normalized())
	for index in line.size() - 1:
		var from := line[index]
		var to := line[index + 1]
		# A soft bend shares its direction with its neighbour, a sharp one keeps its edge.
		var face_from := faces[index]
		var face_to := faces[index]
		var soft := -2.0 if rounded else 0.8
		if index > 0 and faces[index - 1].dot(faces[index]) > soft:
			face_from = (faces[index - 1] + faces[index]).normalized()
		if index < faces.size() - 1 and faces[index + 1].dot(faces[index]) > soft:
			face_to = (faces[index + 1] + faces[index]).normalized()
		var is_band := is_equal_approx(from.x, BARREL_ACROSS / 2.0) and is_equal_approx(to.x, BARREL_ACROSS / 2.0) and to.y - from.y > 0.05
		var first := points.size()
		for slice in slices + 1:
			var angle := TAU * slice / slices
			var out := Vector3(cos(angle), 0, sin(angle))
			for end: Array in [[from, face_from], [to, face_to]]:
				var at: Vector2 = end[0]
				var face: Vector2 = end[1]
				points.append(Vector3(out.x * at.x, at.y, out.z * at.x))
				normals.append(Vector3(out.x * face.x, face.y, out.z * face.x).normalized())
				places.append(Vector2(float(slice) / slices, at.y))
				colors.append(Color(1, 0, 0) if is_band else Color(0, 0, 0))
		# Front faces are clockwise from outside: find out once which order that is for this stretch.
		var a := points[first]
		var b := points[first + 1]
		var c := points[first + 3]
		var out_there := Vector3(faces[index].x, faces[index].y, 0)
		var flip := (b - a).cross(c - a).dot(out_there) > 0.0
		for slice in slices:
			var p := first + slice * 2
			# p: from at this slice, p + 1: to at this slice, p + 2: from at the next, p + 3: to at the next.
			if flip:
				order.append_array(PackedInt32Array([p, p + 3, p + 1, p, p + 2, p + 3]))
			else:
				order.append_array(PackedInt32Array([p, p + 1, p + 3, p, p + 3, p + 2]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = places
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = order
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_meshes[key] = made
	return made


## The cup itself as a relief, raised on a round plate on the front.
static func _medallion(cup: Node3D, metal: Material) -> Array[MeshInstance3D]:
	var front := -(BARREL_ACROSS / 2.0)
	var middle := 0.275
	var plate := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.090
	disc.bottom_radius = 0.097
	disc.height = 0.012
	disc.radial_segments = 32
	plate.mesh = disc
	plate.rotation_degrees.x = 90
	plate.position = Vector3(0, middle, front - 0.006)
	var relief := MeshInstance3D.new()
	relief.mesh = mesh(0)
	relief.scale = Vector3(1.0, 1.0, 0.3) * 0.118 / HEIGHT
	relief.position = Vector3(0, middle - 0.040, front - 0.012)
	var parts: Array[MeshInstance3D] = [plate, relief]
	for part in parts:
		part.material_override = metal
		cup.add_child(part)
	return parts


## The cup as a drawing (SVG) in a light and a dark tone of its metal, with a line of the edge color round it.
static func drawing(middle: float, top: float, high: float, color: String, shade: String, edge: String) -> String:
	var lean := 0.055
	var unit := high / (HEIGHT + 0.032)
	var floor_at := top + (HEIGHT + 0.006) * unit
	var line := profile()
	var outside := PackedVector2Array()
	for point in line.slice(1):
		outside.append(point)
		if is_equal_approx(point.y, HEIGHT):
			break
	# The base, the barrel, the shoulders with the collar, and the bowl. Each is lit across its own width.
	var shapes := ""
	for part: Vector2 in [Vector2(0.0, 0.040), Vector2(0.040, 0.513), Vector2(0.513, 0.680), Vector2(0.680, HEIGHT)]:
		var side := PackedVector2Array()
		for point in outside:
			if point.y >= part.x - 0.0005 and point.y <= part.y + 0.0005:
				side.append(point)
		shapes += "<path d='%s'/>" % _sides(side, middle, floor_at, unit, lean)
	var id := "metal%d" % (absi(hash([color, shade, middle, high])) % 100000)
	var art := "<defs><linearGradient id='%s' x1='0' y1='0' x2='1' y2='0'>" % id
	for stop: Array in [[0, shade], [0.10, color], [0.22, "#ffffff"], [0.34, color], [0.55, shade], [0.70, color], [0.80, "#ffffff"], [0.88, color], [1, shade]]:
		art += "<stop offset='%s' stop-color='%s'/>" % stop
	art += "</linearGradient></defs><g fill='%s' stroke='%s' stroke-width='%.2f' stroke-linejoin='round'>%s</g><g fill='url(#%s)'>%s</g>" % [edge, edge, high * 0.09, shapes, id, shapes]
	# Every ridge is a dark line that bends round the cup.
	var ridges: Array[Vector3] = [Vector3(0.238, 0.040, 0.008)]
	for index in BANDS:
		ridges.append(Vector3(BARREL_ACROSS / 2.0 + 0.008, BARREL_FROM + (index + 1) * BAND_HIGH + index * 0.010 + 0.002, 0.008))
	for ring: Vector2 in [Vector2(0.128, 0.589), Vector2(0.110, 0.615), Vector2(0.094, 0.637), Vector2(0.080, 0.656), Vector2(0.060, 0.712)]:
		ridges.append(Vector3(ring.x, ring.y, 0.005))
	for ridge in ridges:
		art += "<path d='M%.2f %.2fQ%.2f %.2f %.2f %.2f' fill='none' stroke='%s' stroke-width='%.2f'/>" % [middle - ridge.x * unit, floor_at - ridge.y * unit, middle, floor_at - (ridge.y - ridge.x * lean * 2.0) * unit, middle + ridge.x * unit, floor_at - ridge.y * unit, edge, ridge.z * unit]
	# A look into the bowl.
	art += "<ellipse cx='%.2f' cy='%.2f' rx='%.2f' ry='%.2f' fill='%s' stroke='%s' stroke-width='%.2f'/>" % [middle, floor_at - 0.890 * unit, 0.148 * unit, 0.013 * unit, shade, color, 0.007 * unit]
	return art


## The two sides of a stretch of the outline joined up, with a bottom that bends like the ridges.
static func _sides(side: PackedVector2Array, middle: float, floor_at: float, unit: float, lean: float) -> String:
	var path := ""
	for point in side:
		path += "%s%.2f %.2f" % ["L" if path else "M", middle + point.x * unit, floor_at - point.y * unit]
	for index in range(side.size() - 1, -1, -1):
		path += "L%.2f %.2f" % [middle - side[index].x * unit, floor_at - side[index].y * unit]
	return path + "Q%.2f %.2f %.2f %.2fz" % [middle, floor_at - (side[0].y - side[0].x * lean * 2.0) * unit, middle + side[0].x * unit, floor_at - side[0].y * unit]


## Where the middle of the barrel is in a drawing, and how wide and high the barrel is: room for a logo.
static func barrel(middle: float, top: float, high: float) -> Rect2:
	var unit := high / (HEIGHT + 0.032)
	var size := Vector2(BARREL_ACROSS, BARREL_TO - BARREL_FROM) * unit
	return Rect2(Vector2(middle - size.x / 2.0, top + (HEIGHT + 0.006 + 0.012 - BARREL_TO) * unit), size)


## The cup in one color, for small sizes: gaps between its parts instead of lines. An SVG path.
static func mark(middle: float, top: float, high: float) -> String:
	var unit := high / HEIGHT
	var path := ""
	# Half the width at the bottom and at the top, and from which height to which.
	for part: Array in [[0.250, 0.250, 0.0, 0.050], [0.225, 0.225, 0.078, 0.185], [0.225, 0.225, 0.213, 0.320], [0.225, 0.225, 0.348, 0.455]]:
		path += "M%.2f %.2fH%.2fV%.2fH%.2fz" % [middle - part[0] * unit, top + (HEIGHT - part[2]) * unit, middle + part[0] * unit, top + (HEIGHT - part[3]) * unit, middle - part[1] * unit]
	# The shoulders with the collar, then the stem with the bowl.
	for side: PackedVector2Array in [
		PackedVector2Array([Vector2(0.225, 0.483), Vector2(0.215, 0.525), Vector2(0.180, 0.560), Vector2(0.125, 0.575), Vector2(0.115, 0.615), Vector2(0.085, 0.625), Vector2(0.075, 0.655)]),
		PackedVector2Array([Vector2(0.055, 0.655), Vector2(0.055, 0.710), Vector2(0.105, 0.735), Vector2(0.140, 0.780), Vector2(0.150, 0.850), Vector2(0.172, 0.860), Vector2(0.172, HEIGHT)])]:
		path += _sides(side, middle, top + high, unit, 0.0)
	return path


## Engraved lettering, lying flat against the front.
static func _letter(cup: Node3D, text: String, at: Vector3, high: float) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = 48
	label.pixel_size = high / 48.0
	label.outline_size = 0
	label.modulate = Color(0.1, 0.11, 0.13)
	label.shaded = false
	label.double_sided = false
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.rotation_degrees.y = 180
	label.position = at
	cup.add_child(label)
