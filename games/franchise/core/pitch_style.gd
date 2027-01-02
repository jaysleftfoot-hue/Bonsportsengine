class_name PitchStyle
extends RefCounted
## How a pitcher throws: his arm angle, leg lift, glove arm and the rest. Like a batting stance it is made up once, stays his from
## college to the pros, in saves, draft classes and roster files, and is only ever looked at: nothing in a game asks for it.
##
## It is kept as a short word, "P1" and a letter or digit for each of FIELDS. Deliveries turns it into poses.

## All from 0 to 1.
const FIELDS: Array[String] = [
	"slot",  # from the side, three quarters, over the top
	"lift",  # how high the knee comes
	"coil",  # how far he turns his back to the plate at the top of it
	"tilt",  # how far he leans away from his arm
	"glove",  # the glove arm low, or high towards the plate
	"hands",  # at the belt or under his chin as the leg comes up
	"pause",  # how long he hangs at the top
]
const MARK := "P1"
const SIGNS := "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"


## A new one. The same luck always gives the same.
static func make(luck: int, height := 74.0, reliever := false) -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = luck
	var slot := clampf(rng.randfn(0.60 + clampf((height - 74.0) * 0.015, -0.08, 0.08), 0.20), 0.16, 1.0)
	if rng.randf() < (0.11 if reliever else 0.04):
		slot = rng.randf_range(0.0, 0.10)
	var says := {"slot": slot}
	says["lift"] = clampf(rng.randfn(0.42 if reliever else 0.56, 0.25), 0.0, 1.0)
	says["coil"] = clampf(rng.randfn(0.35, 0.28), 0.0, 1.0)
	# Who throws over the top gets his arm up there by leaning.
	says["tilt"] = clampf(rng.randfn(0.10 + slot * 0.65, 0.16), 0.0, 1.0)
	says["glove"] = rng.randf()
	says["hands"] = clampf(rng.randfn(0.45, 0.28), 0.0, 1.0)
	says["pause"] = pow(rng.randf(), 1.6)
	return word(says)


## For a man of this game. Nothing of the world's own luck is used up for it.
static func of(man: Man) -> String:
	return make(hash("arm %d %s %s %s" % [man.id, man.first, man.last, man.town]), man.height, man.place == "RP")


static func pitches(man: Man) -> bool:
	return man.place in ["SP", "RP"]


## Gives a pitcher one if he has none, or what he has can't be read.
static func settle(man: Man) -> void:
	if pitches(man) and not good(man.delivery):
		man.delivery = of(man)


static func good(text: String) -> bool:
	if text.length() != MARK.length() + FIELDS.size() or not text.begins_with(MARK):
		return false
	for sign in text:
		if not sign in SIGNS:
			return false
	return true


static func word(says: Dictionary) -> String:
	var made := MARK
	for field in FIELDS:
		made += SIGNS[clampi(roundi(float(says[field]) * 61.0), 0, 61)]
	return made


static func read(text: String) -> Dictionary:
	var says := {}
	for i in FIELDS.size():
		says[FIELDS[i]] = SIGNS.find(text[MARK.length() + i]) / 61.0
	return says


## What the buttons of a creator offer, as in BatStance.
const CHOICES: Array = [
	["Arm", [["Sidearm", {"slot": 0.04, "tilt": 0.05}], ["Low 3/4", {"slot": 0.32, "tilt": 0.25}], ["3/4", {"slot": 0.60, "tilt": 0.45}], ["Over the top", {"slot": 0.96, "tilt": 0.85}]]],
	["Leg", [["Quick", {"lift": 0.08}], ["Normal", {"lift": 0.55}], ["High kick", {"lift": 0.98}]]],
	["Turn", [["Square", {"coil": 0.05}], ["Some", {"coil": 0.45}], ["Shows his back", {"coil": 0.95}]]],
	["Lean", [["Upright", {"tilt": 0.05}], ["Some", {"tilt": 0.45}], ["Falls away", {"tilt": 0.95}]]],
	["Glove arm", [["Low", {"glove": 0.08}], ["Level", {"glove": 0.5}], ["High", {"glove": 0.95}]]],
	["Hands", [["Belt", {"hands": 0.05}], ["Chest", {"hands": 0.5}], ["Chin", {"hands": 0.95}]]],
	["Tempo", [["Keeps going", {"pause": 0.05}], ["Short pause", {"pause": 0.5}], ["Hangs", {"pause": 0.95}]]],
]


static func chosen(text: String, row: int) -> int:
	var says := read(text)
	var best := 0
	var picks: Array = CHOICES[row][1]
	var what: String = (picks[0][1] as Dictionary).keys()[0]
	for i in picks.size():
		if absf(picks[i][1][what] - says[what]) < absf(picks[best][1][what] - says[what]):
			best = i
	return best


static func with(text: String, row: int, pick: int) -> String:
	var says := read(text)
	says.merge(CHOICES[row][1][pick][1], true)
	return word(says)


static func about(text: String) -> Dictionary:
	var said := {}
	for row in CHOICES.size():
		said[CHOICES[row][0]] = CHOICES[row][1][chosen(text, row)][0]
	return said


## "Low 3/4 arm, high kick, glove arm high"
static func words(text: String) -> String:
	var all := about(text)
	var made := brief(text)
	if all["Turn"] == "Shows his back":
		made += ", shows his back"
	if all["Glove arm"] != "Level":
		made += ", glove arm " + str(all["Glove arm"]).to_lower()
	return made + (", hangs at the top" if all["Tempo"] == "Hangs" else "")


static func brief(text: String) -> String:
	var all := about(text)
	var arm: String = all["Arm"]
	return arm + (" arm" if "3/4" in arm else "") + ", " + {"Quick": "quick leg", "Normal": "normal kick", "High kick": "high kick"}[all["Leg"]]
