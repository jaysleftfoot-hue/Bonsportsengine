class_name Deliveries
extends RefCounted
## The deliveries of the pitchers: what is different from BallMoves.MOVES["pitch"] by moment, made out of the word a pitcher carries
## (PitchStyle). The first is the usual one.

static var ALL: Array[Dictionary] = [{"pitch": {}, "windup": {}, "at": {}, "roll": 0.0, "glove": 1.0, "low": false}]
static var _known := {}

## Arm angle, then trunk and hand as the arm is laid back and as the ball leaves, and how the hand is turned.
const SLOTS: Array = [
	[0.0, Vector3(-0.38, 0.05, -0.02), Vector3(-0.60, 1.52, -0.20), Vector3(0.14, 0.30, 0.0), Vector3(-0.72, 1.60, 0.32), Vector3(-0.70, 0.20, 0.68), Vector3(0.65, -0.15, 0.75)],
	[0.35, Vector3(-0.35, -0.03, 0.06), Vector3(-0.53, 1.62, -0.23), Vector3(0.06, 0.22, 0.10), Vector3(-0.67, 1.86, 0.30), Vector3(-0.25, 0.70, 0.65), Vector3(0.25, -0.35, 0.90)],
	[0.65, Vector3(-0.35, -0.05, 0.12), Vector3(-0.50, 1.66, -0.24), Vector3(0.02, 0.18, 0.20), Vector3(-0.54, 2.02, 0.27), Vector3(0.05, 0.75, 0.65), Vector3(0.1, -0.4, 0.95)],
	[1.0, Vector3(-0.35, -0.05, 0.22), Vector3(-0.46, 1.70, -0.24), Vector3(0.02, 0.14, 0.28), Vector3(-0.38, 2.10, 0.22), Vector3(0.08, 0.76, 0.64), Vector3(0.05, -0.4, 0.95)],
]
## Height of the lift, then the foot on its way up and at the top.
const LIFTS: Array = [
	[0.0, Vector3(-0.12, 0.20, 0.24), Vector3(-0.14, 0.30, 0.28)],
	[0.6, Vector3(-0.29, 0.60, 0.13), Vector3(-0.30, 0.68, 0.18)],
	[1.0, Vector3(-0.25, 0.70, 0.24), Vector3(-0.27, 0.84, 0.28)],
]


static func of(word: String) -> int:
	if not _known.has(word):
		ALL.append(build(PitchStyle.read(word)))
		_known[word] = ALL.size() - 1
	return _known[word]


## What lies at `part` between the rows of a table.
static func _between(rows: Array, part: float) -> Array:
	var k := 0
	while k < rows.size() - 2 and part > rows[k + 1][0]:
		k += 1
	var share := clampf(inverse_lerp(rows[k][0], rows[k + 1][0], part), 0.0, 1.0)
	var made := []
	for i in range(1, (rows[k] as Array).size()):
		made.append((rows[k][i] as Vector3).lerp(rows[k + 1][i], share))
	return made


static func build(says: Dictionary) -> Dictionary:
	var arm := _between(SLOTS, says["slot"])
	var coil: float = says["coil"]
	var hands := (float(says["hands"]) - 0.45) * 0.30
	var glove: float = (float(says["glove"]) - 0.5) * 2.0
	var lifts := func(lift: float) -> Dictionary:
		var foot := _between(LIFTS, lift)
		# His back to the plate, and his eyes still on it.
		var turn := coil * 0.34
		return {
			-0.95: {"fl": foot[0], "pelvis": Vector3(-1.62 - turn * 0.7, -0.02, 0), "head": Vector2(1.38 + turn * 0.45, 0.05), "hl": Vector3(0.045, 1.33 + hands, 0.28), "hr": Vector3(-0.195, 1.345 + hands, 0.21)},
			-0.72: {"fl": foot[1], "pelvis": Vector3(-1.68 - turn, 0.0, 0), "trunk": Vector3(-0.08 - turn * 0.5, 0.04 - 0.06 * lift, 0), "head": Vector2(1.42 + turn * 0.7, 0.05), "hl": Vector3(0.05, 1.20 + hands * 0.8, 0.28), "hr": Vector3(-0.215, 1.21 + hands * 0.8, 0.255)},
			-0.42: {"hl": Vector3(0.42, 1.36 + glove * 0.10, 0.20)},
			-0.27: {"hl": Vector3(0.60, 1.46 + glove * 0.17, 0.18)},
			-0.15: {"hl": Vector3(0.64, 1.50 + glove * 0.16, 0.14)},
			-0.06: {"trunk": arm[0], "hr": arm[1]},
			0.0: {"trunk": arm[2], "hr": arm[3], "gr": arm[4], "pr": arm[5]},
		}
	var pause: float = says["pause"]
	return {
		"pitch": lifts.call(float(says["lift"])),
		# With nobody to run on him also the quick one lifts his knee.
		"windup": lifts.call(maxf(says["lift"], 0.45)),
		"at": {-0.95: -0.95 - 0.07 * pause, -0.72: -0.72 + 0.07 * pause},
		# The recorded man throws from three quarters and leans as such a man does.
		"roll": (float(says["tilt"]) - 0.45) * 0.44,
		"glove": 1.0 - 0.65 * absf(glove),
		"low": says["slot"] < 0.42,
	}
