class_name Ballpark
extends Node3D
## A plain ballpark: grass, dirt, lines, bases and fence at the real places, and the bat, gloves and ball of a play as exactly
## what the physics has. The dirt is drawn where the physics has dirt.

const GROUND := "shader_type spatial;
render_mode specular_disabled;
varying vec3 at;
void vertex() { at = VERTEX; }
bool dirt(vec2 p) {
	if (length(p) < 4.0 || distance(p, vec2(18.44, 0.0)) < 2.75) return true;
	if (distance(p, vec2(18.44, 0.0)) > 28.96 || p.x < abs(p.y) - 1.0) return false;
	return abs(p.x - 19.4) + abs(p.y) > 17.4;
}
void fragment() {
	vec2 p = at.xz;
	bool soil = dirt(p) || (length(p) > 95.0 && length(p) > mix(122.0, 100.0, pow(clamp(abs(atan(p.y, p.x)) / 0.7854, 0.0, 1.0), 1.4)) - 4.5);
	float band = step(0.5, fract((p.x + p.y) / 12.0)) * 0.5 + step(0.5, fract((p.x - p.y) / 12.0)) * 0.5;
	vec3 color = soil ? vec3(0.21, 0.095, 0.045) : mix(vec3(0.030, 0.095, 0.022), vec3(0.042, 0.125, 0.030), band);
	float line = min(abs(p.x - p.y), abs(p.x + p.y)) * 0.7071;
	if (line < 0.05 && p.x > 1.2 && length(p) < 100.0) color = vec3(0.85);
	vec2 box = vec2(abs(p.x), abs(abs(p.y) - 0.98));
	if (max(box.x - 0.91, box.y - 0.61) < 0.0 && max(box.x - 0.83, box.y - 0.53) > 0.0) color = vec3(0.8);
	ALBEDO = color;
	ROUGHNESS = 0.97;
}"

var game: AtBat
var _bat := MeshInstance3D.new()
var _ball := MeshInstance3D.new()
var _trail := MeshInstance3D.new()
var _gloves := {}
var _bat_was := PackedVector3Array()
var _ball_was := Vector3.ZERO
var _glove_was := {}
var _past: Array[Vector3] = []


func _init(its: AtBat) -> void:
	game = its
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(300, 300)
	ground.mesh = plane
	ground.position = Vector3.ZERO
	var code := Shader.new()
	code.code = GROUND
	var paint := ShaderMaterial.new()
	paint.shader = code
	ground.material_override = paint
	add_child(ground)
	for bag: Vector3 in [AtBat.FIRST - AtBat.FIRST.normalized() * 0.19, AtBat.SECOND, AtBat.THIRD - AtBat.THIRD.normalized() * 0.19]:
		_box(bag + Vector3(0, 0.02, 0), Vector3(0.38, 0.04, 0.38), Color("f2f1ec"), PI / 4)
	_box(Vector3(-0.1, 0.004, 0), Vector3(0.43, 0.008, 0.43), Color("f4f4f0"), 0.0)
	_box(Vector3(AtBat.RUBBER, 0.01, 0), Vector3(0.15, 0.02, 0.61), Color("f4f4f0"), 0.0)
	var wall := SurfaceTool.new()
	wall.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 60:
		var a := _wall_at(lerpf(-PI / 4, PI / 4, i / 60.0))
		var b := _wall_at(lerpf(-PI / 4, PI / 4, (i + 1) / 60.0))
		for one: Array in [[a, 0.0], [b, 0.0], [b, 2.44], [a, 0.0], [b, 2.44], [a, 2.44]]:
			wall.set_color(Color("1d3f2c"))
			wall.add_vertex(one[0] + Vector3(0, one[1], 0))
	wall.generate_normals()
	var fence := MeshInstance3D.new()
	fence.mesh = wall.commit()
	fence.material_override = _paint(Color("1d3f2c"), true)
	add_child(fence)
	_bat.mesh = _bat_mesh()
	_bat.material_override = _paint(Color("b98448"), true)
	add_child(_bat)
	var round := SphereMesh.new()
	round.radius = Baseball.ROUND
	round.height = Baseball.ROUND * 2
	_ball.mesh = round
	_ball.material_override = _paint(Color("fbfaf5"), false)
	add_child(_ball)
	_trail.mesh = ImmediateMesh.new()
	var light := StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.vertex_color_use_as_albedo = true
	light.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	light.cull_mode = BaseMaterial3D.CULL_DISABLED
	_trail.material_override = light
	add_child(_trail)
	for id: int in game.gloves:
		var one := Node3D.new()
		var rim := MeshInstance3D.new()
		var ring := TorusMesh.new()
		ring.inner_radius = Glove.MOUTH - 0.012
		ring.outer_radius = Glove.RIM
		rim.mesh = ring
		rim.material_override = _paint(Color("6d3f1f"), true)
		var pocket := MeshInstance3D.new()
		var cup := SphereMesh.new()
		cup.is_hemisphere = true
		cup.radius = Glove.RIM - 0.008
		cup.height = 0.075
		pocket.mesh = cup
		pocket.rotation = Vector3(PI, 0, 0)
		pocket.material_override = _paint(Color("55300f"), true)
		one.add_child(rim)
		one.add_child(pocket)
		add_child(one)
		_gloves[id] = one
	remember()


