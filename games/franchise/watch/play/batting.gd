class_name BattingStances
extends RefCounted
## Ways to stand at the plate, as data only: poses at moments, nothing here plays them. BallMoves and BallActor read it.
## The first six are written by hand; the players have their own, which build() makes out of the word they carry (BatStance).
##
## A pose is a row of words as in BodyPose.make, in metres on a body of 1.93 m, for a right-hander who looks at the plate (+z)
## with the pitcher at his left (+x). "fl" is the lead foot, "fr" the rear one. Angles are radians except "barrel".
## "barrel" is how far the bat leans from upright towards the catcher and towards the umpire behind him, in degrees, as seen from
## outside. Moment 0 is contact. Each pose goes on from the one before it. From PLANT on everybody swings the same way, so that
## the barrel is at the same place at contact whatever his stance is.

const PLANT := -0.20
## How far behind the middle of his swing he waits.
const BACK := 0.10
## A shoulder's width on that body.
const SHOULDERS := 0.42

## "waggle": degrees to each side. "oval": how much of that goes the other way too. "loads": when it begins to die down and when
## it is gone. "land": the lead foot at the plant.
static var ALL: Array[Dictionary] = [
	{
		"key": "A", "name": "quiet and balanced", "waggle": 5.0, "oval": 0.35, "cycle": 1.15, "loads": Vector2(-0.90, -0.50),
		"still": {"hips": Vector3(-0.02, -0.09, -0.04), "pelvis": Vector3(0.0, 0.12, 0), "trunk": Vector3(-0.14, 0.09, 0), "head": Vector2(1.12, 0.02), "fl": Vector3(0.265, 0, 0.0), "flr": Vector2(0.20, 0), "fr": Vector3(-0.26, 0, 0), "hl": Vector3(-0.13, 1.40, 0.25), "barrel": Vector2(15, 10)},
		"load": [
			[-0.90, {}],
			[-0.50, {"hips": Vector3(-0.15, -0.115, -0.04), "pelvis": Vector3(-0.08, 0.14, 0), "trunk": Vector3(-0.28, 0.09, 0), "head": Vector2(1.35, 0.03), "fl": Vector3(0.29, 0.070, 0.0), "flr": Vector2(0.15, 0.42), "hl": Vector3(-0.20, 1.42, 0.18), "barrel": Vector2(24, 18)}],
		],
		"land": Vector3(0.39, 0, 0.0),
	},
	{
		"key": "B", "name": "tall, high hands, slow leg lift", "waggle": 4.0, "oval": 0.5, "cycle": 1.15, "loads": Vector2(-1.25, -0.80),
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
		"key": "C", "name": "wide and low, no stride", "waggle": 2.0, "oval": 0.3, "cycle": 1.15, "loads": Vector2(-0.80, -0.48),
		"still": {"hips": Vector3(-0.03, -0.25, -0.10), "pelvis": Vector3(0.0, 0.30, 0), "trunk": Vector3(-0.16, 0.14, 0), "head": Vector2(1.12, -0.08), "fl": Vector3(0.33, 0, 0.0), "flr": Vector2(0.32, 0), "fr": Vector3(-0.32, 0, 0), "frr": Vector2(-0.10, 0), "knees": Vector2(0.12, 0.10), "hl": Vector3(-0.19, 1.45, 0.20), "barrel": Vector2(35, 18)},
		"load": [
			[-0.80, {}],
			[-0.48, {"hips": Vector3(-0.08, -0.26, -0.09), "pelvis": Vector3(-0.10, 0.28, 0), "trunk": Vector3(-0.30, 0.13, 0), "head": Vector2(1.38, -0.05), "flr": Vector2(0.28, 0.24), "hl": Vector3(-0.22, 1.45, 0.16), "barrel": Vector2(27, 18)}],
		],
		"land": Vector3(0.33, 0, 0.0),
	},
	{
		"key": "D", "name": "open with a toe tap", "waggle": 7.0, "oval": 0.45, "cycle": 1.15, "loads": Vector2(-1.10, -0.60),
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
		"key": "E", "name": "low hands, looping bat", "waggle": 12.0, "oval": 0.85, "cycle": 1.15, "loads": Vector2(-1.00, -0.50),
		"still": {"hips": Vector3(-0.03, -0.08, -0.03), "pelvis": Vector3(0.04, 0.09, 0), "trunk": Vector3(-0.10, 0.08, 0), "head": Vector2(1.05, 0.02), "fl": Vector3(0.255, 0, 0.0), "flr": Vector2(0.30, 0), "fr": Vector3(-0.25, 0, 0), "hl": Vector3(-0.11, 1.19, 0.31), "barrel": Vector2(25, -4)},
		"load": [
			[-1.00, {}],
			[-0.74, {"hips": Vector3(-0.08, -0.10, -0.04), "trunk": Vector3(-0.20, 0.09, 0), "hl": Vector3(-0.17, 1.30, 0.26), "barrel": Vector2(22, 4), "fl": Vector3(0.24, 0.03, 0.0), "flr": Vector2(0.20, 0.40)}],
			[-0.46, {"hips": Vector3(-0.16, -0.13, -0.05), "pelvis": Vector3(-0.10, 0.16, 0), "trunk": Vector3(-0.34, 0.10, 0), "head": Vector2(1.40, 0.04), "fl": Vector3(0.25, 0.12, 0.03), "flr": Vector2(0.15, 0.35), "hl": Vector3(-0.22, 1.44, 0.16), "barrel": Vector2(24, 18)}],
		],
		"land": Vector3(0.45, 0, 0.0),
	},
	{
		"key": "F", "name": "closed, short stride", "waggle": 3.0, "oval": 0.4, "cycle": 1.15, "loads": Vector2(-0.85, -0.50),
		"still": {"hips": Vector3(-0.03, -0.16, -0.06), "pelvis": Vector3(-0.14, 0.18, 0), "trunk": Vector3(-0.16, 0.12, 0), "head": Vector2(1.28, 0.0), "fl": Vector3(0.25, 0, 0.065), "flr": Vector2(0.10, 0), "fr": Vector3(-0.25, 0, 0), "hl": Vector3(-0.21, 1.46, 0.17), "barrel": Vector2(30, 14)},
		"load": [
			[-0.85, {}],
			[-0.50, {"hips": Vector3(-0.14, -0.16, -0.06), "pelvis": Vector3(-0.24, 0.18, 0), "trunk": Vector3(-0.26, 0.11, 0), "head": Vector2(1.48, 0.02), "fl": Vector3(0.23, 0.085, 0.07), "flr": Vector2(-0.05, 0.40), "knees": Vector2(-0.06, 0.05), "hl": Vector3(-0.23, 1.45, 0.14), "barrel": Vector2(26, 18)}],
		],
		"land": Vector3(0.35, 0, 0.045),
	},
]

