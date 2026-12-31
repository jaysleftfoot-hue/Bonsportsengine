class_name PlayerRandomizer
extends RefCounted
## Makes up what players look like and what they wear. Taken over from BonHockey. The odds come from players.json in the league
## pack, or from the default pack for whatever that leaves out.
##
## Looks and gear only ever affect pictures and the 3D game. Each part is drawn with its own luck, so appearance has nothing to
## do with ability or anything else.

const FILE := "players.json"
const SECTIONS: Array[String] = ["looks", "gear"]
## What can be set, in the order it is drawn: either a list of options or the lowest and highest number.
const LOOKS := {
	"skin": {"title": "Skin tone", "limits": [1, 10]},
	"face": {"title": "Face", "limits": [1, 20]},
	"complexion": {"title": "Complexion", "limits": [1, 6]},
	"eyes": {"title": "Eyes", "options": ["blue", "light blue", "grey", "green", "hazel", "brown"]},
	"hair": {"title": "Hair color", "options": ["black", "dark brown", "brown", "light brown", "dark blond", "blond", "auburn", "red"]},
	"hair_style": {"title": "Hair", "options": ["bald", "buzz cut", "crew cut", "caesar", "waves", "fade", "spiky", "short", "messy", "side part", "middle part", "swept back", "slicked back", "curly", "curly top", "tight curls", "sponge curls", "mini afro", "afro", "big afro", "high top", "tall high top", "curly mohawk", "sponge twists", "twists", "short locs", "locs", "long locs", "tied locs", "loc bun", "loc mohawk", "braids", "zigzag braids", "box braids", "long box braids", "braided ponytail", "flow", "long", "mullet", "man bun"]},
	"fade": {"title": "Fade", "options": ["none", "low taper", "mid fade", "high fade"]},
	"lineup": {"title": "Hairline cut", "options": ["natural", "sharp"]},
	"hair_design": {"title": "Shaved design", "options": ["none", "hard part", "side lines"]},
	"hair_tips": {"title": "Dyed tips", "options": ["none", "blond", "bronze", "copper", "platinum", "team"]},
	"hairline": {"title": "Hairline", "options": ["low", "high", "receding"]},
	"brows": {"title": "Eyebrows", "options": ["light", "normal", "heavy"]},
	"beard": {"title": "Facial hair", "options": ["clean", "stubble", "heavy stubble", "scruff", "moustache", "moustache and stubble", "goatee", "chin beard", "trimmed beard", "short beard", "full beard"]},
	"beard_density": {"title": "Beard thickness", "limits": [10, 100]},
	"scar": {"title": "Scar", "options": ["none", "cheek", "chin", "brow"]},
	"expression": {"title": "Expression", "options": ["relaxed", "slight smile", "smile", "smirk", "serious"]},
	"face_width": {"title": "Head width", "limits": [0, 100]},
	"face_length": {"title": "Head length", "limits": [0, 100]},
	"jaw": {"title": "Jaw width", "limits": [0, 100]},
	"chin": {"title": "Chin size", "limits": [0, 100]},
	"cheeks": {"title": "Cheek fullness", "limits": [0, 100]},
	"nose_size": {"title": "Nose size", "limits": [0, 100]},
	"nose_width": {"title": "Nose width", "limits": [0, 100]},
	"nose_bridge": {"title": "Nose bump", "limits": [0, 100]},
	"mouth_width": {"title": "Mouth width", "limits": [0, 100]},
	"eye_size": {"title": "Eye size", "limits": [0, 100]},
	"ears": {"title": "Ear size", "limits": [0, 100]},
	"redness": {"title": "Red cheeks", "limits": [0, 100]},
	"freckles": {"title": "Freckles", "limits": [0, 100]},
	"details": {"title": "Small differences", "limits": [1, 999]},
	"shoulders": {"title": "Shoulder width", "limits": [0, 100]},
	"legs": {"title": "Leg length", "limits": [0, 100]},
	"jersey_fit": {"title": "Jersey fit", "options": ["snug", "regular", "loose"]},
}
## Colors: "team" is the school's own, and "sleeve" ones follow the uniform.
const GEAR := {
	"shorts": {"title": "Shorts", "options": ["short", "medium", "long"]},
	"undershirt": {"title": "Undershirt", "options": ["none", "tee", "long sleeve"]},
	"undershirt_color": {"title": "Undershirt color", "options": ["white", "black", "team"]},
	"headband": {"title": "Headband", "options": ["none", "thin", "medium", "wide"]},
	"headband_color": {"title": "Headband color", "options": ["white", "black", "team"]},
	"eyewear": {"title": "Goggles or mask", "options": ["none", "goggles", "face mask"]},
	"shooting_sleeve": {"title": "Shooting sleeve", "options": ["none", "short", "medium", "long"]},
	"sleeve_arm": {"title": "Sleeve on", "options": ["shooting arm", "other arm", "both arms"]},
	"sleeve_color": {"title": "Sleeve color", "options": ["white", "black", "team"]},
	"elbow_pad": {"title": "Elbow pad", "options": ["none", "left", "right", "both"]},
	"wristband": {"title": "Wristband", "options": ["none", "short", "medium", "long"]},
	"wristband_arm": {"title": "Wristband on", "options": ["left", "right", "both"]},
	"wristband_color": {"title": "Wristband color", "options": ["white", "black", "team"]},
	"finger_tape": {"title": "Taped fingers", "options": ["none", "left", "right", "both"]},
	"leg_sleeve": {"title": "Leg sleeve", "options": ["none", "calf", "knee", "three-quarter", "full"]},
	"sleeve_leg": {"title": "Leg sleeve on", "options": ["left", "right", "both"]},
	"leg_sleeve_color": {"title": "Leg sleeve color", "options": ["white", "black", "team"]},
	"knee_pad": {"title": "Knee pad", "options": ["none", "left", "right", "both"]},
	"ankle_brace": {"title": "Ankle brace", "options": ["none", "left", "right", "both"]},
	"socks": {"title": "Socks", "options": ["ankle", "crew", "high"]},
	"sock_color": {"title": "Sock color", "options": ["uniform", "white", "black"]},
	"shoe": {"title": "Shoe model", "limits": [0, 99]},
	"shoe_color": {"title": "Shoe color", "options": ["white", "black", "team", "team two-tone", "bright"]},
}
## The looks that are numbers around 50, where 50 leaves the face as it is.
const FEATURES: Array[String] = ["face_width", "face_length", "jaw", "chin", "cheeks", "nose_size", "nose_width", "nose_bridge", "mouth_width", "eye_size", "ears"]
## Haircuts that need hair at the temples, and what most men who lose it there wear instead.
const NEEDS_TEMPLES: Array[String] = ["spiky", "messy", "side part", "flow", "long", "curly", "high top", "afro", "twists", "middle part", "mullet", "tall high top", "big afro", "curly mohawk", "loc mohawk"]
const RECEDING_CUTS := {"buzz cut": 40, "crew cut": 40, "short": 20}
## What a barber does with the hair. The odds list these by hairstyle.
const BARBER: Array[String] = ["fade", "lineup", "hair_design", "hair_tips"]
## What tends to go together in real people, so the odds list it by group.
const PEOPLE_PARTS: Array[String] = ["face", "complexion", "hair", "hair_style", "eyes"]

