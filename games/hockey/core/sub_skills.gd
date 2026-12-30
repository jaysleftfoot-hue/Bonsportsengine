class_name SubSkills
extends RefCounted
## Traits: something a player has or doesn't have, for what his ratings can't say. They are kept in player.skills, and the odds are under
## "skills" in players.json. What he is rated on is in Skills, and SkillEffects says what both do in a game.

## Who can have it and what it means.
const TRAITS := {
	"net_front_hands": {"title": "Net-front hands", "for": ["C", "LW", "RW"],
		"about": "Quick hands in front of the goalie. He gets to more tips and rebounds, and finishes more of them."},
}
const YES := "yes"
const NO := "no"
## How much more likely a trait is for a tendency at 100 instead of 50, and for each point a rating stands out: exp(number).
const TRAIT_STYLE := {"net_front_hands": {"net": 3.0}}
const TRAIT_RATINGS := {"net_front_hands": {"puck_handling": 0.04, "shooting": 0.04}}
## The chance a year that someone up to this age who lives in front of the net learns to finish there.
const LEARNS := 0.02
const LEARNS_UNTIL := 30
## How many points of overall a trait is worth to computer teams, and at most.
const TRAIT_WORTH := 0.4
const MOST_WORTH := 0.8


## The traits a player of this position can have, in order.
static func keys_for(position: String) -> Array[String]:
	var keys: Array[String] = []
	for key: String in TRAITS:
		if position in TRAITS[key]["for"]:
			keys.append(key)
	return keys


## See PlayerRandomizer.field.
static func field(key: String) -> Dictionary:
	return {"title": TRAITS[key]["title"], "options": [YES, NO]} if TRAITS.has(key) else {}


static func has_trait(player: Player, key: String) -> bool:
	return player.skills.get(key, NO) == YES


static func traits(player: Player) -> Array[String]:
	var found: Array[String] = []
	for key: String in TRAITS:
		if has_trait(player, key):
			found.append(key)
	return found


# --- Making them up and growing older ---

## `odds` is "skills" in players.json.
static func make(player: Player, rng: RandomNumberGenerator, odds: Dictionary) -> Dictionary:
	var made := {}
	for key in keys_for(player.position):
		made[key] = YES if rng.randf() < _trait_chance(player, key, odds[key]) else NO
	return made


## `average` is the percentage of usual players who have it.
static func _trait_chance(player: Player, key: String, odds: Dictionary) -> float:
	var known := Tendencies.stand_out(player)
	var more := 0.0
	for habit: String in TRAIT_STYLE[key]:
		more += float(TRAIT_STYLE[key][habit]) * player.tendency(habit)
	for skill: String in TRAIT_RATINGS[key]:
		more += float(TRAIT_RATINGS[key][skill]) * float(known[skill])
	return clampf(float(odds["average"]) / 100.0 * exp(more * float(odds["from_ratings"])), 0.0, 0.9)


## A year older. The luck is his own, so that the league's stays as it was.
static func grow_older(player: Player, league_seed: int, year: int, _odds: Dictionary) -> void:
	if player.skills.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = PlayerRandomizer.seed_from("skills/%d/%d/%d/%s" % [league_seed, year, player.id, player.full_name()])
	for key in keys_for(player.position):
		if rng.randf() < LEARNS and player.age <= LEARNS_UNTIL and player.tendency("net") > 0.3:
			player.skills[key] = YES


## What computer teams add to his overall for it when they trade, sign and draft, in points.
static func worth(player: Player) -> float:
	return minf(traits(player).size() * TRAIT_WORTH, MOST_WORTH)