## At the plant, for everybody: where the swing takes over, and where the one who lets the ball go by stops.
const PLANTED := {"hips": Vector3(-0.02, -0.17, -0.03), "pelvis": Vector3(0.20, 0.18, 0), "trunk": Vector3(-0.54, 0.09, 0), "flr": Vector2(0.88, 0.05), "knees": Vector2(0.05, 0.05), "hl": Vector3(-0.23, 1.58, 0.13), "er": Vector3(-0.8, -0.7, -0.4), "bat": Vector3(-0.34, 0.86, -0.38)}
const STOPPED := {"hips": Vector3(-0.045, -0.17, -0.03), "pelvis": Vector3(0.12, 0.18, 0), "trunk": Vector3(-0.45, 0.10, 0), "flr": Vector2(0.5, 0.0), "knees": Vector2(0.05, 0.05), "er": Vector3(-0.6, -1.0, -0.4), "hl": Vector3(-0.22, 1.66, 0.14), "bat": Vector3(-0.30, 0.88, -0.36)}


## Word of BatStance -> where it is in ALL.
static var _known := {}


## Where the stance of this word is in ALL. It is made when it is asked for the first time.
static func of(word: String) -> int:
	if not _known.has(word):
		ALL.append(build(BatStance.read(word)))
		_known[word] = ALL.size() - 1
	return _known[word]


