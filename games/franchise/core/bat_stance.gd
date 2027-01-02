class_name BatStance
extends RefCounted
## How a man stands at the plate. It is made up once, when he is, and stays his for life: in the saved franchise, in a draft class
## that goes to the pros, in a roster file. It is only ever looked at: nothing in a game asks for it.
##
## It is kept as a short word, "S1" and a letter or digit for each of FIELDS. BattingStances turns it into poses.

## [name, least, most]
const FIELDS: Array = [
	["width", 1.06, 1.72],  # between the ankles, in shoulder widths
	["open", -1.0, 1.0],  # the lead foot farther from the plate than the rear one; below 0 nearer
	["crouch", 0.0, 1.0],
	["high", 1.16, 1.66],  # the hands, in metres on a man of 1.93 m
	["back", 0.0, 1.0],  # the hands from out in front of him to the rear shoulder
	["tilt", 6.0, 42.0],  # the barrel towards the catcher, in degrees
	["lean", -4.0, 20.0],  # and towards the umpire behind his back
	["waggle", 1.5, 13.0],
	["oval", 0.25, 0.85],
	["cycle", 0.85, 1.45],
	["weight", 0.0, 1.0],  # over the rear leg
	["timing", 0.0, 99.0],  # TIMING, a quarter of the way each
	["lift", 0.0, 1.0],  # how high the knee, how far the tap
	["stride", 0.0, 1.0],
	["early", 0.0, 1.0],
	["strikes", 0.0, 99.0],  # STRIKES, a third of the way each
]
## How he finishes his swing, written after those above. Words from before there was a choice end earlier: for them it is made up
## out of the word itself, always the same.
const SWING: Array = [
	["finish", 0.0, 99.0],  # FINISHES
	["loft", 0.0, 1.0],  # round his chest, or up over his shoulder
	["turn", 0.0, 99.0],  # how his hips go: below 50 they drive through, above he stays back
]
const FINISHES: Array[String] = ["Both hands", "One hand"]
const TIMING: Array[String] = ["No stride", "Toe tap", "Leg kick", "Slide step"]
const STRIKES: Array[String] = ["Same swing", "Shortens up", "Spreads out"]
const MARK := "S1"
const SIGNS := "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"

## Kinds of stance to start from. None is anybody's own. "for" is what makes one likelier: power, contact, speed, tall, heavy.
const KINDS: Array = [
	{"name": "Balanced", "often": 1.3, "for": {"contact": 0.3}, "width": 1.27, "open": 0.02, "crouch": 0.24, "high": 1.42, "back": 0.45, "tilt": 15, "lean": 10, "waggle": 5, "oval": 0.35, "weight": 0.3, "timing": 3, "lift": 0.3, "stride": 0.5},
	{"name": "Tall", "often": 0.9, "for": {"power": 0.4, "tall": 0.5}, "width": 1.12, "open": 0.22, "crouch": 0.05, "high": 1.61, "back": 0.7, "tilt": 12, "lean": 8, "waggle": 4, "oval": 0.5, "weight": 0.35, "timing": 2, "lift": 0.75, "stride": 0.8},
	{"name": "Wide and low", "often": 0.9, "for": {"heavy": 0.5, "tall": -0.4, "power": 0.2}, "width": 1.62, "open": 0.0, "crouch": 0.86, "high": 1.45, "back": 0.7, "tilt": 34, "lean": 17, "waggle": 2.5, "oval": 0.3, "weight": 0.45, "timing": 0, "lift": 0.3, "stride": 0.1},
	{"name": "Open", "often": 0.9, "for": {"power": 0.2}, "width": 1.29, "open": 0.85, "crouch": 0.36, "high": 1.49, "back": 0.5, "tilt": 20, "lean": 12, "waggle": 7, "oval": 0.45, "weight": 0.6, "timing": 1, "lift": 0.5, "stride": 0.6},
	{"name": "Low hands", "often": 0.7, "for": {"power": 0.3, "contact": 0.1}, "width": 1.21, "open": 0.05, "crouch": 0.2, "high": 1.22, "back": 0.2, "tilt": 25, "lean": -2, "waggle": 11.5, "oval": 0.8, "weight": 0.35, "timing": 3, "lift": 0.6, "stride": 0.7},
	{"name": "Closed", "often": 0.7, "for": {"contact": 0.2, "speed": 0.2}, "width": 1.2, "open": -0.75, "crouch": 0.52, "high": 1.46, "back": 0.75, "tilt": 30, "lean": 14, "waggle": 3, "oval": 0.4, "weight": 0.35, "timing": 3, "lift": 0.3, "stride": 0.25},
	{"name": "Upright and open", "often": 0.7, "for": {"tall": 0.5, "speed": 0.2}, "width": 1.12, "open": 0.55, "crouch": 0.04, "high": 1.57, "back": 0.35, "tilt": 10, "lean": 4, "waggle": 6, "oval": 0.5, "weight": 0.25, "timing": 2, "lift": 0.4, "stride": 0.6},
	{"name": "Coiled", "often": 0.6, "for": {"speed": 0.4, "contact": 0.2, "tall": -0.5}, "width": 1.32, "open": -0.4, "crouch": 0.9, "high": 1.38, "back": 0.85, "tilt": 28, "lean": 16, "waggle": 3, "oval": 0.3, "weight": 0.75, "timing": 3, "lift": 0.4, "stride": 0.4},
	{"name": "Flat bat", "often": 0.6, "for": {"contact": 0.4}, "width": 1.24, "open": 0.2, "crouch": 0.32, "high": 1.40, "back": 0.8, "tilt": 40, "lean": 18, "waggle": 4, "oval": 0.3, "weight": 0.4, "timing": 1, "lift": 0.4, "stride": 0.4},
]


