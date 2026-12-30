class_name Personality
extends RefCounted
## What kind of person a player is, whatever his ability or style of play: seven traits from 0 to 100, with 50 in the middle.
## Nobody ever sees the numbers. They decide who works on his game, who leaves for another school and what a recruit cares about.
## The odds are in players.json and the texts in personality.json, both in the league pack.
## The rule "personalities" scales every effect: 1 is normal, 0 is none.

const FILE := "personality.json"
const TRAITS: Array[String] = ["drive", "ambition", "loyalty", "money", "leadership", "cool", "spotlight"]
## The age at which "with_age" in the odds has done all it will do. It starts at 18.
const GROWN_UP := 26
static var _texts := {}


static func strength(league: League) -> float:
	return float(league.rules.get("personalities", 1.0))


## How far a trait is from the middle, from -1 to 1.
static func lean(player: Player, key: String) -> float:
	return (float(player.personality.get(key, 50)) - 50.0) / 50.0


# --- Making and changing ---

## Gives a player the traits he has no value for yet.
static func fill(player: Player, rng: RandomNumberGenerator, odds: Dictionary) -> void:
	for name in TRAITS:
		var value := _usual(odds[name], player.age) + rng.randfn(0.0, float(odds[name]["spread"]))
		if not player.personality.has(name):
			player.personality[name] = clampi(roundi(value), 0, 100)


## The average of a trait at an age.
static func _usual(odds: Dictionary, age: int) -> float:
	return float(odds["average"]) + (clampf((age - 18.0) / (GROWN_UP - 18.0), 0.0, 1.0) - 0.5) * float(odds["with_age"])


# --- Texts and types ---

## The texts of a league, read once. A pack with its own personality.json uses that one.
static func texts(league: League) -> Dictionary:
	if not _texts.has(league.pack):
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(LeagueLoader.file_of(league.pack, FILE)))
		_texts[league.pack] = data if data is Dictionary else JSON.parse_string(FileAccess.get_file_as_string(LeagueLoader.DEFAULT_PACK.path_join(FILE)))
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


## The type of a player, and one of its lines, always the same one for him.
static func describe(league: League, player: Player) -> Array[String]:
	var about := texts(league)
	var type := type_of(league, player.personality)
	var lines: Array = about["plain_lines"] if type == str(about["plain_type"]) else about["types"][type]["lines"]
	return [type, str(lines[player.id % lines.size()])]


## The trait that stands out most, in words, or "".
static func strongest(league: League, player: Player) -> String:
	var best := ""
	var most := 0.4
	for key in TRAITS:
		if absf(lean(player, key)) > most:
			most = absf(lean(player, key))
			best = str(texts(league)["traits"][key][1 if lean(player, key) > 0 else 0])
	return best
