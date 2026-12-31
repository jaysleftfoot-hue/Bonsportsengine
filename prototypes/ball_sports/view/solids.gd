class_name Solids
extends Node3D
## Draws everybody as exactly the solids the physics knows, in the colours of his kit: one mesh for all, so one drawing order
## for each kind of shape. Between two steps of the simulation the picture is drawn in between.

const KIT := [{"shirt": Color("17366b"), "pants": Color("e8e6de"), "hat": Color("d99a1c"), "sock": Color("17366b")}, {"shirt": Color("e9e7e1"), "pants": Color("a3241c"), "hat": Color("a3241c"), "sock": Color("7c1712")}, {"shirt": Color("23262c"), "pants": Color("6d737d"), "hat": Color("15161a"), "sock": Color("15161a")}]
const SKIN: Array[Color] = [Color("8d5a3c"), Color("5c3a28"), Color("c58f6d"), Color("e0b08e"), Color("74492f")]

var crowd: Crowd
var _limbs := MultiMeshInstance3D.new()
var _balls := MultiMeshInstance3D.new()
var _shoes := MultiMeshInstance3D.new()
var _numbers: Array[Label3D] = []
var _old: Array[PackedVector3Array] = []


func _init(its: Crowd) -> void:
	crowd = its
	var pipe := CylinderMesh.new()
	pipe.top_radius = 1.0
	pipe.bottom_radius = 1.0
	pipe.height = 1.0
	pipe.radial_segments = 20
	pipe.rings = 1
	pipe.cap_top = false
	pipe.cap_bottom = false
	var round := SphereMesh.new()
	round.radius = 1.0
	round.height = 2.0
	round.radial_segments = 20
	round.rings = 10
	var box := BoxMesh.new()
	box.size = Vector3(0.10, 0.085, 0.29)
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.roughness = 0.7
	for one: Array in [[_limbs, pipe, 11], [_balls, round, 25], [_shoes, box, 2]]:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_colors = true
		many.mesh = one[1]
		many.instance_count = crowd.men.size() * int(one[2])
		one[0].multimesh = many
		one[0].material_override = paint
		one[0].custom_aabb = AABB(Vector3(-300, -5, -300), Vector3(600, 100, 600))
		add_child(one[0])
	for man in crowd.men:
		_old.append(man.x.duplicate())
		for k in 2:
			var words := Label3D.new()
			words.text = str(1 + (man.id * 37 + 11) % 98)
			words.font_size = 96
			words.pixel_size = 0.0021
			words.outline_size = 10
			words.modulate = KIT[man.team]["pants"]
			words.outline_modulate = KIT[man.team]["sock"]
			words.double_sided = false
			add_child(words)
			_numbers.append(words)
	_paint()


## Before every step.
func remember() -> void:
	for man in crowd.men:
		_old[man.id] = man.x.duplicate()


func _paint() -> void:
	for man in crowd.men:
		var kit: Dictionary = KIT[man.team]
		var skin := SKIN[(man.id * 7 + 3) % 5]
		var colors: Array[Color] = [kit["shirt"], kit["shirt"], kit["pants"], kit["shirt"], kit["shirt"], skin, skin, kit["pants"], kit["pants"], kit["sock"], kit["sock"]]
		for i in 11:
			_limbs.multimesh.set_instance_color(man.id * 11 + i, colors[i])
		for i in 22:
			_balls.multimesh.set_instance_color(man.id * 25 + i, colors[i / 2])
		_balls.multimesh.set_instance_color(man.id * 25 + 22, kit["hat"])
		_balls.multimesh.set_instance_color(man.id * 25 + 23, skin)
		_balls.multimesh.set_instance_color(man.id * 25 + 24, skin)
		for i in 2:
			_shoes.multimesh.set_instance_color(man.id * 2 + i, Color("1b1c1f"))


func draw(share: float) -> void:
	for man in crowd.men:
		var p := PackedVector3Array()
		p.resize(Man.POINTS)
		for i in Man.POINTS:
			p[i] = _old[man.id][i].lerp(man.x[i], share)
		var n := 0
		for part in Man.THICK.size():
			if part == 3:
				continue
			var a := p[Man.PARTS[part * 2]]
			var b := p[Man.PARTS[part * 2 + 1]]
			var wide := man.thick[part]
			var way := b - a
			var far := way.length()
			var y := way / far
			var x := y.cross(man.facing.z if absf(y.dot(man.facing.z)) < 0.9 else man.facing.x).normalized()
			_limbs.multimesh.set_instance_transform(man.id * 11 + n, Transform3D(Basis(x * wide, way, x.cross(y) * wide), (a + b) * 0.5))
			_balls.multimesh.set_instance_transform(man.id * 25 + n * 2, Transform3D(Basis.from_scale(Vector3.ONE * wide), a))
			_balls.multimesh.set_instance_transform(man.id * 25 + n * 2 + 1, Transform3D(Basis.from_scale(Vector3.ONE * wide), b))
			n += 1
		_balls.multimesh.set_instance_transform(man.id * 25 + 22, Transform3D(Basis.from_scale(Vector3.ONE * man.thick[3]), p[2]))
		for i in 2:
			_balls.multimesh.set_instance_transform(man.id * 25 + 23 + i, Transform3D(Basis.from_scale(Vector3.ONE * 0.05), p[7 + i]))
			var shin := (p[13 + i] - p[11 + i]).normalized()
			var side := man.facing.x
			var ahead := side.cross(shin * -1.0).normalized()
			if p[13 + i].y < 0.16 and not man.limp:
				ahead = Vector3(ahead.x, 0, ahead.z).normalized()
			var up := ahead.cross(side).normalized()
			_shoes.multimesh.set_instance_transform(man.id * 2 + i, Transform3D(Basis(up.cross(ahead), up, ahead), p[13 + i] - up * 0.045 + ahead * 0.06))
		var chest := (p[3] + p[4]) * 0.5
		var middle := (p[0] + p[1]) * 0.5
		for k in 2:
			var way := man.facing.z * (1.0 if k == 0 else -1.0)
			var words := _numbers[man.id * 2 + k]
			words.global_transform = Transform3D(Basis(man.facing.y.cross(way), man.facing.y, way), middle.lerp(chest, 0.35) + way * (man.thick[0] + 0.045))