## The poses of a stance from what BatStance.read says about it. However he stands, he lands with his weight, hands and bat where
## everybody's swing begins, and at the same moment.
static func build(says: Dictionary) -> Dictionary:
	var crouch: float = says["crouch"]
	# The word counts from a batter's belt; most hold their hands level with the shoulder or by the ear.
	var high: float = remap(says["high"], 1.16, 1.35, 1.54, 1.67) if says["high"] < 1.35 else remap(says["high"], 1.35, 1.66, 1.67, 1.77)
	var back: float = says["back"]
	var weight: float = says["weight"]
	var timing: int = says["timing"]
	var lift: float = says["lift"]
	var stride: float = says["stride"]
	var half: float = says["width"] * SHOULDERS / 2.0
	var opens: float = says["open"]
	var lead := -0.23 * opens if opens > 0.0 else -0.07 * opens
	# Hips, shoulders and toes go where the lead foot says; the eyes stay on the pitcher.
	var hips := -lead * 2.2
	var chest := -0.15 - hips * 0.30 - back * 0.05
	var low := 1.0 - smoothstep(1.50, 1.60, high)
	# High hands on a bat that stands straight up would bend the wrists too far.
	var tilt := maxf(says["tilt"], 17.0 * smoothstep(1.66, 1.73, high))
	var still := {
		"hips": Vector3(-0.015 - weight * 0.06, -0.035 - crouch * 0.215, -0.02 - crouch * 0.08),
		"pelvis": Vector3(hips, 0.05 + crouch * 0.25, 0), "trunk": Vector3(chest, 0.03 + crouch * 0.11, 0),
		"head": Vector2(1.0 - hips - chest, 0.04 - crouch * 0.11),
		"fl": Vector3(half, 0, lead), "flr": Vector2(0.24 - lead * 2.5, 0.06 if opens > 0.5 else 0.0), "fr": Vector3(-half, 0, 0), "frr": Vector2(-0.10 * smoothstep(0.6, 1.0, crouch), 0),
		"knees": Vector2(0.10, 0.08) * smoothstep(0.5, 0.9, crouch),
		"hl": Vector3(lerpf(-0.10, -0.205, back), high, lerpf(0.26, 0.17, back) + low * 0.05),
		"barrel": Vector2(tilt, says["lean"]),
		# The rear elbow up, or down at his side.
		"er": Vector3(-0.5, -1.0, -0.2).lerp(Vector3(-1.0, -0.10, -0.35), smoothstep(0.35, 0.75, back)),
	}
	# Loaded: the weight back, the hands by the rear shoulder.
	var hands: Vector3 = still["hl"]
	var loaded := {
		"hips": Vector3(-0.10 - weight * 0.06, minf(still["hips"].y - 0.02, -0.07), -0.04 - crouch * 0.05),
		"pelvis": Vector3(lerpf(hips, -0.08, 0.85), lerpf(still["pelvis"].y, 0.15, 0.4), 0), "trunk": Vector3(-0.30, lerpf(still["trunk"].y, 0.10, 0.5), 0), "head": Vector2(1.38, 0.03 - crouch * 0.07),
		"hl": hands.lerp(Vector3(-0.225, 1.67, 0.13), 0.80), "barrel": Vector2(lerpf(tilt, 24.0, 0.7), lerpf(says["lean"], 18.0, 0.8)),
	}
	# Where the lead foot comes down: at least where the swing can begin.
	var land := Vector3(clampf(half + 0.15 + stride * 0.15, 0.42, 0.56), 0, clampf(lead * 0.25, -0.03, 0.04))
	var early: float = says["early"]
	var load: Array = []
	var loads := Vector2.ZERO
	var step := func(at: float, pose: Dictionary) -> void: load.append([at, pose])
	match timing:
		0:
			# Hardly more than the heel comes up, and he steps into it low.
			land = Vector3(clampf(half + 0.17, 0.42, 0.56), 0, lead * 0.4)
			loads = Vector2(-0.80 - early * 0.12, -0.48)
			step.call(loads.x, {})
			step.call(-0.48, loaded.merged({"fl": still["fl"] + Vector3(0.03, 0.05, 0), "flr": Vector2(still["flr"].x - 0.04, 0.24 + lift * 0.14)}))
			step.call(-0.33, {"fl": (still["fl"] as Vector3).lerp(land, 0.6) + Vector3(0, 0.05, 0), "flr": Vector2(still["flr"].x, 0.15)})
		1:
			# The toe goes back, touches the ground, waits there and then steps.
			var tap := Vector3(half - 0.10 - lift * 0.09, 0, lead * 0.35)
			loads = Vector2(-1.10 - early * 0.15, -0.60)
			step.call(loads.x, {})
			step.call(-0.92 - early * 0.10, {"hips": (still["hips"] as Vector3).lerp(loaded["hips"], 0.8), "pelvis": (still["pelvis"] as Vector3).lerp(loaded["pelvis"], 0.55), "fl": (still["fl"] as Vector3).lerp(tap, 0.5) + Vector3(0, 0.07 + lift * 0.05, 0), "flr": Vector2(still["flr"].x * 0.7 + 0.08, 0.35)})
			step.call(-0.74 - early * 0.05, {"hips": loaded["hips"], "pelvis": Vector3(lerpf(hips, 0.04, 0.9), loaded["pelvis"].y, 0), "trunk": loaded["trunk"], "head": Vector2(1.25, 0.03), "fl": tap, "flr": Vector2(0.34, 0.55), "hl": hands.lerp(loaded["hl"], 0.7), "barrel": Vector2(lerpf(tilt, loaded["barrel"].x, 0.7), lerpf(says["lean"], loaded["barrel"].y, 0.7))})
			step.call(-0.64, {})
			step.call(-0.42, loaded.merged({"trunk": Vector3(-0.40, 0.10, 0), "fl": tap.lerp(land, 0.48) + Vector3(0, 0.10, 0), "flr": Vector2(0.30, 0.30)}, true))
		2:
			# The knee comes up in one slow movement and the foot reaches out from there.
			var up := 0.16 + lift * 0.27
			loads = Vector2(-1.15 - early * 0.18, -0.75)
			step.call(loads.x, {})
			step.call(-0.90 - early * 0.08, {"hips": (still["hips"] as Vector3).lerp(loaded["hips"], 0.7), "pelvis": Vector3(hips * 0.45, still["pelvis"].y, -0.02), "fl": Vector3(half * 0.55, 0.07 + lift * 0.03, lead * 0.4), "flr": Vector2(0.22, 0.45)})
			step.call(-0.60, {"hips": Vector3(-half * 0.68 - weight * 0.03, loaded["hips"].y, -0.02 - crouch * 0.04), "pelvis": Vector3(-0.08 - lift * 0.09, loaded["pelvis"].y * 0.7, -0.05 * lift), "trunk": Vector3(-0.27, 0.07 + crouch * 0.04, 0.03 * lift), "head": Vector2(1.40, 0.04), "fl": Vector3(lerpf(0.09, -0.03, lift), up, 0.06 + lift * 0.10), "flr": Vector2(-0.05, 0.45), "hl": hands.lerp(loaded["hl"], 0.8), "barrel": Vector2(lerpf(tilt, 22.0, 0.75), lerpf(says["lean"], 17.0, 0.8))})
			step.call(-0.38, {"hips": Vector3(-0.13, -0.11 - crouch * 0.07, -0.03), "pelvis": Vector3(-0.08, 0.10 + crouch * 0.07, 0), "trunk": Vector3(-0.42, 0.08, 0), "fl": Vector3(land.x * 0.51, 0.08 + lift * 0.09, 0.06), "flr": Vector2(0.25, 0.20)})
		3:
			# A low, short step.
			loads = Vector2(-0.90 - early * 0.14, -0.50)
			step.call(loads.x, {})
			step.call(-0.50, loaded.merged({"fl": Vector3(lerpf(half, 0.22, 0.4), 0.05 + lift * 0.07, lead * 0.5 + 0.01), "flr": Vector2(0.10, 0.40)}))
	# He waits with his weight behind the plate and strides into the ball.
	for pose: Dictionary in [still] + load.map(func(one: Array) -> Dictionary: return one[1]):
		for part: String in ["hips", "fl", "fr"]:
			if pose.has(part):
				pose[part] = (pose[part] as Vector3) - Vector3(BACK, 0, 0)
	var ends := _ends(says)
	return {"swing": ends[0], "regrip": ends[1], "turn": int(says.get("turn", 0.0) >= 50.0), "waggle": says["waggle"], "oval": says["oval"], "cycle": says["cycle"], "loads": loads, "still": still, "load": load, "land": land}