## What a player can do without, and how many of these he has at most.
const EXTRAS: Array[String] = ["undershirt", "headband", "shooting_sleeve", "elbow_pad", "wristband", "finger_tape", "leg_sleeve", "knee_pad", "ankle_brace"]
const MOST_EXTRAS := {"0": 14, "1": 36, "2": 30, "3": 13, "4": 7}

static var _usual := _read_usual()

## Why read() failed, or "".
static var error := ""


# --- Odds ---

## The odds of the default pack.
static func usual() -> Dictionary:
	return _usual


static func _read_usual() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://watch/leagues/default".path_join(FILE)))


## The odds for a league pack: its own players.json on top of the usual ones. Empty when there is a mistake in the file, see `error`.
static func read(pack: String) -> Dictionary:
	error = ""
	var path := pack.path_join(FILE)
	if pack == "" or not FileAccess.file_exists(path):
		return _usual
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		error = "%s, line %d: %s" % [path, json.get_error_line() + 1, json.get_error_message()]
		return {}
	error = _odds_problem(json.data)
	if error != "":
		error = "%s: %s" % [FILE, error]
		return {}
	return merged(json.data)


## Fills in whatever a set of odds leaves out.
static func merged(custom: Dictionary) -> Dictionary:
	var odds := _usual.duplicate(true)
	for section: String in ["looks", "gear", "personality"]:
		var own: Dictionary = custom.get(section, {})
		for key: String in own:
			if section == "personality":
				# Saves and packs can have something the game no longer uses.
				if not (odds[section] as Dictionary).has(key):
					continue
				(odds[section][key] as Dictionary).merge(own[key], true)
			else:
				odds[section][key] = own[key]
	return odds


