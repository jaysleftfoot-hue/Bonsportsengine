class_name BseClip
extends RefCounted
## A recorded movement that a body aims for. It is the baseline of how he looks; muscles carry him there, and contact, balance and what
## he has to reach change it. Made by tools/clips/make.mjs.
##
## Only directions are kept, so it fits a body of any size. In the clip's own space x is to the left, y up, and z where it goes.

var name := ""
var rate := 60.0
## The moment of the first frame, in seconds. 0 is what the clip is about, such as when a ball leaves the hand.
var starts := 0.0
## No further than this does the trunk lean, in radians, whatever the recorded man did. It comes near it softly.
var leans_most := 9.0
var _up := PackedVector3Array()
var _turns := PackedVector2Array()
## Eight for each frame: thighs, shins, upper arms and forearms, left and right.
var _limbs := PackedVector3Array()
var _speed := PackedVector2Array()
var _down := PackedInt32Array()
## Only in newer recordings: how high the hips are, in lengths of his leg, and which way the head goes up from the neck.
var _high := PackedFloat32Array()
var _heads := PackedVector3Array()

static var _read := {}


static func from_file(path: String) -> BseClip:
	if not _read.has(path):
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		var clip := BseClip.new()
		clip.name = data["name"]
		clip.rate = data["rate"]
		clip.starts = data["from"]
		for f: Array in data["frames"]:
			clip._up.append(Vector3(f[0][0], f[0][1], f[0][2]))
			clip._turns.append(Vector2(deg_to_rad(f[1]), deg_to_rad(f[2])))
			for i in 8:
				clip._limbs.append(Vector3(f[3][i * 3], f[3][i * 3 + 1], f[3][i * 3 + 2]))
			clip._speed.append(Vector2(f[4][0], f[4][1]))
			clip._down.append(int(f[5]))
			if f.size() > 7:
				clip._high.append(f[6])
				clip._heads.append(Vector3(f[7][0], f[7][1], f[7][2]))
		_read[path] = clip
	return _read[path]


func ends() -> float:
	return starts + (_up.size() - 1) / rate


func _spot(t: float) -> Vector2:
	var k := clampf((t - starts) * rate, 0.0, _up.size() - 1.001)
	return Vector2(floorf(k), k - floorf(k))


## Which way the trunk goes up from the hips.
func up(t: float) -> Vector3:
	var s := _spot(t)
	var way := _up[int(s.x)].lerp(_up[int(s.x) + 1], s.y).normalized()
	var off := acos(clampf(way.y, -1.0, 1.0))
	var free := leans_most * 0.7
	if off <= free:
		return way
	var least := free + (leans_most - free) * (1.0 - exp((free - off) / (leans_most - free)))
	return Vector3.UP.slerp(way, least / off)


## How far hips (x) and shoulders (y) are turned to his right, in radians.
func turns(t: float) -> Vector2:
	var s := _spot(t)
	return _turns[int(s.x)].lerp(_turns[int(s.x) + 1], s.y)


## 0 thigh, 1 shin, 2 upper arm, 3 forearm; `side` is 0 for left.
func limb(t: float, which: int, side: int) -> Vector3:
	var s := _spot(t)
	var k := int(s.x) * 8 + which * 2 + side
	return _limbs[k].lerp(_limbs[k + 8], s.y).normalized()


## How fast his hips go, in lengths of his leg a second.
func speed(t: float) -> Vector3:
	var s := _spot(t)
	var v := _speed[int(s.x)].lerp(_speed[int(s.x) + 1], s.y)
	return Vector3(v.x, 0, v.y)


func stands_on(t: float, side: int) -> bool:
	return _down[int(_spot(t).x)] & (1 << side) != 0


## How high his hips are, in lengths of his leg; 0 if the recording doesn't say.
func high(t: float) -> float:
	if _high.is_empty():
		return 0.0
	var s := _spot(t)
	return lerpf(_high[int(s.x)], _high[int(s.x) + 1], s.y)


## Which way the head goes up from the neck; without a word on it, the way the trunk goes.
func head(t: float) -> Vector3:
	if _heads.is_empty():
		return up(t)
	var s := _spot(t)
	return _heads[int(s.x)].lerp(_heads[int(s.x) + 1], s.y).normalized()
