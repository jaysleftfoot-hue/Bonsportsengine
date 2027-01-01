class_name GridSignals
extends RefCounted
## The signals of a football referee: where his hands go for each foul, and then what comes of it. Everything is told in his own space,
## as the bodies of the physics have it: x to his left, y up and z ahead, in metres for a man of ordinary size. The body gets there by
## itself. They are made by hand from the written rules, since there is no free recording of a referee.

## When the signal for the foul starts and ends, and when the one for what comes of it does, in seconds.
const FOUL := Vector2(0.5, 2.5)
const THEN := Vector2(2.7, 4.0)
const LONG := 4.3
const HANGS: Array[Vector3] = [Vector3(0.29, 0.86, 0.09), Vector3(-0.29, 0.86, 0.09)]


## Where both wrists are at a moment: [left, right], INF for a hand that just hangs. `then` is "declined", "ahead", "back" or "".
static func hands(signal_: String, then: String, t: float) -> Array[Vector3]:
	var made: Array[Vector3] = [Vector3.INF, Vector3.INF]
	var one := FOUL.x - 0.45 < t and t < FOUL.y + 0.3
	var span := FOUL if one else THEN
	if t < FOUL.x - 0.45 or t > THEN.y + 0.3 or not one and then == "":
		return made
	var to := _foul(signal_, t - span.x) if one else _then(then, t - span.x)
	var share := smoothstep(span.x - 0.45, span.x, t) * smoothstep(span.y + 0.3, span.y, t)
	for i in 2:
		if to[i].is_finite():
			# Up in front of him, not straight through his own chest.
			var way := HANGS[i].lerp(to[i], share)
			way.z += 0.10 * sin(share * PI)
			made[i] = way
	return made


## Shut hands are 1. The rest hold their fingers straight.
static func shut(signal_: String, then: String, t: float, i: int) -> float:
	if t > FOUL.y + 0.15 and then != "":
		return 0.05
	match signal_:
		"roll", "collar", "delay": return 0.95
		"wrist", "hands": return [0.95 if signal_ == "wrist" else 0.05, 0.75][i]
		"mask": return 0.95 if i == 1 else 0.3
		"chop", "rough", "kicker", "into kicker": return 0.90 if t < FOUL.x + 0.9 or signal_ != "rough" else 0.35
		"targeting": return 0.90 if t < FOUL.x + 0.8 else 0.05
	return 0.05


## Which way a palm and its fingers go, in his own space: [palm, fingers], or nothing where the arm says it.
static func turned(signal_: String, then: String, t: float, i: int) -> Array:
	var side := 1.0 - 2.0 * i
	if t > FOUL.y + 0.15 and then != "":
		return [Vector3.DOWN, Vector3(side, 0.05, 0.1)] if then != "declined" else [Vector3.DOWN, Vector3(-side * 0.3, 0, 1)]
	match signal_:
		"push": return [Vector3(0, 0, 1), Vector3.UP]
		"contact", "back": return [Vector3(0, 0, 1), Vector3.UP] if i == 1 else []
		"hands": return [Vector3(0, 0, 1), Vector3.UP] if i == 0 else []
		"hips": return [Vector3(-side * 0.80, 0, -0.55), Vector3(-side * 0.55, -0.35, 0.80)]
		"head": return [Vector3(-side * 0.35, -1, 0), Vector3(-side, -0.35, 0.05)]
		"one on head", "targeting" when signal_ == "one on head" or t > FOUL.x + 0.8: return [Vector3(0.35, -1, 0) if signal_ == "one on head" else Vector3(0.85, -0.50, 0), Vector3(1, -0.35, 0.05) if signal_ == "one on head" else Vector3(0.50, 0.85, 0)] if i == 1 else []
		"arms out": return [Vector3.DOWN, Vector3(side, 0, 0.1)]
		"shift", "motion": return [Vector3.DOWN, Vector3(side * 0.5, 0, 1)]
		"grounding": return [Vector3(-side, 0, 0), Vector3(0, -0.5, 1)]
	return []