static func _odds_problem(data: Variant) -> String:
	if not data is Dictionary:
		return "should be a set of named values."
	for section: String in ["looks", "gear", "personality"]:
		var own: Variant = (data as Dictionary).get(section, {})
		if not own is Dictionary:
			return "\"%s\" should be a set of named values." % section
		for key: String in own:
			var problem := _odds_entry_problem(section, key, own[key])
			if problem != "":
				return "\"%s\" in \"%s\" %s" % [key, section, problem]
	return ""


static func _odds_entry_problem(section: String, key: String, value: Variant) -> String:
	if section == "looks" and key == "people":
		if not value is Array or (value as Array).is_empty():
			return "should be a list."
		for group: Variant in value:
			if not group is Dictionary or not _is_number(group.get("weight"), 0, INF) or not _is_range(group.get("skin"), 1, 10):
				return "needs a \"weight\", and a \"skin\" such as [1, 4], in every entry."
			for part: String in PEOPLE_PARTS:
				var problem := _weights_problem(LOOKS[part], (group as Dictionary).get(part))
				if problem != "":
					return "has a \"%s\" that %s" % [part, problem]
		return ""
	if not _usual.get(section, {}).has(key):
		return "isn't something that can be set."
	var usual_value: Variant = _usual[section][key]
	if key in BARBER:
		if not value is Dictionary or not (value as Dictionary).has("other"):
			return "should list weights for hairstyles, and for \"other\"."
		for style: String in value:
			if style != "other" and not style in LOOKS["hair_style"]["options"]:
				return "has no hairstyle \"%s\"." % style
			var wrong := _weights_problem(LOOKS[key], value[style])
			if wrong != "":
				return "has a \"%s\" that %s" % [style, wrong]
		return ""
	if section in ["looks", "gear"] and (LOOKS.has(key) or GEAR.has(key)) and key not in ["beard_density", "shoulders", "legs", "redness", "freckles", "shoe"]:
		return _weights_problem(LOOKS.get(key, GEAR.get(key)), value)
	if usual_value is Dictionary:
		if not value is Dictionary:
			return "should be a set of named values."
		for name: String in value:
			if not usual_value.has(name):
				return "has no setting \"%s\". Use %s." % [name, ", ".join(usual_value.keys())]
			if not _is_number(value[name], -100, 100):
				return "has a \"%s\" that isn't a number from -100 to 100." % name
		for name: String in usual_value:
			if section != "personality" and not value.has(name):
				return "is missing \"%s\"." % name
		return ""
	return "" if _is_number(value, 0, 3) else "must be a number from 0 to 3."


static func _weights_problem(field: Dictionary, weights: Variant) -> String:
	if not weights is Dictionary:
		return "should be a set of weights."
	var total := 0.0
	for option: String in weights:
		if not _is_option(field, option.to_int() if field.has("limits") and option.is_valid_int() else option):
			return "has no option \"%s\". %s" % [option, _allowed(field)]
		if not _is_number(weights[option], 0, INF):
			return "needs a number of 0 or more for \"%s\"." % option
		total += float(weights[option])
	return "" if total > 0.0 else "needs at least one weight above 0."


static func _is_number(value: Variant, low: float, high: float) -> bool:
	return (value is float or value is int) and value >= low and value <= high


static func _is_range(value: Variant, low: float, high: float) -> bool:
	return value is Array and (value as Array).size() == 2 and _is_number(value[0], low, high) and _is_number(value[1], low, high)


# --- Making things up ---

## Turns any text into a seed. The same text always gives the same one.
static func seed_from(text: String) -> int:
	return text.md5_text().left(15).hex_to_int()


## Gives a player whatever he has no value for yet. The same `key` always gives the same values.
static func fill(player: Player, key: String, odds := _usual) -> void:
	fill_sections(player, SECTIONS, key, odds)


## The same for only some of the SECTIONS.
static func fill_sections(player: Player, sections: Array[String], key: String, odds := _usual) -> void:
	for section in sections:
		var have := section_of(player, section)
		if have.size() < fields_for(section, player).size():
			var rng := RandomNumberGenerator.new()
			rng.seed = seed_from("%s/%s" % [key, section])
			have.merge(_make(section, player, rng, odds))


