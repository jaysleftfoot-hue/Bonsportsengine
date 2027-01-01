class_name BattingStances
extends RefCounted
## Six ways to stand at the plate, as data only: poses at moments, nothing here plays them. BallMoves and BallActor read it.
##
## A pose is a row of words as in BodyPose.make, in metres on a body of 1.93 m, for a right-hander who looks at the plate (+z)
## with the pitcher at his left (+x). "fl" is the lead foot, "fr" the rear one. Angles are radians except "barrel".
## "barrel" is how far the bat leans from upright towards the catcher and towards the umpire behind him, in degrees, as seen from
## outside. Moment 0 is contact. Each pose goes on from the one before it. From PLANT on everybody swings the same way, so that
## the barrel is at the same place at contact whatever his stance is.

const PLANT := -0.20
## A shoulder's width on that body.
const SHOULDERS := 0.42

## "waggle": degrees to each side. "oval": how much of that goes the other way too. "loads": when it begins to die down and when
## it is gone. "land": the lead foot at the plant.
const ALL: Array[Dictionary] = [
	{
		"key": "A", "name": "quiet and balanced", "waggle": 5.0, "oval": 0.35, "loads": Vector2(-0.90, -0.50),
		"still": {"hips": Vector3(-0.02, -0.09, -0.04), "pelvis": Vector3(0.0, 0.12, 0), "trunk": Vector3(-0.14, 0.09, 0), "head": Vector2(1.12, 0.02), "fl": Vector3(0.265, 0, 0.0), "flr": Vector2(0.20, 0), "fr": Vector3(-0.26, 0, 0), "hl": Vector3(-0.13, 1.40, 0.25), "barrel": Vector2(15, 10)},
		"load": [
			[-0.90, {}],
			[-0.50, {"hips": Vector3(-0.15, -0.115, -0.04), "pelvis": Vector3(-0.08, 0.14, 0), "trunk": Vector3(-0.28, 0.09, 0), "head": Vector2(1.35, 0.03), "fl": Vector3(0.29, 0.070, 0.0), "flr": Vector2(0.15, 0.42), "hl": Vector3(-0.20, 1.42, 0.18), "barrel": Vector2(24, 18)}],
		],
		"land": Vector3(0.39, 0, 0.0),
	},
	{
		"key": "B", "name": "tall, high hands, slow leg lift", "waggle": 4.0, "oval": 0.5, "loads": Vector2(-1.25, -0.80),
		"still": {"hips": Vector3(-0.03, -0.035, -0.02), "pelvis": Vector3(0.10, 0.05, 0), "trunk": Vector3(-0.16, 0.03, 0), "head": Vector2(1.05, 0.05), "fl": Vector3(0.225, 0, -0.045), "flr": Vector2(0.35, 0.10), "fr": Vector3(-0.235, 0, 0), "hl": Vector3(-0.19, 1.57, 0.20), "barrel": Vector2(10, 8)},
		"load": [
			[-1.25, {}],
			[-0.95, {"hips": Vector3(-0.13, -0.05, -0.02), "pelvis": Vector3(0.0, 0.06, -0.02), "fl": Vector3(0.12, 0.09, 0.0), "flr": Vector2(0.20, 0.45)}],
			[-0.60, {"hips": Vector3(-0.185, -0.07, -0.02), "pelvis": Vector3(-0.16, 0.05, -0.05), "trunk": Vector3(-0.26, 0.06, 0.03), "head": Vector2(1.40, 0.04), "fl": Vector3(-0.03, 0.42, 0.16), "flr": Vector2(-0.05, 0.45), "hl": Vector3(-0.22, 1.53, 0.16), "barrel": Vector2(20, 16)}],
			[-0.38, {"hips": Vector3(-0.13, -0.11, -0.03), "pelvis": Vector3(-0.08, 0.10, 0), "trunk": Vector3(-0.42, 0.08, 0), "fl": Vector3(0.24, 0.16, 0.06), "flr": Vector2(0.25, 0.20)}],
		],
		"land": Vector3(0.47, 0, 0.0),
	},
	{
		"key": "C", "name": "wide and low, no stride", "waggle": 2.0, "oval": 0.3, "loads": Vector2(-0.80, -0.48),
		"still": {"hips": Vector3(-0.03, -0.25, -0.10), "pelvis": Vector3(0.0, 0.30, 0), "trunk": Vector3(-0.16, 0.14, 0), "head": Vector2(1.12, -0.08), "fl": Vector3(0.33, 0, 0.0), "flr": Vector2(0.32, 0), "fr": Vector3(-0.32, 0, 0), "frr": Vector2(-0.10, 0), "knees": Vector2(0.12, 0.10), "hl": Vector3(-0.19, 1.45, 0.20), "barrel": Vector2(35, 18)},
		"load": [
			[-0.80, {}],
			[-0.48, {"hips": Vector3(-0.08, -0.26, -0.09), "pelvis": Vector3(-0.10, 0.28, 0), "trunk": Vector3(-0.30, 0.13, 0), "head": Vector2(1.38, -0.05), "flr": Vector2(0.28, 0.24), "hl": Vector3(-0.22, 1.45, 0.16), "barrel": Vector2(27, 18)}],
		],
		"land": Vector3(0.33, 0, 0.0),
	},
	{
		"key": "D", "name": "open with a toe tap", "waggle": 7.0, "oval": 0.45, "loads": Vector2(-1.10, -0.60),
		"still": {"hips": Vector3(-0.06, -0.12, -0.07), "pelvis": Vector3(0.48, 0.15, 0), "trunk": Vector3(-0.28, 0.10, 0), "head": Vector2(0.85, 0.02), "fl": Vector3(0.27, 0, -0.175), "flr": Vector2(0.70, 0.12), "fr": Vector3(-0.27, 0, 0), "hl": Vector3(-0.15, 1.49, 0.24), "barrel": Vector2(20, 12)},
		"load": [
			[-1.10, {}],
			[-0.92, {"hips": Vector3(-0.18, -0.12, -0.05), "pelvis": Vector3(0.20, 0.15, 0), "fl": Vector3(0.18, 0.10, -0.10), "flr": Vector2(0.50, 0.35)}],
			[-0.74, {"hips": Vector3(-0.13, -0.13, -0.05), "pelvis": Vector3(0.05, 0.15, 0), "trunk": Vector3(-0.32, 0.10, 0), "head": Vector2(1.25, 0.03), "fl": Vector3(0.08, 0.0, -0.06), "flr": Vector2(0.35, 0.55), "hl": Vector3(-0.20, 1.48, 0.19), "barrel": Vector2(24, 16)}],
			[-0.64, {"fl": Vector3(0.08, 0.0, -0.06)}],
			[-0.42, {"hips": Vector3(-0.15, -0.14, -0.05), "pelvis": Vector3(-0.06, 0.16, 0), "trunk": Vector3(-0.40, 0.10, 0), "head": Vector2(1.38, 0.04), "fl": Vector3(0.24, 0.11, -0.03), "flr": Vector2(0.30, 0.30), "hl": Vector3(-0.22, 1.45, 0.16)}],
		],
		"land": Vector3(0.42, 0, -0.02),
	},
	{
		"key": "E", "name": "low hands, looping bat", "waggle": 12.0, "oval": 0.85, "loads": Vector2(-1.00, -0.50),
		"still": {"hips": Vector3(-0.03, -0.08, -0.03), "pelvis": Vector3(0.04, 0.09, 0), "trunk": Vector3(-0.10, 0.08, 0), "head": Vector2(1.05, 0.02), "fl": Vector3(0.255, 0, 0.0), "flr": Vector2(0.30, 0), "fr": Vector3(-0.25, 0, 0), "hl": Vector3(-0.11, 1.19, 0.31), "barrel": Vector2(25, -4)},
		"load": [
			[-1.00, {}],
			[-0.74, {"hips": Vector3(-0.08, -0.10, -0.04), "trunk": Vector3(-0.20, 0.09, 0), "hl": Vector3(-0.17, 1.30, 0.26), "barrel": Vector2(22, 4), "fl": Vector3(0.24, 0.03, 0.0), "flr": Vector2(0.20, 0.40)}],
			[-0.46, {"hips": Vector3(-0.16, -0.13, -0.05), "pelvis": Vector3(-0.10, 0.16, 0), "trunk": Vector3(-0.34, 0.10, 0), "head": Vector2(1.40, 0.04), "fl": Vector3(0.25, 0.12, 0.03), "flr": Vector2(0.15, 0.35), "hl": Vector3(-0.22, 1.44, 0.16), "barrel": Vector2(24, 18)}],
		],
		"land": Vector3(0.45, 0, 0.0),
	},
	{
		"key": "F", "name": "closed, short stride", "waggle": 3.0, "oval": 0.4, "loads": Vector2(-0.85, -0.50),
		"still": {"hips": Vector3(-0.03, -0.16, -0.06), "pelvis": Vector3(-0.14, 0.18, 0), "trunk": Vector3(-0.16, 0.12, 0), "head": Vector2(1.28, 0.0), "fl": Vector3(0.25, 0, 0.065), "flr": Vector2(0.10, 0), "fr": Vector3(-0.25, 0, 0), "hl": Vector3(-0.21, 1.46, 0.17), "barrel": Vector2(30, 14)},
		"load": [
			[-0.85, {}],
			[-0.50, {"hips": Vector3(-0.14, -0.16, -0.06), "pelvis": Vector3(-0.24, 0.18, 0), "trunk": Vector3(-0.26, 0.11, 0), "head": Vector2(1.48, 0.02), "fl": Vector3(0.23, 0.085, 0.07), "flr": Vector2(-0.05, 0.40), "knees": Vector2(-0.06, 0.05), "hl": Vector3(-0.23, 1.45, 0.14), "barrel": Vector2(26, 18)}],
		],
		"land": Vector3(0.35, 0, 0.045),
	},
]