## Which way an elbow goes from its shoulder, or INF for as it likes: never back behind him, where no shirt and no shoulder follows.
static func elbow(signal_: String, then: String, t: float, i: int) -> Vector3:
	var side := 1.0 - 2.0 * i
	if t > FOUL.y + 0.15 and then != "" or t < FOUL.x - 0.45:
		return Vector3.INF
	match signal_:
		"targeting" when t < FOUL.x + 0.8: return Vector3(side * 0.78, 0.58, 0.25)
		"targeting", "head", "one on head": return Vector3(side * 0.92, 0.25, 0.28) if i == 1 or signal_ == "head" else Vector3.INF
		"wrist", "hands": return Vector3(0.40, -0.85, 0.35) if i == 0 else Vector3(-0.72, -0.60, 0.35)
		"mask": return Vector3(-0.62, -0.62, 0.35) if i == 1 else Vector3.INF
		"collar": return Vector3(-0.88, -0.25, 0.28) if i == 1 else Vector3.INF
		"hips": return Vector3(side * 0.88, -0.45, -0.12)
		"roll": return Vector3(side * 0.85, -0.38, 0.32)
		"delay": return Vector3(side * 0.66, -0.58, 0.42)
		"chop", "rough", "kicker", "into kicker": return Vector3(side * 0.78, 0.58, 0.25) if signal_ != "rough" or t < FOUL.x + 0.9 else Vector3.INF
	return Vector3.INF


## Whether his right hand holds his left wrist.
static func grabs(signal_: String, t: float) -> bool:
	return signal_ in ["wrist", "hands"] and t > FOUL.x - 0.15 and t < FOUL.y + 0.05


static func _foul(signal_: String, t: float) -> Array[Vector3]:
	var beat := 0.5 - 0.5 * cos(maxf(t, 0.0) * TAU / 0.8)
	match signal_:
		"roll":
			# Forearms go round each other before the chest.
			var turn := maxf(t, 0.0) * TAU * 1.35
			return [Vector3(-0.04, 1.37 + 0.09 * sin(turn), 0.37 + 0.085 * cos(turn)), Vector3(0.04, 1.37 - 0.09 * sin(turn), 0.37 - 0.085 * cos(turn))]
		"delay":
			return [Vector3(-0.13, 1.40, 0.33), Vector3(0.13, 1.30, 0.29)]
		"hips":
			return [Vector3(0.225, 1.075, 0.00), Vector3(-0.225, 1.075, 0.00)]
		"head":
			return [Vector3(0.165, 2.035, 0.04), Vector3(-0.165, 2.035, 0.04)]
		"one on head":
			return [Vector3.INF, Vector3(-0.145, 2.045, 0.04)]
		"shift":
			return [Vector3(0.12 + 0.34 * beat, 1.28, 0.50 - 0.14 * beat), Vector3(-0.12 - 0.34 * beat, 1.28, 0.50 - 0.14 * beat)]
		"motion":
			return [Vector3.INF, Vector3(-0.10 - 0.42 * beat, 1.22, 0.50 - 0.18 * beat)]
		"wrist":
			# A fist before the chest, and the other hand pulls it down by the wrist.
			var low := 0.07 * beat
			return [Vector3(0.04, 1.60 - low, 0.33), Vector3(-0.045, 1.525 - low, 0.385)]
		"hands":
			return [Vector3(0.05, 1.64 - 0.03 * beat, 0.33), Vector3(-0.035, 1.565 - 0.03 * beat, 0.385)]
		"push":
			return [Vector3(0.20, 1.42, 0.27 + 0.27 * beat), Vector3(-0.20, 1.42, 0.27 + 0.27 * beat)]
		"contact", "back":
			return [Vector3.INF, Vector3(-0.17, 1.42, 0.27 + 0.27 * beat)]
		"chop", "kicker", "into kicker":
			# Wrists strike each other above the head.
			return [Vector3(0.00 + 0.10 * beat, 1.99 + 0.02 * beat, 0.12), Vector3(0.00 - 0.10 * beat, 2.03 + 0.02 * beat, 0.19)]
		"rough":
			if t < 0.9:
				return _foul("chop", t)
			var goes := smoothstep(1.15, 1.45, t)
			return [Vector3(0.27, 1.05, 0.20), Vector3(-0.36, 1.88 - 0.38 * goes, -0.02 + 0.50 * goes)]
		"mask":
			return [Vector3.INF, Vector3(0.0, 1.76 - 0.19 * beat, 0.30)]
		"collar":
			return [Vector3.INF, Vector3(-0.16 - 0.19 * beat, 1.60, 0.18)]
		"targeting":
			# A personal foul first, and then a hand to the side of the head.
			if t < 0.8:
				return _foul("chop", t)
			var comes := smoothstep(0.8, 1.15, t)
			return [_foul("chop", 0.8)[0].lerp(HANGS[0], comes), _foul("chop", 0.8)[1].lerp(Vector3(-0.185, 1.73, 0.06), comes)]
		"arms out":
			return [Vector3(0.80, 1.52, 0.14), Vector3(-0.80, 1.52, 0.14)]
		"grounding":
			return [Vector3(0.05 + 0.34 * beat, 1.38 - 0.34 * beat, 0.42), Vector3(-0.19 + 0.34 * beat, 1.38 - 0.34 * beat, 0.42)]
	return [Vector3.INF, Vector3.INF]