## Makes up new looks or gear for some players: one, a team, or everyone in a league. `what` lists the SECTIONS to
## change, and `keep` the parts to leave alone, such as ["skin", "height"].
static func randomize_players(players: Array[Player], what: Array[String], odds := _usual, keep: Array[String] = [], rng: RandomNumberGenerator = null) -> void:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	for player in players:
		for section in what:
			var fresh := _make(section, player, rng, odds)
			for part in keep:
				fresh.erase(part)
			section_of(player, section).merge(fresh, true)


## The player's own dictionary for one of the SECTIONS.
static func section_of(player: Player, section: String) -> Dictionary:
	return {"looks": player.looks, "gear": player.gear}[section]


static func _make(section: String, player: Player, rng: RandomNumberGenerator, odds: Dictionary) -> Dictionary:
	return _make_looks(rng, odds["looks"]) if section == "looks" else _make_gear(player, rng, odds["gear"])


static func _make_looks(rng: RandomNumberGenerator, odds: Dictionary) -> Dictionary:
	var made := {}
	var weights := {}
	for i in (odds["people"] as Array).size():
		weights[str(i)] = odds["people"][i]["weight"]
	var people: Dictionary = odds["people"][int(pick(weights, rng))]
	made["skin"] = rng.randi_range(int(people["skin"][0]), int(people["skin"][1]))
	for key: String in ["face", "complexion"]:
		made[key] = int(pick(people[key], rng))
	for key: String in ["eyes", "hair", "hair_style"]:
		made[key] = pick(people[key], rng)
	for key: String in ["hairline", "brows", "beard", "scar"]:
		made[key] = pick(odds[key], rng)
	made["beard_density"] = _in_limits("beard_density", rng.randfn(odds["beard_density"]["average"], odds["beard_density"]["spread"]))
	# Drawn last, so that players from before these existed keep everything else.
	made["expression"] = pick(odds["expression"], rng)
	for key in FEATURES:
		made[key] = _in_limits(key, rng.randfn(odds["features"]["average"], odds["features"]["spread"]))
	made["redness"] = _in_limits("redness", rng.randfn(odds["redness"]["average"], odds["redness"]["spread"]))
	var freckles := float(odds["freckles"][made["hair"]]) * clampf((6.0 - made["skin"]) / 3.0, 0.0, 1.0)
	made["freckles"] = _in_limits("freckles", rng.randfn(freckles, freckles * 0.6))
	made["details"] = rng.randi_range(1, 999)
	var cut := pick(RECEDING_CUTS, rng)
	if made["hairline"] == "receding" and made["hair_style"] in NEEDS_TEMPLES and rng.randf() < 0.75:
		made["hair_style"] = cut
	# New parts go last, so that players keep what they had.
	for key: String in ["shoulders", "legs"]:
		made[key] = _in_limits(key, rng.randfn(odds[key]["average"], odds[key]["spread"]))
	made["jersey_fit"] = pick(odds["jersey_fit"], rng)
	_visit_barber(made, rng, odds)
	return made


## What a barber does depends on the hair. Styles that aren't listed use "other".
static func _visit_barber(looks: Dictionary, rng: RandomNumberGenerator, odds: Dictionary) -> void:
	for key in BARBER:
		var chances: Dictionary = odds[key]
		looks[key] = pick(chances.get(looks["hair_style"], chances["other"]), rng)


## Another haircut that goes with who he is: one that people who look like him wear.
static func new_hair(player: Player, rng: RandomNumberGenerator, odds := _usual) -> void:
	var weights := {}
	for people: Dictionary in odds["looks"]["people"]:
		if player.looks["skin"] < people["skin"][0] or player.looks["skin"] > people["skin"][1] or not (people["hair"] as Dictionary).has(player.looks["hair"]):
			continue
		var styles: Dictionary = people["hair_style"]
		if not styles.has(player.looks["hair_style"]):
			continue
		for style: String in styles:
			if style != player.looks["hair_style"] and not (player.looks["hairline"] == "receding" and style in NEEDS_TEMPLES):
				weights[style] = float(weights.get(style, 0.0)) + float(styles[style]) * float(people["weight"])
	if not weights.is_empty():
		player.looks["hair_style"] = pick(weights, rng)
	_visit_barber(player.looks, rng, odds["looks"])


static func _in_limits(key: String, value: float) -> int:
	return clampi(roundi(value), LOOKS[key]["limits"][0], LOOKS[key]["limits"][1])