func _wall_at(angle: float) -> Vector3:
	var way := Vector3(cos(angle), 0, sin(angle))
	return way * AtBat.fence(way)


func _box(at: Vector3, size: Vector3, color: Color, turned: float) -> void:
	var made := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	made.mesh = mesh
	made.material_override = _paint(color, false)
	made.position = at
	made.rotation.y = turned
	add_child(made)


static func _paint(color: Color, both: bool) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.roughness = 0.75
	if both:
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	return paint


## Along +y from the knob: as thick as the physics has it.
static func _bat_mesh() -> ArrayMesh:
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	made.set_smooth_group(0)
	var rings := 28
	for ring in rings:
		for side in 16:
			for k: Vector2i in [Vector2i(ring, side), Vector2i(ring + 1, side + 1), Vector2i(ring + 1, side), Vector2i(ring, side), Vector2i(ring, side + 1), Vector2i(ring + 1, side + 1)]:
				var s := float(k.x) / rings * Bat.LONG
				var wide := Bat.thick(s)
				if k.x == 0 or k.x == rings: wide = 0.0
				elif k.x == 1: wide = 0.024
				var turn := k.y / 16.0 * TAU
				made.add_vertex(Vector3(cos(turn) * wide, s, sin(turn) * wide))
	made.generate_normals()
	return made.commit()


## Before every step.
func remember() -> void:
	_bat_was = game.batter.bat.x.duplicate()
	_ball_was = game.ball.at
	for id: int in _gloves:
		_glove_was[id] = [game.gloves[id].at, game.gloves[id].way]


func ball_at(share: float) -> Vector3:
	return _ball_was.lerp(game.ball.at, share)


func draw(share: float) -> void:
	var a := _bat_was[0].lerp(game.batter.bat.x[0], share)
	var b := _bat_was[1].lerp(game.batter.bat.x[1], share)
	var y := (b - a).normalized()
	_bat.transform = Transform3D(_across(y), a - y * Bat.FIRST)
	_ball.position = ball_at(share)
	for id: int in _gloves:
		var way: Vector3 = (_glove_was[id][1] as Vector3).lerp(game.gloves[id].way, share).normalized()
		_gloves[id].transform = Transform3D(_across(way), (_glove_was[id][0] as Vector3).lerp(game.gloves[id].at, share))
	_past.push_front(_ball.position)
	if _past.size() > 22:
		_past.pop_back()
	var mesh: ImmediateMesh = _trail.mesh
	mesh.clear_surfaces()
	var eye := get_viewport().get_camera_3d().position
	if game.ball.speed.length() < 6.0 or game.holder != null:
		_past.clear()
	if _past.size() > 2:
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in _past.size():
			var along := _past[maxi(i - 1, 0)] - _past[mini(i + 1, _past.size() - 1)]
			var wide := along.cross(eye - _past[i]).normalized() * maxf(0.03, _past[i].distance_to(eye) * 0.0011)
			mesh.surface_set_color(Color(1, 1, 1, 0.45 * (1.0 - float(i) / _past.size())))
			mesh.surface_add_vertex(_past[i] + wide)
			mesh.surface_set_color(Color(1, 1, 1, 0.45 * (1.0 - float(i) / _past.size())))
			mesh.surface_add_vertex(_past[i] - wide)
		mesh.surface_end()


static func _across(y: Vector3) -> Basis:
	var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.UP).normalized()
	return Basis(x, y, x.cross(y))