static func _then(what: String, t: float) -> Array[Vector3]:
	match what:
		"declined":
			# Both hands cross low before him, to and fro.
			var wave := cos(maxf(t, 0.0) * TAU / 0.75)
			return [Vector3(0.15 + 0.27 * wave, 1.03, 0.40), Vector3(-0.15 - 0.27 * wave, 1.09, 0.33)]
		"ahead":
			# He faces the stand, and the offense goes to his left.
			return [Vector3(0.80, 1.54, 0.14), Vector3.INF]
		"back":
			return [Vector3.INF, Vector3(-0.80, 1.54, 0.14)]
	return [Vector3.INF, Vector3.INF]


## Both arms straight up for a touchdown, or both palms together over his head for a safety: [hands], [elbows].
static func points(safety: bool, t: float) -> Array:
	var share := smoothstep(0.15, 0.60, t) * smoothstep(2.9, 2.4, t)
	var made: Array = [[], []]
	for i in 2:
		var side := 1.0 - 2.0 * i
		var way := HANGS[i].lerp(Vector3(side * 0.045, 2.00, 0.10) if safety else Vector3(side * 0.225, 2.15, 0.04), share)
		way.z += 0.30 * sin(share * PI)
		made[0].append(way)
		made[1].append(Vector3(side * 0.80, 0.55, 0.22) if safety else Vector3(side * 0.25, 0.95, 0.15))
	return made


## What he shows after the foul: the way the ball goes, or that nobody wants the yards.
static func then_of(flag: Dictionary) -> String:
	match str(flag["ruling"]):
		"declined", "offset": return "declined"
	return "back" if flag["against"] == "offense" else "ahead"


# ---------------------------------------------------------------- the flag

## Yellow cloth with a weight in it: in the air the cloth trails behind the weight, and on the grass it lies in folds.
static func cloth(flies: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var many := 14
	var spots: Array = []
	for i in many + 1:
		var row: Array[Vector3] = []
		for k in many + 1:
			var u := i / float(many) * 2.0 - 1.0
			var w := k / float(many) * 2.0 - 1.0
			var far := Vector2(u, w).length()
			if flies:
				# The four corners stream out behind, in waves.
				var turn := atan2(w, u)
				row.append(Vector3(cos(turn), sin(turn), 0) * (0.022 + 0.035 * far + 0.014 * far * sin(turn * 4.0 + far * 3.0)) + Vector3(0, 0.02 * far * sin(far * 7.0), -0.20 * far))
			else:
				var folds := 0.5 + 0.5 * sin(u * 7.0 + 2.3 * sin(w * 3.1)) * cos(w * 5.0 + 1.7 * sin(u * 2.6))
				row.append(Vector3(u * 0.13 + 0.025 * sin(w * 6.0), 0.006 + (0.035 * folds + 0.045 * exp(-far * far * 9.0)) * smoothstep(1.5, 0.2, far), w * 0.115 + 0.03 * sin(u * 5.0)))
		spots.append(row)
	for i in many:
		for k in many:
			for at: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				st.add_vertex(spots[i + at.x][k + at.y])
	st.index()
	st.generate_normals()
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("f5c800")
	paint.roughness = 0.85
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(paint)
	return st.commit()
