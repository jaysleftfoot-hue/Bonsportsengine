class_name HockeyAttributes
extends RefCounted
## Hockey players as the engine reads them. Every rating stays under its own name, from 0 to 99, as it is stored. Weight and
## height are in kilograms and centimetres.


static func of(player: Player) -> BseAttributes:
	var values := {}
	var scales := {}
	for key: String in player.ratings:
		values[key] = player.ratings[key]
		scales[key] = [0, 99]
	for key: String in player.tendencies:
		values["tends_" + key] = player.tendencies[key]
		scales["tends_" + key] = [0, 99]
	for key: String in ["weight", "height"]:
		if player.looks.has(key):
			values[key] = player.looks[key]
			scales[key] = {"weight": [70, 125], "height": [165, 206]}[key]
	return BseAttributes.new(player.id, "%s %s" % [player.first_name, player.last_name], player.position, values, scales)


## A player to try things on: a copy with an id of its own. The one in the league never hears of it.
static func copy_of(player: Player, id: int, changes := {}) -> Player:
	var made := Player.from_dict(player.to_dict().duplicate(true))
	made.id = id
	for key: String in changes:
		assert(made.ratings.has(key))
		made.ratings[key] = changes[key]
	return made
