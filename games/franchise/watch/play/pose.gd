class_name BodyPose
extends RefCounted
## One moment of a body as a row of numbers, so that two moments can be mixed. Made for a body of 1.93 m that looks along +z
## with its left at +x. Hands are kept in the chest's own frame, so that they swing round with the shoulders.

const HIPS := 0 ## Moved by, from standing straight.
const PELVIS := 3 ## Turned left, leaning forward, leaning to its left.
const TRUNK := 6 ## The same for the chest on top of it.
const HEAD := 9 ## Turned left and down, on top of the chest.
const FOOT_L := 11 ## Where, then turned left, then the heel lifted.
const FOOT_R := 16
const KNEES := 21
const HAND_L := 23
const HAND_R := 26
const PALM_L := 29
const PALM_R := 32
const FINGERS_L := 35 ## Which way they point. Nothing means straight on from the arm.
const FINGERS_R := 38
const GRIP := 41
const ELBOW_L := 43
const ELBOW_R := 46
const BAT := 49 ## Which way the bat points, from the knob.
const CHOKE := 52 ## How far the hands are apart on it.
const BOTH := 53 ## 1 with both hands on the bat, 0 with only the one at the knob.
const LIES := 54 ## How much of him lies on the ground: his seat, back or belly comes down till it touches it.
const LOOSE := 55 ## For each foot how much it hangs from its shin instead of standing. The heel lifted is then how far it points.
const SIZE := 57

const HIP_HIGH := 1.087
const CHEST := Vector3(0, 1.377, -0.03)

const USUAL := {
	"hips": Vector3(0, -0.02, 0), "pelvis": Vector3.ZERO, "trunk": Vector3.ZERO, "head": Vector2.ZERO, "fl": Vector3(0.15, 0, 0.02), "flr": Vector2(0.12, 0), "fr": Vector3(-0.15, 0, -0.02), "frr": Vector2(-0.12, 0),
	"knees": Vector2(0.12, 0.12), "hl": Vector3(0.30, 0.86, 0.08), "hr": Vector3(-0.30, 0.86, 0.08), "pl": Vector3(-1, 0, -0.1), "pr": Vector3(1, 0, -0.1), "gl": Vector3.ZERO, "gr": Vector3.ZERO, "grip": Vector2(0.45, 0.45),
	"el": Vector3(0.45, -0.2, -1), "er": Vector3(-0.45, -0.2, -1), "bat": Vector3(0, 1, 0), "choke": 0.085, "both": 1.0, "lies": 0.0, "loose": Vector2.ZERO,
}


## A pose from a few words; the rest is standing still. With "body" hands, palms and bat are given as seen from outside instead
## of by the chest.
static func make(words: Dictionary) -> PackedFloat32Array:
	var all := USUAL.duplicate()
	all.merge(words, true)
	var v := PackedFloat32Array()
	v.resize(SIZE)
	for part: Array in [["hips", HIPS], ["pelvis", PELVIS], ["trunk", TRUNK], ["fl", FOOT_L], ["fr", FOOT_R], ["el", ELBOW_L], ["er", ELBOW_R]]:
		write(v, part[1], all[part[0]])
	for part: Array in [["head", HEAD], ["flr", FOOT_L + 3], ["frr", FOOT_R + 3], ["knees", KNEES], ["grip", GRIP], ["loose", LOOSE]]:
		var two: Vector2 = all[part[0]]
		v[part[1]] = two.x
		v[part[1] + 1] = two.y
	v[CHOKE] = all["choke"]
	v[BOTH] = all["both"]
	v[LIES] = all["lies"]
	var frame := chest(v)
	var back := frame.basis.inverse()
	var body := words.has("body")
	for part: Array in [["hl", HAND_L], ["hr", HAND_R]]:
		var at: Vector3 = all[part[0]]
		write(v, part[1], back * (at - frame.origin) + CHEST if body and words.has(part[0]) else at)
	for part: Array in [["pl", PALM_L], ["pr", PALM_R], ["gl", FINGERS_L], ["gr", FINGERS_R], ["bat", BAT]]:
		var way: Vector3 = all[part[0]]
		write(v, part[1], (back * way if body and words.has(part[0]) else way).normalized())
	return v


static func write(v: PackedFloat32Array, at: int, what: Vector3) -> void:
	v[at] = what.x
	v[at + 1] = what.y
	v[at + 2] = what.z


static func read(v: PackedFloat32Array, at: int) -> Vector3:
	return Vector3(v[at], v[at + 1], v[at + 2])


static func turned(yaw: float, lean: float, side: float) -> Basis:
	return Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, lean) * Basis(Vector3.BACK, -side)


## Where the chest bone is and how it is turned.
static func chest(v: PackedFloat32Array) -> Transform3D:
	var low := turned(v[PELVIS], v[PELVIS + 1], v[PELVIS + 2])
	var high := turned(v[PELVIS] + v[TRUNK], v[PELVIS + 1] + v[TRUNK + 1], v[PELVIS + 2] + v[TRUNK + 2])
	var middle := turned(v[PELVIS] + v[TRUNK] * 0.4, v[PELVIS + 1] + v[TRUNK + 1] * 0.5, v[PELVIS + 2] + v[TRUNK + 2] * 0.5)
	return Transform3D(high, Vector3(v[0], v[1] + HIP_HIGH, v[2] - 0.03) + low * Vector3(0, 0.114, 0) + middle * Vector3(0, 0.176, 0))


## The same pose for a left-hander.
static func mirrored(v: PackedFloat32Array) -> PackedFloat32Array:
	var m := v.duplicate()
	m[HIPS] = -v[HIPS]
	for at: int in [PELVIS, TRUNK]:
		m[at] = -v[at]
		m[at + 2] = -v[at + 2]
	m[HEAD] = -v[HEAD]
	for pair: Array in [[FOOT_L, FOOT_R], [HAND_L, HAND_R], [PALM_L, PALM_R], [FINGERS_L, FINGERS_R], [ELBOW_L, ELBOW_R]]:
		for k in 2:
			var from: int = pair[k]
			var to: int = pair[1 - k]
			m[to] = -v[from]
			m[to + 1] = v[from + 1]
			m[to + 2] = v[from + 2]
			if from in [FOOT_L, FOOT_R]:
				m[to + 3] = -v[from + 3]
				m[to + 4] = v[from + 4]
	for at: int in [KNEES, GRIP, LOOSE]:
		m[at] = v[at + 1]
		m[at + 1] = v[at]
	m[BAT] = -v[BAT]
	return m


static func mix(into: PackedFloat32Array, with: PackedFloat32Array, share: float) -> void:
	if share <= 0.0:
		return
	for i in SIZE:
		into[i] += (with[i] - into[i]) * share


## Only the upper body.
static func mix_top(into: PackedFloat32Array, with: PackedFloat32Array, share: float) -> void:
	if share <= 0.0:
		return
	for i in range(TRUNK, FOOT_L):
		into[i] += (with[i] - into[i]) * share
	for i in range(HAND_L, LIES):
		into[i] += (with[i] - into[i]) * share
