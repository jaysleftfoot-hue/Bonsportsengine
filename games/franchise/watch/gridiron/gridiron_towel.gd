class_name GridironTowel
extends RefCounted
## A hand towel tucked in the belt: a strip of cloth on a chain of bones. Every link falls, drags behind when he runs, and stays outside
## of his thighs, his hips and the ground. It only draws; nothing here goes back into the physics.

const LINKS := 5
## How long one link is, and how far the middle of the cloth stays off what it lies on, in metres.
const LINK := 0.044
const OFF := 0.016
## How far the tucked end can come out of the belt.
const GIVES := 0.010
## Cotton is heavy: how much of his speed the air pulls at it with, and how far from straight down it swings by itself, in radians.
const DRAGS := 0.22
const SWINGS_OUT := 0.60

var skeleton: Skeleton3D
## Where it is tucked in, in the space of the pelvis bone.
var tucked := Vector3.ZERO
var _bones := PackedInt32Array()
var _at := PackedVector3Array()
var _was := PackedVector3Array()

static var _strip: ArrayMesh


func _init(on: Skeleton3D, spot: Vector3, paint: Material) -> void:
	skeleton = on
	tucked = spot
	var skin := Skin.new()
	for i in LINKS + 1:
		var bone := on.add_bone("towel_%d" % i)
		_bones.append(bone)
		skin.add_named_bind("towel_%d" % i, Transform3D(Basis(), Vector3(0, LINK * i, 0)))
	var part := MeshInstance3D.new()
	part.name = "towel"
	part.mesh = _cloth()
	part.skin = skin
	part.material_override = paint
	on.add_child(part)
	part.skeleton = NodePath("..")


## Folded over the belt once, gathered there, in soft folds below, with a woven border at both ends. The half behind hangs lower.
static func _cloth() -> ArrayMesh:
	if _strip:
		return _strip
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	for layer in 2:
		made.set_smooth_group(layer)
		var long := 0.185 + 0.033 * layer
		for row in 10:
			for col in 9:
				for k: Vector2i in [Vector2i(col, row), Vector2i(col + 1, row), Vector2i(col + 1, row + 1), Vector2i(col, row), Vector2i(col + 1, row + 1), Vector2i(col, row + 1)]:
					var down := k.y / 10.0
					var across := k.x / 9.0 - 0.5
					var fold := sin(across * 17.0 + layer * 1.3 + down * 0.8)
					var border := absf(long * (1.0 - down) - 0.022) < 0.012
					var spot := clampf(long * down / LINK, 0.0, LINKS)
					var link := mini(int(spot), LINKS - 1)
					made.set_color(Color.WHITE * ((0.84 if border else 0.96) + 0.08 * fold * (1.0 - 0.5 * down) - 0.10 * layer))
					made.set_bones(PackedInt32Array([link, link + 1, 0, 0]))
					made.set_weights(PackedFloat32Array([1.0 - spot + link, spot - link, 0, 0]))
					made.add_vertex(Vector3(across * lerpf(0.046, 0.078, sqrt(down)) + layer * 0.007 * down, -long * down, 0.0045 * fold * (0.5 + down * 0.7) - layer * 0.004))
	made.index()
	made.generate_normals()
	_strip = made.commit()
	return _strip


## `on` is the wearer that has just laid him; it knows where his thighs are. `speed` is how fast he goes, in metres a second.
func hang(on: GridironWearer, delta: float, speed: Vector3) -> void:
	var world := skeleton.global_transform
	var size := world.basis.y.length()
	var top := on.hips * tucked
	# The end in the belt stays in the belt. A thigh that comes up only lifts it a little; the rest of the cloth goes over the thigh.
	var lifted := Vector3.ZERO
	for side in 2:
		lifted += on.out_of_thigh(side, top + lifted, OFF / size)
	top += lifted.limit_length(GIVES / size)
	if _at.is_empty() or _at[0].distance_to(world * top) > 0.6:
		_at.clear()
		var hung := world * top + (world.basis * (on.hips.basis * on.ahead_in_pelvis)).normalized() * 0.03
		for i in LINKS + 1:
			_at.append(hung + Vector3.DOWN * LINK * i)
		_was = _at.duplicate()
		# Let it come to rest before anybody sees it.
		for i in 10:
			_step(on, world, top, 0.030, Vector3.ZERO, 0.4)
	_step(on, world, top, clampf(delta, 0.001, 0.034), speed, 1.0)


func _step(on: GridironWearer, world: Transform3D, top: Vector3, h: float, speed: Vector3, lively: float) -> void:
	# Air takes hold of it: at a sprint it leans back a little.
	var falls := (Vector3.DOWN * 9.8 - speed * DRAGS) * h * h
	var keeps := exp(-9.0 * h) * lively
	for i in range(1, LINKS + 1):
		var now := _at[i]
		_at[i] = now + ((now - _was[i]) * keeps).limit_length(0.12) + falls
		_was[i] = now
	_at[0] = world * top
	_was[0] = _at[0]
	# From here in the space of the skeleton, where he was laid.
	var home := world.affine_inverse()
	var at := home * _at
	var size := world.basis.y.length()
	var link := LINK / size
	var off := OFF / size
	var ahead := (on.hips.basis * on.ahead_in_pelvis).normalized()
	var spine := on.hips.basis.y.normalized()
	var high := (home.basis * Vector3.UP).normalized()
	var outward := PackedVector3Array()
	outward.resize(LINKS + 1)
	outward.fill(ahead)
	for round in 3:
		for i in range(1, LINKS + 1):
			var line := at[i] - at[i - 1]
			var long := line.length()
			line = line / long if long > 0.001 else -high
			# Only a thigh takes it further out than it swings by itself.
			var tips := line.angle_to(-high)
			if round == 0 and tips > SWINGS_OUT:
				line = (-high).slerp(line, SWINGS_OUT / tips).normalized() if tips < 3.1 else -high
				at[i] = at[i - 1] + line * long
			if i == 1:
				at[i] = at[0] + line * link
			else:
				var half := line * (long - link) * 0.5
				at[i] -= half
				at[i - 1] += half
		for i in range(1, LINKS + 1):
			# In front of his hips and his shirt, outside of both thighs, over the ground.
			var point := at[i]
			var flat := (point - top).dot(ahead)
			var below := (top - point).dot(spine)
			if below < 0.10 and flat < 0.0:
				point -= ahead * flat
			if below < 0.0 and round > 0:
				point += on.out_of_shirt(point, off)
			for side in 2:
				var out := on.out_of_thigh(side, point, off)
				if out != Vector3.ZERO:
					point += out
					outward[i] = out.normalized()
			at[i] = point + high * maxf(0.012 / size - point.dot(high), 0.0)
	# Cloth doesn't stretch, whatever pushes at it.
	for i in range(1, LINKS + 1):
		at[i] = at[i - 1] + (at[i] - at[i - 1]).limit_length(link * 1.06)
	_at = world * at
	var aside := on.hips.basis * on.ahead_in_pelvis.cross(Vector3.UP)
	for i in LINKS + 1:
		var up := (at[maxi(i - 1, 0)] - at[mini(i + 1, LINKS)] + high * 0.0001).normalized()
		var front := (outward[i] + outward[mini(i + 1, LINKS)] + outward[maxi(i - 1, 0)]).slide(up)
		front = front.normalized() if front.length() > 0.1 else aside.cross(up).normalized()
		skeleton.set_bone_pose_position(_bones[i], at[i])
		skeleton.set_bone_pose_rotation(_bones[i], Basis(up.cross(front), up, front).get_rotation_quaternion())