## A new one. The same luck, build and ratings always give the same.
static func make(luck: int, height: float, weight: float, power := 0.0, contact := 0.0, speed := 0.0) -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = luck
	var about := {"power": power, "contact": contact, "speed": speed, "tall": clampf((height - 73.0) / 4.0, -1.0, 1.0), "heavy": clampf((weight - 205.0 - (height - 73.0) * 5.0) / 30.0, -1.0, 1.0)}
	var chances := PackedFloat32Array()
	for kind: Dictionary in KINDS:
		var often: float = kind["often"]
		for what: String in kind["for"]:
			often += float(kind["for"][what]) * float(about[what])
		chances.append(maxf(often, 0.15))
	var base: Dictionary = KINDS[rng.rand_weighted(chances)]
	var says := {}
	for field: Array in FIELDS:
		var wide: float = field[2] - field[1]
		if base.has(field[0]) and field[0] != "timing":
			says[field[0]] = float(base[field[0]]) + rng.randfn(0.0, 0.10) * wide
		else:
			says[field[0]] = rng.randf_range(field[1], field[2])
	says["crouch"] += about["tall"] * -0.06
	says["waggle"] += power * 0.8
	says["stride"] += power * 0.08
	var timing: int = base["timing"]
	if rng.randf() > 0.62:
		timing = rng.rand_weighted(PackedFloat32Array([0.22 + contact * 0.1, 0.24, 0.30 + power * 0.16, 0.28 + speed * 0.1]))
	says["timing"] = timing * 25.0 + 12.0
	if timing == 0:
		# Who doesn't step stands wide.
		says["width"] = maxf(says["width"], 1.40)
	says["strikes"] = [16.0, 50.0, 83.0][rng.rand_weighted(PackedFloat32Array([0.45 + power * 0.15, 0.3, 0.25 + contact * 0.1]))]
	# How it ends comes last, so that the rest of him is what it always was.
	says["finish"] = 75.0 if rng.randf() < 0.42 + power * 0.14 else 25.0
	says["loft"] = clampf(rng.randfn(0.5 + power * 0.2, 0.25), 0.0, 1.0)
	says["turn"] = rng.randf() * 99.0
	return word(says)


