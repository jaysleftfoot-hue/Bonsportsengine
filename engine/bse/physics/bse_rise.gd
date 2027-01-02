class_name BseRise
extends RefCounted
## Recorded ways of getting up from the ground that a body aims for, each also mirrored. Nobody lies the same way twice: he joins the one
## that fits how he lies, at the moment that fits best, and goes on from there. Muscles and the ground carry him; if somebody lies on him
## he doesn't get there. Made by tools/clips/rises.mjs.
##
## Only directions are kept, so it fits a body of any size. In a clip's own space x is his left, y up, and z where he faces in the end.

var rate := 30.0
var names: Array[String] = []
## The last frame each may be joined at.
var _joins := PackedInt32Array()
## For each clip and frame: the trunk as a basis, the way from neck to head, and eight limbs: thighs, shins, upper arms and forearms.
var _trunks: Array[Array] = []
var _heads: Array[PackedVector3Array] = []
var _limbs: Array[PackedVector3Array] = []
## How fast the hips go over the ground, in leg lengths a second.
var _goes: Array[PackedVector3Array] = []
## Which feet stand still on the ground: 1 left + 2 right.
var _down: Array[PackedInt32Array] = []
## How much faster somebody in a hurry goes through each moment: the recorded ones took their time, and sat for a while first.
var _hurry: Array[PackedFloat32Array] = []
## How fast the limbs of a man in a hurry go, in the recording's own measure, and how much faster than recorded he goes at most.
const QUICK := 10.0
const QUICKEST := 2.2

static var _read := {}


static func from_file(path: String) -> BseRise:
	if not _read.has(path):
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		var made := BseRise.new()
		made.rate = data["rate"]
		for clip: Dictionary in data["clips"]:
			var trunks := []
			var heads := PackedVector3Array()
			var limbs := PackedVector3Array()
			var goes := PackedVector3Array()
			var down := PackedInt32Array()
			for f: Array in clip["frames"]:
				# His trunk is one piece: half of how the hips are turned, half of how the chest is.
				var left := (Vector3(f[0][0], f[0][1], f[0][2]) + Vector3(f[1][0], f[1][1], f[1][2])).normalized()
				var up := Vector3(f[1][3], f[1][4], f[1][5])
				up = (up - left * up.dot(left)).normalized()
				trunks.append(Basis(left, up, left.cross(up)))
				heads.append(Vector3(f[2][0], f[2][1], f[2][2]).normalized())
				for i in 8:
					limbs.append(Vector3(f[3][i * 3], f[3][i * 3 + 1], f[3][i * 3 + 2]))
				goes.append(Vector3(f[4][0], 0, f[4][1]))
				down.append(int(f[6]))
			made.names.append(clip["name"])
			made._joins.append(int(clip["join"]))
			made._trunks.append(trunks)
			made._heads.append(heads)
			made._limbs.append(limbs)
			made._goes.append(goes)
			made._down.append(down)
			made._hurry.append(made._quicker(made.names.size() - 1))
		_read[path] = made
	return _read[path]


## Which one fits how he lies, and from where: x the clip, y the frame, z how far he has to turn it about the vertical to fit him.
## `limbs` are his eight limbs as unit vectors in the world.
func joins(facing: Basis, limbs: PackedVector3Array) -> Vector3:
	var best := INF
	var found := Vector3.ZERO
	var down := Vector3(facing.x.y, facing.y.y, facing.z.y)
	var his := PackedVector3Array()
	for way in limbs:
		his.append(way * facing)
	for clip in names.size():
		for k in range(0, _joins[clip] + 1, 2):
			var trunk: Basis = _trunks[clip][k]
			var off := down.distance_squared_to(Vector3(trunk.x.y, trunk.y.y, trunk.z.y)) * 4.0
			if off >= best:
				continue
			for i in 8:
				off += his[i].distance_squared_to(_limbs[clip][k * 8 + i] * trunk) * (0.30 if i < 4 else 0.15)
			# Better from the start than in the middle, if it is all the same.
			off += k * 0.004
			if off < best:
				best = off
				var across := 0.0
				var along := 0.0
				for axis in 3:
					along += trunk[axis].x * facing[axis].x + trunk[axis].z * facing[axis].z
					across += trunk[axis].z * facing[axis].x - trunk[axis].x * facing[axis].z
				found = Vector3(clip, k, atan2(across, along))
	return found


## Where little moves, he can go faster. What is quick already stays as it was recorded.
func _quicker(clip: int) -> PackedFloat32Array:
	var many := _heads[clip].size()
	var by := PackedFloat32Array()
	for k in many:
		var from := maxi(k - 4, 0)
		var to := mini(k + 4, many - 1)
		var moves := 0.0
		for axis in 3:
			moves += (_trunks[clip][from] as Basis)[axis].distance_squared_to((_trunks[clip][to] as Basis)[axis]) * 2.0
		for i in 8:
			moves += _limbs[clip][from * 8 + i].distance_squared_to(_limbs[clip][to * 8 + i]) * (1.0 if i < 4 else 0.5)
		by.append(clampf(QUICK * (to - from) / rate / maxf(sqrt(moves), 0.01), 1.0, QUICKEST))
	return by


func hurry(clip: int, at: float) -> float:
	return _hurry[clip][clampi(int(at), 0, _hurry[clip].size() - 1)]


func lasts(clip: int) -> float:
	return _heads[clip].size() - 1.0


func trunk(clip: int, at: float) -> Basis:
	var k := clampi(int(at), 0, _trunks[clip].size() - 2)
	return (_trunks[clip][k] as Basis).slerp(_trunks[clip][k + 1], clampf(at - k, 0, 1))


func head(clip: int, at: float) -> Vector3:
	var k := clampi(int(at), 0, _heads[clip].size() - 2)
	return _heads[clip][k].lerp(_heads[clip][k + 1], clampf(at - k, 0, 1)).normalized()


## 0 to 7: thigh left and right, shin, upper arm, forearm.
func limb(clip: int, at: float, which: int) -> Vector3:
	var k := clampi(int(at), 0, _heads[clip].size() - 2)
	return _limbs[clip][k * 8 + which].lerp(_limbs[clip][k * 8 + 8 + which], clampf(at - k, 0, 1)).normalized()


func goes(clip: int, at: float) -> Vector3:
	return _goes[clip][clampi(int(at), 0, _goes[clip].size() - 1)]


func stands_on(clip: int, at: float, side: int) -> bool:
	return _down[clip][clampi(int(at), 0, _down[clip].size() - 1)] & (1 << side) != 0
