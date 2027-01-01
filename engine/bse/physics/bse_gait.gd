class_name BseGait
extends RefCounted
## How real runners run: recorded strides at several speeds, made by tools/clips/cycle.mjs. A body's legs and arms aim for them;
## where its feet really are, how it leans and what it runs into stay the work of the physics.
##
## Only directions and shares are kept, so it fits every body. A stride starts when the left foot lands. x is to the left, y up, z ahead.

const SAMPLES := 32
## Faster than the fastest recording the strides get longer and the knees come higher, up to this many times as much.
const MOST := 1.45

var _speeds := PackedFloat32Array()
## For each gait and moment: thighs, shins, upper arms and forearms, left and right.
var _limbs: Array[PackedVector3Array] = []
## How far the hips are over or under their middle height, in lengths of the leg.
var _bobs: Array[PackedFloat32Array] = []
## The share of a stride a foot is down.
var _stands := PackedFloat32Array()
## Which two gaits are mixed now, and how much of the second.
var _one := 0
var _two := 0
var _mix := 0.0

static var _read := {}


## Every body needs one of its own, because bodies are worked out on several threads at once. The recordings themselves are shared.
static func from_file(path: String) -> BseGait:
	if not _read.has(path):
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		var made := BseGait.new()
		for gait: Dictionary in data["gaits"]:
			var limbs := PackedVector3Array()
			var highs := PackedFloat32Array()
			var middle := 0.0
			for f: Array in gait["frames"]:
				for i in 8:
					limbs.append(Vector3(f[3][i * 3], f[3][i * 3 + 1], f[3][i * 3 + 2]).normalized())
				highs.append(f[4])
				middle += f[4] / SAMPLES
			for k in highs.size():
				highs[k] -= middle
			made._speeds.append(gait["speed"])
			made._stands.append(gait["stand"])
			made._limbs.append(limbs)
			made._bobs.append(highs)
		_read[path] = made
	var all: BseGait = _read[path]
	var own := BseGait.new()
	own._speeds = all._speeds
	own._stands = all._stands
	own._limbs = all._limbs
	own._bobs = all._bobs
	return own


## `pace` in lengths of the leg a second. Gaits are in the file from slow to fast.
func pick(pace: float) -> void:
	_one = 0
	while _one < _speeds.size() - 2 and pace > _speeds[_one + 1]:
		_one += 1
	_two = mini(_one + 1, _speeds.size() - 1)
	_mix = clampf((pace - _speeds[_one]) / maxf(_speeds[_two] - _speeds[_one], 0.01), 0.0, 1.0)


func _limb_of(gait: int, k: float, which: int) -> Vector3:
	var a := int(k) % SAMPLES
	var b := (a + 1) % SAMPLES
	return _limbs[gait][a * 8 + which].lerp(_limbs[gait][b * 8 + which], k - floorf(k))


## 0 thigh, 1 shin, 2 upper arm, 3 forearm; `side` is 0 for left.
func limb(phase: float, which: int, side: int) -> Vector3:
	var k := fposmod(phase, 1.0) * SAMPLES
	return _limb_of(_one, k, which * 2 + side).lerp(_limb_of(_two, k, which * 2 + side), _mix).normalized()


func stand() -> float:
	return lerpf(_stands[_one], _stands[_two], _mix)


## From the hip to the ankle, in lengths of the leg, `share` of the way from where that foot leaves the ground to where it lands.
func swing(share: float, side: int, thigh_part: float) -> Vector3:
	var at := lerpf(stand(), 1.0, share) + 0.5 * side
	return limb(at, 0, side) * thigh_part + limb(at, 1, side) * (1.0 - thigh_part)


func bob(phase: float) -> float:
	var k := fposmod(phase, 1.0) * SAMPLES
	var a := int(k) % SAMPLES
	var b := (a + 1) % SAMPLES
	var s := k - floorf(k)
	return lerpf(lerpf(_bobs[_one][a], _bobs[_one][b], s), lerpf(_bobs[_two][a], _bobs[_two][b], s), _mix)
