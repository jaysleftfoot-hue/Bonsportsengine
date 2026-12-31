class_name Freaks
extends RefCounted
## The few recruits in every class with a body that nobody else has: guards of 6'8", seven-foot forwards, centers of 7'3", arms
## that never end, or simply far too much strength, spring or speed. They are no better than others with the same overall, but
## they are different, and most have more to grow into.

## The share of a class, about eighteen players a year.
const SHARE := 0.015
## height: how tall at least and at most. reach: how much longer the arms are than he is tall. up: what is added to ratings.
const KINDS := {
	"tall guard": {"title": "Giant guard", "at": ["PG", "SG"], "height": [79, 81], "reach": [4, 7], "up": {"perimeter_defense": 4, "pass_accuracy": 4}, "about": "A guard with a forward's body. He sees over everybody."},
	"tall forward": {"title": "Seven-foot forward", "at": ["SF", "PF"], "height": [84, 86], "reach": [4, 7], "up": {"three_point": 6, "mid_range": 5, "agility": 5}, "about": "As tall as a center, and he moves and shoots like a forward."},
	"skyscraper": {"title": "Skyscraper", "at": ["C"], "height": [87, 90], "reach": [3, 7], "up": {"block": 6, "standing_dunk": 8}, "about": "He ducks under every door on campus."},
	"wingspan": {"title": "Condor arms", "at": ["PG", "SG", "SF", "PF", "C"], "reach": [9, 12], "up": {"steal": 7, "block": 6}, "about": "He can tie his shoes without bending down."},
	"strength": {"title": "Human bulldozer", "at": ["SG", "SF", "PF", "C"], "heavy": 0.8, "up": {"strength": 24, "post_control": 6, "interior_defense": 5}, "about": "The weight room had to order more plates."},
	"spring": {"title": "Pogo stick", "at": ["PG", "SG", "SF", "PF"], "up": {"vertical": 24, "driving_dunk": 20, "standing_dunk": 10, "offensive_rebound": 5}, "about": "His head has been level with the rim, and there is video."},
	"speed": {"title": "Blur", "at": ["PG", "SG", "SF"], "up": {"speed": 22, "agility": 14, "speed_with_ball": 14}, "about": "Beats everybody up the floor, most of the time with the ball."},
}


static func make(rng: RandomNumberGenerator, player: Player) -> void:
	var fitting: Array[String] = []
	for kind: String in KINDS:
		if player.position in KINDS[kind]["at"]:
			fitting.append(kind)
	player.freak = fitting[rng.randi() % fitting.size()]
	var kind: Dictionary = KINDS[player.freak]
	var wanted := player.exact_overall()
	var room := float(player.potential) - wanted
	var before := {}
	for key in Player.RATINGS:
		before[key] = BodySize.effect(player.position, player.height, player.wingspan, key)
	if kind.has("height"):
		player.height = rng.randi_range(kind["height"][0], kind["height"][1])
	var reach := player.wingspan - player.height
	if kind.has("reach"):
		reach = rng.randi_range(kind["reach"][0], kind["reach"][1])
	elif kind.has("height"):
		reach = 4
	player.wingspan = player.height + reach
	var weight := rng.randfn(BodySize.usual_weight(player.height) * 0.97, BodySize.spread(player.height) * 0.7)
	if kind.has("heavy"):
		weight = lerpf(BodySize.usual_weight(player.height), BodySize.most_weight(player.height), rng.randf_range(0.6, 1.0) * float(kind["heavy"]))
	player.weight = BodySize.weight_in_limits(weight, player.height)
	for key in Player.RATINGS:
		player.ratings[key] = float(player.ratings[key]) + BodySize.effect(player.position, player.height, player.wingspan, key) - before[key] + float(kind["up"].get(key, 0)) * rng.randf_range(0.8, 1.2)
	PlayerMaker.settle(player, wanted)
	player.potential = clampi(roundi(player.exact_overall() + room + rng.randf_range(1.0, 6.0)), player.overall(), 99)


static func title(player: Player) -> String:
	return str(KINDS[player.freak]["title"]) if KINDS.has(player.freak) else ""


static func about(player: Player) -> String:
	return str(KINDS[player.freak]["about"]) if KINDS.has(player.freak) else ""