## At the plant, for everybody: where the swing takes over, and where the one who lets the ball go by stops.
const PLANTED := {"hips": Vector3(-0.02, -0.17, -0.03), "pelvis": Vector3(0.20, 0.18, 0), "trunk": Vector3(-0.54, 0.09, 0), "flr": Vector2(0.55, 0.05), "knees": Vector2(0.05, 0.05), "hl": Vector3(-0.23, 1.435, 0.145), "er": Vector3(-0.6, -1.0, -0.4), "bat": Vector3(-0.34, 0.86, -0.38)}
const STOPPED := {"hips": Vector3(-0.045, -0.17, -0.03), "pelvis": Vector3(0.12, 0.18, 0), "trunk": Vector3(-0.45, 0.10, 0), "flr": Vector2(0.5, 0.0), "knees": Vector2(0.05, 0.05), "er": Vector3(-0.6, -1.0, -0.4), "hl": Vector3(-0.22, 1.44, 0.16), "bat": Vector3(-0.30, 0.88, -0.36)}


## Which family a man belongs to and what is his own in it. All of it comes from his number in the roster, every time the same.
static func of(id: int) -> Dictionary:
	var luck := func(salt: int) -> float: return float(absi(hash(id * 131 + salt)) % 1000) / 999.0
	return {"family": absi(hash(id * 7919 + 5)) % ALL.size(), "waggle": lerpf(0.8, 1.2, luck.call(1)), "cycle": lerpf(0.85, 1.45, luck.call(2)), "hands": Vector3(0, lerpf(-0.022, 0.022, luck.call(3)), lerpf(-0.012, 0.012, luck.call(4)))}


