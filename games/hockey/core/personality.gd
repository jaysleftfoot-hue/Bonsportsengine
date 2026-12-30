class_name Personality
extends RefCounted
## What kind of man a player is, whatever his ability or style of play: seven traits from 0 to 100, with 50 in the middle.
## Nobody ever sees the numbers. CharacterReport says what the user gets to know, Negotiation what they do to contracts,
## and Mentors how veterans pass them on. The odds are in players.json and the texts in personality.json, both in the league pack.
## The rule "personalities" scales every effect: 1 is normal, 0 is none.

const FILE := "personality.json"
const TRAITS: Array[String] = ["drive", "ambition", "loyalty", "money", "leadership", "cool", "spotlight"]
## The age at which "with_age" in the odds has done all it will do. It starts at 18.
const GROWN_UP := 32
## How much faster the most driven player grows than an average one. Mentors matter a lot more.
const DRIVE := 0.12
## The slowest and fastest that character and mentor together can make a player grow, 1 being the usual.
const SPEED_LIMITS := [0.6, 1.6]

## Why read() failed, or "".
static var error := ""
static var _texts := {}


static func strength(league: League) -> float:
	return float(league.rules.get("personalities", 1.0))


## How far a trait is from the middle, from -1 to 1.
static func lean(player: Player, key: String) -> float:
	return (float(player.personality.get(key, 50)) - 50.0) / 50.0


# --- Making and changing ---

## Gives a player the traits he has no value for yet. The same `key` always gives the same ones.
static func fill(player: Player, key: String, odds: Dictionary) -> void:
	if player.personality.size() >= TRAITS.size():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = PlayerRandomizer.seed_from(key + "/personality")
	for name in TRAITS:
		var value := _usual(odds["personality"][name], player.age) + rng.randfn(0.0, float(odds["personality"][name]["spread"]))
		# Players who stay out of the box are often calm people too.
		if name == "cool":
			value += player.tendency("discipline") * 8.0
		if not player.personality.has(name):
			player.personality[name] = clampi(roundi(value), 0, 100)


## The average of a trait at an age.
static func _usual(odds: Dictionary, age: int) -> float:
	return float(odds["average"]) + (clampf((age - 18.0) / (GROWN_UP - 18.0), 0.0, 1.0) - 0.5) * float(odds["with_age"])


## The usable traits from saved data or a league pack.
static func clean(data: Variant) -> Dictionary:
	var good := {}
	if data is Dictionary:
		for key in TRAITS:
			if data.get(key) is float or data.get(key) is int:
				good[key] = clampi(roundi(data[key]), 0, 100)
	return good


## What is wrong with the traits of a custom player, or "".
static func problem(data: Variant) -> String:
	if not data is Dictionary:
		return "personality must be a set of named values."
	for key: String in data:
		if not key in TRAITS:
			return "\"%s\" isn't a trait. Use %s." % [key, ", ".join(TRAITS)]
		var wrong := LeagueLoader.number_problem(data, key, [0, 100])
		if wrong != "":
			return wrong
	return ""


## How fast each player who can still improve grows this summer because of his character and his mentor, 1 being the usual.
## Measured against the rest of the league, so that the league as a whole learns as much as ever.
static func learning(league: League, players: Array[Player]) -> Dictionary:
	var speeds := {}
	var by := strength(league)
	if by <= 0.0:
		return speeds
	var total := 0.0
	var weight := 0.0
	for player in players:
		var room := player.potential - player.overall()
		if room <= 0:
			continue
		speeds[player] = lean(player, "drive") * DRIVE + Mentors.help(league, player)
		total += speeds[player] * room
		weight += room
	for player: Player in speeds:
		speeds[player] = clampf(1.0 + by * (speeds[player] - total / maxf(weight, 1.0)), SPEED_LIMITS[0], SPEED_LIMITS[1])
	return speeds