static func _make_gear(player: Player, rng: RandomNumberGenerator, odds: Dictionary) -> Dictionary:
	var made := {}
	for key in fields_for("gear", player):
		made[key] = rng.randi_range(0, 99) if key == "shoe" else int(pick(odds[key], rng)) if GEAR[key].has("limits") else pick(odds[key], rng)
	# Most wear one or two extras, and hardly anybody everything at once.
	var extras: Array[String] = []
	for key in EXTRAS:
		if made[key] != "none":
			extras.append(key)
	var most := int(pick(MOST_EXTRAS, rng))
	while extras.size() > most:
		made[extras.pop_at(rng.randi() % extras.size())] = "none"
	if made["leg_sleeve"] != "none" and made["socks"] == "high":
		made["socks"] = "crew"
	# One arm or leg wears one thing at a time, and nobody goes out dressed as a mummy.
	if made["undershirt"] == "long sleeve":
		made["shooting_sleeve"] = "none"
		made["elbow_pad"] = "none"
	if made["shooting_sleeve"] in ["medium", "long"]:
		made["elbow_pad"] = "none"
	if made["leg_sleeve"] in ["knee", "three-quarter", "full"]:
		made["knee_pad"] = "none"
	return made


## Picks one of the names at random, in proportion to the weights. Their order makes no difference, because saves change it.
static func pick(weights: Dictionary, rng: RandomNumberGenerator) -> String:
	var options := weights.keys()
	options.sort()
	var total := 0.0
	for option: String in options:
		total += float(weights[option])
	var roll := rng.randf() * total
	for option: String in options:
		roll -= float(weights[option])
		if roll < 0.0:
			return option
	return options[-1]


# --- Reading, checking and describing ---

## The names of everything a player has in a section.
static func fields_for(section: String, _player: Player) -> Array[String]:
	return fields_at(section)


static func fields_at(section: String) -> Array[String]:
	var keys: Array[String] = []
	keys.assign((GEAR if section == "gear" else LOOKS).keys())
	return keys


## { title, and either `options` or `limits` } for something a player has.
static func field(section: String, key: String) -> Dictionary:
	return (GEAR if section == "gear" else LOOKS).get(key, {})


static func _is_option(about: Dictionary, value: Variant) -> bool:
	if about.has("limits"):
		return _is_number(value, about["limits"][0], about["limits"][1])
	return value is String and value in about["options"]


static func _allowed(about: Dictionary) -> String:
	if about.has("limits"):
		return "Use a number from %d to %d." % about["limits"]
	return "Use %s." % ", ".join(about["options"])


## Why a value can't be used, or "".
static func value_problem(section: String, key: String, value: Variant) -> String:
	var about := field(section, key)
	if about.is_empty():
		return "\"%s\" isn't something players have in \"%s\"." % [key, section]
	return "" if _is_option(about, value) else "%s can't be \"%s\". %s" % [key.replace("_", " "), str(value).left(20), _allowed(about)]


## What is wrong with the looks and gear of a custom player, or "".
static func problem(player: Dictionary) -> String:
	for section in SECTIONS:
		if not player.get(section, {}) is Dictionary:
			return "%s must be a set of named values." % section
		for key: String in player.get(section, {}):
			var wrong := value_problem(section, key, player[section][key])
			if wrong != "":
				return wrong
	return ""


## The usable values from saved or imported data. Whole numbers come back from files as fractions.
static func clean(section: String, data: Variant) -> Dictionary:
	var good := {}
	if not data is Dictionary:
		return good
	for key in fields_at(section):
		if (data as Dictionary).has(key) and _is_option(field(section, key), data[key]):
			good[key] = int(data[key]) if field(section, key).has("limits") else data[key]
	return good


## Changes one value. Returns what is wrong with it, or "" when it worked.
static func set_value(player: Player, section: String, key: String, value: Variant) -> String:
	var wrong := value_problem(section, key, value)
	if wrong == "" and not key in fields_for(section, player):
		wrong = "He doesn't use that."
	if wrong == "":
		section_of(player, section)[key] = int(value) if field(section, key).has("limits") else value
	return wrong


## For screens: { key, title, value, and `options` or `limits` } for his looks or gear, ready to show or edit.
static func list(player: Player, section: String) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for key in fields_for(section, player):
		entries.append({"key": key, "value": section_of(player, section)[key]}.merged(field(section, key)))
	return entries