## For a man of this game. Nothing of the world's own luck is used up for it.
static func of(man: Man) -> String:
	var mean := func(names: Array) -> float:
		var sum := 0.0
		for name: String in names:
			sum += float(man.ratings.get(name, 50)) / names.size()
		return sum
	var power := 0.0
	var contact := 0.0
	var speed := 0.0
	if man.ratings.has("Plate vision"):
		var strong: float = mean.call(["Power vs R", "Power vs L"])
		var sure: float = mean.call(["Contact vs R", "Contact vs L", "Plate vision"])
		power = clampf((strong - sure) / 15.0, -1.0, 1.0)
		contact = -power
		speed = clampf((float(man.ratings.get("Speed", 50)) - (strong + sure) / 2.0) / 20.0, -1.0, 1.0)
	return make(hash("%d %s %s %s" % [man.id, man.first, man.last, man.town]), man.height, man.weight, power, contact, speed)


## Gives him one if he has none, or what he has can't be read.
static func settle(man: Man) -> void:
	if not good(man.stance):
		man.stance = of(man)


static func good(text: String) -> bool:
	if not text.length() in [MARK.length() + FIELDS.size(), MARK.length() + FIELDS.size() + SWING.size()] or not text.begins_with(MARK):
		return false
	for sign in text:
		if not sign in SIGNS:
			return false
	return true


static func word(says: Dictionary) -> String:
	var made := MARK
	for field: Array in FIELDS + (SWING if says.has("finish") else []):
		made += SIGNS[clampi(roundi((float(says[field[0]]) - field[1]) / (field[2] - field[1]) * 61.0), 0, 61)]
	return made


static func read(text: String) -> Dictionary:
	var says := {}
	for i in FIELDS.size():
		says[FIELDS[i][0]] = lerpf(FIELDS[i][1], FIELDS[i][2], SIGNS.find(text[MARK.length() + i]) / 61.0)
	var luck := hash(text)
	for i in SWING.size():
		var at := MARK.length() + FIELDS.size() + i
		says[SWING[i][0]] = lerpf(SWING[i][1], SWING[i][2], (SIGNS.find(text[at]) if at < text.length() else (luck >> (i * 7)) % 62) / 61.0)
	says["timing"] = clampi(int(says["timing"] / 25.0), 0, 3)
	says["strikes"] = clampi(int(says["strikes"] / 33.34), 0, 2)
	return says


## How he stands with two strikes.
static func with_two_strikes(text: String) -> String:
	var says := read(text)
	var how: int = says["strikes"]
	if how == 0:
		return text
	says["waggle"] *= 0.6
	if how == 1:
		# Less of everything.
		says["lift"] *= 0.35
		says["stride"] *= 0.5
		says["high"] = lerpf(says["high"], 1.42, 0.5)
		if says["timing"] == 2:
			says["timing"] = 3
	else:
		says["width"] = maxf(says["width"] + 0.15, 1.50)
		says["crouch"] = minf(says["crouch"] + 0.18, 1.0)
		says["timing"] = 0
	says["timing"] = says["timing"] * 25.0 + 12.0
	says["strikes"] = how * 33.34 + 16.0
	return word(says)


# In words

static func _step(value: float, steps: Array) -> String:
	for step: Array in steps:
		if value < step[0]:
			return step[1]
	return steps[-1][1]


## "Open, low crouch, hands high, leg kick"
static func words(text: String) -> String:
	var all := about(text)
	var said: Array[String] = [all["Feet"]]
	if all["Knees"] != "Soft knees":
		said.append(all["Knees"])
	said.append(all["Hands"])
	if all["Bat"] in ["Laid back", "Straight up"]:
		said.append("bat " + str(all["Bat"]).to_lower())
	said.append(all["Timing"])
	return said[0] + ", " + ", ".join(said.slice(1)).to_lower()


## The same in a few words.
static func brief(text: String) -> String:
	var all := about(text)
	return "%s, %s, %s" % [(all["Feet"] as String).get_slice(" and ", (all["Feet"] as String).get_slice_count(" and ") - 1).capitalize(), str(all["Hands"]).to_lower().replace("at the shoulder", "level"), str(all["Timing"]).to_lower()]


