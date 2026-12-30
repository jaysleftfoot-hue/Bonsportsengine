class_name BasketballAttributes
extends RefCounted
## Basketball players as the engine reads them. Every rating stays under its own name, from 25 to 99, as it is stored.
## Height and wingspan are in inches and weight in pounds.


static func of(player: Player) -> BseAttributes:
	var values := {}
	var scales := {}
	for key: String in player.ratings:
		values[key] = player.ratings[key]
		scales[key] = [25, 99]
	for key: String in ["height", "wingspan", "weight"]:
		values[key] = player.get(key)
		scales[key] = {"height": [67, 88], "wingspan": [66, 94], "weight": [150, 310]}[key]
	return BseAttributes.new(player.id, "%s %s" % [player.first_name, player.last_name], player.position, values, scales)


## A player to try things on: a copy with an id of its own. The one in the league never hears of it.
static func copy_of(player: Player, id: int, changes := {}) -> Player:
	var made := Player.from_dict(player.to_dict().duplicate(true))
	made.id = id
	for key: String in changes:
		assert(made.ratings.has(key))
		made.ratings[key] = changes[key]
	return made
