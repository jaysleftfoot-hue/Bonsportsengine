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

## How high the hips are on average, in lengths of the leg.
var _middles := PackedFloat32Array()
## For each gait and moment what hands and feet do, where the recording knows it: fingers and palm of the left and the right hand, told by the
## arm (x towards his middle round the hinge of the elbow, y along the forearm), then how far left toes hang from a right angle with the
## shin and how far they bend against the foot, and the same on the right.
var _hands: Array[PackedVector3Array] = []
var _feet: Array[PackedFloat32Array] = []
## For each gait and moment what the trunk does over its middle: how far it goes to the left (x) and ahead (y), and how far hips (z) and
## shoulders (w) are turned to his right, in radians.
var _trunks: Array[PackedVector4Array] = []
## True for steps the other way round: a recording to the left then serves for the right.
var mirror := false

static var _read := {}


## Every body needs one of its own, because bodies are worked out on several threads at once. The recordings themselves are shared.
## `way` is for a file with several ways to go: ahead, back or side.
static func from_file(path: String, way := "") -> BseGait:
	var name := path + way
	if not _read.has(name):
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		var made := BseGait.new()
		for gait: Dictionary in (data["gaits"] if way == "" else data["ways"][way]):
			var limbs := PackedVector3Array()
			var highs := PackedFloat32Array()
			var hands := PackedVector3Array()
			var feet := PackedFloat32Array()
			var middle := 0.0
			var trunk := PackedVector4Array()
			var usual := Vector4.ZERO
			for f: Array in gait["frames"]:
				for i in 8:
					limbs.append(Vector3(f[3][i * 3], f[3][i * 3 + 1], f[3][i * 3 + 2]).normalized())
				highs.append(f[4])
				trunk.append(Vector4(f[0][0], f[0][2], deg_to_rad(f[1]), deg_to_rad(f[2])))
				usual += trunk[-1] / SAMPLES
				middle += f[4] / SAMPLES
				if f.size() > 5:
					for i in 4:
						hands.append(Vector3(f[5][i * 3], f[5][i * 3 + 1], f[5][i * 3 + 2]).normalized())
					feet.append_array(PackedFloat32Array(f[6]))
			for k in highs.size():
				highs[k] -= middle
				trunk[k] -= usual
			limbs = _closed_ways(limbs)
			hands = _closed_ways(hands)
			highs = _closed(highs, 1)
			feet = _closed(feet, 4)
			trunk = _closed_trunk(trunk)
			made._speeds.append(gait["speed"])
			made._stands.append(gait["stand"])
			made._limbs.append(limbs)
			made._bobs.append(highs)
			made._middles.append(middle)
			made._hands.append(hands)
			made._trunks.append(trunk)
			made._feet.append(feet)
		_read[name] = made
	var all: BseGait = _read[name]
	var own := BseGait.new()
	own._speeds = all._speeds
	own._stands = all._stands
	own._limbs = all._limbs
	own._bobs = all._bobs
	own._middles = all._middles
	own._hands = all._hands
	own._trunks = all._trunks
	own._feet = all._feet
	return own


## A recorded stride never ends quite as it began, so where its end meets its beginning every limb would get a jolt, once a stride. What is
## kept is the part of it that repeats: a mean and this many waves a stride. Real legs and arms hardly hold any faster ones.
const WAVES := 7


## `many` numbers for each moment, one after the other.
static func _closed(was: PackedFloat32Array, many: int) -> PackedFloat32Array:
	var out := was.duplicate()
	for c in many if was.size() == SAMPLES * many else 0:
		for k in SAMPLES:
			out[k * many + c] = 0.0
		for w in WAVES + 1:
			var a := 0.0
			var b := 0.0
			for k in SAMPLES:
				a += was[k * many + c] * cos(TAU * w * k / SAMPLES)
				b += was[k * many + c] * sin(TAU * w * k / SAMPLES)
			var share := (1.0 if w == 0 else 2.0) / SAMPLES
			for k in SAMPLES:
				out[k * many + c] += share * (a * cos(TAU * w * k / SAMPLES) + b * sin(TAU * w * k / SAMPLES))
	return out


static func _closed_ways(was: PackedVector3Array) -> PackedVector3Array:
	var flat := PackedFloat32Array()
	for one in was:
		flat.append_array([one.x, one.y, one.z])
	flat = _closed(flat, was.size() / SAMPLES * 3)
	var out := PackedVector3Array()
	for k in was.size():
		out.append(Vector3(flat[k * 3], flat[k * 3 + 1], flat[k * 3 + 2]).normalized())
	return out


static func _closed_trunk(was: PackedVector4Array) -> PackedVector4Array:
	var flat := PackedFloat32Array()
	for one in was:
		flat.append_array([one.x, one.y, one.z, one.w])
	flat = _closed(flat, 4)
	var out := PackedVector4Array()
	for k in was.size():
		out.append(Vector4(flat[k * 4], flat[k * 4 + 1], flat[k * 4 + 2], flat[k * 4 + 3]))
	return out