## The main choices, each in a word or two.
static func about(text: String) -> Dictionary:
	var says := read(text)
	var wide := "Wide" if says["width"] > 1.42 else ("Narrow" if says["width"] < 1.16 else "")
	var feet := _step(says["open"], [[-0.28, "closed"], [0.28, "square"], [9.0, "open"]])
	return {
		"Feet": (wide + " and " + feet) if wide != "" else feet.capitalize(),
		"Knees": _step(says["crouch"], [[0.14, "Stands tall"], [0.5, "Soft knees"], [0.72, "Crouched"], [9.0, "Deep crouch"]]),
		"Hands": _step(says["high"], [[1.30, "Hands low"], [1.53, "Hands at the shoulder"], [9.0, "Hands high"]]),
		"Bat": _step(says["tilt"], [[13.0, "Straight up"], [32.0, "Angled"], [99.0, "Laid back"]]),
		"Waggle": _step(says["waggle"], [[3.2, "Still"], [8.0, "Small waggle"], [99.0, "Big waggle"]]),
		"Timing": TIMING[says["timing"]],
		"Two strikes": STRIKES[says["strikes"]],
		"Finish": FINISHES[int(says["finish"] >= 50.0)] + (", high" if says["loft"] > 0.66 else (", low" if says["loft"] < 0.33 else "")),
	}


## What the buttons of a creator offer: [title, [[word, {field: value}], ...]].
const CHOICES: Array = [
	["Feet", [["Closed", {"open": -0.7}], ["Square", {"open": 0.0}], ["Open", {"open": 0.75}]]],
	["Width", [["Narrow", {"width": 1.12}], ["Normal", {"width": 1.27}], ["Wide", {"width": 1.60}]]],
	["Knees", [["Tall", {"crouch": 0.04}], ["Soft", {"crouch": 0.28}], ["Crouched", {"crouch": 0.6}], ["Deep", {"crouch": 0.88}]]],
	["Hands", [["Low", {"high": 1.22, "back": 0.2}], ["Shoulder", {"high": 1.43, "back": 0.5}], ["High", {"high": 1.60, "back": 0.7}]]],
	["Bat", [["Straight up", {"tilt": 9.0, "lean": 7.0}], ["Angled", {"tilt": 22.0, "lean": 12.0}], ["Laid back", {"tilt": 40.0, "lean": 18.0}]]],
	["Waggle", [["Still", {"waggle": 2.0}], ["Small", {"waggle": 5.0}], ["Big", {"waggle": 11.0, "oval": 0.8}]]],
	["Timing", [["No stride", {"timing": 12.0}], ["Toe tap", {"timing": 37.0}], ["Leg kick", {"timing": 62.0}], ["Slide step", {"timing": 87.0}]]],
	["Two strikes", [["Same", {"strikes": 16.0}], ["Shortens up", {"strikes": 50.0}], ["Spreads out", {"strikes": 83.0}]]],
	["Finish", [["Both hands", {"finish": 25.0}], ["One hand", {"finish": 75.0}]]],
	["Follow", [["Low", {"loft": 0.1}], ["Level", {"loft": 0.5}], ["High", {"loft": 0.95}]]],
]


## Which of a row of CHOICES is his, by the first thing it changes.
static func chosen(text: String, row: int) -> int:
	var says := read(text)
	says["timing"] = says["timing"] * 25.0 + 12.0
	says["strikes"] = says["strikes"] * 33.34 + 16.0
	var best := 0
	var picks: Array = CHOICES[row][1]
	var what: String = (picks[0][1] as Dictionary).keys()[0]
	for i in picks.size():
		if absf(picks[i][1][what] - says[what]) < absf(picks[best][1][what] - says[what]):
			best = i
	return best


static func with(text: String, row: int, pick: int) -> String:
	var says := read(text)
	says["timing"] = says["timing"] * 25.0 + 12.0
	says["strikes"] = says["strikes"] * 33.34 + 16.0
	says.merge(CHOICES[row][1][pick][1], true)
	return word(says)