## The steps of a move up to the plant, in the form of BallMoves.MOVES.
static func load_up(family: int, swings: bool) -> Array:
	var from: Dictionary = ALL[family]
	var made := []
	for step: Array in from["load"]:
		made.append([step[0], "bat" if made.is_empty() else "", step[1]])
	made.append([PLANT, "", (PLANTED if swings else STOPPED).merged({"fl": from["land"]})])
	if not swings:
		# He holds it for a moment, lets go of the tension and brings his foot back with a step.
		var still: Dictionary = from["still"]
		made.append_array([
			[0.05, "", {"pelvis": Vector3(0.16, 0.20, 0), "head": Vector2(0.75, 0.25)}],
			[0.30, "", {}],
			[0.55, "", {"head": Vector2(0.20, 0.22), "hips": Vector3(-0.08, -0.10, -0.03), "trunk": Vector3(-0.25, 0.09, 0)}],
			[0.78, "", {"fl": (from["land"] as Vector3).lerp(still["fl"], 0.5) + Vector3(0, 0.045, 0), "flr": Vector2(0.3, 0.25), "hips": Vector3(-0.09, -0.07, -0.03)}],
			[1.02, "bat", {"hips": Vector3(-0.02, -0.06, -0.02), "hl": Vector3(-0.05, 1.24, 0.30), "barrel": Vector2(12, -12)}],
		])
	return made