## What is different in the swing once the ball is gone, and as he brings the bat back: round his chest or up over his shoulder, with
## both hands or with the top one off the handle and the front arm long.
static func _ends(says: Dictionary) -> Array:
	var loft: float = (float(says.get("loft", 0.5)) - 0.5) * 2.0
	var round := Vector3(0.30, 1.56 + loft * 0.10, 0.29 - maxf(loft, 0.0) * 0.03)
	var bat := Vector3(0.62, 0.34 - loft * 0.08, -0.70)
	if float(says.get("finish", 0.0)) < 50.0:
		return [{0.14: {"hl": Vector3(0.24, 1.40 + loft * 0.07, 0.41)}, 0.26: {"hl": round, "bat": bat}, 0.62: {"hl": round + Vector3(0.02, -0.01, -0.02), "bat": Vector3(0.50, 0.22, -0.83)}}, {-0.28: {"hl": round + Vector3(0.02, -0.01, -0.02)}}]
	var long := Vector3(0.68, 1.50 + loft * 0.13, 0.16)
	var after := Vector3(0.68, 1.42 + loft * 0.11, 0.04)
	var off := {"both": 0.0, "pr": Vector3(0.5, -0.5, 0.7), "gr": Vector3(0.2, 0.9, 0.35), "er": Vector3(-0.8, -0.6, 0.1)}
	return [
		{
			0.14: {"hl": Vector3(0.27, 1.40 + loft * 0.07, 0.43)},
			0.26: off.merged({"hl": long, "bat": Vector3(0.90, 0.20, -0.40), "hr": Vector3(-0.08, 1.62 + loft * 0.06, 0.42)}),
			0.62: off.merged({"hl": after, "bat": Vector3(0.82, 0.02, -0.57), "hr": Vector3(-0.22, 1.40, 0.38)}),
		},
		{
			-0.28: off.merged({"hl": after, "bat": Vector3(0.82, 0.02, -0.57), "hr": Vector3(-0.22, 1.40, 0.38)}),
			0.02: {"both": 0.0, "hr": Vector3(-0.02, 1.34, 0.42)},
			0.34: {"both": 1.0},
		},
	]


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
			[0.52, "", {"head": Vector2(0.20, 0.22), "hips": Vector3(-0.08, -0.10, -0.03), "trunk": Vector3(-0.25, 0.09, 0), "hl": Vector3(-0.12, 1.34, 0.28), "barrel": Vector2(26, 0)}],
			[0.78, "", {"fl": (from["land"] as Vector3).lerp(still["fl"], 0.5) + Vector3(0, 0.045, 0), "flr": Vector2(0.3, 0.25), "hips": Vector3(-0.09, -0.07, -0.03), "hl": Vector3(-0.02, 1.14, 0.35), "barrel": Vector2(48, -22)}],
			[1.06, "bat", {"hips": Vector3(-0.10, -0.06, -0.02), "hl": Vector3(-0.02, 1.16, 0.34), "barrel": Vector2(36, -20)}],
		])
	return made