## One set of strides out of several, from slow to fast: each part is a set, which of its gaits, and for what speed it stands here.
## Nobody changes from a walk to a run bit by bit: he walks, only faster, until he runs. So a walk may stand for two speeds.
static func joined(name: String, parts: Array) -> BseGait:
	if not _read.has(name):
		var made := BseGait.new()
		for part: Array in parts:
			var from: BseGait = part[0]
			var which: int = part[1]
			made._speeds.append(part[2])
			made._stands.append(from._stands[which])
			made._limbs.append(from._limbs[which])
			made._bobs.append(from._bobs[which])
			made._middles.append(from._middles[which])
			made._hands.append(from._hands[which])
			made._trunks.append(from._trunks[which])
			made._feet.append(from._feet[which])
		_read[name] = made
	return from_file(name)


## `pace` in lengths of the leg a second. Gaits are in the file from slow to fast.
func pick(pace: float) -> void:
	_one = 0
	while _one < _speeds.size() - 2 and pace > _speeds[_one + 1]:
		_one += 1
	_two = mini(_one + 1, _speeds.size() - 1)
	_mix = clampf((pace - _speeds[_one]) / maxf(_speeds[_two] - _speeds[_one], 0.01), 0.0, 1.0)


func _limb_of(gait: int, k: float, which: int) -> Vector3:
	# Round the corners: with straight lines from one recorded moment to the next a leg would jerk at every one of them.
	var a := int(k) % SAMPLES
	var all := _limbs[gait]
	return all[a * 8 + which].cubic_interpolate(all[(a + 1) % SAMPLES * 8 + which], all[(a + SAMPLES - 1) % SAMPLES * 8 + which], all[(a + 2) % SAMPLES * 8 + which], k - floorf(k))


## 0 thigh, 1 shin, 2 upper arm, 3 forearm; `side` is 0 for left.
func limb(phase: float, which: int, side: int) -> Vector3:
	if mirror:
		phase += 0.5
		side = 1 - side
	var k := fposmod(phase, 1.0) * SAMPLES
	var is_at := _limb_of(_one, k, which * 2 + side).lerp(_limb_of(_two, k, which * 2 + side), _mix).normalized()
	return Vector3(-is_at.x, is_at.y, is_at.z) if mirror else is_at


## Which way the fingers (0) or the palm (1) go, told by the arm.
func hand(phase: float, which: int, side: int) -> Vector3:
	if mirror:
		phase += 0.5
		side = 1 - side
	var k := fposmod(phase, 1.0) * SAMPLES
	var a := (int(k) % SAMPLES) * 4 + side * 2 + which
	var b := ((int(k) + 1) % SAMPLES) * 4 + side * 2 + which
	var s := k - floorf(k)
	return _hands[_one][a].lerp(_hands[_one][b], s).lerp(_hands[_two][a].lerp(_hands[_two][b], s), _mix).normalized()


## How far the toes hang (0) and bend (1), in radians.
func foot(phase: float, which: int, side: int) -> float:
	if mirror:
		phase += 0.5
		side = 1 - side
	var k := fposmod(phase, 1.0) * SAMPLES
	var a := (int(k) % SAMPLES) * 4 + side * 2 + which
	var b := ((int(k) + 1) % SAMPLES) * 4 + side * 2 + which
	var s := k - floorf(k)
	return lerpf(lerpf(_feet[_one][a], _feet[_one][b], s), lerpf(_feet[_two][a], _feet[_two][b], s), _mix)


## What the trunk does over the stride, as in _trunks.
func trunk(phase: float) -> Vector4:
	var k := fposmod(phase + (0.5 if mirror else 0.0), 1.0) * SAMPLES
	var a := int(k) % SAMPLES
	var b := (a + 1) % SAMPLES
	var s := k - floorf(k)
	var is_at := _trunks[_one][a].lerp(_trunks[_one][b], s).lerp(_trunks[_two][a].lerp(_trunks[_two][b], s), _mix)
	return Vector4(-is_at.x, is_at.y, -is_at.z, -is_at.w) if mirror else is_at


func stand() -> float:
	return lerpf(_stands[_one], _stands[_two], _mix)


## From the hip to the ankle, in lengths of the leg, `share` of the way from where that foot leaves the ground to where it lands.
func swing(share: float, side: int, thigh_part: float) -> Vector3:
	var at := lerpf(stand(), 1.0, share) + 0.5 * side
	return limb(at, 0, side) * thigh_part + limb(at, 1, side) * (1.0 - thigh_part)


## How high the recorded hips are above the ankle of a standing foot, in lengths of the leg.
func high(phase: float) -> float:
	return lerpf(_middles[_one], _middles[_two], _mix) + bob(phase)


func bob(phase: float) -> float:
	var k := fposmod(phase, 1.0) * SAMPLES
	var a := int(k) % SAMPLES
	var b := (a + 1) % SAMPLES
	var s := k - floorf(k)
	return lerpf(lerpf(_bobs[_one][a], _bobs[_one][b], s), lerpf(_bobs[_two][a], _bobs[_two][b], s), _mix)