## A year older: people settle down, change a little on their own, and take after their mentors.
static func new_year(league: League, players: Array[Player]) -> void:
	var pulls := {}
	var usual_pull := {}
	for player in players:
		pulls[player] = Mentors.pull(league, player)
		for key: String in pulls[player]:
			usual_pull[key] = float(usual_pull.get(key, 0.0)) + pulls[player][key] / players.size()
	for player in players:
		if player.personality.is_empty():
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = PlayerRandomizer.seed_from("%d/%d/%d/%s/personality" % [league.rng.seed, league.year, player.id, player.full_name()])
		for key in TRAITS:
			var odds: Dictionary = league.odds["personality"][key]
			var value := float(player.personality.get(key, 50))
			var usual := _usual(odds, player.age)
			value += usual - _usual(odds, player.age - 1) + (usual - value) * 0.03 + rng.randfn(0.0, 2.0)
			# What the league as a whole picks up from its mentors is taken off again, or everyone would end up a model pro.
			value += float(pulls[player].get(key, 0.0)) - float(usual_pull.get(key, 0.0))
			player.personality[key] = clampi(roundi(value), 0, 100)
		player.lessons = {}


# --- Texts and types ---

## The texts of a league pack, on top of the usual ones. Empty when there is a mistake in the file, see `error`.
static func read(pack: String) -> Dictionary:
	error = ""
	var usual: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LeagueLoader.DEFAULT_PACK.path_join(FILE)))
	var path := pack.path_join(FILE)
	if pack in ["", LeagueLoader.DEFAULT_PACK] or not FileAccess.file_exists(path):
		return usual
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		error = "%s, line %d: %s" % [path, json.get_error_line() + 1, json.get_error_message()]
		return {}
	error = _texts_problem(json.data, usual)
	if error != "":
		error = "%s: %s" % [FILE, error]
		return {}
	for section: String in json.data:
		# A pack with its own types uses only those.
		if usual[section] is Dictionary and section != "types":
			(usual[section] as Dictionary).merge(json.data[section], true)
		else:
			usual[section] = json.data[section]
	return usual


static func _texts_problem(data: Variant, usual: Dictionary) -> String:
	if not data is Dictionary:
		return "should be a set of named values."
	for section: String in data:
		if not usual.has(section):
			return "\"%s\" isn't something that can be set. Use %s." % [section, ", ".join(usual.keys())]
		if typeof(data[section]) != typeof(usual[section]):
			return "\"%s\" should look like the one in the default league." % section
		if data[section] is Array and not _is_text_list(data[section]):
			return "\"%s\" should be a list of texts." % section
		if not data[section] is Dictionary:
			continue
		for key: String in data[section]:
			var value: Variant = data[section][key]
			if section == "types":
				if not value is Dictionary or not value.get("traits") is Dictionary or not _is_text_list(value.get("lines")):
					return "type \"%s\" needs \"traits\" and a list of \"lines\"." % key
				for name: String in value["traits"]:
					if not name in TRAITS or not value["traits"][name] is float:
						return "type \"%s\" needs a number for each trait. The traits are %s." % [key, ", ".join(TRAITS)]
			elif not usual[section].has(key):
				return "\"%s\" in \"%s\" isn't something that can be set." % [key, section]
			elif usual[section][key] is Array and (not _is_text_list(value) or value.size() != usual[section][key].size()):
				return "\"%s\" in \"%s\" should be a list of %d texts." % [key, section, usual[section][key].size()]
			elif usual[section][key] is String and not value is String:
				return "\"%s\" in \"%s\" should be a text." % [key, section]
	return "" if not data.has("types") or not (data["types"] as Dictionary).is_empty() else "\"types\" needs at least one."


static func _is_text_list(value: Variant) -> bool:
	return value is Array and not (value as Array).is_empty() and (value as Array).all(func(line: Variant) -> bool: return line is String)


## The texts of a league, read once.
static func texts(league: League) -> Dictionary:
	if not _texts.has(league.pack):
		var found := read(league.pack)
		_texts[league.pack] = found if not found.is_empty() else read("")
	return _texts[league.pack]


## The type that fits a set of traits best, or the plain one for somebody who doesn't stand out.
static func type_of(league: League, traits: Dictionary) -> String:
	var about := texts(league)
	var best := str(about["plain_type"])
	var most := float(about["plain_below"])
	for name: String in about["types"]:
		var wanted: Dictionary = about["types"][name]["traits"]
		var fit := 0.0
		var size := 0.0
		for key: String in wanted:
			fit += float(wanted[key]) * (float(traits.get(key, 50)) - 50.0) / 50.0
			size += pow(float(wanted[key]), 2.0)
		fit /= maxf(sqrt(size), 0.01)
		if fit > most:
			best = name
			most = fit
	return best
